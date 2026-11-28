import json
from typing import List, Optional, Set

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import or_
from sqlalchemy.orm import Session

from app.core.security import get_optional_user
from app.db.database import get_db
from app.db.models import Category, Favorite, Product, Review, User
from app.schemas.mall import CategoryOut, ProductOut, ProductPageOut, ProductSpecOut
from app.services.pricing import parse_product_specs

router = APIRouter(tags=["商品与分类"])


def _build_product_out(
    p: Product,
    cat_names: dict,
    fav_ids: Set[int],
    reviews_by_prod: dict,
) -> ProductOut:
    specs_raw = parse_product_specs(p)
    specs = [ProductSpecOut(**s) for s in specs_raw]
    tags = json.loads(p.tags_json or "[]")
    revs = reviews_by_prod.get(p.id, [])
    rev_count = len(revs)
    pos_rate = (
        round(sum(1 for r in revs if r.rating >= 4) / rev_count * 100)
        if rev_count > 0
        else 98
    )
    return ProductOut(
        id=p.id,
        cat_id=p.cat_id,
        cat_name=cat_names.get(p.cat_id, p.cat_id),
        name=p.name,
        sub=p.sub,
        price=p.price,
        orig_price=p.orig_price,
        specs=specs,
        emoji=p.emoji,
        bg_theme=p.bg_theme,
        tags=tags,
        origin=p.origin,
        sold_count=p.sold_count,
        stock=p.stock,
        is_deal=p.is_deal,
        is_favorite=p.id in fav_ids,
        review_count=rev_count,
        positive_rate=pos_rate,
    )


@router.get("/categories", response_model=List[CategoryOut])
def list_categories(db: Session = Depends(get_db)):
    cats = db.query(Category).order_by(Category.sort_order.asc()).all()
    return [
        CategoryOut(
            id=c.id,
            name=c.name,
            emoji=c.emoji,
            bg_theme=c.bg_theme,
            slogan=c.slogan,
            sort_order=c.sort_order,
        )
        for c in cats
    ]


@router.get("/products", response_model=ProductPageOut)
def list_products(
    category: Optional[str] = Query(default=None, description="品类ID，多个用逗号分隔"),
    q: Optional[str] = Query(default=None, description="搜索关键词"),
    sort: str = Query(default="default", pattern="^(default|sold|price_asc|price_desc)$"),
    is_deal: Optional[bool] = Query(default=None),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=8, ge=1, le=50),
    current_user: Optional[User] = Depends(get_optional_user),
    db: Session = Depends(get_db),
):
    query = db.query(Product)
    if category and category != "all":
        cat_list = [c.strip() for c in category.split(",") if c.strip()]
        if cat_list:
            query = query.filter(Product.cat_id.in_(cat_list))
    if is_deal is not None:
        query = query.filter(Product.is_deal == is_deal)
    if q and q.strip():
        kw = f"%{q.strip()}%"
        query = query.filter(
            or_(
                Product.name.ilike(kw),
                Product.sub.ilike(kw),
                Product.origin.ilike(kw),
                Product.tags_json.ilike(kw),
            )
        )

    if sort == "sold":
        query = query.order_by(Product.sold_count.desc(), Product.id.asc())
    elif sort == "price_asc":
        query = query.order_by(Product.price.asc(), Product.id.asc())
    elif sort == "price_desc":
        query = query.order_by(Product.price.desc(), Product.id.asc())
    else:
        query = query.order_by(Product.id.asc())

    total = query.count()
    rows = query.offset((page - 1) * page_size).limit(page_size).all()

    cat_names = {c.id: c.name for c in db.query(Category).all()}
    fav_ids: Set[int] = set()
    if current_user:
        fav_ids = {
            f.product_id
            for f in db.query(Favorite).filter(Favorite.user_id == current_user.id).all()
        }
    prod_ids = [p.id for p in rows]
    reviews_by_prod: dict = {}
    if prod_ids:
        for r in db.query(Review).filter(Review.product_id.in_(prod_ids)).all():
            reviews_by_prod.setdefault(r.product_id, []).append(r)

    items = [_build_product_out(p, cat_names, fav_ids, reviews_by_prod) for p in rows]
    has_more = (page * page_size) < total
    return ProductPageOut(
        items=items,
        total=total,
        page=page,
        page_size=page_size,
        has_more=has_more,
    )


@router.get("/products/{product_id}", response_model=ProductOut)
def get_product(
    product_id: int,
    current_user: Optional[User] = Depends(get_optional_user),
    db: Session = Depends(get_db),
):
    p = db.query(Product).filter(Product.id == product_id).first()
    if not p:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="商品不存在")
    cat_names = {c.id: c.name for c in db.query(Category).all()}
    fav_ids: Set[int] = set()
    if current_user:
        fav = (
            db.query(Favorite)
            .filter(Favorite.user_id == current_user.id, Favorite.product_id == product_id)
            .first()
        )
        if fav:
            fav_ids.add(product_id)
    revs = db.query(Review).filter(Review.product_id == product_id).all()
    return _build_product_out(p, cat_names, fav_ids, {product_id: revs})

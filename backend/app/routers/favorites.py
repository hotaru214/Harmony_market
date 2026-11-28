from typing import List

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.core.security import get_current_user
from app.db.database import get_db
from app.db.models import Category, Favorite, Product, Review, User
from app.routers.products import _build_product_out
from app.schemas.mall import ProductOut

router = APIRouter(prefix="/favorites", tags=["收藏"])


@router.get("", response_model=List[ProductOut])
def list_favorites(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    favs = (
        db.query(Favorite)
        .filter(Favorite.user_id == current_user.id)
        .order_by(Favorite.id.desc())
        .all()
    )
    cat_names = {c.id: c.name for c in db.query(Category).all()}
    prod_ids = [f.product_id for f in favs]
    fav_ids = set(prod_ids)
    reviews_by_prod: dict = {}
    if prod_ids:
        for r in db.query(Review).filter(Review.product_id.in_(prod_ids)).all():
            reviews_by_prod.setdefault(r.product_id, []).append(r)

    return [
        _build_product_out(f.product, cat_names, fav_ids, reviews_by_prod)
        for f in favs
        if f.product
    ]


@router.post("/{product_id}/toggle")
def toggle_favorite(
    product_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    product = db.query(Product).filter(Product.id == product_id).first()
    if not product:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="商品不存在")
    existing = (
        db.query(Favorite)
        .filter(Favorite.user_id == current_user.id, Favorite.product_id == product_id)
        .first()
    )
    if existing:
        db.delete(existing)
        db.commit()
        return {"product_id": product_id, "is_favorite": False}
    db.add(Favorite(user_id=current_user.id, product_id=product_id))
    db.commit()
    return {"product_id": product_id, "is_favorite": True}

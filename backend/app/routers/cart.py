from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.core.security import get_current_user
from app.db.database import get_db
from app.db.models import CartItem, Product, User
from app.schemas.mall import (
    CartAddReq,
    CartBatchDeleteReq,
    CartCheckAllReq,
    CartItemOut,
    CartResp,
    CartUpdateReq,
)
from app.services.pricing import get_product_spec

router = APIRouter(prefix="/cart", tags=["购物车"])


def _build_cart_resp(user: User, db: Session) -> CartResp:
    rows = (
        db.query(CartItem)
        .filter(CartItem.user_id == user.id)
        .order_by(CartItem.id.desc())
        .all()
    )
    items = []
    total_qty = 0
    selected_qty = 0
    selected_amount = 0.0
    selected_orig = 0.0

    for row in rows:
        p = row.product
        if not p:
            continue
        spec = get_product_spec(p, row.spec_index)
        unit_price = float(spec["price"])
        orig_price = float(spec["origPrice"])
        total_qty += row.qty
        if row.checked:
            selected_qty += row.qty
            selected_amount += unit_price * row.qty
            selected_orig += orig_price * row.qty
        items.append(
            CartItemOut(
                id=row.id,
                product_id=p.id,
                product_name=p.name,
                product_emoji=p.emoji,
                bg_theme=p.bg_theme,
                spec_index=row.spec_index,
                spec_label=spec["label"],
                unit_price=round(unit_price, 2),
                orig_price=round(orig_price, 2),
                qty=row.qty,
                checked=row.checked,
            )
        )

    selected_amount = round(selected_amount, 2)
    selected_saved = max(0.0, round(selected_orig - selected_amount, 2))
    all_checked = len(items) > 0 and all(it.checked for it in items)
    return CartResp(
        items=items,
        total_qty=total_qty,
        selected_qty=selected_qty,
        selected_amount=selected_amount,
        selected_saved=selected_saved,
        all_checked=all_checked,
    )


@router.get("", response_model=CartResp)
def get_cart(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return _build_cart_resp(current_user, db)


@router.post("/items", response_model=CartResp)
def add_to_cart(
    req: CartAddReq,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    product = db.query(Product).filter(Product.id == req.product_id).first()
    if not product:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="商品不存在")
    get_product_spec(product, req.spec_index)

    existing = (
        db.query(CartItem)
        .filter(
            CartItem.user_id == current_user.id,
            CartItem.product_id == req.product_id,
            CartItem.spec_index == req.spec_index,
        )
        .first()
    )
    if existing:
        existing.qty = min(99, existing.qty + req.qty)
        existing.checked = True
    else:
        db.add(
            CartItem(
                user_id=current_user.id,
                product_id=req.product_id,
                spec_index=req.spec_index,
                qty=req.qty,
                checked=True,
            )
        )
    db.commit()
    return _build_cart_resp(current_user, db)


@router.put("/items/{item_id}", response_model=CartResp)
@router.patch("/items/{item_id}", response_model=CartResp)
def update_cart_item(
    item_id: int,
    req: CartUpdateReq,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    item = (
        db.query(CartItem)
        .filter(CartItem.id == item_id, CartItem.user_id == current_user.id)
        .first()
    )
    if not item:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="购物车条目不存在")
    if req.qty is not None:
        if req.qty <= 0:
            db.delete(item)
        else:
            item.qty = req.qty
    if req.checked is not None and req.qty != 0:
        item.checked = req.checked
    db.commit()
    return _build_cart_resp(current_user, db)


@router.put("/check-all", response_model=CartResp)
@router.patch("/check-all", response_model=CartResp)
def check_all_cart(
    req: CartCheckAllReq,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db.query(CartItem).filter(CartItem.user_id == current_user.id).update(
        {CartItem.checked: req.checked}
    )
    db.commit()
    return _build_cart_resp(current_user, db)


@router.delete("/items/{item_id}", response_model=CartResp)
def delete_cart_item(
    item_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    item = (
        db.query(CartItem)
        .filter(CartItem.id == item_id, CartItem.user_id == current_user.id)
        .first()
    )
    if not item:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="购物车条目不存在")
    db.delete(item)
    db.commit()
    return _build_cart_resp(current_user, db)


@router.post("/batch-delete", response_model=CartResp)
def batch_delete_cart(
    req: CartBatchDeleteReq,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if req.ids:
        (
            db.query(CartItem)
            .filter(CartItem.user_id == current_user.id, CartItem.id.in_(req.ids))
            .delete(synchronize_session=False)
        )
        db.commit()
    return _build_cart_resp(current_user, db)

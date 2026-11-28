import json
import uuid
from datetime import datetime, timezone
from typing import List, Optional, Set, Tuple

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.core.security import get_current_user
from app.db.database import get_db
from app.db.models import Address, CartItem, Order, OrderItem, Product, Review, User
from app.schemas.mall import OrderCreateReq, OrderItemOut, OrderOut, OrderPayReq
from app.services.pricing import calculate_order_total, get_next_status, get_product_spec

router = APIRouter(prefix="/orders", tags=["订单管理"])


def _order_out(o: Order, reviewed_pairs: Set[Tuple[str, int]]) -> OrderOut:
    try:
        addr_snap = json.loads(o.addr_snapshot or "{}")
    except json.JSONDecodeError:
        addr_snap = {}
    return OrderOut(
        order_no=o.order_no,
        status=o.status,
        total_amt=round(o.total_amt, 2),
        pay_method=o.pay_method,
        delivery_slot=o.delivery_slot,
        addr_snapshot=addr_snap,
        remark=o.remark,
        created_at=o.created_at.strftime("%Y-%m-%d %H:%M"),
        items=[
            OrderItemOut(
                id=it.id,
                product_id=it.product_id,
                product_name=it.product_name,
                product_emoji=it.product_emoji,
                bg_theme=it.bg_theme,
                spec_index=it.spec_index,
                spec_label=it.spec_label,
                unit_price=round(it.unit_price, 2),
                qty=it.qty,
                reviewed=(o.order_no, it.product_id) in reviewed_pairs,
            )
            for it in o.items
        ],
    )


def _user_reviewed_pairs(user_id: int, db: Session) -> Set[Tuple[str, int]]:
    rows = db.query(Review).filter(Review.user_id == user_id).all()
    return {(r.order_no, r.product_id) for r in rows}


@router.get("", response_model=List[OrderOut])
def list_orders(
    status_filter: Optional[str] = Query(default=None, alias="status"),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    query = db.query(Order).filter(Order.user_id == current_user.id)
    if status_filter and status_filter != "all":
        query = query.filter(Order.status == status_filter)
    orders = query.order_by(Order.created_at.desc(), Order.order_no.desc()).all()
    reviewed_pairs = _user_reviewed_pairs(current_user.id, db)
    return [_order_out(o, reviewed_pairs) for o in orders]


@router.get("/{order_no}", response_model=OrderOut)
def get_order(
    order_no: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    o = (
        db.query(Order)
        .filter(Order.order_no == order_no, Order.user_id == current_user.id)
        .first()
    )
    if not o:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="订单不存在")
    reviewed_pairs = _user_reviewed_pairs(current_user.id, db)
    return _order_out(o, reviewed_pairs)


@router.post("", response_model=OrderOut, status_code=status.HTTP_201_CREATED)
def create_order(
    req: OrderCreateReq,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if req.address_id is not None:
        addr = (
            db.query(Address)
            .filter(Address.id == req.address_id, Address.user_id == current_user.id)
            .first()
        )
    else:
        addr = (
            db.query(Address)
            .filter(Address.user_id == current_user.id)
            .order_by(Address.is_default.desc(), Address.id.asc())
            .first()
        )
    if not addr:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="请先添加收货地址")

    resolved_items = []
    pricing_lines: List[Tuple[float, int]] = []
    for req_item in req.items:
        product = db.query(Product).filter(Product.id == req_item.product_id).first()
        if not product:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=f"商品 ID {req_item.product_id} 不存在",
            )
        if product.stock < req_item.qty:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"商品「{product.name}」库存不足",
            )
        spec = get_product_spec(product, req_item.spec_index)
        unit_price = float(spec["price"])
        pricing_lines.append((unit_price, req_item.qty))
        resolved_items.append((product, req_item.spec_index, spec["label"], unit_price, req_item.qty))

    total_amt = calculate_order_total(pricing_lines)

    order_status = "unpaid"
    if req.pay_now:
        if req.pay_method == "bal":
            if current_user.balance < total_amt:
                raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="账户余额不足")
            current_user.balance = round(current_user.balance - total_amt, 2)
        current_user.points += max(1, int(total_amt // 10))
        order_status = "pending"

    for product, _, _, _, qty in resolved_items:
        product.stock -= qty
        product.sold_count += qty

    addr_snap = json.dumps(
        {
            "name": addr.name,
            "phone": addr.phone,
            "area": addr.area,
            "detail": addr.detail,
            "tag": addr.tag,
        },
        ensure_ascii=False,
    )
    order_no = f"SM{datetime.now(timezone.utc).strftime('%Y%m%d%H%M%S')}{uuid.uuid4().hex[:4].upper()}"
    order = Order(
        order_no=order_no,
        user_id=current_user.id,
        status=order_status,
        total_amt=total_amt,
        pay_method=req.pay_method,
        delivery_slot=req.delivery_slot,
        addr_snapshot=addr_snap,
        remark=req.remark.strip(),
    )
    db.add(order)
    db.flush()

    for product, spec_index, spec_label, unit_price, qty in resolved_items:
        db.add(
            OrderItem(
                order_no=order.order_no,
                product_id=product.id,
                product_name=product.name,
                product_emoji=product.emoji,
                bg_theme=product.bg_theme,
                spec_index=spec_index,
                spec_label=spec_label,
                unit_price=unit_price,
                qty=qty,
            )
        )

    if req.from_cart:
        for req_item in req.items:
            (
                db.query(CartItem)
                .filter(
                    CartItem.user_id == current_user.id,
                    CartItem.product_id == req_item.product_id,
                    CartItem.spec_index == req_item.spec_index,
                )
                .delete(synchronize_session=False)
            )

    db.commit()
    db.refresh(order)
    return _order_out(order, set())


@router.post("/{order_no}/pay", response_model=OrderOut)
def pay_order(
    order_no: str,
    req: Optional[OrderPayReq] = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    order = (
        db.query(Order)
        .filter(Order.order_no == order_no, Order.user_id == current_user.id)
        .first()
    )
    if not order:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="订单不存在")
    if order.status != "unpaid":
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="当前订单状态无需支付")

    method = req.pay_method if req else order.pay_method
    if method == "bal":
        if current_user.balance < order.total_amt:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="账户余额不足")
        current_user.balance = round(current_user.balance - order.total_amt, 2)
    order.pay_method = method
    order.status = "pending"
    current_user.points += max(1, int(order.total_amt // 10))
    db.commit()
    db.refresh(order)
    return _order_out(order, _user_reviewed_pairs(current_user.id, db))


@router.post("/{order_no}/cancel", response_model=OrderOut)
def cancel_order(
    order_no: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    order = (
        db.query(Order)
        .filter(Order.order_no == order_no, Order.user_id == current_user.id)
        .first()
    )
    if not order:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="订单不存在")
    if order.status not in ("unpaid", "pending"):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="配送中或已完成订单不可取消")

    if order.status == "pending" and order.pay_method == "bal":
        current_user.balance = round(current_user.balance + order.total_amt, 2)

    for item in order.items:
        product = db.query(Product).filter(Product.id == item.product_id).first()
        if product:
            product.stock += item.qty
            product.sold_count = max(0, product.sold_count - item.qty)

    order.status = "cancelled"
    db.commit()
    db.refresh(order)
    return _order_out(order, _user_reviewed_pairs(current_user.id, db))


@router.post("/{order_no}/advance", response_model=OrderOut)
def advance_order(
    order_no: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Simulate delivery progression: pending -> delivering -> done."""
    order = (
        db.query(Order)
        .filter(Order.order_no == order_no, Order.user_id == current_user.id)
        .first()
    )
    if not order:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="订单不存在")
    order.status = get_next_status(order.status)
    db.commit()
    db.refresh(order)
    return _order_out(order, _user_reviewed_pairs(current_user.id, db))

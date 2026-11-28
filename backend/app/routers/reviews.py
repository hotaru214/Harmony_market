from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.core.security import get_current_user
from app.db.database import get_db
from app.db.models import Order, OrderItem, Product, Review, User
from app.schemas.mall import ProductReviewsResp, ReviewCreateReq, ReviewOut

router = APIRouter(tags=["商品评价"])


def _review_out(r: Review) -> ReviewOut:
    return ReviewOut(
        id=r.id,
        product_id=r.product_id,
        order_no=r.order_no,
        user_nickname=r.user.nickname if r.user else "星选用户",
        rating=r.rating,
        content=r.content,
        created_at=r.created_at.strftime("%m-%d %H:%M"),
    )


@router.get("/products/{product_id}/reviews", response_model=ProductReviewsResp)
def list_product_reviews(product_id: int, db: Session = Depends(get_db)):
    product = db.query(Product).filter(Product.id == product_id).first()
    if not product:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="商品不存在")
    rows = (
        db.query(Review)
        .filter(Review.product_id == product_id)
        .order_by(Review.created_at.desc(), Review.id.desc())
        .all()
    )
    total_count = len(rows)
    positive_rate = (
        round(sum(1 for r in rows if r.rating >= 4) / total_count * 100)
        if total_count > 0
        else 98
    )
    return ProductReviewsResp(
        product_id=product_id,
        total_count=total_count,
        positive_rate=positive_rate,
        items=[_review_out(r) for r in rows],
    )


@router.post("/reviews", response_model=ReviewOut, status_code=status.HTTP_201_CREATED)
def create_review(
    req: ReviewCreateReq,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    order = (
        db.query(Order)
        .filter(Order.order_no == req.order_no, Order.user_id == current_user.id)
        .first()
    )
    if not order:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="订单不存在")
    if order.status != "done":
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="仅已完成订单可发表评价")

    order_item = (
        db.query(OrderItem)
        .filter(OrderItem.order_no == order.order_no, OrderItem.product_id == req.product_id)
        .first()
    )
    if not order_item:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="该订单未包含此商品")

    existing = (
        db.query(Review)
        .filter(
            Review.order_no == order.order_no,
            Review.product_id == req.product_id,
            Review.user_id == current_user.id,
        )
        .first()
    )
    if existing:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="该订单商品已评价过")

    review = Review(
        user_id=current_user.id,
        product_id=req.product_id,
        order_no=order.order_no,
        rating=req.rating,
        content=req.content.strip(),
    )
    db.add(review)
    db.commit()
    db.refresh(review)
    return _review_out(review)

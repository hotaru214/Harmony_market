from datetime import datetime, timezone
from sqlalchemy import (
    Boolean,
    Column,
    DateTime,
    Float,
    ForeignKey,
    Integer,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.orm import relationship

from app.db.database import Base


def utc_now_naive() -> datetime:
    return datetime.now(timezone.utc).replace(tzinfo=None)


class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    username = Column(String(64), unique=True, nullable=False, index=True)
    password_hash = Column(String(256), nullable=False)
    nickname = Column(String(64), nullable=False, default="星选用户")
    balance = Column(Float, nullable=False, default=8888.0)
    points = Column(Integer, nullable=False, default=1280)
    user_auth_enabled = Column(Boolean, nullable=False, default=True)
    created_at = Column(DateTime, nullable=False, default=utc_now_naive)

    addresses = relationship("Address", back_populates="user", cascade="all, delete-orphan")
    cart_items = relationship("CartItem", back_populates="user", cascade="all, delete-orphan")
    favorites = relationship("Favorite", back_populates="user", cascade="all, delete-orphan")
    orders = relationship("Order", back_populates="user", cascade="all, delete-orphan")


class Category(Base):
    __tablename__ = "categories"

    id = Column(String(32), primary_key=True)
    name = Column(String(64), nullable=False)
    emoji = Column(String(16), nullable=False)
    bg_theme = Column(String(16), nullable=False, default="lilac")
    slogan = Column(String(128), nullable=False, default="")
    sort_order = Column(Integer, nullable=False, default=0)

    products = relationship("Product", back_populates="category")


class Product(Base):
    __tablename__ = "products"

    id = Column(Integer, primary_key=True, index=True)
    cat_id = Column(String(32), ForeignKey("categories.id"), nullable=False, index=True)
    name = Column(String(128), nullable=False)
    sub = Column(String(256), nullable=False, default="")
    price = Column(Float, nullable=False)
    orig_price = Column(Float, nullable=False)
    specs_json = Column(Text, nullable=False, default="[]")
    emoji = Column(String(16), nullable=False, default="📦")
    bg_theme = Column(String(16), nullable=False, default="lilac")
    tags_json = Column(Text, nullable=False, default="[]")
    origin = Column(String(64), nullable=False, default="官方直发")
    sold_count = Column(Integer, nullable=False, default=0)
    stock = Column(Integer, nullable=False, default=999)
    is_deal = Column(Boolean, nullable=False, default=False)

    category = relationship("Category", back_populates="products")
    reviews = relationship("Review", back_populates="product", cascade="all, delete-orphan")


class CartItem(Base):
    __tablename__ = "cart_items"
    __table_args__ = (
        UniqueConstraint("user_id", "product_id", "spec_index", name="uq_cart_user_prod_spec"),
    )

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False, index=True)
    product_id = Column(Integer, ForeignKey("products.id"), nullable=False)
    spec_index = Column(Integer, nullable=False, default=0)
    qty = Column(Integer, nullable=False, default=1)
    checked = Column(Boolean, nullable=False, default=True)
    updated_at = Column(DateTime, nullable=False, default=utc_now_naive, onupdate=utc_now_naive)

    user = relationship("User", back_populates="cart_items")
    product = relationship("Product")


class Favorite(Base):
    __tablename__ = "favorites"
    __table_args__ = (
        UniqueConstraint("user_id", "product_id", name="uq_fav_user_prod"),
    )

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False, index=True)
    product_id = Column(Integer, ForeignKey("products.id"), nullable=False)
    created_at = Column(DateTime, nullable=False, default=utc_now_naive)

    user = relationship("User", back_populates="favorites")
    product = relationship("Product")


class Address(Base):
    __tablename__ = "addresses"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False, index=True)
    name = Column(String(64), nullable=False)
    phone = Column(String(32), nullable=False)
    area = Column(String(128), nullable=False)
    detail = Column(String(256), nullable=False)
    tag = Column(String(16), nullable=False, default="家")
    short_name = Column(String(32), nullable=False, default="")
    is_default = Column(Boolean, nullable=False, default=False)

    user = relationship("User", back_populates="addresses")


class Order(Base):
    __tablename__ = "orders"

    order_no = Column(String(40), primary_key=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False, index=True)
    status = Column(String(24), nullable=False, default="unpaid", index=True)
    total_amt = Column(Float, nullable=False)
    pay_method = Column(String(16), nullable=False, default="wx")
    delivery_slot = Column(String(64), nullable=False, default="极速发出")
    addr_snapshot = Column(Text, nullable=False, default="{}")
    remark = Column(String(256), nullable=False, default="")
    created_at = Column(DateTime, nullable=False, default=utc_now_naive)

    user = relationship("User", back_populates="orders")
    items = relationship("OrderItem", back_populates="order", cascade="all, delete-orphan")


class OrderItem(Base):
    __tablename__ = "order_items"

    id = Column(Integer, primary_key=True, index=True)
    order_no = Column(String(40), ForeignKey("orders.order_no"), nullable=False, index=True)
    product_id = Column(Integer, ForeignKey("products.id"), nullable=False)
    product_name = Column(String(128), nullable=False)
    product_emoji = Column(String(16), nullable=False)
    bg_theme = Column(String(16), nullable=False, default="lilac")
    spec_index = Column(Integer, nullable=False, default=0)
    spec_label = Column(String(64), nullable=False)
    unit_price = Column(Float, nullable=False)
    qty = Column(Integer, nullable=False, default=1)

    order = relationship("Order", back_populates="items")


class Review(Base):
    __tablename__ = "reviews"
    __table_args__ = (
        UniqueConstraint("order_no", "product_id", "user_id", name="uq_review_order_prod_user"),
    )

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    product_id = Column(Integer, ForeignKey("products.id"), nullable=False, index=True)
    order_no = Column(String(40), ForeignKey("orders.order_no"), nullable=False)
    rating = Column(Integer, nullable=False, default=5)
    content = Column(Text, nullable=False)
    created_at = Column(DateTime, nullable=False, default=utc_now_naive)

    user = relationship("User")
    product = relationship("Product", back_populates="reviews")

from typing import List, Optional
from pydantic import BaseModel, Field


class RegisterReq(BaseModel):
    username: str = Field(..., min_length=2, max_length=32)
    password: str = Field(..., min_length=6, max_length=64)
    nickname: Optional[str] = Field(default=None, max_length=32)


class LoginReq(BaseModel):
    username: str = Field(..., min_length=1, max_length=32)
    password: str = Field(..., min_length=1, max_length=64)


class SecurityToggleReq(BaseModel):
    user_auth_enabled: bool


class UserOut(BaseModel):
    id: int
    username: str
    nickname: str
    balance: float
    points: int
    user_auth_enabled: bool


class AuthResp(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserOut


class CategoryOut(BaseModel):
    id: str
    name: str
    emoji: str
    bg_theme: str
    slogan: str
    sort_order: int


class ProductSpecOut(BaseModel):
    label: str
    price: float
    origPrice: float


class ProductOut(BaseModel):
    id: int
    cat_id: str
    cat_name: str
    name: str
    sub: str
    price: float
    orig_price: float
    specs: List[ProductSpecOut]
    emoji: str
    bg_theme: str
    tags: List[str]
    origin: str
    sold_count: int
    stock: int
    is_deal: bool
    is_favorite: bool = False
    review_count: int = 0
    positive_rate: int = 98


class ProductPageOut(BaseModel):
    items: List[ProductOut]
    total: int
    page: int
    page_size: int
    has_more: bool


class CartAddReq(BaseModel):
    product_id: int
    spec_index: int = Field(default=0, ge=0)
    qty: int = Field(default=1, ge=1, le=99)


class CartUpdateReq(BaseModel):
    qty: Optional[int] = Field(default=None, ge=0, le=99)
    checked: Optional[bool] = None


class CartCheckAllReq(BaseModel):
    checked: bool


class CartBatchDeleteReq(BaseModel):
    ids: List[int]


class CartItemOut(BaseModel):
    id: int
    product_id: int
    product_name: str
    product_emoji: str
    bg_theme: str
    spec_index: int
    spec_label: str
    unit_price: float
    orig_price: float
    qty: int
    checked: bool


class CartResp(BaseModel):
    items: List[CartItemOut]
    total_qty: int
    selected_qty: int
    selected_amount: float
    selected_saved: float
    all_checked: bool


class AddressReq(BaseModel):
    name: str = Field(..., min_length=1, max_length=32)
    phone: str = Field(..., min_length=5, max_length=24)
    area: str = Field(..., min_length=1, max_length=64)
    detail: str = Field(..., min_length=1, max_length=128)
    tag: str = Field(default="家", max_length=16)
    is_default: bool = False


class AddressOut(BaseModel):
    id: int
    name: str
    phone: str
    area: str
    detail: str
    tag: str
    short_name: str
    is_default: bool


class OrderCreateItemReq(BaseModel):
    product_id: int
    spec_index: int = Field(default=0, ge=0)
    qty: int = Field(default=1, ge=1, le=99)


class OrderCreateReq(BaseModel):
    items: List[OrderCreateItemReq] = Field(..., min_length=1)
    address_id: Optional[int] = None
    delivery_slot: str = Field(default="今天 极速发出", max_length=64)
    pay_method: str = Field(default="wx", pattern="^(wx|bal)$")
    remark: str = Field(default="", max_length=200)
    from_cart: bool = False
    pay_now: bool = True


class OrderPayReq(BaseModel):
    pay_method: str = Field(default="wx", pattern="^(wx|bal)$")


class OrderItemOut(BaseModel):
    id: int
    product_id: int
    product_name: str
    product_emoji: str
    bg_theme: str
    spec_index: int
    spec_label: str
    unit_price: float
    qty: int
    reviewed: bool = False


class OrderOut(BaseModel):
    order_no: str
    status: str
    total_amt: float
    pay_method: str
    delivery_slot: str
    addr_snapshot: dict
    remark: str
    created_at: str
    items: List[OrderItemOut]


class ReviewCreateReq(BaseModel):
    order_no: str
    product_id: int
    rating: int = Field(..., ge=1, le=5)
    content: str = Field(..., min_length=1, max_length=500)


class ReviewOut(BaseModel):
    id: int
    product_id: int
    order_no: str
    user_nickname: str
    rating: int
    content: str
    created_at: str


class ProductReviewsResp(BaseModel):
    product_id: int
    total_count: int
    positive_rate: int
    items: List[ReviewOut]

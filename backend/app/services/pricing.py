import json
from typing import Dict, List, Tuple

from fastapi import HTTPException, status

from app.db.models import Product

NEXT_ORDER_STATUS: Dict[str, str] = {
    "pending": "delivering",
    "delivering": "done",
}


def parse_product_specs(product: Product) -> List[dict]:
    try:
        specs = json.loads(product.specs_json or "[]")
    except json.JSONDecodeError:
        specs = []
    if not specs:
        return [{"label": "标准款", "price": product.price, "origPrice": product.orig_price}]
    return specs


def get_product_spec(product: Product, spec_index: int) -> dict:
    specs = parse_product_specs(product)
    if spec_index < 0 or spec_index >= len(specs):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"商品「{product.name}」不存在规格索引 {spec_index}",
        )
    return specs[spec_index]


def calculate_order_total(line_items: List[Tuple[float, int]]) -> float:
    """Authoritatively compute order total on the server (no shipping fee or coupon)."""
    total = sum(float(unit_price) * int(qty) for unit_price, qty in line_items)
    return round(total, 2)


def get_next_status(current_status: str) -> str:
    if current_status not in NEXT_ORDER_STATUS:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"当前订单状态「{current_status}」不可继续推进",
        )
    return NEXT_ORDER_STATUS[current_status]

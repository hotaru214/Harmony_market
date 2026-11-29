import os
import sys
from pathlib import Path

# Point tests at an isolated SQLite DB before importing app modules
TEST_DB_PATH = Path(__file__).resolve().parent / "test_mall.db"
if TEST_DB_PATH.exists():
    TEST_DB_PATH.unlink()
os.environ["MALL_DATABASE_URL"] = f"sqlite:///{TEST_DB_PATH.as_posix()}"

BACKEND_ROOT = Path(__file__).resolve().parent.parent
if str(BACKEND_ROOT) not in sys.path:
    sys.path.insert(0, str(BACKEND_ROOT))

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.db.database import Base, engine
from app.db.models import Category, Favorite, Product
from app.db.seed import seed_database
from app.main import app


@pytest.fixture(scope="module")
def client():
    with TestClient(app) as c:
        yield c
    engine.dispose()
    if TEST_DB_PATH.exists():
        TEST_DB_PATH.unlink()


def _auth_header(token: str) -> dict:
    return {"Authorization": f"Bearer {token}"}


def test_guest_browsing_and_auth_guard(client: TestClient):
    assert client.get("/health").status_code == 200

    cats = client.get("/api/categories")
    assert cats.status_code == 200
    assert len(cats.json()) == 7
    assert {cat["id"]: cat["name"] for cat in cats.json()}["phone"] == "手机"

    phones = client.get("/api/products?category=phone")
    assert phones.status_code == 200
    assert [(it["id"], it["cat_name"]) for it in phones.json()["items"]] == [(1, "手机")]

    page1 = client.get("/api/products?page=1&page_size=8")
    assert page1.status_code == 200
    body = page1.json()
    assert len(body["items"]) == 8
    assert body["total"] == 24
    assert body["has_more"] is True

    # Guest cannot access cart or create order
    assert client.get("/api/cart").status_code == 401
    assert client.post("/api/cart/items", json={"product_id": 1, "spec_index": 0, "qty": 1}).status_code == 401


def test_search_sort_and_reviews_guest_view(client: TestClient):
    res = client.get("/api/products?category=digital&sort=price_asc")
    assert res.status_code == 200
    items = res.json()["items"]
    assert {it["id"] for it in items} == {2, 3, 4}
    prices = [it["price"] for it in items]
    assert prices == sorted(prices)

    search = client.get("/api/products?q=机械键盘")
    assert search.status_code == 200
    assert len(search.json()["items"]) == 1
    assert search.json()["items"][0]["id"] == 3

    revs = client.get("/api/products/1/reviews")
    assert revs.status_code == 200
    assert revs.json()["total_count"] >= 1


def test_seed_moves_existing_phone_in_place():
    legacy_engine = create_engine("sqlite://")
    try:
        Base.metadata.create_all(legacy_engine)
        with Session(legacy_engine) as db:
            seed_database(db)
            phone = db.get(Product, 1)
            phone.cat_id = "digital"
            phone.stock = 12
            db.flush()
            db.delete(db.get(Category, "phone"))
            db.commit()

            seed_database(db)
            seed_database(db)

            assert db.get(Category, "phone").name == "手机"
            assert db.get(Product, 1).cat_id == "phone"
            assert db.get(Product, 1).stock == 12
            assert db.query(Favorite).filter_by(product_id=1).count() == 1
            assert db.query(Product).count() == 24
    finally:
        legacy_engine.dispose()


def test_register_login_and_user_isolation(client: TestClient):
    # Register new user
    reg = client.post(
        "/api/auth/register",
        json={"username": "alice", "password": "secret123", "nickname": "Alice"},
    )
    assert reg.status_code == 201
    alice_token = reg.json()["access_token"]
    assert reg.json()["user"]["nickname"] == "Alice"

    # Duplicate registration rejected
    dup = client.post(
        "/api/auth/register",
        json={"username": "alice", "password": "secret123"},
    )
    assert dup.status_code == 409

    # Demo user login & security toggle
    demo_login = client.post("/api/auth/login", json={"username": "demo", "password": "123456"})
    assert demo_login.status_code == 200
    demo_token = demo_login.json()["access_token"]

    sec = client.patch(
        "/api/auth/security",
        headers=_auth_header(alice_token),
        json={"user_auth_enabled": False},
    )
    assert sec.status_code == 200
    assert sec.json()["user_auth_enabled"] is False

    # Alice cannot view demo's orders
    assert (
        client.get("/api/orders/SM202611280930", headers=_auth_header(alice_token)).status_code
        == 404
    )
    assert (
        client.get("/api/orders/SM202611280930", headers=_auth_header(demo_token)).status_code
        == 200
    )


def test_full_shopping_order_progression_and_review_flow(client: TestClient):
    reg = client.post(
        "/api/auth/register",
        json={"username": "bob_tester", "password": "password123", "nickname": "测试同学"},
    )
    assert reg.status_code == 201
    token = reg.json()["access_token"]
    headers = _auth_header(token)

    # Cannot order without address
    no_addr = client.post(
        "/api/orders",
        headers=headers,
        json={"items": [{"product_id": 6, "spec_index": 0, "qty": 1}], "pay_now": True},
    )
    assert no_addr.status_code == 400

    # Create address
    addr = client.post(
        "/api/addresses",
        headers=headers,
        json={
            "name": "张三",
            "phone": "13900001111",
            "area": "北京市海淀区",
            "detail": "学院路 37 号",
            "tag": "学校",
            "is_default": True,
        },
    )
    assert addr.status_code == 201
    addr_id = addr.json()["id"]

    # Add product 6 spec 2 (price 179) qty 2 to cart
    cart = client.post(
        "/api/cart/items",
        headers=headers,
        json={"product_id": 6, "spec_index": 2, "qty": 2},
    )
    assert cart.status_code == 200
    assert cart.json()["selected_amount"] == 358.0

    # Checkout from cart with pay_now=False (unpaid), then pay, advance, and review
    created = client.post(
        "/api/orders",
        headers=headers,
        json={
            "items": [{"product_id": 6, "spec_index": 2, "qty": 2}],
            "address_id": addr_id,
            "delivery_slot": "明天 09:00-12:00",
            "pay_method": "bal",
            "remark": "测试订单",
            "from_cart": True,
            "pay_now": False,
        },
    )
    assert created.status_code == 201
    order = created.json()
    order_no = order["order_no"]
    assert order["status"] == "unpaid"
    assert order["total_amt"] == 358.0

    # Cart should now be empty
    assert client.get("/api/cart", headers=headers).json()["total_qty"] == 0

    # Cannot review unpaid order
    early_rev = client.post(
        "/api/reviews",
        headers=headers,
        json={"order_no": order_no, "product_id": 6, "rating": 5, "content": "提前评价"},
    )
    assert early_rev.status_code == 400

    # Pay order (deducts balance 8888 - 358 = 8530)
    paid = client.post(f"/api/orders/{order_no}/pay", headers=headers)
    assert paid.status_code == 200
    assert paid.json()["status"] == "pending"
    assert client.get("/api/auth/me", headers=headers).json()["balance"] == 8530.0

    # Advance: pending -> delivering -> done
    adv1 = client.post(f"/api/orders/{order_no}/advance", headers=headers)
    assert adv1.status_code == 200
    assert adv1.json()["status"] == "delivering"

    adv2 = client.post(f"/api/orders/{order_no}/advance", headers=headers)
    assert adv2.status_code == 200
    assert adv2.json()["status"] == "done"

    # Cannot advance past done
    adv3 = client.post(f"/api/orders/{order_no}/advance", headers=headers)
    assert adv3.status_code == 400

    # Submit review & check duplicate guard & check product reviews
    rev = client.post(
        "/api/reviews",
        headers=headers,
        json={"order_no": order_no, "product_id": 6, "rating": 5, "content": "棉质厚实舒适"},
    )
    assert rev.status_code == 201

    dup_rev = client.post(
        "/api/reviews",
        headers=headers,
        json={"order_no": order_no, "product_id": 6, "rating": 4, "content": "重复评价"},
    )
    assert dup_rev.status_code == 409

    prod_revs = client.get("/api/products/6/reviews")
    assert prod_revs.status_code == 200
    assert any(r["content"] == "棉质厚实舒适" for r in prod_revs.json()["items"])

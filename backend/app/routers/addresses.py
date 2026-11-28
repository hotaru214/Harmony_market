from typing import List

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.core.security import get_current_user
from app.db.database import get_db
from app.db.models import Address, User
from app.schemas.mall import AddressOut, AddressReq

router = APIRouter(prefix="/addresses", tags=["收货地址"])


def _addr_out(a: Address) -> AddressOut:
    return AddressOut(
        id=a.id,
        name=a.name,
        phone=a.phone,
        area=a.area,
        detail=a.detail,
        tag=a.tag,
        short_name=a.short_name,
        is_default=a.is_default,
    )


@router.get("", response_model=List[AddressOut])
def list_addresses(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    rows = (
        db.query(Address)
        .filter(Address.user_id == current_user.id)
        .order_by(Address.is_default.desc(), Address.id.asc())
        .all()
    )
    return [_addr_out(a) for a in rows]


@router.post("", response_model=AddressOut, status_code=status.HTTP_201_CREATED)
def create_address(
    req: AddressReq,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    has_existing = (
        db.query(Address).filter(Address.user_id == current_user.id).first() is not None
    )
    is_default = req.is_default or (not has_existing)
    if is_default:
        db.query(Address).filter(Address.user_id == current_user.id).update(
            {Address.is_default: False}
        )
    short_name = req.detail.strip()[:10]
    addr = Address(
        user_id=current_user.id,
        name=req.name.strip(),
        phone=req.phone.strip(),
        area=req.area.strip(),
        detail=req.detail.strip(),
        tag=req.tag.strip() or "家",
        short_name=short_name,
        is_default=is_default,
    )
    db.add(addr)
    db.commit()
    db.refresh(addr)
    return _addr_out(addr)


@router.put("/{addr_id}", response_model=AddressOut)
@router.patch("/{addr_id}", response_model=AddressOut)
def update_address(
    addr_id: int,
    req: AddressReq,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    addr = (
        db.query(Address)
        .filter(Address.id == addr_id, Address.user_id == current_user.id)
        .first()
    )
    if not addr:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="地址不存在")
    if req.is_default:
        db.query(Address).filter(Address.user_id == current_user.id).update(
            {Address.is_default: False}
        )
    addr.name = req.name.strip()
    addr.phone = req.phone.strip()
    addr.area = req.area.strip()
    addr.detail = req.detail.strip()
    addr.tag = req.tag.strip() or "家"
    addr.short_name = addr.detail[:10]
    addr.is_default = req.is_default
    db.commit()
    db.refresh(addr)
    return _addr_out(addr)


@router.delete("/{addr_id}")
def delete_address(
    addr_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    addr = (
        db.query(Address)
        .filter(Address.id == addr_id, Address.user_id == current_user.id)
        .first()
    )
    if not addr:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="地址不存在")
    db.delete(addr)
    db.commit()
    return {"deleted": addr_id}

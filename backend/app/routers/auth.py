from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.core.security import create_access_token, get_current_user, hash_password, verify_password
from app.db.database import get_db
from app.db.models import User
from app.schemas.mall import AuthResp, LoginReq, RegisterReq, SecurityToggleReq, UserOut

router = APIRouter(prefix="/auth", tags=["认证鉴权"])


def _user_out(user: User) -> UserOut:
    return UserOut(
        id=user.id,
        username=user.username,
        nickname=user.nickname,
        balance=round(user.balance, 2),
        points=user.points,
        user_auth_enabled=user.user_auth_enabled,
    )


@router.post("/register", response_model=AuthResp, status_code=status.HTTP_201_CREATED)
def register(req: RegisterReq, db: Session = Depends(get_db)):
    username = req.username.strip()
    if db.query(User).filter(User.username == username).first():
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="该用户名已被注册")
    user = User(
        username=username,
        password_hash=hash_password(req.password),
        nickname=(req.nickname or username).strip(),
        balance=8888.0,
        points=200,
        user_auth_enabled=True,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    token = create_access_token(user.id, user.username)
    return AuthResp(access_token=token, user=_user_out(user))


@router.post("/login", response_model=AuthResp)
def login(req: LoginReq, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.username == req.username.strip()).first()
    if not user or not verify_password(req.password, user.password_hash):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="用户名或密码错误")
    token = create_access_token(user.id, user.username)
    return AuthResp(access_token=token, user=_user_out(user))


@router.get("/me", response_model=UserOut)
def get_me(current_user: User = Depends(get_current_user)):
    return _user_out(current_user)


@router.put("/security", response_model=UserOut)
@router.patch("/security", response_model=UserOut)
def toggle_security(
    req: SecurityToggleReq,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    current_user.user_auth_enabled = req.user_auth_enabled
    db.commit()
    db.refresh(current_user)
    return _user_out(current_user)

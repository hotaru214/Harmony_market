# 星选商城（StarMall）后端服务

基于 **Python 3.11 + FastAPI + SQLAlchemy + SQLite** 的 RESTful 后端服务，支持游客浏览、JWT 登录鉴权、购物车同步、订单状态流转、商品评价及服务端权威算价，使用 **uv** 管理依赖与虚拟环境。

## 启动方式

```powershell
cd backend

# 首次运行或依赖变更时同步虚拟环境
uv sync

# 启动开发服务器
uv run uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

- 健康检查：`http://127.0.0.1:8000/health`
- 自动接口文档（Swagger UI）：`http://127.0.0.1:8000/docs`
- 预置演示账号：`demo` / `123456`

> 若需使用传统 `pip` 环境，也可执行 `python -m pip install -r requirements.txt` 后运行 `python -m uvicorn app.main:app --host 0.0.0.0 --port 8000`。

## 运行自动化测试

```powershell
cd backend
uv run pytest -v
```

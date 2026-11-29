# 星选商城（StarMall）—— HarmonyOS NEXT 综合电子商城

基于 **HarmonyOS NEXT（Stage 模型 / ArkTS + ArkUI，API 24）** 与 **Python 3.11 + FastAPI + SQLAlchemy + SQLite** 构建的前后端分离综合电子商城系统，涵盖“浏览、购物、登录”完整业务闭环及 `UserAuth` 安全认证、订单状态流转、商品真实评价与本地持久化等扩展能力。

---

## 目录

- [1. 项目简介与技术栈](#1-项目简介与技术栈)
- [2. 工程目录结构](#2-工程目录结构)
- [3. 环境准备](#3-环境准备)
- [4. 快速启动指南](#4-快速启动指南)
  - [4.1 启动 FastAPI 后端服务](#41-启动-fastapi-后端服务)
  - [4.2 启动模拟器并运行鸿蒙客户端](#42-启动模拟器并运行鸿蒙客户端)
  - [4.3 命令行编译与安装 HAP](#43-命令行编译与安装-hap)
- [5. 功能使用指南](#5-功能使用指南)
- [6. 核心 RESTful API 清单](#6-核心-restful-api-清单)
- [7. 测试与验证](#7-测试与验证)
- [8. 常见问题排查](#8-常见问题排查)

---

## 1. 项目简介与技术栈

### 客户端（`harmony_mall/`）
- **开发范式**：HarmonyOS Stage 模型、ArkTS 严格静态类型、MVVM 分层架构。
- **路由与框架**：`Navigation` + `NavPathStack` 管理全量二级页面，4 个主 `Tabs`（首页、分类、购物车、我的）。
- **长列表与交互**：首页采用 `TabBarsComponent`（“精选推荐”独立编写、其余品类 `ForEach` 动态配置）+ `Scroll` 嵌套 `List` + `LazyForEach`（`ListDataSource` 实现 `IDataSource`）实现分页懒加载、手势下拉刷新（`PutDownRefreshLayout`）、触底“已经到底了”提示及 `EdgeEffect.Spring` 回弹。
- **端能力集成**：
  - `@kit.NetworkKit`：统一封装 `HttpClient`，支持 Bearer Token 注入与 `401` 自动清理登录态。
  - `@kit.ArkData`：`PreferencesUtil` 本地持久化登录 Token、用户信息、搜索历史、后端服务地址及选中收货地址 ID。
  - `@kit.UserAuthenticationKit`：`UserAuthHelper` 支持指纹、人脸与锁屏口令探测；当模拟器未录入生物特征或锁屏密码时，优雅降级为应用内安全确认弹窗。

### 服务端（`backend/`）
- **技术栈**：Python 3.11 + FastAPI + SQLAlchemy + SQLite + Pydantic v2。
- **业务与安全机制**：
  - 预置 **7 个品类**（手机、数码家电、服饰穿搭、居家生活、美妆个护、零食生鲜、运动户外）共 **24 款多规格商品**及演示账号。
  - 密码采用 `PBKDF2-HMAC-SHA256` 随机盐哈希存储，受保护接口强制校验 JWT Bearer Token 并做用户级资源隔离。
  - 服务端权威算价（`app/services/pricing.py`），按数据库规格单价重算订单总额。
  - 有限状态机校验订单流转：`unpaid`（待付款）→ `pending`（待发货）→ `delivering`（配送中）→ `done`（已完成），支持取消回滚库存/余额。

---

## 2. 工程目录结构

```text
Harmony_market/
├── README.md                          # 项目总览与使用说明（本文件）
├── backend/                           # FastAPI 后端服务
│   ├── README.md                      # 后端启动与测试说明
│   ├── pyproject.toml                 # uv / PEP 621 项目与依赖配置
│   ├── uv.lock                        # uv 锁定依赖版本文件
│   ├── requirements.txt               # pip 兼容依赖清单
│   ├── app/
│   │   ├── main.py                    # FastAPI 入口、CORS 与建表/种子初始化
│   │   ├── core/                      # 配置（config.py）与 JWT/PBKDF2 安全模块（security.py）
│   │   ├── db/                        # SQLAlchemy 连接、ORM 模型与幂等种子数据（seed.py）
│   │   ├── routers/                   # auth / products / cart / favorites / addresses / orders / reviews
│   │   ├── schemas/                   # Pydantic 请求与响应契约
│   │   └── services/                  # 服务端算价与状态机规则（pricing.py）
│   └── tests/
│       └── test_mall_api.py           # 后端接口与全链路业务 pytest 用例
├── harmony_mall/                      # HarmonyOS ArkTS 客户端工程
│   ├── build-profile.json5            # 目标 SDK 6.1.1(24) 与工程构建配置
│   ├── oh-package.json5               # OHPM 依赖配置（含测试框架 @ohos/hypium）
│   ├── code-linter.json5              # ArkTS 代码规范检查规则
│   ├── AppScope/                      # 应用全局包名（com.starmall.harmony）与名称
│   └── entry/src/
│       ├── main/module.json5          # INTERNET / ACCESS_BIOMETRIC 权限与入口声明
│       ├── main/ets/
│       │   ├── common/                # ApiConfig / CommonConstants / HttpClient / PreferencesUtil / UserAuthHelper
│       │   ├── entryability/          # EntryAbility 生命周期初始化
│       │   ├── model/                 # MallModels 与 PriceCalculator
│       │   ├── viewmodel/             # MallStore 全局状态中心与 ListDataSource
│       │   ├── view/                  # HomeView / CategoryView / CartView / ProfileView 及列表组件
│       │   └── pages/                 # Index / Login / Search / GoodsDetail / Checkout / PaySuccess / Orders / OrderDetail / Address / Favorites
│       └── test/                      # LocalUnit.test.ets 单元测试
├── 文档/
│   └── 需求分析与设计文档.md          # 需求规格、架构图、E-R 图与测试方案
├── 原型设计/                          # 前期高保真交互原型（index.html）
└── doc/                               # 课程任务书、程序设计手册与参考课件
```

---

## 3. 环境准备

- **后端环境**：使用 Python 3.11 和 `pip`。也可使用 `uv` 按 [backend/uv.lock](backend/uv.lock) 安装依赖。
- **鸿蒙环境**：验证使用 DevEco Studio 6.1.1 Release、HarmonyOS SDK `6.1.1(24)` 及 Pura 90（API 24）本地模拟器。应用最低兼容版本为 API 24。IDE 内置 Node.js、JBR、`ohpm`、`hvigorw` 和 `hdc`。
- **工程路径**：请将仓库放在路径不含中文字符的目录下，例如 `D:\workspace\Harmony_market`。

---

## 4. 快速启动指南

### 4.1 启动 FastAPI 后端服务

打开 Windows PowerShell，将 `$projectRoot` 改成你的仓库目录。用 Python 3.11 创建虚拟环境，再启动后端。

```powershell
$projectRoot = 'D:\workspace\Harmony_market'
Set-Location (Join-Path $projectRoot 'backend')
py -3.11 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

也可以在 `backend` 目录使用 `uv sync --locked` 按锁文件安装依赖，再运行 `uv run uvicorn app.main:app --host 127.0.0.1 --port 8000`。

在浏览器打开 <http://127.0.0.1:8000/health>，确认返回 `{"status":"ok","service":"starmall-backend"}`。保持运行后端的窗口开着。首次启动会创建 `backend/mall.db`，并写入 7 个品类、24 件商品及演示账号 `demo` / `123456`。已有数据库在启动时会将 Mate 80 Pro 归入「手机」品类，保留原商品记录。接口文档在 <http://127.0.0.1:8000/docs>。

### 4.2 启动模拟器并运行鸿蒙客户端

1. 在 DevEco Studio 打开仓库下的 `harmony_mall` 目录，等待同步完成。
2. 从 **Tools → Device Manager** 启动 **Pura 90（API 24）** 或已安装的 API 24 手机模拟器，等它进入桌面。
3. 另开 PowerShell，将 `$devecoHome` 改成 DevEco Studio 的安装目录。运行以下命令，使模拟器能用默认地址 `http://127.0.0.1:8000` 请求 Windows 上的后端。

```powershell
$devecoHome = 'D:\DevTools\DevEcoStudio'
$hdc = Join-Path $devecoHome 'sdk\default\openharmony\toolchains\hdc.exe'
& $hdc list targets
& $hdc rport tcp:8000 tcp:8000
& $hdc fport ls
```

确认设备列表中有模拟器，并在转发表看到 `tcp:8000 tcp:8000 [Reverse]`。若同时连接了多台设备，在 `rport` 命令前加 `-t <模拟器连接标识>`。重启模拟器或 HDC 服务后，按需要重新建立转发。

4. 在 IDE 顶部选中 `entry` 和模拟器，点击 **Run**。首页加载出商品表示前后端已连通。

> 如果通过局域网让真机或模拟器连接宿主机，启动后端时将 `--host` 改成 `0.0.0.0`，再在 App 的 **我的 → 后端服务地址** 中填写宿主机局域网地址。

### 4.3 命令行编译与安装 HAP

在完成第 4.1、4.2 节的后端启动、设备连接与端口转发后，也可以用命令行安装到模拟器。新开的 PowerShell 需要重新设置两个目录变量。

```powershell
$projectRoot = 'D:\workspace\Harmony_market'
$devecoHome = 'D:\DevTools\DevEcoStudio'
$env:JAVA_HOME = Join-Path $devecoHome 'jbr'
$env:DEVECO_SDK_HOME = Join-Path $devecoHome 'sdk'
$env:Path = "$devecoHome\jbr\bin;$devecoHome\tools\node;$devecoHome\tools\ohpm\bin;$devecoHome\tools\hvigor\bin;$env:Path"
$hdc = Join-Path $devecoHome 'sdk\default\openharmony\toolchains\hdc.exe'

Set-Location (Join-Path $projectRoot 'harmony_mall')
ohpm install
hvigorw.bat --no-daemon assembleHap
$hap = Join-Path (Get-Location).Path 'entry\build\default\outputs\default\entry-default-unsigned.hap'
& $hdc install -r $hap
& $hdc shell aa start -a EntryAbility -b com.starmall.harmony
```

此处生成的未签名 HAP 用于本地模拟器。真机安装按 DevEco Studio 的调试签名流程打包。

---

## 5. 功能使用指南

### 5.1 游客免登浏览
- **首页逛逛**：查看品牌顶栏、活动 Hero 卡片、品类快捷入口、限时特惠横滑区与底部商品推荐瀑布流。
- **多品类切换、下拉刷新与懒加载**：切换“精选推荐 / 手机 / 数码家电 / 服饰穿搭 / 居家生活 / 美妆个护 / 食品运动”页签；在顶部下拉触发刷新指示条重载数据；上滑商品列表按页（每页 8 条，最多 24 条）懒加载更多商品，加载完毕后底部展示 `— 已经到底了 —` 并带回弹效果。
- **分类与搜索**：在「分类」Tab 进行 7 个品类左右联动与“综合 / 销量 / 价格从低到高”排序；在搜索页使用最近搜索（持久化）、星选热搜榜与实时关键词搜索。
- **商品详情与评价**：点击任意商品卡片查看 3 图画廊、多规格切换（价格随规格实时变化）、发货地与服务保障，以及后端聚合的真实用户评价与好评率。

### 5.2 登录 / 注册与权限拦截
- 游客状态下点击 **加购（`+` / 加入购物车）、立即购买、收藏（`♡`）、收货地址、购物车结算或订单入口**，会自动跳转至登录页，并在登录成功后自动续接挂起操作。
- **预置演示账号**：用户名 `demo` / 密码 `123456`（登录页底部提供“一键登录”快捷按钮），也可切换“注册新账号”创建独立用户（新用户默认赠送 `¥8888` 账户余额与 `200` 积分）。
- 登录态与选中地址均通过 `Preferences` 持久化，冷重启应用会自动恢复登录状态。

### 5.3 完整购物、安全支付与订单流转
1. **购物车管理**：支持单选、全选、右上角“管理”批量删除、步进器调整数量（减至 0 时弹出确认移出弹窗），底部实时统计合计与已省金额。
2. **确认订单与 `UserAuth` 安全支付**：
   - 选择收货地址（可新增/删除地址）与配送时间段（今天/明天各时段），选择“微信支付”或“账户余额”，点击 **确认支付** 或 **稍后付**（生成待付款订单）。
   - 若在「我的」中开启了 **UserAuth 支付安全认证**，支付时会探测系统指纹/人脸/锁屏口令能力；若在未设置锁屏密码的模拟器上运行，会自动弹出 **应用内安全确认** 降级弹窗。
3. **订单生命周期推进与评价**：
   - 支付成功后进入「支付成功」页，点击 **查看订单** 进入订单详情。
   - 按流程点击 **模拟发货 →**（`pending` 待发货 → `delivering` 配送中）与 **确认收货 ✓**（`delivering` → `done` 已完成）。
   - 订单完成后可对每个商品点击 **写评价 / 评价晒单** 提交 1–5 星评分与评语（后端防止同订单同商品重复评价），提交后立即可在对应商品详情页的评价区看到最新评价。

---

## 6. 核心 RESTful API 清单

| 模块 | 方法与路径 | 鉴权 | 说明 |
| :--- | :--- | :--- | :--- |
| **健康检查** | `GET /health` | 公开 | 服务连通性检查 |
| **认证鉴权** | `POST /api/auth/register`、`POST /api/auth/login` | 公开 | 注册 / 登录并签发 JWT Token |
| **用户配置** | `GET /api/auth/me`、`PUT/PATCH /api/auth/security` | 需登录 | 获取当前用户信息 / 更新 `user_auth_enabled` |
| **商品分类** | `GET /api/categories`、`GET /api/products`、`GET /api/products/{id}` | 公开 | 品类列表、分页筛选排序搜索、商品详情 |
| **商品评价** | `GET /api/products/{id}/reviews` | 公开 | 获取商品评价列表与好评率 |
| **发表评价** | `POST /api/reviews` | 需登录 | 对已完成订单商品发表 1–5 星评价 |
| **收藏管理** | `GET /api/favorites`、`POST /api/favorites/{id}/toggle` | 需登录 | 收藏列表 / 切换收藏状态 |
| **购物车** | `GET /api/cart`、`POST /api/cart/items`、`PUT/PATCH /api/cart/items/{id}`、`PUT/PATCH /api/cart/check-all`、`DELETE /api/cart/items/{id}`、`POST /api/cart/batch-delete` | 需登录 | 购物车增删改选与服务端合计计算 |
| **收货地址** | `GET /api/addresses`、`POST /api/addresses`、`PUT/PATCH /api/addresses/{id}`、`DELETE /api/addresses/{id}` | 需登录 | 收货地址查询、新增、更新与删除 |
| **订单管理** | `POST /api/orders`、`GET /api/orders`、`GET /api/orders/{no}`、`POST /api/orders/{no}/pay`、`POST /api/orders/{no}/cancel`、`POST /api/orders/{no}/advance` | 需登录 | 创建订单、查询、支付、取消与状态流转推进 |

---

## 7. 测试与验证

商城题的组件实现、页面流程和验收步骤见[商品列表代码说明](文档/商品列表代码说明.md)。

### 后端自动化测试

从仓库根目录运行以下命令。

```powershell
cd backend
uv run pytest -v
```
测试套件（`tests/test_mall_api.py`）使用独立的临时 SQLite 数据库，覆盖游客访问拦截、搜索排序与评价、用户注册隔离及下单/流转/评价完整链路。

### 鸿蒙端构建与单元测试
- **全量编译检查**：`hvigorw.bat --no-daemon assembleHap`
- **本地单元测试**：`entry/src/test/LocalUnit.test.ets` 覆盖 `PriceCalculator` 算价与格式化及 `ListDataSource` 重载/追加逻辑，可在 DevEco Studio 中直接右键运行该测试套件。

---

## 8. 常见问题排查

1. **客户端提示“无法连接商城后端服务”**
   - 先在 Windows 上打开 `http://127.0.0.1:8000/health`，确认后端可用。
   - 再用 `& $hdc fport ls` 确认模拟器的反向端口转发仍然存在，必要时按第 4.2 节重新配置。
2. **`hvigorw` 报错 `Invalid project path` 或 `spawn java ENOENT`**
   - 确保工程路径不含中文字符，且命令行环境中已配置 `JAVA_HOME`（指向 DevEco Studio 内置 `jbr`）和内置 `tools\node`（Node 18）。
3. **模拟器支付时未弹出指纹/锁屏认证窗口**
   - 属正常兼容降级行为：新建的模拟器默认未录入锁屏口令或生物特征（`UserAuth` 返回 `12500010`），应用会自动切换为“应用内安全确认”弹窗完成结算；如在真机或已设置锁屏密码的设备上运行，将直接拉起系统认证弹窗。

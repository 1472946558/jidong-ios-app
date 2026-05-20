# TreeHole iOS MVP 启动包

## 项目定位

做一款 iOS 原生匿名倾诉社交 App，对标“树洞”类产品的核心体验，但不直接复制对方品牌、视觉资产和文案。

## 当前产物

- `2026-05-14-project-card.md`：项目卡
- `2026-05-14-prd.md`：MVP 产品需求
- `2026-05-14-tech-architecture.md`：iOS 原生技术方案
- `2026-05-14-task-breakdown.md`：任务拆解与分支矩阵
- `ios/TreeHole.xcodeproj`：iOS 原生工程
- `backend/`：最小可部署 API 服务
- `docker-compose.yml`：自有域名部署入口
- `08_go_live/`：上线资料

## 默认假设

- 平台一期只做 iPhone，不做 iPad。
- 客户端采用 `Swift + SwiftUI`。
- 服务端与管理后台为单独工程，本目录先定义边界，不直接实现。
- 一期先做匿名发帖、浏览、评论、私聊入口、举报、审核闭环。
- App Store 上线前必须接入内容审核与用户举报机制。

## 本地运行

### 启动后端

```bash
cd /Users/xiaoliao/Desktop/openclaw/workspace/projects/treehole-ios-mvp
TREEHOLE_ENABLE_DEMO_SEED=false AUTH_CODE_DEBUG_RESPONSE_ENABLED=true docker compose up -d treehole-mysql treehole-api
```

默认监听：

```text
http://127.0.0.1:8787
```

启动前需要先准备数据库，例如：

```bash
docker compose up -d treehole-mysql
AUTH_CODE_DEBUG_RESPONSE_ENABLED=true UNIVERSAL_LOGIN_CODE=888888 TREEHOLE_ENABLE_DEMO_SEED=true docker compose up -d --build treehole-api
```

本地后端使用 Flyway 自动迁移，不需要单独执行 `db:migrate`。如果没有接入真实短信通道，可以临时打开 `AUTH_CODE_DEBUG_RESPONSE_ENABLED=true` 和 `UNIVERSAL_LOGIN_CODE=888888`，让 `request-code` 返回固定验证码，仅用于开发调试；正式环境不要开启。

本地起服务后，建议至少跑一次烟测：

```bash
./scripts/smoke_test.sh http://127.0.0.1:8787
./scripts/two_account_smoke.sh http://127.0.0.1:8787
```

### 启动 iOS

- 打开 [TreeHole.xcodeproj](/Users/xiaoliao/Desktop/openclaw/workspace/projects/treehole-ios-mvp/ios/TreeHole.xcodeproj)
- 运行 `TreeHole` scheme
- Debug 默认读取 `http://127.0.0.1:8787/api/v1/`

## 自有域名部署

```bash
cd /Users/xiaoliao/Desktop/openclaw/workspace/projects/treehole-ios-mvp
cp .env.example .env
vim .env
docker compose up -d --build
```

部署资料见：

- [DEPLOYMENT_PROFILE.md](/Users/xiaoliao/Desktop/openclaw/workspace/projects/treehole-ios-mvp/08_go_live/DEPLOYMENT_PROFILE.md)
- [GO_LIVE_SOP.md](/Users/xiaoliao/Desktop/openclaw/workspace/projects/treehole-ios-mvp/08_go_live/GO_LIVE_SOP.md)
- [DELIVERY_GAP_REPORT.md](/Users/xiaoliao/Desktop/openclaw/workspace/projects/treehole-ios-mvp/08_go_live/DELIVERY_GAP_REPORT.md)
- [CLIENT_DEMO_RECORDING_RUNBOOK.md](/Users/xiaoliao/Desktop/openclaw/workspace/projects/treehole-ios-mvp/08_go_live/CLIENT_DEMO_RECORDING_RUNBOOK.md)
- `scripts/deploy_prod.sh`
- `scripts/smoke_test.sh`
- `scripts/two_account_smoke.sh`
- `scripts/reset_demo_data.sh`

当前服务默认使用：

```text
MySQL 8.0
```

数据库数据会持久化到 Docker volume `treehole_mysql_data`。

环境分层：

- 本地开发：复制 `.env.local.example`
- 预发 / TestFlight 联调：复制 `.env.example`
- 预发 / 正式默认禁止：演示种子、调试验证码回显、万能验证码

## 当前上线能力

- 手机号验证码登录 / 注册
- `bootstrap / 发帖 / 点赞 / 评论 / 举报` 已接鉴权
- 验证码支持随机生成、60 秒限频、10 分钟有效、登录后一次性失效
- MySQL migration、本地烟测、Docker Compose 演练已通过
- Caddy 反代和健康检查已接

## 建议下一步

1. 接入真实短信服务商，并配置 `SMS_WEBHOOK_URL`。
2. 接举报、审核、敏感词和内容风控。
3. 加正式账号资料编辑、会话治理和注销。
4. 把 Debug 的本地 API 地址换成你的正式域名。

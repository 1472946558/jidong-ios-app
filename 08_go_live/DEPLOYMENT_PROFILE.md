# Jidong Deployment Profile

## 基本信息

- 项目：`悸动 - 同城交友 / 情感陪伴`
- 类型：`iOS + API`
- 推荐部署方式：`docker-compose + Caddy/Nginx 直接域名反代`
- 当前阶段：`演示环境可部署，iOS 可切正式联调`

## 服务器与域名

- 服务器公网 IP：`8.163.54.124`
- SSH 登录用户：`root`
- 服务器口令：`不写入仓库，请使用当前 root 运维口令`
- 主域名：`del.social.meteor-x.com`
- API Base URL：`http://del.social.meteor-x.com`
- 当前协议：`HTTP`

## 端口

- `80`：公网 HTTP 入口，由 `Caddy / nginx` 接入
- `127.0.0.1:8787`：宿主机本地 API 监听，供 `nginx` 反代
- `127.0.0.1:13306`：宿主机本地 MySQL 维护端口

## 环境变量

- `TREEHOLE_DOMAIN`：公网主域名，当前为 `del.social.meteor-x.com`
- `TREEHOLE_CORS_ORIGIN`：允许访问 API 的来源，当前建议为 `http://del.social.meteor-x.com`
- `MYSQL_DATABASE / MYSQL_USER / MYSQL_PASSWORD / MYSQL_ROOT_PASSWORD`：正式数据库配置
- `TREEHOLE_ENABLE_DEMO_SEED`：生产环境建议设为 `false`

## 持久化

- 数据库：`MySQL 8.0`
- 持久化：Docker volume `jidong_mysql_data`
- 作用：保存账号、会话、动态、评论、关注关系、举报数据

## 发布命令

```bash
cd /opt/social/jidong
cp .env.example .env
vim .env
./scripts/deploy_prod.sh
docker-compose logs -f treehole-api
```

## Smoke Test

```bash
./scripts/smoke_test.sh http://del.social.meteor-x.com
```

## 当前风险

- 当前已经切到 MySQL 持久化，具备正式数据库架构骨架。
- 仍需继续补审核后台、风控策略、备份与监控，才能达到完整商用标准。
- 还未接审核服务、鉴权续签、可观测性与告警。
- iOS 真机上线前，需要补用户协议、隐私政策、举报闭环与真实审核能力。

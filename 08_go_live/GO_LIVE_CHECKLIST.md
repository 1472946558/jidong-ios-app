# TreeHole MVP Go Live Checklist

- [ ] 服务器已安装 Docker / Docker Compose
- [ ] 域名已解析到服务器公网 IP
- [ ] `.env` 已填写真实 `TREEHOLE_DOMAIN`
- [ ] `.env` 使用发布安全模板：`APP_ENVIRONMENT=preprod|production`、`AUTH_CODE_DEBUG_RESPONSE_ENABLED=false`、`UNIVERSAL_LOGIN_CODE=`、`TREEHOLE_ENABLE_DEMO_SEED=false`
- [ ] `.env` 已填写真实 `MYSQL_DATABASE / MYSQL_USER / MYSQL_PASSWORD / MYSQL_ROOT_PASSWORD`
- [ ] `docker compose up -d --build` 已成功
- [ ] `https://域名/health` 返回 `ok: true`
- [ ] `./scripts/smoke_test.sh https://域名` 已完整通过
- [ ] iOS `TREEHOLE_API_BASE_URL` 已切到正式域名
- [ ] 真机验证首页、发帖、消息、设备下线四条主路径
- [ ] 真实短信回执、真实 APNs token 注册、测试推送留档已完成
- [ ] TestFlight / 审核资料已备齐：`Beta App Description`、`Feedback Email`、审核账号、审核说明
- [ ] 演示前已执行 `./scripts/reset_demo_data.sh`
- [ ] 已按客户场景准备好录屏脚本
- [ ] 已记录当前版本与回滚点

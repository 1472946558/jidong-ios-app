# 悸动 Go Live SOP

## 目标

把悸动 API 部署并维持在自有服务器域名下，为 iOS 客户端提供稳定接口。

## 上线前检查

- 公网地址已确认：`https://del.social.meteor-x.com`
- 服务器可登录：`ssh root@8.163.54.124`
- 宿主机 Java 服务正常：`systemctl status jidong-backend --no-pager`
- 宿主机 MySQL 正常
- 反代路由已存在：`del.social.meteor-x.com -> 127.0.0.1:8787`，并已完成 TLS 证书部署
- 已完成 `./scripts/smoke_test.sh https://del.social.meteor-x.com`
- iOS Release `TREEHOLE_API_BASE_URL` 已指向 `https://del.social.meteor-x.com/api/v1/`
- `.env` 已确认关闭万能验证码、调试验证码回显、演示种子
- 已准备真实短信通道、真实推送 token 注册与测试推送路径
- 已准备 TestFlight 必需信息：`Beta App Description`、`Feedback Email`

## 上线步骤

1. 登录服务器：`ssh root@8.163.54.124`
2. 进入部署目录：`cd /opt/social/jidong`
3. 同步代码或上传新的 jar / 资源文件
4. 重启服务：`systemctl restart jidong-backend`
5. 本机健康检查：`curl -fsS http://127.0.0.1:8787/health`
6. 公网健康检查：`curl -fsS https://del.social.meteor-x.com/health`
7. 执行公网烟测：`./scripts/smoke_test.sh https://del.social.meteor-x.com`
8. 用 iOS 真机完成一轮真实短信登录、发现、发布、评论、举报、设备下线、token 注册与测试推送验收
9. 记录审核所需账号、测试手机号、审核说明和异常回滚点

## 推荐命令

```bash
ssh root@8.163.54.124 "systemctl status jidong-backend --no-pager"
ssh root@8.163.54.124 "systemctl restart jidong-backend"
ssh root@8.163.54.124 "journalctl -u jidong-backend -n 200 --no-pager"
ssh root@8.163.54.124 "curl -fsS http://127.0.0.1:8787/health"
./scripts/smoke_test.sh https://del.social.meteor-x.com
```

## 对外演示

- 演示前先执行 `./scripts/reset_demo_data.sh` 清空旧数据。
- 录屏脚本见 [CLIENT_DEMO_RECORDING_RUNBOOK.md](/Users/xiaoliao/Desktop/openclaw/workspace/projects/treehole-ios-mvp/08_go_live/CLIENT_DEMO_RECORDING_RUNBOOK.md)。

## 回滚

1. 回到上一版可用 jar 或代码目录
2. 执行 `systemctl restart jidong-backend`
3. 重新执行 `/health` 与公网 smoke test
4. 若只是数据问题，不要清库，优先保留 `MySQL` 数据后回滚应用层

## 当前结论

当前版本的目标不是“演示可跑”，而是“可进预发 / 可送 TestFlight”。

不应对外宣称“正式商用最终版”的原因：

- 真实短信通道未接
- 审核后台与审核说明还未收口
- 风控与敏感词还需按发布态再验一轮
- 备份、监控、告警未收口

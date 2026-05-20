# TreeHole Release Hardening Command Center

更新时间：2026-05-20

目标只有一句话：主干从“可编译”提升到“可进预发 / 可送 TestFlight”。

## 冲刺规则

- 停止新功能开发，只做 release-hardening。
- 所有 PR 必须走 protected branch + required checks。
- 先过三道门：环境分层、验证码后门、认证会话安全。
- 任一工作包 24 小时没有新证据，或连续 2 次 CI 失败且没有恢复计划，直接升级处理。

## A-F 工作包

| 工作包 | 目标 | Owner 关注点 | 当前门槛 |
| --- | --- | --- | --- |
| A. 环境分层 | 本地 / 预发 / 正式配置分层，危险开关不能带进预发 | HTTPS、CORS、演示种子、万能验证码 | P0 |
| B. 短信真通道 | 真实验证码发送、回执留档、失败回退明确 | provider 可用性、日志证据 | P0 |
| C. 认证会话安全 | token 不明文存储、设备会话可见、支持 revoke / logout-all | 审计、设备治理、异常会话处置 | P0 |
| D. 推送真链路 | 真机 token 注册、provider 发送、测试推送留档 | APNs 注册、服务端回执 | P0 |
| E. 审核说明与测试资源 | 审核账号、测试资源、非显性功能说明齐备 | Apple 审核说明、演示路径 | P0 |
| F. 预发 Go/No-Go | 统一检查 required checks、真短信、真推送、TestFlight 信息 | 可否进入预发 / TestFlight | P0 |

## 节奏

| 节奏 | 频率 | 只看什么 |
| --- | --- | --- |
| 异步日报 | 每天上午 | 是否有新增阻塞、证据链接是否齐 |
| 15 分钟站会 | 每天一次 | 只看 P0/P1，谁卡住、谁决策 |
| 中期验收 | 第 2 天末 | A/B/C 是否过半 |
| 合并验收 | 每个 PR 时 | 是否满足完成定义与 required checks |
| 预发 Go/No-Go | 全部 Review 后 | 可否进入真短信、真推送、TestFlight |

## 统一回报模板

```yaml
work_package:
status:
done_today:
evidence_links:
blockers:
next_eta:
```

## 完成定义

- 环境：`APP_ENVIRONMENT` 明确，预发 / 正式禁用调试验证码、万能验证码、演示种子。
- 后端：会话支持当前设备识别、设备列表、单设备撤销、退出当前设备、退出全部设备。
- iOS：设备安全页走真实接口，不再展示本地伪造会话。
- CI：至少包含 `backend-test`、`release-hardening-audit`、`ios-build`。
- 预发：真实短信、真实推送、审核账号、审核说明、`Beta App Description`、`Feedback Email` 全部就绪。

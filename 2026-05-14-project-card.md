# 项目卡

```json
{
  "project_name": "TreeHole iOS MVP",
  "project_type": "ios",
  "client": "新社交项目",
  "business_goal": "上线一款匿名倾诉与轻社交 App，验证内容供给、互动留存和付费可能性",
  "delivery_scope": "iOS 客户端 MVP + 后端接口边界 + 审核闭环定义",
  "tech_stack": [
    "Swift 5.9+",
    "SwiftUI",
    "iOS 16+",
    "SPM",
    "REST API",
    "APNs"
  ],
  "deadline": "待确认",
  "budget_level": "unknown",
  "source_materials": [
    "口头需求：仿树洞 App",
    "本次启动包文档"
  ],
  "risk_level": "high",
  "owner_agent": "controller",
  "status": "intake"
}
```

## 结论

- 可以开工，但属于 `可开工但有风险`。
- 风险不在 iOS 开发本身，而在匿名社交的内容治理、冷启动和审核合规。

## 成功定义

- 用户可匿名发帖、浏览、评论、点赞、举报。
- 管理端或审核接口可对违规内容下架。
- App 有基础新消息提醒与互动提醒。
- 首批用户可形成最小内容循环：`发布 -> 被看见 -> 被互动 -> 再次发布`。

## 本期范围

- iOS 原生客户端
- 用户登录
- 匿名身份体系
- 树洞广场
- 发帖与评论
- 消息中心
- 举报与屏蔽
- 内容审核状态回流

## 明确不做

- Android
- 复杂实时语音房
- 直播
- 长视频
- 群聊
- 创作者商业化系统

## 关键风险

1. 匿名社交强依赖审核与风控，否则上线风险高。
2. 冷启动内容不足会直接影响留存。
3. “仿树洞”只能对标核心机制，不能照搬品牌与 UI。

# TreeHole iOS MVP 技术方案

## 1. 技术结论

结论：`可开工但有风险`

原因：

- iOS 原生实现难度中等，`SwiftUI` 足够支撑 MVP。
- 真正高风险在服务端审核、消息、风控和上架合规。

## 2. 客户端技术栈

- 语言：`Swift 5.9+`
- UI：`SwiftUI`
- 最低系统：`iOS 16`
- 并发：`async/await`
- 包管理：`SPM`
- 架构：`MVVM + Service Layer`
- 图片加载：优先系统能力，第三方库后补
- 持久化：`UserDefaults + Keychain`，如后期复杂再加 `SwiftData`

## 3. iOS 客户端模块拆分

### App 基础层

- `AppEntry`
- `Router`
- `DependencyContainer`
- `Theme`
- `Network`
- `Logger`

### 业务模块

- `Auth`
- `Feed`
- `PostComposer`
- `PostDetail`
- `Comment`
- `NotificationCenter`
- `Profile`
- `ReportBlock`
- `Settings`

### 通用能力

- 登录态管理
- 图片选择与上传
- 举报弹窗
- 审核状态提示
- 空态 / 错误态 / 骨架屏

## 4. 建议页面结构

`TabBar` 三栏足够：

1. `广场`
2. `消息`
3. `我的`

发帖入口建议使用广场页悬浮按钮，而不是单独占一个 Tab。

## 5. 服务端能力边界

首期至少需要以下服务：

- 用户与登录服务
- 内容服务：帖子、评论、点赞、收藏
- 审核服务：敏感词、图片审核、人工复核状态
- 举报服务
- 消息通知服务
- 埋点与运营后台

## 6. 接口建议

### Auth

- `POST /auth/apple-login`
- `POST /auth/sms-login`
- `GET /me`

### Feed

- `GET /posts/recommended`
- `GET /posts/latest`
- `GET /posts/{id}`
- `POST /posts`
- `DELETE /posts/{id}`

### Comment

- `GET /posts/{id}/comments`
- `POST /posts/{id}/comments`
- `POST /comments/{id}/reply`

### Interaction

- `POST /posts/{id}/like`
- `POST /posts/{id}/favorite`

### Moderation

- `POST /reports`
- `POST /blocks/users/{id}`
- `GET /moderation/posts/{id}/status`

### Notifications

- `GET /notifications`
- `POST /notifications/read`

## 7. 数据模型建议

### UserSummary

- `id`
- `displayName`
- `avatarURL`
- `treeholeCode`
- `isBlocked`

### Post

- `id`
- `author`
- `content`
- `emotionTag`
- `createdAt`
- `likeCount`
- `commentCount`
- `isLiked`
- `isFavorited`
- `moderationStatus`

### Comment

- `id`
- `postId`
- `author`
- `content`
- `replyTo`
- `createdAt`
- `moderationStatus`

## 8. 审核与合规

这是本项目的 P0，不是附属功能。

- 文本发布前做敏感词过滤。
- 图片如开放上传，必须接第三方图片审核。
- 举报原因标准化，保留审计日志。
- 对“自伤、自杀、未成年人、暴力、色情、违法”内容设置高优先级风控。

App Store 维度要重点关注：

- 用户生成内容 `UGC` 审核机制
- 举报入口是否清晰
- 屏蔽用户能力是否可用
- 用户协议和隐私政策是否完整

## 9. 推送与消息

- 使用 `APNs`
- 首期只做离线推送与站内消息
- 推送类型：评论、回复、点赞、系统通知
- 私聊若本期不上，可先不做实时 `WebSocket`

## 10. 埋点建议

- `login_success`
- `feed_view`
- `post_publish_click`
- `post_publish_success`
- `comment_submit_success`
- `post_like_success`
- `report_submit_success`
- `notification_open`

## 11. 开发顺序建议

1. 搭建 iOS 脚手架与基础路由
2. 完成登录态和 Tab 结构
3. 完成广场列表与详情页
4. 完成发帖与评论
5. 完成消息中心
6. 完成举报、屏蔽、审核状态
7. 接埋点、推送和收尾

## 12. 风险

1. 若没有现成后端，客户端首周应全部基于 mock 数据推进。
2. 若要上架中国区或高合规区，审核与备案要求要提前确认。
3. 若一期就加私聊，服务端复杂度会明显上升。

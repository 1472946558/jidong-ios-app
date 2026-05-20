# 悸动 / 树洞生产闭环缺口矩阵（按页面 + 按接口）

更新时间：2026-05-15

## 目标说明

这份矩阵不是“演示版完成清单”，而是按 **生产业务闭环** 审视当前仓库的真实状态。

结论先说：

- 当前仓库已经具备一套 **可演示的前台产品形态**
- 当前仓库已经具备一套 **部分真实联调的后端**
- 但距离“100% 还原树洞线上生产业务”仍然存在明显缺口
- 当前最缺的是：`账号体系扩展`、`权限与定位回流`、`会员后端`、`分身后端`、`实时私信`、`审核风控闭环`、`运营后台`

---

## 一、当前真实后端能力盘点

### 已存在的真实接口

- `GET /api/v1/bootstrap`
- `GET /api/v1/feed/latest`
- `GET /api/v1/feed/recommended`
- `GET /api/v1/feed/nearby`
- `GET /api/v1/notes/receive`
- `GET /api/v1/notes/received`
- `POST /api/v1/auth/request-code`
- `POST /api/v1/auth/login`
- `PATCH /api/v1/me/profile`
- `POST /api/v1/me/avatar`
- `POST /api/v1/posts`
- `POST /api/v1/posts/{postId}/like`
- `POST /api/v1/posts/{postId}/comments`
- `POST /api/v1/users/{userId}/follow`
- `POST /api/v1/reports`
- `GET /api/v1/contacts/{userId}/messages`
- `POST /api/v1/contacts/{userId}/messages`
- `POST /api/v1/interactions/{interactionId}/read`
- `PUT /api/v1/contacts/{userId}/nickname`

### 已存在的真实数据表

- `users`
- `verification_codes`
- `sessions`
- `posts`
- `post_comments`
- `post_likes`
- `user_follows`
- `notifications`
- `reports`
- `direct_messages`
- `contact_nicknames`
- `user_blocks`
- `user_status_flags`
- `note_receipts`

### 当前后端已经覆盖的真实规则

- 短信验证码登录
- 首次登录自动建号
- 资料更新
- 头像上传
- 最新 / 推荐 / 同城 feed 拉取
- 树洞收一条
- 收件盒
- 发帖 / 点赞 / 评论 / 关注
- 私信读取 / 私信发送
- 互动已读
- 基础敏感词拦截
- 发帖 / 评论 / 私信基础频控
- 用户封禁 / 聊天封禁 / 拉黑校验

---

## 二、按页面缺口矩阵

| 页面 | 当前状态 | 已真实联调 | 当前主要缺口 | 优先级 |
| --- | --- | --- | --- | --- |
| 登录/注册 | 仅短信验证码登录，UI 已成型 | `request-code`、`login` | 缺注册完成态、账号找回、多方式登录、设备管理 | P0 |
| 完善资料 | 基础资料已联调 | `me/profile`、`me/avatar` | 缺首次建号强约束、头像审核、资料审核状态回流 | P0 |
| 定位引导 | 仅前台引导，未真实回流 | 无 | 缺定位权限状态上报、经纬度上报、城市反查、附近推荐基线 | P0 |
| 通知引导 | 仅本地状态 | 无 | 缺通知权限回流、push token 绑定、服务端消息通道 | P0 |
| 树洞首页 | 可用，已接 feed 与收一条 | `bootstrap`、`feed/*`、`notes/receive` | 缺生产派发策略、配额校验、互动关系转化规则 | P0 |
| 发一条 | 已可发 | `POST /posts` | 缺图片/多媒体、内容审核状态、草稿箱 | P1 |
| 收件盒 | 已可读 | `GET /notes/received` | 缺服务端隐藏/归档、已查看状态、分页 | P1 |
| 树洞详情 | 已接评论/点赞/举报 | `like`、`comments`、`reports` | 缺评论分页、详情专用接口、服务端管理动作 | P1 |
| 会员页 | 主要是本地演示权益 | 无真实会员接口 | 缺套餐、订单、订阅、恢复购买、过期、服务端校验 | P0 |
| 在线/附近/推荐/超级推荐 | 结构有 | `feed/recommended`、`feed/nearby` 只能部分代用 | 缺真正用户推荐池、附近排序、超级推荐池、会员 gating | P0 |
| 用户详情 | 主要前台状态 | 无专用接口 | 缺用户详情 API、封面/资料展示范围、可见性规则 | P1 |
| 私信页 | 基础真实联调 | `conversation`、`sendMessage` | 缺图片/语音/已读回执同步/会话列表 API/推送/实时 | P0 |
| 快捷语 | 本地句库 | 无 | 缺后台配置、AB 版本、频道关联 | P2 |
| 求助列表 | 前台结构有，底层复用 posts | 部分复用 `feed`、`posts` | 缺求助独立模型、分类、排序、曝光策略 | P0 |
| 求助详情 | 前台结构有 | 部分复用评论/举报 | 缺独立详情、评论分页、已解决状态、我的管理状态回流 | P0 |
| 发布求助 | 前台已做 | 目前本质仍是复用发帖 | 缺求助独立创建接口、附图、附言、分类字段 | P0 |
| 分身首页 | 前台可演示 | 无 | 缺分身身份、分身资料、分身内容池、分身收件池 | P0 |
| 分身资料 | 本地状态 | 无 | 缺分身资料接口、分身头像上传、分身审核 | P0 |
| 我的 | 已成型 | `bootstrap` 部分带回资料 | 缺服务端汇总统计、真实反馈状态、会员状态、注销状态 | P1 |
| 反馈/建议 | 当前本地记录 | 无 | 缺工单提交、工单状态流转、处理结果回流 | P0 |
| 注销账户 | 当前本地申请 | 无 | 缺服务端销户申请、撤回、审核、最终销毁 | P0 |
| 隐私政策/协议 | 正式静态页 | 无需接口 | 缺线上配置版本/生效时间管理 | P2 |

---

## 三、按接口缺口矩阵

### A. 账号体系

#### 已有

- `POST /auth/request-code`
- `POST /auth/login`

#### 必补

- `POST /auth/register`
- `POST /auth/password-login`
- `POST /auth/forgot-password/request`
- `POST /auth/forgot-password/confirm`
- `POST /auth/logout`
- `GET /auth/session`
- `GET /me/devices`
- `DELETE /me/devices/{deviceId}`

### B. 权限与设备链

#### 当前缺失

- `PATCH /me/client-context`
  - 同步定位权限、通知权限、相机权限、相册权限
  - 同步经纬度、城市、设备信息、push token
- `GET /me/client-context`
- `POST /me/push-token`

### C. 推荐与附近

#### 当前已有但能力不足

- `GET /feed/recommended`
- `GET /feed/nearby`

#### 必补

- `GET /discover/users/online`
- `GET /discover/users/nearby`
- `GET /discover/users/recommended`
- `GET /discover/users/super-recommended`
- `POST /me/location`
- `GET /discover/config`

### D. 会员与支付

#### 当前完全缺失

- `GET /membership/plans`
- `GET /membership/status`
- `POST /membership/orders`
- `POST /membership/receipt/verify`
- `POST /membership/restore`
- `GET /membership/activities`

### E. 分身

#### 当前完全缺失

- `GET /clone/profile`
- `PUT /clone/profile`
- `POST /clone/avatar`
- `GET /clone/feed`
- `POST /clone/posts`
- `GET /clone/received`
- `POST /clone/receive`
- `GET /clone/interactions`

### F. 私信系统

#### 当前已有

- `GET /contacts/{userId}/messages`
- `POST /contacts/{userId}/messages`

#### 必补

- `GET /contacts/conversations`
- `POST /contacts/{userId}/messages/image`
- `POST /contacts/{userId}/messages/audio`
- `POST /contacts/{userId}/read`
- `POST /contacts/{userId}/block`
- `DELETE /contacts/{userId}/block`
- `GET /im/ws-token` 或 `GET /im/sse-token`
- `POST /me/push-token`

### G. 求助

#### 当前主要缺失

- `GET /help/posts`
- `GET /help/posts/{postId}`
- `POST /help/posts`
- `PATCH /help/posts/{postId}`
- `POST /help/posts/{postId}/resolve`
- `POST /help/posts/{postId}/reopen`
- `GET /me/help/posts`
- `GET /help/posts/{postId}/comments`

### H. 树洞专有

#### 当前已有但能力不足

- `GET /notes/receive`
- `GET /notes/received`

#### 必补

- `GET /me/posts`
- `GET /me/received-notes`
- `POST /notes/received/{receiptId}/view`
- `POST /notes/received/{receiptId}/archive`
- `GET /posts/{postId}`
- `GET /posts/{postId}/comments`

### I. 审核与风控

#### 当前仅有基础敏感词和状态位

- `reports`
- `user_status_flags`

#### 必补

- `GET /me/reports`
- `POST /me/feedback`
- `GET /me/feedback`
- `POST /me/delete-account-requests`
- `GET /me/delete-account-requests`
- `POST /me/delete-account-requests/{id}/revoke`
- 审核后台接口组
- 风控命中记录接口组

### J. 运营后台

#### 当前缺失

- 快捷语配置接口
- 会员套餐配置接口
- 推荐池运营接口
- 内容审核面板接口
- 投诉工单面板接口
- 用户封禁/解封接口

---

## 四、按数据层缺口矩阵

### 当前已有表

- `users`
- `sessions`
- `verification_codes`
- `posts`
- `post_comments`
- `post_likes`
- `user_follows`
- `notifications`
- `reports`
- `direct_messages`
- `contact_nicknames`
- `user_blocks`
- `user_status_flags`
- `note_receipts`

### 必补表

- `user_client_contexts`
- `user_push_tokens`
- `membership_plans`
- `membership_orders`
- `membership_receipts`
- `user_memberships`
- `clone_profiles`
- `clone_posts`
- `clone_receipts`
- `help_posts`
- `help_post_comments`
- `feedback_tickets`
- `delete_account_requests`
- `quick_phrase_templates`
- `recommendation_buckets`
- `moderation_events`
- `audit_logs`

---

## 五、推荐分阶段实施顺序

### P0 基础设施阶段

1. `客户端权限/定位上下文`
2. `账号体系补齐`
3. `会员后端骨架`
4. `求助独立模型`
5. `分身独立模型`

### P1 生产交互阶段

1. `会话列表 + 已读同步 + 推送 token`
2. `评论分页 / 详情专用接口`
3. `我的反馈 / 注销申请真实工单`
4. `真实附近排序与推荐池`

### P2 运营后台阶段

1. `快捷语配置`
2. `会员运营`
3. `审核工单`
4. `推荐池运营`
5. `封禁和风控面板`

---

## 六、当前最现实的开发结论

如果目标是“今天就把现有演示版继续往生产版推进”，最合理的起点不是先改 UI，而是先把下面三条打通：

1. `权限/定位/设备上下文`  
   这是附近、推荐、通知、onboarding 真回流的前提。

2. `会员真实后端骨架`  
   这是会员页、超级推荐、分身、收一条配额、私信限制从“本地演示”转成“服务端裁决”的前提。

3. `求助与分身独立模型`  
   这是把当前“复用 posts 的演示实现”升级成真正生产业务的前提。

---

## 七、当前这一轮要先落地的第一刀

本轮优先补：

- `user_client_contexts` 表
- `PATCH /me/client-context`
- `GET /me/client-context`
- iOS `TreeHoleService` 对应接口
- onboarding / 我的页 对应状态回流

这层落地后，再接 `附近能力`、`通知 token`、`推荐策略` 才不会反复返工。

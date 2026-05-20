# 悸动 App API 清单

日期：`2026-05-15`

版本：`API V2 草案`

基准地址：

```text
http://del.social.meteor-x.com/api/v1/
```

## 1. 设计原则

- 所有需要登录的接口都走 `Authorization: Bearer <token>`
- 所有写接口返回明确的 `success / message / data`
- 所有分页接口统一支持 `cursor + limit`
- 所有会员受限接口要返回明确错误码

建议错误码：

- `AUTH_REQUIRED`
- `AUTH_INVALID`
- `PROFILE_INCOMPLETE`
- `LOCATION_REQUIRED`
- `MEMBERSHIP_REQUIRED`
- `CONTENT_BLOCKED`
- `RATE_LIMITED`
- `NOT_FOUND`
- `FORBIDDEN`

## 2. 认证与会话

### `POST /auth/login`

登录或注册

请求：

```json
{
  "account": "user@example.com",
  "password": "******",
  "agreementAccepted": true
}
```

返回：

```json
{
  "token": "jwt-or-session-token",
  "isNewUser": true,
  "profileCompleted": false,
  "user": {
    "id": "u_123",
    "nickname": "喜欢安",
    "avatarUrl": "https://...",
    "gender": "female",
    "age": 18,
    "city": "深圳市",
    "membershipTier": "free"
  }
}
```

### `POST /auth/logout`

登出当前设备。

### `POST /auth/forgot-password`

找回密码。

### `GET /me`

获取当前用户资料、会员状态、权限状态。

## 3. 主资料

### `PUT /me/profile`

请求：

```json
{
  "nickname": "喜欢安",
  "avatarUrl": "https://...",
  "gender": "female",
  "age": 18,
  "city": "深圳市"
}
```

### `POST /me/avatar`

上传主头像，`multipart/form-data`。

### `DELETE /me/account`

注销账户。

## 4. 分身

### `GET /me/clone-profile`

获取分身资料与启用状态。

### `POST /me/clone-profile`

首次创建分身资料。

请求：

```json
{
  "nickname": "晚风",
  "avatarUrl": "https://...",
  "gender": "female",
  "age": 20
}
```

### `PUT /me/clone-profile`

更新分身资料。

### `GET /clone/home`

分身首页聚合数据：

- 是否已开启
- 分身资料
- 可用发布次数
- 可用收一条次数

### `POST /clone/notes`

分身发布悄悄话。

### `POST /clone/receive`

分身收一条。

### `GET /clone/inbox`

分身收件历史。

## 5. 树洞

### `GET /treehole/home`

首页聚合数据。

返回建议包含：

- 当前用户主资料
- 今日剩余 `发一条` 次数
- 今日剩余 `收一条` 次数
- 首页推荐内容

### `POST /treehole/notes`

发布悄悄话。

请求：

```json
{
  "content": "今天有点想找个人说说话",
  "identityMode": "main"
}
```

### `POST /treehole/receive`

随机领取一条内容。

请求：

```json
{
  "identityMode": "main"
}
```

返回：

```json
{
  "item": {
    "noteId": "n_001",
    "content": "有些话憋在心里很久了",
    "authorProfile": {
      "profileId": "p_321",
      "nickname": "晚岛",
      "avatarUrl": "https://..."
    },
    "receivedAt": "2026-05-15T10:00:00Z"
  }
}
```

### `GET /treehole/inbox`

获取已领取历史。

### `GET /treehole/notes/{noteId}`

获取树洞详情。

## 6. 会员用户池

### `GET /members/online`

在线用户列表。

参数：

- `cursor`
- `limit`

### `GET /members/nearby`

附近用户列表。

参数：

- `cursor`
- `limit`
- `city`

可能返回：

```json
{
  "code": "MEMBERSHIP_REQUIRED",
  "message": "开通会员后可查看附近用户"
}
```

### `GET /members/recommended`

推荐用户列表。

### `GET /members/super-recommended`

超级推荐用户列表。

### `GET /users/{userId}`

获取用户详情。

返回字段建议：

- `id`
- `nickname`
- `avatarUrl`
- `gender`
- `age`
- `city`
- `bio`
- `identityMode`
- `allowDirectMessage`

## 7. 私信与会话

### `GET /conversations`

会话列表。

### `POST /conversations`

发起会话。

请求：

```json
{
  "targetUserId": "u_456",
  "sourceType": "member_list",
  "identityMode": "main"
}
```

### `GET /conversations/{conversationId}/messages`

获取消息列表。

### `POST /conversations/{conversationId}/messages`

发送消息。

请求：

```json
{
  "content": "你好，想和你聊聊"
}
```

### `PUT /conversations/{conversationId}/remark`

更新会话备注。

### `POST /conversations/{conversationId}/read`

标记已读。

## 8. 快捷语

### `GET /phrases/groups`

获取快捷语分组。

### `GET /phrases`

参数：

- `type=opening|share|comfort|ending`

返回：

```json
{
  "items": [
    {
      "id": "p_1",
      "type": "opening",
      "content": "你好，能听听我的故事吗？"
    }
  ]
}
```

## 9. 求助

### `GET /help/posts`

获取求助列表。

参数：

- `category=all|personal|work|campus|public`
- `cursor`
- `limit`

### `POST /help/posts`

发布求助。

请求：

```json
{
  "content": "最近有点烦，想找个人聊聊",
  "images": [
    "https://..."
  ],
  "appendix": "附言（选填）",
  "category": "personal"
}
```

### `GET /help/posts/{postId}`

获取求助详情。

### `DELETE /help/posts/{postId}`

删除自己的求助。

## 10. 举报 / 反馈 / 建议

### `POST /reports`

统一举报接口。

请求：

```json
{
  "targetType": "help_post",
  "targetId": "hp_123",
  "category": "fraud",
  "description": "疑似诱导转账"
}
```

### `POST /feedback`

通用反馈接口。

请求：

```json
{
  "category": "suggestion",
  "description": "希望增加更多快捷语"
}
```

## 11. 会员与支付

### `GET /membership/status`

获取会员状态。

返回：

```json
{
  "tier": "monthly",
  "isActive": true,
  "expiresAt": "2026-06-15T00:00:00Z",
  "capabilities": {
    "unlimitedDirectMessage": true,
    "unlimitedReceive": true,
    "unlimitedHelpPost": true,
    "cloneEnabled": true,
    "superRecommend": false
  }
}
```

### `GET /membership/products`

获取可售套餐。

### `POST /membership/verify-receipt`

校验 Apple IAP 回执。

### `POST /membership/restore`

恢复购买。

## 12. 上传

### `POST /media/upload`

上传求助图片、树洞图片、头像。

返回：

```json
{
  "url": "https://..."
}
```

## 13. 聚合接口建议

为了降低客户端组装成本，建议保留两个聚合接口：

### `GET /bootstrap`

建议包含：

- 登录态
- 主资料
- 会员状态
- 分身状态
- 未读私信数
- 树洞首页摘要

### `GET /app/config`

建议包含：

- 隐私政策 URL
- 用户协议 URL
- 快捷语是否启用
- 会员文案配置
- 举报分类配置

## 14. 数据表建议

- `users`
- `user_profiles`
- `clone_profiles`
- `treehole_notes`
- `treehole_receipts`
- `help_posts`
- `help_post_images`
- `conversations`
- `messages`
- `membership_orders`
- `membership_status`
- `reports`
- `feedback_items`
- `phrase_templates`
- `app_configs`

## 15. 接口开发优先级

### P0

- `/auth/login`
- `/me`
- `/me/profile`
- `/me/avatar`
- `/treehole/home`
- `/treehole/notes`
- `/treehole/receive`
- `/treehole/inbox`
- `/me/clone-profile`
- `/members/online`
- `/members/nearby`
- `/members/recommended`
- `/members/super-recommended`
- `/users/{userId}`
- `/conversations`
- `/conversations/{conversationId}/messages`
- `/phrases`
- `/help/posts`
- `/reports`
- `/membership/status`
- `/membership/products`
- `/membership/verify-receipt`

### P1

- `/feedback`
- `/membership/restore`
- `/conversations/{conversationId}/remark`
- `/treehole/notes/{noteId}`
- `/help/posts/{postId}`

### P2

- 更多运营配置
- 黑名单 / 拉黑
- 聊天图片

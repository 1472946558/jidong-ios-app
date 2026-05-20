# TreeHole iOS MVP 任务拆解

## 一级模块

- 产品定义
- UI/UX 设计
- iOS 客户端
- Backend 服务端
- 审核与合规
- QA 验证

## 任务清单

```yaml
task_id: T-20260514-001
title: 输出 TreeHole MVP PRD 并锁定本期范围
module: 产品定义
owner: pm-agent
priority: P0
input:
  - 口头需求：仿树洞 App
output:
  - PRD
  - 页面清单
  - 验收口径
done_definition:
  - P0/P1 范围明确
  - 私聊是否本期明确
blocked_by: []
parallel_with:
  - T-20260514-002
not_in_scope:
  - 视觉稿细化
risks:
  - 产品边界漂移
```

```yaml
task_id: T-20260514-002
title: 产出匿名社交 App 的 UI 基线与首页/详情/发帖稿
module: UIUX
owner: uiux-agent
priority: P0
input:
  - MVP PRD
output:
  - Figma 首页
  - Figma 帖子详情
  - Figma 发帖页
done_definition:
  - 三个核心页面可直接交付 iOS
blocked_by:
  - T-20260514-001
parallel_with:
  - T-20260514-003
not_in_scope:
  - 后台管理端
risks:
  - 视觉风格反复修改
```

```yaml
task_id: T-20260514-003
title: 搭建 iOS 原生脚手架与 Tab 主框架
module: iOS 客户端
owner: ios-agent
priority: P0
input:
  - MVP PRD
  - 技术方案
output:
  - Xcode 工程
  - TabBar
  - 基础路由
  - mock 数据框架
done_definition:
  - App 可启动
  - 三栏结构可跳转
blocked_by:
  - T-20260514-001
parallel_with:
  - T-20260514-004
not_in_scope:
  - 真接口联调
risks:
  - 设计稿未定时要先用占位 UI
```

```yaml
task_id: T-20260514-004
title: 定义后端 API 与审核服务边界
module: Backend 服务端
owner: backend-agent
priority: P0
input:
  - MVP PRD
  - 技术方案
output:
  - API 文档
  - 数据表草案
  - 审核状态流转说明
done_definition:
  - 登录/发帖/评论/举报接口可供联调
blocked_by:
  - T-20260514-001
parallel_with:
  - T-20260514-003
not_in_scope:
  - 运营后台全部页面
risks:
  - 审核服务供应商未选型
```

```yaml
task_id: T-20260514-005
title: 完成广场、帖子详情、发帖、评论四条核心链路
module: iOS 客户端
owner: ios-agent
priority: P0
input:
  - Figma 核心页面
  - API 文档
output:
  - SwiftUI 页面代码
  - 自测步骤
done_definition:
  - 发布帖子成功
  - 帖子详情可展示评论
  - 评论可提交
blocked_by:
  - T-20260514-002
  - T-20260514-004
parallel_with:
  - T-20260514-006
not_in_scope:
  - 私聊
risks:
  - 审核状态回流晚于 UI 开发
```

```yaml
task_id: T-20260514-006
title: 完成举报、屏蔽、审核状态展示
module: 审核与合规
owner: ios-agent
priority: P0
input:
  - 审核接口
output:
  - 举报流程
  - 黑名单流程
  - 审核中/失败状态页
done_definition:
  - 用户可举报帖子和评论
  - 审核状态可被看见
blocked_by:
  - T-20260514-004
parallel_with:
  - T-20260514-005
not_in_scope:
  - 后台人工审核台
risks:
  - 上架合规不通过
```

```yaml
task_id: T-20260514-007
title: 完成消息中心与推送联调
module: iOS 客户端
owner: ios-agent
priority: P1
input:
  - 通知接口
  - APNs 配置
output:
  - 消息列表页
  - 已读逻辑
  - 推送展示
done_definition:
  - 评论通知可展示
  - 点赞通知可展示
blocked_by:
  - T-20260514-004
parallel_with: []
not_in_scope:
  - 实时聊天
risks:
  - 推送证书与环境配置延误
```

```yaml
task_id: T-20260514-008
title: 输出 QA 用例并做真机主路径回归
module: QA 验证
owner: qa-agent
priority: P0
input:
  - iOS 可运行包
  - 验收口径
output:
  - QA 测试单
  - PASS/FAIL 报告
done_definition:
  - 登录、发帖、评论、举报四条主路径验收完成
blocked_by:
  - T-20260514-005
  - T-20260514-006
parallel_with:
  - T-20260514-007
not_in_scope:
  - Android 回归
risks:
  - 推送与审核依赖外部环境
```

## 分支执行矩阵

| Agent | 分支 | 可修改范围 | 禁止修改范围 | 合并条件 |
|---|---|---|---|---|
| PM | `codex/treehole/pm/prd` | `docs/prd` | `ios-src` | PRD 通过 |
| UIUX | `codex/treehole/uiux/core-pages` | `design` | 后端接口 | Figma 基线通过 |
| iOS | `codex/treehole/ios/mvp-shell` | `ios-src` | 审核服务实现 | App 可启动 |
| Backend | `codex/treehole/backend/api-v1` | `backend` | iOS UI | API 可联调 |
| QA | `codex/treehole/qa/mvp-regression` | `docs/qa` | 业务代码 | 报告完成 |

## 建议排期

1. 第 1 周：PRD、Figma、iOS 脚手架、API 草案
2. 第 2 周：广场、详情、发帖、评论
3. 第 3 周：消息、举报、审核状态、联调
4. 第 4 周：QA 回归、性能优化、提审准备

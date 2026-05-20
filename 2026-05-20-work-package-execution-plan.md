# TreeHole A-H 工作包执行计划

日期：`2026-05-20`

## 1. 结论

按廖总给定的 `A-H` 工作包推进。

当前仓库的并行原则不是“按业务想象拆”，而是“按真实文件归属拆”：

- `A` 线独占 iOS 共享壳层与网络层骨架，后续 `B/C/D/E` 不直接改这些共享文件。
- `F` 线先完成 Auth/Profile/JWT 契约，`G` 再接内容 API，`H` 最后接部署与审核后台最小版。
- `G` 和 `H` 不提前抢 `F` 的认证文件；它们按依赖顺序接力，避免多人同时改同一组 Java 主文件。

## 2. 原因

当前项目里最容易发生 Codex 冲突的文件不是页面文件，而是这些共享文件：

- iOS 共享层：
  - `ios/TreeHole/App/AppStore.swift`
  - `ios/TreeHole/App/TreeHoleService.swift`
  - `ios/TreeHole/App/RootTabView.swift`
  - `ios/TreeHole/App/AppRouter.swift`
  - `ios/TreeHole/Models/SocialModels.swift`
  - `ios/TreeHole/Features/Jidong/JidongSupportViews.swift`
- Java 共享层：
  - `backend/src/main/java/com/openclaw/jidong/controller/ApiController.java`
  - `backend/src/main/java/com/openclaw/jidong/model/ApiPayloads.java`
  - `backend/src/main/java/com/openclaw/jidong/service/JidongService.java`

所以真正能并行的是页面层和后端阶段，不是所有线程同时乱改共享骨架。

## 3. 工作包与边界

### A 线程

- 负责人：`iOS / Codex`
- 主要产物：`Theme`、组件库、`Tab` 壳、路由壳、网络层骨架
- 依赖：无
- 允许修改：
  - `ios/TreeHole/App/*`
  - `ios/TreeHole/DesignSystem/*`
  - `ios/TreeHole/Features/Jidong/JidongSharedComponents.swift`
  - `ios/TreeHole/Features/Jidong/JidongShellViews.swift`
  - `ios/TreeHole/Models/SocialModels.swift`
- 禁止修改：
  - `ios/TreeHole/Features/Feed/*`
  - `ios/TreeHole/Features/Contacts/*`
  - `ios/TreeHole/Features/Profile/*`
  - `ios/TreeHole/Features/Jidong/JidongHelpViews.swift`
  - `ios/TreeHole/Features/Jidong/JidongCloneViews.swift`
  - `ios/TreeHole/Features/Jidong/JidongMembershipViews.swift`
  - `ios/TreeHole/Features/Jidong/JidongMeViews.swift`
- 产出边界：
  - 登录前 / 登录后 / 权限教育 / ready 四态路由壳
  - `Tab` 容器与全局主题统一
  - `TreeHoleService` 继续作为唯一网络入口

### B 线程

- 负责人：`iOS / Codex`
- 主要产物：完善资料页、登录后路由、权限教育页
- 依赖：`A`、`F`
- 允许修改：
  - `ios/TreeHole/App/JidongOnboardingFlowView.swift`
  - `ios/TreeHole/Features/Profile/ProfileView.swift`
  - `ios/TreeHole/App/ProfileLocationService.swift`
- 禁止修改：
  - `A` 线程共享文件
  - 所有 Java 文件
- 产出边界：
  - 资料完善页闭环
  - 权限教育页内容与跳转
  - 只消费 `A/F` 暴露好的状态，不改网络层契约

### C 线程

- 负责人：`iOS / Codex`
- 主要产物：广场流、内容卡片、发布页、悄悄话入口
- 依赖：`A`、`G`、`H`
- 允许修改：
  - `ios/TreeHole/Features/Feed/FeedView.swift`
  - `ios/TreeHole/Features/Feed/ReceivedNotesView.swift`
  - `ios/TreeHole/Features/Feed/JidongReceiveResultView.swift`
  - `ios/TreeHole/Features/Composer/ComposerView.swift`
  - `ios/TreeHole/Features/Jidong/JidongTreeholeViews.swift`
- 禁止修改：
  - `A` 线程共享文件
  - `JidongSupportViews.swift`
  - 所有 Java 文件
- 产出边界：
  - 广场列表、详情卡片、评论入口
  - 发布页 UI 与提交态
  - 悄悄话入口与收一条入口

### D 线程

- 负责人：`iOS / Codex`
- 主要产物：快捷语、求助中心、反馈表单
- 依赖：`A`、`G`
- 允许修改：
  - `ios/TreeHole/Features/Jidong/JidongCloneViews.swift`
  - `ios/TreeHole/Features/Jidong/JidongCloneStorage.swift`
  - `ios/TreeHole/Features/Jidong/JidongHelpViews.swift`
- 禁止修改：
  - `A` 线程共享文件
  - `JidongSupportViews.swift`
  - 所有 Java 文件
- 产出边界：
  - 快捷语页
  - 求助中心列表 / 详情 / 发布
  - 反馈表单只接已有壳，不改共享输入组件

### E 线程

- 负责人：`iOS / Codex`
- 主要产物：我的页、编辑资料、设置、黑名单、会员入口
- 依赖：`A`、`F`、`H`
- 允许修改：
  - `ios/TreeHole/Features/Jidong/JidongMeViews.swift`
  - `ios/TreeHole/Features/Jidong/JidongNotificationSettingsView.swift`
  - `ios/TreeHole/Features/Jidong/JidongBlacklistView.swift`
  - `ios/TreeHole/Features/Jidong/JidongDeviceSecurityView.swift`
  - `ios/TreeHole/Features/Jidong/JidongLegalViews.swift`
  - `ios/TreeHole/Features/Jidong/JidongMembershipViews.swift`
- 禁止修改：
  - `A` 线程共享文件
  - `ProfileView.swift` 之外的资料结构契约
  - 所有 Java 文件
- 产出边界：
  - 我的页信息聚合
  - 设置页、黑名单、通知、设备安全入口
  - 会员入口与会员页跳转

### F 线程

- 负责人：`Java / Codex`
- 主要产物：`Auth`、`Profile`、`JWT`、用户资料 API
- 依赖：无
- 允许修改：
  - `backend/src/main/java/com/openclaw/jidong/controller/ApiController.java`
  - `backend/src/main/java/com/openclaw/jidong/model/ApiPayloads.java`
  - `backend/src/main/java/com/openclaw/jidong/service/JidongService.java`
  - `backend/migrations/*`（如确有必要）
- 禁止修改：
  - 所有 iOS 文件
  - `deploy/*`
  - `docker-compose.yml`
- 产出边界：
  - 登录 / 注册 / 重置密码继续可用
  - 登录返回 JWT 风格 token 结构
  - `GET /me/profile` 与 `PATCH /me/profile`
  - `B/E/G` 只依赖它的 API，不反向改它的认证实现

### G 线程

- 负责人：`Java / Codex`
- 主要产物：广场、悄悄话、私信、快捷语 API
- 依赖：`F`
- 允许修改：
  - `backend/src/main/java/com/openclaw/jidong/controller/ApiController.java`
  - `backend/src/main/java/com/openclaw/jidong/model/ApiPayloads.java`
  - `backend/src/main/java/com/openclaw/jidong/service/JidongService.java`
  - `backend/migrations/*`
- 禁止修改：
  - 所有 iOS 文件
  - `deploy/*`
- 产出边界：
  - `posts / feed / notes / conversations / phrases` 骨架
  - 只在 `F` 合并后继续追加，不抢先改认证段落

### H 线程

- 负责人：`DevOps / Codex`
- 主要产物：`Nginx`、`HTTPS`、部署脚本、审核/举报后台最小版
- 依赖：`G`
- 允许修改：
  - `deploy/*`
  - `docker-compose.yml`
  - `.env.example`
  - `scripts/*`
  - `08_go_live/*`
  - 必要的审核 / 举报后台最小接口文件
- 禁止修改：
  - iOS 文件
  - `F` 线程认证实现
- 产出边界：
  - 域名反代与 HTTPS
  - 部署脚本
  - 举报 / 审核最小后台闭环
  - 提测 / 上线资料

## 4. 七天推进节奏

### 第一天

- `A` 和 `F` 开工
- 目标：
  - 设计系统与路由壳收口
  - 网络层骨架收口
  - JWT 登录返回结构定下来
  - 用户资料 API 定下来

### 第二天

- `B`、`C`、`E` 开工
- 目标：
  - `Tab` 壳稳定跑通
  - 资料页与权限教育页可走假数据
  - 广场列表和我的页能消费假数据

### 第三天

- `G`、`H` 开工
- 目标：
  - `posts / profile / phrases / report` API 骨架齐
  - HTTPS 与部署脚本起好

### 第四天

- iOS 接真接口
- 目标：
  - 广场、我的、快捷语联调

### 第五天

- 目标：
  - 发布页、求助页、举报、黑名单联调

### 第六天

- 目标：
  - 悄悄话 / 私信最小可用
  - 通知 `token` 上报

### 第七天

- 目标：
  - 提测
  - 自测
  - 修崩溃
  - 准备 `TestFlight`

## 5. 执行规则

1. `A` 没合并前，`B/C/D/E` 不直接改共享壳层文件。
2. `F` 没合并前，`G` 不提前改认证与资料契约。
3. `G` 没合并前，`H` 不假定举报 / 审核接口已经存在。
4. 每条线程交付时必须附带：
   - 修改文件列表
   - 验收步骤
   - 风险边界
   - 明确写出“没有改哪些共享文件”
5. 任何跨线程新字段、新接口、新枚举，先收口到 `A` 或 `F` 的 owner 再放给下游。

## 6. 当前 Day1 开工线

- 正在执行：`A`、`F`
- 下一批待命：`B`、`C`、`E`
- 等 `F` 后再开：`G`
- 等 `G` 后再开：`H`

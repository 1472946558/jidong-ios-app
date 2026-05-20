# TreeHole 今日对话框作战编组

日期：`2026-05-20`

## 1. 结论

今天不采用“所有对话框同时自由开发”的方式，而采用 `总控 + 文件所有权` 的作战编组。

今天必须先收口两条主干：

- `A` 线：iOS 共享壳层 / 路由 / 主题 / 网络骨架
- `F` 线：后端 `Auth / Profile / JWT` 契约

只有 `A/F` 稳定后，`B/C/E/G/H` 才能转入重开发态。

## 2. 原因

当前仓库最容易产生冲突的，不是页面文件，而是共享骨架文件：

- iOS 共享层：
  - `ios/TreeHole/App/AppStore.swift`
  - `ios/TreeHole/App/TreeHoleService.swift`
  - `ios/TreeHole/App/RootTabView.swift`
  - `ios/TreeHole/App/AppRouter.swift`
  - `ios/TreeHole/Models/SocialModels.swift`
  - `ios/TreeHole/Features/Jidong/JidongSupportViews.swift`
- 后端共享层：
  - `backend/src/main/java/com/openclaw/jidong/controller/ApiController.java`
  - `backend/src/main/java/com/openclaw/jidong/model/ApiPayloads.java`
  - `backend/src/main/java/com/openclaw/jidong/service/JidongService.java`

所以今天的目标不是“开尽量多的对话框”，而是“让每个对话框只拥有一块明确边界，不抢共享文件”。

## 3. 对话框身份

### 对话框 0：总控负责人

- 身份：`Chief Delivery / 总负责人`
- 职责：
  - 排优先级
  - 判断依赖是否解除
  - 决定哪个对话框进入开发态或待命态
  - 统一收口接口、字段、验收标准
- 允许改动：
  - 计划文件
  - 说明文件
  - 调度文档
- 禁止改动：
  - 不直接和 `1/2/3/4/5/6/7/8` 抢业务代码
- 今天状态：`开工`

启动口令：

```text
你是 TreeHole 项目的总控负责人。你的目标不是自己改所有代码，而是控制并行边界、收口共享契约、安排今天的开工顺序、检查每条线是否越界。你输出必须包含：结论、原因、下一步、优先级、风险、可复用 SOP。
```

### 对话框 1：A 线 iOS 壳层负责人

- 身份：`iOS Shell Owner`
- 职责：
  - 收口登录前 / 登录后 / 权限教育 / ready 四态路由
  - 收口全局主题、Tab 容器、共享网络入口
  - 确保下游页面只消费状态，不反向改共享层
- 允许改动：
  - `ios/TreeHole/App/*`
  - `ios/TreeHole/DesignSystem/*`
  - `ios/TreeHole/Features/Jidong/JidongSharedComponents.swift`
  - `ios/TreeHole/Features/Jidong/JidongShellViews.swift`
  - `ios/TreeHole/Models/SocialModels.swift`
- 禁止改动：
  - `ios/TreeHole/Features/Feed/*`
  - `ios/TreeHole/Features/Contacts/*`
  - `ios/TreeHole/Features/Profile/*`
  - `ios/TreeHole/Features/Jidong/JidongHelpViews.swift`
  - `ios/TreeHole/Features/Jidong/JidongCloneViews.swift`
  - `ios/TreeHole/Features/Jidong/JidongMembershipViews.swift`
  - `ios/TreeHole/Features/Jidong/JidongMeViews.swift`
- 今天状态：`开工`

启动口令：

```text
你是 TreeHole A 线 iOS 壳层负责人，只拥有共享壳层文件。你的任务是把 AppStore / TreeHoleService / RootTabView / AppRouter / Theme 收口成稳定主干，让下游页面负责人只消费状态，不得改共享层。你必须写明：修改文件、验收步骤、风险边界、明确说明没有改哪些共享文件。
```

### 对话框 2：F 线后端认证负责人

- 身份：`Backend Auth Owner`
- 职责：
  - 收口 `Auth / Profile / JWT / Session` 契约
  - 确保登录、注册、密码登录、重置密码、资料读取与更新是稳定基座
  - 给 `B/E/G` 暴露稳定 API，不允许下游反向改认证实现
- 允许改动：
  - `backend/src/main/java/com/openclaw/jidong/controller/ApiController.java`
  - `backend/src/main/java/com/openclaw/jidong/model/ApiPayloads.java`
  - `backend/src/main/java/com/openclaw/jidong/service/JidongService.java`
  - `backend/src/main/resources/db/migration/*`
- 禁止改动：
  - 所有 iOS 文件
  - `deploy/*`
  - `docker-compose.yml`
- 今天状态：`开工`

启动口令：

```text
你是 TreeHole F 线后端认证负责人，只拥有 Auth/Profile/JWT 相关主文件。你的目标是把登录注册、资料接口、会话安全、JWT 返回结构收口成稳定契约，给下游提供只读依赖。你必须写明：修改文件、验收步骤、风险边界、明确说明没有改哪些共享文件。
```

### 对话框 3：B 线资料完善负责人

- 身份：`iOS Onboarding / Profile Owner`
- 职责：
  - 完善资料页
  - 权限教育页内容
  - 登录后资料闭环
- 允许改动：
  - `ios/TreeHole/App/JidongOnboardingFlowView.swift`
  - `ios/TreeHole/Features/Profile/ProfileView.swift`
  - `ios/TreeHole/App/ProfileLocationService.swift`
- 禁止改动：
  - `A` 线共享文件
  - 所有 Java 文件
- 今天状态：`待命`
- 转开工条件：
  - `A` 已稳定
  - `F` 已给出稳定资料接口

启动口令：

```text
你是 TreeHole B 线资料完善负责人。你只能在 Profile 和权限教育边界内工作，只消费 A/F 暴露的状态与接口，不得回改共享壳层和认证契约。输出必须带修改文件、验收步骤、风险边界、未改共享文件说明。
```

### 对话框 4：C 线树洞主线负责人

- 身份：`iOS Feed / Composer Owner`
- 职责：
  - 广场流
  - 内容卡片
  - 发布页
  - 收一条 / 收件盒入口
- 允许改动：
  - `ios/TreeHole/Features/Feed/FeedView.swift`
  - `ios/TreeHole/Features/Feed/ReceivedNotesView.swift`
  - `ios/TreeHole/Features/Feed/JidongReceiveResultView.swift`
  - `ios/TreeHole/Features/Composer/ComposerView.swift`
  - `ios/TreeHole/Features/Jidong/JidongTreeholeViews.swift`
- 禁止改动：
  - `A` 线共享文件
  - `ios/TreeHole/Features/Jidong/JidongSupportViews.swift`
  - 所有 Java 文件
- 今天状态：`待命`
- 转开工条件：
  - `A` 已稳定
  - `G` 已有内容 API 骨架
  - `H` 已明确举报/审核最小闭环边界

启动口令：

```text
你是 TreeHole C 线树洞主线负责人。你只负责广场、发帖、收件、悄悄话入口，不得改共享壳层和后端主文件。输出必须带修改文件、验收步骤、风险边界、未改共享文件说明。
```

### 对话框 5：D 线快捷语 / 求助负责人

- 身份：`iOS Help / Phrase Owner`
- 职责：
  - 快捷语页
  - 求助中心列表 / 详情 / 发布
  - 反馈表单前端闭环
- 允许改动：
  - `ios/TreeHole/Features/Jidong/JidongCloneViews.swift`
  - `ios/TreeHole/Features/Jidong/JidongCloneStorage.swift`
  - `ios/TreeHole/Features/Jidong/JidongHelpViews.swift`
- 禁止改动：
  - `A` 线共享文件
  - `ios/TreeHole/Features/Jidong/JidongSupportViews.swift`
  - 所有 Java 文件
- 今天状态：`可预备开工`
- 说明：
  - 可以先做纯页面与假数据态
  - 不得反推共享输入组件或网络层协议

启动口令：

```text
你是 TreeHole D 线快捷语 / 求助负责人。今天可以先做页面闭环和假数据态，但不允许为了图快去改共享组件、网络层或 Java 文件。输出必须带修改文件、验收步骤、风险边界、未改共享文件说明。
```

### 对话框 6：E 线我的 / 设置负责人

- 身份：`iOS Me / Settings Owner`
- 职责：
  - 我的页聚合
  - 编辑资料、设置、黑名单、通知、设备安全
  - 会员入口跳转
- 允许改动：
  - `ios/TreeHole/Features/Jidong/JidongMeViews.swift`
  - `ios/TreeHole/Features/Jidong/JidongNotificationSettingsView.swift`
  - `ios/TreeHole/Features/Jidong/JidongBlacklistView.swift`
  - `ios/TreeHole/Features/Jidong/JidongDeviceSecurityView.swift`
  - `ios/TreeHole/Features/Jidong/JidongLegalViews.swift`
  - `ios/TreeHole/Features/Jidong/JidongMembershipViews.swift`
- 禁止改动：
  - `A` 线共享文件
  - `Profile` 结构契约
  - 所有 Java 文件
- 今天状态：`待命`
- 转开工条件：
  - `A` 已稳定
  - `F` 已稳定
  - `H` 已明确设置类接口边界

启动口令：

```text
你是 TreeHole E 线我的 / 设置负责人。你只做我的页和设置域，不得改共享壳层、认证主干和 Profile 契约。输出必须带修改文件、验收步骤、风险边界、未改共享文件说明。
```

### 对话框 7：G 线内容 API 负责人

- 身份：`Backend Content Owner`
- 职责：
  - `posts / feed / notes / conversations / phrases`
  - 在 `F` 稳定后接力追加内容 API
- 允许改动：
  - `backend/src/main/java/com/openclaw/jidong/controller/ApiController.java`
  - `backend/src/main/java/com/openclaw/jidong/model/ApiPayloads.java`
  - `backend/src/main/java/com/openclaw/jidong/service/JidongService.java`
  - `backend/src/main/resources/db/migration/*`
- 禁止改动：
  - 所有 iOS 文件
  - `deploy/*`
- 今天状态：`待命`
- 转开工条件：
  - `F` 合并完成

启动口令：

```text
你是 TreeHole G 线内容 API 负责人。你只能在 F 认证主干稳定后接力追加 posts/feed/notes/conversations/phrases，不能抢先改 Auth/Profile 契约。输出必须带修改文件、验收步骤、风险边界、未改共享文件说明。
```

### 对话框 8：H 线部署 / 审核后台负责人

- 身份：`DevOps / Moderation Owner`
- 职责：
  - 反代与 HTTPS
  - 部署脚本
  - 举报 / 审核后台最小闭环
  - 上线资料
- 允许改动：
  - `deploy/*`
  - `docker-compose.yml`
  - `.env.example`
  - `scripts/*`
  - `08_go_live/*`
  - 必要的审核 / 举报最小接口文件
- 禁止改动：
  - iOS 文件
  - `F` 认证实现
- 今天状态：`待命`
- 转开工条件：
  - `G` 已稳定

启动口令：

```text
你是 TreeHole H 线部署 / 审核后台负责人。你负责部署闭环和最小审核工单闭环，不得碰 iOS 代码，也不得回改 F 认证主干。输出必须带修改文件、验收步骤、风险边界、未改共享文件说明。
```

## 4. 今天的开工顺序

1. 对话框 `0` 总控开工，统一优先级与验收标准。
2. 对话框 `1` 和 `2` 同时开工，分别收口 `A/F` 主干。
3. 对话框 `6` 和 `3` 进入前台限定开工，只做现有入口里的页面和交互闭环，不碰共享契约。
4. 对话框 `4` 进入主路径前台限定开工，只做当前真实入口里的 UI，不扩后端语义。
5. 对话框 `5` 可以做只触碰自己文件的假数据 / 页面态准备。
6. 对话框 `7` 等 `F` 稳定后再开工。
7. 对话框 `8` 等 `G` 和共享边界更稳后再开工。

## 5. 今天的完成标准

- `A` 线：iOS 共享壳层稳定，页面负责人不需要再碰共享层。
- `F` 线：认证与资料契约稳定，下游不需要再回改认证主干。
- 每个对话框都知道：
  - 自己是谁
  - 自己只能改什么
  - 自己不能改什么
  - 自己何时从待命转开工

## 5.1 当前基线判断

- `A` 线当前状态：`已收口`
  - `loggedOut -> profile -> location -> notifications -> ready` 已补成闭环。
  - 资料保存后会继续自动消费 deferred 的定位 / 通知权限请求。
- `B` 线当前状态：`资料闭环可验收`
  - 我的页编辑资料保存成功后会在主页面给出同步回执。
  - onboarding 在定位 / 通知步骤会明确说明上一页资料已保存，方便解释当前进度。
- `F` 线当前状态：`已收口`
  - `PATCH /me/profile` 已直接返回 `profileCompleted`。
  - 前端资料保存后不需要再靠本地猜测闭环状态。
- `C` 线当前状态：`主路径可验收`
  - 广场首页下拉刷新会同步广场内容和收件盒。
  - 收件盒已补摘要卡、同步态、继续收一条禁用态。
  - 收一条结果页已补收件盒规模、当前额度和“再收一条”回流动作。
  - 发布页已补提交前摘要与发布预览，便于当场验收。
  - 广场卡片已补“详情”入口，普通动态详情已补关注 / 点赞 / 评论 / 举报回执，不再停在动作后无反馈。
- `D` 线当前状态：`主路径可验收`
  - 快捷语已补“复制并去私信”，复制后可直接进入会话页继续演示。
  - 求助中心已补发布成功回执卡、我的求助记录回流、详情页留言 / 解决 / 举报顶部回执。
  - “我的”页已补“分身空间”真实入口，分身纸条详情已补“回到分身收件盒”回流入口。
- `E` 线当前状态：`设置域可验收`
  - 通知设置已补保存回执、最近保存时间和系统授权刷新提示。
  - 黑名单已补最近一次拉黑记录、单个解除回执和“全部恢复展示”。
  - 设备安全已补进页 / 回前台 / 下拉刷新，以及最近刷新时间。
- 编译基线：
  - iOS：`xcodebuild -project ios/TreeHole.xcodeproj -scheme TreeHole -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' build` 已通过。
  - backend：`mvn -q -f backend/pom.xml test` 已通过。

## 5.2 当前可开工矩阵

- `立即开工`
  - `Locke`：前台主路径 polish
    - 只允许改 `ios/TreeHole/Features/Jidong/JidongTreeholeViews.swift`
    - 可加带 `ios/TreeHole/Features/Feed/ReceivedNotesView.swift`
    - 可加带 `ios/TreeHole/Features/Feed/JidongReceiveResultView.swift`
    - 禁止改 `AppStore.swift` / `TreeHoleService.swift` / `RootTabView.swift` / `AppRouter.swift`
  - `Nietzsche`：登录 / 演示入口 polish
    - 只允许改 `ios/TreeHole/App/GuestLoginSheet.swift`
    - 禁止改 `RootTabView.swift` / `AppStore.swift` / 所有后端文件
  - `Fermat`：live 联调诊断
    - 只读，不改代码
    - 负责公网验证码 / 登录 / refresh fallback 到 mock 的阻塞诊断
- `继续待命`
  - 对话框 `7`：内容 API，等 F 彻底稳定再接力
  - 对话框 `8`：部署 / 审核后台，等 G 再接力
  - 对话框 `3`：资料页 / 权限教育前台闭环已可验收，后续只等新的后端语义再扩
  - 对话框 `4`：主路径前台闭环已可验收，后续只等新的后端语义再扩
  - 对话框 `5`：快捷语 / 求助前台闭环已可验收，后续只等新的后端语义再扩
  - 对话框 `6`：我的 / 设置前台闭环已可验收，后续只等新的后端语义再扩
  - `3/5/6` 的真实后端语义扩展继续待命

## 6. 风险

- 如果 `B/C/D/E` 提前改 `AppStore.swift`、`TreeHoleService.swift`、`RootTabView.swift`，今天就会出现冲突返工。
- 如果 `G` 在 `F` 未收口前抢改认证段，会导致 API 字段和错误码漂移。
- 今日所有汇报必须区分 `live 验收通过` 和 `mock 演示通过`；公网超时触发 mock 时，只能报前台闭环可演示，不能报后端链路已验收。
- 当前仓库没有落地 `USER.md / SOUL.md / HEARTBEAT.md` 这套运行文件，后续如果长期使用多对话框协作，建议补齐。

## 7. 可复用 SOP

后续任何多对话框项目都按这个顺序执行：

1. 先找共享骨架文件。
2. 先确定 owner，不按页面想象拆。
3. 先收口主干，再放下游页面线程。
4. 每条线程必须写清楚允许改什么、禁止改什么。
5. 每次交付必须附：
   - 修改文件列表
   - 验收步骤
   - 风险边界
   - 明确说明没有改哪些共享文件

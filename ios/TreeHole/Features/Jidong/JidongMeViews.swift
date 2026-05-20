import SwiftUI

struct JidongMeView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("jidong.membership.tier") private var membershipRaw = JidongMembershipTier.free.rawValue

    @State private var actionBanner: String?

    private var membershipTier: JidongMembershipTier {
        JidongMembershipTier(rawValue: membershipRaw) ?? .free
    }

    private var currentUser: UserSummary {
        store.effectiveCurrentUser
    }

    private var profile: ProfileSummary {
        store.effectiveProfile
    }

    private var membershipSubtitle: String {
        switch membershipTier {
        case .free:
            return "开通后可解锁无限私信、收一条、分身和更多推荐。"
        case .monthly:
            return "你正在体验月 VIP 权益，当前主打更多推荐与无限私信。"
        case .lifetime:
            return "终身 VIP 已开启，全部功能都已解锁。"
        }
    }

    private var unlockedMembershipChannels: String {
        membershipTier.unlockedTabs.map(\.title).sorted().joined(separator: " / ")
    }

    private var pendingDeleteRequestCount: Int {
        store.deleteAccountRequests.filter { $0.status == .pending }.count
    }

    private var latestDeleteRequest: DeleteAccountRequestRecord? {
        store.deleteAccountRequests.first
    }

    private var latestUnreadCloneEntry: ReceivedCloneNoteEntry? {
        store.cloneReceivedNotes.first { store.hasUnreadCloneReply(for: $0.noteID) }
    }

    private var settingsDigest: String {
        if store.riskyDeviceSessionCount > 0 {
            return "有 \(store.riskyDeviceSessionCount) 条设备风险提醒待处理"
        }
        if !store.blockedUsers.isEmpty {
            return "已隐藏 \(store.blockedUsers.count) 位用户，可继续处理通知与协议"
        }
        return "通知、设备安全、协议与退出登录统一收在这里"
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    NavigationLink {
                        JidongProfileEditView {
                            actionBanner = "资料已保存，我的页展示已同步更新"
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 18) {
                            HStack(alignment: .top, spacing: 16) {
                                AvatarBadgeView(
                                    avatarSymbol: currentUser.avatarSymbol,
                                    avatarURL: currentUser.avatarURL,
                                    size: 76,
                                    cornerRadius: 28,
                                    backgroundColor: Color.white.opacity(0.12),
                                    foregroundColor: .white,
                                    font: .system(size: 25.5, weight: .bold)
                                )

                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(spacing: 8) {
                                        Text(currentUser.displayName)
                                            .font(.system(size: 23.8, weight: .bold, design: .rounded))
                                            .foregroundStyle(TreeHoleTheme.ink)

                                        if membershipTier != .free {
                                            Text(membershipTier == .lifetime ? "SUPER" : "VIP")
                                                .font(.system(.caption2, design: .rounded).weight(.bold))
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 5)
                                                .background(TreeHoleTheme.secondaryAccent.opacity(0.2), in: Capsule())
                                                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                        }
                                    }

                                    Text(currentUser.identityLine.isEmpty ? membershipTier.title : currentUser.identityLine)
                                        .font(.system(.headline, design: .rounded).weight(.semibold))
                                        .foregroundStyle(TreeHoleTheme.mutedInk)

                                    Text(profile.tagline.isEmpty ? "同城交友里，也想认真交换一点情绪。" : profile.tagline)
                                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                                        .foregroundStyle(TreeHoleTheme.mutedInk.opacity(0.94))
                                        .lineSpacing(4)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 15.3, weight: .bold))
                                    .foregroundStyle(TreeHoleTheme.ink.opacity(0.8))
                                    .padding(.top, 4)
                            }
                            HStack(spacing: 10) {
                                JidongTreeholeStatusPill(text: membershipTier == .free ? "免费档" : membershipTier.title)

                                if !currentUser.city.isEmpty {
                                    JidongTreeholeStatusPill(text: currentUser.city)
                                }

                                Spacer()

                                Label("编辑资料", systemImage: "square.and.pencil")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                            }
                        }
                        .treeHoleCard()
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 14) {
                        Text("数据概览")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.mutedInk)

                        HStack(spacing: 12) {
                            JidongCompactStat(title: "动态", value: "\(profile.postCount)")
                            JidongCompactStat(title: "关注", value: "\(profile.followingCount)")
                            JidongCompactStat(title: "联系人", value: "\(profile.contactCount)")
                        }
                    }
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 14) {
                        Text("常用入口")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.mutedInk)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            NavigationLink {
                                JidongProfileEditView {
                                    actionBanner = "资料已保存，我的页展示已同步更新"
                                }
                            } label: {
                                JidongTreeholeQuickEntryCard(
                                    icon: "person.text.rectangle",
                                    title: "编辑资料",
                                    detail: "修改昵称、城市、签名和标签"
                                )
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                JidongSettingsHubView()
                                    .environmentObject(store)
                            } label: {
                                JidongTreeholeQuickEntryCard(
                                    icon: "gearshape.fill",
                                    title: "设置",
                                    detail: settingsDigest
                                )
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                JidongBlacklistView()
                                    .environmentObject(store)
                            } label: {
                                JidongTreeholeQuickEntryCard(
                                    icon: "hand.raised.slash.fill",
                                    title: "黑名单",
                                    detail: store.blockedUsers.isEmpty ? "管理不想继续出现的联系人和推荐" : "当前已隐藏 \(store.blockedUsers.count) 位用户"
                                )
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                JidongMembershipHubView()
                                    .environmentObject(store)
                            } label: {
                                JidongTreeholeQuickEntryCard(
                                    icon: "crown.fill",
                                    title: "会员",
                                    detail: membershipTier == .free ? "进入会员页查看权益并决定是否开通" : "进入会员页管理当前权益与频道"
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 14) {
                        Text("会员状态")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.mutedInk)

                        HStack(spacing: 12) {
                            JidongOverviewTile(
                                title: "已解锁频道",
                                value: "\(membershipTier.unlockedTabs.count)",
                                detail: unlockedMembershipChannels
                            )
                            JidongOverviewTile(
                                title: "最近会员记录",
                                value: store.latestMembershipActivity?.kind.title ?? "暂无",
                                detail: store.latestMembershipActivity.map { "\($0.tier.title) · \($0.createdAt.formatted(date: .abbreviated, time: .shortened))" } ?? "尚未开通或恢复"
                            )
                        }

                        if let latestMembershipActivity = store.latestMembershipActivity {
                            HStack(spacing: 12) {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 13.6, weight: .bold))
                                    .foregroundStyle(TreeHoleTheme.secondaryAccent)

                                Text("最近一次会员动作：\(latestMembershipActivity.kind.title) \(latestMembershipActivity.tier.title)")
                                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                    .foregroundStyle(TreeHoleTheme.ink)

                                Spacer()
                            }
                            .padding(14)
                            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }

                        NavigationLink {
                            JidongMembershipHubView()
                                .environmentObject(store)
                        } label: {
                            HStack(spacing: 14) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(membershipTier == .free ? "进入会员页" : "管理会员权益")
                                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.ink)

                                    Text(membershipSubtitle)
                                        .font(.system(.caption, design: .rounded).weight(.medium))
                                        .foregroundStyle(TreeHoleTheme.mutedInk)
                                        .lineSpacing(3)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13.6, weight: .bold))
                                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                            }
                            .padding(16)
                            .background(TreeHoleTheme.panelStrong, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(TreeHoleTheme.outline, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 14) {
                        Text("待处理事项")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.mutedInk)

                        HStack(spacing: 12) {
                            JidongOverviewTile(
                                title: "反馈处理中",
                                value: "\(store.pendingFeedbackCount)",
                                detail: store.latestFeedbackSubmission.map { "\($0.kind.title) · \($0.status.title)" } ?? "最近没有新的反馈"
                            )
                            JidongOverviewTile(
                                title: "注销申请",
                                value: "\(pendingDeleteRequestCount)",
                                detail: latestDeleteRequest.map { "\($0.status.title) · \($0.statusUpdatedAt.formatted(date: .abbreviated, time: .shortened))" } ?? "当前没有待处理申请"
                            )
                        }

                        if store.unreadCloneReplyThreadCount > 0 {
                            JidongStatusLine(
                                icon: "sparkle.message.fill",
                                title: "分身新互动",
                                detail: latestUnreadCloneEntry.map {
                                    "\($0.author.nickname) 刚有新回应，新增 \(store.unreadCloneReplyCount(for: $0.noteID)) 条互动"
                                } ?? "分身收件盒里有新的回应待查看"
                            )
                        }

                        if store.unreadHelpResponseThreadCount > 0 {
                            JidongStatusLine(
                                icon: "bubble.left.and.text.bubble.right.fill",
                                title: "求助新互动",
                                detail: "有 \(store.unreadHelpResponseThreadCount) 条公开求助刚收到新回应，共 \(store.unreadHelpResponseTotalCount) 条新留言待查看"
                            )
                        }

                        if let latestFeedback = store.latestFeedbackSubmission {
                            JidongStatusLine(
                                icon: "bubble.left.and.exclamationmark.bubble.right.fill",
                                title: "最近反馈",
                                detail: "\(latestFeedback.kind.title) 已提交，当前状态：\(latestFeedback.status.title)"
                            )
                        }

                        if let latestDeleteRequest {
                            JidongStatusLine(
                                icon: "person.crop.circle.badge.minus",
                                title: "最近注销申请",
                                detail: "状态：\(latestDeleteRequest.status.title)，更新时间：\(latestDeleteRequest.statusUpdatedAt.formatted(date: .abbreviated, time: .shortened))"
                            )
                        }
                    }
                    .treeHoleCard()
                }
                .padding(18)
                .padding(.bottom, 32)
            }
        }
        .task {
            await store.loadFeedbackSubmissions()
        }
        .overlay(alignment: .bottom) {
            if let actionBanner {
                Text(actionBanner)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.82), in: Capsule())
                    .padding(.horizontal, 18)
                    .padding(.bottom, 18)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task(id: actionBanner) {
                        try? await Task.sleep(for: .seconds(1.6))
                        withAnimation(.easeOut(duration: 0.2)) {
                            self.actionBanner = nil
                        }
                    }
            }
        }
    }
}

struct JidongSettingsHubView: View {
    @EnvironmentObject private var store: AppStore

    @State private var showLogoutConfirm = false

    private var notificationSummary: String {
        switch store.notificationPermissionState {
        case .granted:
            return "系统通知已开启"
        case .provisional:
            return "系统通知为静默授权"
        case .denied:
            return "系统通知已关闭"
        case .unknown:
            return "尚未请求系统通知授权"
        }
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("把通知、设备安全、黑名单、协议与账号动作都收在一个入口里，现场演示时不用再分散找页面。")
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        Text("这里不改共享路由，只聚合现有页面能力。")
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)

                        HStack(spacing: 12) {
                            JidongOverviewTile(
                                title: "系统通知",
                                value: store.notificationPermissionState.title,
                                detail: notificationSummary
                            )
                            JidongOverviewTile(
                                title: "设备风险",
                                value: "\(store.riskyDeviceSessionCount)",
                                detail: store.riskyDeviceSessionCount == 0 ? "当前没有异常登录提醒" : "建议优先处理异常设备"
                            )
                        }
                    }
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 14) {
                        Text("账号与安全")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.mutedInk)

                        VStack(spacing: 12) {
                            NavigationLink {
                                JidongProfileEditView(onSaved: nil)
                            } label: {
                                JidongSettingsRow(icon: "person.text.rectangle", title: "编辑资料", subtitle: "继续修改昵称、城市、签名和标签")
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                JidongNotificationSettingsView()
                                    .environmentObject(store)
                            } label: {
                                JidongSettingsRow(icon: "bell.badge.waveform", title: "通知设置", subtitle: "管理私信、互动、求助提醒和免打扰")
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                JidongBlacklistView()
                                    .environmentObject(store)
                            } label: {
                                JidongSettingsRow(
                                    icon: "hand.raised.slash.fill",
                                    title: "黑名单",
                                    subtitle: store.blockedUsers.isEmpty ? "管理不想继续出现在联系人和推荐里的用户" : "当前已隐藏 \(store.blockedUsers.count) 位用户"
                                )
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                JidongDeviceSecurityView()
                                    .environmentObject(store)
                            } label: {
                                JidongSettingsRow(
                                    icon: "iphone.gen3.radiowaves.left.and.right",
                                    title: "设备安全",
                                    subtitle: store.riskyDeviceSessionCount > 0 ? "有 \(store.riskyDeviceSessionCount) 条设备风险提醒待处理" : "查看登录设备并强制下线其他会话"
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Text("会员")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.mutedInk)

                        VStack(spacing: 12) {
                            NavigationLink {
                                JidongMembershipHubView()
                                    .environmentObject(store)
                            } label: {
                                JidongSettingsRow(icon: "crown.fill", title: "会员中心", subtitle: "查看频道权益、互动入口与开通说明")
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Text("协议与支持")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.mutedInk)

                        VStack(spacing: 12) {
                            NavigationLink {
                                JidongLegalDocumentScreen(document: .agreement)
                            } label: {
                                JidongSettingsRow(icon: "doc.text", title: "用户协议", subtitle: "查看账号使用、内容规范与服务条款")
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                JidongLegalDocumentScreen(document: .privacy)
                            } label: {
                                JidongSettingsRow(icon: "doc.text.magnifyingglass", title: "隐私政策", subtitle: "查看正式隐私条款与信息处理说明")
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                JidongFeedbackView(title: "反馈/建议", submitTitle: "提交") { kind, detail in
                                    await store.submitFeedback(kind: kind, detail: detail)
                                }
                            } label: {
                                JidongSettingsRow(icon: "bubble.left.and.exclamationmark.bubble.right", title: "反馈/建议", subtitle: "问题反馈、举报与产品建议入口")
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Text("账号操作")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.mutedInk)

                        VStack(spacing: 12) {
                            NavigationLink {
                                JidongDeleteAccountRequestView()
                                    .environmentObject(store)
                            } label: {
                                JidongSettingsRow(icon: "person.crop.circle.badge.minus", title: "注销账户", subtitle: "提交正式注销申请，进入处理队列")
                            }
                            .buttonStyle(.plain)

                            Button {
                                showLogoutConfirm = true
                            } label: {
                                JidongSettingsRow(icon: "rectangle.portrait.and.arrow.right", title: "退出登录", subtitle: "退出当前账号，返回登录页")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(18)
                .padding(.bottom, 32)
            }
        }
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
        .alert("退出登录", isPresented: $showLogoutConfirm) {
            Button("取消", role: .cancel) {}
            Button("退出", role: .destructive) {
                Task {
                    await store.logoutCurrentSession()
                }
            }
        } message: {
            Text("确认退出当前账号吗？")
        }
    }
}

struct JidongSettingsRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 48, height: 48)

                Image(systemName: icon)
                    .font(.system(size: 15.3, weight: .bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text(subtitle)
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineLimit(2)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 15.3, weight: .bold))
                .foregroundStyle(TreeHoleTheme.ink.opacity(0.8))
        }
        .treeHoleCard()
    }
}

struct JidongCompactStat: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(value)
                .font(.system(size: 18.7, weight: .bold, design: .rounded))
                .foregroundStyle(TreeHoleTheme.ink)
            Text(title)
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.mutedInk)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TreeHoleTheme.panelStrong, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(TreeHoleTheme.outline, lineWidth: 1)
        )
    }
}

struct JidongProfileEditView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: AppStore

    @State private var nickname = ""
    @State private var tagline = ""
    @State private var city = ""
    @State private var tagsText = ""
    @State private var gender = "女"
    @State private var ageText = "18"
    @State private var isSaving = false
    @State private var saveError: String?

    let onSaved: (() -> Void)?

    private var currentUser: UserSummary {
        store.effectiveCurrentUser
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    VStack(spacing: 12) {
                        Text("完整个人资料")
                            .font(.system(size: 27.2, weight: .bold, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.ink)

                        Text("把头像、昵称和你的语气都整理好，别人看到你时会更有温度。")
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                    }
                    .padding(.top, 8)

                    VStack(spacing: 16) {
                        Circle()
                            .fill(Color.white.opacity(0.16))
                            .frame(width: 150, height: 150)
                            .overlay(
                                AvatarBadgeView(
                                    avatarSymbol: currentUser.avatarSymbol,
                                    avatarURL: currentUser.avatarURL,
                                    size: 140,
                                    cornerRadius: 70,
                                    backgroundColor: .clear,
                                    foregroundColor: .white,
                                    font: .system(size: 40.8)
                                )
                            )

                        Text("头像会显示在求助、悸动和个人资料里")
                            .font(.system(.caption, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                    }
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 14) {
                        Text("基础信息")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        JidongInputField(systemImage: "person", text: $nickname, placeholder: "昵称")
                        JidongInputField(systemImage: "quote.bubble", text: $tagline, placeholder: "一句签名")
                        JidongInputField(systemImage: "location", text: $city, placeholder: "城市")
                        JidongInputField(systemImage: "tag", text: $tagsText, placeholder: "标签，空格分隔")
                    }
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 14) {
                        Text("展示信息")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        VStack(alignment: .leading, spacing: 12) {
                            Text("请选择性别")
                                .font(.system(.title3, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            HStack(spacing: 14) {
                                JidongGenderButton(title: "男", selected: gender == "男") { gender = "男" }
                                JidongGenderButton(title: "女", selected: gender == "女") { gender = "女" }
                            }
                        }

                        JidongInputField(systemImage: "birthday.cake", text: $ageText, placeholder: "年龄", keyboardType: .numberPad)
                    }
                    .treeHoleCard()

                    if let saveError {
                        Text(saveError)
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.secondaryAccent)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button {
                        guard !isSaving else { return }
                        isSaving = true
                        saveError = nil
                        Task {
                            let age = Int(ageText) ?? store.currentUser.age ?? 18
                            let tags = tagsText
                                .split(whereSeparator: \.isWhitespace)
                                .map(String.init)
                            let success = await store.updateProfile(
                                avatarSymbol: currentUser.avatarSymbol,
                                avatarURL: currentUser.avatarURL,
                                displayName: nickname,
                                tagline: tagline,
                                city: city,
                                age: age,
                                gender: gender,
                                profileTags: tags
                            )
                            isSaving = false
                            if success {
                                onSaved?()
                                dismiss()
                            } else {
                                saveError = "请完善昵称、签名、城市，并确认年龄在 18 到 60 岁之间。"
                            }
                        }
                    } label: {
                        Text(isSaving ? "保存中…" : "完成")
                            .font(.system(.title2, design: .rounded).weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .disabled(
                        nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                        tagline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                        city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                        isSaving
                    )
                }
                .padding(20)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("编辑资料")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
        .onAppear {
            nickname = currentUser.displayName
            tagline = currentUser.tagline
            city = currentUser.city
            tagsText = currentUser.profileTags.joined(separator: " ")
            gender = currentUser.gender == "男" ? "男" : "女"
            ageText = String(currentUser.age ?? 18)
        }
    }
}

struct JidongDeleteAccountRequestView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: AppStore

    @State private var reason = ""
    @State private var contact = ""
    @State private var hasReadImpact = false
    @State private var isSubmitting = false
    @State private var submitError: String?
    @State private var managementBanner: String?

    private var latestRequest: DeleteAccountRequestRecord? {
        store.deleteAccountRequests.first
    }

    private var pendingRequestCount: Int {
        store.deleteAccountRequests.filter { $0.status == .pending }.count
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("注销账户")
                            .font(.system(size: 25.5, weight: .bold, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.ink)

                        Text("提交注销申请后，账号会进入处理队列。你的公开资料、发布内容和联系人关系将在后续流程中按规则清理。")
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                            .lineSpacing(4)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("注销前你需要知道")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        VStack(alignment: .leading, spacing: 10) {
                            deleteInfoRow("注销后，当前账号的公开资料和私信关系将不再保留。")
                            deleteInfoRow("已发布的部分内容可能因合规要求继续保留必要审计记录。")
                            deleteInfoRow("如果只是想暂停使用，建议先退出登录而不是直接注销。")
                        }
                    }
                    .treeHoleCard()

                    HStack(spacing: 12) {
                        JidongOverviewTile(title: "累计申请", value: "\(store.deleteAccountRequests.count)", detail: store.deleteAccountRequests.isEmpty ? "暂无历史" : "保留最近申请记录")
                        JidongOverviewTile(title: "待处理", value: "\(pendingRequestCount)", detail: pendingRequestCount == 0 ? "当前没有处理中申请" : "可继续查看状态")
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Text("申请原因")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        JidongMultilineField(text: $reason, placeholder: "请说明你希望注销账号的原因，例如不再使用、隐私顾虑、误注册等…", minHeight: 220, borderColor: TreeHoleTheme.accent)

                        JidongInputField(systemImage: "paperplane", text: $contact, placeholder: "联系邮箱 / 手机号（选填）")
                    }
                    .treeHoleCard()

                    Button {
                        hasReadImpact.toggle()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: hasReadImpact ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(hasReadImpact ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.mutedInk)
                            Text("我已阅读注销影响，并确认这是我本人的主动申请。")
                                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                .foregroundStyle(TreeHoleTheme.ink)
                                .multilineTextAlignment(.leading)
                            Spacer()
                        }
                        .treeHoleCard()
                    }
                    .buttonStyle(.plain)

                    if let latestRequest {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("最近一次申请")
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)

                                Spacer()

                                Text(latestRequest.status.title)
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(latestRequest.status == .pending ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background((latestRequest.status == .pending ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk).opacity(0.12), in: Capsule())
                            }

                            Text("申请人：\(latestRequest.displayName)")
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                            Text("提交时间：\(latestRequest.requestedAt.formatted(date: .abbreviated, time: .shortened))")
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                            Text("状态更新时间：\(latestRequest.statusUpdatedAt.formatted(date: .abbreviated, time: .shortened))")
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                            Text("原因：\(latestRequest.reason)")
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.ink.opacity(0.9))
                                .lineSpacing(4)

                            if latestRequest.status == .pending {
                                Button {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
                                        store.cancelDeleteAccountRequest(latestRequest.id)
                                        managementBanner = "已撤回这次注销申请"
                                    }
                                    dismissManagementBannerAfterDelay()
                                } label: {
                                    Text("撤回本次申请")
                                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.accent)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(TreeHoleTheme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .treeHoleCard()
                    }

                    if store.deleteAccountRequests.count > 1 {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("申请记录")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            ForEach(store.deleteAccountRequests.prefix(3)) { request in
                                HStack(alignment: .top, spacing: 12) {
                                    Circle()
                                        .fill((request.status == .pending ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk).opacity(0.22))
                                        .frame(width: 38, height: 38)
                                        .overlay(
                                            Image(systemName: request.status == .pending ? "clock.fill" : "arrow.uturn.backward.circle.fill")
                                                .font(.system(size: 11.9, weight: .bold))
                                                .foregroundStyle(request.status == .pending ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk)
                                        )

                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack {
                                            Text(request.status.title)
                                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                                .foregroundStyle(TreeHoleTheme.ink)
                                            Spacer()
                                            Text(request.requestedAt.formatted(date: .abbreviated, time: .shortened))
                                                .font(.system(.caption, design: .rounded))
                                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                        }

                                        Text(request.reason)
                                            .font(.system(.caption, design: .rounded).weight(.medium))
                                            .foregroundStyle(TreeHoleTheme.mutedInk)
                                            .lineLimit(2)
                                    }
                                }
                                .padding(14)
                                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            }
                        }
                        .treeHoleCard()
                    }

                    if let submitError {
                        Text(submitError)
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.secondaryAccent)
                    }

                    Spacer(minLength: 110)
                }
                .padding(20)
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    Button {
                        guard !isSubmitting else { return }
                        isSubmitting = true
                        submitError = nil
                        Task {
                            let success = await store.submitDeleteAccountRequest(reason: reason, contact: contact)
                            isSubmitting = false
                            if success {
                                dismiss()
                            } else {
                                submitError = "请至少填写 8 个字的申请原因，并确认你已阅读注销影响。"
                            }
                        }
                    } label: {
                        Text(isSubmitting ? "提交中…" : "提交注销申请")
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .disabled(reason.trimmingCharacters(in: .whitespacesAndNewlines).count < 8 || !hasReadImpact || isSubmitting)

                    Text("提交后会进入人工处理队列，正式销户前你仍可返回查看或继续使用当前账号。")
                        .font(.system(.caption, design: .rounded).weight(.medium))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 18)
                .background(
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .overlay(Color.black.opacity(0.08))
                )
            }
        }
        .overlay(alignment: .bottom) {
            if let managementBanner {
                Text(managementBanner)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.78), in: Capsule())
                    .padding(.bottom, 110)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .navigationTitle("注销账户")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
    }

    private func deleteInfoRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.system(size: 13.6, weight: .bold))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                .padding(.top, 2)

            Text(text)
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(4)
        }
    }

    private func dismissManagementBannerAfterDelay() {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation(.easeOut(duration: 0.2)) {
                managementBanner = nil
            }
        }
    }
}

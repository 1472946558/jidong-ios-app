import SwiftUI
import UIKit

struct JidongCloneHubView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("jidong.membership.tier") private var membershipRaw = JidongMembershipTier.free.rawValue

    @State private var editorPresented = false
    @State private var composerPresented = false
    @State private var receiveAlertMessage: String?
    @State private var receivedCloneNote: ReceivedCloneNoteEntry?
    @State private var receiveDestinationPresented = false
    @State private var managementBanner: String?

    private var membershipTier: JidongMembershipTier {
        JidongMembershipTier(rawValue: membershipRaw) ?? .free
    }

    private var cloneEnabled: Bool {
        store.cloneProfile.enabled
    }

    private var cloneNickname: String {
        store.cloneProfile.nickname
    }

    private var cloneGender: String {
        store.cloneProfile.gender
    }

    private var cloneAge: Int {
        store.cloneProfile.age ?? 18
    }

    private var cloneAvatarUrl: String {
        store.cloneProfile.avatarURL ?? ""
    }

    private var cloneNotes: [JidongCloneNote] {
        store.cloneNotes
    }

    private var hiddenCloneCount: Int {
        store.cloneHiddenCount
    }

    private var latestCloneDate: Date? {
        store.cloneLatestNote?.createdAt
    }

    private var latestClonePreview: String {
        store.cloneLatestNote?.content ?? ""
    }

    private var unreadCloneReplyThreads: Int {
        store.unreadCloneReplyThreadCount
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            if cloneEnabled {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("分身")
                                .font(.system(size: 28.9, weight: .bold, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.ink)

                            Text("把不想混进公开广场的情绪放在这里，用另一套身份更轻松地表达。")
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .lineSpacing(4)
                        }
                        .padding(.top, 20)
                        .padding(.horizontal, 20)

                        VStack(spacing: 18) {
                            AvatarBadgeView(
                                avatarSymbol: "person.crop.circle.fill",
                                avatarURL: cloneAvatarUrl.isEmpty ? nil : cloneAvatarUrl,
                                size: 112,
                                cornerRadius: 34,
                                backgroundColor: Color.white.opacity(0.18),
                                foregroundColor: .white,
                                font: .system(size: 35.7)
                            )

                            Text(cloneNickname.isEmpty ? "未命名分身" : cloneNickname)
                                .font(.system(size: 22.1, weight: .bold, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.ink)

                            Text("\(cloneGender) · \(cloneAge) 岁")
                                .font(.system(.title3, design: .rounded).weight(.semibold))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                        }
                        .treeHoleCard()
                        .padding(.horizontal, 20)

                        HStack(spacing: 12) {
                            JidongOverviewTile(title: "当前身份", value: "已开启", detail: "资料仅在分身板块展示")
                            JidongOverviewTile(title: "记录数量", value: "\(cloneNotes.count)", detail: latestCloneDate == nil ? "还没有发过内容" : "最近有更新")
                        }
                        .padding(.horizontal, 20)

                        if unreadCloneReplyThreads > 0 {
                            HStack(spacing: 12) {
                                JidongOverviewTile(
                                    title: "分身新互动",
                                    value: "\(unreadCloneReplyThreads)",
                                    detail: "有 \(store.unreadCloneReplyTotalCount) 条新回应待查看"
                                )
                                JidongOverviewTile(
                                    title: "建议动作",
                                    value: "先回收件盒",
                                    detail: "优先处理最近有新回应的分身纸条"
                                )
                            }
                            .padding(.horizontal, 20)
                        }

                        if !store.cloneReceivedNotes.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("分身收件盒")
                                        .font(.system(.headline, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.ink)
                                    Spacer()
                                    NavigationLink {
                                        JidongCloneInboxView()
                                    } label: {
                                        Text("查看全部")
                                            .font(.system(.caption, design: .rounded).weight(.bold))
                                            .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                    }
                                    .buttonStyle(.plain)
                                }

                                if let latestReceived = store.cloneReceivedNotes.first {
                                    NavigationLink {
                                        JidongCloneReceivedNoteDetailView(entry: latestReceived)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 10) {
                                            HStack(spacing: 10) {
                                                Text(latestReceived.author.nickname)
                                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                                    .foregroundStyle(TreeHoleTheme.secondaryAccent)

                                                if store.hasUnreadCloneReply(for: latestReceived.noteID) {
                                                    Text("有新回应")
                                                        .font(.system(.caption2, design: .rounded).weight(.bold))
                                                        .foregroundStyle(.white)
                                                        .padding(.horizontal, 10)
                                                        .padding(.vertical, 6)
                                                        .background(TreeHoleTheme.secondaryAccent, in: Capsule())
                                                }

                                                Spacer()
                                            }

                                            Text(latestReceived.content)
                                                .font(.system(.body, design: .rounded))
                                                .foregroundStyle(TreeHoleTheme.ink)
                                                .lineSpacing(4)
                                                .lineLimit(3)

                                            HStack(spacing: 10) {
                                                Text([latestReceived.author.gender, latestReceived.author.age.map { "\($0) 岁" }]
                                                    .compactMap { $0 }
                                                    .joined(separator: " · "))
                                                if store.unreadCloneReplyCount(for: latestReceived.noteID) > 0 {
                                                    Text("新增 \(store.unreadCloneReplyCount(for: latestReceived.noteID)) 条互动")
                                                }
                                                RelativeTimeText(date: latestReceived.receivedAt)
                                            }
                                            .font(.system(.caption, design: .rounded))
                                            .foregroundStyle(TreeHoleTheme.mutedInk)
                                        }
                                        .treeHoleCard()
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 20)
                        }

                        if hiddenCloneCount > 0 {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("已隐藏 \(hiddenCloneCount) 条分身记录")
                                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.ink)

                                    Text("不想当场展示的内容可以先收起来，需要时再一键恢复。")
                                        .font(.system(.caption, design: .rounded).weight(.medium))
                                        .foregroundStyle(TreeHoleTheme.mutedInk)
                                        .lineSpacing(3)
                                }

                                Spacer()

                                Button {
                                    Task {
                                        await store.restoreHiddenCloneNotes()
                                        await MainActor.run {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
                                                managementBanner = "已恢复隐藏的分身记录"
                                            }
                                            dismissManagementBannerAfterDelay()
                                        }
                                    }
                                } label: {
                                    Text("恢复全部")
                                        .font(.system(.caption, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 10)
                                        .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                            .treeHoleCard()
                            .padding(.horizontal, 20)
                        }

                        if !cloneNotes.isEmpty || !latestClonePreview.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("分身最近发过")
                                        .font(.system(.headline, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                    Spacer()
                                    if let latestCloneDate {
                                        RelativeTimeText(date: latestCloneDate)
                                            .font(.system(.caption, design: .rounded))
                                            .foregroundStyle(TreeHoleTheme.mutedInk)
                                    }
                                }

                                Text(latestClonePreview)
                                    .font(.system(.body, design: .rounded))
                                    .foregroundStyle(TreeHoleTheme.ink)
                                    .lineSpacing(4)
                            }
                            .treeHoleCard()
                            .padding(.horizontal, 20)
                        }

                        if !cloneNotes.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("分身记录")
                                        .font(.system(.headline, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.ink)
                                    Spacer()
                                    NavigationLink {
                                        JidongCloneTimelineView(
                                            nickname: cloneNickname,
                                            gender: cloneGender,
                                            age: cloneAge
                                        )
                                    } label: {
                                        Text("查看全部")
                                            .font(.system(.caption, design: .rounded).weight(.bold))
                                            .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                    }
                                    .buttonStyle(.plain)
                                }

                                ForEach(cloneNotes.prefix(3)) { note in
                                    NavigationLink {
                                        JidongCloneNoteDetailView(note: note, nickname: cloneNickname, gender: cloneGender, age: cloneAge)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 8) {
                                            Text(note.content)
                                                .font(.system(.body, design: .rounded))
                                                .foregroundStyle(TreeHoleTheme.ink)
                                                .lineLimit(3)
                                            RelativeTimeText(date: note.createdAt)
                                                .font(.system(.caption, design: .rounded))
                                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                        }
                                        .treeHoleCard()
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button {
                                            Task {
                                                await store.hideCloneNote(note.id)
                                                await MainActor.run {
                                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
                                                        managementBanner = "已从分身记录中隐藏这条内容"
                                                    }
                                                    dismissManagementBannerAfterDelay()
                                                }
                                            }
                                        } label: {
                                            Label("从记录中隐藏", systemImage: "archivebox.fill")
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            Text("这里适合做什么")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            VStack(spacing: 12) {
                                JidongGuideRow(icon: "person.crop.circle.badge.checkmark", title: "独立身份", detail: "昵称、年龄和记录都只在分身空间展示。")
                                JidongGuideRow(icon: "bubble.left.and.text.bubble.right.fill", title: "更轻松表达", detail: "可以说一点主账号里不想公开的话。")
                                JidongGuideRow(icon: "tray.and.arrow.down.fill", title: "继续收一条", detail: "收下一条陌生人的心事，保持匿名交流的节奏。")
                            }
                        }
                        .treeHoleCard()
                        .padding(.horizontal, 20)
                        .padding(.bottom, 138)
                    }
                }
                .overlay(alignment: .bottom) {
                    HStack(spacing: 16) {
                        JidongPrimaryCapsuleButton(title: "发一条", color: TreeHoleTheme.secondaryAccent, compact: true) {
                            if JidongEntitlements.cloneBlockMessage(for: membershipTier) != nil {
                                store.membershipPaywallPresented = true
                                return
                            }
                            composerPresented = true
                        }

                        JidongPrimaryCapsuleButton(title: "收一条", color: TreeHoleTheme.secondaryAccent, compact: true) {
                            if JidongEntitlements.cloneBlockMessage(for: membershipTier) != nil {
                                store.membershipPaywallPresented = true
                                return
                            }

                            Task {
                                switch await store.receiveOneCloneNote() {
                                case let .success(entry):
                                    receivedCloneNote = entry
                                    receiveDestinationPresented = true
                                case let .empty(message), let .failure(message):
                                    receiveAlertMessage = message
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(.ultraThinMaterial)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(Color.white.opacity(0.16), lineWidth: 1)
                    )
                    .padding(.horizontal, 16)
                    .padding(.bottom, 88)
                }
                .overlay(alignment: .bottom) {
                    if let managementBanner {
                        Text(managementBanner)
                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(Color.black.opacity(0.78), in: Capsule())
                            .padding(.bottom, 168)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        Spacer(minLength: 22)

                        ZStack {
                            Circle()
                                .fill(TreeHoleTheme.secondaryAccent.opacity(0.22))
                                .frame(width: 164, height: 164)
                                .blur(radius: 8)

                            Circle()
                                .fill(Color.white.opacity(0.08))
                                .frame(width: 126, height: 126)

                            Image(systemName: "person.crop.circle.badge.questionmark.fill")
                                .font(.system(size: 42.5, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        .padding(.top, 18)

                        VStack(spacing: 12) {
                            Text("完善资料，开启分身")
                                .font(.system(size: 26.4, weight: .bold, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.ink)
                                .multilineTextAlignment(.center)

                            Text("分身资料只会在分身板块显示，不会出现在求助和用户列表。\n这是一个更私密、更轻松的表达空间。")
                                .font(.system(.body, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .multilineTextAlignment(.center)
                                .lineSpacing(6)
                        }
                        .padding(.horizontal, 26)

                        HStack(spacing: 12) {
                            JidongOverviewTile(title: "可见范围", value: "仅分身", detail: "不进入公开广场与用户列表")
                            JidongOverviewTile(title: "开启方式", value: membershipTier == .free ? "VIP" : "立即开启", detail: membershipTier == .free ? "会员可解锁全部玩法" : "完善资料后马上可用")
                        }
                        .padding(.horizontal, 18)

                        VStack(alignment: .leading, spacing: 14) {
                            Text("分身模式能做什么")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            JidongCloneFeatureRow(
                                icon: "eye.slash.fill",
                                title: "独立展示",
                                detail: "只在分身板块出现，不会混进公开求助和用户列表。"
                            )

                            JidongCloneFeatureRow(
                                icon: "lock.shield.fill",
                                title: "更强私密感",
                                detail: "更适合放下主账号人设，说一点不想公开的心里话。"
                            )

                            JidongCloneFeatureRow(
                                icon: "theatermasks.fill",
                                title: "双重身份体验",
                                detail: "给分身设置独立昵称、年龄和内容记录。"
                            )
                        }
                        .treeHoleCard()
                        .padding(.horizontal, 18)

                        VStack(alignment: .leading, spacing: 14) {
                            Text("开启后你会得到")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            HStack(spacing: 12) {
                                JidongCloneMiniStat(title: "独立资料", value: "1 套")
                                JidongCloneMiniStat(title: "私密记录", value: "无限")
                                JidongCloneMiniStat(title: "分身玩法", value: "VIP")
                            }
                        }
                        .padding(.horizontal, 18)

                        Button {
                            if JidongEntitlements.cloneBlockMessage(for: membershipTier) != nil {
                                store.membershipPaywallPresented = true
                                return
                            }
                            editorPresented = true
                        } label: {
                            Text("完善分身资料")
                                .font(.system(.title3, design: .rounded).weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(
                                    LinearGradient(
                                        colors: [TreeHoleTheme.secondaryAccent, TreeHoleTheme.secondaryAccent.opacity(0.82)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ),
                                    in: Capsule()
                                )
                                .overlay(
                                    Capsule()
                                        .stroke(Color.white.opacity(0.14), lineWidth: 1)
                                )
                                .foregroundStyle(.white)
                                .shadow(color: TreeHoleTheme.secondaryAccent.opacity(0.28), radius: 18, y: 10)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 24)
                        .padding(.top, 4)

                        Text("分身属于会员私密空间，开通后即可使用。")
                            .font(.system(.caption, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                            .padding(.bottom, 24)
                    }
                }
            }
        }
        .navigationTitle("分身")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .task {
            await store.ensureCloneSpaceLoaded()
            await store.loadReceivedCloneNotes()
        }
        .toolbar {
            if cloneEnabled {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("编辑") {
                        if JidongEntitlements.cloneBlockMessage(for: membershipTier) != nil {
                            store.membershipPaywallPresented = true
                            return
                        }
                        editorPresented = true
                    }
                    .foregroundStyle(TreeHoleTheme.ink)
                }
            }
        }
        .fullScreenCover(isPresented: $editorPresented) {
            JidongCloneProfileEditorView(
                nickname: cloneNickname,
                gender: cloneGender,
                age: cloneAge,
                onSave: { nickname, gender, age in
                    await store.saveCloneProfile(nickname: nickname, gender: gender, age: age)
                }
            )
        }
        .fullScreenCover(isPresented: $composerPresented) {
            JidongTreeholeComposerView(title: "发布分身悄悄话", submitTitle: "发布") { content, _ in
                await store.publishCloneNote(content: content)
            }
        }
        .navigationDestination(isPresented: $receiveDestinationPresented) {
            if let receivedCloneNote {
                JidongCloneReceivedNoteDetailView(entry: receivedCloneNote)
            }
        }
        .alert("分身", isPresented: Binding(
            get: { receiveAlertMessage != nil },
            set: { if !$0 { receiveAlertMessage = nil } }
        )) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(receiveAlertMessage ?? "")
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

private struct JidongCloneInboxView: View {
    @EnvironmentObject private var store: AppStore
    @State private var selectedEntry: ReceivedCloneNoteEntry?
    @State private var detailPresented = false
    @State private var managementBanner: String?
    @State private var receiveAlertMessage: String?

    private var pendingReplyCount: Int {
        store.cloneReceivedNotes.filter { !$0.viewerHasCommented }.count
    }

    private var repliedCount: Int {
        store.cloneReceivedNotes.filter(\.viewerHasCommented).count
    }

    private var unreadReplyThreads: Int {
        store.unreadCloneReplyThreadCount
    }

    private var latestRelativeText: String {
        guard let date = store.cloneReceivedNotes.first?.receivedAt else { return "暂无" }
        return RelativeDateTimeFormatter().localizedString(for: date, relativeTo: .now)
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        JidongOverviewTile(
                            title: "累计收到",
                            value: "\(store.cloneReceivedNotes.count)",
                            detail: store.cloneReceivedNotes.isEmpty ? "还没有新的分身纸条" : "都会先进入分身收件盒"
                        )
                        JidongOverviewTile(
                            title: "待回应",
                            value: "\(pendingReplyCount)",
                            detail: pendingReplyCount == 0 ? "当前都已经回应过" : "这些纸条还没开始回应"
                        )
                    }

                    HStack(spacing: 12) {
                        JidongOverviewTile(
                            title: "已回应",
                            value: "\(repliedCount)",
                            detail: repliedCount == 0 ? "还没有分身互动" : "已经进入独立互动流"
                        )
                        JidongOverviewTile(
                            title: "新互动",
                            value: "\(unreadReplyThreads)",
                            detail: unreadReplyThreads == 0 ? "目前没有新的分身回应" : "有 \(store.unreadCloneReplyTotalCount) 条新回应待查看"
                        )
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("分身收件盒")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        Text(store.cloneReceivedNotes.isEmpty ? "领到的分身纸条会出现在这里，和主账号的悸动收件盒分开。": "这里保留你以分身身份收到的纸条，更适合演示私密身份下的独立交流。最近领取：\(latestRelativeText)")
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                            .lineSpacing(4)
                    }
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("收件说明")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)
                            Spacer()
                            Text(pendingReplyCount > 0 ? "优先处理待回应纸条" : "当前节奏稳定")
                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                        }

                        Text("收到的分身纸条会先进入这里。回应过的纸条会标成“已回应”，还没处理的会保持“待回应”，这样客户能一眼看懂分身独立交流的推进状态。")
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                            .lineSpacing(4)
                    }
                    .treeHoleCard()

                    if store.dismissedCloneReceivedCount > 0 {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("已隐藏 \(store.dismissedCloneReceivedCount) 条")
                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)

                                Text("不想在现场展示的分身纸条可以先从列表收起来，需要时再一键恢复。")
                                    .font(.system(.caption, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                                    .lineSpacing(3)
                            }

                            Spacer()

                            Button {
                                Task {
                                    await store.restoreDismissedCloneReceivedNotes()
                                    await MainActor.run {
                                        managementBanner = "已恢复分身收件盒内容"
                                        dismissBannerAfterDelay()
                                    }
                                }
                            } label: {
                                Text("恢复全部")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .treeHoleCard()
                    }

                    if store.cloneReceivedNotes.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "tray")
                                .font(.system(size: 25.5, weight: .bold))
                                .foregroundStyle(TreeHoleTheme.secondaryAccent.opacity(0.88))

                            Text("还没有收到分身纸条")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            Text("回到分身首页点“收一条”，领到的内容会自动归档到这里。")
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 42)
                        .treeHoleCard()
                    } else {
                        LazyVStack(spacing: 14) {
                            ForEach(store.cloneReceivedNotes) { entry in
                                Button {
                                    selectedEntry = entry
                                    detailPresented = true
                                } label: {
                                    VStack(alignment: .leading, spacing: 10) {
                                        HStack {
                                            Text(entry.author.nickname)
                                                .font(.system(.headline, design: .rounded).weight(.bold))
                                                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                            Text(store.hasUnreadCloneReply(for: entry.noteID) ? "有新回应" : (entry.viewerHasCommented ? "已回应" : "待回应"))
                                                .font(.system(.caption2, design: .rounded).weight(.bold))
                                                .foregroundStyle((entry.viewerHasCommented || store.hasUnreadCloneReply(for: entry.noteID)) ? Color.white : TreeHoleTheme.ink)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(
                                                    ((entry.viewerHasCommented || store.hasUnreadCloneReply(for: entry.noteID)) ? TreeHoleTheme.secondaryAccent : Color.white.opacity(0.72)),
                                                    in: Capsule()
                                                )
                                            Spacer()
                                            RelativeTimeText(date: entry.receivedAt)
                                                .font(.system(.caption, design: .rounded))
                                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                        }

                                        Text(entry.content)
                                            .font(.system(.body, design: .rounded))
                                            .foregroundStyle(TreeHoleTheme.ink)
                                            .lineSpacing(4)
                                            .lineLimit(3)

                                        Text([entry.author.gender, entry.author.age.map { "\($0) 岁" }]
                                            .compactMap { $0 }
                                            .joined(separator: " · "))
                                            .font(.system(.caption, design: .rounded))
                                            .foregroundStyle(TreeHoleTheme.mutedInk)

                                        HStack(spacing: 10) {
                                            cloneStatusTag(systemName: "message.fill", text: "\(entry.commentCount) 条回应")
                                            cloneStatusTag(systemName: entry.viewerHasCommented ? "checkmark.circle.fill" : "clock.fill", text: entry.viewerHasCommented ? "已完成回应" : "等待你回应")
                                            if store.unreadCloneReplyCount(for: entry.noteID) > 0 {
                                                cloneStatusTag(systemName: "sparkle.message.fill", text: "新增 \(store.unreadCloneReplyCount(for: entry.noteID)) 条")
                                            }
                                        }
                                    }
                                    .treeHoleCard()
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        Task {
                                            await store.dismissCloneReceivedNote(noteID: entry.noteID)
                                            await MainActor.run {
                                                withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
                                                    managementBanner = "已从分身收件盒隐藏这条纸条"
                                                }
                                                dismissBannerAfterDelay()
                                            }
                                        }
                                    } label: {
                                        Label("从收件盒隐藏", systemImage: "tray.and.arrow.up.fill")
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
                .padding(.bottom, 28)
            }
        }
        .navigationTitle("分身收件盒")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
        .refreshable {
            await store.loadReceivedCloneNotes()
        }
        .task {
            await store.loadReceivedCloneNotes()
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Button {
                    Task {
                        switch await store.receiveOneCloneNote() {
                        case let .success(entry):
                            selectedEntry = entry
                            detailPresented = true
                            managementBanner = "已收到新的分身纸条，正在打开详情"
                            dismissBannerAfterDelay()
                        case let .empty(message), let .failure(message):
                            receiveAlertMessage = message
                        }
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("继续收一条")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                            Text("新纸条会自动归档到分身收件盒")
                                .font(.system(.caption, design: .rounded).weight(.medium))
                                .foregroundStyle(.white.opacity(0.84))
                        }
                        Spacer()
                        Image(systemName: "arrow.down.message.fill")
                            .font(.system(size: 17, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                    .background(TreeHoleTheme.secondaryAccent, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
                .buttonStyle(.plain)

                Text("待回应的纸条会继续保留在这里，方便演示“领取 -> 回应 -> 再回到收件盒查看状态”的完整链路。")
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 14)
            .background(.ultraThinMaterial)
        }
        .navigationDestination(isPresented: $detailPresented) {
            if let selectedEntry {
                JidongCloneReceivedNoteDetailView(entry: selectedEntry)
            }
        }
        .alert("分身收一条", isPresented: Binding(
            get: { receiveAlertMessage != nil },
            set: { if !$0 { receiveAlertMessage = nil } }
        )) {
            Button("知道了", role: .cancel) {
                receiveAlertMessage = nil
            }
        } message: {
            Text(receiveAlertMessage ?? "")
        }
        .overlay {
            if let managementBanner {
                VStack {
                    Spacer()

                    Text(managementBanner)
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(Color.black.opacity(0.78), in: Capsule())
                        .padding(.bottom, 28)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    private func cloneStatusTag(systemName: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemName)
            Text(text)
        }
        .font(.system(.caption2, design: .rounded).weight(.semibold))
        .foregroundStyle(TreeHoleTheme.mutedInk)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.08), in: Capsule())
    }

    private func dismissBannerAfterDelay() {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation(.easeOut(duration: 0.2)) {
                managementBanner = nil
            }
        }
    }
}

private struct JidongCloneFeatureRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 44, height: 44)

                Image(systemName: icon)
                    .font(.system(size: 13.6, weight: .bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(.body, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text(detail)
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineSpacing(3)
            }

            Spacer(minLength: 0)
        }
    }
}

private struct JidongCloneMiniStat: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 8) {
            Text(value)
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text(title)
                .font(.system(.caption, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(TreeHoleTheme.panelStrong, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(TreeHoleTheme.outline, lineWidth: 1)
        )
    }
}

private struct JidongCloneTimelineView: View {
    @EnvironmentObject private var store: AppStore
    let nickname: String?
    let gender: String?
    let age: Int?
    @State private var managementBanner: String?
    @State private var editingNote: JidongCloneNote?
    @State private var deletingNote: JidongCloneNote?

    var body: some View {
        let notes = store.cloneNotes
        let hiddenCount = store.cloneHiddenCount

        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(spacing: 14) {
                    if hiddenCount > 0 {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("已隐藏 \(hiddenCount) 条")
                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)

                                Text("不想展示的分身记录可以先收起来，也可以在这里全部恢复。")
                                    .font(.system(.caption, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                                    .lineSpacing(3)
                            }

                            Spacer()

                            Button {
                                Task {
                                    await store.restoreHiddenCloneNotes()
                                    await MainActor.run {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
                                            managementBanner = "已恢复隐藏的分身记录"
                                        }
                                        dismissBannerAfterDelay()
                                    }
                                }
                            } label: {
                                Text("恢复全部")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .treeHoleCard()
                    }

                    if notes.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "person.2.crop.square.stack")
                                .font(.system(size: 25.5, weight: .bold))
                                .foregroundStyle(TreeHoleTheme.secondaryAccent.opacity(0.88))

                            Text("还没有可展示的分身记录")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            Text("去分身首页点“发一条”，新的分身内容会自动进入这里。")
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 42)
                        .treeHoleCard()
                    } else {
                        LazyVStack(spacing: 14) {
                            ForEach(notes) { note in
                                VStack(spacing: 10) {
                                    NavigationLink {
                                        JidongCloneNoteDetailView(note: note, nickname: nickname, gender: gender, age: age)
                                    } label: {
                                        JidongCloneTimelineCard(note: note)
                                    }
                                    .buttonStyle(.plain)

                                    HStack(spacing: 10) {
                                        cloneNoteActionButton(title: "编辑", icon: "square.and.pencil", tint: TreeHoleTheme.secondaryAccent) {
                                            editingNote = note
                                        }
                                        cloneNoteActionButton(title: "隐藏", icon: "archivebox.fill", tint: TreeHoleTheme.mutedInk) {
                                            Task {
                                                await store.hideCloneNote(note.id)
                                                await MainActor.run {
                                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
                                                        managementBanner = "已从分身记录中隐藏这条内容"
                                                    }
                                                    dismissBannerAfterDelay()
                                                }
                                            }
                                        }
                                        cloneNoteActionButton(title: "删除", icon: "trash.fill", tint: TreeHoleTheme.accent) {
                                            deletingNote = note
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }

            if let managementBanner {
                VStack {
                    Spacer()

                    Text(managementBanner)
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(Color.black.opacity(0.78), in: Capsule())
                        .padding(.bottom, 28)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .navigationTitle("分身记录")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
        .sheet(item: $editingNote) { note in
            JidongCloneNoteEditorSheet(note: note) { content in
                let success = store.updateCloneNote(note.id, content: content)
                if success {
                    managementBanner = "已更新这条分身记录"
                    dismissBannerAfterDelay()
                }
                return success
            }
        }
        .alert(
            "删除这条分身记录",
            isPresented: Binding(
                get: { deletingNote != nil },
                set: { if !$0 { deletingNote = nil } }
            ),
            presenting: deletingNote
        ) { note in
            Button("取消", role: .cancel) {
                deletingNote = nil
            }
            Button("删除", role: .destructive) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
                    store.deleteCloneNote(note.id)
                    managementBanner = "已删除这条分身记录"
                }
                dismissBannerAfterDelay()
                deletingNote = nil
            }
        } message: { _ in
            Text("删除后，这条内容会从分身记录里彻底移除。")
        }
        .task {
            await store.ensureCloneSpaceLoaded()
        }
    }

    private func dismissBannerAfterDelay() {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation(.easeOut(duration: 0.2)) {
                managementBanner = nil
            }
        }
    }

    private func cloneNoteActionButton(title: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct JidongCloneTimelineCard: View {
    let note: JidongCloneNote

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("分身记录")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    RelativeTimeText(date: note.createdAt)
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)

                    if let updatedAt = note.updatedAt, updatedAt > note.createdAt {
                        Text("已编辑")
                            .font(.system(.caption2, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.secondaryAccent)
                    }
                }
            }

            Text(note.content)
                .font(.system(.body, design: .rounded))
                .foregroundStyle(TreeHoleTheme.ink)
                .lineLimit(4)
                .lineSpacing(4)
        }
        .treeHoleCard()
    }
}

private struct JidongCloneNoteEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let note: JidongCloneNote
    let onSave: (String) -> Bool

    @State private var content: String
    @State private var errorText: String?

    init(note: JidongCloneNote, onSave: @escaping (String) -> Bool) {
        self.note = note
        self.onSave = onSave
        _content = State(initialValue: note.content)
    }

    private var cleanContent: String {
        content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                TreeHoleBackground()

                VStack(spacing: 0) {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 18) {
                            HStack {
                                JidongBackIconButton {
                                    dismiss()
                                }
                                Spacer()
                                Text("编辑分身记录")
                                    .font(.system(.title2, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)
                                Spacer()
                                Color.clear.frame(width: 34, height: 34)
                            }

                            VStack(alignment: .leading, spacing: 10) {
                                Text("修改后会直接覆盖这条分身内容，方便继续演示“分身也能回改”的前台能力。")
                                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                                    .lineSpacing(4)

                                Text("\(cleanContent.count)/300")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(cleanContent.count > 280 ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk)
                            }
                            .treeHoleCard()

                            VStack(alignment: .leading, spacing: 10) {
                                Text("正文内容")
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)

                                JidongMultilineField(text: $content, placeholder: "请输入内容…", minHeight: 240)

                                if let errorText {
                                    Text(errorText)
                                        .font(.system(.caption, design: .rounded).weight(.semibold))
                                        .foregroundStyle(TreeHoleTheme.accent)
                                }
                            }
                            .treeHoleCard()
                            .padding(.bottom, 128)
                        }
                        .padding(22)
                    }

                    VStack(spacing: 10) {
                        Button {
                            guard validate() else { return }
                            if onSave(cleanContent) {
                                dismiss()
                            } else {
                                errorText = "保存失败了，再试一次。"
                            }
                        } label: {
                            Text("保存修改")
                                .font(.system(.title2, design: .rounded).weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)

                        Text("修改后仍只在分身空间展示。")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 12)
                    .padding(.bottom, 10)
                    .background(.ultraThinMaterial)
                }
            }
        }
        .ignoresSafeArea()
    }

    private func validate() -> Bool {
        if cleanContent.count < 6 {
            errorText = "至少写 6 个字，这样更容易被认真接住。"
            return false
        }

        if cleanContent.count > 300 {
            errorText = "内容先控制在 300 字以内。"
            return false
        }

        return true
    }
}

struct JidongMyWhispersView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let posts = store.myWhisperPosts

        ZStack {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    if posts.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "bubble.left.and.text.bubble.right")
                                .font(.system(size: 25.5, weight: .bold))
                                .foregroundStyle(TreeHoleTheme.secondaryAccent.opacity(0.88))

                            Text("还没有发布内容")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            Text("回到首页点“发一条”。")
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 42)
                        .treeHoleCard()
                    } else {
                        LazyVStack(spacing: 14) {
                            ForEach(posts) { post in
                                NavigationLink {
                                    PostDetailView(post: post)
                                } label: {
                                    JidongMyWhisperCard(post: post)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(16)
                .padding(.bottom, 28)
            }
        }
        .navigationTitle("我的悄悄话")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
    }
}

private struct JidongMyWhisperCard: View {
    let post: Post

    private var interactionCount: Int {
        max(post.commentCount, post.replies.count)
    }

    private var followupText: String {
        if let reply = post.replies.first {
            return "最新回应：\(reply.authorName) · \(reply.content)"
        }
        return "暂时还没有新的回应"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                EmotionPill(emotion: post.emotion)

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    RelativeTimeText(date: post.createdAt)
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)

                    if let updatedAt = post.updatedAt, updatedAt > post.createdAt {
                        Text("已编辑")
                            .font(.system(.caption2, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.secondaryAccent)
                    }
                }
            }

            Text(post.content)
                .font(.system(.body, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.ink)
                .lineSpacing(4)
                .lineLimit(4)

            if let imageURL = post.imageURL,
               let resolvedURL = AppConfig.resolvedMediaURL(from: imageURL) {
                AsyncImage(url: resolvedURL) { phase in
                    switch phase {
                    case let .success(image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        ZStack {
                            Color.white.opacity(0.06)
                            Image(systemName: "photo")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                        }
                    case .empty:
                        ZStack {
                            Color.white.opacity(0.06)
                            ProgressView()
                                .tint(TreeHoleTheme.secondaryAccent)
                        }
                    @unknown default:
                        Color.white.opacity(0.06)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 188)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            HStack(spacing: 10) {
                postMetaTag(systemName: "mappin.and.ellipse", text: post.city)
                postMetaTag(systemName: "message.fill", text: "\(interactionCount) 条互动")
                postMetaTag(systemName: "heart.fill", text: "\(post.likeCount) 次回应")
            }

            Text(followupText)
                .font(.system(.caption, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineLimit(2)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .treeHoleCard()
    }

    private func postMetaTag(systemName: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemName)
            Text(text)
        }
        .font(.system(.caption2, design: .rounded).weight(.semibold))
        .foregroundStyle(TreeHoleTheme.mutedInk)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.08), in: Capsule())
    }
}

private struct JidongWhisperEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let post: Post
    let onSave: (String) -> Bool

    @State private var content: String
    @State private var errorText: String?

    init(post: Post, onSave: @escaping (String) -> Bool) {
        self.post = post
        self.onSave = onSave
        _content = State(initialValue: post.content)
    }

    private var cleanContent: String {
        content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                TreeHoleBackground()

                VStack(spacing: 0) {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 18) {
                            HStack {
                                JidongBackIconButton {
                                    dismiss()
                                }
                                Spacer()
                                Text("编辑悄悄话")
                                    .font(.system(.title2, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)
                                Spacer()
                                Color.clear.frame(width: 34, height: 34)
                            }

                            VStack(alignment: .leading, spacing: 10) {
                                Text("修改后会直接覆盖这条内容，方便你继续演示“发出后还能回改”的前台能力。")
                                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                                    .lineSpacing(4)

                                Text("\(cleanContent.count)/300")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(cleanContent.count > 280 ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk)
                            }
                            .treeHoleCard()

                            VStack(alignment: .leading, spacing: 10) {
                                Text("正文内容")
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)

                                JidongMultilineField(text: $content, placeholder: "请输入内容…", minHeight: 240)

                                if let errorText {
                                    Text(errorText)
                                        .font(.system(.caption, design: .rounded).weight(.semibold))
                                        .foregroundStyle(TreeHoleTheme.accent)
                                }
                            }
                            .treeHoleCard()
                            .padding(.bottom, 128)
                        }
                        .padding(22)
                    }

                    VStack(spacing: 10) {
                        Button {
                            guard validate() else { return }
                            if onSave(cleanContent) {
                                dismiss()
                            } else {
                                errorText = "保存失败了，再试一次。"
                            }
                        } label: {
                            Text("保存修改")
                                .font(.system(.title2, design: .rounded).weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)

                        Text("修改后仍保持匿名展示。")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 12)
                    .padding(.bottom, 10)
                    .background(.ultraThinMaterial)
                }
            }
        }
        .ignoresSafeArea()
    }

    private func validate() -> Bool {
        if cleanContent.count < 6 {
            errorText = "至少写 6 个字，这样更容易被认真接住。"
            return false
        }

        if cleanContent.count > 300 {
            errorText = "内容先控制在 300 字以内。"
            return false
        }

        return true
    }
}

private struct JidongCloneNoteDetailView: View {
    let note: JidongCloneNote
    let nickname: String?
    let gender: String?
    let age: Int?

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(spacing: 14) {
                        Circle()
                            .fill(Color.white.opacity(0.16))
                            .frame(width: 96, height: 96)
                            .overlay(
                                Image(systemName: "person.crop.circle.fill")
                                    .font(.system(size: 34))
                                    .foregroundStyle(.white)
                            )

                        Text((nickname?.isEmpty == false ? nickname! : "分身"))
                            .font(.system(.title, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        if let gender, let age {
                            Text("\(gender) · \(age) 岁")
                                .font(.system(.headline, design: .rounded).weight(.semibold))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 12) {
                        Text("正文")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.secondaryAccent)

                        Text(note.content)
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.ink)
                            .lineSpacing(5)

                        RelativeTimeText(date: note.createdAt)
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                    }
                    .treeHoleCard()
                }
                .padding(16)
            }
        }
        .navigationTitle("分身详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
    }
}

private struct JidongCloneReceivedNoteDetailView: View {
    @EnvironmentObject private var store: AppStore

    let entry: ReceivedCloneNoteEntry

    @State private var commentComposerPresented = false
    @State private var bannerMessage: String?

    private var currentEntry: ReceivedCloneNoteEntry {
        store.cloneReceivedNotes.first(where: { $0.noteID == entry.noteID }) ?? entry
    }

    private var interactionStatusTitle: String {
        if store.hasUnreadCloneReply(for: currentEntry.noteID) {
            return "有新的回应"
        }
        if currentEntry.commentCount == 0 {
            return "等待回应"
        }
        if currentEntry.commentCount < 3 {
            return "已经有人认真回应"
        }
        return "互动正在展开"
    }

    private var latestReply: ReplySnippet? {
        currentEntry.replies.first
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(spacing: 14) {
                        AvatarBadgeView(
                            avatarSymbol: "person.crop.circle.fill",
                            avatarURL: currentEntry.author.avatarURL,
                            size: 96,
                            cornerRadius: 28,
                            backgroundColor: Color.white.opacity(0.18),
                            foregroundColor: .white,
                            font: .system(size: 32)
                        )

                        Text(currentEntry.author.nickname)
                            .font(.system(.title, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        Text([currentEntry.author.gender, currentEntry.author.age.map { "\($0) 岁" }]
                            .compactMap { $0 }
                            .joined(separator: " · "))
                            .font(.system(.headline, design: .rounded).weight(.semibold))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 12) {
                        Text("收到的分身纸条")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.secondaryAccent)

                        Text(currentEntry.content)
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.ink)
                            .lineSpacing(5)

                        HStack(spacing: 12) {
                            RelativeTimeText(date: currentEntry.noteCreatedAt)
                            Text("已进入分身收件盒")
                        }
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                    }
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("当前互动状态")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)
                            Spacer()
                            Text("共 \(currentEntry.commentCount) 条回应")
                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                        }

                        Text(interactionStatusTitle)
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.secondaryAccent)

                        Text(currentEntry.commentCount == 0
                             ? "你可以先留下一句真诚回应，这条互动会直接回流到分身纸条详情里。"
                             : (store.hasUnreadCloneReply(for: currentEntry.noteID)
                                ? "这条分身纸条刚刚有新的互动，你打开详情后会自动记住已查看状态，方便继续演示独立收件和回应闭环。"
                                : "这条分身纸条已经开始收到回应，新的留言会继续在这里累积，方便你给客户演示独立互动闭环。"))
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                            .lineSpacing(4)
                    }
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("最近一次互动")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)
                            Spacer()
                            if store.unreadCloneReplyCount(for: currentEntry.noteID) > 0 {
                                Text("新增 \(store.unreadCloneReplyCount(for: currentEntry.noteID)) 条")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(TreeHoleTheme.secondaryAccent, in: Capsule())
                            }
                        }

                        if let latestReply {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(latestReply.authorName)
                                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                    Spacer()
                                    RelativeTimeText(date: latestReply.createdAt)
                                        .font(.system(.caption, design: .rounded))
                                        .foregroundStyle(TreeHoleTheme.mutedInk)
                                }

                                Text(latestReply.content)
                                    .font(.system(.body, design: .rounded))
                                    .foregroundStyle(TreeHoleTheme.ink)
                                    .lineSpacing(4)
                            }
                        } else {
                            Text("还没有新的互动记录，先留下一句回应，这里就会开始展示分身独立交流的最近动态。")
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .lineSpacing(4)
                        }
                    }
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 12) {
                        Text("交流提示")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        Text("这条内容只进入分身收件盒，不会混进主账号的悸动收件流，更适合演示私密身份下的独立交流。")
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                            .lineSpacing(4)

                        NavigationLink {
                            JidongCloneInboxView()
                                .environmentObject(store)
                        } label: {
                            Label("回到分身收件盒", systemImage: "tray.full.fill")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("最新回应")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)
                            Spacer()
                            if currentEntry.commentCount > currentEntry.replies.count {
                                Text("已展示最近 \(currentEntry.replies.count) 条")
                                    .font(.system(.caption, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                            }
                        }

                        if currentEntry.replies.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("还没有回应")
                                    .font(.system(.body, design: .rounded).weight(.semibold))
                                    .foregroundStyle(TreeHoleTheme.ink)
                                Text("先写下一句回应，分身互动就会从这里开始。")
                                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                            }
                        } else {
                            VStack(spacing: 10) {
                                ForEach(currentEntry.replies) { reply in
                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack {
                                            Text(reply.authorName)
                                                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                            Spacer()
                                            RelativeTimeText(date: reply.createdAt)
                                                .font(.system(.caption, design: .rounded))
                                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                        }

                                        Text(reply.content)
                                            .font(.system(.body, design: .rounded))
                                            .foregroundStyle(TreeHoleTheme.ink)
                                            .lineSpacing(4)
                                    }
                                    .padding(14)
                                    .background(Color.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                }
                            }
                        }
                    }
                    .treeHoleCard()
                }
                .padding(16)
            }
        }
        .navigationTitle("分身纸条")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
        .task {
            store.markCloneReceivedNoteSeen(noteID: currentEntry.noteID)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Button {
                    commentComposerPresented = true
                } label: {
                    Text("写一条回应")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(TreeHoleTheme.secondaryAccent, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Text("回应会直接进入这条分身纸条的独立互动流。")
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
        .sheet(isPresented: $commentComposerPresented) {
            JidongCloneCommentComposerSheet(authorName: currentEntry.author.nickname) { content in
                let success = await store.commentOnCloneReceivedNote(noteID: currentEntry.noteID, content: content)
                if success {
                    bannerMessage = "已发送回应，分身互动已更新。"
                }
                return success
            }
        }
        .overlay(alignment: .top) {
            if let bannerMessage {
                Text(bannerMessage)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(TreeHoleTheme.secondaryAccent, in: Capsule())
                    .shadow(color: TreeHoleTheme.secondaryAccent.opacity(0.28), radius: 14, y: 8)
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task(id: bannerMessage) {
                        try? await Task.sleep(for: .seconds(1.8))
                        guard !Task.isCancelled else { return }
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                            self.bannerMessage = nil
                        }
                    }
            }
        }
    }
}

private struct JidongCloneCommentComposerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var content = ""
    @State private var submitting = false

    let authorName: String
    let onSubmit: (String) async -> Bool

    private var isDisabled: Bool {
        content.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 || submitting
    }

    var body: some View {
        NavigationStack {
            ZStack {
                TreeHoleBackground()

                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        JidongBackIconButton(tint: TreeHoleTheme.accent) {
                            dismiss()
                        }

                        Spacer()

                        Text("回应纸条")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        Spacer()

                        HStack(spacing: 0) {
                            Button(submitting ? "发送中…" : "发送") {
                                Task {
                                    submitting = true
                                    let success = await onSubmit(content.trimmingCharacters(in: .whitespacesAndNewlines))
                                    submitting = false
                                    if success {
                                        dismiss()
                                    }
                                }
                            }
                            .font(.system(.headline, design: .rounded).weight(.semibold))
                            .foregroundStyle(isDisabled ? TreeHoleTheme.mutedInk.opacity(0.7) : TreeHoleTheme.accent)
                            .disabled(isDisabled)
                        }
                        .frame(width: 64, alignment: .trailing)
                    }

                    Text("回应 \(authorName)")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)

                    TextEditor(text: $content)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 180)
                        .padding(12)
                        .background(TreeHoleTheme.sand, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Text("分身回应会进入独立互动流，适合演示更私密的交流闭环。")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }
                .padding(18)
            }
        }
    }
}

private struct JidongCloneProfileEditorView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var nickname: String
    @State private var gender: String
    @State private var age: Int
    @State private var isSaving = false

    let onSave: (String, String, Int) async -> Bool

    init(nickname: String, gender: String, age: Int, onSave: @escaping (String, String, Int) async -> Bool) {
        _nickname = State(initialValue: nickname)
        _gender = State(initialValue: gender)
        _age = State(initialValue: age)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            ZStack {
                TreeHoleBackground()

                ScrollView {
                    VStack(spacing: 18) {
                        VStack(spacing: 10) {
                            Text("完善分身资料")
                                .font(.system(size: 25.5, weight: .bold, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.ink)

                            Text("这套资料只会出现在分身空间，适合建立更私密、更轻松的表达身份。")
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .multilineTextAlignment(.center)
                                .lineSpacing(4)
                        }

                        Circle()
                            .fill(Color.white.opacity(0.20))
                            .frame(width: 150, height: 150)
                            .overlay(
                                Image(systemName: "photo")
                                    .font(.system(size: 40.8, weight: .semibold))
                                    .foregroundStyle(TreeHoleTheme.ink)
                            )

                        JidongInputField(systemImage: "person", text: $nickname, placeholder: "昵称")

                        VStack(alignment: .leading, spacing: 12) {
                            Text("请选择性别")
                                .font(.system(.title3, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            HStack(spacing: 14) {
                                JidongGenderButton(title: "男", selected: gender == "男") { gender = "男" }
                                JidongGenderButton(title: "女", selected: gender == "女") { gender = "女" }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Stepper(value: $age, in: 18 ... 60) {
                            HStack(spacing: 12) {
                                Image(systemName: "birthday.cake")
                                Text("\(age)")
                                    .font(.system(.title2, design: .rounded).weight(.semibold))
                            }
                            .foregroundStyle(TreeHoleTheme.ink)
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(TreeHoleTheme.cardStroke, lineWidth: 1)
                        )

                        Button {
                            Task {
                                guard !isSaving else { return }
                                await MainActor.run {
                                    isSaving = true
                                }
                                let didSave = await onSave(nickname.trimmingCharacters(in: .whitespacesAndNewlines), gender, age)
                                await MainActor.run {
                                    isSaving = false
                                    if didSave {
                                        dismiss()
                                    }
                                }
                            }
                        } label: {
                            Text(isSaving ? "保存中..." : "完成")
                                .font(.system(.title2, design: .rounded).weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                        .disabled(isSaving)
                        .opacity(isSaving ? 0.7 : 1)
                    }
                    .padding(24)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    JidongBackIconButton {
                        dismiss()
                    }
                }
            }
        }
    }
}


struct JidongPhraseBookView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("jidong.phrasebook.lastCopied") private var lastCopiedPhrase = ""
    @AppStorage("jidong.phrasebook.copyCount") private var copyCount = 0

    @State private var selectedSection: JidongPhraseSection = .opening
    @State private var copiedMessage: String?
    @State private var activeContact: ContactSummary?

    private var suggestedContact: ContactSummary? {
        store.contacts.first ?? MockSeed.contacts.first
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    introCard
                    tabStrip

                    if !lastCopiedPhrase.isEmpty {
                        latestCopiedCard
                    }

                    LazyVStack(spacing: 14) {
                        ForEach(selectedSection.items, id: \.self) { phrase in
                            VStack(alignment: .leading, spacing: 14) {
                                Text(phrase)
                                    .font(.system(.title3, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                Text(usageHint(for: selectedSection))
                                    .font(.system(.caption, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)

                                HStack {
                                    Text("适合：\(selectedSection.title)")
                                        .font(.system(.caption, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.secondaryAccent)

                                    Spacer()

                                    HStack(spacing: 14) {
                                        Button {
                                            copyPhrase(phrase)
                                        } label: {
                                            Label("复制", systemImage: "doc.on.doc")
                                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                        }
                                        .buttonStyle(.plain)

                                        if let suggestedContact {
                                            Button {
                                                copyPhrase(phrase, message: "已复制，正在进入私信演示")
                                                activeContact = suggestedContact
                                            } label: {
                                                Label("复制并去私信", systemImage: "paperplane.fill")
                                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                                    .foregroundStyle(TreeHoleTheme.accent)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                            .treeHoleCard()
                        }
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
            }
        }
        .navigationDestination(
            isPresented: Binding(
                get: { activeContact != nil },
                set: { if !$0 { activeContact = nil } }
            )
        ) {
            if let activeContact {
                ConversationView(contact: activeContact)
                    .environmentObject(store)
            }
        }
        .overlay(alignment: .bottom) {
            if let copiedMessage {
                Text(copiedMessage)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.88), in: Capsule())
                    .foregroundStyle(.white)
                    .padding(.bottom, 30)
                    .task(id: copiedMessage) {
                        try? await Task.sleep(for: .seconds(1.2))
                        self.copiedMessage = nil
                    }
            }
        }
    }

    private var introCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("悸动快捷语")
                .font(.system(size: 25.5, weight: .bold, design: .rounded))
                .foregroundStyle(TreeHoleTheme.ink)

            Text("用于降低聊天冷启动门槛。复制一句顺手的话，再带上你自己的语气，客户演示时能更直观看到“从陌生到开聊”的过程。")
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(4)

            HStack(spacing: 12) {
                JidongOverviewTile(title: "累计复制", value: "\(copyCount)", detail: "每次复制都会记录")
                JidongOverviewTile(title: "当前分类", value: selectedSection.title, detail: usageHint(for: selectedSection))
            }
        }
        .treeHoleCard()
    }

    private var latestCopiedCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("最近复制")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)
                Spacer()
                if let suggestedContact {
                    NavigationLink {
                        ConversationView(contact: suggestedContact)
                            .environmentObject(store)
                    } label: {
                        Label("去私信演示", systemImage: "paperplane.fill")
                            .font(.system(.caption, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.secondaryAccent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            Text(lastCopiedPhrase)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.ink)
                .lineSpacing(4)

            Text("打开任意私信页后，直接粘贴就能继续聊。建议复制后按自己的语气再改一小句，会更自然。")
                .font(.system(.caption, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(3)
        }
        .treeHoleCard()
    }

    private func usageHint(for section: JidongPhraseSection) -> String {
        switch section {
        case .opening:
            return "适合第一次开口或重新接上话题"
        case .share:
            return "适合把今天发生的事慢慢讲出来"
        case .comfort:
            return "适合安慰、接住对方情绪"
        case .ending:
            return "适合礼貌收束，让聊天停在舒服的位置"
        }
    }

    private func copyPhrase(_ phrase: String, message: String = "已复制，可直接粘贴到私信输入框") {
        UIPasteboard.general.string = phrase
        lastCopiedPhrase = phrase
        copyCount += 1
        copiedMessage = message
    }

    private var tabStrip: some View {
        HStack(spacing: 0) {
            ForEach(JidongPhraseSection.allCases) { section in
                Button {
                    selectedSection = section
                } label: {
                    Text(section.title)
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(selectedSection == section ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                        )
                        .foregroundStyle(selectedSection == section ? .white : TreeHoleTheme.mutedInk)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(TreeHoleTheme.selectionInactiveFill, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct JidongStatusLine: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white.opacity(0.06))
                    .frame(width: 40, height: 40)

                Image(systemName: icon)
                    .font(.system(size: 12.8, weight: .bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text(detail)
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineSpacing(3)
            }

            Spacer()
        }
        .padding(14)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

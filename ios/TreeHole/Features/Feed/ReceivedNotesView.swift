import SwiftUI

struct ReceivedNotesView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("jidong.membership.tier") private var membershipRaw = JidongMembershipTier.free.rawValue

    @State private var receiveAlertMessage: String?
    @State private var receivedPost: Post?
    @State private var receiveResultPresented = false
    @State private var isReloading = false
    @State private var isReceiving = false

    private var latestEntry: ReceivedNoteEntry? {
        store.receivedNotes.max(by: { $0.receivedAt < $1.receivedAt })
    }

    private var membershipTier: JidongMembershipTier {
        JidongMembershipTier(rawValue: membershipRaw) ?? .free
    }

    private var remainingReceiveText: String {
        switch membershipTier {
        case .free:
            let remaining = JidongEntitlements.remainingCount(for: .receiveOne, tier: membershipTier) ?? 0
            return "今日剩余 \(remaining) 次"
        case .monthly, .lifetime:
            return "会员可无限收一条"
        }
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    inboxSummaryCard
                    inboxFlowCard

                    if isReloading && store.receivedNotes.isEmpty {
                        loadingState
                    } else if store.receivedNotes.isEmpty {
                        emptyState
                    } else {
                        LazyVStack(spacing: 14) {
                            ForEach(store.receivedNotes) { entry in
                                NavigationLink {
                                    JidongReceiveResultView(post: entry.post)
                                } label: {
                                    ReceivedNoteCard(entry: entry)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(16)
                .padding(.bottom, 24)
            }
            .refreshable {
                await reloadInbox()
            }
            .safeAreaInset(edge: .bottom) {
                ReceiveInboxFooter(
                    remainingReceiveText: remainingReceiveText,
                    latestEntry: latestEntry,
                    isReloading: isReloading,
                    isReceiving: isReceiving,
                    onReceiveTap: {
                        if let blockMessage = JidongEntitlements.blockMessage(for: .receiveOne, tier: membershipTier) {
                            receiveAlertMessage = blockMessage
                            store.membershipPaywallPresented = true
                            return
                        }

                        Task {
                            isReceiving = true
                            switch await store.receiveOneNote() {
                            case let .success(post):
                                _ = JidongEntitlements.consume(.receiveOne, tier: membershipTier)
                                await reloadInbox()
                                receivedPost = post
                                receiveResultPresented = true
                            case let .empty(message), let .failure(message):
                                receiveAlertMessage = message
                            }
                            isReceiving = false
                        }
                    },
                    disabled: isReceiving || isReloading
                )
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 16)
            }
        }
        .navigationTitle("收件盒")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
        .task {
            await reloadInbox()
        }
        .alert("收一条", isPresented: Binding(
            get: { receiveAlertMessage != nil },
            set: { if !$0 { receiveAlertMessage = nil } }
        )) {
            Button("知道了", role: .cancel) {
                receiveAlertMessage = nil
            }
        } message: {
            Text(receiveAlertMessage ?? "")
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task {
                        await reloadInbox()
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(TreeHoleTheme.accent)
                }
            }
        }
        .navigationDestination(isPresented: $receiveResultPresented) {
            if let receivedPost {
                JidongReceiveResultView(post: receivedPost)
            }
        }
    }

    private var inboxSummaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("收件盒状态")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            HStack(spacing: 12) {
                summaryTile(title: "已收内容", value: "\(store.receivedNotes.count)", detail: store.receivedNotes.isEmpty ? "暂时还没有收到内容" : "新收到的内容会先进入这里")
                summaryTile(title: "今日配额", value: remainingReceiveText, detail: membershipTier == .free ? "免费用户按日限额领取" : "会员当前可继续无限领取")
            }

            Text(isReloading ? "正在同步收件盒…" : (store.isUsingMockData ? "当前是本地演示数据，可直接验证收一条和收件盒闭环。" : store.loadSource.detail))
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
        }
        .treeHoleCard()
    }

    private var inboxFlowCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("回流说明")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Spacer()

                Text("结果自动入盒")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: Capsule())
            }

            Text("每次点“收一条”都会先打开结果页，但那条内容也会同步存进收件盒。这里不是临时页，而是你回头继续看、继续私信、继续判断的统一入口。")
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(4)

            HStack(spacing: 10) {
                inboxStep(title: "领取", detail: "先看一条新内容")
                inboxStep(title: "判断", detail: "结果页决定要不要聊")
                inboxStep(title: "回看", detail: "所有历史都留在这里")
            }

            if let latestEntry {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "clock.arrow.trianglehead.counterclockwise.rotate.90")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(TreeHoleTheme.secondaryAccent)
                        .frame(width: 30, height: 30)
                        .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(alignment: .leading, spacing: 4) {
                        Text("最近一次回流")
                            .font(.system(.caption, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.secondaryAccent)
                        Text("\(latestEntry.post.author.displayName) 的内容在 \(latestEntry.receivedAt.formatted(date: .omitted, time: .shortened)) 收进了收件盒。")
                            .font(.system(.caption, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                            .lineSpacing(3)
                    }

                    Spacer()
                }
                .padding(12)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
        .treeHoleCard()
    }

    private var loadingState: some View {
        VStack(spacing: 12) {
            ProgressView()
                .tint(TreeHoleTheme.accent)
            Text("正在同步收件盒…")
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.ink)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 42)
        .treeHoleCard()
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 25.5, weight: .semibold))
                .foregroundStyle(TreeHoleTheme.mutedInk.opacity(0.85))

            Text("还没有收到内容")
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text("暂无，去广场点一下“收一条”。")
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .multilineTextAlignment(.center)

            Text(remainingReceiveText)
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 42)
        .treeHoleCard()
    }

    private func summaryTile(title: String, value: String, detail: String) -> some View {
        JidongOverviewTile(title: title, value: value, detail: detail)
    }

    private func inboxStep(title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)
            Text(detail)
                .font(.system(.caption, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineLimit(2)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func reloadInbox() async {
        isReloading = true
        await store.loadReceivedNotes()
        isReloading = false
    }
}

private struct ReceivedNoteCard: View {
    let entry: ReceivedNoteEntry

    private var interactionCount: Int {
        max(entry.post.commentCount, entry.post.replies.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 6) {
                RelativeTimeText(date: entry.receivedAt)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.mutedInk)

                Spacer()

                Text(entry.post.city)
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
            }

            Text(entry.post.content)
                .font(.system(.body, design: .rounded))
                .foregroundStyle(TreeHoleTheme.ink)
                .lineLimit(4)
                .lineSpacing(4)

            if let imageURL = entry.post.imageURL,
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
                .frame(height: 176)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            HStack(spacing: 8) {
                AvatarBadgeView(
                    avatarSymbol: entry.post.author.avatarSymbol,
                    avatarURL: entry.post.author.avatarURL,
                    size: 26,
                    cornerRadius: 10,
                    backgroundColor: TreeHoleTheme.blush.opacity(0.30),
                    foregroundColor: TreeHoleTheme.accent,
                    font: .caption
                )
                Text(entry.post.author.displayName)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(TreeHoleTheme.ink)
                EmotionPill(emotion: entry.post.emotion)
                Spacer()
                Text(interactionCount == 0 ? "待回应" : "\(interactionCount) 条互动")
                    .font(.system(.caption2, design: .rounded).weight(.bold))
                    .foregroundStyle(interactionCount == 0 ? TreeHoleTheme.mutedInk : TreeHoleTheme.secondaryAccent)
            }

            if let latestReply = entry.post.replies.first {
                Text("\(latestReply.authorName) · \(latestReply.content)")
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineLimit(2)
            }
        }
        .treeHoleCard()
    }
}

private struct ReceiveInboxFooter: View {
    let remainingReceiveText: String
    let latestEntry: ReceivedNoteEntry?
    let isReloading: Bool
    let isReceiving: Bool
    let onReceiveTap: () -> Void
    var disabled = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: onReceiveTap) {
                HStack {
                    Text(buttonTitle)
                        .font(.system(.headline, design: .rounded).weight(.bold))

                    Spacer()

                    Image(systemName: "arrow.down.message.fill")
                        .font(.system(size: 17, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 15)
                .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: TreeHoleTheme.accent.opacity(0.2), radius: 12, y: 6)
            }
            .buttonStyle(.plain)
            .disabled(disabled)

            Text(remainingReceiveText)
                .font(.system(.caption, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            Text("领取后会先进入结果页，同时自动回流到收件盒。")
                .font(.system(.caption, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.secondaryAccent.opacity(0.92))

            if let latestEntry {
                Text("最近回流：\(latestEntry.post.author.displayName) · \(latestEntry.post.content)")
                    .font(.system(.caption2, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineLimit(1)
            }
        }
    }

    private var buttonTitle: String {
        if isReceiving {
            return "正在收取…"
        }
        if isReloading {
            return "同步中…"
        }
        return "继续收一条"
    }
}

#Preview {
    NavigationStack {
        ReceivedNotesView()
            .environmentObject(AppStore(service: .mock))
    }
}

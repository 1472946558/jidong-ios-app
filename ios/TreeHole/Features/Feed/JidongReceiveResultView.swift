import SwiftUI

struct JidongReceiveResultView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("jidong.membership.tier") private var membershipRaw = JidongMembershipTier.free.rawValue
    @State private var receiveAlertMessage: String?
    @State private var isReceivingMore = false
    @State private var latestReceivedPost: Post?
    @State private var actionBanner: String?

    let post: Post

    private var membershipTier: JidongMembershipTier {
        JidongMembershipTier(rawValue: membershipRaw) ?? .free
    }

    private var displayedSeedPost: Post {
        latestReceivedPost ?? post
    }

    private var currentPost: Post {
        store.post(for: displayedSeedPost.id) ?? displayedSeedPost
    }

    private var activeContactSummary: ContactSummary {
        store.contact(for: currentPost.author.id) ?? ContactSummary(
            user: currentPost.author,
            matchedAtLabel: "刚刚收到",
            latestNote: currentPost.content,
            sharedTopic: "收一条"
        )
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

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    ReceiveResultStatusBar()
                    resultOverviewCard
                    receiveFlowCard

                    NavigationLink {
                        PostDetailView(post: currentPost)
                    } label: {
                        ReceivedNoteResultCard(post: currentPost)
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        JidongUserProfileView(user: currentPost.author, membershipTier: membershipTier) {
                            store.membershipPaywallPresented = true
                        }
                    } label: {
                        ReceiveResultActionRowView(
                            icon: "person.crop.circle.fill",
                            title: "查看对方资料",
                            detail: currentPost.author.identityLine.isEmpty ? currentPost.city : currentPost.author.identityLine
                        )
                    }
                    .buttonStyle(.plain)

                    NavigationLink(
                        destination: ConversationView(contact: activeContactSummary)
                            .environmentObject(store)
                    ) {
                        ReceiveResultActionRowView(
                            icon: "paperplane.fill",
                            title: "发悄悄话",
                            detail: membershipTier == .free ? "从一句近况开始，先轻量破冰" : "现在可以直接发起聊天"
                        )
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        ReceivedNotesView()
                            .environmentObject(store)
                    } label: {
                        ReceiveResultActionRowView(
                            icon: "tray.full.fill",
                            title: "收件盒",
                            detail: "当前已收 \(store.receivedNotes.count) 条，刚收到的内容也已同步进去"
                        )
                    }
                    .buttonStyle(.plain)

                    receiveAnotherCard
                }
                .padding(16)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("收一条")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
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
        .overlay(alignment: .bottom) {
            if let actionBanner {
                Text(actionBanner)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.82), in: Capsule())
                    .padding(.bottom, 28)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task(id: actionBanner) {
                        try? await Task.sleep(for: .seconds(1.5))
                        withAnimation(.easeOut(duration: 0.2)) {
                            self.actionBanner = nil
                        }
                    }
            }
        }
    }

    private var resultOverviewCard: some View {
        HStack(spacing: 12) {
            summaryTile(
                title: "收件盒",
                value: "\(store.receivedNotes.count) 条",
                detail: store.receivedNotes.isEmpty ? "这次领取会作为第一条" : "本次结果已经同步进收件盒"
            )
            summaryTile(
                title: "当前额度",
                value: remainingReceiveText,
                detail: membershipTier == .free ? "免费用户按日限制领取次数" : "当前会员档位可继续无限领取"
            )
        }
    }

    private var receiveFlowCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("当前回流状态")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Spacer()

                Text("已入收件盒")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: Capsule())
            }

            Text("这条内容已经自动存进收件盒。你可以现在私信，也可以先看资料或详情；如果还想继续筛，直接再收一条，历史不会丢。")
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(4)

            HStack(spacing: 10) {
                resultStep(title: "已收到", detail: "先看这条")
                resultStep(title: "可判断", detail: "决定要不要私信")
                resultStep(title: "可回看", detail: "历史都在收件盒")
            }
        }
        .treeHoleCard()
    }

    private var receiveAnotherCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("继续操作")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text("如果这条还不是你想接住的人，可以继续领取，新的结果会直接替换当前页面。")
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(4)

            Button {
                Task {
                    await receiveAnother()
                }
            } label: {
                HStack {
                    Text(isReceivingMore ? "领取中…" : "再收一条")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                    Spacer()
                    Image(systemName: "arrow.down.message.fill")
                        .font(.system(size: 17, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 15)
                .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(isReceivingMore)

            Text(remainingReceiveText)
                .font(.system(.caption, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            Text("继续领取只会刷新当前结果页，之前收到的内容仍然保留在收件盒。")
                .font(.system(.caption, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.secondaryAccent.opacity(0.92))
        }
        .treeHoleCard()
    }

    private func summaryTile(title: String, value: String, detail: String) -> some View {
        JidongOverviewTile(title: title, value: value, detail: detail)
    }

    private func receiveAnother() async {
        if let blockMessage = JidongEntitlements.blockMessage(for: .receiveOne, tier: membershipTier) {
            receiveAlertMessage = blockMessage
            store.membershipPaywallPresented = true
            return
        }

        isReceivingMore = true
        defer { isReceivingMore = false }

        switch await store.receiveOneNote() {
        case let .success(post):
            _ = JidongEntitlements.consume(.receiveOne, tier: membershipTier)
            latestReceivedPost = post
            await store.loadReceivedNotes()
            withAnimation(.easeOut(duration: 0.2)) {
                actionBanner = "已替换为新的结果，并同步回流到收件盒"
            }
        case let .empty(message), let .failure(message):
            receiveAlertMessage = message
        }
    }

    private func resultStep(title: String, detail: String) -> some View {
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
}

private struct ReceiveResultStatusBar: View {
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("刚刚收到")
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(TreeHoleTheme.secondaryAccent.opacity(0.10), in: Capsule())

            VStack(alignment: .leading, spacing: 4) {
                Text("这条内容已进入收件盒")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)
                Text("现在可以直接看详情、发悄悄话，或者稍后回到收件盒继续。")
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineSpacing(3)
            }

            Spacer(minLength: 0)
        }
    }
}

private struct ReceiveResultActionRowView: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                .frame(width: 28, height: 28)
                .padding(8)
                .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text(detail)
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineSpacing(3)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                .padding(.top, 4)
        }
        .treeHoleCard()
    }
}

private struct ReceivedNoteResultCard: View {
    let post: Post

    private var interactionCount: Int {
        max(post.commentCount, post.replies.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                AvatarBadgeView(
                    avatarSymbol: post.author.avatarSymbol,
                    avatarURL: post.author.avatarURL,
                    size: 48,
                    cornerRadius: 16,
                    backgroundColor: Color.white.opacity(0.15),
                    foregroundColor: .white,
                    font: .headline
                )

                VStack(alignment: .leading, spacing: 5) {
                    Text(post.author.displayName)
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)

                    Text(post.author.identityLine.isEmpty ? post.city : post.author.identityLine)
                        .font(.system(.caption, design: .rounded).weight(.medium))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }

                Spacer()

                EmotionPill(emotion: post.emotion)
            }

            Text(post.content)
                .font(.system(.body, design: .rounded))
                .foregroundStyle(TreeHoleTheme.ink)
                .lineSpacing(4)

            HStack(spacing: 10) {
                resultMeta(text: interactionCount == 0 ? "待回应" : "\(interactionCount) 条回应", tint: interactionCount == 0 ? TreeHoleTheme.mutedInk : TreeHoleTheme.secondaryAccent)
                resultMeta(text: post.city, tint: TreeHoleTheme.accent)
                Spacer()
                Label("查看", systemImage: "arrow.right.circle.fill")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
            }
        }
        .treeHoleCard()
    }

    private func resultMeta(text: String, tint: Color) -> some View {
        Text(text)
            .font(.system(.caption, design: .rounded).weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(tint.opacity(0.10), in: Capsule())
    }
}

#Preview {
    NavigationStack {
        JidongReceiveResultView(post: MockSeed.posts[0])
            .environmentObject(AppStore(service: .mock))
    }
}

import SwiftUI

struct ConversationView: View {
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var store: AppStore
    @AppStorage("jidong.membership.tier") private var membershipRaw = JidongMembershipTier.free.rawValue
    @AppStorage("jidong.phrasebook.lastCopied") private var lastCopiedPhrase = ""

    let contact: ContactSummary

    @State private var draft = ""
    @State private var isSending = false
    @State private var sendError: String?
    @State private var nicknameSheetPresented = false
    @State private var paywallPresented = false
    @State private var actionBanner: String?
    @State private var isRefreshingConversation = false
    @State private var lastConversationRefreshAt: Date?

    private var membershipTier: JidongMembershipTier {
        JidongMembershipTier(rawValue: membershipRaw) ?? .free
    }

    private var currentConversation: ContactConversation? {
        store.conversation(for: contact.user.id)
    }

    private var currentContact: ContactSummary {
        currentConversation?.contact ?? contact
    }

    private var messages: [DirectMessage] {
        currentConversation?.messages ?? []
    }

    private var isBlockedContact: Bool {
        store.isBlocked(userID: contact.user.id)
    }

    private var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending
    }

    private var contactDisplayName: String {
        store.contactDisplayName(currentContact)
    }

    private var remainingMessageHint: String {
        switch membershipTier {
        case .free:
            return "今日还可免费私信 \(JidongEntitlements.remainingCount(for: .privateMessage, tier: membershipTier) ?? 0) 次"
        case .monthly, .lifetime:
            return "当前会员档位可无限私信"
        }
    }

    private var newlyReadCount: Int {
        currentConversation?.newlyReadCount ?? contact.unreadMessageCount
    }

    private var relationshipStageTitle: String {
        if messages.isEmpty { return "刚建立联系" }
        if messages.count < 4 { return "试探开聊中" }
        return "对话已打开"
    }

    private var relationshipStageDetail: String {
        if messages.isEmpty { return "先从一句轻一点的近况或共同话题切进去。" }
        if messages.count < 4 { return "已经不是第一句了，适合顺着对方刚才的情绪继续追问。 " }
        return "现在可以慢慢交换更多真实信息，关系已经在往前走。"
    }

    private var quickReplies: [String] {
        let sharedTopic = currentContact.sharedTopic.trimmingCharacters(in: .whitespacesAndNewlines)
        let topicLine = sharedTopic.isEmpty ? "最近状态" : sharedTopic

        return [
            "刚看到你的这句了，今天过得还顺利吗？",
            "你刚刚提到\(topicLine)，我其实也挺有共鸣的。",
            "如果你愿意，我们可以先慢慢聊聊今天的心情。"
        ]
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        headerCard

                        conversationStateCard

                        if let sendError {
                            sendErrorCard(sendError)
                        }

                        if store.isLoadingOlderMessages(userID: contact.user.id) {
                            loadingOlderCard
                        } else if store.canLoadOlderMessages(userID: contact.user.id) {
                            loadOlderButton
                        }

                        if messages.isEmpty {
                            Text("刚成为联系人，先从一句近况开始吧。")
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.top, 32)
                        } else {
                            ForEach(messages) { message in
                                messageBubble(message)
                                    .id(message.id)
                            }
                        }
                    }
                    .padding(16)
                    .padding(.bottom, 100)
                }
                .onChange(of: messages.last?.id) { lastID in
                    guard let lastID else { return }
                    withAnimation(.easeOut(duration: 0.25)) {
                        proxy.scrollTo(lastID, anchor: .bottom)
                    }
                }
            }
        }
        .navigationTitle(contactDisplayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    Button {
                        Task {
                            await refreshConversation(manual: true)
                        }
                    } label: {
                        if isRefreshingConversation {
                            ProgressView()
                                .tint(TreeHoleTheme.accent)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 14, weight: .bold))
                        }
                    }
                    .foregroundStyle(TreeHoleTheme.accent)
                    .disabled(isRefreshingConversation)

                    Button("改备注") {
                        nicknameSheetPresented = true
                    }
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(TreeHoleTheme.accent)
                }
            }
        }
        .task(id: contact.user.id) {
            await refreshConversation()

            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(8))
                guard !Task.isCancelled else { break }
                await refreshConversation()
            }
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            Task {
                await refreshConversation()
            }
        }
        .sheet(isPresented: $nicknameSheetPresented) {
            ContactNicknameSheet(
                currentDisplayName: currentContact.user.displayName,
                currentNickname: store.contactNickname(for: currentContact.user.id)
            ) { nickname in
                await store.updateContactNickname(userID: currentContact.user.id, nickname: nickname)
            }
        }
        .sheet(isPresented: $paywallPresented) {
            JidongMembershipPaywallView(currentTier: membershipTier) { tier in
                Task {
                    if let resolvedTier = await store.purchaseMembership(tier) {
                        membershipRaw = resolvedTier.rawValue
                        actionBanner = "已开通 \(resolvedTier.title)，现在可以继续私信。"
                    } else {
                        sendError = "会员开通失败，请稍后再试。"
                    }
                }
            } onRestore: {
                Task {
                    if let tier = await store.restoreMembership() {
                        membershipRaw = tier.rawValue
                        actionBanner = "已恢复 \(tier.title) 权益。"
                    } else {
                        sendError = "暂无可恢复购买记录。"
                    }
                }
            }
            .environmentObject(store)
        }
        .safeAreaInset(edge: .bottom) {
            Group {
                if isBlockedContact {
                    blockedComposerBar
                } else {
                    composerBar
                }
            }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 12)
                .background(.ultraThinMaterial)
        }
        .overlay(alignment: .bottom) {
            if let actionBanner {
                Text(actionBanner)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.78), in: Capsule())
                    .padding(.bottom, 112)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task(id: actionBanner) {
                        try? await Task.sleep(for: .seconds(1.8))
                        withAnimation(.easeOut(duration: 0.2)) {
                            self.actionBanner = nil
                        }
                    }
            }
        }
    }

    private var headerCard: some View {
        HStack(alignment: .top, spacing: 14) {
            AvatarBadgeView(
                avatarSymbol: currentContact.user.avatarSymbol,
                avatarURL: currentContact.user.avatarURL,
                size: 50,
                cornerRadius: 18,
                font: .title2
            )

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(contactDisplayName)
                            .font(.system(.headline, design: .rounded).weight(.semibold))
                            .foregroundStyle(TreeHoleTheme.ink)
                        if contactDisplayName != currentContact.user.displayName {
                            Text("原名：\(currentContact.user.displayName)")
                                .font(.system(.caption, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                        }
                    }
                    Spacer()
                    Text(currentContact.matchedAtLabel)
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }

                Text(currentContact.user.identityLine.isEmpty ? "\(currentContact.user.city) · \(currentContact.sharedTopic)" : "\(currentContact.user.identityLine) · \(currentContact.sharedTopic)")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)

                Text(currentContact.user.tagline)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.ink.opacity(0.88))

                if !currentContact.user.profileTags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(currentContact.user.profileTags.prefix(4), id: \.self) { tag in
                                Text(tag)
                                    .font(.system(.caption2, design: .rounded).weight(.semibold))
                                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: Capsule())
                            }
                        }
                    }
                }

                if membershipTier == .free {
                    Text(remainingMessageHint)
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(TreeHoleTheme.secondaryAccent)
                }

                if isBlockedContact {
                    Text("已加入黑名单，当前会话不可继续发送新消息。")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.accent)
                }
            }
        }
        .treeHoleCard()
    }

    private var conversationStateCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                JidongConversationMiniTile(title: "当前关系", value: relationshipStageTitle, detail: currentContact.sharedTopic)
                JidongConversationMiniTile(
                    title: "互动状态",
                    value: newlyReadCount > 0 ? "刚读完未读" : (messages.isEmpty ? "未开聊" : "进行中"),
                    detail: newlyReadCount > 0 ? "本次已同步读掉 \(newlyReadCount) 条新消息" : remainingMessageHint
                )
            }

            Text(messages.isEmpty ? "第一句建议先轻一点，比如问问对方今天过得怎么样，或者从共同话题切进去。" : "如果消息发送失败，可以直接点失败消息下方重试；输入框里的内容也会自动保留。")
                .font(.system(.caption, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(3)

            if isBlockedContact {
                JidongStatusLine(
                    icon: "hand.raised.slash.fill",
                    title: "黑名单已生效",
                    detail: "这个联系人已经从正常互动入口移除。若要恢复聊天，需要先从黑名单里解除。"
                )
            }

            if newlyReadCount > 0 {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.bubble.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(TreeHoleTheme.secondaryAccent)

                    Text("这次打开会话时，系统已经帮你同步标记 \(newlyReadCount) 条未读消息。")
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(TreeHoleTheme.ink.opacity(0.84))
                        .lineSpacing(3)

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(TreeHoleTheme.secondaryAccent.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            VStack(spacing: 10) {
                conversationHintRow(icon: "bubble.left.and.text.bubble.right.fill", title: "当前建议", detail: relationshipStageDetail)
                conversationHintRow(icon: "doc.on.doc.fill", title: "快捷语联动", detail: lastCopiedPhrase.isEmpty ? "你可以先去快捷语页复制一句开场白，再回来直接带入输入框。" : "检测到你刚复制过一句快捷语，点输入框左侧按钮就能直接带入。")
                conversationHintRow(
                    icon: "clock.arrow.trianglehead.counterclockwise.rotate.90",
                    title: "同步状态",
                    detail: lastConversationRefreshAt.map { "最近一次同步：\($0.formatted(date: .omitted, time: .shortened))" } ?? "进入页面后会自动同步会话，也可以手动刷新。"
                )
            }

            if !isBlockedContact {
                quickReplySection
            }
        }
        .treeHoleCard()
    }

    private func messageBubble(_ message: DirectMessage) -> some View {
        VStack(alignment: message.isMine ? .trailing : .leading, spacing: 6) {
            Text(message.isMine ? "我" : contactDisplayName)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            Text(message.content)
                .font(.system(.body, design: .rounded))
                .foregroundStyle(message.isMine ? .white : TreeHoleTheme.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    message.isMine ? TreeHoleTheme.accent : Color.white.opacity(0.92),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )

            HStack(spacing: 8) {
                RelativeTimeText(date: message.createdAt)
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.mutedInk)

                if let deliveryLabel = message.deliveryLabel {
                    Text(deliveryLabel)
                        .font(.system(.caption2, design: .rounded).weight(.semibold))
                        .foregroundStyle(message.localState == .failed ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk)
                }
            }

            if message.localState == .failed {
                Button("重试这条消息") {
                    retryMessage(message)
                }
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.accent)
            }
        }
        .frame(maxWidth: .infinity, alignment: message.isMine ? .trailing : .leading)
    }

    private var loadOlderButton: some View {
        Button {
            Task {
                await store.loadConversation(userID: contact.user.id, loadOlder: true)
            }
        } label: {
            Label("加载更早消息", systemImage: "clock.arrow.trianglehead.counterclockwise.rotate.90")
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .treeHoleCard()
    }

    private var loadingOlderCard: some View {
        HStack(spacing: 10) {
            ProgressView()
                .tint(TreeHoleTheme.secondaryAccent)
            Text("正在加载更早消息…")
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .treeHoleCard()
    }

    private var composerBar: some View {
        HStack(spacing: 12) {
            if !lastCopiedPhrase.isEmpty {
                Button {
                    draft = lastCopiedPhrase
                    actionBanner = "已带入最近复制的快捷语"
                } label: {
                    Image(systemName: "doc.on.doc.fill")
                        .font(.system(size: 15.3, weight: .bold))
                        .foregroundStyle(TreeHoleTheme.secondaryAccent)
                        .frame(width: 42, height: 42)
                        .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            TextField("认真回一句近况，关系就会继续往前走。", text: $draft, axis: .vertical)
                .textInputAutocapitalization(.never)
                .lineLimit(1 ... 4)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.95), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

            Button(action: sendMessage) {
                Image(systemName: isSending ? "hourglass.circle.fill" : "arrow.up.circle.fill")
                    .font(.system(size: 25.5))
                    .foregroundStyle(canSend ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk.opacity(0.45))
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
        }
    }

    private var quickReplySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("建议回复")
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            ForEach(quickReplies, id: \.self) { reply in
                Button {
                    sendSuggestedMessage(reply)
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(TreeHoleTheme.secondaryAccent)
                            .padding(.top, 2)

                        Text(reply)
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                            .foregroundStyle(TreeHoleTheme.ink)
                            .multilineTextAlignment(.leading)

                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(isSending)
            }
        }
    }

    private var blockedComposerBar: some View {
        VStack(spacing: 10) {
            Text("已拉黑该联系人，输入框已关闭。")
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Button {
                store.unblock(userID: contact.user.id)
                actionBanner = "已从黑名单移除，可以继续聊天了。"
            } label: {
                Text("从黑名单移除")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(TreeHoleTheme.secondaryAccent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
        }
    }

    private func sendErrorCard(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(TreeHoleTheme.accent)

            Text(message)
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(TreeHoleTheme.ink.opacity(0.9))

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .treeHoleCard()
    }

    private func sendMessage() {
        let content = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else { return }
        performSend(content: content, clearDraftOnSuccess: true)
    }

    private func sendSuggestedMessage(_ content: String) {
        performSend(content: content, clearDraftOnSuccess: false)
    }

    private func performSend(content: String, clearDraftOnSuccess: Bool) {
        guard !isBlockedContact else {
            sendError = "你已将对方加入黑名单，解除后才能继续发送消息。"
            return
        }

        let cleanContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanContent.isEmpty else { return }

        if let blockMessage = JidongEntitlements.blockMessage(for: .privateMessage, tier: membershipTier) {
            sendError = blockMessage
            paywallPresented = true
            return
        }

        isSending = true
        sendError = nil

        Task {
            let success = await store.sendMessage(userID: contact.user.id, content: cleanContent)

            await MainActor.run {
                isSending = false
                if success {
                    _ = JidongEntitlements.consume(.privateMessage, tier: membershipTier)
                    if clearDraftOnSuccess {
                        draft = ""
                    }
                    actionBanner = "消息已发出，继续聊下去吧。"
                } else {
                    if clearDraftOnSuccess {
                        draft = cleanContent
                    }
                    sendError = "消息暂时没发出去，输入内容已经帮你保留了，你可以直接重试。"
                }
            }
        }
    }

    private func retryMessage(_ message: DirectMessage) {
        guard message.localState == .failed else { return }
        isSending = true
        sendError = nil

        Task {
            let success = await store.retryFailedMessage(userID: contact.user.id, localMessageID: message.id)
            await MainActor.run {
                isSending = false
                if success {
                    actionBanner = "这条消息已经重新发出。"
                } else {
                    sendError = "这条消息重试失败了，你可以再试一次。"
                }
            }
        }
    }

    private func refreshConversation(manual: Bool = false) async {
        await MainActor.run {
            if manual {
                isRefreshingConversation = true
            }
        }

        await store.loadConversation(userID: contact.user.id)

        await MainActor.run {
            lastConversationRefreshAt = .now
            if manual {
                isRefreshingConversation = false
                if let conversation = currentConversation {
                    actionBanner = conversation.newlyReadCount > 0
                        ? "刚同步已读 \(conversation.newlyReadCount) 条新消息。"
                        : "会话已经同步到最新状态。"
                } else {
                    actionBanner = "会话已经刷新。"
                }
            }
        }
    }
}

private func conversationHintRow(icon: String, title: String, detail: String) -> some View {
    HStack(alignment: .top, spacing: 10) {
        Image(systemName: icon)
            .font(.system(size: 11.9, weight: .bold))
            .foregroundStyle(TreeHoleTheme.secondaryAccent)
            .frame(width: 18, height: 18)

        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text(detail)
                .font(.system(.caption2, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(3)
        }

        Spacer(minLength: 0)
    }
}

private struct JidongConversationMiniTile: View {
    let title: String
    let value: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            Text(value)
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)
                .lineLimit(1)

            Text(detail)
                .font(.system(.caption2, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct ContactNicknameSheet: View {
    @Environment(\.dismiss) private var dismiss

    let currentDisplayName: String
    let onSave: (String) async -> Bool

    @State private var nickname: String
    @State private var isSaving = false
    @State private var saveError: String?

    init(
        currentDisplayName: String,
        currentNickname: String,
        onSave: @escaping (String) async -> Bool
    ) {
        self.currentDisplayName = currentDisplayName
        self.onSave = onSave
        _nickname = State(initialValue: currentNickname)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                TreeHoleBackground()

                VStack(alignment: .leading, spacing: 16) {
                    Text("给联系人改个你更容易记住的备注名。清空后会恢复成对方原名。")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                        .treeHoleCard()

                    if let saveError {
                        Text(saveError)
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.accent)
                            .treeHoleCard()
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("当前原名")
                            .font(.system(.caption, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.mutedInk)

                        Text(currentDisplayName)
                            .font(.system(.headline, design: .rounded).weight(.semibold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        TextField("输入备注名", text: $nickname)
                            .textInputAutocapitalization(.never)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .treeHoleCard()

                    Button(action: save) {
                        Text(isSaving ? "保存中…" : "保存备注")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .disabled(isSaving)

                    Button("恢复原名") {
                        nickname = ""
                        save()
                    }
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .frame(maxWidth: .infinity)
                    .disabled(isSaving)

                    Spacer()
                }
                .padding(16)
            }
            .navigationTitle("联系人备注")
            .navigationBarTitleDisplayMode(.inline)
            .jidongSubpageBackButton()
        }
        .presentationDetents([.medium])
    }

    private func save() {
        isSaving = true
        saveError = nil

        Task {
            let success = await onSave(nickname)
            await MainActor.run {
                isSaving = false
                if success {
                    dismiss()
                } else {
                    saveError = "备注暂时没保存成功，可以再试一次。"
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        ConversationView(contact: MockSeed.contacts[0])
            .environmentObject(AppStore(service: .mock))
    }
}

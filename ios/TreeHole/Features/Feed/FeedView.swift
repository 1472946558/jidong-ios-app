import SwiftUI

struct FeedView: View {
    @EnvironmentObject private var store: AppStore

    let onComposeTap: () -> Void

    @State private var selectedFilter: DiscoverFilter = .recommended
    @State private var receivedPost: Post?
    @State private var receiveDestinationPresented = false
    @State private var receiveAlertMessage: String?

    private var filteredPosts: [Post] {
        store.discoverPosts(for: selectedFilter)
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    coverCard
                    filterStrip

                    LazyVStack(spacing: 14) {
                        if filteredPosts.isEmpty, store.loadSource != .loading {
                            emptyState
                        } else {
                            ForEach(filteredPosts) { post in
                                NavigationLink {
                                    PostDetailView(post: post)
                                } label: {
                                    PostCardView(post: post)
                                }
                                .buttonStyle(.plain)
                                .onAppear {
                                    guard post.id == filteredPosts.last?.id else { return }
                                    Task {
                                        await store.loadMoreDiscoverFeed(selectedFilter)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 120)
            }
            .refreshable {
                await store.refreshForDiscover(selectedFilter)
            }
        }
        .navigationTitle("发现")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    ReceivedNotesView()
                } label: {
                    Label("收件盒", systemImage: "tray.full.fill")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(TreeHoleTheme.accent)
                }
            }
        }
        .task {
            await store.ensureDiscoverFeedLoaded(selectedFilter)
        }
        .navigationDestination(isPresented: $receiveDestinationPresented) {
            if let receivedPost {
                PostDetailView(post: receivedPost)
            }
        }
        .onChange(of: selectedFilter) { filter in
            Task {
                await store.ensureDiscoverFeedLoaded(filter)
            }
        }
        .alert("收一条", isPresented: Binding(
            get: { receiveAlertMessage != nil },
            set: { newValue in
                if !newValue {
                    receiveAlertMessage = nil
                }
            }
        )) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(receiveAlertMessage ?? "")
        }
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 14) {
                Button(action: onComposeTap) {
                    Label("发一条", systemImage: "square.and.pencil")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(TreeHoleTheme.accent, in: Capsule())
                        .foregroundStyle(.white)
                        .shadow(color: TreeHoleTheme.accent.opacity(0.28), radius: 18, y: 10)
                }

                Button {
                    Task {
                        switch await store.receiveOneNote() {
                        case let .success(post):
                            receivedPost = post
                            receiveDestinationPresented = true
                        case let .empty(message), let .failure(message):
                            receiveAlertMessage = message
                        }
                    }
                } label: {
                    Label("收一条", systemImage: "tray.and.arrow.down.fill")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(TreeHoleTheme.secondaryAccent, in: Capsule())
                        .foregroundStyle(.white)
                        .shadow(color: TreeHoleTheme.secondaryAccent.opacity(0.24), radius: 18, y: 10)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 88)
        }
    }

    private var coverCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("悸动")
                        .font(.system(.largeTitle, design: .serif).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)
                    Text("同城交友 · 情感陪伴")
                        .font(.system(.headline, design: .rounded).weight(.semibold))
                        .foregroundStyle(TreeHoleTheme.accent)
                }

                Spacer()

                AvatarBadgeView(
                    avatarSymbol: store.effectiveCurrentUser.avatarSymbol,
                    avatarURL: store.effectiveCurrentUser.avatarURL,
                    size: 52,
                    cornerRadius: 18,
                    backgroundColor: Color.white.opacity(0.9),
                    foregroundColor: TreeHoleTheme.accent,
                    font: .title2
                )
            }

            Text("像朋友圈一样，看见同城里真实、克制、愿意被认真接住的表达。")
                .font(.system(.body, design: .rounded))
                .foregroundStyle(TreeHoleTheme.ink.opacity(0.92))

            HStack(spacing: 8) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 9, height: 9)
                Text(store.loadSource.title)
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .foregroundStyle(TreeHoleTheme.mutedInk)

                Spacer(minLength: 0)

                if store.loadSource != .idle {
                    Button {
                        Task {
                            await store.refreshForDiscover(selectedFilter)
                        }
                    } label: {
                        Label("刷新", systemImage: "arrow.clockwise")
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                            .foregroundStyle(TreeHoleTheme.accent)
                    }
                    .buttonStyle(.plain)
                }
            }

            Text(store.loadSource.detail)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            if case .error = store.loadSource {
                Button {
                    Task {
                        await store.refreshForDiscover(selectedFilter)
                    }
                } label: {
                    Label("重新连接", systemImage: "arrow.clockwise")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(TreeHoleTheme.accent)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(TreeHoleTheme.blush.opacity(0.22), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 12) {
                coverStat(value: "\(filteredPosts.count)", title: selectedFilter == .nearby ? "同城动态" : "发现动态")
                coverStat(value: "\(store.contacts.count)", title: "联系人")
                coverStat(value: store.currentUser.city.isEmpty ? "未定位" : store.currentUser.city, title: "当前城市")
            }
        }
        .treeHoleCard()
    }

    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(DiscoverFilter.allCases) { filter in
                    Button {
                        selectedFilter = filter
                    } label: {
                        Text(filter.title)
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(selectedFilter == filter ? .white : TreeHoleTheme.ink)
                            .padding(.horizontal, 15)
                            .padding(.vertical, 10)
                            .background(
                                Capsule()
                                    .fill(selectedFilter == filter ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func coverStat(value: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(value)
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)
            Text(title)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TreeHoleTheme.Surface.elevated, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var statusColor: Color {
        switch store.loadSource {
        case .idle:
            return TreeHoleTheme.Text.tertiary
        case .loading:
            return TreeHoleTheme.Status.warning
        case .demo:
            return TreeHoleTheme.accent
        case .remote:
            return TreeHoleTheme.Status.success
        case .error:
            return TreeHoleTheme.Status.error
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: selectedFilter == .nearby ? "location.slash" : "text.bubble")
                .font(.system(size: 23.8, weight: .semibold))
                .foregroundStyle(TreeHoleTheme.mutedInk.opacity(0.85))

            Text(selectedFilter == .nearby ? "这个城市暂时还没有新的纸条" : "还没有新的内容")
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text(selectedFilter == .nearby ? "等有人在你所在城市发出新的表达，这里会第一时间出现。" : "先发出第一张小纸条，发现页就会慢慢活起来。")
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .treeHoleCard()
    }
}

struct PostCardView: View {
    let post: Post

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                AvatarBadgeView(
                    avatarSymbol: post.author.avatarSymbol,
                    avatarURL: post.author.avatarURL,
                    size: 46,
                    cornerRadius: 16
                )

                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .center) {
                        Text(post.author.displayName)
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)
                        if post.isMine {
                            Text("我")
                                .font(.system(.caption2, design: .rounded).weight(.bold))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .background(TreeHoleTheme.accent.opacity(0.14), in: Capsule())
                                .foregroundStyle(TreeHoleTheme.accent)
                        }
                        if !post.isMine {
                            followStatePill
                        }
                    }

                    HStack(spacing: 0) {
                        Text(post.author.identityLine.isEmpty ? "\(post.city) · " : "\(post.author.identityLine) · ")
                        RelativeTimeText(date: post.createdAt)
                    }
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.mutedInk)

                    Text(post.author.tagline)
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk.opacity(0.92))

                    if !post.author.profileTags.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(post.author.profileTags.prefix(3), id: \.self) { tag in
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
                }

                Spacer()

                EmotionPill(emotion: post.emotion)
            }

            Text(post.content)
                .font(.system(.body, design: .rounded))
                .foregroundStyle(TreeHoleTheme.ink)
                .lineSpacing(5)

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
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                            VStack(spacing: 8) {
                                Image(systemName: "photo")
                                Text("图片暂时加载失败")
                                    .font(.system(.caption, design: .rounded).weight(.semibold))
                            }
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                        }
                    case .empty:
                        ZStack {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                            ProgressView()
                                .tint(TreeHoleTheme.secondaryAccent)
                        }
                    @unknown default:
                        EmptyView()
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 204)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            if !post.replies.isEmpty {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(post.replies.prefix(2)) { reply in
                        Text("\(reply.authorName)：\(reply.content)")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.ink.opacity(0.86))
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(TreeHoleTheme.sand.opacity(0.95), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            HStack(spacing: 18) {
                metaItem(systemName: post.isLiked ? "message.fill" : "message", value: "\(post.likeCount)", tint: post.isLiked ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk)
                metaItem(systemName: "message", value: "\(post.commentCount)", tint: TreeHoleTheme.mutedInk)
                metaItem(systemName: "location", value: post.city, tint: TreeHoleTheme.secondaryAccent)
            }
        }
        .treeHoleCard()
    }

    private func metaItem(systemName: String, value: String, tint: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemName)
            Text(value)
        }
        .font(.system(.caption, design: .rounded).weight(.semibold))
        .foregroundStyle(tint)
    }

    private var followStatePill: some View {
        Text(post.isMutualFollow ? "已互关" : (post.isFollowingAuthor ? "已关注" : "未关注"))
            .font(.system(.caption2, design: .rounded).weight(.bold))
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(
                (post.isMutualFollow ? TreeHoleTheme.secondaryAccent.opacity(0.16) : TreeHoleTheme.sand),
                in: Capsule()
            )
            .foregroundStyle(post.isMutualFollow ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.mutedInk)
    }
}

struct PostDetailView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("jidong.membership.tier") private var membershipRaw = JidongMembershipTier.free.rawValue

    let post: Post
    @State private var commentPresented = false
    @State private var reportPresented = false
    @State private var actionBanner: String?
    @State private var activeContact: ContactSummary?

    private var membershipTier: JidongMembershipTier {
        JidongMembershipTier(rawValue: membershipRaw) ?? .free
    }

    private var currentPost: Post {
        store.post(for: post.id) ?? post
    }

    private var activeContactSummary: ContactSummary {
        store.contact(for: currentPost.author.id) ?? ContactSummary(
            user: currentPost.author,
            matchedAtLabel: "刚刚看见",
            latestNote: currentPost.content,
            sharedTopic: "悄悄话详情"
        )
    }

    private var interactionCount: Int {
        max(currentPost.commentCount, currentPost.replies.count)
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    PostCardView(post: currentPost)

                    if !currentPost.isMine {
                        NavigationLink {
                            JidongUserProfileView(user: currentPost.author, membershipTier: membershipTier) {
                                store.membershipPaywallPresented = true
                            }
                        } label: {
                            HStack(spacing: 12) {
                                AvatarBadgeView(
                                    avatarSymbol: currentPost.author.avatarSymbol,
                                    avatarURL: currentPost.author.avatarURL,
                                    size: 42,
                                    cornerRadius: 14,
                                    backgroundColor: TreeHoleTheme.blush.opacity(0.24),
                                    foregroundColor: TreeHoleTheme.accent,
                                    font: .headline
                                )

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("查看对方资料")
                                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.ink)
                                    Text(currentPost.author.identityLine.isEmpty ? currentPost.city : currentPost.author.identityLine)
                                        .font(.system(.caption, design: .rounded).weight(.medium))
                                        .foregroundStyle(TreeHoleTheme.mutedInk)
                                        .lineLimit(1)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                            }
                            .padding(14)
                            .background(TreeHoleTheme.sand.opacity(0.9), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }

                    HStack(spacing: 12) {
                        if !currentPost.isMine {
                            actionButton(
                                systemName: currentPost.isMutualFollow ? "person.2.fill" : (currentPost.isFollowingAuthor ? "person.fill.checkmark" : "person.badge.plus"),
                                title: currentPost.isMutualFollow ? "已互关" : (currentPost.isFollowingAuthor ? "已关注" : "关注"),
                                tint: currentPost.isMutualFollow ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent
                            ) {
                                let wasFollowing = currentPost.isFollowingAuthor || currentPost.isMutualFollow
                                Task {
                                    let success = await store.follow(userID: currentPost.author.id)
                                    await MainActor.run {
                                        guard success else {
                                            showBanner("关注失败，请稍后重试")
                                            return
                                        }
                                        showBanner(wasFollowing ? "关注状态已同步" : "已关注对方，返回广场也会同步更新")
                                    }
                                }
                            }
                        }

                        actionButton(
                            systemName: currentPost.isLiked ? "message.fill" : "message",
                            title: currentPost.isLiked ? "已赞" : "点赞",
                            tint: currentPost.isLiked ? TreeHoleTheme.accent : TreeHoleTheme.ink
                        ) {
                            let wasLiked = currentPost.isLiked
                            Task {
                                let success = await store.like(postID: currentPost.id)
                                await MainActor.run {
                                    showBanner(success ? (wasLiked ? "已经点过赞了" : "已送出一个回应") : "点赞失败，请稍后重试")
                                }
                            }
                        }

                        if !currentPost.isMine {
                            actionButton(systemName: "paperplane.fill", title: "私信", tint: TreeHoleTheme.secondaryAccent) {
                                if store.isBlocked(userID: currentPost.author.id) {
                                    showBanner("这个用户已经在黑名单中")
                                } else {
                                    activeContact = activeContactSummary
                                }
                            }
                        }

                        actionButton(systemName: "message.fill", title: "评论", tint: TreeHoleTheme.secondaryAccent) {
                            commentPresented = true
                        }

                        actionButton(systemName: "exclamationmark.bubble.fill", title: "举报", tint: TreeHoleTheme.mutedInk) {
                            reportPresented = true
                        }
                    }
                    .treeHoleCard()

                    PostRepliesSection(post: currentPost, interactionCount: interactionCount) {
                        commentPresented = true
                    }
                }
                .padding(16)
                .padding(.bottom, 30)
            }

            if let actionBanner {
                VStack {
                    Spacer()

                    Text(actionBanner)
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
        .navigationTitle("悄悄话详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
        .sheet(isPresented: $commentPresented) {
            CommentComposerSheet(post: currentPost) { content in
                let success = await store.comment(postID: currentPost.id, content: content)
                if success {
                    await MainActor.run {
                        showBanner("已发送评论，这条动态的互动已更新")
                    }
                }
                return success
            }
        }
        .sheet(isPresented: $reportPresented) {
            ReportPostSheet(post: currentPost) { reason in
                let success = await store.report(postID: currentPost.id, reason: reason)
                if success {
                    await MainActor.run {
                        showBanner("已提交举报，系统会尽快处理")
                    }
                }
                return success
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
            }
        }
    }

    private func actionButton(systemName: String, title: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemName)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.88), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    @MainActor
    private func showBanner(_ message: String) {
        actionBanner = message
        dismissBannerAfterDelay()
    }

    private func dismissBannerAfterDelay() {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            withAnimation(.easeOut(duration: 0.2)) {
                actionBanner = nil
            }
        }
    }
}

private struct PostRepliesSection: View {
    let post: Post
    let interactionCount: Int
    let onCommentTap: () -> Void

    private var hintText: String? {
        guard post.commentCount > post.replies.count else { return nil }
        return "已展示最近 \(post.replies.count) 条回应"
    }

    private var emptyText: String {
        post.isMine ? "还没有新的回应。" : "还没有人回应，留下第一句吧。"
    }

    private var composerTitle: String {
        post.isMine ? "补充一下" : "写回应"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("回应 \(interactionCount)")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Spacer()

                if let hintText {
                    Text(hintText)
                        .font(.system(.caption, design: .rounded).weight(.medium))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }
            }

            if post.replies.isEmpty {
                Text(emptyText)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ForEach(post.replies) { reply in
                    PostReplyRowView(reply: reply)
                }
            }

            Button(action: onCommentTap) {
                Label(composerTitle, systemImage: "square.and.pencil")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(TreeHoleTheme.secondaryAccent.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .treeHoleCard()
    }
}

private struct PostReplyRowView: View {
    let reply: ReplySnippet

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(reply.authorName)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Spacer()

                RelativeTimeText(date: reply.createdAt)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            }

            Text(reply.content)
                .font(.system(.body, design: .rounded))
                .foregroundStyle(TreeHoleTheme.ink.opacity(0.88))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.86), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct CommentComposerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var content = ""
    @State private var submitting = false

    let post: Post
    let onSubmit: (String) async -> Bool

    private var isDisabled: Bool {
        content.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 || submitting
    }

    var body: some View {
        NavigationStack {
            ZStack {
                TreeHoleBackground()

                VStack(alignment: .leading, spacing: 16) {
                    sheetHeader(
                        title: "写评论",
                        actionTitle: submitting ? "发送中…" : "发送",
                        actionDisabled: isDisabled
                    ) {
                        Task {
                            submitting = true
                            let success = await onSubmit(content.trimmingCharacters(in: .whitespacesAndNewlines))
                            submitting = false
                            if success {
                                dismiss()
                            }
                        }
                    }

                    Text("回复 \(post.author.displayName)")
                        .font(.system(.title3, design: .serif).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)

                    TextEditor(text: $content)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 180)
                        .padding(10)
                        .background(TreeHoleTheme.sand, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Text("给对方一句真诚的回应，也可以简单一点。")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }
                .padding(18)
            }
        }
    }

    @ViewBuilder
    private func sheetHeader(title: String, actionTitle: String, actionDisabled: Bool, action: @escaping () -> Void) -> some View {
        HStack {
            JidongBackIconButton(tint: TreeHoleTheme.accent) {
                dismiss()
            }

            Spacer()

            Text(title)
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Spacer()

            HStack(spacing: 0) {
                Button(actionTitle, action: action)
                    .font(.system(.headline, design: .rounded).weight(.semibold))
                    .foregroundStyle(actionDisabled ? TreeHoleTheme.mutedInk.opacity(0.7) : TreeHoleTheme.accent)
                    .disabled(actionDisabled)
            }
            .frame(width: 64, alignment: .trailing)
        }
    }
}

struct ReportPostSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var reason = ""
    @State private var submitting = false

    let post: Post
    let onSubmit: (String) async -> Bool

    private var isDisabled: Bool {
        reason.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 || submitting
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

                        Text("举报")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        Spacer()

                        HStack(spacing: 0) {
                            Button(submitting ? "提交中…" : "提交") {
                                Task {
                                    submitting = true
                                    let success = await onSubmit(reason.trimmingCharacters(in: .whitespacesAndNewlines))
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

                    Text("举报 \(post.author.displayName) 的动态")
                        .font(.system(.title3, design: .serif).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)

                    TextEditor(text: $reason)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 180)
                        .padding(10)
                        .background(TreeHoleTheme.sand, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Text("例如：骚扰、广告、辱骂、明显不适宜内容。")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }
                .padding(18)
            }
        }
    }
}

#Preview {
    NavigationStack {
        FeedView {}.environmentObject(AppStore(service: .mock))
    }
}

import PhotosUI
import SwiftUI
import UIKit

struct JidongHelpCenterView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("jidong.membership.tier") private var membershipRaw = JidongMembershipTier.free.rawValue

    @State private var selectedCategory: JidongHelpCategory = .all
    @State private var composerPresented = false
    @State private var reportTarget: Post?
    @State private var reportSuccess = false
    @State private var limitAlertMessage: String?
    @State private var publishSuccessMessage: String?

    private var membershipTier: JidongMembershipTier {
        JidongMembershipTier(rawValue: membershipRaw) ?? .free
    }

    private var feedPosts: [Post] {
        let posts = store.helpCenterPosts
        if !posts.isEmpty {
            return posts
        }
        return MockSeed.posts.map { post in
            Post(
                id: post.id,
                author: post.author,
                content: post.content,
                emotion: post.emotion,
                createdAt: post.createdAt,
                likeCount: post.likeCount,
                commentCount: post.commentCount,
                isMine: post.isMine,
                isLiked: post.isLiked,
                isFollowingAuthor: post.isFollowingAuthor,
                isMutualFollow: post.isMutualFollow,
                city: post.city,
                replies: post.replies,
                channel: "help",
                helpCategory: JidongHelpCategory.resolve(from: post).rawValue,
                helpStatus: "open",
                imageURL: post.imageURL,
                appendix: nil,
                updatedAt: post.createdAt,
                isHiddenByAuthor: false
            )
        }
    }

    private var posts: [Post] {
        if selectedCategory == .all {
            return feedPosts
        }
        return feedPosts.filter { category(for: $0) == selectedCategory }
    }

    private var heroTitle: String {
        selectedCategory == .all ? "求助广场" : selectedCategory.publishTitle
    }

    private var heroSubtitle: String {
        selectedCategory == .all
        ? "看看别人此刻正卡在哪里，也把你的问题发出去，等一个认真回应。"
        : "聚焦 \(selectedCategory.publishTitle) 里的求助内容，看到更接近你处境的表达。"
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(heroTitle)
                            .font(.system(size: 28.9, weight: .bold, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.ink)

                        Text(heroSubtitle)
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                            .lineSpacing(4)
                    }
                    .padding(.top, 18)

                    categoryStrip

                    HStack(spacing: 12) {
                        JidongOverviewTile(title: "当前分类", value: selectedCategory == .all ? "全部" : selectedCategory.publishTitle, detail: "\(posts.count) 条内容")
                        JidongOverviewTile(title: "发布权益", value: membershipTier == .free ? "有限" : "已解锁", detail: membershipTier == .free ? "免费每日 1 次" : "会员发布不限次")
                    }

                    if let publishSuccessMessage {
                        publishSuccessCard(publishSuccessMessage)
                    }

                    NavigationLink {
                        JidongMyHelpPostsView()
                            .environmentObject(store)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "square.stack.3d.up.fill")
                                .font(.system(size: 15.3, weight: .bold))
                                .foregroundStyle(TreeHoleTheme.secondaryAccent)

                            VStack(alignment: .leading, spacing: 4) {
                                Text("我的求助记录")
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)
                                Text(
                                    store.unreadHelpResponseThreadCount > 0
                                    ? "有 \(store.unreadHelpResponseThreadCount) 条求助刚收到新回应，建议优先回看"
                                    : (store.myHelpPosts.isEmpty ? "你发布的求助会在这里集中查看和管理" : "已记录 \(store.myHelpPosts.count) 条，随时回看自己的公开求助")
                                )
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .lineLimit(2)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.system(size: 13.6, weight: .bold))
                                .foregroundStyle(TreeHoleTheme.ink.opacity(0.8))
                        }
                        .treeHoleCard()
                    }
                    .buttonStyle(.plain)

                    LazyVStack(spacing: 16) {
                        ForEach(posts) { post in
                            NavigationLink {
                                JidongHelpPostDetailView(
                                    post: post,
                                    membershipTier: membershipTier,
                                    requestMembership: { store.membershipPaywallPresented = true }
                                )
                            } label: {
                                JidongHelpCardView(post: post, category: category(for: post))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.bottom, 150)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }

            Button {
                if let blockMessage = JidongEntitlements.blockMessage(for: .helpPublish, tier: membershipTier) {
                    limitAlertMessage = blockMessage
                    store.membershipPaywallPresented = true
                } else {
                    composerPresented = true
                }
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 20.4, weight: .bold))
                    Text("发布")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                }
                .frame(width: 84, height: 84)
                .background(
                    LinearGradient(
                        colors: [Color.white, Color.white.opacity(0.92)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: Circle()
                )
                .foregroundStyle(TreeHoleTheme.accent)
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(0.4), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.18), radius: 22, y: 12)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 20)
            .padding(.bottom, 92)
        }
        .navigationTitle("")
        .task {
            await store.refreshHelpCenter(category: selectedCategory)
            await store.refreshMyHelpPosts()
        }
        .onChange(of: selectedCategory) { newValue in
            Task {
                await store.refreshHelpCenter(category: newValue)
            }
        }
        .fullScreenCover(isPresented: $composerPresented) {
            JidongHelpComposerView(initialCategory: selectedCategory == .all ? .personal : selectedCategory) { content, appendix, category, imageURL in
                let success = await store.publishHelp(content: content, appendix: appendix, category: category, imageURL: imageURL)
                if success {
                    _ = JidongEntitlements.consume(.helpPublish, tier: membershipTier)
                    await store.refreshHelpCenter(category: selectedCategory)
                    await store.refreshMyHelpPosts()
                    publishSuccessMessage = "已发布到\(category.publishTitle)，建议去“我的求助记录”确认回流状态。"
                }
                return success
            }
        }
        .fullScreenCover(item: $reportTarget) { post in
            NavigationStack {
                JidongFeedbackView(title: "举报/反馈/建议", submitTitle: "提交", dismissOnSuccess: true) { kind, detail in
                    let success = await store.submitPostFeedback(
                        postID: post.id,
                        kind: kind,
                        detail: detail,
                        referenceSummary: String(post.content.prefix(16))
                    )
                    if success { reportSuccess = true }
                    return success
                }
            }
            .environmentObject(store)
        }
        .alert("举报已提交", isPresented: $reportSuccess) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text("系统会尽快处理这条内容。")
        }
        .alert("提示", isPresented: Binding(
            get: { limitAlertMessage != nil },
            set: { if !$0 { limitAlertMessage = nil } }
        )) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(limitAlertMessage ?? "")
        }
    }

    private var categoryStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(JidongHelpCategory.allCases) { category in
                    Button {
                        selectedCategory = category
                    } label: {
                        Text(category.title)
                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                            .background(
                                Capsule()
                                    .fill(selectedCategory == category ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                            )
                            .overlay(
                                Capsule()
                                    .stroke(selectedCategory == category ? TreeHoleTheme.accent.opacity(0.22) : Color.clear, lineWidth: 1)
                            )
                            .foregroundStyle(selectedCategory == category ? .white : TreeHoleTheme.mutedInk)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func category(for post: Post) -> JidongHelpCategory {
        JidongHelpCategory.resolve(from: post)
    }

    private func publishSuccessCard(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                Text("刚刚发布成功")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)
                Spacer()
            }

            Text(message)
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(4)
        }
        .treeHoleCard()
    }
}

struct JidongMyHelpPostsView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("jidong.membership.tier") private var membershipRaw = JidongMembershipTier.free.rawValue
    @State private var managementBanner: String?

    private var posts: [Post] {
        store.myHelpPosts
    }

    private var membershipTier: JidongMembershipTier {
        JidongMembershipTier(rawValue: membershipRaw) ?? .free
    }

    private var unreadResponseThreads: Int {
        store.unreadHelpResponseThreadCount
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("我的求助记录")
                            .font(.system(size: 25.5, weight: .bold, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.ink)

                        Text("你发出的公开求助会集中保存在这里，方便回看当时的问题、收到的互动和后续处理。")
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                            .lineSpacing(4)
                    }

                    HStack(spacing: 12) {
                        JidongOverviewTile(title: "记录数量", value: "\(posts.count)", detail: posts.isEmpty ? "暂时还没有公开求助" : "持续积累你的公开问题")
                        JidongOverviewTile(title: "已解决", value: "\(store.resolvedHelpPostCount)", detail: posts.isEmpty ? "暂无处理结果" : "随时更新处理状态")
                    }

                    if unreadResponseThreads > 0 {
                        HStack(spacing: 12) {
                            JidongOverviewTile(
                                title: "新回应",
                                value: "\(unreadResponseThreads)",
                                detail: "共有 \(store.unreadHelpResponseTotalCount) 条新留言待查看"
                            )
                            JidongOverviewTile(
                                title: "建议动作",
                                value: "先回看详情",
                                detail: "优先处理刚收到新互动的公开求助"
                            )
                        }
                    }

                    if store.hiddenHelpPostCount > 0 {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("已隐藏 \(store.hiddenHelpPostCount) 条")
                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)

                                Text("演示时可以先把不想展示的求助记录收起来，稍后再统一恢复。")
                                    .font(.system(.caption, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                                    .lineSpacing(3)
                            }

                            Spacer()

                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
                                    store.restoreHiddenHelpPosts()
                                    managementBanner = "已恢复隐藏的求助记录"
                                }
                                dismissBannerAfterDelay()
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

                    if posts.isEmpty {
                        VStack(spacing: 14) {
                            Image(systemName: "square.stack.3d.up.slash.fill")
                                .font(.system(size: 28.9, weight: .bold))
                                .foregroundStyle(TreeHoleTheme.secondaryAccent.opacity(0.9))
                            Text("还没有求助记录")
                                .font(.system(.title3, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)
                            Text("去求助页发布第一条公开问题，别人才能更认真地给你回应。")
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .multilineTextAlignment(.center)
                                .lineSpacing(4)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 42)
                        .treeHoleCard()
                    } else {
                        LazyVStack(spacing: 16) {
                            ForEach(posts) { post in
                                NavigationLink {
                                    JidongHelpPostDetailView(
                                        post: post,
                                        membershipTier: membershipTier,
                                        requestMembership: { store.membershipPaywallPresented = true }
                                    )
                                    .environmentObject(store)
                                } label: {
                                    VStack(alignment: .leading, spacing: 14) {
                                        HStack(alignment: .top, spacing: 12) {
                                            AvatarBadgeView(
                                                avatarSymbol: post.author.avatarSymbol,
                                                avatarURL: post.author.avatarURL,
                                                size: 44,
                                                cornerRadius: 16,
                                                backgroundColor: Color.white.opacity(0.12),
                                                foregroundColor: .white,
                                                font: .headline
                                            )

                                            VStack(alignment: .leading, spacing: 6) {
                                                Text(post.content)
                                                    .font(.system(.body, design: .rounded).weight(.semibold))
                                                    .foregroundStyle(TreeHoleTheme.ink)
                                                    .lineLimit(3)
                                                HStack(spacing: 8) {
                                                    Text("\(helpCategory(for: post).title) · \(post.city)")
                                                        .font(.system(.caption, design: .rounded).weight(.semibold))
                                                        .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                                    if store.hasUnreadHelpComments(for: post.id) {
                                                        Text("有新回应")
                                                            .font(.system(.caption2, design: .rounded).weight(.bold))
                                                            .foregroundStyle(.white)
                                                            .padding(.horizontal, 8)
                                                            .padding(.vertical, 5)
                                                            .background(TreeHoleTheme.secondaryAccent, in: Capsule())
                                                    }
                                                    Text(store.isHelpPostResolved(post.id) ? "已解决" : "处理中")
                                                        .font(.system(.caption2, design: .rounded).weight(.bold))
                                                        .foregroundStyle(store.isHelpPostResolved(post.id) ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent)
                                                        .padding(.horizontal, 8)
                                                        .padding(.vertical, 5)
                                                        .background((store.isHelpPostResolved(post.id) ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent).opacity(0.12), in: Capsule())
                                                }
                                            }

                                            Spacer()
                                        }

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
                                            .frame(height: 176)
                                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                        }

                                        HStack(spacing: 12) {
                                            postMetaTag(systemName: "message.fill", text: "\(max(post.commentCount, post.replies.count)) 条互动")
                                            if store.unreadHelpCommentCount(for: post.id) > 0 {
                                                postMetaTag(systemName: "sparkle.message.fill", text: "新增 \(store.unreadHelpCommentCount(for: post.id)) 条")
                                            }
                                            postMetaTag(systemName: "heart.fill", text: "\(post.likeCount) 个支持")
                                            postMetaTag(systemName: "clock.fill", text: RelativeDateTimeFormatter().localizedString(for: post.createdAt, relativeTo: .now))
                                        }
                                    }
                                    .treeHoleCard()
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button {
                                        let resolvedBeforeToggle = store.isHelpPostResolved(post.id)
                                        withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
                                            store.toggleHelpPostResolved(post.id)
                                            managementBanner = resolvedBeforeToggle ? "已重新开放这条求助" : "已标记这条求助为已解决"
                                        }
                                        dismissBannerAfterDelay()
                                    } label: {
                                        Label(store.isHelpPostResolved(post.id) ? "重新开放求助" : "标记为已解决", systemImage: store.isHelpPostResolved(post.id) ? "arrow.uturn.backward.circle.fill" : "checkmark.seal.fill")
                                    }

                                    Button {
                                        withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
                                            store.hideHelpPost(post.id)
                                            managementBanner = "已从记录列表隐藏这条求助"
                                        }
                                        dismissBannerAfterDelay()
                                    } label: {
                                        Label("从列表隐藏", systemImage: "archivebox.fill")
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 28)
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
        .navigationTitle("我的求助记录")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
        .task {
            await store.refreshMyHelpPosts()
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

    private func helpCategory(for post: Post) -> JidongHelpCategory {
        JidongHelpCategory.resolve(from: post)
    }

    private func postMetaTag(systemName: String, text: String) -> some View {
        Label(text, systemImage: systemName)
            .font(.system(.caption, design: .rounded).weight(.semibold))
            .foregroundStyle(TreeHoleTheme.mutedInk)
    }
}

private struct JidongHelpCardView: View {
    let post: Post
    let category: JidongHelpCategory

    private var followupText: String? {
        if let reply = post.replies.first {
            return "最新回应：\(reply.authorName) · \(reply.content)"
        }

        if post.content.count > 42 {
            return "继续展开可以查看完整内容、评论和更多互动。"
        }

        return nil
    }

    private var responseCount: Int {
        max(post.commentCount, post.replies.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                HStack(spacing: 12) {
                    AvatarBadgeView(
                        avatarSymbol: post.author.avatarSymbol,
                        avatarURL: post.author.avatarURL,
                        size: 52,
                        cornerRadius: 18,
                        backgroundColor: Color.white.opacity(0.10),
                        foregroundColor: .white,
                        font: .headline
                    )

                    VStack(alignment: .leading, spacing: 4) {
                        Text(post.author.displayName)
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)
                        Text(post.author.identityLine)
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "bubble.left")
                        Text("私信")
                    }
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(TreeHoleTheme.accent, in: Capsule())
                    .foregroundStyle(.white)

                    Text(RelativeDateTimeFormatter().localizedString(for: post.createdAt, relativeTo: .now))
                        .font(.system(.caption, design: .rounded).weight(.medium))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }
            }

            Text(post.content)
                .font(.system(size: 18.7, weight: .bold, design: .rounded))
                .foregroundStyle(TreeHoleTheme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(3)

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
                .frame(height: 196)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }

            if let followupText, !followupText.isEmpty {
                Text(followupText)
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineSpacing(3)
                    .lineLimit(2)
            }

            HStack(alignment: .bottom, spacing: 14) {
                JidongPostPreviewTile(post: post)

                VStack(alignment: .leading, spacing: 10) {
                    Label("\(responseCount) 条回应", systemImage: "bubble.left.and.text.bubble.right.fill")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.mutedInk)

                    Label(post.city.isEmpty ? "同城匹配中" : post.city, systemImage: "location.fill")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.secondaryAccent)

                    Text("点进详情可以继续评论、私信或举报。")
                        .font(.system(.caption, design: .rounded).weight(.medium))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                        .lineSpacing(3)
                }

                Spacer(minLength: 0)
            }

            HStack {
                Text("#\(category.publishTitle)")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink.opacity(0.92))

                Spacer()

                Label("查看详情", systemImage: "arrow.right.circle.fill")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
            }
        }
        .treeHoleCard()
    }
}

struct JidongHelpPostDetailView: View {
    @EnvironmentObject private var store: AppStore

    let post: Post
    let membershipTier: JidongMembershipTier
    let requestMembership: () -> Void

    @State private var commentPresented = false
    @State private var reportPresented = false
    @State private var activeContact: ContactSummary?
    @State private var bannerMessage: String?

    private var currentPost: Post {
        store.post(for: post.id) ?? post
    }

    private var isResolved: Bool {
        store.isHelpPostResolved(currentPost.id)
    }

    private var unreadCommentCount: Int {
        currentPost.isMine ? store.unreadHelpCommentCount(for: currentPost.id) : 0
    }

    private var canStartConversation: Bool {
        !currentPost.isMine
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    JidongHelpCardView(post: currentPost, category: category(for: currentPost))

                    if currentPost.isMine {
                        HStack(spacing: 12) {
                            Label(isResolved ? "这条求助已标记为已解决" : "这条求助当前仍在处理中", systemImage: isResolved ? "checkmark.seal.fill" : "clock.badge.exclamationmark.fill")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundStyle(isResolved ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            if unreadCommentCount > 0 {
                                Text("新增 \(unreadCommentCount) 条")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(TreeHoleTheme.secondaryAccent, in: Capsule())
                            }

                            Button {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
                                    store.toggleHelpPostResolved(currentPost.id)
                                }
                                bannerMessage = isResolved ? "已重新开放这条求助" : "已标记这条求助为已解决"
                            } label: {
                                Text(isResolved ? "重新开放" : "标记解决")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(isResolved ? TreeHoleTheme.accent : TreeHoleTheme.secondaryAccent)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background((isResolved ? TreeHoleTheme.accent : TreeHoleTheme.secondaryAccent).opacity(0.12), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .treeHoleCard()
                    }

                    HStack(spacing: 12) {
                        actionButton(systemName: canStartConversation ? "bubble.left.fill" : (isResolved ? "arrow.uturn.backward.circle.fill" : "checkmark.seal.fill"), title: canStartConversation ? "私信" : (isResolved ? "重新开放" : "标记解决"), tint: canStartConversation ? TreeHoleTheme.accent : (isResolved ? TreeHoleTheme.accent : TreeHoleTheme.secondaryAccent)) {
                            if canStartConversation {
                                if membershipTier == .free {
                                    requestMembership()
                                } else {
                                    activeContact = store.contact(for: currentPost.author.id) ?? ContactSummary(
                                        user: currentPost.author,
                                        matchedAtLabel: "刚刚看见",
                                        latestNote: "还没有开始聊天",
                                        sharedTopic: "求助交流"
                                    )
                                }
                            } else {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
                                    store.toggleHelpPostResolved(currentPost.id)
                                }
                                bannerMessage = isResolved ? "已重新开放这条求助" : "已标记这条求助为已解决"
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

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("互动留言 \(max(currentPost.commentCount, currentPost.replies.count))")
                                .font(.system(.title3, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)
                            Spacer()
                            if unreadCommentCount > 0 {
                                Text("新回应 \(unreadCommentCount)")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(TreeHoleTheme.secondaryAccent, in: Capsule())
                            }
                        }

                        if currentPost.commentCount > currentPost.replies.count {
                            Text("当前展示最近 \(currentPost.replies.count) 条留言，完整评论数以服务端记录为准。")
                                .font(.system(.caption, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                        }

                        if currentPost.isMine {
                            Text(unreadCommentCount > 0 ? "这条求助刚收到新的公开回应，打开详情后会自动记住已查看状态，方便继续演示求助闭环。" : "这里会持续累积别人给你的公开回应，适合演示“发布求助 -> 收到留言 -> 再处理状态”的完整流程。")
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .lineSpacing(4)
                        }

                        if currentPost.replies.isEmpty {
                            Text("还没有人回应，认真留一句，也许就会开启一次对话。")
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            ForEach(currentPost.replies) { reply in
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

                        Button {
                            commentPresented = true
                        } label: {
                            Label("写一条留言", systemImage: "square.and.pencil")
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
                .padding(16)
                .padding(.bottom, 30)
            }
        }
        .navigationTitle("求助详情")
        .navigationBarTitleDisplayMode(.inline)
        .jidongSubpageBackButton()
        .task {
            if currentPost.isMine {
                store.markHelpPostSeen(currentPost.id)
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
        .sheet(isPresented: $commentPresented) {
            CommentComposerSheet(post: currentPost) { content in
                let success = await store.comment(postID: currentPost.id, content: content)
                if success {
                    bannerMessage = "已发送留言，求助互动已更新"
                }
                return success
            }
        }
        .sheet(isPresented: $reportPresented) {
            ReportPostSheet(post: currentPost) { reason in
                let success = await store.report(postID: currentPost.id, reason: reason)
                if success {
                    bannerMessage = "已提交举报，系统会尽快处理"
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

    private func category(for post: Post) -> JidongHelpCategory {
        JidongHelpCategory.resolve(from: post)
    }
}

private struct JidongPostPreviewTile: View {
    let post: Post

    var body: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [post.emotion.tint.opacity(0.78), TreeHoleTheme.mist.opacity(0.72)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 126, height: 126)
            .overlay(
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: previewSymbol)
                        .font(.system(size: 23.8, weight: .semibold))
                    Text(post.emotion.title)
                        .font(.system(.caption, design: .rounded).weight(.bold))
                }
                .foregroundStyle(.white)
                .padding(14),
                alignment: .bottomLeading
            )
    }

    private var previewSymbol: String {
        switch post.emotion {
        case .heartbeat:
            return "heart.fill"
        case .healing:
            return "moon.stars.fill"
        case .confession:
            return "book.pages.fill"
        case .weekend:
            return "figure.walk"
        case .missing:
            return "cloud.drizzle.fill"
        case .sunlight:
            return "sun.max.fill"
        }
    }
}

private struct JidongHelpComposerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var store: AppStore

    @State private var content = ""
    @State private var appendix = ""
    @State private var selectedCategory: JidongHelpCategory
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var selectedImagePreview: UIImage?
    @State private var selectedImageURL: String?
    @State private var isSubmitting = false

    let onSubmit: (String, String, JidongHelpCategory, String?) async -> Bool

    init(initialCategory: JidongHelpCategory, onSubmit: @escaping (String, String, JidongHelpCategory, String?) async -> Bool) {
        _selectedCategory = State(initialValue: initialCategory)
        self.onSubmit = onSubmit
    }

    private var cleanContent: String {
        content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var contentCountText: String {
        "\(cleanContent.count) / 300"
    }

    private var categoryHint: String {
        switch selectedCategory {
        case .all, .personal:
            return "适合分享日常困惑、关系情绪和生活里的小心事。"
        case .work:
            return "适合职场压力、沟通难题、工作取舍等内容。"
        case .campus:
            return "适合学习、人际、社团、升学和校园压力。"
        case .publicAffairs:
            return "适合公共事件、社会观察与外部冲突。"
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                TreeHoleBackground()

                VStack(spacing: 0) {
                    HStack {
                        JidongBackIconButton {
                            dismiss()
                        }
                        Spacer()
                        Text("发布")
                            .font(.system(.title2, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)
                        Spacer()
                        Color.clear.frame(width: 34, height: 34)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 18)
                    .padding(.bottom, 10)

                    ScrollView {
                        VStack(spacing: 18) {
                            HStack {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("发一条求助")
                                        .font(.system(size: 27.2, weight: .bold, design: .rounded))
                                        .foregroundStyle(TreeHoleTheme.ink)

                                    Text("把你现在最想说的内容整理成一条，会出现在公开求助广场。")
                                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                                        .foregroundStyle(TreeHoleTheme.mutedInk)
                                        .lineSpacing(4)
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 22)
                            .padding(.top, 6)

                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Text("正文内容")
                                        .font(.system(.headline, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.ink)
                                    Spacer()
                                    Text(contentCountText)
                                        .font(.system(.caption, design: .rounded).weight(.semibold))
                                        .foregroundStyle(TreeHoleTheme.mutedInk)
                                }

                                JidongMultilineField(text: $content, placeholder: "把想说的话认真写下来…", minHeight: 220)

                                Text("建议说清楚你现在最困扰的点，这样更容易收到有效回应。")
                                    .font(.system(.caption, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                            }
                            .treeHoleCard()
                            .padding(.horizontal, 18)

                            VStack(alignment: .leading, spacing: 16) {
                                Text("配图与附言")
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)

                                Text(store.photoLibraryPermissionState.title)
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(store.photoLibraryPermissionState == .denied ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk)

                                if let selectedImagePreview {
                                    Image(uiImage: selectedImagePreview)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 190)
                                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                } else {
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .fill(Color.white.opacity(0.06))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 160)
                                        .overlay(
                                            VStack(spacing: 10) {
                                                Image(systemName: "photo.on.rectangle.angled")
                                                    .font(.system(size: 25.5, weight: .semibold))
                                                Text("添加图片")
                                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                            }
                                            .foregroundStyle(TreeHoleTheme.ink)
                                        )
                                }

                                if store.photoLibraryPermissionState == .unknown {
                                    Button("请求系统相册授权") {
                                        Task {
                                            await store.requestPhotoLibraryPermission()
                                        }
                                    }
                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                    .buttonStyle(.plain)
                                } else if store.photoLibraryPermissionState == .denied {
                                    Button("打开系统设置重新开启相册") {
                                        guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
                                        openURL(settingsURL)
                                    }
                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                    .buttonStyle(.plain)
                                } else {
                                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                        Text(selectedImagePreview == nil ? "从相册选择" : "重新选择")
                                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                                            .foregroundStyle(.white)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 14)
                                            .background(TreeHoleTheme.secondaryAccent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    }
                                    .buttonStyle(.plain)

                                    if selectedImagePreview != nil {
                                        Button("移除图片") {
                                            selectedPhotoItem = nil
                                            selectedImagePreview = nil
                                            selectedImageURL = nil
                                        }
                                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.mutedInk)
                                        .buttonStyle(.plain)
                                    }
                                }

                                JidongInputField(systemImage: "quote.bubble", text: $appendix, placeholder: "附言（选填）")
                            }
                            .treeHoleCard()
                            .padding(.horizontal, 18)

                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Text("选择分类")
                                        .font(.system(.headline, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.ink)
                                    Spacer()
                                    Picker("选择分类", selection: $selectedCategory) {
                                        ForEach(JidongHelpCategory.allCases.filter { $0 != .all }) { category in
                                            Text(category.publishTitle).tag(category)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                    .tint(TreeHoleTheme.ink)
                                }

                                Text(selectedCategory.publishTitle)
                                    .font(.system(.title2, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)

                                Text(categoryHint)
                                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                                    .lineSpacing(4)
                            }
                            .treeHoleCard()
                            .padding(.horizontal, 18)
                            .padding(.bottom, 130)
                        }
                        .padding(.bottom, 18)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    Button {
                        guard !isSubmitting else { return }
                        isSubmitting = true
                        Task {
                            let success = await onSubmit(content, appendix, selectedCategory, selectedImageURL)
                            isSubmitting = false
                            if success {
                                dismiss()
                            }
                        }
                    } label: {
                        Text(isSubmitting ? "发布中…" : "发布")
                            .font(.system(.title2, design: .rounded).weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .disabled(cleanContent.isEmpty || isSubmitting)

                    Text("发布后会进入审核与展示流，公开内容请避免泄露隐私。")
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
        .task {
            await store.refreshPhotoLibraryPermissionStatus()
        }
        .onChange(of: selectedPhotoItem) { newItem in
            guard let newItem else { return }
            Task {
                await store.refreshPhotoLibraryPermissionStatus()
                await loadSelectedImage(from: newItem)
            }
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            Task {
                await store.refreshPhotoLibraryPermissionStatus()
            }
        }
    }

    private func loadSelectedImage(from item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                await MainActor.run {
                    selectedImagePreview = nil
                    selectedImageURL = nil
                }
                return
            }

            let stagedURL = try stageComposerImage(data: data, prefix: "help")
            await MainActor.run {
                selectedImagePreview = image
                selectedImageURL = stagedURL
            }
        } catch {
            await MainActor.run {
                selectedImagePreview = nil
                selectedImageURL = nil
            }
        }
    }

    private func stageComposerImage(data: Data, prefix: String) throws -> String {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("treehole-composer-media", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let filename = "\(prefix)-\(UUID().uuidString).jpg"
        let url = root.appendingPathComponent(filename)
        if let image = UIImage(data: data),
           let jpegData = image.jpegData(compressionQuality: 0.88) {
            try jpegData.write(to: url, options: .atomic)
        } else {
            try data.write(to: url, options: .atomic)
        }
        return url.absoluteString
    }
}

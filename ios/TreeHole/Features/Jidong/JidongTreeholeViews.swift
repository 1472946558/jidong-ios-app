import PhotosUI
import SwiftUI

struct JidongTreeholeHomeView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("jidong.membership.tier") private var membershipRaw = JidongMembershipTier.free.rawValue
    @StateObject private var viewModel = PlazaFeedViewModel()

    @State private var composerPresented = false
    @State private var activeContact: ContactSummary?
    @State private var activeDetailPost: Post?
    @State private var receiveResultPost: Post?
    @State private var receiveAlertMessage: String?
    @State private var isRefreshingShell = false
    @State private var isReceivingOne = false

    private var latestInboxEntry: ReceivedNoteEntry? {
        store.receivedNotes.max(by: { $0.receivedAt < $1.receivedAt })
    }

    private var membershipTier: JidongMembershipTier {
        JidongMembershipTier(rawValue: membershipRaw) ?? .free
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    headerCard
                    mainPathCard
                    categoryStrip
                    contentSection
                }
                .padding(16)
                .padding(.bottom, 110)
            }
            .refreshable {
                await refreshHomeSurface()
            }

            publishButton
        }
        .navigationTitle("广场")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                NavigationLink {
                    ReceivedNotesView()
                } label: {
                    Image(systemName: "tray.full.fill")
                        .foregroundStyle(TreeHoleTheme.accent)
                }

                NavigationLink {
                    ContactsView(contacts: store.contacts)
                } label: {
                    Image(systemName: "paperplane.fill")
                        .foregroundStyle(TreeHoleTheme.secondaryAccent)
                }
            }
        }
        .task {
            viewModel.bind(store: store)
            await refreshHomeSurface(loadFeedIfNeeded: true)
        }
        .fullScreenCover(isPresented: $composerPresented) {
            PlazaComposerView { created in
                viewModel.handlePublishedPost(created)
            }
            .environmentObject(store)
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
        .navigationDestination(
            isPresented: Binding(
                get: { activeDetailPost != nil },
                set: { if !$0 { activeDetailPost = nil } }
            )
        ) {
            if let activeDetailPost {
                PostDetailView(post: activeDetailPost)
            }
        }
        .navigationDestination(
            isPresented: Binding(
                get: { receiveResultPost != nil },
                set: { if !$0 { receiveResultPost = nil } }
            )
        ) {
            if let receiveResultPost {
                JidongReceiveResultView(post: receiveResultPost)
            }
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
        .overlay(alignment: .bottom) {
            if let banner = viewModel.actionBanner {
                Text(banner)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.82), in: Capsule())
                    .padding(.bottom, 94)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task(id: banner) {
                        try? await Task.sleep(for: .seconds(1.5))
                        withAnimation(.easeOut(duration: 0.2)) {
                            viewModel.actionBanner = nil
                        }
                    }
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("广场")
                        .font(.system(.largeTitle, design: .serif).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)
                    Text("把个人生活、职场办公、校园学习和社会观察公开说清楚。")
                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                        .lineSpacing(4)
                }

                Spacer()

                AvatarBadgeView(
                    avatarSymbol: store.effectiveCurrentUser.avatarSymbol,
                    avatarURL: store.effectiveCurrentUser.avatarURL,
                    size: 50,
                    cornerRadius: 18,
                    backgroundColor: Color.white.opacity(0.92),
                    foregroundColor: TreeHoleTheme.accent,
                    font: .title3
                )
            }

            HStack(spacing: 10) {
                statPill(value: "\(viewModel.visiblePosts.count)", title: "当前卡片")
                statPill(value: "\(store.receivedNotes.count)", title: "收件盒")
                statPill(value: store.effectiveCurrentUser.city.isEmpty ? "未定位" : store.effectiveCurrentUser.city, title: "当前城市")
                statPill(value: store.isUsingMockData ? "Mock" : "API", title: "数据源")
            }

            Text(isRefreshingShell ? "正在同步广场和收件盒…" : (store.isUsingMockData ? "当前使用假数据闭环，可直接验证分类、分页与发布流程。" : store.loadSource.detail))
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            Text("右上角和主路径卡里都保留了收一条、悄悄话与收件盒入口，方便直接演示整条路径。")
                .font(.system(.caption, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.secondaryAccent.opacity(0.92))
        }
        .treeHoleCard()
    }

    private var mainPathCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("前台主路径")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Spacer()

                Text(store.receivedNotes.isEmpty ? "待开始" : "已跑通")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: Capsule())
            }

            Text("先在广场看内容，再去收一条判断要不要继续聊；无论当场是否私信，结果都会回流到收件盒，方便之后再接上。")
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(4)

            HStack(spacing: 10) {
                plazaFlowStep(number: "01", title: "广场看内容", detail: "公开浏览")
                plazaFlowStep(number: "02", title: "收一条", detail: "进入结果页")
                plazaFlowStep(number: "03", title: "回到收件盒", detail: "统一继续跟进")
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 128), spacing: 10)], spacing: 10) {
                Button {
                    composerPresented = true
                } label: {
                    flowActionButton(
                        title: "发一条",
                        detail: "最小发布流程",
                        systemImage: "square.and.pencil",
                        tint: TreeHoleTheme.accent,
                        fill: TreeHoleTheme.accent.opacity(0.10)
                    )
                }
                .buttonStyle(.plain)

                Button {
                    Task {
                        await receiveOneFromPlaza()
                    }
                } label: {
                    flowActionButton(
                        title: isReceivingOne ? "领取中…" : "收一条",
                        detail: "直接进结果页",
                        systemImage: "tray.and.arrow.down.fill",
                        tint: TreeHoleTheme.secondaryAccent,
                        fill: TreeHoleTheme.secondaryAccent.opacity(0.10)
                    )
                }
                .buttonStyle(.plain)
                .disabled(isReceivingOne)

                NavigationLink {
                    ContactsView(contacts: store.contacts)
                } label: {
                    flowActionButton(
                        title: "悄悄话",
                        detail: "进入聊天列表",
                        systemImage: "paperplane.fill",
                        tint: TreeHoleTheme.secondaryAccent,
                        fill: TreeHoleTheme.secondaryAccent.opacity(0.10)
                    )
                }
                .buttonStyle(.plain)

                NavigationLink {
                    ReceivedNotesView()
                } label: {
                    flowActionButton(
                        title: "收件盒",
                        detail: "看回流结果",
                        systemImage: "tray.full.fill",
                        tint: TreeHoleTheme.accent,
                        fill: TreeHoleTheme.accent.opacity(0.10)
                    )
                }
                .buttonStyle(.plain)
            }

            if let latestInboxEntry {
                NavigationLink {
                    JidongReceiveResultView(post: latestInboxEntry.post)
                } label: {
                    JidongTreeholeQuickEntryCard(
                        icon: "tray.full.fill",
                        title: "继续刚才的回流内容",
                        detail: "\(latestInboxEntry.post.author.displayName) 的内容已进收件盒，点进去继续判断或发悄悄话。"
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .treeHoleCard()
    }

    private var categoryStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(PlazaCategory.allCases) { category in
                    Button {
                        Task {
                            await viewModel.selectCategory(category)
                        }
                    } label: {
                        Text(category.title)
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(viewModel.selectedCategory == category ? .white : TreeHoleTheme.ink)
                            .padding(.horizontal, 15)
                            .padding(.vertical, 10)
                            .background(
                                Capsule()
                                    .fill(viewModel.selectedCategory == category ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var contentSection: some View {
        if viewModel.isInitialLoading && viewModel.visiblePosts.isEmpty {
            loadingState
        } else if let errorText = viewModel.errorText, viewModel.visiblePosts.isEmpty {
            errorState(errorText)
        } else if viewModel.visiblePosts.isEmpty {
            emptyState
        } else {
            LazyVStack(spacing: 14) {
                ForEach(viewModel.visiblePosts) { post in
                    PlazaPostCardView(
                        post: post,
                        isFresh: viewModel.recentlyPublishedPostID == post.id,
                        onPrivateMessage: {
                            activeContact = store.contact(for: post.author.id) ?? ContactSummary(
                                user: post.author,
                                matchedAtLabel: "刚刚进入广场",
                                latestNote: post.summaryText,
                                sharedTopic: post.category.title
                            )
                        },
                        onOpenDetail: {
                            activeDetailPost = resolvedDetailPost(for: post)
                        },
                        onCopy: {
                            viewModel.copyContent(post)
                        },
                        onHide: {
                            viewModel.dismissRecommendation(for: post.id)
                        },
                        onReport: {
                            Task {
                                await viewModel.report(post)
                            }
                        }
                    )
                    .onAppear {
                        Task {
                            await viewModel.loadMoreIfNeeded(currentPostID: post.id)
                        }
                    }
                }

                if viewModel.isLoadingMore {
                    HStack(spacing: 10) {
                        ProgressView()
                            .tint(TreeHoleTheme.accent)
                        Text("正在加载更多内容…")
                            .font(.system(.footnote, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                    }
                    .padding(.vertical, 10)
                }
            }
        }
    }

    private var publishButton: some View {
        Button {
            composerPresented = true
        } label: {
            Label("发布", systemImage: "square.and.pencil")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
                .background(TreeHoleTheme.accent, in: Capsule())
                .shadow(color: TreeHoleTheme.accent.opacity(0.28), radius: 18, y: 10)
        }
        .padding(.trailing, 18)
        .padding(.bottom, 18)
    }

    private func statPill(value: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)
            Text(title)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.86), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func plazaFlowStep(number: String, title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(number)
                .font(.system(.caption2, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)
            Text(title)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)
                .lineLimit(2)
            Text(detail)
                .font(.system(.caption, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineLimit(2)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func flowActionButton(title: String, detail: String, systemImage: String, tint: Color, fill: Color) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(fill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)
                Text(detail)
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var loadingState: some View {
        VStack(spacing: 12) {
            ProgressView()
                .tint(TreeHoleTheme.accent)
            Text("正在加载广场内容…")
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.ink)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
        .treeHoleCard()
    }

    private func errorState(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(TreeHoleTheme.accent)
            Text("广场加载失败")
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.ink)
            Text(message)
                .font(.system(.caption, design: .rounded))
                .multilineTextAlignment(.center)
                .foregroundStyle(TreeHoleTheme.mutedInk)
            Button("重试") {
                Task {
                    await viewModel.refresh()
                }
            }
            .font(.system(.subheadline, design: .rounded).weight(.bold))
            .foregroundStyle(TreeHoleTheme.accent)
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .treeHoleCard()
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "square.text.square")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)
            Text("这个分类还没有内容")
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.ink)
            Text("先发一条，验证广场和发布链路。")
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .treeHoleCard()
    }

    private func refreshHomeSurface(loadFeedIfNeeded: Bool = false) async {
        isRefreshingShell = true
        defer { isRefreshingShell = false }

        await store.loadReceivedNotes()
        if loadFeedIfNeeded {
            await viewModel.loadIfNeeded()
        } else {
            await viewModel.refresh()
        }
    }

    private func resolvedDetailPost(for post: PlazaPostDTO) -> Post {
        if let existingPost = store.post(for: post.id) {
            return existingPost
        }

        return Post(
            id: post.id,
            author: post.author,
            content: post.content,
            emotion: emotion(for: post.category),
            createdAt: post.createdAt,
            likeCount: 0,
            commentCount: 0,
            isMine: post.isMine,
            city: post.city,
            replies: [],
            imageURL: post.imageURLs.first
        )
    }

    private func emotion(for category: PlazaCategory) -> EmotionTag {
        switch category {
        case .all:
            return .sunlight
        case .personalLife:
            return .sunlight
        case .workOffice:
            return .healing
        case .campusStudy:
            return .confession
        case .socialObservation:
            return .heartbeat
        }
    }

    private func receiveOneFromPlaza() async {
        if let blockMessage = JidongEntitlements.blockMessage(for: .receiveOne, tier: membershipTier) {
            receiveAlertMessage = blockMessage
            store.membershipPaywallPresented = true
            return
        }

        isReceivingOne = true
        defer { isReceivingOne = false }

        switch await store.receiveOneNote() {
        case let .success(post):
            _ = JidongEntitlements.consume(.receiveOne, tier: membershipTier)
            await store.loadReceivedNotes()
            receiveResultPost = post
        case let .empty(message), let .failure(message):
            receiveAlertMessage = message
        }
    }
}

private struct PlazaPostCardView: View {
    let post: PlazaPostDTO
    let isFresh: Bool
    let onPrivateMessage: () -> Void
    let onOpenDetail: () -> Void
    let onCopy: () -> Void
    let onHide: () -> Void
    let onReport: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                AvatarBadgeView(
                    avatarSymbol: post.author.avatarSymbol,
                    avatarURL: post.author.avatarURL,
                    size: 48,
                    cornerRadius: 16
                )

                VStack(alignment: .leading, spacing: 5) {
                    Text(post.author.displayName)
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)

                    Text(post.identityLine)
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)

                    Text(post.author.tagline)
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk.opacity(0.92))
                        .lineLimit(1)
                }

                Spacer()

                Menu {
                    Button("复制正文", systemImage: "doc.on.doc") {
                        onCopy()
                    }
                    Button("不感兴趣", systemImage: "eye.slash") {
                        onHide()
                    }
                    Button("举报", systemImage: "exclamationmark.bubble", role: .destructive) {
                        onReport()
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                        .padding(8)
                        .background(Color.white.opacity(0.7), in: Circle())
                }
            }

            Button(action: onOpenDetail) {
                VStack(alignment: .leading, spacing: 14) {
                    if isFresh {
                        Label("刚发布，已回到列表顶部", systemImage: "sparkles")
                            .font(.system(.caption, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.accent)
                    }

                    if let title = post.title {
                        Text(title)
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)
                            .lineLimit(2)
                    }

                    Text(post.title == nil ? post.summaryText : post.content)
                        .font(.system(.body, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.ink.opacity(0.92))
                        .lineSpacing(4)
                        .lineLimit(post.title == nil ? 4 : 5)

                    if !post.coverImageURLs.isEmpty {
                        PlazaImageGridView(imageURLs: post.coverImageURLs)
                    }

                    if !post.displayTags.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(post.displayTags, id: \.self) { tag in
                                    Text(tag)
                                        .font(.system(.caption2, design: .rounded).weight(.semibold))
                                        .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 6)
                                        .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: Capsule())
                                }
                            }
                        }
                    }

                    HStack {
                        HStack(spacing: 6) {
                            Image(systemName: "clock")
                            RelativeTimeText(date: post.createdAt)
                        }
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(TreeHoleTheme.mutedInk)

                        Spacer()

                        Label("点卡片看详情", systemImage: "arrow.up.forward.square")
                            .font(.system(.caption, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.accent)
                    }
                }
            }
            .buttonStyle(.plain)

            HStack {
                Spacer()

                Button(action: onPrivateMessage) {
                    Label("悄悄话", systemImage: "paperplane.fill")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.secondaryAccent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(TreeHoleTheme.secondaryAccent.opacity(0.10), in: Capsule())
                }
                .buttonStyle(.plain)

                Button(action: onOpenDetail) {
                    Label("详情", systemImage: "text.justify")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.accent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(TreeHoleTheme.accent.opacity(0.10), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .treeHoleCard()
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(isFresh ? TreeHoleTheme.accent.opacity(0.24) : .clear, lineWidth: 1.5)
        }
    }
}

private struct PlazaImageGridView: View {
    let imageURLs: [String]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Array(imageURLs.enumerated()), id: \.offset) { index, rawURL in
                plazaImage(rawURL)
                    .overlay(alignment: .bottomTrailing) {
                        if index == 2, imageURLs.count > 3 {
                            Text("+\(imageURLs.count - 2)")
                                .font(.system(.caption, design: .rounded).weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(Color.black.opacity(0.68), in: Capsule())
                                .padding(8)
                        }
                    }
            }
        }
    }

    @ViewBuilder
    private func plazaImage(_ rawURL: String) -> some View {
        if let resolvedURL = AppConfig.resolvedMediaURL(from: rawURL) {
            AsyncImage(url: resolvedURL) { phase in
                switch phase {
                case let .success(image):
                    image
                        .resizable()
                        .scaledToFill()
                case .failure:
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                        .overlay(
                            Image(systemName: "photo")
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                        )
                case .empty:
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                        .overlay(
                            ProgressView()
                                .tint(TreeHoleTheme.accent)
                        )
                @unknown default:
                    EmptyView()
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 128)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }
}

private struct PlazaComposerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var store: AppStore

    @StateObject private var viewModel = PlazaComposerViewModel()
    @State private var selectedPhotoItem: PhotosPickerItem?

    let onPublished: (PlazaPostDTO) -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                TreeHoleBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        headerCard
                        categoryCard
                        draftSummaryCard
                        contentCard
                        draftPreviewCard
                        imageCard
                    }
                    .padding(16)
                    .padding(.bottom, 120)
                }
            }
            .navigationBarBackButtonHidden(true)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    if let errorText = viewModel.errorText {
                        Text(errorText)
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                            .foregroundStyle(TreeHoleTheme.accent)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button {
                        Task {
                            if let created = await viewModel.publish() {
                                onPublished(created)
                                dismiss()
                            }
                        }
                    } label: {
                        Text(viewModel.isSubmitting ? "发布中…" : "发布到广场")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.publishDisabled)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 18)
                .background(.ultraThinMaterial)
            }
        }
        .task {
            viewModel.bind(store: store)
            await store.refreshPhotoLibraryPermissionStatus()
        }
        .onChange(of: selectedPhotoItem) { newValue in
            guard let newValue else { return }
            Task {
                await viewModel.addPhoto(from: newValue)
                selectedPhotoItem = nil
            }
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            Task {
                await store.refreshPhotoLibraryPermissionStatus()
            }
        }
    }

    private var draftTitle: String {
        PlazaMockSeed.title(from: viewModel.content) ?? "这条广场内容还没有标题"
    }

    private var previewText: String {
        let clean = viewModel.content.trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.isEmpty ? "你输入的正文会实时出现在这里，方便验收时直接确认分类、标题和最终展示气质。" : clean
    }

    private var headerCard: some View {
        HStack {
            JidongBackIconButton(tint: TreeHoleTheme.accent) {
                dismiss()
            }

            Spacer()

            Text("发布")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Spacer()

            Text(viewModel.contentCountText)
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .frame(width: 68, alignment: .trailing)
        }
    }

    private var categoryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("选择分类")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 10)], spacing: 10) {
                ForEach(PlazaCategory.allCases.filter { $0 != .all }) { category in
                    Button {
                        viewModel.selectedCategory = category
                    } label: {
                        Text(category.title)
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(viewModel.selectedCategory == category ? .white : TreeHoleTheme.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(viewModel.selectedCategory == category ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .treeHoleCard()
    }

    private var draftSummaryCard: some View {
        HStack(spacing: 12) {
            JidongOverviewTile(
                title: "当前分类",
                value: viewModel.selectedCategory.title,
                detail: "发布后会进入对应广场分区"
            )
            JidongOverviewTile(
                title: "图片状态",
                value: "\(viewModel.selectedImages.count)/3",
                detail: store.photoLibraryPermissionState == .granted || store.photoLibraryPermissionState == .limited ? "当前可以继续补图" : store.photoLibraryPermissionState.detail
            )
        }
    }

    private var contentCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("正文")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            TextEditor(text: $viewModel.content)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 240)
                .padding(10)
                .background(TreeHoleTheme.sand.opacity(0.92), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

            Text("支持文本 + 1~3 张图片，先把最核心的信息说清楚。")
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
        }
        .treeHoleCard()
    }

    private var draftPreviewCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                AvatarBadgeView(
                    avatarSymbol: store.effectiveCurrentUser.avatarSymbol,
                    avatarURL: store.effectiveCurrentUser.avatarURL,
                    size: 44,
                    cornerRadius: 14,
                    backgroundColor: Color.white.opacity(0.9),
                    foregroundColor: TreeHoleTheme.accent,
                    font: .headline
                )

                VStack(alignment: .leading, spacing: 5) {
                    Text(store.effectiveCurrentUser.displayName)
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)

                    Text(store.effectiveCurrentUser.identityLine.isEmpty ? "资料信息会在发布后补齐展示" : store.effectiveCurrentUser.identityLine)
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }

                Spacer()

                Text(viewModel.selectedCategory.title)
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(TreeHoleTheme.secondaryAccent.opacity(0.10), in: Capsule())
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("发布预览")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text(draftTitle)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)
                    .lineLimit(2)

                Text(previewText)
                    .font(.system(.body, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.ink.opacity(0.92))
                    .lineSpacing(4)
                    .lineLimit(6)
            }

            HStack(spacing: 8) {
                previewTag(viewModel.selectedCategory.title)
                previewTag(viewModel.selectedImages.isEmpty ? "纯文字" : "带图发布")
                previewTag(store.isUsingMockData ? "Mock" : "API")
            }
        }
        .treeHoleCard()
    }

    private var imageCard: some View {
        let selectedImageCount = viewModel.selectedImages.count

        return VStack(alignment: .leading, spacing: 14) {
            Text("图片")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text(store.photoLibraryPermissionState.detail)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            if !viewModel.selectedImages.isEmpty {
                HStack(spacing: 10) {
                    ForEach(viewModel.selectedImages) { image in
                        ZStack(alignment: .topTrailing) {
                            Image(uiImage: image.preview)
                                .resizable()
                                .scaledToFill()
                                .frame(maxWidth: .infinity)
                                .frame(height: 112)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                            Button {
                                viewModel.removeImage(image.id)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(.white, Color.black.opacity(0.68))
                                    .padding(6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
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
                Button("打开系统设置") {
                    guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
                    openURL(settingsURL)
                }
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                .buttonStyle(.plain)
            } else if viewModel.canAddMoreImages {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label("添加图片（\(selectedImageCount)/3）", systemImage: "photo.on.rectangle.angled")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(TreeHoleTheme.secondaryAccent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .treeHoleCard()
    }

    private func previewTag(_ text: String) -> some View {
        Text(text)
            .font(.system(.caption, design: .rounded).weight(.semibold))
            .foregroundStyle(TreeHoleTheme.secondaryAccent)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(TreeHoleTheme.secondaryAccent.opacity(0.10), in: Capsule())
    }
}

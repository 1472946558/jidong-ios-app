import PhotosUI
import SwiftUI
import UIKit

private enum ProfileSheet: String, Identifiable {
    case edit
    case posts
    case following
    case followers
    case contacts

    var id: String { rawValue }

    var title: String {
        switch self {
        case .edit:
            return "编辑资料"
        case .posts:
            return "我的动态"
        case .following:
            return "我的关注"
        case .followers:
            return "关注我的人"
        case .contacts:
            return "我的联系人"
        }
    }
}

struct ProfileView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase

    let profile: ProfileSummary
    let myPosts: [Post]

    @State private var activeSheet: ProfileSheet?
    @State private var actionBanner: String?

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ProfileHeaderCard(
                        profile: profile,
                        avatarSymbol: store.currentUser.avatarSymbol,
                        avatarURL: store.currentUser.avatarURL,
                        isUsingMockData: store.isUsingMockData,
                        onEditTap: { activeSheet = .edit }
                    )

                    ProfileOnboardingContinuationCard(
                        activeStep: store.activeOnboardingStep,
                        hasCompletedProfileOnboarding: store.hasCompletedProfileOnboarding,
                        hasReviewedLocationOnboarding: store.hasReviewedLocationOnboarding,
                        hasReviewedNotificationOnboarding: store.hasReviewedNotificationOnboarding,
                        onContinueTap: { activeSheet = .edit }
                    )

                    ProfileStatusOverviewCard(
                        profile: profile,
                        currentUser: store.currentUser,
                        locationPermission: store.clientContext.locationPermission,
                        locationCity: store.clientContext.citySnapshot ?? store.currentUser.city,
                        notificationStatus: store.notificationPermissionState.title,
                        photoStatus: store.photoLibraryPermissionState.title
                    )

                    ProfileStatsCard(
                        profile: profile,
                        onPostsTap: { activeSheet = .posts },
                        onFollowingTap: { activeSheet = .following },
                        onFollowersTap: { activeSheet = .followers },
                        onContactsTap: { activeSheet = .contacts }
                    )

                    ProfilePreviewCard(
                        followingUsers: Array(store.followingUsers.prefix(3)),
                        followerUsers: Array(store.followerUsers.prefix(3)),
                        contacts: Array(store.contacts.prefix(2))
                    )

                    ProfilePostsSection(
                        posts: myPosts,
                        onViewAllTap: { activeSheet = .posts }
                    )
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
        .navigationTitle("我的")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $activeSheet) { sheet in
            NavigationStack {
                sheetContent(for: sheet)
                    .navigationTitle(sheet.title)
                    .navigationBarTitleDisplayMode(.inline)
            }
            .presentationDetents(sheet == .edit ? [.medium, .large] : [.large])
        }
        .task {
            await refreshPermissionState()
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            Task {
                await refreshPermissionState()
            }
        }
    }

    @ViewBuilder
    private func sheetContent(for sheet: ProfileSheet) -> some View {
        switch sheet {
        case .edit:
            ProfileEditView(profile: profile, currentUser: store.currentUser) { avatarSymbol, avatarURL, displayName, tagline, city, age, gender, profileTags in
                let success = await store.updateProfile(
                    avatarSymbol: avatarSymbol,
                    avatarURL: avatarURL,
                    displayName: displayName,
                    tagline: tagline,
                    city: city,
                    age: age,
                    gender: gender,
                    profileTags: profileTags
                )
                if success {
                    await MainActor.run {
                        showBanner("资料已保存，我的页展示已同步更新")
                    }
                }
                return success
            }
        case .posts:
            ProfilePostListView(posts: myPosts)
        case .following:
            ProfilePeopleListView(
                title: "你主动关注的人",
                subtitle: "这里适合演示你在悸动里愿意继续了解的人。",
                users: store.followingUsers,
                emptyTitle: "还没有关注任何人"
            )
        case .followers:
            ProfilePeopleListView(
                title: "正在关注你的人",
                subtitle: "可以从这里展示谁正在持续看见你的表达。",
                users: store.followerUsers,
                emptyTitle: "暂时还没有人关注你"
            )
        case .contacts:
            ProfileContactsListView(contacts: store.contacts)
                .environmentObject(store)
        }
    }

    @MainActor
    private func showBanner(_ message: String) {
        actionBanner = message
        Task {
            try? await Task.sleep(for: .seconds(1.8))
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.2)) {
                    actionBanner = nil
                }
            }
        }
    }

    private func refreshPermissionState() async {
        await store.handleAppDidBecomeActive()
    }
}

private struct ProfileOnboardingContinuationCard: View {
    let activeStep: AppStore.OnboardingStep?
    let hasCompletedProfileOnboarding: Bool
    let hasReviewedLocationOnboarding: Bool
    let hasReviewedNotificationOnboarding: Bool
    let onContinueTap: () -> Void

    private var title: String {
        guard let activeStep else { return "登录后承接已完成" }
        switch activeStep {
        case .profile:
            return "还差资料完善这一步"
        case .location:
            return "资料已保存，继续补定位教育"
        case .notifications:
            return "只剩通知教育就能完整闭环"
        }
    }

    private var detail: String {
        guard let activeStep else { return "登录后的资料、定位和通知三步都已走完，当前账号可以直接进入主界面继续使用。" }
        switch activeStep {
        case .profile:
            return "当前账号已经进入主界面，但资料信息还没补齐。先去“编辑资料”把头像、昵称、签名和城市保存下来。"
        case .location:
            return "资料已经可回显；接下来只需要在系统里开启定位，附近、同城和收一条入口就能更完整。"
        case .notifications:
            return "前两步已经完成。现在补上通知提醒后，私信、互动和权益提醒这条链路才算真正闭环。"
        }
    }

    private var buttonTitle: String {
        switch activeStep {
        case .profile:
            return "继续完善资料"
        case .location, .notifications:
            return "去检查资料与权限"
        case nil:
            return "查看当前资料"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text(detail)
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            VStack(alignment: .leading, spacing: 10) {
                ProfileStepStatusRow(
                    index: 1,
                    title: "资料",
                    isDone: hasCompletedProfileOnboarding,
                    detail: "头像、昵称、签名、城市和标签是否已保存。"
                )
                ProfileStepStatusRow(
                    index: 2,
                    title: "定位",
                    isDone: hasReviewedLocationOnboarding,
                    detail: "是否已经完成定位教育并同步同城能力。"
                )
                ProfileStepStatusRow(
                    index: 3,
                    title: "通知",
                    isDone: hasReviewedNotificationOnboarding,
                    detail: "是否已经完成通知教育并处理消息提醒。"
                )
            }

            Button(action: onContinueTap) {
                Text(buttonTitle)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .treeHoleCard()
    }
}

private struct ProfileHeaderCard: View {
    let profile: ProfileSummary
    let avatarSymbol: String
    let avatarURL: String?
    let isUsingMockData: Bool
    let onEditTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 16) {
                AvatarBadgeView(
                    avatarSymbol: avatarSymbol,
                    avatarURL: avatarURL ?? profile.avatarURL,
                    size: 68,
                    cornerRadius: 22,
                    backgroundColor: TreeHoleTheme.blush.opacity(0.45),
                    foregroundColor: TreeHoleTheme.accent,
                    font: .system(size: 23.8)
                )

                VStack(alignment: .leading, spacing: 8) {
                    Text(profile.displayName)
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)

                    Text(profile.tagline)
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.ink.opacity(0.86))

                    Text(profile.identityLine)
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }

                Spacer(minLength: 0)
            }

            HStack(spacing: 10) {
                if isUsingMockData {
                    Label("Mock 数据已开启", systemImage: "sparkles")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.accent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(TreeHoleTheme.blush.opacity(0.24), in: Capsule())
                }

                Spacer(minLength: 0)

                Button(action: onEditTap) {
                    Label("编辑资料", systemImage: "slider.horizontal.3")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(TreeHoleTheme.accent)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.92), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            if !profile.profileTags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(profile.profileTags, id: \.self) { tag in
                            Text(tag)
                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: Capsule())
                        }
                    }
                }
            }
        }
        .treeHoleCard()
    }
}

private struct ProfileStatusOverviewCard: View {
    let profile: ProfileSummary
    let currentUser: UserSummary
    let locationPermission: String
    let locationCity: String
    let notificationStatus: String
    let photoStatus: String

    private var profileCompletionTitle: String {
        isProfileReady ? "资料已完成" : "资料待补齐"
    }

    private var profileCompletionDetail: String {
        isProfileReady
            ? "昵称、签名、城市、年龄和头像都已可回显，登录后能直接承接到主界面。"
            : "如果后面还要补资料，直接点“编辑资料”修改即可。"
    }

    private var isProfileReady: Bool {
        let displayName = profile.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let tagline = profile.tagline.trimmingCharacters(in: .whitespacesAndNewlines)
        let city = profile.city.trimmingCharacters(in: .whitespacesAndNewlines)
        let gender = profile.gender.trimmingCharacters(in: .whitespacesAndNewlines)
        let age = profile.age ?? currentUser.age ?? 0
        let avatar = currentUser.avatarSymbol.trimmingCharacters(in: .whitespacesAndNewlines)

        return !avatar.isEmpty && !displayName.isEmpty && !tagline.isEmpty && !city.isEmpty && !gender.isEmpty && age >= 18
    }

    private var locationDetail: String {
        let cleanCity = locationCity.trimmingCharacters(in: .whitespacesAndNewlines)
        switch locationPermission {
        case "granted":
            return cleanCity.isEmpty ? "定位已开启，当前还没有同步城市文案。" : "定位已开启，当前城市：\(cleanCity)"
        case "denied":
            return "定位已关闭，如需同城和附近推荐可去系统设置重新开启。"
        case "restricted":
            return "当前设备限制了定位权限，仍可继续手动维护城市。"
        default:
            return cleanCity.isEmpty ? "还没有同步定位状态。" : "当前城市：\(cleanCity)"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("资料与权限状态")
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            ProfileStatusRow(
                title: profileCompletionTitle,
                badge: isProfileReady ? "已保存" : "待完善",
                detail: profileCompletionDetail,
                tint: isProfileReady ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent
            )

            ProfileStatusRow(
                title: "定位权限",
                badge: locationPermission.uppercased(),
                detail: locationDetail,
                tint: locationPermission == "granted" ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent
            )

            ProfileStatusRow(
                title: "通知权限",
                badge: notificationStatus,
                detail: "通知教育页走完后，这里会持续反映系统当前状态。",
                tint: notificationStatus.contains("开启") ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent
            )

            ProfileStatusRow(
                title: "相册权限",
                badge: photoStatus,
                detail: "头像图片上传走系统相册，当前状态会跟随前后台切换自动刷新。",
                tint: photoStatus.contains("开启") || photoStatus.contains("部分") ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent
            )

            ProfileStatusRow(
                title: "相机说明",
                badge: "教育已说明",
                detail: "本线程没有新增拍照权限请求；当前版本头像上传先走相册，避免误触发未配置的相机授权。",
                tint: TreeHoleTheme.mutedInk
            )
        }
        .treeHoleCard()
    }
}

private struct ProfileStatusRow: View {
    let title: String
    let badge: String
    let detail: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text(badge)
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(tint)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(tint.opacity(0.12), in: Capsule())
            }

            Text(detail)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct ProfileStatsCard: View {
    let profile: ProfileSummary
    let onPostsTap: () -> Void
    let onFollowingTap: () -> Void
    let onFollowersTap: () -> Void
    let onContactsTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ProfileStatButton(value: "\(profile.postCount)", title: "动态", action: onPostsTap)
            ProfileStatButton(value: "\(profile.followingCount)", title: "关注", action: onFollowingTap)
            ProfileStatButton(value: "\(profile.followerCount)", title: "被关注", action: onFollowersTap)
            ProfileStatButton(value: "\(profile.contactCount)", title: "联系人", action: onContactsTap)
        }
        .treeHoleCard()
    }
}

private struct ProfileStatButton: View {
    let value: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(value)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)
                Text(title)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
    }
}

private struct ProfilePreviewCard: View {
    let followingUsers: [UserSummary]
    let followerUsers: [UserSummary]
    let contacts: [ContactSummary]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("关系预览")
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            previewRow(title: "我关注的", values: followingUsers.map(\.displayName))
            previewRow(title: "关注我的", values: followerUsers.map(\.displayName))
            previewRow(title: "联系人", values: contacts.map(\.user.displayName))
        }
        .treeHoleCard()
    }

    private func previewRow(title: String, values: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            Text(values.isEmpty ? "还没有内容" : values.joined(separator: " · "))
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(TreeHoleTheme.ink.opacity(0.9))
        }
    }
}

private struct ProfilePostsSection: View {
    let posts: [Post]
    let onViewAllTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("我的动态")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Spacer()

                if !posts.isEmpty {
                    Button("查看全部", action: onViewAllTap)
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(TreeHoleTheme.accent)
                        .buttonStyle(.plain)
                }
            }

            if posts.isEmpty {
                ProfileEmptyState(
                    title: "还没有发布动态",
                    detail: "当你开始分享当天心情、周末计划或想被认真接住的话，这里就会慢慢丰富起来。"
                )
            } else {
                ForEach(posts.prefix(2)) { post in
                    PostCardView(post: post)
                }
            }
        }
    }
}

private struct ProfilePostListView: View {
    let posts: [Post]

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if posts.isEmpty {
                        ProfileEmptyState(
                            title: "还没有发布动态",
                            detail: "先去发现页发一条内容，这里会自动出现你自己的表达。"
                        )
                    } else {
                        ForEach(posts) { post in
                            PostCardView(post: post)
                        }
                    }
                }
                .padding(16)
            }
        }
    }
}

private struct ProfilePeopleListView: View {
    let title: String
    let subtitle: String
    let users: [UserSummary]
    let emptyTitle: String

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(title)
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)
                        Text(subtitle)
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                    }
                    .treeHoleCard()

                    if users.isEmpty {
                        ProfileEmptyState(
                            title: emptyTitle,
                            detail: "等有更多互动后，这里会变成最适合讲关系沉淀的一页。"
                        )
                    } else {
                        ForEach(users) { user in
                            ProfileUserRow(user: user)
                        }
                    }
                }
                .padding(16)
            }
        }
    }
}

private struct ProfileContactsListView: View {
    @EnvironmentObject private var store: AppStore

    let contacts: [ContactSummary]

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if contacts.isEmpty {
                        ProfileEmptyState(
                            title: "暂时还没有联系人",
                            detail: "等互相关注以后，这里就能继续演示私聊、匹配和长期联系。"
                        )
                    } else {
                        ForEach(contacts) { contact in
                            NavigationLink {
                                ConversationView(contact: contact)
                                    .environmentObject(store)
                            } label: {
                                ProfileContactRow(
                                    contact: contact,
                                    displayName: store.contactDisplayName(contact)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(16)
            }
        }
    }
}

private struct ProfileEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var store: AppStore

    let profile: ProfileSummary
    let currentUser: UserSummary
    let onSave: (_ avatarSymbol: String, _ avatarURL: String?, _ displayName: String, _ tagline: String, _ city: String, _ age: Int, _ gender: String, _ profileTags: [String]) async -> Bool

    @StateObject private var locationService = ProfileLocationService()
    @State private var avatarSymbol: String
    @State private var avatarURL: String?
    @State private var displayName: String
    @State private var tagline: String
    @State private var city: String
    @State private var age: Int
    @State private var gender: String
    @State private var selectedTags: [String]
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var avatarPreviewImage: UIImage?
    @State private var isUploadingAvatar = false
    @State private var isSaving = false
    @State private var saveError: String?
    @State private var isRequestingNotifications = false

    private var photoPermissionSummary: String {
        store.photoLibraryPermissionState.detail
    }

    private var shouldShowPhotoPermissionRequest: Bool {
        store.photoLibraryPermissionState == .unknown
    }

    private let avatarOptions = [
        "sparkles",
        "moon.stars.fill",
        "camera.macro",
        "water.waves",
        "leaf.fill",
        "sun.max.fill",
        "heart.text.square.fill",
        "cloud.drizzle.fill",
        "tram.fill",
        "envelope.open.fill"
    ]

    private let profileTagOptions = [
        "慢热",
        "认真聊天",
        "情绪稳定",
        "同城散步",
        "深夜陪伴",
        "周末搭子",
        "会认真回消息",
        "想认识新朋友",
        "喜欢看展",
        "真诚交友"
    ]

    init(
        profile: ProfileSummary,
        currentUser: UserSummary,
        onSave: @escaping (_ avatarSymbol: String, _ avatarURL: String?, _ displayName: String, _ tagline: String, _ city: String, _ age: Int, _ gender: String, _ profileTags: [String]) async -> Bool
    ) {
        self.profile = profile
        self.currentUser = currentUser
        self.onSave = onSave
        _avatarSymbol = State(initialValue: currentUser.avatarSymbol)
        _avatarURL = State(initialValue: currentUser.avatarURL ?? profile.avatarURL)
        _displayName = State(initialValue: profile.displayName)
        _tagline = State(initialValue: profile.tagline)
        _city = State(initialValue: profile.city)
        _age = State(initialValue: profile.age ?? currentUser.age ?? 25)
        _gender = State(initialValue: profile.gender)
        _selectedTags = State(initialValue: profile.profileTags)
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("真实服务可用时会同步到账号资料；演示模式下会保存在当前设备，方便你下次继续演示。")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                        .treeHoleCard()

                    if let saveError {
                        Text(saveError)
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.accent)
                            .treeHoleCard()
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        ProfileAvatarField(
                            selectedAvatar: $avatarSymbol,
                            avatarURL: $avatarURL,
                            previewImage: $avatarPreviewImage,
                            selectedPhotoItem: $selectedPhotoItem,
                            isUploading: isUploadingAvatar,
                            options: avatarOptions,
                            photoPermissionTitle: store.photoLibraryPermissionState.title,
                            photoPermissionDetail: photoPermissionSummary,
                            showPermissionRequestButton: shouldShowPhotoPermissionRequest,
                            onRequestPhotoPermissionTap: requestPhotoPermission,
                            showSettingsButton: store.photoLibraryPermissionState == .denied,
                            onOpenSettingsTap: openPhotoSettings,
                            onResetPhoto: resetPhotoAvatar
                        )
                        ProfileField(title: "昵称", text: $displayName, prompt: "输入昵称")
                        ProfileField(title: "签名", text: $tagline, prompt: "输入一句介绍")
                        ProfileMetaField(age: $age, gender: $gender)
                        ProfileLocationField(
                            city: $city,
                            statusText: locationService.statusText,
                            isLocating: locationService.isLocating,
                            onLocateTap: locateCurrentCity
                        )
                        ProfileTagsField(selectedTags: $selectedTags, options: profileTagOptions)
                        ProfilePermissionContinuationCard(
                            photoPermissionTitle: store.photoLibraryPermissionState.title,
                            photoPermissionDetail: store.photoLibraryPermissionState.detail,
                            locationPermissionTitle: locationService.authorizationTitle,
                            locationPermissionDetail: locationService.authorizationDetail,
                            notificationPermissionTitle: store.notificationPermissionState.title,
                            notificationPermissionDetail: store.pushRegistrationState.detail,
                            showPhotoRequest: shouldShowPhotoPermissionRequest,
                            showNotificationRequest: store.notificationPermissionState == .unknown,
                            showSettingsButton: store.photoLibraryPermissionState == .denied || locationService.needsSettingsRedirect || store.notificationPermissionState == .denied,
                            isRequestingNotifications: isRequestingNotifications,
                            onRequestPhotoPermissionTap: requestPhotoPermission,
                            onRequestNotificationTap: requestNotificationPermission,
                            onLocateTap: locateCurrentCity,
                            onOpenSettingsTap: openPhotoSettings
                        )
                    }
                    .treeHoleCard()

                    Button(action: save) {
                        Text(isSaving ? "保存中…" : (isUploadingAvatar ? "头像上传中…" : "保存资料"))
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .disabled(isSaving || isUploadingAvatar)
                }
                .padding(16)
            }
        }
        .onChange(of: selectedPhotoItem) { newItem in
            guard let newItem else { return }
            Task {
                await refreshPermissionAndLocationState()
                await uploadSelectedAvatar(from: newItem)
            }
        }
        .task {
            await refreshPermissionAndLocationState()
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            Task {
                await refreshPermissionAndLocationState()
            }
        }
    }

    private func save() {
        let cleanDisplayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTagline = tagline.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCity = city.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTags = selectedTags.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }

        guard !cleanDisplayName.isEmpty, !cleanTagline.isEmpty, !cleanCity.isEmpty else {
            saveError = "头像、昵称、签名和城市都需要填写。"
            return
        }
        guard age >= 18, age <= 60 else {
            saveError = "年龄需要在 18 到 60 岁之间。"
            return
        }
        guard cleanTags.count <= 5 else {
            saveError = "个人标签最多选择 5 个。"
            return
        }

        isSaving = true
        saveError = nil

        Task {
            let success = await onSave(avatarSymbol, avatarURL, cleanDisplayName, cleanTagline, cleanCity, age, gender, cleanTags)
            await MainActor.run {
                isSaving = false
                if success {
                    dismiss()
                } else {
                    saveError = "资料暂时没保存成功，可以再试一次。"
                }
            }
        }
    }

    private func locateCurrentCity() {
        locationService.refreshAuthorizationStatus()
        locationService.requestCurrentCity { resolvedLocation in
            city = resolvedLocation.city
        }
    }

    private func resetPhotoAvatar() {
        avatarPreviewImage = nil
        avatarURL = nil
        selectedPhotoItem = nil
    }

    private func openPhotoSettings() {
        guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(settingsURL)
    }

    private func requestPhotoPermission() {
        Task {
            _ = await store.requestPhotoLibraryPermission()
        }
    }

    private func requestNotificationPermission() {
        Task {
            await MainActor.run {
                isRequestingNotifications = true
            }
            _ = await store.requestNotificationPermission()
            await MainActor.run {
                isRequestingNotifications = false
            }
        }
    }

    private func refreshPermissionAndLocationState() async {
        await store.handleAppDidBecomeActive()
        locationService.refreshAuthorizationStatus()
    }

    private func uploadSelectedAvatar(from item: PhotosPickerItem) async {
        await MainActor.run {
            isUploadingAvatar = true
            saveError = nil
        }

        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let jpegData = image.jpegData(compressionQuality: 0.85) else {
                throw NSError(domain: "TreeHoleAvatar", code: -1, userInfo: [NSLocalizedDescriptionKey: "选中的图片暂时无法处理。"])
            }

            let filename = "avatar-\(UUID().uuidString).jpg"
            let result = await store.uploadProfileAvatar(data: jpegData, mimeType: "image/jpeg", filename: filename)
            await MainActor.run {
                avatarPreviewImage = image
                isUploadingAvatar = false
                switch result {
                case let .success(url):
                    avatarURL = url
                case let .failure(error):
                    saveError = error.localizedDescription
                }
            }
        } catch {
            await MainActor.run {
                isUploadingAvatar = false
                saveError = error.localizedDescription
            }
        }
    }
}

private struct ProfileStepStatusRow: View {
    let index: Int
    let title: String
    let isDone: Bool
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(index)")
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background((isDone ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title)
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)

                    Text(isDone ? "已完成" : "待继续")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(isDone ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background((isDone ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent).opacity(0.12), in: Capsule())
                }

                Text(detail)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            }
        }
    }
}

private struct ProfileField: View {
    let title: String
    @Binding var text: String
    let prompt: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            TextField(prompt, text: $text)
                .textInputAutocapitalization(.never)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

private struct ProfilePermissionContinuationCard: View {
    let photoPermissionTitle: String
    let photoPermissionDetail: String
    let locationPermissionTitle: String
    let locationPermissionDetail: String
    let notificationPermissionTitle: String
    let notificationPermissionDetail: String
    let showPhotoRequest: Bool
    let showNotificationRequest: Bool
    let showSettingsButton: Bool
    let isRequestingNotifications: Bool
    let onRequestPhotoPermissionTap: () -> Void
    let onRequestNotificationTap: () -> Void
    let onLocateTap: () -> Void
    let onOpenSettingsTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("资料页里的权限承接")
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            ProfilePermissionRow(
                title: "相册",
                badge: photoPermissionTitle,
                detail: photoPermissionDetail
            )
            ProfilePermissionRow(
                title: "定位",
                badge: locationPermissionTitle,
                detail: locationPermissionDetail
            )
            ProfilePermissionRow(
                title: "通知",
                badge: notificationPermissionTitle,
                detail: notificationPermissionDetail
            )

            HStack(spacing: 10) {
                if showPhotoRequest {
                    Button("请求相册授权", action: onRequestPhotoPermissionTap)
                        .profileSecondaryActionStyle()
                }

                Button("同步当前城市", action: onLocateTap)
                    .profileSecondaryActionStyle()
            }

            HStack(spacing: 10) {
                if showNotificationRequest {
                    Button(isRequestingNotifications ? "通知请求中…" : "请求通知授权", action: onRequestNotificationTap)
                        .profileSecondaryActionStyle()
                        .disabled(isRequestingNotifications)
                }

                if showSettingsButton {
                    Button("打开系统设置", action: onOpenSettingsTap)
                        .profileSecondaryActionStyle()
                }
            }

            Text("相机权限本版仍只做说明，不直接弹系统授权，避免和当前 Info.plist 配置冲突。")
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
        }
        .padding(.top, 4)
    }
}

private struct ProfilePermissionRow: View {
    let title: String
    let badge: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text(badge)
                    .font(.system(.caption2, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(TreeHoleTheme.accent.opacity(0.12), in: Capsule())
            }

            Text(detail)
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private extension View {
    func profileSecondaryActionStyle() -> some View {
        self
            .font(.system(.caption, design: .rounded).weight(.bold))
            .foregroundStyle(TreeHoleTheme.accent)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(TreeHoleTheme.accent.opacity(0.12), in: Capsule())
            .buttonStyle(.plain)
    }
}

private struct ProfileAvatarField: View {
    @Binding var selectedAvatar: String
    @Binding var avatarURL: String?
    @Binding var previewImage: UIImage?
    @Binding var selectedPhotoItem: PhotosPickerItem?
    let isUploading: Bool
    let options: [String]
    let photoPermissionTitle: String
    let photoPermissionDetail: String
    let showPermissionRequestButton: Bool
    let onRequestPhotoPermissionTap: () -> Void
    let showSettingsButton: Bool
    let onOpenSettingsTap: () -> Void
    let onResetPhoto: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("头像")
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            HStack(spacing: 14) {
                Group {
                    if let previewImage {
                        Image(uiImage: previewImage)
                            .resizable()
                            .scaledToFill()
                    } else {
                        AvatarBadgeView(
                            avatarSymbol: selectedAvatar,
                            avatarURL: avatarURL,
                            size: 68,
                            cornerRadius: 22,
                            backgroundColor: TreeHoleTheme.blush.opacity(0.38),
                            foregroundColor: TreeHoleTheme.accent,
                            font: .system(size: 23.8)
                        )
                    }
                }
                .frame(width: 68, height: 68)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                VStack(alignment: .leading, spacing: 8) {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Label(isUploading ? "上传中…" : "从相册选择", systemImage: "photo.fill")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(TreeHoleTheme.accent)
                    }
                    .disabled(isUploading)

                    Button("恢复系统头像", action: onResetPhoto)
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                        .buttonStyle(.plain)

                    Text("上传后会优先展示真实图片头像；系统头像会继续作为兜底样式。")
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)

                    Text("相册权限：\(photoPermissionTitle)")
                        .font(.system(.caption2, design: .rounded).weight(.semibold))
                        .foregroundStyle(showSettingsButton ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk)

                    if showPermissionRequestButton {
                        Button("请求系统相册授权", action: onRequestPhotoPermissionTap)
                            .font(.system(.caption2, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.accent)
                            .buttonStyle(.plain)
                    }

                    if showSettingsButton {
                        Button("打开系统设置重新开启", action: onOpenSettingsTap)
                            .font(.system(.caption2, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.accent)
                            .buttonStyle(.plain)
                    }
                }

                Spacer(minLength: 0)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(options, id: \.self) { avatar in
                        Button {
                            selectedAvatar = avatar
                        } label: {
                            Image(systemName: avatar)
                                .font(.system(size: 17))
                                .foregroundStyle(selectedAvatar == avatar ? .white : TreeHoleTheme.accent)
                                .frame(width: 50, height: 50)
                                .background(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(selectedAvatar == avatar ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Text(photoPermissionDetail)
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            Text("当前版本头像上传先走系统相册；相机拍照授权说明已经在登录后的资料教育链路中单独提示。")
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
        }
    }
}

private struct ProfileMetaField: View {
    @Binding var age: Int
    @Binding var gender: String

    private let genders = ["女", "男", "保密"]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("资料标签")
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("性别")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                    Picker("性别", selection: $gender) {
                        ForEach(genders, id: \.self) { item in
                            Text(item).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("年龄")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                    Stepper(value: $age, in: 18 ... 60) {
                        Text("\(age) 岁")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(TreeHoleTheme.ink)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }
}

private struct ProfileTagsField: View {
    @Binding var selectedTags: [String]
    let options: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("悸动标签")
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            Text("最多选 5 个，让别人更快知道你适合聊什么。")
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
                ForEach(options, id: \.self) { tag in
                    let isSelected = selectedTags.contains(tag)
                    Button {
                        if isSelected {
                            selectedTags.removeAll { $0 == tag }
                        } else if selectedTags.count < 5 {
                            selectedTags.append(tag)
                        }
                    } label: {
                        Text(tag)
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                            .foregroundStyle(isSelected ? .white : TreeHoleTheme.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(isSelected ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct ProfileLocationField: View {
    @Binding var city: String

    let statusText: String
    let isLocating: Bool
    let onLocateTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("城市")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.mutedInk)

                Spacer()

                Button(action: onLocateTap) {
                    Label(isLocating ? "定位中" : "获取当前位置", systemImage: isLocating ? "location.circle.fill" : "location.fill")
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(TreeHoleTheme.accent)
                }
                .buttonStyle(.plain)
                .disabled(isLocating)
            }

            HStack(spacing: 10) {
                Image(systemName: "mappin.and.ellipse")
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)

                TextField("自动定位当前城市", text: $city)
                    .textInputAutocapitalization(.never)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            Text(statusText)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
        }
    }
}

private struct ProfileUserRow: View {
    let user: UserSummary

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            AvatarBadgeView(
                avatarSymbol: user.avatarSymbol,
                avatarURL: user.avatarURL,
                size: 48,
                cornerRadius: 16
            )

            VStack(alignment: .leading, spacing: 6) {
                Text(user.displayName)
                    .font(.system(.headline, design: .rounded).weight(.semibold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text(user.identityLine.isEmpty ? user.city : user.identityLine)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)

                Text(user.tagline)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.ink.opacity(0.88))

                if !user.profileTags.isEmpty {
                    Text(user.profileTags.prefix(3).joined(separator: " · "))
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .treeHoleCard()
    }
}

private struct ProfileContactRow: View {
    let contact: ContactSummary
    let displayName: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            AvatarBadgeView(
                avatarSymbol: contact.user.avatarSymbol,
                avatarURL: contact.user.avatarURL,
                size: 48,
                cornerRadius: 16
            )

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(displayName)
                            .font(.system(.headline, design: .rounded).weight(.semibold))
                            .foregroundStyle(TreeHoleTheme.ink)
                        if displayName != contact.user.displayName {
                            Text(contact.user.displayName)
                                .font(.system(.caption, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                        }
                    }
                    Spacer()
                    Text(contact.matchedAtLabel)
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }

                Text(contact.user.identityLine.isEmpty ? "\(contact.user.city) · \(contact.sharedTopic)" : "\(contact.user.identityLine) · \(contact.sharedTopic)")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)

                Text(contact.latestNote)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.ink.opacity(0.88))
                    .lineLimit(2)

                if !contact.user.profileTags.isEmpty {
                    Text(contact.user.profileTags.prefix(3).joined(separator: " · "))
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .treeHoleCard()
    }
}

private struct ProfileEmptyState: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles.rectangle.stack")
                .font(.system(size: 23.8, weight: .semibold))
                .foregroundStyle(TreeHoleTheme.mutedInk.opacity(0.85))

            Text(title)
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text(detail)
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .treeHoleCard()
    }
}

#Preview {
    NavigationStack {
        ProfileView(profile: MockSeed.profile, myPosts: MockSeed.posts.filter(\.isMine))
            .environmentObject(AppStore(service: .mock))
    }
}

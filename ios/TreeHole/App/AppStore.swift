import Combine
import CoreLocation
import Foundation
import Photos
import UIKit
import UserNotifications

@MainActor
final class AppStore: ObservableObject {
    private static let discoverPageLimit = 20
    private static let conversationPageLimit = 40

    enum ReceiveNoteResult {
        case success(Post)
        case empty(String)
        case failure(String)
    }

    enum CloneReceiveNoteResult {
        case success(ReceivedCloneNoteEntry)
        case empty(String)
        case failure(String)
    }

    enum LoadSource: Equatable {
        case idle
        case loading
        case demo(String)
        case remote(String)
        case error(String)

        var title: String {
            switch self {
            case .idle:
                return "等待登录"
            case .loading:
                return "正在连接"
            case .demo:
                return "演示模式"
            case let .remote(host):
                return "已连接 \(host)"
            case .error:
                return "连接失败"
            }
        }

        var detail: String {
            switch self {
            case .idle:
                return "登录后即可查看同城动态、互动消息和联系人。"
            case .loading:
                return "正在加载线上内容…"
            case let .demo(message):
                return message
            case .remote:
                return "发现、互动、联系人和发布动态都走真实服务。"
            case let .error(message):
                return message
            }
        }
    }

    enum OnboardingStep: Int, Identifiable {
        case profile
        case location
        case notifications

        var id: Int { rawValue }
    }

    enum NotificationPermissionState: Equatable {
        case unknown
        case denied
        case granted
        case provisional

        var title: String {
            switch self {
            case .unknown:
                return "还未选择"
            case .denied:
                return "通知已关闭"
            case .granted:
                return "通知已开启"
            case .provisional:
                return "通知已静默开启"
            }
        }
    }

    enum PushRegistrationState: Equatable {
        case idle
        case registering
        case registered(String)
        case failed(String)

        var title: String {
            switch self {
            case .idle:
                return "等待注册"
            case .registering:
                return "注册中"
            case .registered:
                return "已注册"
            case .failed:
                return "注册失败"
            }
        }

        var detail: String {
            switch self {
            case .idle:
                return "系统通知授权完成后，会继续向 APNs 注册推送能力。"
            case .registering:
                return "正在向系统申请当前设备的推送 token。"
            case let .registered(token):
                let prefix = token.prefix(8)
                let suffix = token.suffix(6)
                return "推送 token 已拿到：\(prefix)…\(suffix)"
            case let .failed(message):
                return message
            }
        }
    }

    enum PhotoLibraryPermissionState: Equatable {
        case unknown
        case denied
        case limited
        case granted

        var title: String {
            switch self {
            case .unknown:
                return "还未选择"
            case .denied:
                return "相册已关闭"
            case .limited:
                return "部分照片可用"
            case .granted:
                return "相册已开启"
            }
        }

        var detail: String {
            switch self {
            case .unknown:
                return "首次选图时会弹出系统相册授权。"
            case .denied:
                return "需要去系统设置重新打开相册访问权限。"
            case .limited:
                return "当前只允许访问部分照片，仍可继续演示头像上传。"
            case .granted:
                return "可以直接选择图片，用于头像上传和后续带图内容。"
            }
        }
    }

    @Published private(set) var currentUser: UserSummary = .placeholder
    @Published private(set) var posts: [Post] = []
    @Published private(set) var discoverFeeds: [DiscoverFilter: [Post]] = [:]
    @Published private(set) var myPostsData: [Post] = []
    @Published private(set) var helpCenterPosts: [Post] = []
    @Published private(set) var myHelpPostsData: [Post] = []
    @Published private(set) var interactions: [InteractionMessage] = []
    @Published private(set) var contacts: [ContactSummary] = []
    @Published private(set) var conversations: [UUID: ContactConversation] = [:]
    @Published private(set) var receivedNotes: [ReceivedNoteEntry] = []
    @Published private(set) var profile: ProfileSummary = .empty
    @Published private(set) var loadSource: LoadSource = .idle
    @Published private(set) var contactNicknames: [UUID: String] = [:]
    @Published private(set) var deleteAccountRequests: [DeleteAccountRequestRecord] = []
    @Published private(set) var feedbackSubmissions: [FeedbackSubmissionRecord] = []
    @Published private(set) var membershipActivities: [MembershipActivityRecord] = []
    @Published private(set) var membershipStatus: MembershipStatus = .empty
    @Published private(set) var membershipChannelDirectories: [JidongMemberChannel: MembershipChannelDirectory] = [:]
    @Published private(set) var notificationPreferences: NotificationPreferences = .default
    @Published private(set) var blockedUsers: [BlockedUserRecord] = []
    @Published private(set) var deviceSessions: [DeviceSessionRecord] = []
    @Published private(set) var cloneProfile: CloneProfileSummary = .empty
    @Published private(set) var cloneNotes: [JidongCloneNote] = []
    @Published private(set) var cloneHiddenCount = 0
    @Published private(set) var cloneReceivedNotes: [ReceivedCloneNoteEntry] = []
    @Published private(set) var cloneReceivedHiddenCount = 0
    @Published private(set) var clientContext: ClientContext = .empty
    @Published private(set) var hasCompletedProfileOnboarding = false
    @Published private(set) var hasReviewedLocationOnboarding = false
    @Published private(set) var hasReviewedNotificationOnboarding = false
    @Published private(set) var pendingAutomaticLocationPermissionPrompt = false
    @Published private(set) var pendingAutomaticNotificationPermissionPrompt = false
    @Published private(set) var notificationPermissionState: NotificationPermissionState = .unknown
    @Published private(set) var pushRegistrationState: PushRegistrationState = .idle
    @Published private(set) var photoLibraryPermissionState: PhotoLibraryPermissionState = .unknown
    @Published var needsAuth = false
    @Published var authHint = "请输入短信验证码完成登录。"
    @Published var membershipPaywallPresented = false

    private let liveService: TreeHoleService
    private let mockService = TreeHoleService.mock
    private let defaults = UserDefaults.standard
    private var service: TreeHoleService
    private var isMockServiceActive = false
    private var contactStateOverrides: [UUID: ContactSummary] = [:]
    private var seenHelpCommentCounts: [UUID: Int] = [:]
    private var hiddenWhisperPostIDs: Set<UUID> = []
    private var dismissedReceivedPostIDs: Set<UUID> = []
    private var dismissedCloneReceivedNoteIDs: Set<UUID> = []
    private var repliedCloneReceivedNoteIDs: Set<UUID> = []
    private var seenCloneReplyCounts: [UUID: Int] = [:]
    private var hasLoaded = false
    private var discoverCursors: [DiscoverFilter: String?] = [:]
    private var discoverHasMore: [DiscoverFilter: Bool] = [:]
    private var discoverLoading = Set<DiscoverFilter>()
    private var membershipDirectoryLoading = Set<JidongMemberChannel>()
    private var conversationLoading = Set<UUID>()
    private var cancellables = Set<AnyCancellable>()

    init(service: TreeHoleService? = nil, prefersMockData: Bool? = nil) {
        let resolvedService = service ?? .live
        let demoService = TreeHoleService.mock
        let shouldPreferMockData = prefersMockData ?? AppConfig.prefersMockData
        let shouldStartWithMockData = shouldPreferMockData || (service != nil && resolvedService.hostLabel == nil)

        liveService = resolvedService
        self.service = shouldStartWithMockData ? demoService : resolvedService
        isMockServiceActive = shouldStartWithMockData
        contactNicknames = loadStoredContactNicknames()
        contactStateOverrides = loadStoredContactStateOverrides()
        seenHelpCommentCounts = loadStoredIntMap(forKey: AppSession.seenHelpCommentCountsKey)
        hiddenWhisperPostIDs = loadStoredIDs(forKey: AppSession.hiddenWhisperPostIDsKey)
        dismissedReceivedPostIDs = loadStoredIDs(forKey: AppSession.dismissedReceivedPostIDsKey)
        dismissedCloneReceivedNoteIDs = loadStoredIDs(forKey: AppSession.dismissedCloneReceivedNoteIDsKey)
        repliedCloneReceivedNoteIDs = loadStoredIDs(forKey: AppSession.repliedCloneReceivedNoteIDsKey)
        seenCloneReplyCounts = loadStoredIntMap(forKey: AppSession.seenCloneReplyCountsKey)
        deleteAccountRequests = loadStoredDeleteAccountRequests()
        feedbackSubmissions = loadStoredFeedbackSubmissions()
        membershipActivities = loadStoredMembershipActivities()
        clientContext = loadStoredClientContext()
        notificationPreferences = loadStoredNotificationPreferences()
        blockedUsers = loadStoredBlockedUsers()
        deviceSessions = loadStoredDeviceSessions()
        hasCompletedProfileOnboarding = defaults.bool(forKey: AppSession.onboardingProfileCompletedKey)
        hasReviewedLocationOnboarding = defaults.bool(forKey: AppSession.onboardingLocationReviewedKey)
        hasReviewedNotificationOnboarding = defaults.bool(forKey: AppSession.onboardingNotificationReviewedKey)
        pendingAutomaticLocationPermissionPrompt = defaults.bool(forKey: AppSession.deferredLocationPermissionPromptKey)
        pendingAutomaticNotificationPermissionPrompt = defaults.bool(forKey: AppSession.deferredNotificationPermissionPromptKey)
        refreshPushRegistrationStateFromClientContext()
        refreshPhotoPermissionStateFromClientContext()
        refreshCurrentDeviceSession()
        subscribeToSystemEvents()
    }

    var myPosts: [Post] {
        myPostsData
    }

    var blockedUserIDs: Set<UUID> {
        Set(blockedUsers.map(\.user.id))
    }

    var myHelpPosts: [Post] {
        myHelpPostsData
            .filter { !$0.isHiddenByAuthor }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var hiddenHelpPostCount: Int {
        myHelpPostsData.filter(\.isHiddenByAuthor).count
    }

    var resolvedHelpPostCount: Int {
        myHelpPostsData.filter(\.isHelpResolved).count
    }

    var unreadHelpResponseThreadCount: Int {
        myHelpPosts.filter { hasUnreadHelpComments(for: $0.id) }.count
    }

    var unreadHelpResponseTotalCount: Int {
        myHelpPosts.reduce(into: 0) { partialResult, post in
            partialResult += unreadHelpCommentCount(for: post.id)
        }
    }

    var myWhisperPosts: [Post] {
        myPostsData
            .filter { !$0.isHelpPost && !hiddenWhisperPostIDs.contains($0.id) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var archivedWhisperCount: Int {
        myPostsData.filter { !$0.isHelpPost && hiddenWhisperPostIDs.contains($0.id) }.count
    }

    var dismissedReceivedCount: Int {
        dismissedReceivedPostIDs.count
    }

    var pendingFeedbackCount: Int {
        feedbackSubmissions.filter { $0.status == .queued }.count
    }

    var latestFeedbackSubmission: FeedbackSubmissionRecord? {
        feedbackSubmissions.first
    }

    var latestMembershipActivity: MembershipActivityRecord? {
        membershipActivities.first
    }

    var latestPurchasedMembershipTier: JidongMembershipTier? {
        membershipActivities.first(where: { $0.kind == .purchase || $0.kind == .restore })?.tier
    }

    var cloneLatestNote: JidongCloneNote? {
        cloneNotes.first
    }

    func membershipDirectory(for channel: JidongMemberChannel) -> MembershipChannelDirectory? {
        membershipChannelDirectories[channel]
    }

    func membershipUsers(for channel: JidongMemberChannel) -> [UserSummary] {
        let source = membershipChannelDirectories[channel]?.items ?? fallbackMembershipUsers(for: channel)
        return source.filter { !isBlocked(userID: $0.id) }
    }

    var blockedContactCount: Int {
        contacts.filter { isBlocked(userID: $0.user.id) }.count
    }

    var blacklistCandidates: [UserSummary] {
        let source = contacts.map(\.user) + followingUsers + followerUsers + allDiscoverPosts.map(\.author)
        return deduplicatedUsers(from: source)
            .filter { !isBlocked(userID: $0.id) }
    }

    var riskyDeviceSessionCount: Int {
        deviceSessions.filter { !$0.isCurrent && $0.riskNote != nil }.count
    }

    func ensureMembershipDirectoryLoaded(_ channel: JidongMemberChannel) async {
        guard !membershipDirectoryLoading.contains(channel) else { return }

        membershipDirectoryLoading.insert(channel)
        defer { membershipDirectoryLoading.remove(channel) }

        do {
            let payload = try await service.membershipChannelDirectory(channel.serverValue, 24)
            guard let resolved = JidongMemberChannel(serverValue: payload.channel) else { return }
            membershipChannelDirectories[resolved] = payload
        } catch {
            if isMissingRoute(error) {
                membershipChannelDirectories[channel] = fallbackMembershipDirectory(for: channel)
                return
            }
            if isUnauthorized(error) {
                clearSessionState()
                needsAuth = true
                authHint = "登录状态已失效，请重新登录后查看会员频道。"
                loadSource = .idle
                return
            }
            loadSource = .error(error.localizedDescription)
        }
    }

    func ensureCloneSpaceLoaded() async {
        do {
            let snapshot = try await service.cloneSpace(false, 50)
            applyCloneSnapshot(snapshot)
        } catch {
            if isMissingRoute(error) {
                applyLocalCloneFallback()
                return
            }
            if isMembershipLimitError(error) {
                membershipPaywallPresented = true
                applyLocalCloneFallback()
                return
            }
            if isUnauthorized(error) {
                clearSessionState()
                needsAuth = true
                authHint = "登录状态已失效，请重新登录后查看分身。"
                loadSource = .idle
                return
            }
            loadSource = .error(error.localizedDescription)
        }
    }

    func saveCloneProfile(nickname: String, gender: String, age: Int) async -> Bool {
        let cleanNickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanNickname.count >= 2 else { return false }
        guard (18 ... 60).contains(age) else { return false }

        do {
            let snapshot = try await service.updateCloneProfile(cleanNickname, gender, age, cloneProfile.avatarURL, true)
            applyCloneSnapshot(snapshot)
            return true
        } catch {
            if isMissingRoute(error) {
                applyLocalCloneProfile(nickname: cleanNickname, gender: gender, age: age)
                return true
            }
            if isMembershipLimitError(error) {
                membershipPaywallPresented = true
            }
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func publishCloneNote(content: String) async -> Bool {
        let cleanContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanContent.count >= 6, cleanContent.count <= 300 else { return false }

        do {
            let snapshot = try await service.createCloneNote(cleanContent)
            applyCloneSnapshot(snapshot)
            defaults.set(cleanContent, forKey: AppSession.cloneLatestContentKey)
            defaults.set(Date().timeIntervalSince1970, forKey: AppSession.cloneLatestTimestampKey)
            return true
        } catch {
            if isMissingRoute(error) {
                applyLocalCloneNote(content: cleanContent)
                return true
            }
            if isMembershipLimitError(error) {
                membershipPaywallPresented = true
            } else if isCloneProfileInactiveError(error) {
                loadSource = .error("请先完善并开启分身资料，再继续发布分身内容。")
                return false
            }
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func hideCloneNote(_ noteID: UUID) async {
        do {
            let snapshot = try await service.updateCloneNoteVisibility(noteID, true)
            applyCloneSnapshot(snapshot)
        } catch {
            if isMissingRoute(error) {
                JidongCloneStorage.hideNote(id: noteID)
                applyLocalCloneFallback()
                return
            }
            loadSource = .error(error.localizedDescription)
        }
    }

    func restoreHiddenCloneNotes() async {
        do {
            let snapshot = try await service.restoreHiddenCloneNotes()
            applyCloneSnapshot(snapshot)
        } catch {
            if isMissingRoute(error) {
                JidongCloneStorage.restoreHiddenNotes()
                applyLocalCloneFallback()
                return
            }
            loadSource = .error(error.localizedDescription)
        }
    }

    func updateCloneNote(_ noteID: UUID, content: String) -> Bool {
        let cleanContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanContent.count >= 6, cleanContent.count <= 300 else { return false }
        guard JidongCloneStorage.updateNote(id: noteID, content: cleanContent) else { return false }
        applyLocalCloneFallback()
        defaults.set(cleanContent, forKey: AppSession.cloneLatestContentKey)
        defaults.set(Date().timeIntervalSince1970, forKey: AppSession.cloneLatestTimestampKey)
        return true
    }

    func deleteCloneNote(_ noteID: UUID) {
        JidongCloneStorage.deleteNote(id: noteID)
        applyLocalCloneFallback()
    }

    func receiveOneCloneNote() async -> CloneReceiveNoteResult {
        do {
            let received = try await service.receiveCloneNote()
            insertCloneReceivedNoteEntry(received)
            return .success(received)
        } catch {
            if isMissingRoute(error) {
                if let fallback = fallbackReceivedCloneNote() {
                    insertCloneReceivedNoteEntry(fallback)
                    return .success(fallback)
                }
                return .empty("暂时还没有可领取的分身纸条。")
            }

            let nsError = error as NSError
            if nsError.code == 404 {
                return .empty("暂时还没有可领取的分身纸条。")
            }
            if isMembershipLimitError(error) {
                membershipPaywallPresented = true
            } else if isCloneProfileInactiveError(error) {
                let message = "请先完善并开启分身资料，再继续领取分身纸条。"
                loadSource = .error(message)
                return .failure(message)
            }

            loadSource = .error(error.localizedDescription)
            return .failure(error.localizedDescription)
        }
    }

    func loadReceivedCloneNotes() async {
        do {
            let snapshot = try await service.receivedCloneNotes()
            applyCloneReceivedInboxSnapshot(snapshot)
        } catch {
            if isMissingRoute(error) {
                cloneReceivedHiddenCount = dismissedCloneReceivedNoteIDs.count
                cloneReceivedNotes.sort { $0.receivedAt > $1.receivedAt }
                return
            }
            if isCloneProfileInactiveError(error) {
                loadSource = .error("请先完善并开启分身资料，再查看分身收件盒。")
                return
            }
            if isUnauthorized(error) {
                clearSessionState()
                needsAuth = true
                authHint = "登录状态已失效，请重新登录后查看分身收件盒。"
                loadSource = .idle
                return
            }
            loadSource = .error(error.localizedDescription)
        }
    }

    func commentOnCloneReceivedNote(noteID: UUID, content: String) async -> Bool {
        let cleanContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanContent.count >= 2 else { return false }

        do {
            let updated = try await service.commentOnCloneNote(noteID, cleanContent)
            repliedCloneReceivedNoteIDs.insert(noteID)
            persistStoredIDs(repliedCloneReceivedNoteIDs, key: AppSession.repliedCloneReceivedNoteIDsKey)
            insertCloneReceivedNoteEntry(normalizedCloneReceivedEntry(updated))
            seenCloneReplyCounts[noteID] = updated.commentCount
            persistStoredIntMap(seenCloneReplyCounts, key: AppSession.seenCloneReplyCountsKey)
            return true
        } catch {
            if isMissingRoute(error) {
                appendLocalCloneReply(noteID: noteID, content: cleanContent)
                return true
            }
            if isCloneProfileInactiveError(error) {
                loadSource = .error("请先完善并开启分身资料，再继续回应分身纸条。")
                return false
            }
            if isUnauthorized(error) {
                clearSessionState()
                needsAuth = true
                authHint = "登录状态已失效，请重新登录后继续回应分身纸条。"
                loadSource = .idle
                return false
            }
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    var currentMembershipTier: JidongMembershipTier {
        JidongMembershipTier(rawValue: membershipStatus.tier) ??
        JidongMembershipTier(rawValue: defaults.string(forKey: AppSession.membershipTierKey) ?? "") ??
        .free
    }

    func discoverPosts(for filter: DiscoverFilter) -> [Post] {
        discoverFeeds[filter] ?? (filter == .recommended ? posts : [])
    }

    func canLoadMoreDiscoverFeed(_ filter: DiscoverFilter) -> Bool {
        (discoverHasMore[filter] ?? false) && !discoverLoading.contains(filter)
    }

    var isUsingMockData: Bool {
        isMockServiceActive
    }

    var followingUsers: [UserSummary] {
        if isMockServiceActive {
            return MockSeed.followingUsers
        }
        return deduplicatedUsers(from: contacts.map(\.user) + allDiscoverPosts.map(\.author))
    }

    var followerUsers: [UserSummary] {
        if isMockServiceActive {
            return MockSeed.followerUsers
        }
        return deduplicatedUsers(from: allDiscoverPosts.map(\.author) + contacts.map(\.user))
    }

    var unreadInteractionCount: Int {
        interactions.filter(\.isUnread).count
    }

    var unreadContactCount: Int {
        visibleContacts(from: contacts).reduce(0) { $0 + $1.unreadMessageCount }
    }

    var effectiveCurrentUser: UserSummary {
        let isPlaceholder =
            currentUser.id == UserSummary.placeholder.id ||
            currentUser.displayName == UserSummary.placeholder.displayName
        return isPlaceholder ? MockSeed.currentUser : currentUser
    }

    var effectiveProfile: ProfileSummary {
        profile.displayName.isEmpty ? MockSeed.profile : profile
    }

    var needsOnboarding: Bool {
        activeOnboardingStep != nil
    }

    var activeOnboardingStep: OnboardingStep? {
        guard !needsAuth else { return nil }

        #if DEBUG
        if let forcedStep = forcedOnboardingStep {
            return forcedStep
        }
        #endif

        if !isProfileReadyForDiscover || !hasCompletedProfileOnboarding {
            return .profile
        }

        if !hasReviewedLocationOnboarding {
            return .location
        }

        if !hasReviewedNotificationOnboarding {
            return .notifications
        }

        return nil
    }

    var onboardingDraftDisplayName: String {
        let displayName = effectiveProfile.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return displayName.isEmpty ? effectiveCurrentUser.displayName : displayName
    }

    var onboardingDraftTagline: String {
        effectiveProfile.tagline
    }

    var onboardingDraftCity: String {
        effectiveProfile.city
    }

    var onboardingDraftAge: Int {
        effectiveProfile.age ?? effectiveCurrentUser.age ?? 25
    }

    var onboardingDraftGender: String {
        let resolved = effectiveProfile.gender.trimmingCharacters(in: .whitespacesAndNewlines)
        return resolved.isEmpty ? effectiveCurrentUser.gender : resolved
    }

    var onboardingDraftAvatarSymbol: String {
        effectiveCurrentUser.avatarSymbol
    }

    var onboardingDraftAvatarURL: String? {
        effectiveCurrentUser.avatarURL ?? effectiveProfile.avatarURL
    }

    var onboardingDraftProfileTags: [String] {
        effectiveProfile.profileTags
    }

    func ensureDiscoverFeedLoaded(_ filter: DiscoverFilter) async {
        if discoverPosts(for: filter).isEmpty {
            await refreshDiscoverFeed(filter)
        }
    }

    func refreshForDiscover(_ filter: DiscoverFilter) async {
        await refresh()
        guard !isMockServiceActive, filter != .recommended, loadSource != .idle else {
            return
        }
        await refreshDiscoverFeed(filter)
    }

    func refreshDiscoverFeed(_ filter: DiscoverFilter, reset: Bool = true, updateLoadSource: Bool = true) async {
        guard !discoverLoading.contains(filter) else { return }
        if !isMockServiceActive, AppSession.authToken?.isEmpty != false {
            needsAuth = true
            loadSource = .idle
            return
        }

        discoverLoading.insert(filter)
        if updateLoadSource {
            loadSource = .loading
        }

        defer { discoverLoading.remove(filter) }

        do {
            let page = try await fetchDiscoverFeed(filter: filter, cursor: reset ? nil : discoverCursors[filter] ?? nil)
            let mergedItems = reset ? page.items : (discoverPosts(for: filter) + page.items)
            discoverFeeds[filter] = mergedItems
            discoverCursors[filter] = page.nextCursor
            discoverHasMore[filter] = page.hasMore
            syncRecommendedFeedMirror()
            if updateLoadSource {
                loadSource = isMockServiceActive ? .demo("当前展示的是本地 mock 数据，适合录屏和讲解页面。") : .remote(service.hostLabel ?? "API")
            }
        } catch {
            if isMissingRoute(error) {
                let page = fallbackDiscoverFeedPage(filter: filter, cursor: reset ? nil : discoverCursors[filter] ?? nil)
                let mergedItems = reset ? page.items : (discoverPosts(for: filter) + page.items)
                discoverFeeds[filter] = mergedItems
                discoverCursors[filter] = page.nextCursor
                discoverHasMore[filter] = page.hasMore
                syncRecommendedFeedMirror()
                if updateLoadSource {
                    loadSource = .remote(service.hostLabel ?? "API")
                }
                return
            }
            if isUnauthorized(error) {
                clearSessionState()
                needsAuth = true
                authHint = "登录状态已失效，请重新获取验证码登录。"
                loadSource = .idle
                return
            }
            if updateLoadSource {
                loadSource = .error(error.localizedDescription)
            }
        }
    }

    func loadMoreDiscoverFeed(_ filter: DiscoverFilter) async {
        guard canLoadMoreDiscoverFeed(filter) else { return }
        await refreshDiscoverFeed(filter, reset: false, updateLoadSource: false)
    }

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        hasLoaded = true

        if isMockServiceActive {
            await loadMockExperience(reason: "已载入 mock 数据，适合直接演示发现、互动、联系人和我的页面。")
            return
        }

        guard AppSession.authToken?.isEmpty == false else {
            needsAuth = true
            loadSource = .idle
            return
        }

        await refresh()
    }

    func enterDemoMode() async {
        await loadMockExperience(reason: "已切换到演示模式，适合继续走查悸动、会员、求助和分身页面。")
    }

    func logoutCurrentSession() async {
        if !isMockServiceActive {
            do {
                try await service.logout()
            } catch {
                if !isUnauthorized(error) && !isMissingRoute(error) {
                    loadSource = .error(error.localizedDescription)
                    return
                }
            }
        }
        clearSessionState()
        needsAuth = true
        authHint = "请输入短信验证码完成登录。"
        loadSource = .idle
        hasLoaded = false
    }

    func completeProfileOnboarding() {
        hasCompletedProfileOnboarding = true
        defaults.set(true, forKey: AppSession.onboardingProfileCompletedKey)
    }

    func completeProfileOnboardingAndArmSystemPermissionPrompts() {
        completeProfileOnboarding()
        pendingAutomaticLocationPermissionPrompt = true
        pendingAutomaticNotificationPermissionPrompt = true
        defaults.set(true, forKey: AppSession.deferredLocationPermissionPromptKey)
        defaults.set(true, forKey: AppSession.deferredNotificationPermissionPromptKey)
    }

    func completeLocationOnboarding() {
        hasReviewedLocationOnboarding = true
        defaults.set(true, forKey: AppSession.onboardingLocationReviewedKey)
    }

    func completeNotificationOnboarding() {
        hasReviewedNotificationOnboarding = true
        defaults.set(true, forKey: AppSession.onboardingNotificationReviewedKey)
    }

    func consumePendingAutomaticLocationPermissionPrompt() -> Bool {
        guard pendingAutomaticLocationPermissionPrompt else { return false }
        pendingAutomaticLocationPermissionPrompt = false
        defaults.set(false, forKey: AppSession.deferredLocationPermissionPromptKey)
        return true
    }

    func consumePendingAutomaticNotificationPermissionPrompt() -> Bool {
        guard pendingAutomaticNotificationPermissionPrompt else { return false }
        pendingAutomaticNotificationPermissionPrompt = false
        defaults.set(false, forKey: AppSession.deferredNotificationPermissionPromptKey)
        return true
    }

    func refreshNotificationPermissionStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationPermissionState = mapNotificationAuthorizationStatus(settings.authorizationStatus)
        refreshCurrentDeviceSession()
    }

    func refreshPhotoLibraryPermissionStatus(syncContext: Bool = true) async {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        photoLibraryPermissionState = mapPhotoAuthorizationStatus(status)
        if syncContext {
            _ = await syncClientContext(photoPermission: apiPhotoPermissionState)
        }
    }

    func requestPhotoLibraryPermission() async -> Bool {
        let status = await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
                continuation.resume(returning: status)
            }
        }

        photoLibraryPermissionState = mapPhotoAuthorizationStatus(status)
        _ = await syncClientContext(photoPermission: apiPhotoPermissionState)
        return photoLibraryPermissionState == .granted || photoLibraryPermissionState == .limited
    }

    func handleAppDidBecomeActive() async {
        await refreshNotificationPermissionStatus()
        await refreshPhotoLibraryPermissionStatus()
        if notificationPermissionState == .granted || notificationPermissionState == .provisional {
            await registerForRemoteNotificationsIfNeeded()
        } else {
            refreshPushRegistrationStateFromClientContext()
            _ = await syncClientContext(notificationPermission: apiNotificationPermissionState)
        }
    }

    func requestNotificationPermission() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
            await refreshNotificationPermissionStatus()
            if granted || notificationPermissionState == .provisional {
                await registerForRemoteNotificationsIfNeeded(force: true)
            } else {
                refreshPushRegistrationStateFromClientContext()
            }
            _ = await syncClientContext(notificationPermission: apiNotificationPermissionState)
            return granted
        } catch {
            notificationPermissionState = .denied
            pushRegistrationState = .failed(error.localizedDescription)
            loadSource = .error(error.localizedDescription)
            _ = await syncClientContext(notificationPermission: apiNotificationPermissionState)
            return false
        }
    }

    func handleRemoteNotificationRegistrationSucceeded(deviceToken: String) {
        pushRegistrationState = .registered(deviceToken)
        Task {
            _ = await syncClientContext(
                notificationPermission: apiNotificationPermissionState,
                pushToken: deviceToken
            )
        }
    }

    func handleRemoteNotificationRegistrationFailed(errorDescription: String) {
        pushRegistrationState = .failed(errorDescription)
    }

    func setNotificationPreference(
        _ keyPath: WritableKeyPath<NotificationPreferences, Bool>,
        enabled: Bool
    ) {
        notificationPreferences[keyPath: keyPath] = enabled
        notificationPreferences.updatedAt = .now
        persistNotificationPreferences()
    }

    func setNotificationQuietHoursEnabled(_ enabled: Bool) {
        notificationPreferences.quietHoursEnabled = enabled
        notificationPreferences.updatedAt = .now
        persistNotificationPreferences()
    }

    func setNotificationQuietHours(startHour: Int? = nil, endHour: Int? = nil) {
        if let startHour {
            notificationPreferences.quietHoursStartHour = normalizeNotificationHour(startHour)
        }
        if let endHour {
            notificationPreferences.quietHoursEndHour = normalizeNotificationHour(endHour)
        }
        notificationPreferences.updatedAt = .now
        persistNotificationPreferences()
    }

    func isBlocked(userID: UUID) -> Bool {
        blockedUserIDs.contains(userID)
    }

    func blockedRecord(for userID: UUID) -> BlockedUserRecord? {
        blockedUsers.first(where: { $0.user.id == userID })
    }

    func visibleContacts(from contacts: [ContactSummary]) -> [ContactSummary] {
        contacts.filter { !isBlocked(userID: $0.user.id) }
    }

    func block(user: UserSummary, source: String = "手动加入") {
        guard user.id != effectiveCurrentUser.id else { return }
        guard !isBlocked(userID: user.id) else { return }

        let record = BlockedUserRecord(user: user, source: source)
        blockedUsers.insert(record, at: 0)
        blockedUsers.sort { $0.blockedAt > $1.blockedAt }
        persistBlockedUsers()
    }

    func unblock(userID: UUID) {
        blockedUsers.removeAll { $0.user.id == userID }
        persistBlockedUsers()
    }

    func revokeDeviceSession(_ sessionID: UUID) async {
        guard let record = deviceSessions.first(where: { $0.id == sessionID }) else { return }
        guard !record.isCurrent else { return }

        if isMockServiceActive {
            deviceSessions.removeAll { $0.id == sessionID }
            persistDeviceSessions()
            return
        }

        do {
            let snapshot = try await service.revokeDeviceSession(sessionID)
            applySessionSecurity(snapshot)
        } catch {
            if isUnauthorized(error) {
                clearSessionState()
                needsAuth = true
                authHint = "登录状态已失效，请重新获取验证码登录。"
                loadSource = .idle
                return
            }
            loadSource = .error(error.localizedDescription)
        }
    }

    func refresh() async {
        guard isMockServiceActive || AppSession.authToken?.isEmpty == false else {
            clearSessionState()
            needsAuth = true
            loadSource = .idle
            return
        }

        loadSource = .loading

        do {
            if !isMockServiceActive {
                service = liveService
            }
            let payload = try await service.bootstrap()
            apply(payload)
            await refreshClientContextIfPossible()
            await refreshSessionSecurityIfPossible()
            await refreshMembershipStatusIfPossible()
            await refreshHelpCenter()
            await refreshMyHelpPosts()
            needsAuth = false
            loadSource = isMockServiceActive ? .demo("当前展示的是本地 mock 数据，适合录屏和讲解页面。") : .remote(service.hostLabel ?? "API")
            if !isMockServiceActive {
                await refreshDiscoverFeed(.recommended, reset: true, updateLoadSource: false)
            }
        } catch {
            if isUnauthorized(error) {
                clearSessionState()
                needsAuth = true
                authHint = "登录状态已失效，请重新获取验证码登录。"
                loadSource = .idle
                return
            }
            if shouldFallbackToMockExperience {
                await loadMockExperience(reason: "线上服务暂时不可用，已切换到本地演示数据，方便继续预览主要页面和交互。")
                return
            }
            loadSource = .error(error.localizedDescription)
        }
    }

    func refreshShell(showLoading: Bool = false) async {
        guard isMockServiceActive || AppSession.authToken?.isEmpty == false else { return }
        if isMockServiceActive { return }

        if showLoading {
            loadSource = .loading
        }

        do {
            service = liveService
            let payload = try await service.bootstrap()
            apply(payload)
            await refreshSessionSecurityIfPossible()
            await refreshHelpCenter()
            await refreshMyHelpPosts()
            needsAuth = false
            if showLoading || loadSource == .idle {
                loadSource = .remote(service.hostLabel ?? "API")
            }
        } catch {
            if isUnauthorized(error) {
                clearSessionState()
                needsAuth = true
                authHint = "登录状态已失效，请重新获取验证码登录。"
                loadSource = .idle
                return
            }
            if shouldFallbackToMockExperience {
                await loadMockExperience(reason: "线上服务暂时不可用，已切换到本地演示数据，方便继续预览主要页面和交互。")
                return
            }
            if showLoading {
                loadSource = .error(error.localizedDescription)
            }
        }
    }

    func requestCode(phone: String) async -> Bool {
        let cleanPhone = sanitizePhone(phone)
        guard cleanPhone.count == 11 else {
            authHint = "请输入 11 位手机号。"
            return false
        }

        do {
            if !isMockServiceActive {
                service = liveService
            }
            let response = try await service.requestCode(cleanPhone)
            authHint = response.codeHint
            return true
        } catch {
            authHint = error.localizedDescription
            return false
        }
    }

    func login(phone: String, code: String) async -> Bool {
        let cleanPhone = sanitizePhone(phone)
        let cleanCode = code.trimmingCharacters(in: .whitespacesAndNewlines)

        guard cleanPhone.count == 11 else {
            authHint = "请输入 11 位手机号。"
            return false
        }

        guard cleanCode.count == 6 else {
            authHint = "请输入 6 位验证码。"
            return false
        }

        do {
            activateLiveServiceForAuth()

            let session = try await service.login(cleanPhone, cleanCode)
            await finishAuth(session: session, phone: cleanPhone)
            return true
        } catch {
            authHint = error.localizedDescription
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func passwordLogin(identifier: String, password: String) async -> Bool {
        let cleanIdentifier = identifier.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanIdentifier.isEmpty else {
            authHint = "请输入手机号、用户名或邮箱。"
            return false
        }

        guard cleanPassword.count >= 8 else {
            authHint = "请输入至少 8 位密码。"
            return false
        }

        do {
            activateLiveServiceForAuth()

            let session = try await service.passwordLogin(cleanIdentifier, cleanPassword)
            let storedPhone = cleanIdentifier.filter(\.isNumber).count == 11 ? cleanIdentifier.filter(\.isNumber) : nil
            await finishAuth(session: session, phone: storedPhone)
            return true
        } catch {
            authHint = error.localizedDescription
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func register(phone: String, code: String, username: String, email: String, password: String, displayName: String) async -> Bool {
        let cleanPhone = sanitizePhone(phone)
        let cleanCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDisplayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)

        guard cleanPhone.count == 11 else {
            authHint = "请输入 11 位手机号。"
            return false
        }
        guard cleanCode.count == 6 else {
            authHint = "请输入 6 位验证码。"
            return false
        }
        guard cleanUsername.count >= 4 else {
            authHint = "用户名至少需要 4 位。"
            return false
        }
        guard cleanPassword.count >= 8 else {
            authHint = "密码至少需要 8 位。"
            return false
        }

        do {
            activateLiveServiceForAuth()

            let session = try await service.register(
                cleanPhone,
                cleanCode,
                cleanUsername,
                cleanEmail.isEmpty ? nil : cleanEmail,
                cleanPassword,
                cleanDisplayName
            )
            authHint = "注册成功，已自动登录。"
            await finishAuth(session: session, phone: cleanPhone)
            return true
        } catch {
            authHint = error.localizedDescription
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func resetPassword(phone: String, code: String, newPassword: String) async -> Bool {
        let cleanPhone = sanitizePhone(phone)
        let cleanCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = newPassword.trimmingCharacters(in: .whitespacesAndNewlines)

        guard cleanPhone.count == 11 else {
            authHint = "请输入 11 位手机号。"
            return false
        }
        guard cleanCode.count == 6 else {
            authHint = "请输入 6 位验证码。"
            return false
        }
        guard cleanPassword.count >= 8 else {
            authHint = "新密码至少需要 8 位。"
            return false
        }

        do {
            activateLiveServiceForAuth()

            let session = try await service.resetPassword(cleanPhone, cleanCode, cleanPassword)
            authHint = "密码已重置，已自动登录。"
            await finishAuth(session: session, phone: cleanPhone)
            return true
        } catch {
            authHint = error.localizedDescription
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func publish(content: String, emotion: EmotionTag, imageURL: String? = nil) async -> Bool {
        do {
            let created = try await service.createPost(content, emotion)
            let resolved = Post(
                id: created.id,
                author: created.author,
                content: created.content,
                emotion: created.emotion,
                createdAt: created.createdAt,
                likeCount: created.likeCount,
                commentCount: created.commentCount,
                isMine: created.isMine,
                isLiked: created.isLiked,
                isFollowingAuthor: created.isFollowingAuthor,
                isMutualFollow: created.isMutualFollow,
                city: created.city,
                replies: created.replies,
                channel: created.channel,
                helpCategory: created.helpCategory,
                helpStatus: created.helpStatus,
                imageURL: imageURL ?? created.imageURL,
                appendix: created.appendix,
                updatedAt: created.updatedAt,
                isHiddenByAuthor: created.isHiddenByAuthor
            )
            applyCreatedPost(resolved)
            return true
        } catch {
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func loadPlazaFeed(category: PlazaCategory, cursor: String?, limit: Int) async throws -> PlazaFeedPageDTO {
        do {
            return try await service.plazaFeed(category, cursor, limit)
        } catch {
            if isMissingRoute(error) {
                return PlazaMockSeed.page(category: category, cursor: cursor, limit: limit, currentUser: effectiveCurrentUser)
            }
            if isUnauthorized(error) {
                clearSessionState()
                needsAuth = true
                authHint = "登录状态已失效，请重新登录后查看广场。"
                loadSource = .idle
            }
            throw error
        }
    }

    func publishPlazaPost(payload: PlazaComposePayloadDTO) async throws -> PlazaPostDTO {
        do {
            return try await service.publishPlazaPost(payload)
        } catch {
            if isMissingRoute(error) {
                return PlazaMockSeed.createPost(payload: payload, currentUser: effectiveCurrentUser)
            }
            if isUnauthorized(error) {
                clearSessionState()
                needsAuth = true
                authHint = "登录状态已失效，请重新登录后继续发布。"
                loadSource = .idle
            }
            throw error
        }
    }

    private func finishAuth(session: AuthSession, phone: String?) async {
        if let phone, !phone.isEmpty {
            defaults.set(phone, forKey: AppSession.phoneKey)
        }
        defaults.set(session.token, forKey: AppSession.authTokenKey)
        currentUser = session.user
        needsAuth = false
        await refresh()
        _ = await syncClientContext()
        await refreshSessionSecurityIfPossible()
    }

    func publishHelp(content: String, appendix: String, category: JidongHelpCategory, imageURL: String? = nil) async -> Bool {
        let primary = content.trimmingCharacters(in: .whitespacesAndNewlines)
        let extra = appendix.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !primary.isEmpty else { return false }

        do {
            let created = try await service.createHelpPost(primary, extra, category.rawValue)
            let resolved = Post(
                id: created.id,
                author: created.author,
                content: created.content,
                emotion: created.emotion,
                createdAt: created.createdAt,
                likeCount: created.likeCount,
                commentCount: created.commentCount,
                isMine: created.isMine,
                isLiked: created.isLiked,
                isFollowingAuthor: created.isFollowingAuthor,
                isMutualFollow: created.isMutualFollow,
                city: created.city,
                replies: created.replies,
                channel: created.channel,
                helpCategory: created.helpCategory,
                helpStatus: created.helpStatus,
                imageURL: imageURL ?? created.imageURL,
                appendix: created.appendix,
                updatedAt: created.updatedAt,
                isHiddenByAuthor: created.isHiddenByAuthor
            )
            upsertHelpPost(resolved, intoFeed: true)
            return true
        } catch {
            if isMissingRoute(error) {
                let fallback = Post(
                    author: currentUser,
                    content: primary,
                    emotion: category.mappedEmotion,
                    createdAt: .now,
                    likeCount: 0,
                    commentCount: 0,
                    isMine: true,
                    city: currentUser.city,
                    replies: [],
                    channel: "help",
                    helpCategory: category.rawValue,
                    helpStatus: "open",
                    imageURL: imageURL,
                    appendix: extra.isEmpty ? nil : extra,
                    updatedAt: .now,
                    isHiddenByAuthor: false
                )
                upsertHelpPost(fallback, intoFeed: true)
                return true
            }
            if isMembershipLimitError(error) {
                membershipPaywallPresented = true
            }
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func receiveOneNote() async -> ReceiveNoteResult {
        do {
            let received = try await service.receiveOneNote(currentUser.city)
            let resolvedPost: Post?
            if isReceivedPostAlreadySeen(received.id) {
                resolvedPost = nextAvailableReceivedNote(preferredCity: currentUser.city, excluding: received.id)
            } else {
                resolvedPost = received
            }

            guard let resolvedPost else {
                return .empty(receivedPoolExhaustedMessage(preferredCity: currentUser.city))
            }

            insertReceivedNoteIfNeeded(resolvedPost)
            insertReceivedNoteEntry(post: resolvedPost)
            replace(post: resolvedPost)
            return .success(post(for: resolvedPost.id) ?? resolvedPost)
        } catch {
            if isMissingRoute(error) {
                if let fallback = fallbackReceivedNote() {
                    insertReceivedNoteEntry(post: fallback)
                    return .success(fallback)
                }
                return .empty(receivedPoolExhaustedMessage(preferredCity: currentUser.city))
            }

            let nsError = error as NSError
            if nsError.code == 404 {
                return .empty(receivedPoolExhaustedMessage(preferredCity: currentUser.city))
            }
            if isMembershipLimitError(error) {
                membershipPaywallPresented = true
            }

            loadSource = .error(error.localizedDescription)
            return .failure(error.localizedDescription)
        }
    }

    func loadReceivedNotes() async {
        do {
            receivedNotes = try await service.receivedNotes()
                .filter { !dismissedReceivedPostIDs.contains($0.post.id) }
        } catch {
            if isMissingRoute(error) {
                receivedNotes.sort { $0.receivedAt > $1.receivedAt }
                return
            }
            if isUnauthorized(error) {
                clearSessionState()
                needsAuth = true
                authHint = "登录状态已失效，请重新获取验证码登录。"
                loadSource = .idle
                return
            }
            loadSource = .error(error.localizedDescription)
        }
    }

    func like(postID: UUID) async -> Bool {
        do {
            let updated = try await service.likePost(postID)
            replace(post: updated)
            return true
        } catch {
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func follow(userID: UUID) async -> Bool {
        do {
            _ = try await service.followUser(userID)
            let loadedFilters = Array(discoverFeeds.keys)
            await refresh()
            for filter in loadedFilters where filter != .recommended {
                await refreshDiscoverFeed(filter)
            }
            return true
        } catch {
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func comment(postID: UUID, content: String) async -> Bool {
        do {
            if post(for: postID)?.isHelpPost == true {
                let updated = try await service.commentOnHelpPost(postID, content)
                replace(post: updated)
                if updated.isMine {
                    seenHelpCommentCounts[updated.id] = updated.commentCount
                    persistStoredIntMap(seenHelpCommentCounts, key: AppSession.seenHelpCommentCountsKey)
                }
            } else {
                let updated = try await service.commentOnPost(postID, content)
                replace(post: updated)
            }
            return true
        } catch {
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func report(postID: UUID, reason: String) async -> Bool {
        do {
            if post(for: postID)?.isHelpPost == true {
                try await service.reportHelpPost(postID, reason)
            } else {
                try await service.reportPost(postID, reason)
            }
            return true
        } catch {
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func submitFeedback(
        kind: JidongFeedbackKind,
        detail: String,
        context: FeedbackSubmissionContext = .general,
        referenceSummary: String? = nil
    ) async -> Bool {
        let rawDetail = String(detail)
        let cleanDetail = rawDetail.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanDetail.count >= 6 else { return false }

        let preferredService = feedbackService
        if preferredService.hostLabel == nil {
            appendFeedbackSubmission(
                kind: kind,
                detail: cleanDetail,
                context: context,
                referenceSummary: referenceSummary
            )
            return true
        }

        do {
            try await preferredService.submitFeedback(kind.rawValue, cleanDetail, context.rawValue, referenceSummary)
            await loadFeedbackSubmissions()
            if feedbackSubmissions.isEmpty {
                appendFeedbackSubmission(
                    kind: kind,
                    detail: cleanDetail,
                    context: context,
                    referenceSummary: referenceSummary
                )
            }
            return true
        } catch {
            if isMissingRoute(error) {
                appendFeedbackSubmission(
                    kind: kind,
                    detail: cleanDetail,
                    context: context,
                    referenceSummary: referenceSummary
                )
                return true
            }
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func loadFeedbackSubmissions() async {
        let preferredService = feedbackService
        guard preferredService.hostLabel != nil else { return }
        do {
            let items = try await preferredService.feedbackSubmissions()
            await MainActor.run {
                feedbackSubmissions = items
                persistFeedbackSubmissions()
            }
        } catch {
            if isMissingRoute(error) {
                return
            }
            await MainActor.run {
                loadSource = .error(error.localizedDescription)
            }
        }
    }

    func submitPostFeedback(
        postID: UUID,
        kind: JidongFeedbackKind,
        detail: String,
        referenceSummary: String? = nil
    ) async -> Bool {
        let cleanDetail = detail.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanDetail.count >= 6 else { return false }

        let reason = "\(kind.title)：\(cleanDetail)"
        if isMockServiceActive {
            appendFeedbackSubmission(
                kind: kind,
                detail: cleanDetail,
                context: .post,
                referenceSummary: referenceSummary
            )
            return true
        }

        do {
            if post(for: postID)?.isHelpPost == true {
                try await service.reportHelpPost(postID, reason)
            } else {
                try await service.reportPost(postID, reason)
            }
            appendFeedbackSubmission(
                kind: kind,
                detail: cleanDetail,
                context: .post,
                referenceSummary: referenceSummary
            )
            return true
        } catch {
            if isMissingRoute(error) {
                appendFeedbackSubmission(
                    kind: kind,
                    detail: cleanDetail,
                    context: .post,
                    referenceSummary: referenceSummary
                )
                return true
            }
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func conversation(for userID: UUID) -> ContactConversation? {
        conversations[userID]
    }

    func contact(for userID: UUID) -> ContactSummary? {
        contacts.first(where: { $0.user.id == userID })
    }

    func effectiveContactSummary(for contact: ContactSummary) -> ContactSummary {
        conversations[contact.user.id]?.contact ??
        contacts.first(where: { $0.user.id == contact.user.id }) ??
        contact
    }

    func latestConversationMessage(for userID: UUID) -> DirectMessage? {
        conversations[userID]?.messages.last
    }

    func canLoadOlderMessages(userID: UUID) -> Bool {
        guard let conversation = conversations[userID] else { return false }
        return conversation.hasOlder && !conversationLoading.contains(userID)
    }

    func isLoadingOlderMessages(userID: UUID) -> Bool {
        conversationLoading.contains(userID)
    }

    func loadConversation(userID: UUID, loadOlder: Bool = false) async {
        guard !conversationLoading.contains(userID) else { return }
        conversationLoading.insert(userID)
        defer { conversationLoading.remove(userID) }

        do {
            let cursor = loadOlder ? conversations[userID]?.nextCursor ?? nil : nil
            let payload = try await service.conversation(userID, cursor, Self.conversationPageLimit)
            apply(conversation: payload, prependOlder: loadOlder, preserveExisting: !loadOlder)
        } catch {
            loadSource = .error(error.localizedDescription)
        }
    }

    func sendMessage(userID: UUID, content: String) async -> Bool {
        let cleanContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanContent.isEmpty else { return false }

        let localID = insertPendingMessage(userID: userID, content: cleanContent)
        do {
            let payload = try await service.sendMessage(userID, cleanContent)
            reconcileSentMessage(userID: userID, payload: payload, localMessageID: localID)
            return true
        } catch {
            markMessageFailed(userID: userID, localMessageID: localID)
            if isMembershipLimitError(error) {
                membershipPaywallPresented = true
            }
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func retryFailedMessage(userID: UUID, localMessageID: UUID) async -> Bool {
        guard let failedMessage = conversations[userID]?.messages.first(where: { $0.id == localMessageID && $0.localState == .failed }) else {
            return false
        }
        removeLocalMessage(userID: userID, messageID: localMessageID)
        return await sendMessage(userID: userID, content: failedMessage.content)
    }

    func markInteractionRead(_ interactionID: UUID) async {
        guard let index = interactions.firstIndex(where: { $0.id == interactionID }) else { return }
        guard interactions[index].isUnread else { return }

        do {
            try await service.markInteractionRead(interactionID)
            interactions[index] = readVersion(of: interactions[index])
        } catch {
            loadSource = .error(error.localizedDescription)
        }
    }

    func post(for id: UUID) -> Post? {
        allDiscoverPosts.first(where: { $0.id == id }) ??
        helpCenterPosts.first(where: { $0.id == id }) ??
        myHelpPostsData.first(where: { $0.id == id })
    }

    func submitDeleteAccountRequest(reason: String, contact: String) async -> Bool {
        let cleanReason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanContact = contact.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanReason.count >= 8 else { return false }

        let request = DeleteAccountRequestRecord(
            userID: effectiveCurrentUser.id,
            displayName: effectiveCurrentUser.displayName,
            reason: cleanReason,
            contact: cleanContact,
            requestedAt: .now,
            status: .pending,
            statusUpdatedAt: .now
        )
        deleteAccountRequests.insert(request, at: 0)
        persistDeleteAccountRequests()
        return true
    }

    func cancelDeleteAccountRequest(_ requestID: UUID) {
        guard let index = deleteAccountRequests.firstIndex(where: { $0.id == requestID }) else { return }
        guard deleteAccountRequests[index].status == .pending else { return }
        deleteAccountRequests[index] = deleteAccountRequests[index].updatingStatus(.cancelled)
        persistDeleteAccountRequests()
    }

    func purchaseMembership(_ tier: JidongMembershipTier) async -> JidongMembershipTier? {
        guard tier != .free else { return nil }

        let planCode = tier == .lifetime ? "vip_lifetime" : "vip_monthly"
        if isMockServiceActive {
            defaults.set(tier.rawValue, forKey: AppSession.membershipTierKey)
            membershipStatus = MembershipStatus(
                tier: tier.rawValue,
                status: "active",
                currentPlanCode: planCode,
                startedAt: .now,
                expiresAt: tier == .monthly ? Calendar.current.date(byAdding: .day, value: 30, to: .now) : nil,
                latestOrder: nil,
                plans: membershipStatus.plans
            )
            appendMembershipActivity(kind: .purchase, tier: tier)
            await refreshLoadedMembershipDirectories()
            return tier
        }

        do {
            let status = try await service.purchaseMembership(planCode, "ios_demo_iap")
            membershipStatus = status
            let resolvedTier = JidongMembershipTier(rawValue: status.tier) ?? tier
            defaults.set(resolvedTier.rawValue, forKey: AppSession.membershipTierKey)
            appendMembershipActivity(kind: .purchase, tier: resolvedTier)
            await refreshLoadedMembershipDirectories()
            return resolvedTier
        } catch {
            if isMissingRoute(error) {
                defaults.set(tier.rawValue, forKey: AppSession.membershipTierKey)
                appendMembershipActivity(kind: .purchase, tier: tier)
                await refreshLoadedMembershipDirectories()
                return tier
            }
            loadSource = .error(error.localizedDescription)
            return nil
        }
    }

    func restoreMembership() async -> JidongMembershipTier? {
        if isMockServiceActive {
            guard let tier = latestPurchasedMembershipTier, tier != .free else {
                return nil
            }
            defaults.set(tier.rawValue, forKey: AppSession.membershipTierKey)
            appendMembershipActivity(kind: .restore, tier: tier)
            await refreshLoadedMembershipDirectories()
            return tier
        }

        do {
            let status = try await service.restoreMembership()
            membershipStatus = status
            let tier = JidongMembershipTier(rawValue: status.tier) ?? .free
            guard tier != .free else { return nil }
            defaults.set(tier.rawValue, forKey: AppSession.membershipTierKey)
            appendMembershipActivity(kind: .restore, tier: tier)
            await refreshLoadedMembershipDirectories()
            return tier
        } catch {
            if isMissingRoute(error) {
                guard let tier = latestPurchasedMembershipTier, tier != .free else {
                    return nil
                }
                defaults.set(tier.rawValue, forKey: AppSession.membershipTierKey)
                appendMembershipActivity(kind: .restore, tier: tier)
                await refreshLoadedMembershipDirectories()
                return tier
            }
            loadSource = .error(error.localizedDescription)
            return nil
        }
    }

    func isHelpPostResolved(_ postID: UUID) -> Bool {
        myHelpPostsData.first(where: { $0.id == postID })?.isHelpResolved ??
        helpCenterPosts.first(where: { $0.id == postID })?.isHelpResolved ??
        false
    }

    func unreadHelpCommentCount(for postID: UUID) -> Int {
        guard let target = myHelpPostsData.first(where: { $0.id == postID }) ?? helpCenterPosts.first(where: { $0.id == postID && $0.isMine }) else {
            return 0
        }
        let seenCount = seenHelpCommentCounts[postID] ?? 0
        return max(target.commentCount - seenCount, 0)
    }

    func hasUnreadHelpComments(for postID: UUID) -> Bool {
        unreadHelpCommentCount(for: postID) > 0
    }

    func markHelpPostSeen(_ postID: UUID) {
        guard let target = myHelpPostsData.first(where: { $0.id == postID }) ?? helpCenterPosts.first(where: { $0.id == postID && $0.isMine }) else {
            return
        }
        let seenCount = seenHelpCommentCounts[postID] ?? 0
        guard target.commentCount > seenCount else { return }
        seenHelpCommentCounts[postID] = target.commentCount
        persistStoredIntMap(seenHelpCommentCounts, key: AppSession.seenHelpCommentCountsKey)
        objectWillChange.send()
    }

    func toggleHelpPostResolved(_ postID: UUID) {
        let nextStatus = isHelpPostResolved(postID) ? "open" : "resolved"
        Task {
            do {
                let updated = try await service.updateHelpPostStatus(postID, nextStatus)
                replace(post: updated)
            } catch {
                if isMissingRoute(error), let current = post(for: postID) {
                    replace(post: Post(
                        id: current.id,
                        author: current.author,
                        content: current.content,
                        emotion: current.emotion,
                        createdAt: current.createdAt,
                        likeCount: current.likeCount,
                        commentCount: current.commentCount,
                        isMine: current.isMine,
                        isLiked: current.isLiked,
                        isFollowingAuthor: current.isFollowingAuthor,
                        isMutualFollow: current.isMutualFollow,
                        city: current.city,
                        replies: current.replies,
                        channel: current.channel,
                        helpCategory: current.helpCategory,
                        helpStatus: nextStatus,
                        imageURL: current.imageURL,
                        appendix: current.appendix,
                        updatedAt: .now,
                        isHiddenByAuthor: current.isHiddenByAuthor
                    ))
                    return
                }
                loadSource = .error(error.localizedDescription)
            }
        }
    }

    func hideHelpPost(_ postID: UUID) {
        Task {
            do {
                let updated = try await service.updateHelpPostVisibility(postID, true)
                replace(post: updated)
            } catch {
                if isMissingRoute(error), let current = post(for: postID) {
                    replace(post: Post(
                        id: current.id,
                        author: current.author,
                        content: current.content,
                        emotion: current.emotion,
                        createdAt: current.createdAt,
                        likeCount: current.likeCount,
                        commentCount: current.commentCount,
                        isMine: current.isMine,
                        isLiked: current.isLiked,
                        isFollowingAuthor: current.isFollowingAuthor,
                        isMutualFollow: current.isMutualFollow,
                        city: current.city,
                        replies: current.replies,
                        channel: current.channel,
                        helpCategory: current.helpCategory,
                        helpStatus: current.helpStatus,
                        imageURL: current.imageURL,
                        appendix: current.appendix,
                        updatedAt: .now,
                        isHiddenByAuthor: true
                    ))
                    return
                }
                loadSource = .error(error.localizedDescription)
            }
        }
    }

    func restoreHiddenHelpPosts() {
        let hiddenPosts = myHelpPostsData.filter(\.isHiddenByAuthor)
        guard !hiddenPosts.isEmpty else { return }
        for post in hiddenPosts {
            Task {
                do {
                    let updated = try await service.updateHelpPostVisibility(post.id, false)
                    replace(post: updated)
                } catch {
                    if isMissingRoute(error) {
                        replace(post: Post(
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
                            channel: post.channel,
                            helpCategory: post.helpCategory,
                            helpStatus: post.helpStatus,
                            imageURL: post.imageURL,
                            appendix: post.appendix,
                            updatedAt: .now,
                            isHiddenByAuthor: false
                        ))
                        return
                    }
                    loadSource = .error(error.localizedDescription)
                }
            }
        }
    }

    func hideWhisperPost(_ postID: UUID) {
        hiddenWhisperPostIDs.insert(postID)
        persistStoredIDs(hiddenWhisperPostIDs, key: AppSession.hiddenWhisperPostIDsKey)
        objectWillChange.send()
    }

    func updateWhisperPost(_ postID: UUID, content: String) -> Bool {
        let cleanContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanContent.count >= 6, cleanContent.count <= 300 else { return false }
        guard let original = myPostsData.first(where: { $0.id == postID && !$0.isHelpPost }) else { return false }

        let updated = Post(
            id: original.id,
            author: original.author,
            content: cleanContent,
            emotion: original.emotion,
            createdAt: original.createdAt,
            likeCount: original.likeCount,
            commentCount: original.commentCount,
            isMine: original.isMine,
            isLiked: original.isLiked,
            isFollowingAuthor: original.isFollowingAuthor,
            isMutualFollow: original.isMutualFollow,
            city: original.city,
            replies: original.replies,
            channel: original.channel,
            helpCategory: original.helpCategory,
            helpStatus: original.helpStatus,
            imageURL: original.imageURL,
            appendix: original.appendix,
            updatedAt: .now,
            isHiddenByAuthor: original.isHiddenByAuthor
        )
        replace(post: updated)
        return true
    }

    func deleteWhisperPost(_ postID: UUID) {
        myPostsData.removeAll { $0.id == postID }
        for filter in discoverFeeds.keys {
            discoverFeeds[filter]?.removeAll { $0.id == postID }
        }
        hiddenWhisperPostIDs.remove(postID)
        persistStoredIDs(hiddenWhisperPostIDs, key: AppSession.hiddenWhisperPostIDsKey)
        syncRecommendedFeedMirror()
        profile = ProfileSummary(
            displayName: profile.displayName,
            avatarURL: profile.avatarURL,
            tagline: profile.tagline,
            city: profile.city,
            age: profile.age,
            gender: profile.gender,
            profileTags: profile.profileTags,
            joinedLabel: profile.joinedLabel,
            postCount: max(profile.postCount - 1, 0),
            followingCount: profile.followingCount,
            followerCount: profile.followerCount,
            contactCount: profile.contactCount
        )
    }

    func restoreHiddenWhisperPosts() {
        hiddenWhisperPostIDs.removeAll()
        defaults.removeObject(forKey: AppSession.hiddenWhisperPostIDsKey)
        objectWillChange.send()
    }

    func dismissReceivedNote(postID: UUID) {
        dismissedReceivedPostIDs.insert(postID)
        receivedNotes.removeAll { $0.post.id == postID }
        persistStoredIDs(dismissedReceivedPostIDs, key: AppSession.dismissedReceivedPostIDsKey)
    }

    func restoreDismissedReceivedNotes() {
        dismissedReceivedPostIDs.removeAll()
        defaults.removeObject(forKey: AppSession.dismissedReceivedPostIDsKey)
    }

    func dismissCloneReceivedNote(noteID: UUID) async {
        do {
            let snapshot = try await service.updateCloneReceivedVisibility(noteID, true)
            applyCloneReceivedInboxSnapshot(snapshot)
        } catch {
            if isMissingRoute(error) {
                dismissedCloneReceivedNoteIDs.insert(noteID)
                cloneReceivedNotes.removeAll { $0.noteID == noteID }
                cloneReceivedHiddenCount = dismissedCloneReceivedNoteIDs.count
                persistStoredIDs(dismissedCloneReceivedNoteIDs, key: AppSession.dismissedCloneReceivedNoteIDsKey)
                return
            }
            loadSource = .error(error.localizedDescription)
        }
    }

    func restoreDismissedCloneReceivedNotes() async {
        do {
            let snapshot = try await service.restoreHiddenCloneReceivedNotes()
            applyCloneReceivedInboxSnapshot(snapshot)
        } catch {
            if isMissingRoute(error) {
                dismissedCloneReceivedNoteIDs.removeAll()
                cloneReceivedHiddenCount = 0
                defaults.removeObject(forKey: AppSession.dismissedCloneReceivedNoteIDsKey)
                return
            }
            loadSource = .error(error.localizedDescription)
        }
    }

    var dismissedCloneReceivedCount: Int {
        cloneReceivedHiddenCount
    }

    var unreadCloneReplyThreadCount: Int {
        cloneReceivedNotes.filter { hasUnreadCloneReply(for: $0.noteID) }.count
    }

    var unreadCloneReplyTotalCount: Int {
        cloneReceivedNotes.reduce(into: 0) { partialResult, entry in
            partialResult += unreadCloneReplyCount(for: entry.noteID)
        }
    }

    func unreadCloneReplyCount(for noteID: UUID) -> Int {
        guard let entry = cloneReceivedNotes.first(where: { $0.noteID == noteID }) else { return 0 }
        let seenCount = seenCloneReplyCounts[noteID] ?? 0
        return max(entry.commentCount - seenCount, 0)
    }

    func hasUnreadCloneReply(for noteID: UUID) -> Bool {
        unreadCloneReplyCount(for: noteID) > 0
    }

    func markCloneReceivedNoteSeen(noteID: UUID) {
        guard let entry = cloneReceivedNotes.first(where: { $0.noteID == noteID }) else { return }
        let seenCount = seenCloneReplyCounts[noteID] ?? 0
        guard entry.commentCount > seenCount else { return }
        seenCloneReplyCounts[noteID] = entry.commentCount
        persistStoredIntMap(seenCloneReplyCounts, key: AppSession.seenCloneReplyCountsKey)
        objectWillChange.send()
    }

    func updateProfile(
        avatarSymbol: String,
        avatarURL: String?,
        displayName: String,
        tagline: String,
        city: String,
        age: Int,
        gender: String,
        profileTags: [String]
    ) async -> Bool {
        let cleanAvatarSymbol = avatarSymbol.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanAvatarURL = avatarURL?.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDisplayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTagline = tagline.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCity = city.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTags = profileTags.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }

        guard !cleanAvatarSymbol.isEmpty, !cleanDisplayName.isEmpty, !cleanTagline.isEmpty, !cleanCity.isEmpty, age >= 18, age <= 60 else { return false }

        if isMockServiceActive {
            applyLocalProfileUpdate(
                avatarSymbol: cleanAvatarSymbol,
                avatarURL: cleanAvatarURL,
                displayName: cleanDisplayName,
                tagline: cleanTagline,
                city: cleanCity,
                age: age,
                gender: gender,
                profileTags: cleanTags
            )
            persistProfileDraft()
            if isProfileReadyForDiscover {
                completeProfileOnboarding()
            }
            return true
        }

        do {
            let response = try await service.updateProfile(cleanAvatarSymbol, cleanAvatarURL, cleanDisplayName, cleanTagline, cleanCity, age, gender, cleanTags)
            currentUser = response.me
            profile = response.profile
            discoverFeeds = discoverFeeds.mapValues { $0.map(updateOwnedPost) }
            syncRecommendedFeedMirror()
            myPostsData = myPostsData.map(updateOwnedPost)
            conversations = conversations.mapValues(updateOwnedConversation)
            defaults.removeObject(forKey: AppSession.profileDraftKey)
            if response.profileCompleted {
                completeProfileOnboarding()
            }
            return true
        } catch {
            if isMissingRoute(error) {
                applyLocalProfileUpdate(
                    avatarSymbol: cleanAvatarSymbol,
                    avatarURL: cleanAvatarURL,
                    displayName: cleanDisplayName,
                    tagline: cleanTagline,
                    city: cleanCity,
                    age: age,
                    gender: gender,
                    profileTags: cleanTags
                )
                persistProfileDraft()
                if isProfileReadyForDiscover {
                    completeProfileOnboarding()
                }
                return true
            }
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func uploadProfileAvatar(data: Data, mimeType: String, filename: String) async -> Result<String, Error> {
        do {
            let avatarURL = try await service.uploadProfileAvatar(data, mimeType, filename)
            return .success(avatarURL)
        } catch {
            return .failure(error)
        }
    }

    func syncLocationContext(
        city: String,
        latitude: Double?,
        longitude: Double?,
        accuracyMeters: Int?,
        permission: String
    ) async -> Bool {
        await syncClientContext(
            locationPermission: permission,
            citySnapshot: city,
            latitude: latitude,
            longitude: longitude,
            locationAccuracyMeters: accuracyMeters
        )
    }

    func syncClientContext(
        locationPermission: String? = nil,
        notificationPermission: String? = nil,
        photoPermission: String? = nil,
        cameraPermission: String? = nil,
        citySnapshot: String? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil,
        locationAccuracyMeters: Int? = nil,
        pushToken: String? = nil
    ) async -> Bool {
        let payload = ClientContextUpdateRequestPayload(
            deviceId: AppSession.deviceID,
            platform: "ios",
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
            locationPermission: locationPermission ?? clientContext.locationPermission,
            notificationPermission: notificationPermission ?? clientContext.notificationPermission,
            photoPermission: photoPermission ?? clientContext.photoPermission,
            cameraPermission: cameraPermission ?? clientContext.cameraPermission,
            latitude: latitude ?? clientContext.latitude,
            longitude: longitude ?? clientContext.longitude,
            locationAccuracyMeters: locationAccuracyMeters ?? clientContext.locationAccuracyMeters,
            citySnapshot: citySnapshot ?? clientContext.citySnapshot ?? effectiveCurrentUser.city,
            pushToken: pushToken ?? clientContext.pushToken
        )

        if isMockServiceActive {
            clientContext = ClientContext(
                deviceID: payload.deviceId,
                platform: payload.platform,
                appVersion: payload.appVersion,
                locationPermission: payload.locationPermission,
                notificationPermission: payload.notificationPermission,
                photoPermission: payload.photoPermission,
                cameraPermission: payload.cameraPermission,
                latitude: payload.latitude,
                longitude: payload.longitude,
                locationAccuracyMeters: payload.locationAccuracyMeters,
                citySnapshot: payload.citySnapshot,
                pushToken: payload.pushToken,
                lastLocatedAt: (payload.latitude != nil && payload.longitude != nil) ? .now : clientContext.lastLocatedAt
            )
            refreshPushRegistrationStateFromClientContext()
            refreshPhotoPermissionStateFromClientContext()
            persistClientContext()
            return true
        }

        do {
            clientContext = try await service.updateClientContext(payload)
            refreshPushRegistrationStateFromClientContext()
            refreshPhotoPermissionStateFromClientContext()
            persistClientContext()
            return true
        } catch {
            if isMissingRoute(error) {
                clientContext = ClientContext(
                    deviceID: payload.deviceId,
                    platform: payload.platform,
                    appVersion: payload.appVersion,
                    locationPermission: payload.locationPermission,
                    notificationPermission: payload.notificationPermission,
                    photoPermission: payload.photoPermission,
                    cameraPermission: payload.cameraPermission,
                    latitude: payload.latitude,
                    longitude: payload.longitude,
                    locationAccuracyMeters: payload.locationAccuracyMeters,
                    citySnapshot: payload.citySnapshot,
                    pushToken: payload.pushToken,
                    lastLocatedAt: (payload.latitude != nil && payload.longitude != nil) ? .now : clientContext.lastLocatedAt
                )
                refreshPushRegistrationStateFromClientContext()
                refreshPhotoPermissionStateFromClientContext()
                persistClientContext()
                return true
            }
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    func contactDisplayName(_ contact: ContactSummary) -> String {
        if let serverDisplayName = contact.displayName?.trimmingCharacters(in: .whitespacesAndNewlines),
           !serverDisplayName.isEmpty {
            return serverDisplayName
        }
        return displayName(for: contact.user)
    }

    func displayName(for user: UserSummary) -> String {
        let nickname = contactNicknames[user.id]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return nickname.isEmpty ? user.displayName : nickname
    }

    func contactNickname(for userID: UUID) -> String {
        if let serverNickname = contacts.first(where: { $0.user.id == userID })?.nickname?.trimmingCharacters(in: .whitespacesAndNewlines),
           !serverNickname.isEmpty {
            return serverNickname
        }
        return contactNicknames[userID] ?? ""
    }

    func updateContactNickname(userID: UUID, nickname: String) async -> Bool {
        let cleanNickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)

        if isMockServiceActive {
            if cleanNickname.isEmpty {
                contactNicknames.removeValue(forKey: userID)
            } else {
                contactNicknames[userID] = cleanNickname
            }
            persistContactNicknames()
            return true
        }

        do {
            let contact = try await service.updateContactNickname(userID, cleanNickname)
            applyServerContactNickname(contact)
            return true
        } catch {
            if isMissingRoute(error) {
                if cleanNickname.isEmpty {
                    contactNicknames.removeValue(forKey: userID)
                } else {
                    contactNicknames[userID] = cleanNickname
                }
                persistContactNicknames()
                return true
            }
            loadSource = .error(error.localizedDescription)
            return false
        }
    }

    private func apply(_ payload: BootstrapPayload) {
        currentUser = payload.me
        myPostsData = payload.myPosts
        interactions = payload.interactions
        contacts = applyContactStateOverrides(to: payload.contacts)
        profile = payload.profile
        discoverFeeds[.recommended] = payload.posts
        discoverCursors[.recommended] = nil
        discoverHasMore[.recommended] = false
        syncRecommendedFeedMirror()
        synchronizeContactNicknames(from: payload.contacts)
        if isMockServiceActive {
            applyStoredProfileDraftIfNeeded()
        } else {
            defaults.removeObject(forKey: AppSession.profileDraftKey)
        }
    }

    private func replace(post: Post) {
        for filter in discoverFeeds.keys {
            guard let index = discoverFeeds[filter]?.firstIndex(where: { $0.id == post.id }) else { continue }
            discoverFeeds[filter]?[index] = post
        }
        if let index = helpCenterPosts.firstIndex(where: { $0.id == post.id }) {
            helpCenterPosts[index] = post
        }
        if let index = myHelpPostsData.firstIndex(where: { $0.id == post.id }) {
            myHelpPostsData[index] = post
        }
        if let index = receivedNotes.firstIndex(where: { $0.post.id == post.id }) {
            receivedNotes[index] = ReceivedNoteEntry(
                id: receivedNotes[index].id,
                post: post,
                receivedAt: receivedNotes[index].receivedAt
            )
        }
        syncRecommendedFeedMirror()
        if let myIndex = myPostsData.firstIndex(where: { $0.id == post.id }) {
            myPostsData[myIndex] = post
        }
    }

    private func apply(conversation payload: ContactConversation, prependOlder: Bool = false, preserveExisting: Bool = false) {
        let mergedMessages: [DirectMessage]
        if prependOlder, let existing = conversations[payload.contact.user.id] {
            mergedMessages = mergeMessages(payload.messages + existing.messages)
        } else if preserveExisting, let existing = conversations[payload.contact.user.id] {
            mergedMessages = mergeMessages(existing.messages + payload.messages)
        } else {
            mergedMessages = mergeMessages(payload.messages)
        }

        let nextCursor: String?
        let hasOlder: Bool
        if preserveExisting, let existing = conversations[payload.contact.user.id] {
            nextCursor = existing.nextCursor ?? payload.nextCursor
            hasOlder = existing.hasOlder || payload.hasOlder
        } else {
            nextCursor = payload.nextCursor
            hasOlder = payload.hasOlder
        }

        let resolvedContact = rebuiltContactSummary(
            from: payload.contact,
            messages: mergedMessages,
            unreadMessageCount: prependOlder ? payload.contact.unreadMessageCount : 0
        )

        let conversation = ContactConversation(
            contact: resolvedContact,
            messages: mergedMessages,
            nextCursor: nextCursor,
            hasOlder: hasOlder,
            newlyReadCount: prependOlder ? (conversations[payload.contact.user.id]?.newlyReadCount ?? payload.newlyReadCount) : payload.newlyReadCount
        )

        conversations[payload.contact.user.id] = conversation
        upsertContact(resolvedContact, moveToTop: !prependOlder)
        synchronizeContactNicknames(from: [resolvedContact])

        for index in interactions.indices where
            interactions[index].kind == .chat &&
            interactions[index].relatedUserID == payload.contact.user.id &&
            interactions[index].isUnread
        {
            interactions[index] = readVersion(of: interactions[index])
        }
    }

    private func mergeMessages(_ messages: [DirectMessage]) -> [DirectMessage] {
        var byID: [UUID: DirectMessage] = [:]
        for message in messages {
            byID[message.id] = message
        }
        return byID.values.sorted {
            if $0.createdAt == $1.createdAt {
                return $0.id.uuidString < $1.id.uuidString
            }
            return $0.createdAt < $1.createdAt
        }
    }

    private func insertPendingMessage(userID: UUID, content: String) -> UUID {
        let localID = UUID()
        guard let contact = conversations[userID]?.contact ?? contact(for: userID) else {
            return localID
        }

        let pending = DirectMessage(
            id: localID,
            sender: currentUser,
            content: content,
            createdAt: .now,
            isMine: true,
            localState: .sending
        )

        let existing = conversations[userID]
        let updatedMessages = mergeMessages((existing?.messages ?? []) + [pending])
        let updatedContact = rebuiltContactSummary(
            from: contact,
            messages: updatedMessages,
            unreadMessageCount: 0
        )
        conversations[userID] = ContactConversation(
            contact: updatedContact,
            messages: updatedMessages,
            nextCursor: existing?.nextCursor,
            hasOlder: existing?.hasOlder ?? false
        )
        upsertContact(updatedContact, moveToTop: true)
        return localID
    }

    private func markMessageFailed(userID: UUID, localMessageID: UUID) {
        guard let conversation = conversations[userID],
              let index = conversation.messages.firstIndex(where: { $0.id == localMessageID }) else {
            return
        }

        var failed = conversation.messages[index]
        failed.localState = .failed
        var updatedMessages = conversation.messages
        updatedMessages[index] = failed
        let updatedContact = rebuiltContactSummary(
            from: conversation.contact,
            messages: updatedMessages,
            unreadMessageCount: conversation.contact.unreadMessageCount
        )
        conversations[userID] = ContactConversation(
            contact: updatedContact,
            messages: updatedMessages,
            nextCursor: conversation.nextCursor,
            hasOlder: conversation.hasOlder
        )
        upsertContact(updatedContact, moveToTop: true)
    }

    private func reconcileSentMessage(userID: UUID, payload: ContactConversation, localMessageID: UUID) {
        let serverMessage = payload.messages.last
        let existing = conversations[userID]

        var baseMessages = (existing?.messages ?? []).filter { $0.id != localMessageID }
        if let serverMessage {
            baseMessages.append(serverMessage)
        }

        let nextCursor = existing?.nextCursor ?? payload.nextCursor
        let hasOlder = existing?.hasOlder ?? payload.hasOlder
        let updatedMessages = mergeMessages(baseMessages)
        let updatedContact = rebuiltContactSummary(
            from: payload.contact,
            messages: updatedMessages,
            unreadMessageCount: 0
        )

        conversations[userID] = ContactConversation(
            contact: updatedContact,
            messages: updatedMessages,
            nextCursor: nextCursor,
            hasOlder: hasOlder
        )
        upsertContact(updatedContact, moveToTop: true)
        synchronizeContactNicknames(from: [updatedContact])
    }

    private func removeLocalMessage(userID: UUID, messageID: UUID) {
        guard let conversation = conversations[userID] else { return }
        let updatedMessages = conversation.messages.filter { $0.id != messageID }
        let updatedContact = rebuiltContactSummary(
            from: conversation.contact,
            messages: updatedMessages,
            unreadMessageCount: conversation.contact.unreadMessageCount
        )
        conversations[userID] = ContactConversation(
            contact: updatedContact,
            messages: updatedMessages,
            nextCursor: conversation.nextCursor,
            hasOlder: conversation.hasOlder
        )
        upsertContact(updatedContact, moveToTop: true)
    }

    private func rebuiltContactSummary(
        from contact: ContactSummary,
        messages: [DirectMessage],
        unreadMessageCount: Int? = nil
    ) -> ContactSummary {
        let latestPreview = messages.last?.content.trimmingCharacters(in: .whitespacesAndNewlines)
        return ContactSummary(
            id: contact.id,
            user: contact.user,
            displayName: contact.displayName,
            rawDisplayName: contact.rawDisplayName,
            nickname: contact.nickname,
            matchedAtLabel: contact.matchedAtLabel,
            latestNote: latestPreview?.isEmpty == false ? latestPreview! : contact.latestNote,
            sharedTopic: contact.sharedTopic,
            unreadMessageCount: unreadMessageCount ?? contact.unreadMessageCount
        )
    }

    private func upsertContact(_ contact: ContactSummary, moveToTop: Bool) {
        contactStateOverrides[contact.user.id] = contact
        persistContactStateOverrides()
        if let index = contacts.firstIndex(where: { $0.user.id == contact.user.id }) {
            contacts[index] = contact
            if moveToTop, index != 0 {
                let updated = contacts.remove(at: index)
                contacts.insert(updated, at: 0)
            }
        } else if moveToTop {
            contacts.insert(contact, at: 0)
        } else {
            contacts.append(contact)
        }
    }

    private func applyContactStateOverrides(to contacts: [ContactSummary]) -> [ContactSummary] {
        contacts.map { contactStateOverrides[$0.user.id] ?? $0 }
    }

    private func readVersion(of item: InteractionMessage) -> InteractionMessage {
        InteractionMessage(
            id: item.id,
            kind: item.kind,
            title: item.title,
            detail: item.detail,
            createdAt: item.createdAt,
            isUnread: false,
            relatedPostID: item.relatedPostID,
            relatedUserID: item.relatedUserID
        )
    }

    private func sanitizePhone(_ value: String) -> String {
        value.filter(\.isNumber)
    }

    private var isProfileReadyForDiscover: Bool {
        let displayName = effectiveProfile.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let tagline = effectiveProfile.tagline.trimmingCharacters(in: .whitespacesAndNewlines)
        let city = effectiveProfile.city.trimmingCharacters(in: .whitespacesAndNewlines)
        let gender = effectiveProfile.gender.trimmingCharacters(in: .whitespacesAndNewlines)
        let age = effectiveProfile.age ?? effectiveCurrentUser.age ?? 0

        return !onboardingDraftAvatarSymbol.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !displayName.isEmpty &&
            !tagline.isEmpty &&
            !city.isEmpty &&
            !gender.isEmpty &&
            age >= 18
    }

    private func mapNotificationAuthorizationStatus(_ status: UNAuthorizationStatus) -> NotificationPermissionState {
        switch status {
        case .authorized:
            return .granted
        case .provisional, .ephemeral:
            return .provisional
        case .denied:
            return .denied
        case .notDetermined:
            return .unknown
        @unknown default:
            return .unknown
        }
    }

    private func mapPhotoAuthorizationStatus(_ status: PHAuthorizationStatus) -> PhotoLibraryPermissionState {
        switch status {
        case .authorized:
            return .granted
        case .limited:
            return .limited
        case .denied, .restricted:
            return .denied
        case .notDetermined:
            return .unknown
        @unknown default:
            return .unknown
        }
    }

    private func isUnauthorized(_ error: Error) -> Bool {
        let nsError = error as NSError
        return nsError.code == 401
    }

    private func isMissingRoute(_ error: Error) -> Bool {
        error.localizedDescription.localizedCaseInsensitiveContains("No static resource")
    }

    private func isMembershipLimitError(_ error: Error) -> Bool {
        let nsError = error as NSError
        guard nsError.code == 403 else { return false }
        let message = error.localizedDescription
        return message.localizedCaseInsensitiveContains("开通会员") ||
            message.localizedCaseInsensitiveContains("无限领取") ||
            message.localizedCaseInsensitiveContains("无限发布") ||
            message.localizedCaseInsensitiveContains("无限畅聊")
    }

    private func isCloneProfileInactiveError(_ error: Error) -> Bool {
        let nsError = error as NSError
        guard nsError.code == 409 || nsError.code == 422 else { return false }
        return error.localizedDescription.localizedCaseInsensitiveContains("分身资料")
    }

    private func refreshLoadedMembershipDirectories() async {
        let loadedChannels = Array(membershipChannelDirectories.keys)
        for channel in loadedChannels {
            await ensureMembershipDirectoryLoaded(channel)
        }
    }

    private func loadMockExperience(reason: String) async {
        service = mockService
        isMockServiceActive = true
        needsAuth = false

        do {
            let payload = try await service.bootstrap()
            apply(payload)
            loadSource = .demo(reason)
        } catch {
            loadSource = .error(error.localizedDescription)
        }
    }

    private var feedbackService: TreeHoleService {
        if AppSession.authToken?.isEmpty == false, liveService.hostLabel != nil {
            return liveService
        }
        return service
    }

    private func activateLiveServiceForAuth() {
        service = liveService
        isMockServiceActive = false
    }

    private var allDiscoverPosts: [Post] {
        var resolved: [Post] = []
        var seen = Set<UUID>()

        for filter in DiscoverFilter.allCases {
            for post in discoverFeeds[filter] ?? [] where seen.insert(post.id).inserted {
                resolved.append(post)
            }
        }
        return resolved
    }

    private func fallbackMembershipUsers(for channel: JidongMemberChannel) -> [UserSummary] {
        let currentUser = effectiveCurrentUser
        let source = followingUsers + followerUsers + contacts.map(\.user) + discoverPosts(for: .recommended).map(\.author)
        let fallbackSource = source.isEmpty ? (MockSeed.followingUsers + MockSeed.followerUsers) : source
        var seen = Set<UUID>()
        let users = fallbackSource
            .filter { $0.id != currentUser.id }
            .filter { seen.insert($0.id).inserted }

        switch channel {
        case .online:
            return users
        case .nearby:
            return users.filter { $0.city == currentUser.city || ($0.city == "深圳市" && currentUser.city.isEmpty) }
        case .recommended:
            return users.enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element)
        case .superRecommended:
            return users.enumerated().filter { !$0.offset.isMultiple(of: 2) }.map(\.element)
        }
    }

    private func fallbackMembershipDirectory(for channel: JidongMemberChannel) -> MembershipChannelDirectory {
        let tier = currentMembershipTier.rawValue
        let locked = !currentMembershipTier.unlockedTabs.contains(channel)
        let items = Array(fallbackMembershipUsers(for: channel).prefix(locked ? 6 : 24))
        let unlockHint: String
        switch channel {
        case .online:
            unlockHint = "在线频道默认开放，适合先从实时在线的对象开始破冰。"
        case .nearby:
            unlockHint = locked ? "附近频道需要会员解锁，演示模式先展示部分同城预览。" : "你已解锁附近频道，可继续查看完整同城用户列表。"
        case .recommended:
            unlockHint = locked ? "推荐频道需要会员解锁，演示模式先展示部分高匹配预览。" : "你已解锁推荐频道，可继续查看完整推荐池。"
        case .superRecommended:
            unlockHint = locked ? "超级推荐仅对终身 VIP 开放，演示模式先展示部分预览。" : "你已进入超级推荐池，可继续查看完整高质量匹配列表。"
        }
        return MembershipChannelDirectory(
            channel: channel.serverValue,
            tier: tier,
            locked: locked,
            unlockHint: unlockHint,
            items: items
        )
    }

    private var shouldFallbackToMockExperience: Bool {
        !isMockServiceActive &&
        posts.isEmpty &&
        discoverFeeds.values.allSatisfy(\.isEmpty) &&
        contacts.isEmpty &&
        interactions.isEmpty
    }

    private func deduplicatedUsers(from users: [UserSummary]) -> [UserSummary] {
        var seen = Set<UUID>()
        return users.filter { user in
            guard user.id != currentUser.id else { return false }
            return seen.insert(user.id).inserted
        }
    }

    private func fetchDiscoverFeed(filter: DiscoverFilter, cursor: String?) async throws -> FeedPage {
        switch filter {
        case .recommended:
            return try await service.feedRecommended(cursor, Self.discoverPageLimit)
        case .newest:
            return try await service.feedLatest(cursor, Self.discoverPageLimit)
        case .nearby:
            return try await service.feedNearby(currentUser.city, cursor, Self.discoverPageLimit)
        }
    }

    private func fallbackDiscoverFeedPage(filter: DiscoverFilter, cursor: String?) -> FeedPage {
        let sourcePosts = (discoverFeeds[.recommended] ?? posts)
        let sortedPosts: [Post]
        switch filter {
        case .recommended:
            sortedPosts = sourcePosts.sorted {
                let leftScore = $0.likeCount + $0.commentCount
                let rightScore = $1.likeCount + $1.commentCount
                if leftScore == rightScore {
                    return $0.createdAt > $1.createdAt
                }
                return leftScore > rightScore
            }
        case .newest:
            sortedPosts = sourcePosts.sorted { $0.createdAt > $1.createdAt }
        case .nearby:
            sortedPosts = sourcePosts
                .filter { !$0.city.isEmpty && $0.city == currentUser.city }
                .sorted { $0.createdAt > $1.createdAt }
        }

        let offset = Int(cursor ?? "") ?? 0
        let pageItems = Array(sortedPosts.dropFirst(offset).prefix(Self.discoverPageLimit))
        let nextOffset = offset + pageItems.count
        let hasMore = nextOffset < sortedPosts.count
        return FeedPage(items: pageItems, nextCursor: hasMore ? "\(nextOffset)" : nil, hasMore: hasMore)
    }

    private func syncRecommendedFeedMirror() {
        posts = discoverFeeds[.recommended] ?? []
    }

    private func applyCreatedPost(_ post: Post) {
        insertPublishedPost(post)
        myPostsData.insert(post, at: 0)
        profile = ProfileSummary(
            displayName: profile.displayName,
            tagline: profile.tagline,
            city: profile.city,
            joinedLabel: profile.joinedLabel,
            postCount: profile.postCount + 1,
            followingCount: profile.followingCount,
            followerCount: profile.followerCount,
            contactCount: profile.contactCount
        )
    }

    private func upsertHelpPost(_ post: Post, intoFeed: Bool) {
        if let index = myHelpPostsData.firstIndex(where: { $0.id == post.id }) {
            myHelpPostsData[index] = post
        } else {
            myHelpPostsData.insert(post, at: 0)
        }

        if intoFeed {
            if let index = helpCenterPosts.firstIndex(where: { $0.id == post.id }) {
                helpCenterPosts[index] = post
            } else if !post.isHiddenByAuthor {
                helpCenterPosts.insert(post, at: 0)
            }
        }

        if let index = myPostsData.firstIndex(where: { $0.id == post.id }) {
            myPostsData[index] = post
        } else {
            myPostsData.insert(post, at: 0)
        }
    }

    func refreshHelpCenter(category: JidongHelpCategory = .all) async {
        do {
            let page = try await service.helpPosts(
                category == .all ? nil : category.rawValue,
                nil,
                false,
                false,
                nil,
                Self.discoverPageLimit
            )
            helpCenterPosts = page.items
        } catch {
            if isMissingRoute(error) {
                helpCenterPosts = discoverPosts(for: .recommended)
                return
            }
            loadSource = .error(error.localizedDescription)
        }
    }

    func refreshMyHelpPosts() async {
        do {
            let page = try await service.helpPosts(nil, nil, true, true, nil, 60)
            myHelpPostsData = page.items.sorted { $0.createdAt > $1.createdAt }
        } catch {
            if isMissingRoute(error) {
                myHelpPostsData = myPostsData.filter(\.isHelpPost).sorted { $0.createdAt > $1.createdAt }
                return
            }
            loadSource = .error(error.localizedDescription)
        }
    }

    private func insertPublishedPost(_ post: Post) {
        for filter in DiscoverFilter.allCases {
            switch filter {
            case .recommended, .newest:
                discoverFeeds[filter, default: []].insert(post, at: 0)
            case .nearby:
                if post.city == currentUser.city {
                    discoverFeeds[filter, default: []].insert(post, at: 0)
                }
            }
        }
        syncRecommendedFeedMirror()
    }

    private func insertReceivedNoteIfNeeded(_ receivedPost: Post) {
        guard post(for: receivedPost.id) == nil else { return }
        discoverFeeds[.recommended, default: []].insert(receivedPost, at: 0)
        if discoverFeeds[.newest] != nil {
            discoverFeeds[.newest, default: []].insert(receivedPost, at: 0)
        }
        if receivedPost.city == currentUser.city, discoverFeeds[.nearby] != nil {
            discoverFeeds[.nearby, default: []].insert(receivedPost, at: 0)
        }
        syncRecommendedFeedMirror()
    }

    private func isReceivedPostAlreadySeen(_ postID: UUID) -> Bool {
        dismissedReceivedPostIDs.contains(postID) || receivedNotes.contains(where: { $0.post.id == postID })
    }

    private func nextAvailableReceivedNote(preferredCity: String?, excluding excludedPostID: UUID? = nil) -> Post? {
        let normalizedPreferredCity = preferredCity?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let seenPostIDs = Set(receivedNotes.map(\.post.id)).union(dismissedReceivedPostIDs)

        func firstUnseen(in posts: [Post]) -> Post? {
            posts.first { post in
                !post.isMine &&
                post.id != excludedPostID &&
                !seenPostIDs.contains(post.id)
            }
        }

        if let normalizedPreferredCity, !normalizedPreferredCity.isEmpty {
            let nearbyCandidates = allDiscoverPosts.filter { $0.city == normalizedPreferredCity }
            if let nearby = firstUnseen(in: nearbyCandidates) {
                return nearby
            }
        }

        if let recommended = firstUnseen(in: discoverPosts(for: .recommended)) {
            return recommended
        }

        if let latest = firstUnseen(in: discoverPosts(for: .newest)) {
            return latest
        }

        return firstUnseen(in: allDiscoverPosts)
    }

    private func insertReceivedNoteEntry(post: Post, receivedAt: Date = .now) {
        guard !dismissedReceivedPostIDs.contains(post.id) else { return }
        if let index = receivedNotes.firstIndex(where: { $0.post.id == post.id }) {
            receivedNotes[index] = ReceivedNoteEntry(
                id: receivedNotes[index].id,
                post: post,
                receivedAt: receivedNotes[index].receivedAt
            )
        } else {
            receivedNotes.insert(
                ReceivedNoteEntry(id: UUID(), post: post, receivedAt: receivedAt),
                at: 0
            )
        }
        receivedNotes.sort { $0.receivedAt > $1.receivedAt }
    }

    private func insertCloneReceivedNoteEntry(_ entry: ReceivedCloneNoteEntry) {
        let normalized = normalizedCloneReceivedEntry(entry)
        guard !dismissedCloneReceivedNoteIDs.contains(normalized.noteID) else { return }
        if let index = cloneReceivedNotes.firstIndex(where: { $0.noteID == normalized.noteID }) {
            cloneReceivedNotes[index] = normalized
        } else {
            cloneReceivedNotes.insert(normalized, at: 0)
        }
        cloneReceivedNotes.sort { $0.receivedAt > $1.receivedAt }
    }

    private func applyCloneReceivedInboxSnapshot(_ snapshot: CloneReceivedInboxSnapshot) {
        dismissedCloneReceivedNoteIDs.removeAll()
        defaults.removeObject(forKey: AppSession.dismissedCloneReceivedNoteIDsKey)
        cloneReceivedNotes = snapshot.items.map(normalizedCloneReceivedEntry)
        cloneReceivedHiddenCount = snapshot.hiddenCount
    }

    private func normalizedCloneReceivedEntry(_ entry: ReceivedCloneNoteEntry) -> ReceivedCloneNoteEntry {
        ReceivedCloneNoteEntry(
            id: entry.id,
            noteID: entry.noteID,
            author: entry.author,
            content: entry.content,
            noteCreatedAt: entry.noteCreatedAt,
            receivedAt: entry.receivedAt,
            commentCount: entry.commentCount,
            replies: entry.replies,
            viewerHasCommented: entry.viewerHasCommented || repliedCloneReceivedNoteIDs.contains(entry.noteID)
        )
    }

    private func appendLocalCloneReply(noteID: UUID, content: String) {
        guard !dismissedCloneReceivedNoteIDs.contains(noteID) else { return }
        guard let index = cloneReceivedNotes.firstIndex(where: { $0.noteID == noteID }) else { return }
        repliedCloneReceivedNoteIDs.insert(noteID)
        persistStoredIDs(repliedCloneReceivedNoteIDs, key: AppSession.repliedCloneReceivedNoteIDsKey)
        let speakerName = cloneProfile.nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? effectiveCurrentUser.displayName
            : cloneProfile.nickname
        let current = cloneReceivedNotes[index]
        cloneReceivedNotes[index] = ReceivedCloneNoteEntry(
            id: current.id,
            noteID: current.noteID,
            author: current.author,
            content: current.content,
            noteCreatedAt: current.noteCreatedAt,
            receivedAt: current.receivedAt,
            commentCount: current.commentCount + 1,
            replies: [ReplySnippet(authorName: speakerName, content: content, createdAt: .now)] + current.replies,
            viewerHasCommented: true
        )
        seenCloneReplyCounts[noteID] = current.commentCount + 1
        persistStoredIntMap(seenCloneReplyCounts, key: AppSession.seenCloneReplyCountsKey)
    }

    private func fallbackReceivedNote() -> Post? {
        nextAvailableReceivedNote(preferredCity: currentUser.city)
    }

    private func receivedPoolExhaustedMessage(preferredCity: String?) -> String {
        let normalizedPreferredCity = preferredCity?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let visibleNotes = allDiscoverPosts.filter { !$0.isMine && !dismissedReceivedPostIDs.contains($0.id) }
        let seenPostIDs = Set(receivedNotes.map(\.post.id)).union(dismissedReceivedPostIDs)

        if visibleNotes.isEmpty {
            return "暂时还没有可领取的悄悄话。"
        }

        if let normalizedPreferredCity, !normalizedPreferredCity.isEmpty {
            let nearbyNotes = visibleNotes.filter { $0.city == normalizedPreferredCity }
            if !nearbyNotes.isEmpty && nearbyNotes.allSatisfy({ seenPostIDs.contains($0.id) }) {
                if visibleNotes.allSatisfy({ seenPostIDs.contains($0.id) }) {
                    return "你已经领完当前可分发的悄悄话了，晚点再来看看。"
                }
                return "同城暂时没有新的悄悄话了，稍后再来看看。"
            }
        }

        if visibleNotes.allSatisfy({ seenPostIDs.contains($0.id) }) {
            return "你已经领完当前可分发的悄悄话了，晚点再来看看。"
        }

        return "暂时还没有可领取的悄悄话。"
    }

    private func fallbackReceivedCloneNote() -> ReceivedCloneNoteEntry? {
        let source = followingUsers + followerUsers + contacts.map(\.user) + discoverPosts(for: .recommended).map(\.author)
        let fallbackSource = source.isEmpty ? (MockSeed.followingUsers + MockSeed.followerUsers) : source
        guard let author = fallbackSource.first(where: { $0.id != effectiveCurrentUser.id }) else {
            return nil
        }
        let content = [
            "这会儿不太想在公开广场发，只想找个更安静的人说说。",
            "主账号里有点放不开，分身这边反而更敢讲一点真实情绪。",
            "如果你也在用分身，那应该更能理解这种想躲开人设的感觉。"
        ].randomElement() ?? "今晚想找个安静的人，认真说几句心里话。"
        return ReceivedCloneNoteEntry(
            id: UUID(),
            noteID: UUID(),
            author: CloneAuthorSummary(
                userID: author.id,
                nickname: author.displayName,
                gender: author.gender,
                age: author.age,
                avatarURL: author.avatarURL
            ),
            content: content,
            noteCreatedAt: .now.addingTimeInterval(-900),
            receivedAt: .now,
            commentCount: 0,
            replies: [],
            viewerHasCommented: false
        )
    }

    private func clearSessionState() {
        defaults.removeObject(forKey: AppSession.authTokenKey)
        defaults.removeObject(forKey: AppSession.phoneKey)
        defaults.removeObject(forKey: AppSession.seenHelpCommentCountsKey)
        defaults.removeObject(forKey: AppSession.hiddenWhisperPostIDsKey)
        defaults.removeObject(forKey: AppSession.dismissedReceivedPostIDsKey)
        defaults.removeObject(forKey: AppSession.deleteAccountRequestsKey)
        defaults.removeObject(forKey: AppSession.feedbackSubmissionsKey)
        defaults.removeObject(forKey: AppSession.membershipActivityKey)
        defaults.removeObject(forKey: AppSession.clientContextKey)
        defaults.removeObject(forKey: AppSession.notificationPreferencesKey)
        defaults.removeObject(forKey: AppSession.blockedUsersKey)
        defaults.removeObject(forKey: AppSession.deviceSessionsKey)
        defaults.removeObject(forKey: AppSession.onboardingProfileCompletedKey)
        defaults.removeObject(forKey: AppSession.onboardingLocationReviewedKey)
        defaults.removeObject(forKey: AppSession.onboardingNotificationReviewedKey)
        defaults.removeObject(forKey: AppSession.deferredLocationPermissionPromptKey)
        defaults.removeObject(forKey: AppSession.deferredNotificationPermissionPromptKey)
        defaults.removeObject(forKey: AppSession.cloneEnabledKey)
        defaults.removeObject(forKey: AppSession.cloneNicknameKey)
        defaults.removeObject(forKey: AppSession.cloneGenderKey)
        defaults.removeObject(forKey: AppSession.cloneAgeKey)
        defaults.removeObject(forKey: AppSession.cloneAvatarURLKey)
        defaults.removeObject(forKey: AppSession.cloneLatestContentKey)
        defaults.removeObject(forKey: AppSession.cloneLatestTimestampKey)
        defaults.removeObject(forKey: AppSession.dismissedCloneReceivedNoteIDsKey)
        defaults.removeObject(forKey: AppSession.repliedCloneReceivedNoteIDsKey)
        defaults.removeObject(forKey: AppSession.seenCloneReplyCountsKey)
        JidongCloneStorage.clearAll()
        currentUser = .placeholder
        posts = []
        discoverFeeds = [:]
        helpCenterPosts = []
        discoverCursors = [:]
        discoverHasMore = [:]
        discoverLoading = []
        myPostsData = []
        myHelpPostsData = []
        interactions = []
        contacts = []
        conversations = [:]
        receivedNotes = []
        profile = .empty
        seenHelpCommentCounts = [:]
        hiddenWhisperPostIDs = []
        dismissedReceivedPostIDs = []
        deleteAccountRequests = []
        feedbackSubmissions = []
        membershipActivities = []
        membershipStatus = .empty
        membershipChannelDirectories = [:]
        notificationPreferences = .default
        blockedUsers = []
        deviceSessions = []
        cloneProfile = .empty
        cloneNotes = []
        cloneHiddenCount = 0
        cloneReceivedNotes = []
        cloneReceivedHiddenCount = 0
        dismissedCloneReceivedNoteIDs = []
        repliedCloneReceivedNoteIDs = []
        seenCloneReplyCounts = [:]
        clientContext = .empty
        pushRegistrationState = .idle
        hasCompletedProfileOnboarding = false
        hasReviewedLocationOnboarding = false
        hasReviewedNotificationOnboarding = false
        pendingAutomaticLocationPermissionPrompt = false
        pendingAutomaticNotificationPermissionPrompt = false
        notificationPermissionState = .unknown
        photoLibraryPermissionState = .unknown
    }

    private func applyLocalProfileUpdate(
        avatarSymbol: String,
        avatarURL: String?,
        displayName: String,
        tagline: String,
        city: String,
        age: Int,
        gender: String,
        profileTags: [String]
    ) {
        currentUser = UserSummary(
            id: currentUser.id,
            displayName: displayName,
            avatarSymbol: avatarSymbol,
            avatarURL: avatarURL,
            city: city,
            tagline: tagline,
            age: age,
            gender: gender,
            profileTags: profileTags
        )

        profile = ProfileSummary(
            displayName: displayName,
            avatarURL: avatarURL,
            tagline: tagline,
            city: city,
            age: age,
            gender: gender,
            profileTags: profileTags,
            joinedLabel: profile.joinedLabel,
            postCount: myPostsData.count,
            followingCount: max(profile.followingCount, followingUsers.count),
            followerCount: max(profile.followerCount, followerUsers.count),
            contactCount: contacts.count
        )

        discoverFeeds = discoverFeeds.mapValues { $0.map(updateOwnedPost) }
        syncRecommendedFeedMirror()
        myPostsData = myPostsData.map(updateOwnedPost)
        conversations = conversations.mapValues(updateOwnedConversation)
    }

    private func applyServerContactNickname(_ contact: ContactSummary) {
        upsertContact(contact, moveToTop: false)

        if var conversation = conversations[contact.user.id] {
            conversation = ContactConversation(
                contact: contact,
                messages: conversation.messages,
                nextCursor: conversation.nextCursor,
                hasOlder: conversation.hasOlder
            )
            conversations[contact.user.id] = conversation
        }

        synchronizeContactNicknames(from: [contact])
    }

    private func synchronizeContactNicknames(from contacts: [ContactSummary]) {
        for contact in contacts {
            let cleanNickname = contact.nickname?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if cleanNickname.isEmpty {
                contactNicknames.removeValue(forKey: contact.user.id)
            } else {
                contactNicknames[contact.user.id] = cleanNickname
            }
        }
        persistContactNicknames()
    }

    private func updateOwnedPost(_ post: Post) -> Post {
        guard post.isMine else { return post }
        return Post(
            id: post.id,
            author: currentUser,
            content: post.content,
            emotion: post.emotion,
            createdAt: post.createdAt,
            likeCount: post.likeCount,
            commentCount: post.commentCount,
            isMine: post.isMine,
            isLiked: post.isLiked,
            isFollowingAuthor: post.isFollowingAuthor,
            isMutualFollow: post.isMutualFollow,
            city: currentUser.city,
            replies: post.replies,
            channel: post.channel,
            helpCategory: post.helpCategory,
            helpStatus: post.helpStatus,
            imageURL: post.imageURL,
            appendix: post.appendix,
            updatedAt: post.updatedAt,
            isHiddenByAuthor: post.isHiddenByAuthor
        )
    }

    private func updateOwnedConversation(_ conversation: ContactConversation) -> ContactConversation {
        ContactConversation(
            contact: conversation.contact,
            messages: conversation.messages.map { message in
                guard message.isMine else { return message }
                return DirectMessage(
                    id: message.id,
                    sender: currentUser,
                    content: message.content,
                    createdAt: message.createdAt,
                    readAt: message.readAt,
                    isMine: true,
                    localState: message.localState
                )
            },
            nextCursor: conversation.nextCursor,
            hasOlder: conversation.hasOlder
        )
    }

    private func applyStoredProfileDraftIfNeeded() {
        guard let data = defaults.data(forKey: AppSession.profileDraftKey),
              let draft = try? JSONDecoder().decode(ProfileDraft.self, from: data) else {
            return
        }

        currentUser = UserSummary(
            id: currentUser.id,
            displayName: draft.displayName,
            avatarSymbol: draft.avatarSymbol ?? currentUser.avatarSymbol,
            avatarURL: draft.avatarURL ?? currentUser.avatarURL,
            city: draft.city,
            tagline: draft.tagline,
            age: draft.age,
            gender: draft.gender ?? currentUser.gender,
            profileTags: draft.profileTags ?? currentUser.profileTags
        )

        profile = ProfileSummary(
            displayName: draft.displayName,
            avatarURL: draft.avatarURL ?? currentUser.avatarURL,
            tagline: draft.tagline,
            city: draft.city,
            age: draft.age,
            gender: draft.gender ?? currentUser.gender,
            profileTags: draft.profileTags ?? currentUser.profileTags,
            joinedLabel: profile.joinedLabel,
            postCount: myPostsData.count,
            followingCount: max(profile.followingCount, followingUsers.count),
            followerCount: max(profile.followerCount, followerUsers.count),
            contactCount: contacts.count
        )

        discoverFeeds = discoverFeeds.mapValues { $0.map(updateOwnedPost) }
        syncRecommendedFeedMirror()
        myPostsData = myPostsData.map(updateOwnedPost)
        conversations = conversations.mapValues(updateOwnedConversation)
    }

    private func persistProfileDraft() {
        let draft = ProfileDraft(
            avatarSymbol: currentUser.avatarSymbol,
            avatarURL: currentUser.avatarURL,
            displayName: currentUser.displayName,
            tagline: currentUser.tagline,
            city: currentUser.city,
            age: currentUser.age,
            gender: currentUser.gender,
            profileTags: currentUser.profileTags
        )

        if let data = try? JSONEncoder().encode(draft) {
            defaults.set(data, forKey: AppSession.profileDraftKey)
        }
    }

    private func loadStoredContactNicknames() -> [UUID: String] {
        guard let rawMap = defaults.dictionary(forKey: AppSession.contactNicknamesKey) as? [String: String] else {
            return [:]
        }

        var resolved: [UUID: String] = [:]
        for (key, value) in rawMap {
            guard let uuid = UUID(uuidString: key) else { continue }
            let cleanValue = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleanValue.isEmpty else { continue }
            resolved[uuid] = cleanValue
        }
        return resolved
    }

    private func persistContactNicknames() {
        let rawMap = contactNicknames.reduce(into: [String: String]()) { partialResult, pair in
            partialResult[pair.key.uuidString] = pair.value
        }
        defaults.set(rawMap, forKey: AppSession.contactNicknamesKey)
    }

    private func loadStoredContactStateOverrides() -> [UUID: ContactSummary] {
        guard let data = defaults.data(forKey: AppSession.contactStateOverridesKey),
              let records = try? JSONDecoder().decode([ContactSummary].self, from: data) else {
            return [:]
        }
        return records.reduce(into: [:]) { partialResult, contact in
            partialResult[contact.user.id] = contact
        }
    }

    private func persistContactStateOverrides() {
        let sortedContacts = contactStateOverrides.values.sorted { lhs, rhs in
            lhs.user.id.uuidString < rhs.user.id.uuidString
        }
        guard let data = try? JSONEncoder().encode(sortedContacts) else { return }
        defaults.set(data, forKey: AppSession.contactStateOverridesKey)
    }

    private func loadStoredIDs(forKey key: String) -> Set<UUID> {
        guard let rawIDs = defaults.array(forKey: key) as? [String] else {
            return []
        }
        return Set(rawIDs.compactMap(UUID.init(uuidString:)))
    }

    private func persistStoredIDs(_ ids: Set<UUID>, key: String) {
        defaults.set(ids.map(\.uuidString), forKey: key)
    }

    private func loadStoredIntMap(forKey key: String) -> [UUID: Int] {
        guard let rawMap = defaults.dictionary(forKey: key) as? [String: Int] else {
            return [:]
        }
        return rawMap.reduce(into: [:]) { partialResult, item in
            if let id = UUID(uuidString: item.key) {
                partialResult[id] = item.value
            }
        }
    }

    private func persistStoredIntMap(_ values: [UUID: Int], key: String) {
        let rawMap = values.reduce(into: [String: Int]()) { partialResult, item in
            partialResult[item.key.uuidString] = item.value
        }
        defaults.set(rawMap, forKey: key)
    }

    private func loadStoredDeleteAccountRequests() -> [DeleteAccountRequestRecord] {
        guard let data = defaults.data(forKey: AppSession.deleteAccountRequestsKey),
              let records = try? JSONDecoder().decode([DeleteAccountRequestRecord].self, from: data) else {
            return []
        }
        return records.sorted { $0.requestedAt > $1.requestedAt }
    }

    private func persistDeleteAccountRequests() {
        guard let data = try? JSONEncoder().encode(deleteAccountRequests) else { return }
        defaults.set(data, forKey: AppSession.deleteAccountRequestsKey)
    }

    private func loadStoredFeedbackSubmissions() -> [FeedbackSubmissionRecord] {
        guard let data = defaults.data(forKey: AppSession.feedbackSubmissionsKey),
              let records = try? JSONDecoder().decode([FeedbackSubmissionRecord].self, from: data) else {
            return []
        }
        return records.sorted { $0.createdAt > $1.createdAt }
    }

    private func persistFeedbackSubmissions() {
        guard let data = try? JSONEncoder().encode(feedbackSubmissions) else { return }
        defaults.set(data, forKey: AppSession.feedbackSubmissionsKey)
    }

    private func loadStoredMembershipActivities() -> [MembershipActivityRecord] {
        guard let data = defaults.data(forKey: AppSession.membershipActivityKey),
              let records = try? JSONDecoder().decode([MembershipActivityRecord].self, from: data) else {
            return []
        }
        return records.sorted { $0.createdAt > $1.createdAt }
    }

    private func persistMembershipActivities() {
        guard let data = try? JSONEncoder().encode(membershipActivities) else { return }
        defaults.set(data, forKey: AppSession.membershipActivityKey)
    }

    private func loadStoredClientContext() -> ClientContext {
        guard let data = defaults.data(forKey: AppSession.clientContextKey),
              let context = try? JSONDecoder().decode(ClientContext.self, from: data) else {
            return .empty
        }
        return context
    }

    private func persistClientContext() {
        guard let data = try? JSONEncoder().encode(clientContext) else { return }
        defaults.set(data, forKey: AppSession.clientContextKey)
    }

    private func loadStoredNotificationPreferences() -> NotificationPreferences {
        guard let data = defaults.data(forKey: AppSession.notificationPreferencesKey),
              let preferences = try? JSONDecoder().decode(NotificationPreferences.self, from: data) else {
            return .default
        }
        return preferences
    }

    private func persistNotificationPreferences() {
        guard let data = try? JSONEncoder().encode(notificationPreferences) else { return }
        defaults.set(data, forKey: AppSession.notificationPreferencesKey)
    }

    private func loadStoredBlockedUsers() -> [BlockedUserRecord] {
        guard let data = defaults.data(forKey: AppSession.blockedUsersKey),
              let records = try? JSONDecoder().decode([BlockedUserRecord].self, from: data) else {
            return []
        }
        return records.sorted { $0.blockedAt > $1.blockedAt }
    }

    private func persistBlockedUsers() {
        guard let data = try? JSONEncoder().encode(blockedUsers) else { return }
        defaults.set(data, forKey: AppSession.blockedUsersKey)
    }

    private func loadStoredDeviceSessions() -> [DeviceSessionRecord] {
        guard let data = defaults.data(forKey: AppSession.deviceSessionsKey),
              let records = try? JSONDecoder().decode([DeviceSessionRecord].self, from: data) else {
            return []
        }
        return records.sorted { lhs, rhs in
            if lhs.isCurrent != rhs.isCurrent {
                return lhs.isCurrent && !rhs.isCurrent
            }
            return lhs.lastSeenAt > rhs.lastSeenAt
        }
    }

    private func persistDeviceSessions() {
        guard let data = try? JSONEncoder().encode(deviceSessions) else { return }
        defaults.set(data, forKey: AppSession.deviceSessionsKey)
    }

    private func appendFeedbackSubmission(
        kind: JidongFeedbackKind,
        detail: String,
        context: FeedbackSubmissionContext,
        referenceSummary: String?
    ) {
        let record = FeedbackSubmissionRecord(
            userID: effectiveCurrentUser.id,
            displayName: effectiveCurrentUser.displayName,
            kind: kind,
            detail: detail,
            context: context,
            referenceSummary: referenceSummary,
            createdAt: .now
        )
        feedbackSubmissions.insert(record, at: 0)
        persistFeedbackSubmissions()
    }

    private func appendMembershipActivity(kind: MembershipActivityKind, tier: JidongMembershipTier) {
        let record = MembershipActivityRecord(
            userID: effectiveCurrentUser.id,
            displayName: effectiveCurrentUser.displayName,
            kind: kind,
            tier: tier,
            createdAt: .now
        )
        membershipActivities.insert(record, at: 0)
        persistMembershipActivities()
    }

    private func refreshCurrentDeviceSession() {
        guard deviceSessions.isEmpty else {
            persistDeviceSessions()
            return
        }

        let locationLabel = clientContext.citySnapshot?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? (clientContext.citySnapshot ?? "未知位置")
            : (effectiveCurrentUser.city.isEmpty ? "未知位置" : effectiveCurrentUser.city)
        let permission = clientContext.notificationPermission == "granted" || notificationPermissionState == .granted || notificationPermissionState == .provisional

        deviceSessions = [
            DeviceSessionRecord(
                deviceID: AppSession.deviceID,
                title: "\(UIDevice.current.model) · iOS \(UIDevice.current.systemVersion)",
                platform: clientContext.platform.isEmpty ? "ios" : clientContext.platform,
                locationLabel: locationLabel,
                lastSeenAt: .now,
                isCurrent: true,
                notificationsEnabled: permission,
                riskNote: nil
            )
        ]
        persistDeviceSessions()
    }

    private var apiNotificationPermissionState: String {
        switch notificationPermissionState {
        case .granted:
            return "granted"
        case .provisional:
            return "provisional"
        case .denied:
            return "denied"
        case .unknown:
            return "unknown"
        }
    }

    private var apiPhotoPermissionState: String {
        switch photoLibraryPermissionState {
        case .granted:
            return "granted"
        case .limited:
            return "limited"
        case .denied:
            return "denied"
        case .unknown:
            return "unknown"
        }
    }

    private func normalizeNotificationHour(_ hour: Int) -> Int {
        min(max(hour, 0), 23)
    }

    #if DEBUG
    private var forcedOnboardingStep: OnboardingStep? {
        guard let rawValue = ProcessInfo.processInfo.environment["TREEHOLE_FORCE_ONBOARDING_STEP"]?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased(),
            !rawValue.isEmpty else {
            return nil
        }

        switch rawValue {
        case "profile":
            return .profile
        case "location":
            return .location
        case "notifications", "notification":
            return .notifications
        default:
            return nil
        }
    }
    #endif

    private func subscribeToSystemEvents() {
        NotificationCenter.default.publisher(for: .treeHoleDidRegisterRemoteNotifications)
            .compactMap { $0.userInfo?["deviceToken"] as? String }
            .sink { [weak self] deviceToken in
                self?.handleRemoteNotificationRegistrationSucceeded(deviceToken: deviceToken)
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .treeHoleDidFailToRegisterRemoteNotifications)
            .compactMap { $0.userInfo?["errorDescription"] as? String }
            .sink { [weak self] errorDescription in
                self?.handleRemoteNotificationRegistrationFailed(errorDescription: errorDescription)
            }
            .store(in: &cancellables)
    }

    private func refreshPushRegistrationStateFromClientContext() {
        guard let token = clientContext.pushToken?.trimmingCharacters(in: .whitespacesAndNewlines),
              !token.isEmpty else {
            if case .registered = pushRegistrationState {
                pushRegistrationState = .idle
            }
            return
        }

        pushRegistrationState = .registered(token)
    }

    private func refreshPhotoPermissionStateFromClientContext() {
        let trimmed = clientContext.photoPermission.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch trimmed {
        case "granted":
            photoLibraryPermissionState = .granted
        case "limited":
            photoLibraryPermissionState = .limited
        case "denied":
            photoLibraryPermissionState = .denied
        case "unknown", "":
            if photoLibraryPermissionState == .unknown {
                photoLibraryPermissionState = .unknown
            }
        default:
            break
        }
    }

    private func registerForRemoteNotificationsIfNeeded(force: Bool = false) async {
        guard notificationPermissionState == .granted || notificationPermissionState == .provisional else { return }

        if !force {
            if case .registering = pushRegistrationState {
                return
            }
            if case .registered = pushRegistrationState {
                return
            }
        }

        pushRegistrationState = .registering
        UIApplication.shared.registerForRemoteNotifications()
    }

    private func refreshClientContextIfPossible() async {
        guard !isMockServiceActive else {
            clientContext = .empty
            refreshPushRegistrationStateFromClientContext()
            refreshPhotoPermissionStateFromClientContext()
            persistClientContext()
            refreshCurrentDeviceSession()
            return
        }

        do {
            clientContext = try await service.clientContext()
            refreshPushRegistrationStateFromClientContext()
            refreshPhotoPermissionStateFromClientContext()
            persistClientContext()
            refreshCurrentDeviceSession()
        } catch {
            if !isMissingRoute(error) {
                loadSource = .error(error.localizedDescription)
            }
        }
    }

    private func refreshSessionSecurityIfPossible() async {
        do {
            let snapshot = try await service.sessionSecurity()
            applySessionSecurity(snapshot)
        } catch {
            if isUnauthorized(error) {
                clearSessionState()
                needsAuth = true
                authHint = "登录状态已失效，请重新获取验证码登录。"
                loadSource = .idle
                return
            }
            if !isMissingRoute(error) {
                loadSource = .error(error.localizedDescription)
            }
        }
    }

    private func applySessionSecurity(_ snapshot: SessionSecuritySnapshot) {
        deviceSessions = ([snapshot.currentSession].compactMap { $0 } + snapshot.otherSessions).sorted { lhs, rhs in
            if lhs.isCurrent != rhs.isCurrent {
                return lhs.isCurrent && !rhs.isCurrent
            }
            return lhs.lastSeenAt > rhs.lastSeenAt
        }
        persistDeviceSessions()
    }

    private func refreshMembershipStatusIfPossible() async {
        if isMockServiceActive {
            membershipStatus = MembershipStatus(
                tier: defaults.string(forKey: AppSession.membershipTierKey) ?? "free",
                status: "active",
                currentPlanCode: nil,
                startedAt: nil,
                expiresAt: nil,
                latestOrder: nil,
                plans: membershipStatus.plans
            )
            return
        }

        do {
            let status = try await service.membershipStatus()
            membershipStatus = status
            let resolvedTier = JidongMembershipTier(rawValue: status.tier) ?? .free
            defaults.set(resolvedTier.rawValue, forKey: AppSession.membershipTierKey)
            await refreshLoadedMembershipDirectories()
        } catch {
            if !isMissingRoute(error) {
                loadSource = .error(error.localizedDescription)
            }
        }
    }

    private func applyCloneSnapshot(_ snapshot: CloneSpaceSnapshot) {
        cloneProfile = snapshot.profile
        cloneNotes = snapshot.items.sorted { $0.createdAt > $1.createdAt }
        cloneHiddenCount = snapshot.hiddenCount
        persistCloneProfileFallback(snapshot.profile)
        if let latest = cloneNotes.first {
            defaults.set(latest.content, forKey: AppSession.cloneLatestContentKey)
            defaults.set(latest.createdAt.timeIntervalSince1970, forKey: AppSession.cloneLatestTimestampKey)
        }
    }

    private func applyLocalCloneFallback() {
        cloneProfile = CloneProfileSummary(
            enabled: defaults.bool(forKey: AppSession.cloneEnabledKey),
            nickname: defaults.string(forKey: AppSession.cloneNicknameKey) ?? "",
            gender: defaults.string(forKey: AppSession.cloneGenderKey) ?? "女",
            age: defaults.object(forKey: AppSession.cloneAgeKey) as? Int ?? 18,
            avatarURL: defaults.string(forKey: AppSession.cloneAvatarURLKey),
            updatedAt: nil
        )
        cloneNotes = JidongCloneStorage.loadNotes()
        cloneHiddenCount = JidongCloneStorage.hiddenNoteCount()
    }

    private func applyLocalCloneProfile(nickname: String, gender: String, age: Int) {
        let profile = CloneProfileSummary(
            enabled: true,
            nickname: nickname,
            gender: gender,
            age: age,
            avatarURL: defaults.string(forKey: AppSession.cloneAvatarURLKey),
            updatedAt: .now
        )
        cloneProfile = profile
        persistCloneProfileFallback(profile)
        cloneNotes = JidongCloneStorage.loadNotes()
        cloneHiddenCount = JidongCloneStorage.hiddenNoteCount()
    }

    private func applyLocalCloneNote(content: String) {
        JidongCloneStorage.addNote(content: content)
        defaults.set(content, forKey: AppSession.cloneLatestContentKey)
        defaults.set(Date().timeIntervalSince1970, forKey: AppSession.cloneLatestTimestampKey)
        if !cloneProfile.enabled {
            let nickname = defaults.string(forKey: AppSession.cloneNicknameKey) ?? ""
            let gender = defaults.string(forKey: AppSession.cloneGenderKey) ?? "女"
            let age = defaults.object(forKey: AppSession.cloneAgeKey) as? Int ?? 18
            applyLocalCloneProfile(nickname: nickname, gender: gender, age: age)
            return
        }
        cloneNotes = JidongCloneStorage.loadNotes()
        cloneHiddenCount = JidongCloneStorage.hiddenNoteCount()
    }

    private func persistCloneProfileFallback(_ profile: CloneProfileSummary) {
        defaults.set(profile.enabled, forKey: AppSession.cloneEnabledKey)
        defaults.set(profile.nickname, forKey: AppSession.cloneNicknameKey)
        defaults.set(profile.gender, forKey: AppSession.cloneGenderKey)
        defaults.set(profile.age, forKey: AppSession.cloneAgeKey)
        defaults.set(profile.avatarURL, forKey: AppSession.cloneAvatarURLKey)
    }
}

private struct ProfileDraft: Codable {
    let avatarSymbol: String?
    let avatarURL: String?
    let displayName: String
    let tagline: String
    let city: String
    let age: Int?
    let gender: String?
    let profileTags: [String]?
}

enum DeleteAccountRequestStatus: String, Codable, Hashable {
    case pending
    case cancelled

    var title: String {
        switch self {
        case .pending:
            return "待处理"
        case .cancelled:
            return "已撤回"
        }
    }
}

struct DeleteAccountRequestRecord: Identifiable, Codable, Hashable {
    let id: UUID
    let userID: UUID
    let displayName: String
    let reason: String
    let contact: String
    let requestedAt: Date
    let status: DeleteAccountRequestStatus
    let statusUpdatedAt: Date

    init(
        id: UUID = UUID(),
        userID: UUID,
        displayName: String,
        reason: String,
        contact: String,
        requestedAt: Date,
        status: DeleteAccountRequestStatus = .pending,
        statusUpdatedAt: Date = .now
    ) {
        self.id = id
        self.userID = userID
        self.displayName = displayName
        self.reason = reason
        self.contact = contact
        self.requestedAt = requestedAt
        self.status = status
        self.statusUpdatedAt = statusUpdatedAt
    }

    func updatingStatus(_ status: DeleteAccountRequestStatus) -> DeleteAccountRequestRecord {
        DeleteAccountRequestRecord(
            id: id,
            userID: userID,
            displayName: displayName,
            reason: reason,
            contact: contact,
            requestedAt: requestedAt,
            status: status,
            statusUpdatedAt: .now
        )
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case userID
        case displayName
        case reason
        case contact
        case requestedAt
        case status
        case statusUpdatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        userID = try container.decode(UUID.self, forKey: .userID)
        displayName = try container.decode(String.self, forKey: .displayName)
        reason = try container.decode(String.self, forKey: .reason)
        contact = try container.decodeIfPresent(String.self, forKey: .contact) ?? ""
        requestedAt = try container.decode(Date.self, forKey: .requestedAt)
        status = try container.decodeIfPresent(DeleteAccountRequestStatus.self, forKey: .status) ?? .pending
        statusUpdatedAt = try container.decodeIfPresent(Date.self, forKey: .statusUpdatedAt) ?? requestedAt
    }
}

enum FeedbackSubmissionContext: String, Codable, Hashable {
    case general
    case post
    case user

    var title: String {
        switch self {
        case .general:
            return "通用反馈"
        case .post:
            return "内容举报"
        case .user:
            return "用户反馈"
        }
    }
}

enum FeedbackSubmissionStatus: String, Codable, Hashable {
    case queued

    var title: String {
        "已进入处理队列"
    }
}

struct FeedbackSubmissionRecord: Identifiable, Codable, Hashable {
    let id: UUID
    let userID: UUID
    let displayName: String
    let kind: JidongFeedbackKind
    let detail: String
    let context: FeedbackSubmissionContext
    let referenceSummary: String?
    let createdAt: Date
    let status: FeedbackSubmissionStatus
    let statusUpdatedAt: Date

    init(
        id: UUID = UUID(),
        userID: UUID,
        displayName: String,
        kind: JidongFeedbackKind,
        detail: String,
        context: FeedbackSubmissionContext,
        referenceSummary: String? = nil,
        createdAt: Date,
        status: FeedbackSubmissionStatus = .queued,
        statusUpdatedAt: Date = .now
    ) {
        self.id = id
        self.userID = userID
        self.displayName = displayName
        self.kind = kind
        self.detail = detail
        self.context = context
        self.referenceSummary = referenceSummary
        self.createdAt = createdAt
        self.status = status
        self.statusUpdatedAt = statusUpdatedAt
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case userID = "userId"
        case displayName
        case kind
        case detail
        case context
        case referenceSummary
        case createdAt
        case status
        case statusUpdatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        userID = try container.decode(UUID.self, forKey: .userID)
        displayName = try container.decode(String.self, forKey: .displayName)
        kind = try container.decodeIfPresent(JidongFeedbackKind.self, forKey: .kind) ?? .suggestion
        detail = try container.decode(String.self, forKey: .detail)
        context = try container.decodeIfPresent(FeedbackSubmissionContext.self, forKey: .context) ?? .general
        referenceSummary = try container.decodeIfPresent(String.self, forKey: .referenceSummary)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? .now
        status = try container.decodeIfPresent(FeedbackSubmissionStatus.self, forKey: .status) ?? .queued
        statusUpdatedAt = try container.decodeIfPresent(Date.self, forKey: .statusUpdatedAt) ?? createdAt
    }
}

enum MembershipActivityKind: String, Codable, Hashable {
    case purchase
    case restore

    var title: String {
        switch self {
        case .purchase:
            return "已开通"
        case .restore:
            return "已恢复"
        }
    }
}

struct MembershipActivityRecord: Identifiable, Codable, Hashable {
    let id: UUID
    let userID: UUID
    let displayName: String
    let kind: MembershipActivityKind
    let tier: JidongMembershipTier
    let createdAt: Date

    init(
        id: UUID = UUID(),
        userID: UUID,
        displayName: String,
        kind: MembershipActivityKind,
        tier: JidongMembershipTier,
        createdAt: Date
    ) {
        self.id = id
        self.userID = userID
        self.displayName = displayName
        self.kind = kind
        self.tier = tier
        self.createdAt = createdAt
    }
}

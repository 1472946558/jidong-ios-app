import Foundation
import SwiftUI

struct UserSummary: Identifiable, Hashable, Codable {
    let id: UUID
    let displayName: String
    let avatarSymbol: String
    let avatarURL: String?
    let city: String
    let tagline: String
    let age: Int?
    let gender: String
    let profileTags: [String]

    init(
        id: UUID = UUID(),
        displayName: String,
        avatarSymbol: String,
        avatarURL: String? = nil,
        city: String,
        tagline: String,
        age: Int? = nil,
        gender: String = "保密",
        profileTags: [String] = []
    ) {
        self.id = id
        self.displayName = displayName
        self.avatarSymbol = avatarSymbol
        self.avatarURL = avatarURL
        self.city = city
        self.tagline = tagline
        self.age = age
        self.gender = gender
        self.profileTags = profileTags
    }

    var identityLine: String {
        let ageLabel = age.map { "\($0)岁" }
        return [gender == "保密" ? nil : gender, ageLabel, city]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    static let placeholder = UserSummary(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID(),
        displayName: "未登录",
        avatarSymbol: "person.crop.circle",
        avatarURL: nil,
        city: "",
        tagline: ""
    )
}

enum EmotionTag: String, CaseIterable, Identifiable, Codable {
    case heartbeat
    case healing
    case confession
    case weekend
    case missing
    case sunlight

    var id: String { rawValue }

    var title: String {
        switch self {
        case .heartbeat:
            return "心动瞬间"
        case .healing:
            return "想被安慰"
        case .confession:
            return "认真表达"
        case .weekend:
            return "同城搭子"
        case .missing:
            return "有点想念"
        case .sunlight:
            return "分享好心情"
        }
    }

    var tint: Color {
        switch self {
        case .heartbeat:
            return TreeHoleTheme.accent
        case .healing:
            return Color(red: 145 / 255, green: 222 / 255, blue: 190 / 255)
        case .confession:
            return Color(red: 115 / 255, green: 205 / 255, blue: 172 / 255)
        case .weekend:
            return Color(red: 102 / 255, green: 193 / 255, blue: 160 / 255)
        case .missing:
            return Color(red: 124 / 255, green: 178 / 255, blue: 164 / 255)
        case .sunlight:
            return Color(red: 166 / 255, green: 227 / 255, blue: 194 / 255)
        }
    }
}

enum DiscoverFilter: String, CaseIterable, Identifiable {
    case recommended
    case newest
    case nearby

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recommended:
            return "推荐"
        case .newest:
            return "最新"
        case .nearby:
            return "同城"
        }
    }
}

struct ReplySnippet: Identifiable, Hashable, Codable {
    let id: UUID
    let authorName: String
    let content: String
    let createdAt: Date

    init(id: UUID = UUID(), authorName: String, content: String, createdAt: Date = .now) {
        self.id = id
        self.authorName = authorName
        self.content = content
        self.createdAt = createdAt
    }
}

struct Post: Identifiable, Hashable, Codable {
    let id: UUID
    let author: UserSummary
    let content: String
    let emotion: EmotionTag
    let createdAt: Date
    let likeCount: Int
    let commentCount: Int
    let isMine: Bool
    let isLiked: Bool
    let isFollowingAuthor: Bool
    let isMutualFollow: Bool
    let city: String
    let replies: [ReplySnippet]
    let channel: String?
    let helpCategory: String?
    let helpStatus: String?
    let imageURL: String?
    let appendix: String?
    let updatedAt: Date?
    let isHiddenByAuthor: Bool

    init(
        id: UUID = UUID(),
        author: UserSummary,
        content: String,
        emotion: EmotionTag,
        createdAt: Date,
        likeCount: Int,
        commentCount: Int,
        isMine: Bool = false,
        isLiked: Bool = false,
        isFollowingAuthor: Bool = false,
        isMutualFollow: Bool = false,
        city: String,
        replies: [ReplySnippet],
        channel: String? = nil,
        helpCategory: String? = nil,
        helpStatus: String? = nil,
        imageURL: String? = nil,
        appendix: String? = nil,
        updatedAt: Date? = nil,
        isHiddenByAuthor: Bool = false
    ) {
        self.id = id
        self.author = author
        self.content = content
        self.emotion = emotion
        self.createdAt = createdAt
        self.likeCount = likeCount
        self.commentCount = commentCount
        self.isMine = isMine
        self.isLiked = isLiked
        self.isFollowingAuthor = isFollowingAuthor
        self.isMutualFollow = isMutualFollow
        self.city = city
        self.replies = replies
        self.channel = channel
        self.helpCategory = helpCategory
        self.helpStatus = helpStatus
        self.imageURL = imageURL
        self.appendix = appendix
        self.updatedAt = updatedAt
        self.isHiddenByAuthor = isHiddenByAuthor
    }

    var isHelpPost: Bool {
        channel == "help"
    }

    var isHelpResolved: Bool {
        helpStatus == "resolved"
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case author
        case content
        case emotion
        case createdAt
        case likeCount
        case commentCount
        case isMine
        case isLiked
        case isFollowingAuthor
        case isMutualFollow
        case city
        case replies
        case channel
        case helpCategory
        case helpStatus
        case imageURL = "imageUrl"
        case appendix
        case updatedAt
        case isHiddenByAuthor
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        author = try container.decode(UserSummary.self, forKey: .author)
        content = try container.decode(String.self, forKey: .content)
        emotion = try container.decode(EmotionTag.self, forKey: .emotion)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        likeCount = try container.decode(Int.self, forKey: .likeCount)
        commentCount = try container.decode(Int.self, forKey: .commentCount)
        isMine = try container.decode(Bool.self, forKey: .isMine)
        isLiked = try container.decode(Bool.self, forKey: .isLiked)
        isFollowingAuthor = try container.decode(Bool.self, forKey: .isFollowingAuthor)
        isMutualFollow = try container.decode(Bool.self, forKey: .isMutualFollow)
        city = try container.decode(String.self, forKey: .city)
        replies = try container.decode([ReplySnippet].self, forKey: .replies)
        channel = try container.decodeIfPresent(String.self, forKey: .channel)
        helpCategory = try container.decodeIfPresent(String.self, forKey: .helpCategory)
        helpStatus = try container.decodeIfPresent(String.self, forKey: .helpStatus)
        imageURL = try container.decodeIfPresent(String.self, forKey: .imageURL)
        appendix = try container.decodeIfPresent(String.self, forKey: .appendix)
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt)
        isHiddenByAuthor = try container.decodeIfPresent(Bool.self, forKey: .isHiddenByAuthor) ?? false
    }
}

struct InteractionMessage: Identifiable, Hashable, Codable {
    enum Kind: String, Hashable, Codable {
        case like
        case comment
        case chat
        case follow
        case match
        case system

        var icon: String {
            switch self {
            case .like:
                return "message.fill"
            case .comment:
                return "bubble.left.fill"
            case .chat:
                return "ellipsis.bubble.fill"
            case .follow:
                return "person.badge.plus.fill"
            case .match:
                return "person.2.fill"
            case .system:
                return "bell.badge.fill"
            }
        }

        var tint: Color {
            switch self {
            case .like:
                return TreeHoleTheme.accent
            case .comment:
                return Color(red: 145 / 255, green: 222 / 255, blue: 190 / 255)
            case .chat:
                return Color(red: 115 / 255, green: 205 / 255, blue: 172 / 255)
            case .follow:
                return Color(red: 102 / 255, green: 193 / 255, blue: 160 / 255)
            case .match:
                return Color(red: 124 / 255, green: 178 / 255, blue: 164 / 255)
            case .system:
                return Color(red: 166 / 255, green: 227 / 255, blue: 194 / 255)
            }
        }
    }

    let id: UUID
    let kind: Kind
    let title: String
    let detail: String
    let createdAt: Date
    let isUnread: Bool
    let relatedPostID: UUID?
    let relatedUserID: UUID?

    init(
        id: UUID = UUID(),
        kind: Kind,
        title: String,
        detail: String,
        createdAt: Date,
        isUnread: Bool,
        relatedPostID: UUID? = nil,
        relatedUserID: UUID? = nil
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.detail = detail
        self.createdAt = createdAt
        self.isUnread = isUnread
        self.relatedPostID = relatedPostID
        self.relatedUserID = relatedUserID
    }
}

struct ContactSummary: Identifiable, Hashable, Codable {
    let id: UUID
    let user: UserSummary
    let displayName: String?
    let rawDisplayName: String?
    let nickname: String?
    let matchedAtLabel: String
    let latestNote: String
    let sharedTopic: String
    let unreadMessageCount: Int

    init(
        id: UUID = UUID(),
        user: UserSummary,
        displayName: String? = nil,
        rawDisplayName: String? = nil,
        nickname: String? = nil,
        matchedAtLabel: String,
        latestNote: String,
        sharedTopic: String,
        unreadMessageCount: Int = 0
    ) {
        self.id = id
        self.user = user
        self.displayName = displayName
        self.rawDisplayName = rawDisplayName
        self.nickname = nickname
        self.matchedAtLabel = matchedAtLabel
        self.latestNote = latestNote
        self.sharedTopic = sharedTopic
        self.unreadMessageCount = unreadMessageCount
    }
}

struct DirectMessage: Identifiable, Hashable, Codable {
    enum LocalState: String, Hashable, Codable {
        case sending
        case failed
    }

    let id: UUID
    let sender: UserSummary
    let content: String
    let createdAt: Date
    let readAt: Date?
    let isMine: Bool
    var localState: LocalState?

    private enum CodingKeys: String, CodingKey {
        case id
        case sender
        case content
        case createdAt
        case readAt
        case isMine
    }

    init(
        id: UUID = UUID(),
        sender: UserSummary,
        content: String,
        createdAt: Date,
        readAt: Date? = nil,
        isMine: Bool,
        localState: LocalState? = nil
    ) {
        self.id = id
        self.sender = sender
        self.content = content
        self.createdAt = createdAt
        self.readAt = readAt
        self.isMine = isMine
        self.localState = localState
    }

    var deliveryLabel: String? {
        guard isMine else { return nil }
        switch localState {
        case .sending:
            return "发送中"
        case .failed:
            return "发送失败"
        case nil:
            return readAt == nil ? "已送达" : "已读"
        }
    }
}

struct ContactConversation: Hashable, Codable {
    let contact: ContactSummary
    let messages: [DirectMessage]
    let nextCursor: String?
    let hasOlder: Bool
    let newlyReadCount: Int

    private enum CodingKeys: String, CodingKey {
        case contact
        case messages
        case nextCursor
        case hasOlder
        case newlyReadCount
    }

    init(
        contact: ContactSummary,
        messages: [DirectMessage],
        nextCursor: String? = nil,
        hasOlder: Bool = false,
        newlyReadCount: Int = 0
    ) {
        self.contact = contact
        self.messages = messages
        self.nextCursor = nextCursor
        self.hasOlder = hasOlder
        self.newlyReadCount = newlyReadCount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        contact = try container.decode(ContactSummary.self, forKey: .contact)
        messages = try container.decode([DirectMessage].self, forKey: .messages)
        nextCursor = try container.decodeIfPresent(String.self, forKey: .nextCursor)
        hasOlder = try container.decodeIfPresent(Bool.self, forKey: .hasOlder) ?? false
        newlyReadCount = try container.decodeIfPresent(Int.self, forKey: .newlyReadCount) ?? 0
    }
}

struct ProfileSummary: Hashable, Codable {
    let displayName: String
    let avatarURL: String?
    let tagline: String
    let city: String
    let age: Int?
    let gender: String
    let profileTags: [String]
    let joinedLabel: String
    let postCount: Int
    let followingCount: Int
    let followerCount: Int
    let contactCount: Int

    init(
        displayName: String,
        avatarURL: String? = nil,
        tagline: String,
        city: String,
        age: Int? = nil,
        gender: String = "保密",
        profileTags: [String] = [],
        joinedLabel: String,
        postCount: Int,
        followingCount: Int,
        followerCount: Int,
        contactCount: Int
    ) {
        self.displayName = displayName
        self.avatarURL = avatarURL
        self.tagline = tagline
        self.city = city
        self.age = age
        self.gender = gender
        self.profileTags = profileTags
        self.joinedLabel = joinedLabel
        self.postCount = postCount
        self.followingCount = followingCount
        self.followerCount = followerCount
        self.contactCount = contactCount
    }

    var identityLine: String {
        let ageLabel = age.map { "\($0)岁" }
        return [gender == "保密" ? nil : gender, ageLabel, city, joinedLabel]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    static let empty = ProfileSummary(
        displayName: "",
        avatarURL: nil,
        tagline: "",
        city: "",
        age: nil,
        gender: "保密",
        profileTags: [],
        joinedLabel: "",
        postCount: 0,
        followingCount: 0,
        followerCount: 0,
        contactCount: 0
    )
}

struct BootstrapPayload: Codable {
    let me: UserSummary
    let posts: [Post]
    let interactions: [InteractionMessage]
    let contacts: [ContactSummary]
    let profile: ProfileSummary
    let myPosts: [Post]
}

struct FeedPage: Codable {
    let items: [Post]
    let nextCursor: String?
    let hasMore: Bool
}

struct ReceivedNoteEntry: Identifiable, Hashable, Codable {
    let id: UUID
    let post: Post
    let receivedAt: Date
}

struct CloneAuthorSummary: Identifiable, Hashable, Codable {
    let userID: UUID
    let nickname: String
    let gender: String
    let age: Int?
    let avatarURL: String?

    var id: UUID { userID }

    private enum CodingKeys: String, CodingKey {
        case userID = "userId"
        case nickname
        case gender
        case age
        case avatarURL = "avatarUrl"
    }
}

struct ReceivedCloneNoteEntry: Identifiable, Hashable, Codable {
    let id: UUID
    let noteID: UUID
    let author: CloneAuthorSummary
    let content: String
    let noteCreatedAt: Date
    let receivedAt: Date
    let commentCount: Int
    let replies: [ReplySnippet]
    let viewerHasCommented: Bool

    private enum CodingKeys: String, CodingKey {
        case id
        case noteID = "noteId"
        case author
        case content
        case noteCreatedAt
        case receivedAt
        case commentCount
        case replies
        case viewerHasCommented
    }

    init(
        id: UUID,
        noteID: UUID,
        author: CloneAuthorSummary,
        content: String,
        noteCreatedAt: Date,
        receivedAt: Date,
        commentCount: Int = 0,
        replies: [ReplySnippet] = [],
        viewerHasCommented: Bool = false
    ) {
        self.id = id
        self.noteID = noteID
        self.author = author
        self.content = content
        self.noteCreatedAt = noteCreatedAt
        self.receivedAt = receivedAt
        self.commentCount = commentCount
        self.replies = replies
        self.viewerHasCommented = viewerHasCommented
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        noteID = try container.decode(UUID.self, forKey: .noteID)
        author = try container.decode(CloneAuthorSummary.self, forKey: .author)
        content = try container.decode(String.self, forKey: .content)
        noteCreatedAt = try container.decode(Date.self, forKey: .noteCreatedAt)
        receivedAt = try container.decode(Date.self, forKey: .receivedAt)
        commentCount = try container.decodeIfPresent(Int.self, forKey: .commentCount) ?? 0
        replies = try container.decodeIfPresent([ReplySnippet].self, forKey: .replies) ?? []
        viewerHasCommented = try container.decodeIfPresent(Bool.self, forKey: .viewerHasCommented) ?? false
    }
}

struct CloneReceivedInboxSnapshot: Codable, Equatable {
    let items: [ReceivedCloneNoteEntry]
    let hiddenCount: Int

    init(items: [ReceivedCloneNoteEntry], hiddenCount: Int = 0) {
        self.items = items
        self.hiddenCount = hiddenCount
    }
}

struct VerificationCodeResponse: Codable {
    let ok: Bool
    let message: String
    let codeHint: String
}

struct AuthSession: Codable {
    let token: String
    let tokenType: String
    let issuedAt: Date?
    let expiresAt: Date?
    let profileCompleted: Bool
    let authProvider: String?
    let user: UserSummary
    let profile: ProfileSummary?

    init(
        token: String,
        tokenType: String = "Bearer",
        issuedAt: Date? = nil,
        expiresAt: Date? = nil,
        profileCompleted: Bool = false,
        authProvider: String? = nil,
        user: UserSummary,
        profile: ProfileSummary? = nil
    ) {
        self.token = token
        self.tokenType = tokenType
        self.issuedAt = issuedAt
        self.expiresAt = expiresAt
        self.profileCompleted = profileCompleted
        self.authProvider = authProvider
        self.user = user
        self.profile = profile
    }
}

struct AccountSnapshot: Codable {
    let phoneMasked: String?
    let username: String?
    let email: String?
    let authProvider: String
    let accountStatus: String
    let lastLoginAt: Date?
}

struct MeProfileResponse: Codable {
    let me: UserSummary
    let profile: ProfileSummary
    let account: AccountSnapshot
    let profileCompleted: Bool
}

struct SessionSecuritySnapshot: Codable {
    let user: UserSummary
    let currentSession: DeviceSessionRecord?
    let otherSessions: [DeviceSessionRecord]
}

struct ProfileUpdateResponse: Codable {
    let me: UserSummary
    let profile: ProfileSummary
    let profileCompleted: Bool
}

struct FollowResponse: Codable {
    let ok: Bool
    let isFollowing: Bool
    let isMutualFollow: Bool
    let message: String
}

struct ClientContext: Codable, Equatable {
    let deviceID: String?
    let platform: String
    let appVersion: String?
    let locationPermission: String
    let notificationPermission: String
    let photoPermission: String
    let cameraPermission: String
    let latitude: Double?
    let longitude: Double?
    let locationAccuracyMeters: Int?
    let citySnapshot: String?
    let pushToken: String?
    let lastLocatedAt: Date?

    static let empty = ClientContext(
        deviceID: nil,
        platform: "ios",
        appVersion: nil,
        locationPermission: "unknown",
        notificationPermission: "unknown",
        photoPermission: "unknown",
        cameraPermission: "unknown",
        latitude: nil,
        longitude: nil,
        locationAccuracyMeters: nil,
        citySnapshot: nil,
        pushToken: nil,
        lastLocatedAt: nil
    )

    private enum CodingKeys: String, CodingKey {
        case deviceID = "deviceId"
        case platform
        case appVersion
        case locationPermission
        case notificationPermission
        case photoPermission
        case cameraPermission
        case latitude
        case longitude
        case locationAccuracyMeters
        case citySnapshot
        case pushToken
        case lastLocatedAt
    }
}

struct NotificationPreferences: Codable, Equatable {
    var privateMessagesEnabled: Bool
    var interactionsEnabled: Bool
    var helpResponsesEnabled: Bool
    var membershipOffersEnabled: Bool
    var quietHoursEnabled: Bool
    var quietHoursStartHour: Int
    var quietHoursEndHour: Int
    var updatedAt: Date?

    static let `default` = NotificationPreferences(
        privateMessagesEnabled: true,
        interactionsEnabled: true,
        helpResponsesEnabled: true,
        membershipOffersEnabled: false,
        quietHoursEnabled: false,
        quietHoursStartHour: 23,
        quietHoursEndHour: 8,
        updatedAt: nil
    )
}

struct BlockedUserRecord: Identifiable, Codable, Hashable {
    let id: UUID
    let user: UserSummary
    let source: String
    let blockedAt: Date

    init(id: UUID = UUID(), user: UserSummary, source: String, blockedAt: Date = .now) {
        self.id = id
        self.user = user
        self.source = source
        self.blockedAt = blockedAt
    }
}

struct DeviceSessionRecord: Identifiable, Codable, Hashable {
    let id: UUID
    let deviceID: String
    let title: String
    let platform: String
    let locationLabel: String
    let lastSeenAt: Date
    let isCurrent: Bool
    let notificationsEnabled: Bool
    let riskNote: String?

    init(
        id: UUID = UUID(),
        deviceID: String,
        title: String,
        platform: String,
        locationLabel: String,
        lastSeenAt: Date = .now,
        isCurrent: Bool,
        notificationsEnabled: Bool,
        riskNote: String? = nil
    ) {
        self.id = id
        self.deviceID = deviceID
        self.title = title
        self.platform = platform
        self.locationLabel = locationLabel
        self.lastSeenAt = lastSeenAt
        self.isCurrent = isCurrent
        self.notificationsEnabled = notificationsEnabled
        self.riskNote = riskNote
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case deviceID = "deviceId"
        case title
        case platform
        case locationLabel
        case lastSeenAt
        case isCurrent
        case notificationsEnabled
        case riskNote
    }
}

struct MembershipPlan: Codable, Equatable, Identifiable {
    let planCode: String
    let tier: String
    let title: String
    let descriptionText: String
    let price: Double
    let currency: String
    let durationDays: Int
    let active: Bool

    var id: String { planCode }
}

struct MembershipOrder: Codable, Equatable {
    let id: UUID
    let planCode: String
    let tier: String
    let status: String
    let amount: Double
    let currency: String
    let purchasedAt: Date
    let expiresAt: Date?
}

struct MembershipStatus: Codable, Equatable {
    let tier: String
    let status: String
    let currentPlanCode: String?
    let startedAt: Date?
    let expiresAt: Date?
    let latestOrder: MembershipOrder?
    let plans: [MembershipPlan]

    static let empty = MembershipStatus(
        tier: "free",
        status: "inactive",
        currentPlanCode: nil,
        startedAt: nil,
        expiresAt: nil,
        latestOrder: nil,
        plans: []
    )
}

struct MembershipChannelDirectory: Codable, Equatable {
    let channel: String
    let tier: String
    let locked: Bool
    let unlockHint: String
    let items: [UserSummary]
}

struct CloneProfileSummary: Codable, Equatable {
    let enabled: Bool
    let nickname: String
    let gender: String
    let age: Int?
    let avatarURL: String?
    let updatedAt: Date?

    static let empty = CloneProfileSummary(
        enabled: false,
        nickname: "",
        gender: "女",
        age: 18,
        avatarURL: nil,
        updatedAt: nil
    )

    private enum CodingKeys: String, CodingKey {
        case enabled
        case nickname
        case gender
        case age
        case avatarURL = "avatarUrl"
        case updatedAt
    }
}

struct CloneSpaceSnapshot: Codable, Equatable {
    let profile: CloneProfileSummary
    let items: [JidongCloneNote]
    let hiddenCount: Int
}

enum MockSeed {
    static let currentUser = UserSummary(
        id: UUID(uuidString: "A7E5A8E0-6CC1-4B9A-9B4B-9F92A5671001")!,
        displayName: "夏末晚风",
        avatarSymbol: "sparkles",
        city: "杭州",
        tagline: "同城交友里，也想认真交换一点情绪。"
    )

    static let authors: [UserSummary] = [
        UserSummary(
            id: UUID(uuidString: "A7E5A8E0-6CC1-4B9A-9B4B-9F92A5671002")!,
            displayName: "阿梨",
            avatarSymbol: "moon.stars.fill",
            city: "杭州",
            tagline: "下班以后，只想找个能接住话的人。"
        ),
        UserSummary(
            id: UUID(uuidString: "A7E5A8E0-6CC1-4B9A-9B4B-9F92A5671003")!,
            displayName: "周周",
            avatarSymbol: "camera.macro",
            city: "杭州",
            tagline: "周末会去看展，也会认真回消息。"
        ),
        UserSummary(
            id: UUID(uuidString: "A7E5A8E0-6CC1-4B9A-9B4B-9F92A5671004")!,
            displayName: "海边便利店",
            avatarSymbol: "water.waves",
            city: "上海",
            tagline: "偏爱慢热，但不敷衍。"
        ),
        currentUser
    ]

    static let followingUsers: [UserSummary] = [
        authors[0],
        authors[1],
        UserSummary(
            id: UUID(uuidString: "A7E5A8E0-6CC1-4B9A-9B4B-9F92A5671005")!,
            displayName: "晚岛",
            avatarSymbol: "sun.max.fill",
            city: "杭州",
            tagline: "喜欢很轻的表达，也愿意认真接住别人的情绪。"
        ),
        UserSummary(
            id: UUID(uuidString: "A7E5A8E0-6CC1-4B9A-9B4B-9F92A5671006")!,
            displayName: "林间短信",
            avatarSymbol: "envelope.open.fill",
            city: "南京",
            tagline: "慢慢聊，比一下子很熟更让我安心。"
        )
    ]

    static let followerUsers: [UserSummary] = [
        authors[0],
        authors[1],
        UserSummary(
            id: UUID(uuidString: "A7E5A8E0-6CC1-4B9A-9B4B-9F92A5671007")!,
            displayName: "小满",
            avatarSymbol: "cloud.drizzle.fill",
            city: "杭州",
            tagline: "会认真看完一段话，也会认真回应。"
        ),
        UserSummary(
            id: UUID(uuidString: "A7E5A8E0-6CC1-4B9A-9B4B-9F92A5671008")!,
            displayName: "城市夜航",
            avatarSymbol: "tram.fill",
            city: "上海",
            tagline: "下班后还愿意分享当天心情的人，很珍贵。"
        ),
        UserSummary(
            id: UUID(uuidString: "A7E5A8E0-6CC1-4B9A-9B4B-9F92A5671009")!,
            displayName: "秋秋",
            avatarSymbol: "heart.text.square.fill",
            city: "苏州",
            tagline: "喜欢真实、不冒犯、彼此有边界感的交流。"
        )
    ]

    static let posts: [Post] = [
        Post(
            author: authors[0],
            content: "今天加班到很晚，回到家突然很想有人问一句“你到家了吗”。不是要多热烈的关系，只是想在这座城市里，偶尔被认真惦记一下。",
            emotion: .healing,
            createdAt: .now.addingTimeInterval(-1_800),
            likeCount: 126,
            commentCount: 34,
            city: "杭州",
            replies: [
                ReplySnippet(authorName: "今天也要好眠", content: "先和你说一声，辛苦啦，今晚早点休息。"),
                ReplySnippet(authorName: "柚子汽水", content: "这种惦记感真的很重要。")
            ]
        ),
        Post(
            author: authors[1],
            content: "想找杭州周末一起逛植物园的人，不赶行程，边走边聊就好。情绪稳定、愿意倾听的人，会让一整天都变得很舒服。",
            emotion: .weekend,
            createdAt: .now.addingTimeInterval(-4_200),
            likeCount: 87,
            commentCount: 22,
            isLiked: true,
            city: "杭州",
            replies: [
                ReplySnippet(authorName: "散步冠军", content: "植物园我可以，周六下午有空。")
            ]
        ),
        Post(
            author: currentUser,
            content: "把节奏放慢以后才发现，真正想要的不是热闹，而是有人愿意在我说“今天有点累”的时候，回一句“那你先靠一下”。",
            emotion: .confession,
            createdAt: .now.addingTimeInterval(-8_600),
            likeCount: 53,
            commentCount: 11,
            isMine: true,
            city: "杭州",
            replies: [
                ReplySnippet(authorName: "阿梨", content: "这句好戳我，情绪陪伴真的比漂亮话重要。")
            ],
            imageURL: "https://picsum.photos/seed/treehole-whisper-photo/900/700"
        ),
        Post(
            author: currentUser,
            content: "今天下班后一个人去买了花，回来的路上突然觉得，原来平静也是一种被照顾到的感觉。想把这份轻一点的心情分享给同城的人。",
            emotion: .sunlight,
            createdAt: .now.addingTimeInterval(-12_600),
            likeCount: 41,
            commentCount: 7,
            isMine: true,
            isLiked: true,
            city: "杭州",
            replies: [
                ReplySnippet(authorName: "周周", content: "这种平静感很难得，看完也有被安慰到。")
            ]
        ),
        Post(
            author: authors[2],
            content: "晚饭后沿江边散步，看见风把路边花吹得很轻，突然觉得心情也跟着松开了。分享给今晚也在努力稳定情绪的人。",
            emotion: .sunlight,
            createdAt: .now.addingTimeInterval(-16_500),
            likeCount: 68,
            commentCount: 9,
            city: "上海",
            replies: [
                ReplySnippet(authorName: "云朵慢慢", content: "谢谢你的分享，刚好有被治愈到。")
            ]
        ),
        Post(
            author: currentUser,
            content: "如果有人周四晚上也习惯在城市里散步，我们可以从一句“今天过得怎么样”开始，不着急定义关系，只先把话说舒服。",
            emotion: .weekend,
            createdAt: .now.addingTimeInterval(-28_800),
            likeCount: 29,
            commentCount: 5,
            isMine: true,
            city: "杭州",
            replies: [
                ReplySnippet(authorName: "春野", content: "这种节奏我很喜欢，舒服比热闹重要。")
            ]
        )
    ]

    static let interactions: [InteractionMessage] = [
        InteractionMessage(
            kind: .comment,
            title: "阿梨回复了你",
            detail: "“情绪陪伴真的比漂亮话重要。”",
            createdAt: .now.addingTimeInterval(-900),
            isUnread: true,
            relatedPostID: posts[2].id,
            relatedUserID: authors[0].id
        ),
        InteractionMessage(
            kind: .chat,
            title: "周周给你发来消息",
            detail: "周六植物园那条动态我记住了，可以慢慢约。",
            createdAt: .now.addingTimeInterval(-1_500),
            isUnread: true,
            relatedUserID: authors[1].id
        ),
        InteractionMessage(
            kind: .like,
            title: "3 个人赞了你的动态",
            detail: "你昨晚那条关于慢一点也没关系的内容，被持续看见了。",
            createdAt: .now.addingTimeInterval(-3_600),
            isUnread: true,
            relatedPostID: posts[3].id
        ),
        InteractionMessage(
            kind: .match,
            title: "你和周周已成为联系人",
            detail: "你们互相关注了彼此，可以从联系人里继续聊天。",
            createdAt: .now.addingTimeInterval(-18_000),
            isUnread: false,
            relatedUserID: authors[1].id
        )
    ]

    static let contacts: [ContactSummary] = [
        ContactSummary(
            user: authors[1],
            matchedAtLabel: "互相关注 2 天",
            latestNote: "周六植物园那条动态我记住了，可以慢慢约。",
            sharedTopic: "周末散步",
            unreadMessageCount: 1
        ),
        ContactSummary(
            user: UserSummary(
                id: UUID(uuidString: "A7E5A8E0-6CC1-4B9A-9B4B-9F92A5671010")!,
                displayName: "春野",
                avatarSymbol: "leaf.fill",
                city: "杭州",
                tagline: "好消息、坏情绪，都愿意认真听。"
            ),
            matchedAtLabel: "互相关注 5 天",
            latestNote: "如果今天想少说点话，也没关系。",
            sharedTopic: "情绪陪伴"
        )
    ]

    static let profile = ProfileSummary(
        displayName: currentUser.displayName,
        tagline: currentUser.tagline,
        city: currentUser.city,
        joinedLabel: "已加入悸动 19 天",
        postCount: posts.filter(\.isMine).count,
        followingCount: followingUsers.count,
        followerCount: followerUsers.count,
        contactCount: contacts.count
    )
}

extension Date {
    var relativeDescription: String {
        relativeDescription(relativeTo: .now)
    }

    func relativeDescription(relativeTo referenceDate: Date) -> String {
        if abs(timeIntervalSince(referenceDate)) < 60 {
            return "刚刚"
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_Hans_CN")
        formatter.unitsStyle = .short
        return formatter.localizedString(for: self, relativeTo: referenceDate)
    }
}

import Foundation

struct TreeHoleService {
    let hostLabel: String?
    let requestCode: (_ phone: String) async throws -> VerificationCodeResponse
    let login: (_ phone: String, _ code: String) async throws -> AuthSession
    let passwordLogin: (_ identifier: String, _ password: String) async throws -> AuthSession
    let register: (_ phone: String, _ code: String, _ username: String, _ email: String?, _ password: String, _ displayName: String) async throws -> AuthSession
    let resetPassword: (_ phone: String, _ code: String, _ newPassword: String) async throws -> AuthSession
    let sessionSecurity: () async throws -> SessionSecuritySnapshot
    let logout: () async throws -> Void
    let logoutAllSessions: () async throws -> Void
    let revokeDeviceSession: (_ sessionID: UUID) async throws -> SessionSecuritySnapshot
    let myProfile: () async throws -> MeProfileResponse
    let bootstrap: () async throws -> BootstrapPayload
    let feedLatest: (_ cursor: String?, _ limit: Int) async throws -> FeedPage
    let feedRecommended: (_ cursor: String?, _ limit: Int) async throws -> FeedPage
    let feedNearby: (_ city: String?, _ cursor: String?, _ limit: Int) async throws -> FeedPage
    let plazaFeed: (_ category: PlazaCategory, _ cursor: String?, _ limit: Int) async throws -> PlazaFeedPageDTO
    let receiveOneNote: (_ city: String?) async throws -> Post
    let receivedNotes: () async throws -> [ReceivedNoteEntry]
    let createPost: (_ content: String, _ emotion: EmotionTag) async throws -> Post
    let publishPlazaPost: (_ payload: PlazaComposePayloadDTO) async throws -> PlazaPostDTO
    let helpPosts: (_ category: String?, _ status: String?, _ mine: Bool, _ includeHidden: Bool, _ cursor: String?, _ limit: Int) async throws -> FeedPage
    let createHelpPost: (_ content: String, _ appendix: String, _ category: String) async throws -> Post
    let updateHelpPostStatus: (_ postID: UUID, _ status: String) async throws -> Post
    let updateHelpPostVisibility: (_ postID: UUID, _ hidden: Bool) async throws -> Post
    let commentOnHelpPost: (_ postID: UUID, _ content: String) async throws -> Post
    let reportHelpPost: (_ postID: UUID, _ reason: String) async throws -> Void
    let followUser: (_ userID: UUID) async throws -> FollowResponse
    let likePost: (_ postID: UUID) async throws -> Post
    let commentOnPost: (_ postID: UUID, _ content: String) async throws -> Post
    let reportPost: (_ postID: UUID, _ reason: String) async throws -> Void
    let feedbackSubmissions: () async throws -> [FeedbackSubmissionRecord]
    let submitFeedback: (_ kind: String, _ detail: String, _ context: String, _ referenceSummary: String?) async throws -> Void
    let conversation: (_ userID: UUID, _ before: String?, _ limit: Int) async throws -> ContactConversation
    let sendMessage: (_ userID: UUID, _ content: String) async throws -> ContactConversation
    let markInteractionRead: (_ interactionID: UUID) async throws -> Void
    let uploadProfileAvatar: (_ data: Data, _ mimeType: String, _ filename: String) async throws -> String
    let updateProfile: (_ avatarSymbol: String, _ avatarURL: String?, _ displayName: String, _ tagline: String, _ city: String, _ age: Int, _ gender: String, _ profileTags: [String]) async throws -> ProfileUpdateResponse
    let updateContactNickname: (_ userID: UUID, _ nickname: String) async throws -> ContactSummary
    let clientContext: () async throws -> ClientContext
    let updateClientContext: (_ payload: ClientContextUpdateRequestPayload) async throws -> ClientContext
    let cloneSpace: (_ includeHidden: Bool, _ limit: Int) async throws -> CloneSpaceSnapshot
    let updateCloneProfile: (_ nickname: String, _ gender: String, _ age: Int, _ avatarURL: String?, _ enabled: Bool) async throws -> CloneSpaceSnapshot
    let createCloneNote: (_ content: String) async throws -> CloneSpaceSnapshot
    let updateCloneNoteVisibility: (_ noteID: UUID, _ hidden: Bool) async throws -> CloneSpaceSnapshot
    let restoreHiddenCloneNotes: () async throws -> CloneSpaceSnapshot
    let receiveCloneNote: () async throws -> ReceivedCloneNoteEntry
    let receivedCloneNotes: () async throws -> CloneReceivedInboxSnapshot
    let updateCloneReceivedVisibility: (_ noteID: UUID, _ hidden: Bool) async throws -> CloneReceivedInboxSnapshot
    let restoreHiddenCloneReceivedNotes: () async throws -> CloneReceivedInboxSnapshot
    let commentOnCloneNote: (_ noteID: UUID, _ content: String) async throws -> ReceivedCloneNoteEntry
    let membershipStatus: () async throws -> MembershipStatus
    let membershipChannelDirectory: (_ channel: String, _ limit: Int) async throws -> MembershipChannelDirectory
    let purchaseMembership: (_ planCode: String, _ source: String) async throws -> MembershipStatus
    let restoreMembership: () async throws -> MembershipStatus
}

extension TreeHoleService {
    static let live: TreeHoleService = {
        guard let baseURL = AppConfig.apiBaseURL else {
            return unavailable
        }

        let client = TreeHoleAPIClient(baseURL: baseURL)
        return TreeHoleService(
            hostLabel: baseURL.host,
            requestCode: { phone in
                try await client.post(
                    path: "auth/request-code",
                    body: RequestCodeRequest(phone: phone),
                    as: VerificationCodeResponse.self
                )
            },
            login: { phone, code in
                try await client.post(
                    path: "auth/login",
                    body: LoginRequest(phone: phone, code: code),
                    as: AuthSession.self
                )
            },
            passwordLogin: { identifier, password in
                try await client.post(
                    path: "auth/password-login",
                    body: PasswordLoginRequest(identifier: identifier, password: password),
                    as: AuthSession.self
                )
            },
            register: { phone, code, username, email, password, displayName in
                try await client.post(
                    path: "auth/register",
                    body: RegisterAccountRequest(
                        phone: phone,
                        code: code,
                        username: username,
                        email: email,
                        password: password,
                        displayName: displayName
                    ),
                    as: AuthSession.self
                )
            },
            resetPassword: { phone, code, newPassword in
                try await client.post(
                    path: "auth/reset-password",
                    body: ResetPasswordRequest(phone: phone, code: code, newPassword: newPassword),
                    as: AuthSession.self
                )
            },
            sessionSecurity: {
                try await client.get(path: "auth/session", as: SessionSecuritySnapshot.self)
            },
            logout: {
                let _: OperationStatusResponse = try await client.post(
                    path: "auth/logout",
                    body: EmptyBody(),
                    as: OperationStatusResponse.self
                )
            },
            logoutAllSessions: {
                let _: OperationStatusResponse = try await client.post(
                    path: "auth/logout-all",
                    body: EmptyBody(),
                    as: OperationStatusResponse.self
                )
            },
            revokeDeviceSession: { sessionID in
                try await client.post(
                    path: "auth/devices/\(sessionID.uuidString)/revoke",
                    body: EmptyBody(),
                    as: SessionSecuritySnapshot.self
                )
            },
            myProfile: {
                try await client.get(path: "me/profile", as: MeProfileResponse.self)
            },
            bootstrap: {
                try await client.get(path: "bootstrap", as: BootstrapPayload.self)
            },
            feedLatest: { cursor, limit in
                try await client.get(
                    path: "feed/latest",
                    queryItems: [
                        URLQueryItem(name: "cursor", value: cursor),
                        URLQueryItem(name: "limit", value: "\(limit)")
                    ],
                    as: FeedPage.self
                )
            },
            feedRecommended: { cursor, limit in
                try await client.get(
                    path: "feed/recommended",
                    queryItems: [
                        URLQueryItem(name: "cursor", value: cursor),
                        URLQueryItem(name: "limit", value: "\(limit)")
                    ],
                    as: FeedPage.self
                )
            },
            feedNearby: { city, cursor, limit in
                try await client.get(
                    path: "feed/nearby",
                    queryItems: [
                        URLQueryItem(name: "city", value: city),
                        URLQueryItem(name: "cursor", value: cursor),
                        URLQueryItem(name: "limit", value: "\(limit)")
                    ],
                    as: FeedPage.self
                )
            },
            plazaFeed: { category, cursor, limit in
                try await client.get(
                    path: "plaza/posts",
                    queryItems: [
                        URLQueryItem(name: "category", value: category.serverValue),
                        URLQueryItem(name: "cursor", value: cursor),
                        URLQueryItem(name: "limit", value: "\(limit)")
                    ],
                    as: PlazaFeedPageDTO.self
                )
            },
            receiveOneNote: { city in
                let response = try await client.get(
                    path: "notes/receive",
                    queryItems: [
                        URLQueryItem(name: "city", value: city)
                    ],
                    as: PostResponse.self
                )
                return response.item
            },
            receivedNotes: {
                let response = try await client.get(
                    path: "notes/received",
                    as: ReceivedNotesResponse.self
                )
                return response.items
            },
            createPost: { content, emotion in
                let response = try await client.post(
                    path: "posts",
                    body: CreatePostRequest(content: content, emotion: emotion.rawValue),
                    as: CreatePostResponse.self
                )
                return response.item
            },
            publishPlazaPost: { payload in
                let response = try await client.post(
                    path: "plaza/posts",
                    body: payload,
                    as: PlazaPostResponse.self
                )
                return response.item
            },
            helpPosts: { category, status, mine, includeHidden, cursor, limit in
                try await client.get(
                    path: "help/posts",
                    queryItems: [
                        URLQueryItem(name: "category", value: category),
                        URLQueryItem(name: "status", value: status),
                        URLQueryItem(name: "mine", value: mine ? "true" : "false"),
                        URLQueryItem(name: "includeHidden", value: includeHidden ? "true" : "false"),
                        URLQueryItem(name: "cursor", value: cursor),
                        URLQueryItem(name: "limit", value: "\(limit)")
                    ],
                    as: FeedPage.self
                )
            },
            createHelpPost: { content, appendix, category in
                let response = try await client.post(
                    path: "help/posts",
                    body: CreateHelpPostRequest(content: content, appendix: appendix, category: category),
                    as: CreatePostResponse.self
                )
                return response.item
            },
            updateHelpPostStatus: { postID, status in
                let response = try await client.patch(
                    path: "help/posts/\(postID.uuidString)/status",
                    body: UpdateHelpPostStatusRequest(status: status),
                    as: PostResponse.self
                )
                return response.item
            },
            updateHelpPostVisibility: { postID, hidden in
                let response = try await client.patch(
                    path: "help/posts/\(postID.uuidString)/visibility",
                    body: UpdateHelpPostVisibilityRequest(hidden: hidden),
                    as: PostResponse.self
                )
                return response.item
            },
            commentOnHelpPost: { postID, content in
                let response = try await client.post(
                    path: "help/posts/\(postID.uuidString)/comments",
                    body: CommentRequest(content: content),
                    as: PostResponse.self
                )
                return response.item
            },
            reportHelpPost: { postID, reason in
                let _: ReportResponse = try await client.post(
                    path: "help/reports",
                    body: ReportRequest(postId: postID.uuidString, reason: reason),
                    as: ReportResponse.self
                )
            },
            followUser: { userID in
                try await client.post(
                    path: "users/\(userID.uuidString)/follow",
                    body: EmptyBody(),
                    as: FollowResponse.self
                )
            },
            likePost: { postID in
                let response = try await client.post(
                    path: "posts/\(postID.uuidString)/like",
                    body: EmptyBody(),
                    as: PostResponse.self
                )
                return response.item
            },
            commentOnPost: { postID, content in
                let response = try await client.post(
                    path: "posts/\(postID.uuidString)/comments",
                    body: CommentRequest(content: content),
                    as: PostResponse.self
                )
                return response.item
            },
            reportPost: { postID, reason in
                let _: ReportResponse = try await client.post(
                    path: "reports",
                    body: ReportRequest(postId: postID.uuidString, reason: reason),
                    as: ReportResponse.self
                )
            },
            feedbackSubmissions: {
                let response = try await client.get(
                    path: "feedback/submissions",
                    as: FeedbackSubmissionsResponse.self
                )
                return response.items
            },
            submitFeedback: { kind, detail, context, referenceSummary in
                let _: ReportResponse = try await client.post(
                    path: "feedback/submissions",
                    body: SubmitFeedbackRequest(
                        kind: kind,
                        detail: detail,
                        context: context,
                        referenceSummary: referenceSummary
                    ),
                    as: ReportResponse.self
                )
            },
            conversation: { userID, before, limit in
                try await client.get(
                    path: "contacts/\(userID.uuidString)/messages",
                    queryItems: [
                        URLQueryItem(name: "before", value: before),
                        URLQueryItem(name: "limit", value: "\(limit)")
                    ],
                    as: ContactConversation.self
                )
            },
            sendMessage: { userID, content in
                try await client.post(
                    path: "contacts/\(userID.uuidString)/messages",
                    body: SendMessageRequest(content: content),
                    as: ContactConversation.self
                )
            },
            markInteractionRead: { interactionID in
                let _: InteractionReadResponse = try await client.post(
                    path: "interactions/\(interactionID.uuidString)/read",
                    body: EmptyBody(),
                    as: InteractionReadResponse.self
                )
            },
            uploadProfileAvatar: { data, mimeType, filename in
                let response = try await client.multipart(
                    path: "me/avatar",
                    fileFieldName: "file",
                    filename: filename,
                    mimeType: mimeType,
                    data: data,
                    as: AvatarUploadResponse.self
                )
                return response.avatarUrl
            },
            updateProfile: { avatarSymbol, avatarURL, displayName, tagline, city, age, gender, profileTags in
                try await client.patch(
                    path: "me/profile",
                    body: UpdateProfileRequest(
                        avatarSymbol: avatarSymbol,
                        avatarUrl: avatarURL,
                        displayName: displayName,
                        tagline: tagline,
                        city: city,
                        age: age,
                        gender: gender,
                        profileTags: profileTags
                    ),
                    as: ProfileUpdateResponse.self
                )
            },
            updateContactNickname: { userID, nickname in
                try await client.put(
                    path: "contacts/\(userID.uuidString)/nickname",
                    body: UpdateContactNicknameRequest(nickname: nickname),
                    as: ContactSummary.self
                )
            },
            clientContext: {
                try await client.get(path: "me/client-context", as: ClientContext.self)
            },
            updateClientContext: { payload in
                try await client.patch(
                    path: "me/client-context",
                    body: payload,
                    as: ClientContext.self
                )
            },
            cloneSpace: { includeHidden, limit in
                try await client.get(
                    path: "clone-space",
                    queryItems: [
                        URLQueryItem(name: "includeHidden", value: includeHidden ? "true" : "false"),
                        URLQueryItem(name: "limit", value: "\(limit)")
                    ],
                    as: CloneSpaceSnapshot.self
                )
            },
            updateCloneProfile: { nickname, gender, age, avatarURL, enabled in
                try await client.put(
                    path: "clone-space/profile",
                    body: UpdateCloneProfileRequest(
                        nickname: nickname,
                        gender: gender,
                        age: age,
                        avatarUrl: avatarURL,
                        enabled: enabled
                    ),
                    as: CloneSpaceSnapshot.self
                )
            },
            createCloneNote: { content in
                try await client.post(
                    path: "clone-space/notes",
                    body: CreateCloneNoteRequest(content: content),
                    as: CloneSpaceSnapshot.self
                )
            },
            updateCloneNoteVisibility: { noteID, hidden in
                try await client.patch(
                    path: "clone-space/notes/\(noteID.uuidString)/visibility",
                    body: UpdateCloneNoteVisibilityRequest(hidden: hidden),
                    as: CloneSpaceSnapshot.self
                )
            },
            restoreHiddenCloneNotes: {
                try await client.post(
                    path: "clone-space/notes/restore-hidden",
                    body: EmptyBody(),
                    as: CloneSpaceSnapshot.self
                )
            },
            receiveCloneNote: {
                let response = try await client.get(
                    path: "clone-space/receive",
                    as: ReceivedCloneNoteResponse.self
                )
                return response.item
            },
            receivedCloneNotes: {
                let response = try await client.get(
                    path: "clone-space/received",
                    as: ReceivedCloneNotesResponse.self
                )
                return response.snapshot
            },
            updateCloneReceivedVisibility: { noteID, hidden in
                let response = try await client.patch(
                    path: "clone-space/received/\(noteID.uuidString)/visibility",
                    body: UpdateCloneNoteVisibilityRequest(hidden: hidden),
                    as: ReceivedCloneNotesResponse.self
                )
                return response.snapshot
            },
            restoreHiddenCloneReceivedNotes: {
                let response = try await client.post(
                    path: "clone-space/received/restore-hidden",
                    body: EmptyBody(),
                    as: ReceivedCloneNotesResponse.self
                )
                return response.snapshot
            },
            commentOnCloneNote: { noteID, content in
                let response = try await client.post(
                    path: "clone-space/notes/\(noteID.uuidString)/comments",
                    body: CommentRequest(content: content),
                    as: ReceivedCloneNoteResponse.self
                )
                return response.item
            },
            membershipStatus: {
                try await client.get(path: "membership/status", as: MembershipStatus.self)
            },
            membershipChannelDirectory: { channel, limit in
                try await client.get(
                    path: "membership/channels/\(channel)/users",
                    queryItems: [
                        URLQueryItem(name: "limit", value: "\(limit)")
                    ],
                    as: MembershipChannelDirectory.self
                )
            },
            purchaseMembership: { planCode, source in
                try await client.post(
                    path: "membership/orders",
                    body: PurchaseMembershipRequest(planCode: planCode, source: source),
                    as: MembershipStatus.self
                )
            },
            restoreMembership: {
                try await client.post(
                    path: "membership/restore",
                    body: EmptyBody(),
                    as: MembershipStatus.self
                )
            }
        )
    }()

    static let unavailable = TreeHoleService(
        hostLabel: nil,
        requestCode: { _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        login: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        passwordLogin: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        register: { _, _, _, _, _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        resetPassword: { _, _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        sessionSecurity: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        logout: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        logoutAllSessions: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        revokeDeviceSession: { _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        myProfile: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        bootstrap: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        feedLatest: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        feedRecommended: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        feedNearby: { _, _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        plazaFeed: { _, _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        receiveOneNote: { _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        receivedNotes: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        createPost: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        publishPlazaPost: { _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        helpPosts: { _, _, _, _, _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        createHelpPost: { _, _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        updateHelpPostStatus: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        updateHelpPostVisibility: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        commentOnHelpPost: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        reportHelpPost: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        followUser: { _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        likePost: { _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        commentOnPost: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        reportPost: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        feedbackSubmissions: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        submitFeedback: { _, _, _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        conversation: { _, _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        sendMessage: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        markInteractionRead: { _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        uploadProfileAvatar: { _, _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        updateProfile: { _, _, _, _, _, _, _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        updateContactNickname: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        clientContext: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        updateClientContext: { _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        cloneSpace: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        updateCloneProfile: { _, _, _, _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        createCloneNote: { _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        updateCloneNoteVisibility: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        restoreHiddenCloneNotes: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        receiveCloneNote: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        receivedCloneNotes: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        updateCloneReceivedVisibility: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        restoreHiddenCloneReceivedNotes: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        commentOnCloneNote: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        membershipStatus: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        membershipChannelDirectory: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        purchaseMembership: { _, _ in
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        },
        restoreMembership: {
            throw NSError(
                domain: "JidongAPI",
                code: -1000,
                userInfo: [NSLocalizedDescriptionKey: "客户端未配置可用的接口地址，请先检查 TREEHOLE_API_BASE_URL。"]
            )
        }
    )

    static let mock = TreeHoleService(
        hostLabel: nil,
        requestCode: { _ in
            VerificationCodeResponse(ok: true, message: "验证码已发送", codeHint: "预览模式不会真实发送验证码。")
        },
        login: { phone, _ in
            AuthSession(
                token: "mock_token",
                user: UserSummary(
                    id: MockSeed.currentUser.id,
                    displayName: "用户\(phone.suffix(4))",
                    avatarSymbol: MockSeed.currentUser.avatarSymbol,
                    city: MockSeed.currentUser.city,
                    tagline: MockSeed.currentUser.tagline
                )
            )
        },
        passwordLogin: { identifier, _ in
            AuthSession(
                token: "mock_token",
                user: UserSummary(
                    id: MockSeed.currentUser.id,
                    displayName: identifier.contains("@") ? "邮箱用户" : "账号\(identifier.suffix(min(4, identifier.count)))",
                    avatarSymbol: MockSeed.currentUser.avatarSymbol,
                    city: MockSeed.currentUser.city,
                    tagline: MockSeed.currentUser.tagline
                )
            )
        },
        register: { phone, _, username, _, _, displayName in
            AuthSession(
                token: "mock_token",
                user: UserSummary(
                    id: MockSeed.currentUser.id,
                    displayName: displayName.isEmpty ? username : displayName,
                    avatarSymbol: MockSeed.currentUser.avatarSymbol,
                    city: MockSeed.currentUser.city,
                    tagline: "新账号 \(phone.suffix(4)) 已进入演示模式。"
                )
            )
        },
        resetPassword: { phone, _, _ in
            AuthSession(
                token: "mock_token",
                user: UserSummary(
                    id: MockSeed.currentUser.id,
                    displayName: "用户\(phone.suffix(4))",
                    avatarSymbol: MockSeed.currentUser.avatarSymbol,
                    city: MockSeed.currentUser.city,
                    tagline: "密码已更新，已切回演示模式。"
                )
            )
        },
        sessionSecurity: {
            SessionSecuritySnapshot(
                user: MockSeed.currentUser,
                currentSession: DeviceSessionRecord(
                    deviceID: "mock-device",
                    title: "iPhone · Mock",
                    platform: "ios",
                    locationLabel: MockSeed.currentUser.city,
                    isCurrent: true,
                    notificationsEnabled: true
                ),
                otherSessions: []
            )
        },
        logout: {},
        logoutAllSessions: {},
        revokeDeviceSession: { _ in
            SessionSecuritySnapshot(
                user: MockSeed.currentUser,
                currentSession: DeviceSessionRecord(
                    deviceID: "mock-device",
                    title: "iPhone · Mock",
                    platform: "ios",
                    locationLabel: MockSeed.currentUser.city,
                    isCurrent: true,
                    notificationsEnabled: true
                ),
                otherSessions: []
            )
        },
        myProfile: {
            MeProfileResponse(
                me: MockSeed.currentUser,
                profile: MockSeed.profile,
                account: AccountSnapshot(
                    phoneMasked: "138****8888",
                    username: "mock_user",
                    email: "mock@treehole.local",
                    authProvider: "mock",
                    accountStatus: "active",
                    lastLoginAt: Date()
                ),
                profileCompleted: true
            )
        },
        bootstrap: {
            BootstrapPayload(
                me: MockSeed.currentUser,
                posts: MockSeed.posts,
                interactions: MockSeed.interactions,
                contacts: MockSeed.contacts,
                profile: MockSeed.profile,
                myPosts: MockSeed.posts.filter(\.isMine)
            )
        },
        feedLatest: { cursor, limit in
            mockFeedPage(posts: MockSeed.posts.sorted { $0.createdAt > $1.createdAt }, cursor: cursor, limit: limit)
        },
        feedRecommended: { cursor, limit in
            mockFeedPage(
                posts: MockSeed.posts.sorted { ($0.likeCount + $0.commentCount) > ($1.likeCount + $1.commentCount) },
                cursor: cursor,
                limit: limit
            )
        },
        feedNearby: { city, cursor, limit in
            let targetCity = city?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false ? city! : MockSeed.currentUser.city
            let nearbyPosts = MockSeed.posts.filter { $0.city == targetCity }
            return mockFeedPage(posts: nearbyPosts.sorted { $0.createdAt > $1.createdAt }, cursor: cursor, limit: limit)
        },
        plazaFeed: { category, cursor, limit in
            PlazaMockSeed.page(category: category, cursor: cursor, limit: limit, currentUser: MockSeed.currentUser)
        },
        receiveOneNote: { city in
            let targetCity = city?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false ? city! : MockSeed.currentUser.city
            if let nearby = MockSeed.posts.first(where: { $0.city == targetCity && !$0.isMine }) {
                return nearby
            }
            if let recommended = MockSeed.posts.first(where: { !$0.isMine }) {
                return recommended
            }
            return MockSeed.posts[0]
        },
        receivedNotes: {
            MockSeed.posts
                .filter { !$0.isMine }
                .prefix(2)
                .enumerated()
                .map { index, post in
                    ReceivedNoteEntry(
                        id: UUID(),
                        post: post,
                        receivedAt: .now.addingTimeInterval(Double(index) * -3_600)
                    )
                }
        },
        createPost: { content, emotion in
            Post(
                author: MockSeed.currentUser,
                content: content,
                emotion: emotion,
                createdAt: .now,
                likeCount: 0,
                commentCount: 0,
                isMine: true,
                city: MockSeed.currentUser.city,
                replies: []
            )
        },
        publishPlazaPost: { payload in
            PlazaMockSeed.createPost(payload: payload, currentUser: MockSeed.currentUser)
        },
        helpPosts: { category, status, mine, includeHidden, cursor, limit in
            let source = MockSeed.posts.enumerated().map { index, post in
                let resolvedCategory = category ?? ["personal", "work", "campus", "publicAffairs"][index % 4]
                let resolvedStatus = status ?? (index == 0 ? "resolved" : "open")
                return Post(
                    id: post.id,
                    author: post.author,
                    content: post.content,
                    emotion: post.emotion,
                    createdAt: post.createdAt,
                    likeCount: post.likeCount,
                    commentCount: post.commentCount,
                    isMine: mine ? post.author.id == MockSeed.currentUser.id : post.isMine,
                    isLiked: post.isLiked,
                    isFollowingAuthor: post.isFollowingAuthor,
                    isMutualFollow: post.isMutualFollow,
                    city: post.city,
                    replies: post.replies,
                    channel: "help",
                    helpCategory: resolvedCategory,
                    helpStatus: resolvedStatus,
                    appendix: nil,
                    updatedAt: post.createdAt,
                    isHiddenByAuthor: false
                )
            }
            let filtered = source
                .filter { !mine || $0.author.id == MockSeed.currentUser.id }
                .filter { (category == nil || category?.isEmpty == true) || $0.helpCategory == category }
                .filter { (status == nil || status?.isEmpty == true) || $0.helpStatus == status }
                .filter { includeHidden || !$0.isHiddenByAuthor }
            return mockFeedPage(posts: filtered, cursor: cursor, limit: limit)
        },
        createHelpPost: { content, appendix, category in
            Post(
                author: MockSeed.currentUser,
                content: content,
                emotion: .healing,
                createdAt: .now,
                likeCount: 0,
                commentCount: 0,
                isMine: true,
                city: MockSeed.currentUser.city,
                replies: [],
                channel: "help",
                helpCategory: category,
                helpStatus: "open",
                appendix: appendix.isEmpty ? nil : appendix,
                updatedAt: .now,
                isHiddenByAuthor: false
            )
        },
        updateHelpPostStatus: { postID, status in
            let post = MockSeed.posts.first(where: { $0.id == postID }) ?? MockSeed.posts[0]
            return Post(
                id: postID,
                author: MockSeed.currentUser,
                content: post.content,
                emotion: post.emotion,
                createdAt: post.createdAt,
                likeCount: post.likeCount,
                commentCount: post.commentCount,
                isMine: true,
                isLiked: post.isLiked,
                isFollowingAuthor: post.isFollowingAuthor,
                isMutualFollow: post.isMutualFollow,
                city: MockSeed.currentUser.city,
                replies: post.replies,
                channel: "help",
                helpCategory: "personal",
                helpStatus: status,
                appendix: nil,
                updatedAt: .now,
                isHiddenByAuthor: false
            )
        },
        updateHelpPostVisibility: { postID, hidden in
            let post = MockSeed.posts.first(where: { $0.id == postID }) ?? MockSeed.posts[0]
            return Post(
                id: postID,
                author: MockSeed.currentUser,
                content: post.content,
                emotion: post.emotion,
                createdAt: post.createdAt,
                likeCount: post.likeCount,
                commentCount: post.commentCount,
                isMine: true,
                isLiked: post.isLiked,
                isFollowingAuthor: post.isFollowingAuthor,
                isMutualFollow: post.isMutualFollow,
                city: MockSeed.currentUser.city,
                replies: post.replies,
                channel: "help",
                helpCategory: "personal",
                helpStatus: "open",
                appendix: nil,
                updatedAt: .now,
                isHiddenByAuthor: hidden
            )
        },
        commentOnHelpPost: { postID, content in
            let post = MockSeed.posts.first(where: { $0.id == postID }) ?? MockSeed.posts[0]
            return Post(
                id: postID,
                author: post.author,
                content: post.content,
                emotion: post.emotion,
                createdAt: post.createdAt,
                likeCount: post.likeCount,
                commentCount: post.commentCount + 1,
                isMine: post.isMine,
                isLiked: post.isLiked,
                isFollowingAuthor: post.isFollowingAuthor,
                isMutualFollow: post.isMutualFollow,
                city: post.city,
                replies: [ReplySnippet(authorName: MockSeed.currentUser.displayName, content: content)] + post.replies,
                channel: "help",
                helpCategory: "personal",
                helpStatus: "open",
                appendix: nil,
                updatedAt: .now,
                isHiddenByAuthor: false
            )
        },
        reportHelpPost: { _, _ in },
        followUser: { _ in
            FollowResponse(ok: true, isFollowing: true, isMutualFollow: true, message: "已关注，对方也关注了你。")
        },
        likePost: { postID in
            let post = MockSeed.posts.first(where: { $0.id == postID }) ?? MockSeed.posts[0]
            return Post(
                id: post.id,
                author: post.author,
                content: post.content,
                emotion: post.emotion,
                createdAt: post.createdAt,
                likeCount: post.isLiked ? max(0, post.likeCount - 1) : post.likeCount + 1,
                commentCount: post.commentCount,
                isMine: post.isMine,
                isLiked: !post.isLiked,
                isFollowingAuthor: post.isFollowingAuthor,
                isMutualFollow: post.isMutualFollow,
                city: post.city,
                replies: post.replies
            )
        },
        commentOnPost: { postID, content in
            let post = MockSeed.posts.first(where: { $0.id == postID }) ?? MockSeed.posts[0]
            return Post(
                id: post.id,
                author: post.author,
                content: post.content,
                emotion: post.emotion,
                createdAt: post.createdAt,
                likeCount: post.likeCount,
                commentCount: post.commentCount + 1,
                isMine: post.isMine,
                isLiked: post.isLiked,
                isFollowingAuthor: post.isFollowingAuthor,
                isMutualFollow: post.isMutualFollow,
                city: post.city,
                replies: [ReplySnippet(authorName: MockSeed.currentUser.displayName, content: content)] + post.replies
            )
        },
        reportPost: { _, _ in },
        feedbackSubmissions: { [] },
        submitFeedback: { _, _, _, _ in },
        conversation: { userID, _, _ in
            let contact = MockSeed.contacts.first(where: { $0.user.id == userID }) ?? MockSeed.contacts[0]
            return ContactConversation(
                contact: contact,
                messages: [
                    DirectMessage(sender: contact.user, content: contact.latestNote, createdAt: .now.addingTimeInterval(-1_200), isMine: false),
                    DirectMessage(sender: MockSeed.currentUser, content: "好呀，我们慢慢聊。", createdAt: .now.addingTimeInterval(-600), readAt: .now.addingTimeInterval(-300), isMine: true)
                ],
                newlyReadCount: contact.unreadMessageCount
            )
        },
        sendMessage: { userID, content in
            let contact = MockSeed.contacts.first(where: { $0.user.id == userID }) ?? MockSeed.contacts[0]
            return ContactConversation(
                contact: contact,
                messages: [
                    DirectMessage(sender: contact.user, content: contact.latestNote, createdAt: .now.addingTimeInterval(-1_200), isMine: false),
                    DirectMessage(sender: MockSeed.currentUser, content: content, createdAt: .now, isMine: true)
                ],
                newlyReadCount: 0
            )
        },
        markInteractionRead: { _ in },
        uploadProfileAvatar: { data, _, _ in
            let fileURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("mock-avatar-\(UUID().uuidString).jpg")
            try data.write(to: fileURL, options: [.atomic])
            return fileURL.absoluteString
        },
        updateProfile: { avatarSymbol, avatarURL, displayName, tagline, city, age, gender, profileTags in
            let me = UserSummary(
                id: MockSeed.currentUser.id,
                displayName: displayName,
                avatarSymbol: avatarSymbol,
                avatarURL: avatarURL,
                city: city,
                tagline: tagline,
                age: age,
                gender: gender,
                profileTags: profileTags
            )
            let profile = ProfileSummary(
                displayName: displayName,
                avatarURL: avatarURL,
                tagline: tagline,
                city: city,
                age: age,
                gender: gender,
                profileTags: profileTags,
                joinedLabel: MockSeed.profile.joinedLabel,
                postCount: MockSeed.posts.filter(\.isMine).count,
                followingCount: MockSeed.followingUsers.count,
                followerCount: MockSeed.followerUsers.count,
                contactCount: MockSeed.contacts.count
            )
            return ProfileUpdateResponse(me: me, profile: profile, profileCompleted: true)
        },
        updateContactNickname: { userID, nickname in
            let contact = MockSeed.contacts.first(where: { $0.user.id == userID }) ?? MockSeed.contacts[0]
            let cleanNickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
            return ContactSummary(
                id: contact.id,
                user: contact.user,
                displayName: cleanNickname.isEmpty ? contact.user.displayName : cleanNickname,
                rawDisplayName: contact.user.displayName,
                nickname: cleanNickname.isEmpty ? nil : cleanNickname,
                matchedAtLabel: contact.matchedAtLabel,
                latestNote: contact.latestNote,
                sharedTopic: contact.sharedTopic,
                unreadMessageCount: contact.unreadMessageCount
            )
        },
        clientContext: {
            .empty
        },
        updateClientContext: { payload in
            ClientContext(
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
                lastLocatedAt: (payload.latitude != nil && payload.longitude != nil) ? .now : nil
            )
        },
        cloneSpace: { _, _ in
            mockCloneSnapshot()
        },
        updateCloneProfile: { nickname, gender, age, avatarURL, enabled in
            let defaults = UserDefaults.standard
            defaults.set(enabled, forKey: AppSession.cloneEnabledKey)
            defaults.set(nickname, forKey: AppSession.cloneNicknameKey)
            defaults.set(gender, forKey: AppSession.cloneGenderKey)
            defaults.set(age, forKey: AppSession.cloneAgeKey)
            defaults.set(avatarURL, forKey: AppSession.cloneAvatarURLKey)
            return CloneSpaceSnapshot(
                profile: CloneProfileSummary(
                    enabled: enabled,
                    nickname: nickname,
                    gender: gender,
                    age: age,
                    avatarURL: avatarURL,
                    updatedAt: .now
                ),
                items: JidongCloneStorage.loadNotes(),
                hiddenCount: JidongCloneStorage.hiddenNoteCount()
            )
        },
        createCloneNote: { content in
            let defaults = UserDefaults.standard
            JidongCloneStorage.addNote(content: content)
            defaults.set(content, forKey: AppSession.cloneLatestContentKey)
            defaults.set(Date().timeIntervalSince1970, forKey: AppSession.cloneLatestTimestampKey)
            return mockCloneSnapshot()
        },
        updateCloneNoteVisibility: { noteID, hidden in
            if hidden {
                JidongCloneStorage.hideNote(id: noteID)
            }
            return mockCloneSnapshot()
        },
        restoreHiddenCloneNotes: {
            JidongCloneStorage.restoreHiddenNotes()
            return mockCloneSnapshot()
        },
        receiveCloneNote: {
            let items = mockCloneReceivedNotes()
            guard let first = items.first else {
                throw NSError(domain: "JidongMock", code: 404, userInfo: [NSLocalizedDescriptionKey: "暂时还没有可领取的分身纸条。"])
            }
            return first
        },
        receivedCloneNotes: {
            CloneReceivedInboxSnapshot(items: mockCloneReceivedNotes())
        },
        updateCloneReceivedVisibility: { noteID, hidden in
            if hidden {
                let items = mockCloneReceivedNotes().filter { $0.noteID != noteID }
                return CloneReceivedInboxSnapshot(items: items, hiddenCount: 1)
            }
            return CloneReceivedInboxSnapshot(items: mockCloneReceivedNotes())
        },
        restoreHiddenCloneReceivedNotes: {
            CloneReceivedInboxSnapshot(items: mockCloneReceivedNotes())
        },
        commentOnCloneNote: { noteID, content in
            let cleanContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
            guard cleanContent.count >= 2 else {
                throw NSError(domain: "JidongMock", code: 422, userInfo: [NSLocalizedDescriptionKey: "回应至少 2 个字。"])
            }
            let source = mockCloneReceivedNotes()
            let item = source.first(where: { $0.noteID == noteID }) ?? source.first
            guard let item else {
                throw NSError(domain: "JidongMock", code: 404, userInfo: [NSLocalizedDescriptionKey: "这条分身纸条暂时不可见。"])
            }
            return ReceivedCloneNoteEntry(
                id: item.id,
                noteID: item.noteID,
                author: item.author,
                content: item.content,
                noteCreatedAt: item.noteCreatedAt,
                receivedAt: item.receivedAt,
                commentCount: item.commentCount + 1,
                replies: [ReplySnippet(authorName: "分身回应", content: cleanContent, createdAt: .now)] + item.replies,
                viewerHasCommented: true
            )
        },
        membershipStatus: {
            MembershipStatus(
                tier: UserDefaults.standard.string(forKey: AppSession.membershipTierKey) ?? "free",
                status: "active",
                currentPlanCode: nil,
                startedAt: nil,
                expiresAt: nil,
                latestOrder: nil,
                plans: [
                    MembershipPlan(planCode: "vip_monthly", tier: "monthly", title: "月 VIP", descriptionText: "解锁附近、推荐、无限私信、无限收一条、无限求助、分身", price: 28, currency: "HKD", durationDays: 30, active: true),
                    MembershipPlan(planCode: "vip_lifetime", tier: "lifetime", title: "终身 VIP", descriptionText: "解锁全部频道与分身能力，包含超级推荐", price: 148, currency: "HKD", durationDays: 36500, active: true)
                ]
            )
        },
        membershipChannelDirectory: { channel, limit in
            let allUsers = (MockSeed.followingUsers + MockSeed.followerUsers + MockSeed.contacts.map(\.user))
                .filter { $0.id != MockSeed.currentUser.id }
            let deduplicated = Array(
                Dictionary(grouping: allUsers, by: \.id)
                    .compactMap { $0.value.first }
            )
            let tier = UserDefaults.standard.string(forKey: AppSession.membershipTierKey) ?? "free"
            let locked = switch channel {
            case "online":
                false
            case "nearby", "recommended":
                tier == "free"
            case "super_recommended":
                tier != "lifetime"
            default:
                false
            }
            let sorted: [UserSummary] = switch channel {
            case "nearby":
                deduplicated.filter { $0.city == MockSeed.currentUser.city }
            case "recommended":
                deduplicated.enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element)
            case "super_recommended":
                deduplicated.enumerated().filter { !$0.offset.isMultiple(of: 2) }.map(\.element)
            default:
                deduplicated
            }
            return MembershipChannelDirectory(
                channel: channel,
                tier: tier,
                locked: locked,
                unlockHint: locked ? "当前频道需更高会员权益解锁，演示模式先展示部分预览。" : "当前频道已解锁，可以继续查看完整用户池。",
                items: Array(sorted.prefix(locked ? min(limit, 6) : limit))
            )
        },
        purchaseMembership: { planCode, _ in
            let tier = planCode == "vip_lifetime" ? "lifetime" : "monthly"
            return MembershipStatus(
                tier: tier,
                status: "active",
                currentPlanCode: planCode,
                startedAt: .now,
                expiresAt: tier == "monthly" ? Calendar.current.date(byAdding: .day, value: 30, to: .now) : nil,
                latestOrder: MembershipOrder(
                    id: UUID(),
                    planCode: planCode,
                    tier: tier,
                    status: "paid",
                    amount: tier == "lifetime" ? 148 : 28,
                    currency: "HKD",
                    purchasedAt: .now,
                    expiresAt: tier == "monthly" ? Calendar.current.date(byAdding: .day, value: 30, to: .now) : nil
                ),
                plans: [
                    MembershipPlan(planCode: "vip_monthly", tier: "monthly", title: "月 VIP", descriptionText: "解锁附近、推荐、无限私信、无限收一条、无限求助、分身", price: 28, currency: "HKD", durationDays: 30, active: true),
                    MembershipPlan(planCode: "vip_lifetime", tier: "lifetime", title: "终身 VIP", descriptionText: "解锁全部频道与分身能力，包含超级推荐", price: 148, currency: "HKD", durationDays: 36500, active: true)
                ]
            )
        },
        restoreMembership: {
            let raw = UserDefaults.standard.string(forKey: AppSession.membershipTierKey) ?? "free"
            return MembershipStatus(
                tier: raw,
                status: raw == "free" ? "inactive" : "active",
                currentPlanCode: raw == "lifetime" ? "vip_lifetime" : (raw == "monthly" ? "vip_monthly" : nil),
                startedAt: nil,
                expiresAt: nil,
                latestOrder: nil,
                plans: [
                    MembershipPlan(planCode: "vip_monthly", tier: "monthly", title: "月 VIP", descriptionText: "解锁附近、推荐、无限私信、无限收一条、无限求助、分身", price: 28, currency: "HKD", durationDays: 30, active: true),
                    MembershipPlan(planCode: "vip_lifetime", tier: "lifetime", title: "终身 VIP", descriptionText: "解锁全部频道与分身能力，包含超级推荐", price: 148, currency: "HKD", durationDays: 36500, active: true)
                ]
            )
        }
    )
}

private func mockFeedPage(posts: [Post], cursor: String?, limit: Int) -> FeedPage {
    let normalizedLimit = max(1, min(limit, 50))
    let offset = Int(cursor ?? "") ?? 0
    let pageItems = Array(posts.dropFirst(offset).prefix(normalizedLimit))
    let nextOffset = offset + pageItems.count
    let hasMore = nextOffset < posts.count
    return FeedPage(
        items: pageItems,
        nextCursor: hasMore ? "\(nextOffset)" : nil,
        hasMore: hasMore
    )
}

private func mockCloneSnapshot() -> CloneSpaceSnapshot {
    let defaults = UserDefaults.standard
    let profile = ensureMockCloneProfileSeeded(defaults: defaults)
    return CloneSpaceSnapshot(
        profile: profile,
        items: JidongCloneStorage.loadNotes(),
        hiddenCount: JidongCloneStorage.hiddenNoteCount()
    )
}

private func ensureMockCloneProfileSeeded(defaults: UserDefaults) -> CloneProfileSummary {
    if defaults.object(forKey: AppSession.cloneEnabledKey) == nil {
        defaults.set(true, forKey: AppSession.cloneEnabledKey)
    }
    if defaults.string(forKey: AppSession.cloneNicknameKey) == nil {
        defaults.set("联调演示号", forKey: AppSession.cloneNicknameKey)
    }
    if defaults.string(forKey: AppSession.cloneGenderKey) == nil {
        defaults.set("女", forKey: AppSession.cloneGenderKey)
    }
    if defaults.object(forKey: AppSession.cloneAgeKey) == nil {
        defaults.set(23, forKey: AppSession.cloneAgeKey)
    }

    if JidongCloneStorage.loadNotes().isEmpty && JidongCloneStorage.hiddenNoteCount() == 0 {
        [
            "今天不想在主账号里表现得很稳定，只想承认自己也会在夜里忽然想被认真抱一下。",
            "如果有人也在下班后习惯慢慢散步，我们可以只从一句“今天过得怎么样”开始。",
            "有时候不是想认识很多人，只是想在一个更轻松的身份里，把心事讲完整。"
        ]
        .reversed()
        .forEach { JidongCloneStorage.addNote(content: $0) }
    }

    return CloneProfileSummary(
        enabled: defaults.bool(forKey: AppSession.cloneEnabledKey),
        nickname: defaults.string(forKey: AppSession.cloneNicknameKey) ?? "联调演示号",
        gender: defaults.string(forKey: AppSession.cloneGenderKey) ?? "女",
        age: defaults.object(forKey: AppSession.cloneAgeKey) as? Int ?? 23,
        avatarURL: defaults.string(forKey: AppSession.cloneAvatarURLKey),
        updatedAt: nil
    )
}

private func mockCloneReceivedNotes() -> [ReceivedCloneNoteEntry] {
    let authors = Array(
        Dictionary(
            grouping: MockSeed.followerUsers + MockSeed.followingUsers + MockSeed.contacts.map(\.user),
            by: \.id
        ).compactMap { $0.value.first }
    )
        .filter { $0.id != MockSeed.currentUser.id }

    let phrases = [
        "今天突然很想找个人认真听我说说最近的事。",
        "主账号里不太敢发，但这会儿真的想把情绪讲出来。",
        "白天撑得还行，到了晚上就有点想在悸动里说说话。"
    ]

    return authors.prefix(6).enumerated().map { index, author in
        ReceivedCloneNoteEntry(
            id: UUID(),
            noteID: UUID(),
            author: CloneAuthorSummary(
                userID: author.id,
                nickname: author.displayName,
                gender: author.gender,
                age: author.age,
                avatarURL: author.avatarURL
            ),
            content: phrases[index % phrases.count],
            noteCreatedAt: .now.addingTimeInterval(Double(-1_800 * (index + 1))),
            receivedAt: .now.addingTimeInterval(Double(-600 * index)),
            commentCount: index % 3,
            replies: index.isMultiple(of: 2)
                ? [ReplySnippet(authorName: "夜色", content: "我有认真看到，也谢谢你愿意说出来。", createdAt: .now.addingTimeInterval(Double(-420 * (index + 1))))]
                : [],
            viewerHasCommented: index % 3 == 2
        )
    }
}

private struct EmptyBody: Encodable {}

private struct RequestCodeRequest: Encodable {
    let phone: String
}

private struct LoginRequest: Encodable {
    let phone: String
    let code: String
}

private struct PasswordLoginRequest: Encodable {
    let identifier: String
    let password: String
}

private struct RegisterAccountRequest: Encodable {
    let phone: String
    let code: String
    let username: String
    let email: String?
    let password: String
    let displayName: String
}

private struct ResetPasswordRequest: Encodable {
    let phone: String
    let code: String
    let newPassword: String
}

private struct CommentRequest: Encodable {
    let content: String
}

private struct ReceivedCloneNoteResponse: Decodable {
    let item: ReceivedCloneNoteEntry
}

private struct ReceivedCloneNotesResponse: Decodable {
    let snapshot: CloneReceivedInboxSnapshot

    private enum CodingKeys: String, CodingKey {
        case items
        case hiddenCount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let items = try container.decodeIfPresent([ReceivedCloneNoteEntry].self, forKey: .items) ?? []
        let hiddenCount = try container.decodeIfPresent(Int.self, forKey: .hiddenCount) ?? 0
        snapshot = CloneReceivedInboxSnapshot(items: items, hiddenCount: hiddenCount)
    }
}

private struct ReportRequest: Encodable {
    let postId: String
    let reason: String
}

private struct SubmitFeedbackRequest: Encodable {
    let kind: String
    let detail: String
    let context: String
    let referenceSummary: String?
}

private struct SendMessageRequest: Encodable {
    let content: String
}

private struct UpdateProfileRequest: Encodable {
    let avatarSymbol: String
    let avatarUrl: String?
    let displayName: String
    let tagline: String
    let city: String
    let age: Int
    let gender: String
    let profileTags: [String]
}

private struct UpdateContactNicknameRequest: Encodable {
    let nickname: String
}

struct ClientContextUpdateRequestPayload: Encodable {
    let deviceId: String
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
}

private struct PurchaseMembershipRequest: Encodable {
    let planCode: String
    let source: String
}

private struct UpdateCloneProfileRequest: Encodable {
    let nickname: String
    let gender: String
    let age: Int
    let avatarUrl: String?
    let enabled: Bool
}

private struct CreateCloneNoteRequest: Encodable {
    let content: String
}

private struct UpdateCloneNoteVisibilityRequest: Encodable {
    let hidden: Bool
}

private struct PostResponse: Decodable {
    let item: Post
}

private struct PlazaPostResponse: Decodable {
    let item: PlazaPostDTO
}

private struct ReportResponse: Decodable {
    let ok: Bool
    let message: String
}

private struct OperationStatusResponse: Decodable {
    let ok: Bool
}

private struct FeedbackSubmissionsResponse: Decodable {
    let items: [FeedbackSubmissionRecord]
}

private struct InteractionReadResponse: Decodable {
    let ok: Bool
}

private struct AvatarUploadResponse: Decodable {
    let avatarUrl: String
}

private struct CreatePostRequest: Encodable {
    let content: String
    let emotion: String
}

private struct CreateHelpPostRequest: Encodable {
    let content: String
    let appendix: String
    let category: String
}

private struct UpdateHelpPostStatusRequest: Encodable {
    let status: String
}

private struct UpdateHelpPostVisibilityRequest: Encodable {
    let hidden: Bool
}

private struct CreatePostResponse: Decodable {
    let item: Post
}

private struct ReceivedNotesResponse: Decodable {
    let items: [ReceivedNoteEntry]
}

private struct APIErrorPayload: Decodable {
    let error: String?
    let message: String?
}

private struct TreeHoleAPIClient {
    let baseURL: URL
    let session: URLSession = .shared

    func get<Response: Decodable>(path: String, queryItems: [URLQueryItem] = [], as: Response.Type) async throws -> Response {
        let request = try makeRequest(path: path, method: "GET", queryItems: queryItems)
        let (data, response) = try await session.data(for: request)
        try ensureSuccess(response: response, data: data)
        return try decoder.decode(Response.self, from: data)
    }

    func post<Body: Encodable, Response: Decodable>(path: String, body: Body, as: Response.Type) async throws -> Response {
        var request = try makeRequest(path: path, method: "POST")
        request.httpBody = try JSONEncoder().encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let (data, response) = try await session.data(for: request)
        try ensureSuccess(response: response, data: data)
        return try decoder.decode(Response.self, from: data)
    }

    func patch<Body: Encodable, Response: Decodable>(path: String, body: Body, as: Response.Type) async throws -> Response {
        var request = try makeRequest(path: path, method: "PATCH")
        request.httpBody = try JSONEncoder().encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let (data, response) = try await session.data(for: request)
        try ensureSuccess(response: response, data: data)
        return try decoder.decode(Response.self, from: data)
    }

    func put<Body: Encodable, Response: Decodable>(path: String, body: Body, as: Response.Type) async throws -> Response {
        var request = try makeRequest(path: path, method: "PUT")
        request.httpBody = try JSONEncoder().encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let (data, response) = try await session.data(for: request)
        try ensureSuccess(response: response, data: data)
        return try decoder.decode(Response.self, from: data)
    }

    func multipart<Response: Decodable>(
        path: String,
        fileFieldName: String,
        filename: String,
        mimeType: String,
        data: Data,
        as: Response.Type
    ) async throws -> Response {
        let boundary = "Boundary-\(UUID().uuidString)"
        var request = try makeRequest(path: path, method: "POST")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = multipartBody(
            boundary: boundary,
            fileFieldName: fileFieldName,
            filename: filename,
            mimeType: mimeType,
            data: data
        )
        let (data, response) = try await session.data(for: request)
        try ensureSuccess(response: response, data: data)
        return try decoder.decode(Response.self, from: data)
    }

    private func makeRequest(path: String, method: String, queryItems: [URLQueryItem] = []) throws -> URLRequest {
        guard var components = URLComponents(url: URL(string: path, relativeTo: baseURL)?.absoluteURL ?? baseURL, resolvingAgainstBaseURL: true) else {
            throw URLError(.badURL)
        }
        if !queryItems.isEmpty {
            components.queryItems = queryItems.compactMap { item in
                guard let value = item.value, !value.isEmpty else { return nil }
                return item
            }
        }
        guard let url = components.url else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 10

        if let token = AppSession.authToken, !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        return request
    }

    private func ensureSuccess(response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode) else {
            let message = bestErrorMessage(from: data)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 1
            throw NSError(domain: "JidongAPI", code: code, userInfo: [NSLocalizedDescriptionKey: message])
        }
    }

    private func bestErrorMessage(from data: Data) -> String {
        if let payload = try? JSONDecoder().decode(APIErrorPayload.self, from: data),
           let message = payload.message,
           !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return message
        }

        if let message = String(data: data, encoding: .utf8),
           !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return message
        }

        return "Unknown server error"
    }

    private func multipartBody(
        boundary: String,
        fileFieldName: String,
        filename: String,
        mimeType: String,
        data: Data
    ) -> Data {
        var body = Data()
        body.append(contentsOf: "--\(boundary)\r\n".utf8)
        body.append(contentsOf: "Content-Disposition: form-data; name=\"\(fileFieldName)\"; filename=\"\(filename)\"\r\n".utf8)
        body.append(contentsOf: "Content-Type: \(mimeType)\r\n\r\n".utf8)
        body.append(data)
        body.append(contentsOf: "\r\n--\(boundary)--\r\n".utf8)
        return body
    }

    private var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

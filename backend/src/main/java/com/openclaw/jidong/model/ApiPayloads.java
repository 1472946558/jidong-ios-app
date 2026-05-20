package com.openclaw.jidong.model;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class ApiPayloads {
    private ApiPayloads() {}

    public record UserSummaryPayload(
        UUID id,
        String displayName,
        String avatarSymbol,
        String avatarUrl,
        String city,
        String tagline,
        Integer age,
        String gender,
        List<String> profileTags
    ) {}

    public record ReplySnippetPayload(
        UUID id,
        String authorName,
        String content,
        Instant createdAt
    ) {}

    public record PostPayload(
        UUID id,
        UserSummaryPayload author,
        String content,
        String emotion,
        Instant createdAt,
        int likeCount,
        int commentCount,
        boolean isMine,
        boolean isLiked,
        boolean isFollowingAuthor,
        boolean isMutualFollow,
        String city,
        List<ReplySnippetPayload> replies,
        String channel,
        String helpCategory,
        String helpStatus,
        String appendix,
        Instant updatedAt,
        boolean isHiddenByAuthor
    ) {}

    public record InteractionPayload(
        UUID id,
        String kind,
        String title,
        String detail,
        Instant createdAt,
        boolean isUnread,
        UUID relatedPostId,
        UUID relatedUserId
    ) {}

    public record ContactPayload(
        UUID id,
        UserSummaryPayload user,
        String displayName,
        String rawDisplayName,
        String nickname,
        String matchedAtLabel,
        String latestNote,
        String sharedTopic,
        int unreadMessageCount
    ) {}

    public record DirectMessagePayload(
        UUID id,
        UserSummaryPayload sender,
        String content,
        Instant createdAt,
        Instant readAt,
        boolean isMine
    ) {}

    public record ConversationPayload(
        ContactPayload contact,
        List<DirectMessagePayload> messages,
        String nextCursor,
        boolean hasOlder,
        int newlyReadCount
    ) {}

    public record ProfilePayload(
        String displayName,
        String avatarUrl,
        String tagline,
        String city,
        Integer age,
        String gender,
        List<String> profileTags,
        String joinedLabel,
        int postCount,
        int followingCount,
        int followerCount,
        int contactCount
    ) {}

    public record ClientContextPayload(
        String deviceId,
        String platform,
        String appVersion,
        String locationPermission,
        String notificationPermission,
        String photoPermission,
        String cameraPermission,
        Double latitude,
        Double longitude,
        Integer locationAccuracyMeters,
        String citySnapshot,
        String pushToken,
        Instant lastLocatedAt
    ) {}

    public record MembershipPlanPayload(
        String planCode,
        String tier,
        String title,
        String descriptionText,
        double price,
        String currency,
        int durationDays,
        boolean active
    ) {}

    public record MembershipOrderPayload(
        UUID id,
        String planCode,
        String tier,
        String status,
        double amount,
        String currency,
        Instant purchasedAt,
        Instant expiresAt
    ) {}

    public record MembershipStatusPayload(
        String tier,
        String status,
        String currentPlanCode,
        Instant startedAt,
        Instant expiresAt,
        MembershipOrderPayload latestOrder,
        List<MembershipPlanPayload> plans
    ) {}

    public record MembershipChannelDirectoryPayload(
        String channel,
        String tier,
        boolean locked,
        String unlockHint,
        List<UserSummaryPayload> items
    ) {}

    public record CloneProfilePayload(
        boolean enabled,
        String nickname,
        String gender,
        Integer age,
        String avatarUrl,
        Instant updatedAt
    ) {}

    public record CloneNotePayload(
        UUID id,
        String content,
        Instant createdAt
    ) {}

    public record CloneAuthorPayload(
        UUID userId,
        String nickname,
        String gender,
        Integer age,
        String avatarUrl
    ) {}

    public record CloneReceivedNotePayload(
        UUID id,
        UUID noteId,
        CloneAuthorPayload author,
        String content,
        Instant noteCreatedAt,
        Instant receivedAt,
        int commentCount,
        List<ReplySnippetPayload> replies,
        boolean viewerHasCommented
    ) {}

    public record CloneReceivedNotesPayload(
        List<CloneReceivedNotePayload> items,
        int hiddenCount
    ) {}

    public record CloneReceivedEnvelope(
        CloneReceivedNotePayload item
    ) {}

    public record CloneSpacePayload(
        CloneProfilePayload profile,
        List<CloneNotePayload> items,
        int hiddenCount
    ) {}

    public record BootstrapPayload(
        UserSummaryPayload me,
        List<PostPayload> posts,
        List<InteractionPayload> interactions,
        List<ContactPayload> contacts,
        ProfilePayload profile,
        List<PostPayload> myPosts
    ) {}

    public record FeedPagePayload(
        List<PostPayload> items,
        String nextCursor,
        boolean hasMore
    ) {}

    public record PlazaPostPayload(
        UUID id,
        UserSummaryPayload author,
        String category,
        String title,
        String content,
        List<String> imageUrls,
        List<String> tags,
        Instant createdAt,
        String city,
        boolean isMine
    ) {}

    public record PlazaFeedPagePayload(
        List<PlazaPostPayload> items,
        String nextCursor,
        boolean hasMore
    ) {}

    public record PlazaPostEnvelope(
        PlazaPostPayload item
    ) {}

    public record ReceivedNotePayload(
        UUID id,
        PostPayload post,
        Instant receivedAt
    ) {}

    public record ReceivedNotesPayload(
        List<ReceivedNotePayload> items
    ) {}

    public record VerificationCodePayload(
        boolean ok,
        String message,
        String codeHint
    ) {}

    public record DeviceSessionPayload(
        UUID id,
        String deviceId,
        String title,
        String platform,
        String locationLabel,
        Instant createdAt,
        Instant lastSeenAt,
        boolean isCurrent,
        boolean notificationsEnabled,
        String riskNote
    ) {}

    public record SessionSecurityPayload(
        UserSummaryPayload user,
        DeviceSessionPayload currentSession,
        List<DeviceSessionPayload> otherSessions
    ) {}

    public record AuthSessionPayload(
        String token,
        String tokenType,
        Instant issuedAt,
        Instant expiresAt,
        boolean profileCompleted,
        String authProvider,
        UserSummaryPayload user,
        ProfilePayload profile
    ) {}

    public record OperationStatusPayload(
        boolean ok
    ) {}

    public record AccountPayload(
        String phoneMasked,
        String username,
        String email,
        String authProvider,
        String accountStatus,
        Instant lastLoginAt
    ) {}

    public record MeProfilePayload(
        UserSummaryPayload me,
        ProfilePayload profile,
        AccountPayload account,
        boolean profileCompleted
    ) {}

    public record ProfileUpdatePayload(
        UserSummaryPayload me,
        ProfilePayload profile,
        boolean profileCompleted
    ) {}

    public record AvatarUploadPayload(
        String avatarUrl
    ) {}

    public record PostEnvelope(
        PostPayload item
    ) {}

    public record ReportPayload(
        boolean ok,
        String message,
        String targetType,
        UUID targetId,
        String status
    ) {}

    public record PhraseSectionPayload(
        String key,
        String title
    ) {}

    public record PhrasePayload(
        String id,
        String section,
        String content,
        String hint
    ) {}

    public record PhrasesPayload(
        List<PhraseSectionPayload> sections,
        List<PhrasePayload> items
    ) {}

    public record FeedbackSubmissionPayload(
        UUID id,
        UUID userId,
        String displayName,
        String kind,
        String detail,
        String context,
        String referenceSummary,
        Instant createdAt,
        String status,
        Instant statusUpdatedAt
    ) {}

    public record FeedbackSubmissionsPayload(
        List<FeedbackSubmissionPayload> items
    ) {}

    public record FollowPayload(
        boolean ok,
        boolean isFollowing,
        boolean isMutualFollow,
        String message
    ) {}

    public record InteractionReadPayload(
        boolean ok
    ) {}

    public record HealthPayload(
        boolean ok,
        String service,
        String database,
        Instant now,
        int persistedPosts,
        int registeredUsers,
        int mutualContacts,
        int openReports
    ) {}

    public record RequestCodeRequest(
        String phone
    ) {}

    public record LoginRequest(
        String phone,
        String code
    ) {}

    public record PasswordLoginRequest(
        String identifier,
        String password
    ) {}

    public record RegisterAccountRequest(
        String phone,
        String code,
        String username,
        String email,
        String password,
        String displayName
    ) {}

    public record ResetPasswordRequest(
        String phone,
        String code,
        String newPassword
    ) {}

    public record CreatePostRequest(
        String content,
        String emotion
    ) {}

    public record CreatePlazaPostRequest(
        String category,
        String title,
        String content,
        List<String> imageUrls,
        List<String> tags
    ) {}

    public record CreateHelpPostRequest(
        String content,
        String appendix,
        String category
    ) {}

    public record UpdateHelpPostStatusRequest(
        String status
    ) {}

    public record UpdateHelpPostVisibilityRequest(
        boolean hidden
    ) {}

    public record CommentRequest(
        String content
    ) {}

    public record SendMessageRequest(
        String content
    ) {}

    public record ReportRequest(
        String postId,
        String reason
    ) {}

    public record SubmitFeedbackRequest(
        String kind,
        String detail,
        String context,
        String referenceSummary
    ) {}

    public record UpdateProfileRequest(
        String avatarSymbol,
        String avatarUrl,
        String displayName,
        String tagline,
        String city,
        Integer age,
        String gender,
        List<String> profileTags
    ) {}

    public record UpdateContactNicknameRequest(
        String nickname
    ) {}

    public record ClientContextUpdateRequest(
        String deviceId,
        String platform,
        String appVersion,
        String locationPermission,
        String notificationPermission,
        String photoPermission,
        String cameraPermission,
        Double latitude,
        Double longitude,
        Integer locationAccuracyMeters,
        String citySnapshot,
        String pushToken
    ) {}

    public record PurchaseMembershipRequest(
        String planCode,
        String source
    ) {}

    public record UpdateCloneProfileRequest(
        String nickname,
        String gender,
        Integer age,
        String avatarUrl,
        Boolean enabled
    ) {}

    public record CreateCloneNoteRequest(
        String content
    ) {}

    public record UpdateCloneNoteVisibilityRequest(
        boolean hidden
    ) {}
}

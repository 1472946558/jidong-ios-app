import Foundation

enum AppSession {
    static let phoneKey = "jidong.phone"
    static let authTokenKey = "treehole.authToken"
    static let profileDraftKey = "jidong.profileDraft"
    static let contactNicknamesKey = "jidong.contactNicknames"
    static let contactStateOverridesKey = "jidong.contactStateOverrides"
    static let helpPostIDsKey = "jidong.helpPostIDs"
    static let hiddenHelpPostIDsKey = "jidong.hiddenHelpPostIDs"
    static let resolvedHelpPostIDsKey = "jidong.resolvedHelpPostIDs"
    static let seenHelpCommentCountsKey = "jidong.help.seenCommentCounts"
    static let hiddenWhisperPostIDsKey = "jidong.hiddenWhisperPostIDs"
    static let dismissedReceivedPostIDsKey = "jidong.dismissedReceivedPostIDs"
    static let deleteAccountRequestsKey = "jidong.deleteAccountRequests"
    static let feedbackSubmissionsKey = "jidong.feedbackSubmissions"
    static let membershipActivityKey = "jidong.membershipActivity"
    static let membershipTierKey = "jidong.membership.tier"
    static let clientContextKey = "jidong.clientContext"
    static let notificationPreferencesKey = "jidong.notificationPreferences"
    static let blockedUsersKey = "jidong.blockedUsers"
    static let deviceSessionsKey = "jidong.deviceSessions"
    static let whisperDraftKey = "jidong.treehole.whisperDraft"
    static let cloneEnabledKey = "jidong.clone.enabled"
    static let cloneNicknameKey = "jidong.clone.nickname"
    static let cloneGenderKey = "jidong.clone.gender"
    static let cloneAgeKey = "jidong.clone.age"
    static let cloneAvatarURLKey = "jidong.clone.avatarUrl"
    static let cloneLatestContentKey = "jidong.clone.latestContent"
    static let cloneLatestTimestampKey = "jidong.clone.latestTimestamp"
    static let dismissedCloneReceivedNoteIDsKey = "jidong.clone.dismissedReceivedNoteIDs"
    static let repliedCloneReceivedNoteIDsKey = "jidong.clone.repliedReceivedNoteIDs"
    static let seenCloneReplyCountsKey = "jidong.clone.seenReplyCounts"
    static let deviceIDKey = "jidong.deviceID"
    static let onboardingProfileCompletedKey = "jidong.onboarding.profileCompleted"
    static let onboardingLocationReviewedKey = "jidong.onboarding.locationReviewed"
    static let onboardingNotificationReviewedKey = "jidong.onboarding.notificationReviewed"
    static let deferredLocationPermissionPromptKey = "jidong.permissions.location.deferredPrompt"
    static let deferredNotificationPermissionPromptKey = "jidong.permissions.notification.deferredPrompt"

    static var authToken: String? {
        UserDefaults.standard.string(forKey: authTokenKey)
    }

    static var deviceID: String {
        let defaults = UserDefaults.standard
        if let existing = defaults.string(forKey: deviceIDKey), !existing.isEmpty {
            return existing
        }
        let generated = UUID().uuidString
        defaults.set(generated, forKey: deviceIDKey)
        return generated
    }
}

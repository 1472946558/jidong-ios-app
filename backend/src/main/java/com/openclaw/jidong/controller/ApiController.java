package com.openclaw.jidong.controller;

import com.openclaw.jidong.model.ApiPayloads.AuthSessionPayload;
import com.openclaw.jidong.model.ApiPayloads.AvatarUploadPayload;
import com.openclaw.jidong.model.ApiPayloads.BootstrapPayload;
import com.openclaw.jidong.model.ApiPayloads.CommentRequest;
import com.openclaw.jidong.model.ApiPayloads.ConversationPayload;
import com.openclaw.jidong.model.ApiPayloads.ClientContextPayload;
import com.openclaw.jidong.model.ApiPayloads.ClientContextUpdateRequest;
import com.openclaw.jidong.model.ApiPayloads.CloneReceivedEnvelope;
import com.openclaw.jidong.model.ApiPayloads.CloneReceivedNotesPayload;
import com.openclaw.jidong.model.ApiPayloads.CloneSpacePayload;
import com.openclaw.jidong.model.ApiPayloads.CreateCloneNoteRequest;
import com.openclaw.jidong.model.ApiPayloads.CreatePlazaPostRequest;
import com.openclaw.jidong.model.ApiPayloads.CreatePostRequest;
import com.openclaw.jidong.model.ApiPayloads.CreateHelpPostRequest;
import com.openclaw.jidong.model.ApiPayloads.FeedPagePayload;
import com.openclaw.jidong.model.ApiPayloads.FeedbackSubmissionsPayload;
import com.openclaw.jidong.model.ApiPayloads.FollowPayload;
import com.openclaw.jidong.model.ApiPayloads.InteractionReadPayload;
import com.openclaw.jidong.model.ApiPayloads.LoginRequest;
import com.openclaw.jidong.model.ApiPayloads.MeProfilePayload;
import com.openclaw.jidong.model.ApiPayloads.MembershipChannelDirectoryPayload;
import com.openclaw.jidong.model.ApiPayloads.OperationStatusPayload;
import com.openclaw.jidong.model.ApiPayloads.PasswordLoginRequest;
import com.openclaw.jidong.model.ApiPayloads.PhrasesPayload;
import com.openclaw.jidong.model.ApiPayloads.PlazaFeedPagePayload;
import com.openclaw.jidong.model.ApiPayloads.PlazaPostEnvelope;
import com.openclaw.jidong.model.ApiPayloads.PostEnvelope;
import com.openclaw.jidong.model.ApiPayloads.ProfileUpdatePayload;
import com.openclaw.jidong.model.ApiPayloads.MembershipStatusPayload;
import com.openclaw.jidong.model.ApiPayloads.PurchaseMembershipRequest;
import com.openclaw.jidong.model.ApiPayloads.RegisterAccountRequest;
import com.openclaw.jidong.model.ApiPayloads.ReportPayload;
import com.openclaw.jidong.model.ApiPayloads.ReportRequest;
import com.openclaw.jidong.model.ApiPayloads.ReceivedNotesPayload;
import com.openclaw.jidong.model.ApiPayloads.ResetPasswordRequest;
import com.openclaw.jidong.model.ApiPayloads.RequestCodeRequest;
import com.openclaw.jidong.model.ApiPayloads.SessionSecurityPayload;
import com.openclaw.jidong.model.ApiPayloads.SendMessageRequest;
import com.openclaw.jidong.model.ApiPayloads.SubmitFeedbackRequest;
import com.openclaw.jidong.model.ApiPayloads.UpdateHelpPostStatusRequest;
import com.openclaw.jidong.model.ApiPayloads.UpdateHelpPostVisibilityRequest;
import com.openclaw.jidong.model.ApiPayloads.UpdateContactNicknameRequest;
import com.openclaw.jidong.model.ApiPayloads.UpdateCloneNoteVisibilityRequest;
import com.openclaw.jidong.model.ApiPayloads.UpdateCloneProfileRequest;
import com.openclaw.jidong.model.ApiPayloads.UpdateProfileRequest;
import com.openclaw.jidong.model.ApiPayloads.VerificationCodePayload;
import com.openclaw.jidong.service.JidongService;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("${app.api-prefix:/api/v1}")
public class ApiController {
    private final JidongService service;

    public ApiController(JidongService service) {
        this.service = service;
    }

    @GetMapping("/bootstrap")
    public BootstrapPayload bootstrap(@RequestHeader(name = "Authorization", required = false) String authorization) {
        return service.bootstrap(authorization);
    }

    @GetMapping("/feed/latest")
    public FeedPagePayload latestFeed(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestParam(name = "cursor", required = false) String cursor,
        @RequestParam(name = "limit", defaultValue = "20") int limit
    ) {
        return service.feedLatest(authorization, cursor, limit);
    }

    @GetMapping("/feed/recommended")
    public FeedPagePayload recommendedFeed(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestParam(name = "cursor", required = false) String cursor,
        @RequestParam(name = "limit", defaultValue = "20") int limit
    ) {
        return service.feedRecommended(authorization, cursor, limit);
    }

    @GetMapping("/feed/nearby")
    public FeedPagePayload nearbyFeed(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestParam(name = "city", required = false) String city,
        @RequestParam(name = "cursor", required = false) String cursor,
        @RequestParam(name = "limit", defaultValue = "20") int limit
    ) {
        return service.feedNearby(authorization, city, cursor, limit);
    }

    @GetMapping("/notes/receive")
    public PostEnvelope receiveOneNote(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestParam(name = "city", required = false) String city
    ) {
        return new PostEnvelope(service.receiveOneNote(authorization, city));
    }

    @GetMapping("/notes/received")
    public ReceivedNotesPayload receivedNotes(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return service.listReceivedNotes(authorization);
    }

    @PostMapping("/auth/request-code")
    public VerificationCodePayload requestCode(@RequestBody RequestCodeRequest request) {
        return service.requestCode(request.phone());
    }

    @PostMapping("/auth/login")
    public AuthSessionPayload login(@RequestBody LoginRequest request) {
        return service.login(request.phone(), request.code());
    }

    @PostMapping("/auth/password-login")
    public AuthSessionPayload passwordLogin(@RequestBody PasswordLoginRequest request) {
        return service.passwordLogin(request.identifier(), request.password());
    }

    @PostMapping("/auth/register")
    @ResponseStatus(HttpStatus.CREATED)
    public AuthSessionPayload register(@RequestBody RegisterAccountRequest request) {
        return service.registerAccount(
            request.phone(),
            request.code(),
            request.username(),
            request.email(),
            request.password(),
            request.displayName()
        );
    }

    @PostMapping("/auth/reset-password")
    public AuthSessionPayload resetPassword(@RequestBody ResetPasswordRequest request) {
        return service.resetPassword(request.phone(), request.code(), request.newPassword());
    }

    @GetMapping("/auth/session")
    public SessionSecurityPayload sessionSecurity(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return service.sessionSecurity(authorization);
    }

    @PostMapping("/auth/logout")
    public OperationStatusPayload logout(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return service.logout(authorization);
    }

    @PostMapping("/auth/logout-all")
    public OperationStatusPayload logoutAll(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return service.logoutAll(authorization);
    }

    @PostMapping("/auth/devices/{sessionId}/revoke")
    public SessionSecurityPayload revokeDeviceSession(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID sessionId
    ) {
        return service.revokeDeviceSession(authorization, sessionId);
    }

    @GetMapping("/membership/status")
    public MembershipStatusPayload membershipStatus(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return service.membershipStatus(authorization);
    }

    @GetMapping("/membership/channels/{channel}/users")
    public MembershipChannelDirectoryPayload membershipChannelDirectory(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable String channel,
        @RequestParam(name = "limit", defaultValue = "24") int limit
    ) {
        return service.membershipChannelDirectory(authorization, channel, limit);
    }

    @PostMapping("/membership/orders")
    public MembershipStatusPayload purchaseMembership(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestBody PurchaseMembershipRequest request
    ) {
        return service.purchaseMembership(authorization, request.planCode(), request.source());
    }

    @PostMapping("/membership/restore")
    public MembershipStatusPayload restoreMembership(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return service.restoreMembership(authorization);
    }

    @PatchMapping("/me/profile")
    public ProfileUpdatePayload updateProfile(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestBody UpdateProfileRequest request
    ) {
        return service.updateProfile(
            authorization,
            request.avatarSymbol(),
            request.avatarUrl(),
            request.displayName(),
            request.tagline(),
            request.city(),
            request.age(),
            request.gender(),
            request.profileTags()
        );
    }

    @GetMapping("/me/profile")
    public MeProfilePayload myProfile(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return service.getMyProfile(authorization);
    }

    @GetMapping("/me/client-context")
    public ClientContextPayload clientContext(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return service.getClientContext(authorization);
    }

    @PatchMapping("/me/client-context")
    public ClientContextPayload updateClientContext(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestBody ClientContextUpdateRequest request
    ) {
        return service.updateClientContext(
            authorization,
            request.deviceId(),
            request.platform(),
            request.appVersion(),
            request.locationPermission(),
            request.notificationPermission(),
            request.photoPermission(),
            request.cameraPermission(),
            request.latitude(),
            request.longitude(),
            request.locationAccuracyMeters(),
            request.citySnapshot(),
            request.pushToken()
        );
    }

    @GetMapping("/clone-space")
    public CloneSpacePayload cloneSpace(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestParam(name = "includeHidden", defaultValue = "false") boolean includeHidden,
        @RequestParam(name = "limit", defaultValue = "50") int limit
    ) {
        return service.cloneSpace(authorization, includeHidden, limit);
    }

    @PutMapping("/clone-space/profile")
    public CloneSpacePayload updateCloneProfile(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestBody UpdateCloneProfileRequest request
    ) {
        return service.updateCloneProfile(
            authorization,
            request.nickname(),
            request.gender(),
            request.age(),
            request.avatarUrl(),
            request.enabled()
        );
    }

    @PostMapping("/clone-space/notes")
    @ResponseStatus(HttpStatus.CREATED)
    public CloneSpacePayload createCloneNote(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestBody CreateCloneNoteRequest request
    ) {
        return service.createCloneNote(authorization, request.content());
    }

    @PatchMapping("/clone-space/notes/{noteId}/visibility")
    public CloneSpacePayload updateCloneNoteVisibility(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID noteId,
        @RequestBody UpdateCloneNoteVisibilityRequest request
    ) {
        return service.updateCloneNoteVisibility(authorization, noteId, request.hidden());
    }

    @PostMapping("/clone-space/notes/restore-hidden")
    public CloneSpacePayload restoreHiddenCloneNotes(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return service.restoreHiddenCloneNotes(authorization);
    }

    @GetMapping("/clone-space/receive")
    public CloneReceivedEnvelope receiveCloneNote(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return new CloneReceivedEnvelope(service.receiveCloneNote(authorization));
    }

    @GetMapping("/clone-space/received")
    public CloneReceivedNotesPayload receivedCloneNotes(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return service.listReceivedCloneNotes(authorization);
    }

    @PatchMapping("/clone-space/received/{noteId}/visibility")
    public CloneReceivedNotesPayload updateCloneReceivedVisibility(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID noteId,
        @RequestBody UpdateCloneNoteVisibilityRequest request
    ) {
        return service.updateCloneReceivedVisibility(authorization, noteId, request.hidden());
    }

    @PostMapping("/clone-space/received/restore-hidden")
    public CloneReceivedNotesPayload restoreHiddenCloneReceivedNotes(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return service.restoreHiddenCloneReceivedNotes(authorization);
    }

    @PostMapping("/clone-space/notes/{noteId}/comments")
    public CloneReceivedEnvelope commentOnCloneNote(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID noteId,
        @RequestBody CommentRequest request
    ) {
        return new CloneReceivedEnvelope(service.commentOnCloneNote(authorization, noteId, request.content()));
    }

    @PostMapping(path = "/me/avatar", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public AvatarUploadPayload uploadAvatar(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestParam("file") MultipartFile file
    ) {
        return service.uploadAvatar(authorization, file);
    }

    @PostMapping("/posts")
    @ResponseStatus(HttpStatus.CREATED)
    public PostEnvelope createPost(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestBody CreatePostRequest request
    ) {
        return new PostEnvelope(service.createPost(authorization, request.content(), request.emotion()));
    }

    @GetMapping("/plaza/posts")
    public PlazaFeedPagePayload plazaPosts(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestParam(name = "category", required = false) String category,
        @RequestParam(name = "cursor", required = false) String cursor,
        @RequestParam(name = "limit", defaultValue = "20") int limit
    ) {
        return service.plazaPosts(authorization, category, cursor, limit);
    }

    @PostMapping("/plaza/posts")
    @ResponseStatus(HttpStatus.CREATED)
    public PlazaPostEnvelope createPlazaPost(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestBody CreatePlazaPostRequest request
    ) {
        return new PlazaPostEnvelope(
            service.createPlazaPost(
                authorization,
                request.category(),
                request.title(),
                request.content(),
                request.imageUrls(),
                request.tags()
            )
        );
    }

    @GetMapping("/help/posts")
    public FeedPagePayload helpPosts(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestParam(name = "category", required = false) String category,
        @RequestParam(name = "status", required = false) String status,
        @RequestParam(name = "mine", defaultValue = "false") boolean mine,
        @RequestParam(name = "includeHidden", defaultValue = "false") boolean includeHidden,
        @RequestParam(name = "cursor", required = false) String cursor,
        @RequestParam(name = "limit", defaultValue = "20") int limit
    ) {
        return service.helpPosts(authorization, category, status, mine, includeHidden, cursor, limit);
    }

    @PostMapping("/help/posts")
    @ResponseStatus(HttpStatus.CREATED)
    public PostEnvelope createHelpPost(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestBody CreateHelpPostRequest request
    ) {
        return new PostEnvelope(service.createHelpPost(authorization, request.content(), request.appendix(), request.category()));
    }

    @PatchMapping("/help/posts/{postId}/status")
    public PostEnvelope updateHelpPostStatus(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID postId,
        @RequestBody UpdateHelpPostStatusRequest request
    ) {
        return new PostEnvelope(service.updateHelpPostStatus(authorization, postId, request.status()));
    }

    @PatchMapping("/help/posts/{postId}/visibility")
    public PostEnvelope updateHelpPostVisibility(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID postId,
        @RequestBody UpdateHelpPostVisibilityRequest request
    ) {
        return new PostEnvelope(service.updateHelpPostVisibility(authorization, postId, request.hidden()));
    }

    @PostMapping("/help/posts/{postId}/comments")
    @ResponseStatus(HttpStatus.CREATED)
    public PostEnvelope commentHelpPost(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID postId,
        @RequestBody CommentRequest request
    ) {
        return new PostEnvelope(service.commentOnHelpPost(authorization, postId, request.content()));
    }

    @PostMapping("/help/reports")
    @ResponseStatus(HttpStatus.CREATED)
    public ReportPayload reportHelpPost(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestBody ReportRequest request
    ) {
        return service.reportHelpPost(authorization, request.postId(), request.reason());
    }

    @PostMapping("/posts/{postId}/like")
    public PostEnvelope toggleLike(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID postId
    ) {
        return new PostEnvelope(service.toggleLike(authorization, postId));
    }

    @PostMapping("/users/{userId}/follow")
    public FollowPayload toggleFollow(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID userId
    ) {
        return service.toggleFollow(authorization, userId);
    }

    @PostMapping("/posts/{postId}/comments")
    @ResponseStatus(HttpStatus.CREATED)
    public PostEnvelope comment(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID postId,
        @RequestBody CommentRequest request
    ) {
        return new PostEnvelope(service.commentOnPost(authorization, postId, request.content()));
    }

    @PostMapping("/reports")
    @ResponseStatus(HttpStatus.CREATED)
    public ReportPayload report(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestBody ReportRequest request
    ) {
        return service.reportPost(authorization, request.postId(), request.reason());
    }

    @GetMapping("/phrases")
    public PhrasesPayload phrases(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return service.phrases(authorization);
    }

    @GetMapping("/feedback/submissions")
    public FeedbackSubmissionsPayload feedbackSubmissions(
        @RequestHeader(name = "Authorization", required = false) String authorization
    ) {
        return service.listFeedbackSubmissions(authorization);
    }

    @PostMapping("/feedback/submissions")
    @ResponseStatus(HttpStatus.CREATED)
    public ReportPayload submitFeedback(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @RequestBody SubmitFeedbackRequest request
    ) {
        service.submitFeedback(authorization, request.kind(), request.detail(), request.context(), request.referenceSummary());
        return new ReportPayload(true, "反馈已提交，系统会尽快处理。", "feedback_submission", null, "queued");
    }

    @GetMapping("/contacts/{userId}/messages")
    public ConversationPayload conversation(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID userId,
        @RequestParam(name = "before", required = false) String before,
        @RequestParam(name = "limit", defaultValue = "40") int limit
    ) {
        return service.getConversation(authorization, userId, before, limit);
    }

    @PostMapping("/interactions/{interactionId}/read")
    public InteractionReadPayload markInteractionRead(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID interactionId
    ) {
        service.markInteractionRead(authorization, interactionId);
        return new InteractionReadPayload(true);
    }

    @PostMapping("/contacts/{userId}/messages")
    @ResponseStatus(HttpStatus.CREATED)
    public ConversationPayload sendMessage(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID userId,
        @RequestBody SendMessageRequest request
    ) {
        return service.sendMessage(authorization, userId, request.content());
    }

    @PutMapping("/contacts/{userId}/nickname")
    public com.openclaw.jidong.model.ApiPayloads.ContactPayload updateContactNickname(
        @RequestHeader(name = "Authorization", required = false) String authorization,
        @PathVariable UUID userId,
        @RequestBody UpdateContactNicknameRequest request
    ) {
        return service.updateContactNickname(authorization, userId, request.nickname());
    }
}

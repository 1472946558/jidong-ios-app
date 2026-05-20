package com.openclaw.jidong.service;

import com.openclaw.jidong.controller.ApiException;
import com.openclaw.jidong.model.ApiPayloads.AuthSessionPayload;
import com.openclaw.jidong.model.ApiPayloads.AccountPayload;
import com.openclaw.jidong.model.ApiPayloads.AvatarUploadPayload;
import com.openclaw.jidong.model.ApiPayloads.BootstrapPayload;
import com.openclaw.jidong.model.ApiPayloads.ContactPayload;
import com.openclaw.jidong.model.ApiPayloads.ConversationPayload;
import com.openclaw.jidong.model.ApiPayloads.ClientContextPayload;
import com.openclaw.jidong.model.ApiPayloads.CloneAuthorPayload;
import com.openclaw.jidong.model.ApiPayloads.CloneNotePayload;
import com.openclaw.jidong.model.ApiPayloads.CloneProfilePayload;
import com.openclaw.jidong.model.ApiPayloads.CloneReceivedNotePayload;
import com.openclaw.jidong.model.ApiPayloads.CloneReceivedNotesPayload;
import com.openclaw.jidong.model.ApiPayloads.CloneSpacePayload;
import com.openclaw.jidong.model.ApiPayloads.DeviceSessionPayload;
import com.openclaw.jidong.model.ApiPayloads.DirectMessagePayload;
import com.openclaw.jidong.model.ApiPayloads.FeedPagePayload;
import com.openclaw.jidong.model.ApiPayloads.FeedbackSubmissionPayload;
import com.openclaw.jidong.model.ApiPayloads.FeedbackSubmissionsPayload;
import com.openclaw.jidong.model.ApiPayloads.FollowPayload;
import com.openclaw.jidong.model.ApiPayloads.HealthPayload;
import com.openclaw.jidong.model.ApiPayloads.InteractionPayload;
import com.openclaw.jidong.model.ApiPayloads.MembershipChannelDirectoryPayload;
import com.openclaw.jidong.model.ApiPayloads.MembershipOrderPayload;
import com.openclaw.jidong.model.ApiPayloads.MembershipPlanPayload;
import com.openclaw.jidong.model.ApiPayloads.MembershipStatusPayload;
import com.openclaw.jidong.model.ApiPayloads.MeProfilePayload;
import com.openclaw.jidong.model.ApiPayloads.OperationStatusPayload;
import com.openclaw.jidong.model.ApiPayloads.PhrasePayload;
import com.openclaw.jidong.model.ApiPayloads.PhraseSectionPayload;
import com.openclaw.jidong.model.ApiPayloads.PhrasesPayload;
import com.openclaw.jidong.model.ApiPayloads.PlazaFeedPagePayload;
import com.openclaw.jidong.model.ApiPayloads.PlazaPostPayload;
import com.openclaw.jidong.model.ApiPayloads.PostPayload;
import com.openclaw.jidong.model.ApiPayloads.ProfilePayload;
import com.openclaw.jidong.model.ApiPayloads.ProfileUpdatePayload;
import com.openclaw.jidong.model.ApiPayloads.ReceivedNotePayload;
import com.openclaw.jidong.model.ApiPayloads.ReceivedNotesPayload;
import com.openclaw.jidong.model.ApiPayloads.ReportPayload;
import com.openclaw.jidong.model.ApiPayloads.ReplySnippetPayload;
import com.openclaw.jidong.model.ApiPayloads.SessionSecurityPayload;
import com.openclaw.jidong.model.ApiPayloads.UserSummaryPayload;
import com.openclaw.jidong.model.ApiPayloads.VerificationCodePayload;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.security.MessageDigest;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.Base64;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.web.multipart.MultipartFile;

@Service
public class JidongService {
    private static final String JWT_HEADER_BASE64 = Base64.getUrlEncoder()
        .withoutPadding()
        .encodeToString("{\"alg\":\"HS256\",\"typ\":\"JWT\"}".getBytes(StandardCharsets.UTF_8));
    private static final List<String> DEMO_AVATARS = List.of(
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
    );
    private static final List<String> DEMO_CITIES = List.of("杭州", "上海", "深圳", "成都");
    private static final List<String> PROFILE_GENDERS = List.of("女", "男", "保密");
    private static final List<String> PLAZA_CATEGORIES = List.of(
        "personal_life",
        "work_office",
        "campus_study",
        "social_observation"
    );
    private static final List<String> DEMO_PROFILE_TAGS = List.of(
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
    );
    private static final int VERIFICATION_CODE_LENGTH = 6;
    private static final Duration VERIFICATION_CODE_TTL = Duration.ofMinutes(10);
    private static final Duration VERIFICATION_CODE_COOLDOWN = Duration.ofSeconds(60);
    private static final int FREE_RECEIVE_ONE_DAILY_LIMIT = 1;
    private static final int FREE_HELP_PUBLISH_DAILY_LIMIT = 1;
    private static final int FREE_PRIVATE_MESSAGE_DAILY_LIMIT = 3;

    private final JdbcTemplate jdbcTemplate;
    private final HttpClient httpClient;
    private final SecureRandom secureRandom;
    private final Map<UUID, PlazaPostMetadata> plazaPostMetadata;

    @Value("${app.session-ttl-days:30}")
    private long sessionTtlDays;

    @Value("${app.jwt-signing-secret:jidong-local-dev-session-secret}")
    private String jwtSigningSecret;

    @Value("${app.sms-webhook-url:}")
    private String smsWebhookUrl;

    @Value("${app.auth-code-debug-response-enabled:false}")
    private boolean authCodeDebugResponseEnabled;

    @Value("${app.universal-login-code:}")
    private String universalLoginCode;

    @Value("${app.moderation-sensitive-keywords:}")
    private String moderationSensitiveKeywords;

    @Value("${app.post-rate-limit-count:3}")
    private int postRateLimitCount;

    @Value("${app.post-rate-limit-window-seconds:600}")
    private long postRateLimitWindowSeconds;

    @Value("${app.comment-rate-limit-count:8}")
    private int commentRateLimitCount;

    @Value("${app.comment-rate-limit-window-seconds:300}")
    private long commentRateLimitWindowSeconds;

    @Value("${app.message-rate-limit-count:20}")
    private int messageRateLimitCount;

    @Value("${app.message-rate-limit-window-seconds:60}")
    private long messageRateLimitWindowSeconds;

    @Value("${app.avatar-storage-dir:./storage/avatars}")
    private String avatarStorageDir;

    public JidongService(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
        this.httpClient = HttpClient.newHttpClient();
        this.secureRandom = new SecureRandom();
        this.plazaPostMetadata = new ConcurrentHashMap<>();
    }

    public VerificationCodePayload requestCode(String phone) {
        String cleanPhone = sanitizePhone(phone);
        require(cleanPhone.length() == 11, 422, "PHONE_INVALID", "请输入 11 位手机号。");

        String universalCode = normalizedUniversalCode();
        if (!universalCode.isEmpty()) {
            upsertVerificationCode(cleanPhone, universalCode);
            return new VerificationCodePayload(true, "验证码已发送", "当前环境验证码固定为 " + universalCode + "。");
        }

        LocalDateTime lastUpdatedAt = jdbcTemplate.query(
            "SELECT updated_at FROM verification_codes WHERE phone = ? LIMIT 1",
            rs -> rs.next() ? rs.getTimestamp("updated_at").toLocalDateTime() : null,
            cleanPhone
        );
        if (lastUpdatedAt != null) {
            Duration sinceLastRequest = Duration.between(lastUpdatedAt.atZone(java.time.ZoneOffset.UTC).toInstant(), Instant.now());
            require(
                sinceLastRequest.compareTo(VERIFICATION_CODE_COOLDOWN) >= 0,
                429,
                "CODE_REQUEST_TOO_FREQUENT",
                "验证码发送过于频繁，请稍后再试。"
            );
        }

        String verificationCode = generateVerificationCode();
        deliverVerificationCode(cleanPhone, verificationCode);
        upsertVerificationCode(cleanPhone, verificationCode);

        String hint = authCodeDebugResponseEnabled
            ? "验证码已发送，10 分钟内有效。当前调试验证码：" + verificationCode
            : "验证码已发送，10 分钟内有效，请注意查收。";
        return new VerificationCodePayload(true, "验证码已发送", hint);
    }

    @Transactional
    public AuthSessionPayload login(String phone, String code) {
        String cleanPhone = sanitizePhone(phone);
        String cleanCode = code == null ? "" : code.trim();
        require(cleanPhone.length() == 11, 422, "PHONE_INVALID", "请输入 11 位手机号。");
        require(cleanCode.length() == 6, 422, "CODE_INVALID", "请输入 6 位验证码。");
        validateVerificationCode(cleanPhone, cleanCode);

        UserSummaryPayload user = findUserByPhone(cleanPhone);
        require(user != null, 404, "REGISTER_REQUIRED", "该手机号还没有注册，请先完成注册。");
        return createSessionForUser(user, "欢迎回来", "已通过验证码登录，你的树洞与求助内容已经同步。");
    }

    @Transactional
    public AuthSessionPayload registerAccount(
        String phone,
        String code,
        String usernameRaw,
        String emailRaw,
        String passwordRaw,
        String displayNameRaw
    ) {
        String cleanPhone = sanitizePhone(phone);
        String cleanCode = code == null ? "" : code.trim();
        String username = normalizeUsername(usernameRaw);
        String email = normalizeEmail(emailRaw);
        String password = passwordRaw == null ? "" : passwordRaw.trim();
        String displayName = normalizeDisplayName(displayNameRaw, cleanPhone);

        require(cleanPhone.length() == 11, 422, "PHONE_INVALID", "请输入 11 位手机号。");
        require(cleanCode.length() == 6, 422, "CODE_INVALID", "请输入 6 位验证码。");
        validateVerificationCode(cleanPhone, cleanCode);
        require(findUserByPhone(cleanPhone) == null, 409, "PHONE_ALREADY_REGISTERED", "该手机号已经注册，请直接登录。");
        require(!username.isBlank(), 422, "USERNAME_REQUIRED", "请输入用户名。");
        require(username.length() >= 4, 422, "USERNAME_TOO_SHORT", "用户名至少需要 4 位。");
        require(isUsernameAvailable(username), 409, "USERNAME_TAKEN", "这个用户名已经被占用。");
        if (!email.isBlank()) {
            require(isEmailAvailable(email), 409, "EMAIL_TAKEN", "这个邮箱已经被占用。");
        }
        require(password.length() >= 8, 422, "PASSWORD_TOO_SHORT", "密码至少需要 8 位。");

        PasswordDigest digest = generatePasswordDigest(password);
        UserSummaryPayload user = createRegisteredUser(cleanPhone, username, email, displayName, digest);
        insertNotification(user.id(), "system", "欢迎来到悸动", "你的账号已经注册成功，现在可以开始树洞、求助和同城互动了。", null, null);
        return createSessionForUser(user, null, null);
    }

    @Transactional
    public AuthSessionPayload passwordLogin(String identifierRaw, String passwordRaw) {
        String identifier = normalizeLoginIdentifier(identifierRaw);
        String password = passwordRaw == null ? "" : passwordRaw.trim();

        require(!identifier.isBlank(), 422, "IDENTIFIER_REQUIRED", "请输入手机号、用户名或邮箱。");
        require(password.length() >= 8, 422, "PASSWORD_INVALID", "请输入正确的登录密码。");

        UserAuthRecord authRecord = findUserAuthRecord(identifier);
        require(authRecord != null, 404, "ACCOUNT_NOT_FOUND", "未找到对应账号，请先注册。");
        require("active".equalsIgnoreCase(authRecord.accountStatus()), 403, "ACCOUNT_DISABLED", "当前账号不可登录，请联系客服。");
        require(authRecord.passwordHash() != null && authRecord.passwordSalt() != null, 422, "PASSWORD_NOT_SET", "该账号还没有设置密码，请先用验证码重置密码。");
        require(
            verifyPassword(password, authRecord.passwordSalt(), authRecord.passwordHash()),
            422,
            "PASSWORD_INVALID",
            "账号或密码不正确。"
        );

        UserSummaryPayload user = fetchUserSummary(authRecord.userId());
        return createSessionForUser(user, "欢迎回来", "已通过账号密码登录，你的聊天和会员权益已经同步。");
    }

    @Transactional
    public AuthSessionPayload resetPassword(String phone, String code, String newPasswordRaw) {
        String cleanPhone = sanitizePhone(phone);
        String cleanCode = code == null ? "" : code.trim();
        String newPassword = newPasswordRaw == null ? "" : newPasswordRaw.trim();

        require(cleanPhone.length() == 11, 422, "PHONE_INVALID", "请输入 11 位手机号。");
        require(cleanCode.length() == 6, 422, "CODE_INVALID", "请输入 6 位验证码。");
        require(newPassword.length() >= 8, 422, "PASSWORD_TOO_SHORT", "新密码至少需要 8 位。");
        validateVerificationCode(cleanPhone, cleanCode);

        UserSummaryPayload user = findUserByPhone(cleanPhone);
        require(user != null, 404, "ACCOUNT_NOT_FOUND", "该手机号还没有注册，请先完成注册。");

        PasswordDigest digest = generatePasswordDigest(newPassword);
        jdbcTemplate.update(
            """
                UPDATE users
                SET password_hash = ?, password_salt = ?, password_updated_at = UTC_TIMESTAMP(3), auth_provider = 'password'
                WHERE id = ?
            """,
            digest.hash(),
            digest.salt(),
            user.id().toString()
        );
        insertNotification(user.id(), "system", "密码已更新", "你的登录密码已经重置成功，如非本人操作请及时联系客服。", null, null);
        return createSessionForUser(user, null, null);
    }

    @Transactional(readOnly = true)
    public SessionSecurityPayload sessionSecurity(String authorization) {
        UserSession session = requireSession(authorization);
        return buildSessionSecurityPayload(session);
    }

    @Transactional
    public OperationStatusPayload logout(String authorization) {
        UserSession session = requireSession(authorization);
        revokeSessionsByClause("id = ?", "logout", session.id().toString());
        return new OperationStatusPayload(true);
    }

    @Transactional
    public OperationStatusPayload logoutAll(String authorization) {
        UserSession session = requireSession(authorization);
        revokeSessionsByClause("user_id = ?", "logout_all", session.user().id().toString());
        return new OperationStatusPayload(true);
    }

    @Transactional
    public SessionSecurityPayload revokeDeviceSession(String authorization, UUID sessionId) {
        UserSession session = requireSession(authorization);
        Integer updated = jdbcTemplate.update(
            """
                UPDATE sessions
                SET revoked_at = UTC_TIMESTAMP(3),
                    revoked_reason = ?
                WHERE id = ?
                  AND user_id = ?
                  AND revoked_at IS NULL
                  AND expires_at > UTC_TIMESTAMP(3)
            """,
            "device_revoke",
            sessionId.toString(),
            session.user().id().toString()
        );
        require(updated != null && updated > 0, 404, "SESSION_NOT_FOUND", "设备会话不存在或已失效。");
        return buildSessionSecurityPayload(session);
    }

    public BootstrapPayload bootstrap(String authorization) {
        UserSession session = requireSession(authorization);
        return new BootstrapPayload(
            session.user(),
            listPosts(session.user().id(), null),
            listInteractions(session.user().id()),
            listContacts(session.user().id()),
            buildProfile(session.user().id()),
            listPosts(session.user().id(), session.user().id())
        );
    }

    public MembershipStatusPayload membershipStatus(String authorization) {
        UserSession session = requireSession(authorization);
        return buildMembershipStatus(session.user().id());
    }

    public MembershipChannelDirectoryPayload membershipChannelDirectory(String authorization, String channelRaw, int limit) {
        UserSession session = requireSession(authorization);
        String channel = normalizeMembershipChannel(channelRaw);
        String effectiveTier = loadEffectiveMembershipTier(session.user().id());
        boolean locked = !isMembershipChannelUnlocked(channel, effectiveTier);
        int resolvedLimit = locked ? Math.min(normalizeDirectoryLimit(limit), 6) : normalizeDirectoryLimit(limit);
        String resolvedCity = resolveDirectoryCity(session.user().id(), session.user().city());
        List<UserSummaryPayload> items = listMembershipChannelUsers(session.user(), channel, resolvedCity, resolvedLimit);
        return new MembershipChannelDirectoryPayload(
            channel,
            effectiveTier,
            locked,
            membershipChannelUnlockHint(channel, locked, resolvedCity),
            items
        );
    }

    public CloneSpacePayload cloneSpace(String authorization, boolean includeHidden, int limit) {
        UserSession session = requireSession(authorization);
        requireCloneMembership(session.user().id());
        return buildCloneSpace(session.user().id(), includeHidden, limit);
    }

    @Transactional
    public CloneSpacePayload updateCloneProfile(
        String authorization,
        String nickname,
        String gender,
        Integer age,
        String avatarUrl,
        Boolean enabled
    ) {
        UserSession session = requireSession(authorization);
        requireCloneMembership(session.user().id());
        String cleanNickname = normalizeCloneNickname(nickname);
        String cleanGender = normalizeCloneGender(gender);
        int cleanAge = normalizeCloneAge(age);
        String cleanAvatarUrl = normalizeAvatarUrl(avatarUrl);
        boolean resolvedEnabled = enabled == null || enabled;

        jdbcTemplate.update(
            """
                INSERT INTO clone_profiles (user_id, nickname, gender, age, avatar_url, is_enabled, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3))
                ON DUPLICATE KEY UPDATE
                    nickname = VALUES(nickname),
                    gender = VALUES(gender),
                    age = VALUES(age),
                    avatar_url = VALUES(avatar_url),
                    is_enabled = VALUES(is_enabled),
                    updated_at = UTC_TIMESTAMP(3)
            """,
            session.user().id().toString(),
            cleanNickname,
            cleanGender,
            cleanAge,
            cleanAvatarUrl,
            resolvedEnabled
        );

        return buildCloneSpace(session.user().id(), false, 50);
    }

    @Transactional
    public CloneSpacePayload createCloneNote(String authorization, String content) {
        UserSession session = requireSession(authorization);
        requireCloneMembership(session.user().id());
        requireActiveCloneProfile(session.user().id());
        String cleanContent = normalizeCloneContent(content);
        UUID noteId = UUID.randomUUID();
        jdbcTemplate.update(
            """
                INSERT INTO clone_notes (id, user_id, content, is_hidden, created_at, updated_at)
                VALUES (?, ?, ?, FALSE, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3))
            """,
            noteId.toString(),
            session.user().id().toString(),
            cleanContent
        );
        return buildCloneSpace(session.user().id(), false, 50);
    }

    @Transactional
    public CloneSpacePayload updateCloneNoteVisibility(String authorization, UUID noteId, boolean hidden) {
        UserSession session = requireSession(authorization);
        requireCloneMembership(session.user().id());
        requireActiveCloneProfile(session.user().id());
        int updated = jdbcTemplate.update(
            """
                UPDATE clone_notes
                SET is_hidden = ?, updated_at = UTC_TIMESTAMP(3)
                WHERE id = ?
                  AND user_id = ?
            """,
            hidden,
            noteId.toString(),
            session.user().id().toString()
        );
        require(updated > 0, 404, "CLONE_NOTE_NOT_FOUND", "分身记录不存在。");
        return buildCloneSpace(session.user().id(), false, 50);
    }

    @Transactional
    public CloneSpacePayload restoreHiddenCloneNotes(String authorization) {
        UserSession session = requireSession(authorization);
        requireCloneMembership(session.user().id());
        requireActiveCloneProfile(session.user().id());
        jdbcTemplate.update(
            """
                UPDATE clone_notes
                SET is_hidden = FALSE, updated_at = UTC_TIMESTAMP(3)
                WHERE user_id = ?
                  AND is_hidden = TRUE
            """,
            session.user().id().toString()
        );
        return buildCloneSpace(session.user().id(), false, 50);
    }

    public CloneReceivedNotePayload receiveCloneNote(String authorization) {
        UserSession session = requireSession(authorization);
        requireCloneMembership(session.user().id());
        requireActiveCloneProfile(session.user().id());
        Set<UUID> receivedNoteIds = receivedCloneNoteIds(session.user().id());
        List<CloneCandidatePayload> candidates = listCloneReceiveCandidates(session.user());
        List<CloneCandidatePayload> available = candidates.stream()
            .filter(candidate -> !receivedNoteIds.contains(candidate.noteId()))
            .toList();
        if (available.isEmpty()) {
            throw new ApiException(404, "CLONE_NOTE_NOT_FOUND", "暂时还没有可领取的分身纸条。");
        }
        CloneCandidatePayload selected = selectCloneReceivedNote(available, session.user().id());
        return storeCloneNoteReceipt(session.user().id(), selected);
    }

    public CloneReceivedNotesPayload listReceivedCloneNotes(String authorization) {
        UserSession session = requireSession(authorization);
        requireCloneMembership(session.user().id());
        requireActiveCloneProfile(session.user().id());
        List<CloneReceivedNotePayload> items = jdbcTemplate.query(
            """
                SELECT r.id,
                       r.note_id,
                       r.created_at AS received_at,
                       r.user_id AS viewer_user_id,
                       n.content,
                       n.created_at AS note_created_at,
                       n.user_id AS author_user_id,
                       COALESCE(cp.nickname, u.display_name) AS nickname,
                       COALESCE(cp.gender, u.gender, '保密') AS gender,
                       COALESCE(cp.age, u.age) AS age,
                       COALESCE(cp.avatar_url, u.avatar_url) AS avatar_url
                FROM clone_note_receipts r
                JOIN clone_notes n ON n.id = r.note_id
                JOIN users u ON u.id = n.user_id
                LEFT JOIN clone_profiles cp ON cp.user_id = n.user_id
                WHERE r.user_id = ?
                  AND r.is_hidden = FALSE
                ORDER BY r.created_at DESC, r.id DESC
                LIMIT 60
            """,
            (rs, rowNum) -> mapCloneReceivedNote(rs),
            session.user().id().toString()
        );
        int hiddenCount = count(
            "SELECT COUNT(*) FROM clone_note_receipts WHERE user_id = ? AND is_hidden = TRUE",
            session.user().id().toString()
        );
        return new CloneReceivedNotesPayload(items, hiddenCount);
    }

    @Transactional
    public CloneReceivedNotesPayload updateCloneReceivedVisibility(String authorization, UUID noteId, boolean hidden) {
        UserSession session = requireSession(authorization);
        requireCloneMembership(session.user().id());
        requireActiveCloneProfile(session.user().id());
        requireCloneNoteReceipt(session.user().id(), noteId);
        jdbcTemplate.update(
            """
                UPDATE clone_note_receipts
                SET is_hidden = ?,
                    created_at = created_at
                WHERE user_id = ?
                  AND note_id = ?
            """,
            hidden,
            session.user().id().toString(),
            noteId.toString()
        );
        return listReceivedCloneNotes(authorization);
    }

    @Transactional
    public CloneReceivedNotesPayload restoreHiddenCloneReceivedNotes(String authorization) {
        UserSession session = requireSession(authorization);
        requireCloneMembership(session.user().id());
        requireActiveCloneProfile(session.user().id());
        jdbcTemplate.update(
            """
                UPDATE clone_note_receipts
                SET is_hidden = FALSE
                WHERE user_id = ?
                  AND is_hidden = TRUE
            """,
            session.user().id().toString()
        );
        return listReceivedCloneNotes(authorization);
    }

    @Transactional
    public CloneReceivedNotePayload commentOnCloneNote(String authorization, UUID noteId, String content) {
        UserSession session = requireSession(authorization);
        requireCloneMembership(session.user().id());
        requireActiveCloneProfile(session.user().id());
        requireCloneNoteReceipt(session.user().id(), noteId);
        enforceRateLimit(
            session.user().id(),
            "SELECT COUNT(*) FROM clone_note_comments WHERE author_user_id = ? AND created_at >= ?",
            commentRateLimitCount,
            commentRateLimitWindowSeconds,
            "CLONE_COMMENT_TOO_FREQUENT",
            "回应太快了，请稍后再试。"
        );

        String cleanContent = normalizeText(content, 140);
        require(cleanContent.length() >= 2, 422, "CLONE_COMMENT_TOO_SHORT", "回应至少 2 个字。");
        requireContentAllowed(cleanContent, "回应里包含不适合发送的词，请调整后再发。");

        jdbcTemplate.update(
            """
                INSERT INTO clone_note_comments (id, note_id, author_user_id, content, created_at)
                VALUES (?, ?, ?, ?, UTC_TIMESTAMP(3))
            """,
            UUID.randomUUID().toString(),
            noteId.toString(),
            session.user().id().toString(),
            cleanContent
        );

        UUID authorId = queryForUuid("SELECT user_id FROM clone_notes WHERE id = ?", noteId.toString());
        if (!authorId.equals(session.user().id())) {
            String speakerName = resolveCloneSpeakerName(session.user());
            insertNotification(authorId, "clone_comment", speakerName + " 回应了你的分身纸条", cleanContent, null, session.user().id());
        }

        return fetchCloneReceivedNote(session.user().id(), noteId);
    }

    @Transactional
    public MembershipStatusPayload purchaseMembership(String authorization, String planCodeRaw, String sourceRaw) {
        UserSession session = requireSession(authorization);
        String planCode = normalizeText(planCodeRaw, 32);
        require(!planCode.isBlank(), 422, "PLAN_CODE_REQUIRED", "会员套餐不能为空。");
        MembershipPlanRecord plan = fetchMembershipPlan(planCode);
        require(plan.active(), 422, "PLAN_INACTIVE", "当前套餐暂不可购买。");

        UUID orderId = UUID.randomUUID();
        Instant now = Instant.now();
        Instant expiresAt = plan.durationDays() >= 36500 ? null : now.plus(plan.durationDays(), ChronoUnit.DAYS);
        String source = normalizeText(sourceRaw, 32).isBlank() ? "ios_demo_iap" : normalizeText(sourceRaw, 32);

        jdbcTemplate.update(
            """
                INSERT INTO membership_orders (
                    id, user_id, plan_code, tier, amount, currency, status, source, purchased_at, expires_at, created_at, updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, 'paid', ?, UTC_TIMESTAMP(3), ?, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3))
            """,
            orderId.toString(),
            session.user().id().toString(),
            plan.planCode(),
            plan.tier(),
            plan.price(),
            plan.currency(),
            source,
            expiresAt == null ? null : Timestamp.from(expiresAt)
        );

        jdbcTemplate.update(
            """
                INSERT INTO user_memberships (user_id, tier, plan_code, status, started_at, expires_at, latest_order_id, updated_at)
                VALUES (?, ?, ?, 'active', UTC_TIMESTAMP(3), ?, ?, UTC_TIMESTAMP(3))
                ON DUPLICATE KEY UPDATE
                    tier = VALUES(tier),
                    plan_code = VALUES(plan_code),
                    status = 'active',
                    started_at = UTC_TIMESTAMP(3),
                    expires_at = VALUES(expires_at),
                    latest_order_id = VALUES(latest_order_id),
                    updated_at = UTC_TIMESTAMP(3)
            """,
            session.user().id().toString(),
            plan.tier(),
            plan.planCode(),
            expiresAt == null ? null : Timestamp.from(expiresAt),
            orderId.toString()
        );

        return buildMembershipStatus(session.user().id());
    }

    @Transactional
    public MembershipStatusPayload restoreMembership(String authorization) {
        UserSession session = requireSession(authorization);
        MembershipOrderPayload latestPaidOrder = fetchLatestMembershipOrder(session.user().id());
        require(latestPaidOrder != null, 404, "MEMBERSHIP_RESTORE_NOT_FOUND", "暂无可恢复的会员记录。");

        MembershipPlanRecord plan = fetchMembershipPlan(latestPaidOrder.planCode());
        jdbcTemplate.update(
            """
                INSERT INTO user_memberships (user_id, tier, plan_code, status, started_at, expires_at, latest_order_id, updated_at)
                VALUES (?, ?, ?, 'active', UTC_TIMESTAMP(3), ?, ?, UTC_TIMESTAMP(3))
                ON DUPLICATE KEY UPDATE
                    tier = VALUES(tier),
                    plan_code = VALUES(plan_code),
                    status = 'active',
                    started_at = UTC_TIMESTAMP(3),
                    expires_at = VALUES(expires_at),
                    latest_order_id = VALUES(latest_order_id),
                    updated_at = UTC_TIMESTAMP(3)
            """,
            session.user().id().toString(),
            plan.tier(),
            plan.planCode(),
            latestPaidOrder.expiresAt() == null ? null : Timestamp.from(latestPaidOrder.expiresAt()),
            latestPaidOrder.id().toString()
        );

        return buildMembershipStatus(session.user().id());
    }

    public FeedPagePayload feedLatest(String authorization, String cursor, int limit) {
        UserSession session = requireSession(authorization);
        int normalizedLimit = normalizeLimit(limit);
        TimeCursor timeCursor = parseTimeCursor(cursor);
        List<PostPayload> posts = listLatestPosts(session.user().id(), timeCursor, normalizedLimit + 1);
        boolean hasMore = posts.size() > normalizedLimit;
        List<PostPayload> pageItems = hasMore ? posts.subList(0, normalizedLimit) : posts;
        String nextCursor = hasMore ? encodeTimeCursor(pageItems.getLast()) : null;
        return new FeedPagePayload(pageItems, nextCursor, hasMore);
    }

    public FeedPagePayload feedRecommended(String authorization, String cursor, int limit) {
        UserSession session = requireSession(authorization);
        int normalizedLimit = normalizeLimit(limit);
        RecommendationCursor recommendationCursor = parseRecommendationCursor(cursor);
        List<ScoredPost> rankedPosts = rankRecommendedPosts(session.user());

        List<PostPayload> items = new ArrayList<>();
        for (ScoredPost scoredPost : rankedPosts) {
            if (recommendationCursor != null && compareRecommendation(scoredPost, recommendationCursor) <= 0) {
                continue;
            }
            items.add(scoredPost.post());
            if (items.size() >= normalizedLimit + 1) {
                break;
            }
        }

        boolean hasMore = items.size() > normalizedLimit;
        List<PostPayload> pageItems = hasMore ? items.subList(0, normalizedLimit) : items;
        String nextCursor = hasMore ? encodeRecommendationCursor(rankedPosts, pageItems.getLast().id()) : null;
        return new FeedPagePayload(pageItems, nextCursor, hasMore);
    }

    public FeedPagePayload feedNearby(String authorization, String city, String cursor, int limit) {
        UserSession session = requireSession(authorization);
        int normalizedLimit = normalizeLimit(limit);
        String targetCity = normalizeText(city, 64);
        if (targetCity.isBlank()) {
            targetCity = session.user().city();
        }
        require(!targetCity.isBlank(), 422, "CITY_REQUIRED", "同城流需要有效城市。");

        TimeCursor timeCursor = parseTimeCursor(cursor);
        List<PostPayload> posts = listNearbyPosts(session.user().id(), targetCity, timeCursor, normalizedLimit + 1);
        boolean hasMore = posts.size() > normalizedLimit;
        List<PostPayload> pageItems = hasMore ? posts.subList(0, normalizedLimit) : posts;
        String nextCursor = hasMore ? encodeTimeCursor(pageItems.getLast()) : null;
        return new FeedPagePayload(pageItems, nextCursor, hasMore);
    }

    public PlazaFeedPagePayload plazaPosts(String authorization, String categoryRaw, String cursor, int limit) {
        UserSession session = requireSession(authorization);
        int normalizedLimit = normalizeLimit(limit);
        String category = normalizePlazaCategory(categoryRaw, true);
        TimeCursor nextBatchCursor = parseTimeCursor(cursor);
        List<PlazaPostPayload> items = new ArrayList<>();

        while (items.size() < normalizedLimit + 1) {
            List<PostPayload> batch = listLatestPosts(session.user().id(), nextBatchCursor, Math.max(normalizedLimit * 3, 24));
            if (batch.isEmpty()) {
                break;
            }

            for (PostPayload post : batch) {
                PlazaPostPayload plazaPost = toPlazaPostPayload(post);
                if (category.isBlank() || category.equals(plazaPost.category())) {
                    items.add(plazaPost);
                    if (items.size() >= normalizedLimit + 1) {
                        break;
                    }
                }
            }

            if (batch.size() < Math.max(normalizedLimit * 3, 24)) {
                break;
            }
            PostPayload lastBatchPost = batch.getLast();
            nextBatchCursor = new TimeCursor(lastBatchPost.createdAt(), lastBatchPost.id());
        }

        boolean hasMore = items.size() > normalizedLimit;
        List<PlazaPostPayload> pageItems = hasMore ? items.subList(0, normalizedLimit) : items;
        String nextCursor = hasMore ? encodeTimeCursor(pageItems.getLast().createdAt(), pageItems.getLast().id()) : null;
        return new PlazaFeedPagePayload(pageItems, nextCursor, hasMore);
    }

    public PostPayload receiveOneNote(String authorization, String city) {
        UserSession session = requireSession(authorization);
        ensureFeatureQuotaAvailable(
            session.user().id(),
            "receive_one",
            FREE_RECEIVE_ONE_DAILY_LIMIT,
            "RECEIVE_ONE_LIMIT_REACHED",
            "今日免费收一条次数已用完，开通会员后可无限领取。"
        );
        String targetCity = normalizeText(city, 64);
        if (targetCity.isBlank()) {
            targetCity = session.user().city();
        }
        Set<UUID> receivedPostIds = receivedPostIds(session.user().id());

        List<PostPayload> nearbyCandidates = listNearbyPosts(session.user().id(), targetCity, null, 60).stream()
            .filter(post -> !post.isMine() && !receivedPostIds.contains(post.id()))
            .toList();
        if (!nearbyCandidates.isEmpty()) {
            PostPayload selected = selectReceivedNote(nearbyCandidates, session.user().id(), true);
            storeNoteReceipt(session.user().id(), selected.id());
            consumeFeatureUsageIfNeeded(session.user().id(), "receive_one");
            return selected;
        }

        List<PostPayload> recommendedCandidates = rankRecommendedPosts(session.user()).stream()
            .map(ScoredPost::post)
            .filter(post -> !post.isMine() && !receivedPostIds.contains(post.id()))
            .toList();
        if (!recommendedCandidates.isEmpty()) {
            PostPayload selected = selectReceivedNote(recommendedCandidates, session.user().id(), false);
            storeNoteReceipt(session.user().id(), selected.id());
            consumeFeatureUsageIfNeeded(session.user().id(), "receive_one");
            return selected;
        }

        List<PostPayload> latestCandidates = listLatestPosts(session.user().id(), null, 80).stream()
            .filter(post -> !post.isMine() && !receivedPostIds.contains(post.id()))
            .toList();
        if (!latestCandidates.isEmpty()) {
            PostPayload selected = selectReceivedNote(latestCandidates, session.user().id(), false);
            storeNoteReceipt(session.user().id(), selected.id());
            consumeFeatureUsageIfNeeded(session.user().id(), "receive_one");
            return selected;
        }

        throw new ApiException(404, "NOTE_NOT_FOUND", "暂时还没有可领取的小纸条。");
    }

    public ReceivedNotesPayload listReceivedNotes(String authorization) {
        UserSession session = requireSession(authorization);
        List<NoteReceiptRow> receiptRows = jdbcTemplate.query(
            """
                SELECT id, post_id, created_at
                FROM note_receipts
                WHERE user_id = ?
                ORDER BY created_at DESC
                LIMIT 60
            """,
            (rs, rowNum) -> new NoteReceiptRow(
                UUID.fromString(rs.getString("id")),
                UUID.fromString(rs.getString("post_id")),
                rs.getTimestamp("created_at").toInstant()
            ),
            session.user().id().toString()
        );

        List<ReceivedNotePayload> items = new ArrayList<>();
        for (NoteReceiptRow row : receiptRows) {
            PostPayload post = findPost(session.user().id(), row.postId());
            if (post != null) {
                items.add(new ReceivedNotePayload(row.id(), post, row.createdAt()));
            }
        }
        return new ReceivedNotesPayload(items);
    }

    @Transactional
    public ProfileUpdatePayload updateProfile(
        String authorization,
        String avatarSymbol,
        String avatarUrl,
        String displayName,
        String tagline,
        String city,
        Integer age,
        String gender,
        List<String> profileTags
    ) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), false);
        String cleanAvatarSymbol = normalizeAvatarSymbol(avatarSymbol);
        String cleanAvatarUrl = normalizeAvatarUrl(avatarUrl);
        String cleanDisplayName = normalizeText(displayName, 64);
        String cleanTagline = normalizeText(tagline, 255);
        String cleanCity = normalizeText(city, 64);
        Integer cleanAge = normalizeAge(age);
        String cleanGender = normalizeGender(gender);
        String cleanProfileTags = encodeProfileTags(profileTags);

        require(cleanDisplayName.length() >= 2, 422, "DISPLAY_NAME_TOO_SHORT", "昵称至少 2 个字。");
        require(cleanTagline.length() >= 4, 422, "TAGLINE_TOO_SHORT", "签名至少 4 个字。");
        require(cleanCity.length() >= 2, 422, "CITY_REQUIRED", "城市不能为空。");

        jdbcTemplate.update(
            """
                UPDATE users
                SET avatar_symbol = ?,
                    avatar_url = ?,
                    display_name = ?,
                    tagline = ?,
                    city = ?,
                    age = ?,
                    gender = ?,
                    profile_tags = ?,
                    updated_at = UTC_TIMESTAMP(3)
                WHERE id = ?
            """,
            cleanAvatarSymbol,
            cleanAvatarUrl,
            cleanDisplayName,
            cleanTagline,
            cleanCity,
            cleanAge,
            cleanGender,
            cleanProfileTags,
            session.user().id().toString()
        );

        UserSummaryPayload me = fetchUserSummary(session.user().id());
        ProfilePayload profile = buildProfile(session.user().id());
        return new ProfileUpdatePayload(me, profile, isProfileCompleted(profile));
    }

    public ClientContextPayload getClientContext(String authorization) {
        UserSession session = requireSession(authorization);
        return fetchClientContext(session.user().id());
    }

    public MeProfilePayload getMyProfile(String authorization) {
        UserSession session = requireSession(authorization);
        UserSummaryPayload me = fetchUserSummary(session.user().id());
        ProfilePayload profile = buildProfile(session.user().id());
        AccountPayload account = fetchAccountPayload(session.user().id());
        return new MeProfilePayload(me, profile, account, isProfileCompleted(profile));
    }

    @Transactional
    public ClientContextPayload updateClientContext(
        String authorization,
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
    ) {
        UserSession session = requireSession(authorization);
        String cleanDeviceId = normalizeText(deviceId, 64);
        String cleanPlatform = normalizeText(platform, 32).isBlank() ? "ios" : normalizeText(platform, 32).toLowerCase(Locale.ROOT);
        String cleanAppVersion = normalizeText(appVersion, 32);
        String cleanLocationPermission = normalizePermissionState(locationPermission);
        String cleanNotificationPermission = normalizePermissionState(notificationPermission);
        String cleanPhotoPermission = normalizePermissionState(photoPermission);
        String cleanCameraPermission = normalizePermissionState(cameraPermission);
        Double cleanLatitude = normalizeLatitude(latitude);
        Double cleanLongitude = normalizeLongitude(longitude);
        Integer cleanAccuracy = normalizeAccuracy(locationAccuracyMeters);
        String cleanCitySnapshot = normalizeText(citySnapshot, 64);
        String cleanPushToken = normalizeText(pushToken, 255);
        Timestamp locatedAt = (cleanLatitude != null && cleanLongitude != null) ? Timestamp.from(Instant.now()) : null;

        jdbcTemplate.update(
            """
                INSERT INTO user_client_contexts (
                    user_id,
                    device_id,
                    platform,
                    app_version,
                    location_permission,
                    notification_permission,
                    photo_permission,
                    camera_permission,
                    latitude,
                    longitude,
                    location_accuracy_meters,
                    city_snapshot,
                    push_token,
                    last_located_at,
                    created_at,
                    updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3))
                ON DUPLICATE KEY UPDATE
                    device_id = VALUES(device_id),
                    platform = VALUES(platform),
                    app_version = VALUES(app_version),
                    location_permission = VALUES(location_permission),
                    notification_permission = VALUES(notification_permission),
                    photo_permission = VALUES(photo_permission),
                    camera_permission = VALUES(camera_permission),
                    latitude = VALUES(latitude),
                    longitude = VALUES(longitude),
                    location_accuracy_meters = VALUES(location_accuracy_meters),
                    city_snapshot = VALUES(city_snapshot),
                    push_token = CASE
                        WHEN VALUES(push_token) IS NULL OR VALUES(push_token) = '' THEN user_client_contexts.push_token
                        ELSE VALUES(push_token)
                    END,
                    last_located_at = COALESCE(VALUES(last_located_at), user_client_contexts.last_located_at),
                    updated_at = UTC_TIMESTAMP(3)
            """,
            session.user().id().toString(),
            cleanDeviceId.isBlank() ? null : cleanDeviceId,
            cleanPlatform,
            cleanAppVersion.isBlank() ? null : cleanAppVersion,
            cleanLocationPermission,
            cleanNotificationPermission,
            cleanPhotoPermission,
            cleanCameraPermission,
            cleanLatitude,
            cleanLongitude,
            cleanAccuracy,
            cleanCitySnapshot.isBlank() ? null : cleanCitySnapshot,
            cleanPushToken.isBlank() ? null : cleanPushToken,
            locatedAt
        );

        jdbcTemplate.update(
            """
                UPDATE sessions
                SET device_id = COALESCE(NULLIF(?, ''), device_id),
                    platform = ?,
                    app_version = COALESCE(NULLIF(?, ''), app_version),
                    location_label = COALESCE(NULLIF(?, ''), location_label),
                    notifications_enabled = ?,
                    last_seen_at = UTC_TIMESTAMP(3)
                WHERE id = ?
            """,
            cleanDeviceId,
            cleanPlatform,
            cleanAppVersion,
            cleanCitySnapshot,
            "granted".equals(cleanNotificationPermission) || "provisional".equals(cleanNotificationPermission),
            session.id().toString()
        );

        return fetchClientContext(session.user().id());
    }

    @Transactional
    public AvatarUploadPayload uploadAvatar(String authorization, MultipartFile file) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), false);
        require(file != null && !file.isEmpty(), 422, "AVATAR_FILE_REQUIRED", "请先选择一张头像图片。");
        require(file.getSize() <= 5L * 1024 * 1024, 422, "AVATAR_TOO_LARGE", "头像图片不能超过 5 MB。");

        String extension = resolveAvatarExtension(file);
        String relativePath = "media/avatars/%s-%d.%s".formatted(session.user().id(), Instant.now().toEpochMilli(), extension);
        Path storageDir = ensureAvatarStorageDir();
        Path targetPath = storageDir.resolve(relativePath.substring("media/avatars/".length())).normalize();

        try {
            Files.createDirectories(targetPath.getParent());
            Files.copy(file.getInputStream(), targetPath, StandardCopyOption.REPLACE_EXISTING);
        } catch (Exception exception) {
            throw new ApiException(500, "AVATAR_UPLOAD_FAILED", "头像上传失败，请稍后再试。");
        }

        String previousAvatarUrl = session.user().avatarUrl();
        jdbcTemplate.update(
            """
                UPDATE users
                SET avatar_url = ?,
                    updated_at = UTC_TIMESTAMP(3)
                WHERE id = ?
            """,
            relativePath,
            session.user().id().toString()
        );
        deletePreviousAvatarIfManaged(previousAvatarUrl, relativePath);
        return new AvatarUploadPayload(relativePath);
    }

    @Transactional
    public ContactPayload updateContactNickname(String authorization, UUID contactUserId, String nickname) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), true);
        requireMutualFollow(session.user().id(), contactUserId);
        String cleanNickname = normalizeText(nickname, 64);

        if (cleanNickname.isBlank()) {
            jdbcTemplate.update(
                "DELETE FROM contact_nicknames WHERE owner_user_id = ? AND target_user_id = ?",
                session.user().id().toString(),
                contactUserId.toString()
            );
        } else {
            jdbcTemplate.update(
                """
                    INSERT INTO contact_nicknames (id, owner_user_id, target_user_id, nickname, created_at, updated_at)
                    VALUES (?, ?, ?, ?, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3))
                    ON DUPLICATE KEY UPDATE
                      nickname = VALUES(nickname),
                      updated_at = UTC_TIMESTAMP(3)
                """,
                UUID.randomUUID().toString(),
                session.user().id().toString(),
                contactUserId.toString(),
                cleanNickname
            );
        }

        return listContacts(session.user().id()).stream()
            .filter(item -> item.user().id().equals(contactUserId))
            .findFirst()
            .orElseThrow(() -> new ApiException(404, "CONTACT_NOT_FOUND", "联系人不存在。"));
    }

    @Transactional
    public PostPayload createPost(String authorization, String content, String emotion) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), false);
        enforceRateLimit(
            session.user().id(),
            "SELECT COUNT(*) FROM posts WHERE author_user_id = ? AND created_at >= ?",
            postRateLimitCount,
            postRateLimitWindowSeconds,
            "POST_TOO_FREQUENT",
            "发纸条太快了，请稍等几分钟再发。"
        );
        String cleanContent = normalizeText(content, 300);
        requireContentAllowed(cleanContent, "内容包含不适合公开展示的词，请调整后再发。");
        String cleanEmotion = emotion == null || emotion.isBlank() ? "confession" : emotion.trim();
        require(cleanContent.length() >= 12, 422, "CONTENT_TOO_SHORT", "动态内容至少 12 个字。");

        UUID postId = UUID.randomUUID();
        jdbcTemplate.update(
            """
                INSERT INTO posts (id, author_user_id, content, emotion, city, status, created_at)
                VALUES (?, ?, ?, ?, ?, 'approved', UTC_TIMESTAMP(3))
            """,
            postId.toString(),
            session.user().id().toString(),
            cleanContent,
            cleanEmotion,
            session.user().city()
        );

        return fetchPost(session.user().id(), postId);
    }

    @Transactional
    public PlazaPostPayload createPlazaPost(
        String authorization,
        String categoryRaw,
        String titleRaw,
        String content,
        List<String> imageUrls,
        List<String> tags
    ) {
        String category = normalizePlazaCategory(categoryRaw, false);
        String title = normalizeOptionalText(titleRaw, 48);
        List<String> normalizedImageUrls = normalizePlazaImageUrls(imageUrls);
        List<String> normalizedTags = normalizePlazaTags(tags, category);
        PostPayload post = createPost(authorization, content, plazaEmotionForCategory(category));
        String resolvedTitle = title == null ? derivePlazaTitle(post.content()) : title;

        plazaPostMetadata.put(
            post.id(),
            new PlazaPostMetadata(
                category,
                resolvedTitle,
                normalizedImageUrls,
                normalizedTags
            )
        );
        return toPlazaPostPayload(post);
    }

    public FeedPagePayload helpPosts(
        String authorization,
        String category,
        String status,
        boolean mine,
        boolean includeHidden,
        String cursor,
        int limit
    ) {
        UserSession session = requireSession(authorization);
        int normalizedLimit = normalizeLimit(limit);
        TimeCursor timeCursor = parseTimeCursor(cursor);
        String normalizedCategory = normalizeHelpCategory(category, true);
        String normalizedStatus = normalizeHelpStatus(status, true);
        List<PostPayload> posts = listHelpPosts(
            session.user().id(),
            normalizedCategory,
            normalizedStatus,
            mine,
            includeHidden,
            timeCursor,
            normalizedLimit + 1
        );
        boolean hasMore = posts.size() > normalizedLimit;
        List<PostPayload> pageItems = hasMore ? posts.subList(0, normalizedLimit) : posts;
        String nextCursor = hasMore ? encodeTimeCursor(pageItems.getLast()) : null;
        return new FeedPagePayload(pageItems, nextCursor, hasMore);
    }

    @Transactional
    public PostPayload createHelpPost(String authorization, String content, String appendix, String category) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), false);
        ensureFeatureQuotaAvailable(
            session.user().id(),
            "help_publish",
            FREE_HELP_PUBLISH_DAILY_LIMIT,
            "HELP_PUBLISH_LIMIT_REACHED",
            "今日免费求助发布次数已用完，开通会员后可无限发布。"
        );
        enforceRateLimit(
            session.user().id(),
            "SELECT COUNT(*) FROM help_posts WHERE author_user_id = ? AND created_at >= ?",
            postRateLimitCount,
            postRateLimitWindowSeconds,
            "HELP_POST_TOO_FREQUENT",
            "公开求助发得太快了，请稍等几分钟再试。"
        );

        String cleanContent = normalizeText(content, 300);
        String cleanAppendix = normalizeText(appendix, 255);
        String cleanCategory = normalizeHelpCategory(category, false);
        require(cleanContent.length() >= 12, 422, "HELP_CONTENT_TOO_SHORT", "求助内容至少 12 个字。");
        requireContentAllowed(cleanContent, "求助内容包含不适合公开展示的词，请调整后再发。");
        if (!cleanAppendix.isBlank()) {
            requireContentAllowed(cleanAppendix, "附言包含不适合公开展示的词，请调整后再发。");
        }

        UUID postId = UUID.randomUUID();
        jdbcTemplate.update(
            """
                INSERT INTO help_posts (
                    id, author_user_id, category, content, appendix, city, status, moderation_status, created_at, updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, 'open', 'approved', UTC_TIMESTAMP(3), UTC_TIMESTAMP(3))
            """,
            postId.toString(),
            session.user().id().toString(),
            cleanCategory,
            cleanContent,
            cleanAppendix.isBlank() ? null : cleanAppendix,
            session.user().city()
        );
        consumeFeatureUsageIfNeeded(session.user().id(), "help_publish");

        return fetchHelpPost(session.user().id(), postId, true);
    }

    @Transactional
    public PostPayload updateHelpPostStatus(String authorization, UUID postId, String statusRaw) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), false);
        requireHelpPostOwner(session.user().id(), postId);
        String status = normalizeHelpStatus(statusRaw, false);
        jdbcTemplate.update(
            """
                UPDATE help_posts
                SET status = ?,
                    updated_at = UTC_TIMESTAMP(3)
                WHERE id = ? AND deleted_at IS NULL
            """,
            status,
            postId.toString()
        );
        return fetchHelpPost(session.user().id(), postId, true);
    }

    @Transactional
    public PostPayload updateHelpPostVisibility(String authorization, UUID postId, boolean hidden) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), false);
        requireHelpPostOwner(session.user().id(), postId);
        jdbcTemplate.update(
            """
                UPDATE help_posts
                SET is_hidden_by_author = ?,
                    updated_at = UTC_TIMESTAMP(3)
                WHERE id = ? AND deleted_at IS NULL
            """,
            hidden,
            postId.toString()
        );
        return fetchHelpPost(session.user().id(), postId, true);
    }

    @Transactional
    public PostPayload commentOnHelpPost(String authorization, UUID postId, String content) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), false);
        requireHelpPostExists(postId);
        enforceRateLimit(
            session.user().id(),
            "SELECT COUNT(*) FROM help_post_comments WHERE author_user_id = ? AND created_at >= ?",
            commentRateLimitCount,
            commentRateLimitWindowSeconds,
            "HELP_COMMENT_TOO_FREQUENT",
            "留言太快了，请稍后再试。"
        );
        String cleanContent = normalizeText(content, 140);
        require(cleanContent.length() >= 2, 422, "HELP_COMMENT_TOO_SHORT", "留言至少 2 个字。");
        requireContentAllowed(cleanContent, "留言里包含不适合发送的词，请调整后再发。");

        jdbcTemplate.update(
            """
                INSERT INTO help_post_comments (id, help_post_id, author_user_id, content, created_at)
                VALUES (?, ?, ?, ?, UTC_TIMESTAMP(3))
            """,
            UUID.randomUUID().toString(),
            postId.toString(),
            session.user().id().toString(),
            cleanContent
        );

        UUID authorId = queryForUuid("SELECT author_user_id FROM help_posts WHERE id = ?", postId.toString());
        if (!authorId.equals(session.user().id())) {
            insertNotification(authorId, "comment", session.user().displayName() + " 回复了你的求助", cleanContent, null, session.user().id());
        }

        return fetchHelpPost(session.user().id(), postId, true);
    }

    @Transactional
    public ReportPayload reportHelpPost(String authorization, String postIdRaw, String reason) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), false);
        UUID postId = parseUuid(postIdRaw, "HELP_POST_ID_INVALID", "举报求助不能为空。");
        requireHelpPostExists(postId);
        String cleanReason = normalizeText(reason, 240);
        require(cleanReason.length() >= 2, 422, "HELP_REASON_REQUIRED", "举报原因不能为空。");
        requireContentAllowed(cleanReason, "举报原因里包含不适合提交的词，请调整后再试。");

        Integer existingReport = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM help_post_reports WHERE reporter_user_id = ? AND help_post_id = ? AND status = 'open'",
            Integer.class,
            session.user().id().toString(),
            postId.toString()
        );
        require(existingReport == null || existingReport == 0, 409, "HELP_REPORT_ALREADY_OPEN", "你已经举报过这条求助，请等待处理。");

        jdbcTemplate.update(
            """
                INSERT INTO help_post_reports (id, reporter_user_id, help_post_id, reason, status, created_at)
                VALUES (?, ?, ?, ?, 'open', UTC_TIMESTAMP(3))
            """,
            UUID.randomUUID().toString(),
            session.user().id().toString(),
            postId.toString(),
            cleanReason
        );
        return acceptedReport("help_post", postId, "举报已提交，系统会尽快处理。");
    }

    @Transactional
    public PostPayload toggleLike(String authorization, UUID postId) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), false);
        requirePostExists(postId);

        Integer existing = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM post_likes WHERE post_id = ? AND user_id = ?",
            Integer.class,
            postId.toString(),
            session.user().id().toString()
        );

        boolean liked;
        if (existing != null && existing > 0) {
            jdbcTemplate.update("DELETE FROM post_likes WHERE post_id = ? AND user_id = ?", postId.toString(), session.user().id().toString());
            liked = false;
        } else {
            jdbcTemplate.update(
                "INSERT INTO post_likes (id, post_id, user_id, created_at) VALUES (?, ?, ?, UTC_TIMESTAMP(3))",
                UUID.randomUUID().toString(),
                postId.toString(),
                session.user().id().toString()
            );
            liked = true;

            UUID authorId = queryForUuid("SELECT author_user_id FROM posts WHERE id = ?", postId.toString());
            if (!authorId.equals(session.user().id())) {
                insertNotification(authorId, "like", session.user().displayName() + " 赞了你的动态", "有人看见了你的表达。", postId, session.user().id());
            }
        }

        return fetchPost(session.user().id(), postId);
    }

    @Transactional
    public FollowPayload toggleFollow(String authorization, UUID targetUserId) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), false);
        require(!session.user().id().equals(targetUserId), 422, "FOLLOW_SELF_NOT_ALLOWED", "不能关注自己。");
        fetchUserSummary(targetUserId);

        Integer existing = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM user_follows WHERE follower_user_id = ? AND followee_user_id = ?",
            Integer.class,
            session.user().id().toString(),
            targetUserId.toString()
        );

        boolean isFollowing;
        if (existing != null && existing > 0) {
            jdbcTemplate.update(
                "DELETE FROM user_follows WHERE follower_user_id = ? AND followee_user_id = ?",
                session.user().id().toString(),
                targetUserId.toString()
            );
            isFollowing = false;
        } else {
            jdbcTemplate.update(
                "INSERT INTO user_follows (id, follower_user_id, followee_user_id, created_at) VALUES (?, ?, ?, UTC_TIMESTAMP(3))",
                UUID.randomUUID().toString(),
                session.user().id().toString(),
                targetUserId.toString()
            );
            isFollowing = true;
        }

        boolean isMutualFollow = isFollowing && isMutualFollow(session.user().id(), targetUserId);
        String targetName = jdbcTemplate.queryForObject("SELECT display_name FROM users WHERE id = ?", String.class, targetUserId.toString());

        if (isFollowing) {
            insertNotification(targetUserId, isMutualFollow ? "match" : "follow", isMutualFollow ? "你们已成为联系人" : session.user().displayName() + " 关注了你", isMutualFollow ? "你和 " + session.user().displayName() + " 已互相关注。" : "对方想继续认识你。", null, session.user().id());
        }

        return new FollowPayload(
            true,
            isFollowing,
            isMutualFollow,
            isMutualFollow ? "已互相关注，对方进入了你的联系人。" : (isFollowing ? "已关注，对方会收到提醒。" : "已取消关注。")
        );
    }

    @Transactional
    public PostPayload commentOnPost(String authorization, UUID postId, String content) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), false);
        requirePostExists(postId);
        enforceRateLimit(
            session.user().id(),
            "SELECT COUNT(*) FROM post_comments WHERE author_user_id = ? AND created_at >= ?",
            commentRateLimitCount,
            commentRateLimitWindowSeconds,
            "COMMENT_TOO_FREQUENT",
            "评论太快了，请稍后再试。"
        );
        String cleanContent = normalizeText(content, 140);
        requireContentAllowed(cleanContent, "评论里包含不适合发送的词，请调整后再发。");
        require(cleanContent.length() >= 2, 422, "COMMENT_TOO_SHORT", "评论至少 2 个字。");

        jdbcTemplate.update(
            """
                INSERT INTO post_comments (id, post_id, author_user_id, content, created_at)
                VALUES (?, ?, ?, ?, UTC_TIMESTAMP(3))
            """,
            UUID.randomUUID().toString(),
            postId.toString(),
            session.user().id().toString(),
            cleanContent
        );

        UUID authorId = queryForUuid("SELECT author_user_id FROM posts WHERE id = ?", postId.toString());
        if (!authorId.equals(session.user().id())) {
            insertNotification(authorId, "comment", session.user().displayName() + " 回复了你", cleanContent, postId, session.user().id());
        }
        return fetchPost(session.user().id(), postId);
    }

    @Transactional
    public ReportPayload reportPost(String authorization, String postIdRaw, String reason) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), false);
        UUID postId = parseUuid(postIdRaw, "POST_ID_INVALID", "举报帖子不能为空。");
        requirePostExists(postId);
        String cleanReason = normalizeText(reason, 240);
        requireContentAllowed(cleanReason, "举报原因里包含不适合提交的词，请调整后再试。");
        require(cleanReason.length() >= 2, 422, "REASON_REQUIRED", "举报原因不能为空。");
        Integer existingReport = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM reports WHERE reporter_user_id = ? AND post_id = ? AND status = 'open'",
            Integer.class,
            session.user().id().toString(),
            postId.toString()
        );
        require(existingReport == null || existingReport == 0, 409, "REPORT_ALREADY_OPEN", "这条内容你已经举报过了，系统正在处理中。");

        jdbcTemplate.update(
            """
                INSERT INTO reports (id, reporter_user_id, post_id, reason, status, created_at)
                VALUES (?, ?, ?, ?, 'open', UTC_TIMESTAMP(3))
            """,
            UUID.randomUUID().toString(),
            session.user().id().toString(),
            postId.toString(),
            cleanReason
        );
        return acceptedReport("post", postId, "举报已提交，系统会尽快处理。");
    }

    @Transactional(readOnly = true)
    public PhrasesPayload phrases(String authorization) {
        requireSession(authorization);
        return new PhrasesPayload(
            List.of(
                new PhraseSectionPayload("opening", "开场语"),
                new PhraseSectionPayload("share", "分享语"),
                new PhraseSectionPayload("comfort", "安慰语"),
                new PhraseSectionPayload("ending", "结束语")
            ),
            List.of(
                new PhrasePayload("opening-01", "opening", "嗨，我想找个地方说说心里话...", "适合第一次开口或重新接上话题"),
                new PhrasePayload("opening-02", "opening", "不知道为什么，今天特别想找人聊聊", "适合第一次开口或重新接上话题"),
                new PhrasePayload("opening-03", "opening", "有些事憋在心里好久了，想在悸动里倾诉一下", "适合第一次开口或重新接上话题"),
                new PhrasePayload("opening-04", "opening", "你好，能听听我的故事吗？", "适合第一次开口或重新接上话题"),
                new PhrasePayload("share-01", "share", "最近发生了一些事，有点复杂，想从最简单的开场开始慢慢讲", "适合把今天发生的事慢慢讲出来"),
                new PhrasePayload("share-02", "share", "今天脑子里一直在想这件事，不说出来有点难受", "适合把今天发生的事慢慢讲出来"),
                new PhrasePayload("share-03", "share", "我其实不太擅长表达，但还是想认真把它说出来", "适合把今天发生的事慢慢讲出来"),
                new PhrasePayload("share-04", "share", "如果你愿意听，我想从今天最触动我的一刻开始讲", "适合把今天发生的事慢慢讲出来"),
                new PhrasePayload("comfort-01", "comfort", "你已经很努力了，这种累不是你的错。", "适合安慰、接住对方情绪"),
                new PhrasePayload("comfort-02", "comfort", "先别急着责怪自己，能说出来已经很勇敢。", "适合安慰、接住对方情绪"),
                new PhrasePayload("comfort-03", "comfort", "如果今天只想被安静地陪一会儿，也很好。", "适合安慰、接住对方情绪"),
                new PhrasePayload("comfort-04", "comfort", "这件事听起来真的不容易，我在认真看。", "适合安慰、接住对方情绪"),
                new PhrasePayload("ending-01", "ending", "谢谢你愿意听我说这些。", "适合礼貌收束，让聊天停在舒服的位置"),
                new PhrasePayload("ending-02", "ending", "今天先说到这里，已经比刚才轻松一点了。", "适合礼貌收束，让聊天停在舒服的位置"),
                new PhrasePayload("ending-03", "ending", "和你聊完之后，心里没那么堵了。", "适合礼貌收束，让聊天停在舒服的位置"),
                new PhrasePayload("ending-04", "ending", "先休息一下，改天如果你愿意我们再接着聊。", "适合礼貌收束，让聊天停在舒服的位置")
            )
        );
    }

    @Transactional(readOnly = true)
    public FeedbackSubmissionsPayload listFeedbackSubmissions(String authorization) {
        UserSession session = requireSession(authorization);
        List<FeedbackSubmissionPayload> items = jdbcTemplate.query(
            """
                SELECT id, kind, detail, context, reference_summary, status, created_at, status_updated_at
                FROM feedback_submissions
                WHERE user_id = ?
                ORDER BY created_at DESC, id DESC
                LIMIT 50
            """,
            (rs, rowNum) -> new FeedbackSubmissionPayload(
                UUID.fromString(rs.getString("id")),
                session.user().id(),
                session.user().displayName(),
                rs.getString("kind"),
                rs.getString("detail"),
                rs.getString("context"),
                rs.getString("reference_summary"),
                timestampToInstant(rs.getTimestamp("created_at")),
                rs.getString("status"),
                timestampToInstant(rs.getTimestamp("status_updated_at"))
            ),
            session.user().id().toString()
        );
        return new FeedbackSubmissionsPayload(items);
    }

    @Transactional
    public void submitFeedback(String authorization, String kindRaw, String detail, String contextRaw, String referenceSummary) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), false);
        String kind = normalizeFeedbackKind(kindRaw);
        String context = normalizeFeedbackContext(contextRaw);
        String cleanDetail = normalizeText(detail, 600);
        require(cleanDetail.length() >= 6, 422, "FEEDBACK_DETAIL_TOO_SHORT", "反馈描述至少 6 个字。");
        requireContentAllowed(cleanDetail, "反馈描述里包含不适合提交的词，请调整后再试。");
        String cleanReference = normalizeOptionalText(referenceSummary, 255);
        jdbcTemplate.update(
            """
                INSERT INTO feedback_submissions (id, user_id, kind, detail, context, reference_summary, status, created_at, status_updated_at)
                VALUES (?, ?, ?, ?, ?, ?, 'queued', UTC_TIMESTAMP(3), UTC_TIMESTAMP(3))
            """,
            UUID.randomUUID().toString(),
            session.user().id().toString(),
            kind,
            cleanDetail,
            context,
            cleanReference
        );
    }

    @Transactional
    public ConversationPayload getConversation(String authorization, UUID contactUserId, String before, int limit) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), true);
        requireMutualFollow(session.user().id(), contactUserId);
        requireUsersNotBlocked(session.user().id(), contactUserId);
        int newlyReadCount = markMessagesRead(session.user().id(), contactUserId);
        markChatNotificationsRead(session.user().id(), contactUserId);
        return loadConversation(session.user().id(), contactUserId, parseTimeCursor(before), limit, newlyReadCount);
    }

    private String normalizeFeedbackKind(String raw) {
        String value = raw == null ? "" : raw.trim().toLowerCase(Locale.ROOT);
        return switch (value) {
            case "adult", "violence", "fraud", "suggestion" -> value;
            default -> throw new ApiException(422, "FEEDBACK_KIND_INVALID", "反馈类型不合法。");
        };
    }

    private String normalizeFeedbackContext(String raw) {
        String value = raw == null ? "" : raw.trim().toLowerCase(Locale.ROOT);
        return switch (value) {
            case "general", "post", "user" -> value;
            default -> throw new ApiException(422, "FEEDBACK_CONTEXT_INVALID", "反馈上下文不合法。");
        };
    }

    @Transactional
    public void markInteractionRead(String authorization, UUID interactionId) {
        UserSession session = requireSession(authorization);
        int updated = jdbcTemplate.update(
            """
                UPDATE notifications
                SET is_unread = 0
                WHERE id = ?
                  AND user_id = ?
                  AND is_unread = 1
            """,
            interactionId.toString(),
            session.user().id().toString()
        );
        require(updated > 0 || ownsInteraction(session.user().id(), interactionId), 404, "INTERACTION_NOT_FOUND", "互动消息不存在。");
    }

    @Transactional
    public ConversationPayload sendMessage(String authorization, UUID contactUserId, String content) {
        UserSession session = requireSession(authorization);
        requireAccountAllowed(session.user().id(), true);
        ensureFeatureQuotaAvailable(
            session.user().id(),
            "private_message",
            FREE_PRIVATE_MESSAGE_DAILY_LIMIT,
            "PRIVATE_MESSAGE_LIMIT_REACHED",
            "今日免费私信次数已用完，开通会员后可无限畅聊。"
        );
        requireMutualFollow(session.user().id(), contactUserId);
        requireUsersNotBlocked(session.user().id(), contactUserId);
        enforceRateLimit(
            session.user().id(),
            "SELECT COUNT(*) FROM direct_messages WHERE sender_user_id = ? AND created_at >= ?",
            messageRateLimitCount,
            messageRateLimitWindowSeconds,
            "MESSAGE_TOO_FREQUENT",
            "消息发送太快了，请稍后再试。"
        );
        String cleanContent = normalizeText(content, 300);
        requireContentAllowed(cleanContent, "消息里包含不适合发送的词，请调整后再发。");
        require(cleanContent.length() >= 1, 422, "MESSAGE_REQUIRED", "消息内容不能为空。");

        jdbcTemplate.update(
            """
                INSERT INTO direct_messages (id, sender_user_id, recipient_user_id, content, created_at)
                VALUES (?, ?, ?, ?, UTC_TIMESTAMP(3))
            """,
            UUID.randomUUID().toString(),
            session.user().id().toString(),
            contactUserId.toString(),
            cleanContent
        );
        consumeFeatureUsageIfNeeded(session.user().id(), "private_message");

        insertNotification(
            contactUserId,
            "chat",
            session.user().displayName() + " 给你发来消息",
            cleanContent,
            null,
            session.user().id()
        );

        return loadConversation(session.user().id(), contactUserId, null, 40, 0);
    }

    public HealthPayload health() {
        int posts = count("SELECT COUNT(*) FROM posts WHERE deleted_at IS NULL");
        int users = count("SELECT COUNT(*) FROM users");
        int mutualContacts = count(
            """
                SELECT COUNT(*) FROM (
                  SELECT LEAST(f1.follower_user_id, f1.followee_user_id) AS left_id,
                         GREATEST(f1.follower_user_id, f1.followee_user_id) AS right_id
                  FROM user_follows f1
                  JOIN user_follows f2
                    ON f1.follower_user_id = f2.followee_user_id
                   AND f1.followee_user_id = f2.follower_user_id
                  GROUP BY left_id, right_id
                ) pairs
            """
        );
        int openReports = count("SELECT COUNT(*) FROM reports WHERE status = 'open'")
            + count("SELECT COUNT(*) FROM help_post_reports WHERE status = 'open'");

        return new HealthPayload(true, "jidong-backend", "mysql", Instant.now(), posts, users, mutualContacts, openReports);
    }

    @Transactional
    public void ensureDemoSeed() {
        int existingUsers = count("SELECT COUNT(*) FROM users");
        if (existingUsers > 0) {
            return;
        }

        UserSummaryPayload aLi = seedUser("13800000001", "阿梨", "moon.stars.fill", "杭州", "下班以后，只想找个能接住话的人。");
        UserSummaryPayload zhou = seedUser("13800000002", "周周", "camera.macro", "杭州", "周末会去看展，也会认真回消息。");
        UserSummaryPayload store = seedUser("13800000003", "海边便利店", "water.waves", "上海", "偏爱慢热，但不敷衍。");

        linkMutual(aLi.id(), zhou.id());
        linkMutual(aLi.id(), store.id());

        UUID post1 = seedPost(aLi.id(), "今天加班到很晚，回到家突然很想有人问一句“你到家了吗”。不是要多热烈的关系，只是想在这座城市里，偶尔被认真惦记一下。", "healing", "杭州");
        UUID post2 = seedPost(zhou.id(), "想找杭州周末一起逛植物园的人，不赶行程，边走边聊就好。情绪稳定、愿意倾听的人，会让一整天都变得很舒服。", "weekend", "杭州");
        UUID post3 = seedPost(store.id(), "晚饭后沿江边散步，看见风把路边花吹得很轻，突然觉得心情也跟着松开了。分享给今晚也在努力稳定情绪的人。", "sunlight", "上海");
        UUID help1 = seedHelpPost(aLi.id(), "工作节奏突然变快，我开始很难把下班后的情绪切回来。想问问大家有没有什么真正管用的放松办法？", "最近总觉得脑子停不下来，晚上也睡不踏实。", "work", "杭州");
        UUID help2 = seedHelpPost(zhou.id(), "准备换城市读研，和家里沟通时总会吵起来。有没有人经历过类似阶段，后来是怎么慢慢谈开的？", "如果你也经历过离开熟悉环境的犹豫，我很想听听你的经验。", "campus", "杭州");

        seedLike(post1, zhou.id());
        seedLike(post1, store.id());
        seedLike(post2, aLi.id());
        seedComment(post1, zhou.id(), "先和你说一声，辛苦啦，今晚早点休息。");
        seedComment(post2, aLi.id(), "植物园我可以，周六下午有空。");
        seedComment(post3, aLi.id(), "谢谢你的分享，刚好有被治愈到。");
        seedHelpComment(help1, zhou.id(), "我会在下班后先走 20 分钟，再回消息，能把脑子从工作里抽出来一点。");
        seedHelpComment(help2, store.id(), "我当时是先和家里讲清楚为什么想去，再把生活安排说具体，冲突会少很多。");
        seedDirectMessage(zhou.id(), aLi.id(), "周六植物园那条动态我记住了，可以慢慢约。", true);
        seedDirectMessage(aLi.id(), zhou.id(), "好呀，我更喜欢边走边聊，不赶行程。", true);
        seedDirectMessage(store.id(), aLi.id(), "如果今晚还想说说话，我可以认真听。", false);

        insertNotification(aLi.id(), "match", "你和周周已成为联系人", "你们互相关注了彼此，可以从联系人里继续聊天。", null, zhou.id());
    }

    @Transactional
    public void resetDemoData(boolean reseed) {
        jdbcTemplate.update("DELETE FROM notifications");
        jdbcTemplate.update("DELETE FROM direct_messages");
        jdbcTemplate.update("DELETE FROM note_receipts");
        jdbcTemplate.update("DELETE FROM reports");
        jdbcTemplate.update("DELETE FROM help_post_reports");
        jdbcTemplate.update("DELETE FROM help_post_comments");
        jdbcTemplate.update("DELETE FROM help_posts");
        jdbcTemplate.update("DELETE FROM contact_nicknames");
        jdbcTemplate.update("DELETE FROM user_blocks");
        jdbcTemplate.update("DELETE FROM user_status_flags");
        jdbcTemplate.update("DELETE FROM user_follows");
        jdbcTemplate.update("DELETE FROM post_likes");
        jdbcTemplate.update("DELETE FROM post_comments");
        jdbcTemplate.update("DELETE FROM posts");
        jdbcTemplate.update("DELETE FROM sessions");
        jdbcTemplate.update("DELETE FROM verification_codes");
        jdbcTemplate.update("DELETE FROM users");

        if (reseed) {
            ensureDemoSeed();
        }
    }

    private List<PostPayload> listPosts(UUID viewerUserId, UUID authorUserId) {
        return loadPosts(viewerUserId, authorUserId, null, null, 50);
    }

    private List<PostPayload> listLatestPosts(UUID viewerUserId, TimeCursor cursor, int limit) {
        return loadPosts(viewerUserId, null, null, cursor, limit);
    }

    private List<PostPayload> listNearbyPosts(UUID viewerUserId, String city, TimeCursor cursor, int limit) {
        return loadPosts(viewerUserId, null, city, cursor, limit);
    }

    private List<PostPayload> listHelpPosts(
        UUID viewerUserId,
        String category,
        String status,
        boolean mine,
        boolean includeHidden,
        TimeCursor cursor,
        int limit
    ) {
        StringBuilder sql = new StringBuilder(
            """
                SELECT
                  hp.id,
                  hp.author_user_id,
                  hp.category,
                  hp.content,
                  hp.appendix,
                  hp.city,
                  hp.status,
                  hp.is_hidden_by_author,
                  hp.created_at,
                  hp.updated_at,
                  u.display_name,
                  u.avatar_symbol,
                  u.avatar_url,
                  u.city AS author_city,
                  u.tagline,
                  u.age,
                  u.gender,
                  u.profile_tags,
                  0 AS like_count,
                  (SELECT COUNT(*) FROM help_post_comments hpc WHERE hpc.help_post_id = hp.id) AS comment_count,
                  FALSE AS is_liked,
                  EXISTS(SELECT 1 FROM user_follows uf WHERE uf.follower_user_id = ? AND uf.followee_user_id = hp.author_user_id) AS is_following_author,
                  EXISTS(
                    SELECT 1
                    FROM user_follows uf1
                    JOIN user_follows uf2
                      ON uf1.follower_user_id = uf2.followee_user_id
                     AND uf1.followee_user_id = uf2.follower_user_id
                    WHERE uf1.follower_user_id = ?
                      AND uf1.followee_user_id = hp.author_user_id
                  ) AS is_mutual_follow
                FROM help_posts hp
                JOIN users u ON u.id = hp.author_user_id
                WHERE hp.deleted_at IS NULL
                  AND hp.moderation_status = 'approved'
            """
        );

        List<Object> args = new ArrayList<>();
        args.add(viewerUserId.toString());
        args.add(viewerUserId.toString());

        if (mine) {
            sql.append(" AND hp.author_user_id = ?");
            args.add(viewerUserId.toString());
            if (!includeHidden) {
                sql.append(" AND hp.is_hidden_by_author = FALSE");
            }
        } else {
            sql.append(" AND hp.is_hidden_by_author = FALSE");
        }

        if (!category.isBlank()) {
            sql.append(" AND hp.category = ?");
            args.add(category);
        }
        if (!status.isBlank()) {
            sql.append(" AND hp.status = ?");
            args.add(status);
        }
        if (cursor != null) {
            sql.append(" AND (hp.created_at < ? OR (hp.created_at = ? AND hp.id < ?))");
            Timestamp cursorTimestamp = Timestamp.from(cursor.createdAt());
            args.add(cursorTimestamp);
            args.add(cursorTimestamp);
            args.add(cursor.postId().toString());
        }

        sql.append(" ORDER BY hp.created_at DESC, hp.id DESC LIMIT ?");
        args.add(limit);

        List<HelpPostRow> rows = jdbcTemplate.query(sql.toString(), helpPostRowMapper(), args.toArray());
        Map<UUID, List<ReplySnippetPayload>> repliesByPost = loadHelpReplies(rows);

        List<PostPayload> payloads = new ArrayList<>();
        for (HelpPostRow row : rows) {
            payloads.add(toHelpPostPayload(viewerUserId, row, repliesByPost.getOrDefault(row.id(), List.of())));
        }
        return payloads;
    }

    private List<PostPayload> loadPosts(UUID viewerUserId, UUID authorUserId, String city, TimeCursor cursor, int limit) {
        String baseSql = """
            SELECT
              p.id,
              p.author_user_id,
              p.content,
              p.emotion,
              p.city,
              p.created_at,
              u.display_name,
              u.avatar_symbol,
              u.avatar_url,
              u.city AS author_city,
              u.tagline,
              u.age,
              u.gender,
              u.profile_tags,
              (SELECT COUNT(*) FROM post_likes pl WHERE pl.post_id = p.id) AS like_count,
              (SELECT COUNT(*) FROM post_comments pc WHERE pc.post_id = p.id) AS comment_count,
              EXISTS(SELECT 1 FROM post_likes pl2 WHERE pl2.post_id = p.id AND pl2.user_id = ?) AS is_liked,
              EXISTS(SELECT 1 FROM user_follows uf WHERE uf.follower_user_id = ? AND uf.followee_user_id = p.author_user_id) AS is_following_author,
              EXISTS(
                SELECT 1
                FROM user_follows uf1
                JOIN user_follows uf2
                  ON uf1.follower_user_id = uf2.followee_user_id
                 AND uf1.followee_user_id = uf2.follower_user_id
                WHERE uf1.follower_user_id = ?
                  AND uf1.followee_user_id = p.author_user_id
              ) AS is_mutual_follow
            FROM posts p
            JOIN users u ON u.id = p.author_user_id
            WHERE p.deleted_at IS NULL
              AND p.status = 'approved'
        """;

        StringBuilder sql = new StringBuilder(baseSql);
        List<Object> args = new ArrayList<>();
        args.add(viewerUserId.toString());
        args.add(viewerUserId.toString());
        args.add(viewerUserId.toString());

        if (authorUserId != null) {
            sql.append(" AND p.author_user_id = ?");
            args.add(authorUserId.toString());
        }
        if (city != null && !city.isBlank()) {
            sql.append(" AND p.city = ?");
            args.add(city);
        }
        if (cursor != null) {
            sql.append(" AND (p.created_at < ? OR (p.created_at = ? AND p.id < ?))");
            Timestamp cursorTimestamp = Timestamp.from(cursor.createdAt());
            args.add(cursorTimestamp);
            args.add(cursorTimestamp);
            args.add(cursor.postId().toString());
        }

        sql.append(" ORDER BY p.created_at DESC, p.id DESC LIMIT ?");
        args.add(limit);

        List<PostRow> rows = jdbcTemplate.query(sql.toString(), postRowMapper(), args.toArray());
        Map<UUID, List<ReplySnippetPayload>> repliesByPost = loadReplies(rows);

        List<PostPayload> payloads = new ArrayList<>();
        for (PostRow row : rows) {
            payloads.add(toPostPayload(viewerUserId, row, repliesByPost.getOrDefault(row.id(), List.of())));
        }
        return payloads;
    }

    private List<ScoredPost> rankRecommendedPosts(UserSummaryPayload viewer) {
        List<PostPayload> candidates = listLatestPosts(viewer.id(), null, 120);
        return candidates.stream()
            .map(post -> new ScoredPost(post, recommendationScore(viewer, post)))
            .sorted(
                Comparator.comparingInt(ScoredPost::score).reversed()
                    .thenComparing(scored -> scored.post().createdAt(), Comparator.reverseOrder())
                    .thenComparing(scored -> scored.post().id().toString(), Comparator.reverseOrder())
            )
            .toList();
    }

    private PlazaPostPayload toPlazaPostPayload(PostPayload post) {
        PlazaPostMetadata metadata = plazaPostMetadata.get(post.id());
        String category = metadata == null ? derivePlazaCategory(post) : metadata.category();
        String title = metadata == null ? derivePlazaTitle(post.content()) : metadata.title();
        List<String> imageUrls = metadata == null ? List.of() : metadata.imageUrls();
        List<String> tags = metadata == null ? defaultPlazaTags(post, category) : metadata.tags();
        return new PlazaPostPayload(
            post.id(),
            post.author(),
            category,
            title,
            post.content(),
            imageUrls,
            tags,
            post.createdAt(),
            post.city(),
            post.isMine()
        );
    }

    private String derivePlazaCategory(PostPayload post) {
        int index = Math.floorMod(post.id().hashCode(), PLAZA_CATEGORIES.size());
        return PLAZA_CATEGORIES.get(index);
    }

    private String derivePlazaTitle(String content) {
        String clean = normalizeText(content, 80);
        if (clean.isBlank()) {
            return null;
        }
        String firstLine = clean.lines()
            .map(String::trim)
            .filter(line -> !line.isBlank())
            .findFirst()
            .orElse(clean);
        return firstLine.length() > 20 ? firstLine.substring(0, 20) + "..." : firstLine;
    }

    private List<String> normalizePlazaImageUrls(List<String> imageUrls) {
        if (imageUrls == null || imageUrls.isEmpty()) {
            return List.of();
        }
        List<String> normalized = new ArrayList<>();
        for (String rawUrl : imageUrls) {
            String cleanUrl = normalizeOptionalText(rawUrl, 255);
            if (!cleanUrl.isBlank() && !normalized.contains(cleanUrl)) {
                normalized.add(cleanUrl);
            }
            if (normalized.size() >= 3) {
                break;
            }
        }
        return normalized;
    }

    private List<String> normalizePlazaTags(List<String> tags, String category) {
        List<String> normalized = new ArrayList<>();
        if (tags != null) {
            for (String rawTag : tags) {
                String cleanTag = normalizeOptionalText(rawTag, 32);
                if (!cleanTag.isBlank() && !normalized.contains(cleanTag)) {
                    normalized.add(cleanTag);
                }
                if (normalized.size() >= 4) {
                    break;
                }
            }
        }
        if (normalized.isEmpty()) {
            normalized.add(plazaCategoryTitle(category));
            normalized.add("广场");
        } else if (!normalized.contains(plazaCategoryTitle(category))) {
            normalized.add(0, plazaCategoryTitle(category));
        }
        return normalized.stream().limit(4).toList();
    }

    private List<String> defaultPlazaTags(PostPayload post, String category) {
        List<String> tags = new ArrayList<>();
        tags.add(plazaCategoryTitle(category));
        String emotionTag = plazaEmotionTag(post.emotion());
        if (!emotionTag.isBlank()) {
            tags.add(emotionTag);
        }
        for (String profileTag : post.author().profileTags()) {
            if (!profileTag.isBlank() && !tags.contains(profileTag)) {
                tags.add(profileTag);
            }
            if (tags.size() >= 4) {
                break;
            }
        }
        return tags.stream().limit(4).toList();
    }

    private Map<UUID, List<ReplySnippetPayload>> loadHelpReplies(List<HelpPostRow> rows) {
        Map<UUID, List<ReplySnippetPayload>> repliesByPost = new HashMap<>();
        if (rows.isEmpty()) {
            return repliesByPost;
        }

        List<String> ids = rows.stream().map(row -> row.id().toString()).toList();
        String placeholders = String.join(",", ids.stream().map(id -> "?").toList());
        String sql = """
                SELECT hpc.id, hpc.help_post_id, u.display_name, hpc.content, hpc.created_at
                FROM help_post_comments hpc
                JOIN users u ON u.id = hpc.author_user_id
                WHERE hpc.help_post_id IN (%s)
                ORDER BY hpc.created_at DESC
            """.formatted(placeholders);
        List<HelpReplyRecord> replies = jdbcTemplate.query(
            sql,
            (rs, rowNum) -> new HelpReplyRecord(
                UUID.fromString(rs.getString("id")),
                UUID.fromString(rs.getString("help_post_id")),
                rs.getString("display_name"),
                rs.getString("content"),
                rs.getTimestamp("created_at").toInstant()
            ),
            ids.toArray()
        );

        for (HelpReplyRecord reply : replies) {
            repliesByPost.computeIfAbsent(reply.postId(), ignored -> new ArrayList<>())
                .add(new ReplySnippetPayload(reply.id(), reply.authorName(), reply.content(), reply.createdAt()));
        }
        return repliesByPost;
    }

    private int recommendationScore(UserSummaryPayload viewer, PostPayload post) {
        long ageHours = Math.max(0, Duration.between(post.createdAt(), Instant.now()).toHours());
        int agePenalty = (int) Math.min(ageHours < 24 ? ageHours / 2 : ageHours, 72);
        int cityBonus = viewer.city().equals(post.city()) ? 4 : 0;
        int followBonus = post.isMutualFollow() ? 8 : (post.isFollowingAuthor() ? 2 : 0);
        return post.likeCount() * 3 + post.commentCount() * 5 + cityBonus + followBonus - agePenalty;
    }

    private int normalizeLimit(int limit) {
        if (limit <= 0) {
            return 20;
        }
        return Math.min(limit, 50);
    }

    private TimeCursor parseTimeCursor(String cursor) {
        if (cursor == null || cursor.isBlank()) {
            return null;
        }
        String[] parts = cursor.split(",", 2);
        require(parts.length == 2, 422, "CURSOR_INVALID", "分页游标不合法。");
        try {
            return new TimeCursor(Instant.ofEpochMilli(Long.parseLong(parts[0])), UUID.fromString(parts[1]));
        } catch (Exception ignored) {
            throw new ApiException(422, "CURSOR_INVALID", "分页游标不合法。");
        }
    }

    private String encodeTimeCursor(PostPayload post) {
        return post.createdAt().toEpochMilli() + "," + post.id();
    }

    private String encodeTimeCursor(Instant createdAt, UUID id) {
        return createdAt.toEpochMilli() + "," + id;
    }

    private RecommendationCursor parseRecommendationCursor(String cursor) {
        if (cursor == null || cursor.isBlank()) {
            return null;
        }
        String[] parts = cursor.split(",", 3);
        require(parts.length == 3, 422, "CURSOR_INVALID", "分页游标不合法。");
        try {
            return new RecommendationCursor(
                Integer.parseInt(parts[0]),
                Instant.ofEpochMilli(Long.parseLong(parts[1])),
                UUID.fromString(parts[2])
            );
        } catch (Exception ignored) {
            throw new ApiException(422, "CURSOR_INVALID", "分页游标不合法。");
        }
    }

    private int compareRecommendation(ScoredPost scoredPost, RecommendationCursor cursor) {
        if (scoredPost.score() != cursor.score()) {
            return Integer.compare(cursor.score(), scoredPost.score());
        }
        int createdAtComparison = cursor.createdAt().compareTo(scoredPost.post().createdAt());
        if (createdAtComparison != 0) {
            return createdAtComparison;
        }
        return cursor.postId().toString().compareTo(scoredPost.post().id().toString());
    }

    private String encodeRecommendationCursor(List<ScoredPost> rankedPosts, UUID postId) {
        return rankedPosts.stream()
            .filter(item -> item.post().id().equals(postId))
            .findFirst()
            .map(item -> item.score() + "," + item.post().createdAt().toEpochMilli() + "," + item.post().id())
            .orElse(null);
    }

    private PostPayload selectReceivedNote(List<PostPayload> candidates, UUID viewerUserId, boolean preferFreshFirst) {
        if (preferFreshFirst) {
            List<PostPayload> freshCandidates = candidates.stream()
                .filter(post -> Duration.between(post.createdAt(), Instant.now()).toHours() <= 48)
                .toList();
            if (!freshCandidates.isEmpty()) {
                return freshCandidates.getFirst();
            }
        }
        return pickReceivedNote(candidates, viewerUserId);
    }

    private PostPayload pickReceivedNote(List<PostPayload> candidates, UUID viewerUserId) {
        int poolSize = Math.min(candidates.size(), 12);
        if (poolSize == 1) {
            return candidates.getFirst();
        }

        int seed = Math.abs((viewerUserId + ":" + Instant.now().truncatedTo(ChronoUnit.MINUTES)).hashCode());
        return candidates.get(seed % poolSize);
    }

    private Set<UUID> receivedPostIds(UUID userId) {
        List<UUID> ids = jdbcTemplate.query(
            "SELECT post_id FROM note_receipts WHERE user_id = ?",
            (rs, rowNum) -> UUID.fromString(rs.getString("post_id")),
            userId.toString()
        );
        return new HashSet<>(ids);
    }

    private void storeNoteReceipt(UUID userId, UUID postId) {
        jdbcTemplate.update(
            """
                INSERT INTO note_receipts (id, user_id, post_id, created_at)
                VALUES (?, ?, ?, UTC_TIMESTAMP(3))
                ON DUPLICATE KEY UPDATE
                  post_id = VALUES(post_id)
            """,
            UUID.randomUUID().toString(),
            userId.toString(),
            postId.toString()
        );
    }

    private PostPayload fetchPost(UUID viewerUserId, UUID postId) {
        PostPayload post = findPost(viewerUserId, postId);
        if (post == null) {
            throw new ApiException(404, "POST_NOT_FOUND", "动态不存在。");
        }
        return post;
    }

    private PostPayload fetchHelpPost(UUID viewerUserId, UUID postId, boolean includeHiddenForOwner) {
        PostPayload post = findHelpPost(viewerUserId, postId, includeHiddenForOwner);
        if (post == null) {
            throw new ApiException(404, "HELP_POST_NOT_FOUND", "求助内容不存在。");
        }
        return post;
    }

    private PostPayload findPost(UUID viewerUserId, UUID postId) {
        String sql = """
            SELECT
              p.id,
              p.author_user_id,
              p.content,
              p.emotion,
              p.city,
              p.created_at,
              u.display_name,
              u.avatar_symbol,
              u.avatar_url,
              u.city AS author_city,
              u.tagline,
              u.age,
              u.gender,
              u.profile_tags,
              (SELECT COUNT(*) FROM post_likes pl WHERE pl.post_id = p.id) AS like_count,
              (SELECT COUNT(*) FROM post_comments pc WHERE pc.post_id = p.id) AS comment_count,
              EXISTS(SELECT 1 FROM post_likes pl2 WHERE pl2.post_id = p.id AND pl2.user_id = ?) AS is_liked,
              EXISTS(SELECT 1 FROM user_follows uf WHERE uf.follower_user_id = ? AND uf.followee_user_id = p.author_user_id) AS is_following_author,
              EXISTS(
                SELECT 1
                FROM user_follows uf1
                JOIN user_follows uf2
                  ON uf1.follower_user_id = uf2.followee_user_id
                 AND uf1.followee_user_id = uf2.follower_user_id
                WHERE uf1.follower_user_id = ?
                  AND uf1.followee_user_id = p.author_user_id
              ) AS is_mutual_follow
            FROM posts p
            JOIN users u ON u.id = p.author_user_id
            WHERE p.deleted_at IS NULL
              AND p.status = 'approved'
              AND p.id = ?
            LIMIT 1
        """;
        List<PostRow> rows = jdbcTemplate.query(
            sql,
            postRowMapper(),
            viewerUserId.toString(),
            viewerUserId.toString(),
            viewerUserId.toString(),
            postId.toString()
        );
        if (rows.isEmpty()) {
            return null;
        }
        PostRow row = rows.getFirst();
        Map<UUID, List<ReplySnippetPayload>> repliesByPost = loadReplies(rows);
        return toPostPayload(viewerUserId, row, repliesByPost.getOrDefault(row.id(), List.of()));
    }

    private PostPayload findHelpPost(UUID viewerUserId, UUID postId, boolean includeHiddenForOwner) {
        StringBuilder sql = new StringBuilder(
            """
                SELECT
                  hp.id,
                  hp.author_user_id,
                  hp.category,
                  hp.content,
                  hp.appendix,
                  hp.city,
                  hp.status,
                  hp.is_hidden_by_author,
                  hp.created_at,
                  hp.updated_at,
                  u.display_name,
                  u.avatar_symbol,
                  u.avatar_url,
                  u.city AS author_city,
                  u.tagline,
                  u.age,
                  u.gender,
                  u.profile_tags,
                  0 AS like_count,
                  (SELECT COUNT(*) FROM help_post_comments hpc WHERE hpc.help_post_id = hp.id) AS comment_count,
                  FALSE AS is_liked,
                  EXISTS(SELECT 1 FROM user_follows uf WHERE uf.follower_user_id = ? AND uf.followee_user_id = hp.author_user_id) AS is_following_author,
                  EXISTS(
                    SELECT 1
                    FROM user_follows uf1
                    JOIN user_follows uf2
                      ON uf1.follower_user_id = uf2.followee_user_id
                     AND uf1.followee_user_id = uf2.follower_user_id
                    WHERE uf1.follower_user_id = ?
                      AND uf1.followee_user_id = hp.author_user_id
                  ) AS is_mutual_follow
                FROM help_posts hp
                JOIN users u ON u.id = hp.author_user_id
                WHERE hp.deleted_at IS NULL
                  AND hp.moderation_status = 'approved'
                  AND hp.id = ?
            """
        );
        List<Object> args = new ArrayList<>();
        args.add(viewerUserId.toString());
        args.add(viewerUserId.toString());
        args.add(postId.toString());

        if (!includeHiddenForOwner) {
            sql.append(" AND hp.is_hidden_by_author = FALSE");
        } else {
            sql.append(" AND (hp.is_hidden_by_author = FALSE OR hp.author_user_id = ?)");
            args.add(viewerUserId.toString());
        }
        sql.append(" LIMIT 1");

        List<HelpPostRow> rows = jdbcTemplate.query(sql.toString(), helpPostRowMapper(), args.toArray());
        if (rows.isEmpty()) {
            return null;
        }
        HelpPostRow row = rows.getFirst();
        Map<UUID, List<ReplySnippetPayload>> repliesByPost = loadHelpReplies(rows);
        return toHelpPostPayload(viewerUserId, row, repliesByPost.getOrDefault(row.id(), List.of()));
    }

    private List<InteractionPayload> listInteractions(UUID userId) {
        return jdbcTemplate.query(
            """
                SELECT id, kind, title, detail, created_at, is_unread
                     , related_post_id, related_user_id
                FROM notifications
                WHERE user_id = ?
                ORDER BY created_at DESC
                LIMIT 40
            """,
            (rs, rowNum) -> new InteractionPayload(
                UUID.fromString(rs.getString("id")),
                rs.getString("kind"),
                rs.getString("title"),
                rs.getString("detail"),
                rs.getTimestamp("created_at").toInstant(),
                rs.getBoolean("is_unread"),
                optionalUuid(rs, "related_post_id"),
                optionalUuid(rs, "related_user_id")
            ),
            userId.toString()
        );
    }

    private List<ContactPayload> listContacts(UUID userId) {
        return jdbcTemplate.query(
            """
                SELECT
                  u.id,
                  u.display_name,
                  u.avatar_symbol,
                  u.avatar_url,
                  u.city,
                  u.tagline,
                  u.age,
                  u.gender,
                  u.profile_tags,
                  cn.nickname,
                  GREATEST(f1.created_at, f2.created_at) AS matched_at,
                  (
                    SELECT dm.content
                    FROM direct_messages dm
                    WHERE (
                      (dm.sender_user_id = ? AND dm.recipient_user_id = u.id)
                      OR
                      (dm.sender_user_id = u.id AND dm.recipient_user_id = ?)
                    )
                    ORDER BY dm.created_at DESC
                    LIMIT 1
                  ) AS latest_message,
                  (
                    SELECT n.detail
                    FROM notifications n
                    WHERE n.user_id = ?
                      AND n.related_user_id = u.id
                    ORDER BY n.created_at DESC
                    LIMIT 1
                  ) AS latest_note
                  ,
                  (
                    SELECT COUNT(*)
                    FROM direct_messages dm_unread
                    WHERE dm_unread.sender_user_id = u.id
                      AND dm_unread.recipient_user_id = ?
                      AND dm_unread.read_at IS NULL
                  ) AS unread_message_count
                FROM user_follows f1
                JOIN user_follows f2
                  ON f1.follower_user_id = f2.followee_user_id
                 AND f1.followee_user_id = f2.follower_user_id
                JOIN users u ON u.id = f1.followee_user_id
                LEFT JOIN contact_nicknames cn
                  ON cn.owner_user_id = f1.follower_user_id
                 AND cn.target_user_id = u.id
                WHERE f1.follower_user_id = ?
                ORDER BY matched_at DESC
                LIMIT 30
            """,
            (rs, rowNum) -> {
                String rawDisplayName = rs.getString("display_name");
                String nickname = rs.getString("nickname");
                String displayName = nickname == null || nickname.isBlank() ? rawDisplayName : nickname;
                return new ContactPayload(
                    UUID.fromString(rs.getString("id")),
                    new UserSummaryPayload(
                        UUID.fromString(rs.getString("id")),
                        rawDisplayName,
                        rs.getString("avatar_symbol"),
                        rs.getString("avatar_url"),
                        rs.getString("city"),
                        rs.getString("tagline"),
                        optionalInt(rs, "age"),
                        rs.getString("gender"),
                        parseProfileTags(rs.getString("profile_tags"))
                    ),
                    displayName,
                    rawDisplayName,
                    nickname,
                    "互相关注 " + relativeDayLabel(rs.getTimestamp("matched_at").toInstant()),
                    latestContactNote(rs),
                    contactSharedTopic(rs.getString("profile_tags")),
                    rs.getInt("unread_message_count")
                );
            },
            userId.toString(),
            userId.toString(),
            userId.toString(),
            userId.toString(),
            userId.toString()
        );
    }

    private String latestContactNote(ResultSet rs) throws SQLException {
        String latestMessage = rs.getString("latest_message");
        if (latestMessage != null && !latestMessage.isBlank()) {
            return latestMessage;
        }
        String latestNote = rs.getString("latest_note");
        return latestNote == null ? "可以从发现页继续找话题。" : latestNote;
    }

    private ProfilePayload buildProfile(UUID userId) {
        UserSummaryPayload user = fetchUserSummary(userId);
        int postCount = count("SELECT COUNT(*) FROM posts WHERE author_user_id = ? AND deleted_at IS NULL", userId.toString());
        int followingCount = count("SELECT COUNT(*) FROM user_follows WHERE follower_user_id = ?", userId.toString());
        int followerCount = count("SELECT COUNT(*) FROM user_follows WHERE followee_user_id = ?", userId.toString());
        int contactCount = listContacts(userId).size();
        Timestamp createdAtRaw = jdbcTemplate.queryForObject("SELECT created_at FROM users WHERE id = ?", Timestamp.class, userId.toString());
        Instant createdAt = createdAtRaw == null ? Instant.now() : createdAtRaw.toInstant();

        return new ProfilePayload(
            user.displayName(),
            user.avatarUrl(),
            user.tagline(),
            user.city(),
            user.age(),
            user.gender(),
            user.profileTags(),
            "已加入悸动 " + relativeDayLabel(createdAt),
            postCount,
            followingCount,
            followerCount,
            contactCount
        );
    }

    private ConversationPayload loadConversation(UUID viewerUserId, UUID contactUserId, TimeCursor before, int limit, int newlyReadCount) {
        int normalizedLimit = normalizeLimit(limit);
        UserSummaryPayload contactUser = fetchUserSummary(contactUserId);
        ContactPayload contactPayload = listContacts(viewerUserId).stream()
            .filter(item -> item.user().id().equals(contactUserId))
            .findFirst()
            .orElseGet(() -> new ContactPayload(
                contactUser.id(),
                contactUser,
                contactUser.displayName(),
                contactUser.displayName(),
                null,
                "刚成为联系人",
                "可以从这里继续慢慢聊。",
                "情绪陪伴",
                0
            ));

        StringBuilder sql = new StringBuilder(
            """
                SELECT dm.id, dm.sender_user_id, dm.content, dm.created_at, dm.read_at,
                       u.id AS user_id, u.display_name, u.avatar_symbol, u.avatar_url, u.city, u.tagline, u.age, u.gender, u.profile_tags
                FROM direct_messages dm
                JOIN users u ON u.id = dm.sender_user_id
                WHERE (
                  (dm.sender_user_id = ? AND dm.recipient_user_id = ?)
                  OR
                  (dm.sender_user_id = ? AND dm.recipient_user_id = ?)
                )
            """
        );

        List<Object> args = new ArrayList<>(List.of(
            viewerUserId.toString(),
            contactUserId.toString(),
            contactUserId.toString(),
            viewerUserId.toString()
        ));

        if (before != null) {
            sql.append(" AND (dm.created_at < ? OR (dm.created_at = ? AND dm.id < ?))");
            Timestamp beforeTimestamp = Timestamp.from(before.createdAt());
            args.add(beforeTimestamp);
            args.add(beforeTimestamp);
            args.add(before.postId().toString());
        }

        sql.append(" ORDER BY dm.created_at DESC, dm.id DESC LIMIT ?");
        args.add(normalizedLimit + 1);

        List<DirectMessagePayload> page = jdbcTemplate.query(
            sql.toString(),
            (rs, rowNum) -> mapDirectMessage(rs, viewerUserId),
            args.toArray()
        );

        boolean hasOlder = page.size() > normalizedLimit;
        List<DirectMessagePayload> visibleMessages = new ArrayList<>(hasOlder ? page.subList(0, normalizedLimit) : page);
        visibleMessages.sort(Comparator.comparing(DirectMessagePayload::createdAt).thenComparing(item -> item.id().toString()));

        String nextCursor = hasOlder && !visibleMessages.isEmpty()
            ? encodeTimeCursor(visibleMessages.getFirst().createdAt(), visibleMessages.getFirst().id())
            : null;

        return new ConversationPayload(contactPayload, visibleMessages, nextCursor, hasOlder, newlyReadCount);
    }

    private void requireMutualFollow(UUID userId, UUID contactUserId) {
        require(!userId.equals(contactUserId), 422, "CONTACT_SELF_NOT_ALLOWED", "不能给自己发消息。");
        fetchUserSummary(contactUserId);
        require(
            isMutualFollow(userId, contactUserId),
            403,
            "CONTACT_REQUIRED",
            "只有互相关注成为联系人后，才可以继续聊天。"
        );
    }

    private void requireAccountAllowed(UUID userId, boolean chatAction) {
        AccountStatus status = loadAccountStatus(userId);
        require(!status.isBanned(), 403, "ACCOUNT_BANNED", "当前账号已被限制使用，请联系管理员。");
        if (chatAction) {
            require(!status.isChatBlocked(), 403, "CHAT_BLOCKED", "当前账号暂时被限制私聊。");
        }
    }

    private void requireUsersNotBlocked(UUID leftUserId, UUID rightUserId) {
        Integer blocked = jdbcTemplate.queryForObject(
            """
                SELECT COUNT(*)
                FROM user_blocks
                WHERE (owner_user_id = ? AND blocked_user_id = ?)
                   OR (owner_user_id = ? AND blocked_user_id = ?)
            """,
            Integer.class,
            leftUserId.toString(),
            rightUserId.toString(),
            rightUserId.toString(),
            leftUserId.toString()
        );
        require(blocked == null || blocked == 0, 403, "CHAT_BLOCKED_BY_USER", "当前无法和这位联系人继续聊天。");
    }

    private AccountStatus loadAccountStatus(UUID userId) {
        return jdbcTemplate.query(
            """
                SELECT is_banned, is_chat_blocked
                FROM user_status_flags
                WHERE user_id = ?
                LIMIT 1
            """,
            rs -> rs.next() ? new AccountStatus(rs.getBoolean("is_banned"), rs.getBoolean("is_chat_blocked")) : AccountStatus.normal(),
            userId.toString()
        );
    }

    private void enforceRateLimit(
        UUID userId,
        String sql,
        int maxCount,
        long windowSeconds,
        String code,
        String message
    ) {
        if (maxCount <= 0 || windowSeconds <= 0) {
            return;
        }
        Timestamp since = Timestamp.from(Instant.now().minusSeconds(windowSeconds));
        Integer count = jdbcTemplate.queryForObject(sql, Integer.class, userId.toString(), since);
        require(count == null || count < maxCount, 429, code, message);
    }

    private void requireContentAllowed(String content, String message) {
        String lowered = content == null ? "" : content.toLowerCase(Locale.ROOT);
        if (lowered.isBlank()) {
            return;
        }
        for (String keyword : sensitiveKeywords()) {
            if (!keyword.isBlank() && lowered.contains(keyword)) {
                throw new ApiException(422, "CONTENT_REJECTED", message);
            }
        }
    }

    private List<String> sensitiveKeywords() {
        if (moderationSensitiveKeywords == null || moderationSensitiveKeywords.isBlank()) {
            return List.of();
        }
        return List.of(moderationSensitiveKeywords.split(","))
            .stream()
            .map(item -> item.trim().toLowerCase(Locale.ROOT))
            .filter(item -> !item.isBlank())
            .toList();
    }

    private ClientContextPayload fetchClientContext(UUID userId) {
        return jdbcTemplate.query(
            """
                SELECT device_id,
                       platform,
                       app_version,
                       location_permission,
                       notification_permission,
                       photo_permission,
                       camera_permission,
                       latitude,
                       longitude,
                       location_accuracy_meters,
                       city_snapshot,
                       push_token,
                       last_located_at
                FROM user_client_contexts
                WHERE user_id = ?
                LIMIT 1
            """,
            rs -> rs.next() ? mapClientContext(rs) : emptyClientContext(),
            userId.toString()
        );
    }

    private ClientContextPayload mapClientContext(ResultSet rs) throws SQLException {
        Timestamp lastLocatedAt = rs.getTimestamp("last_located_at");
        return new ClientContextPayload(
            rs.getString("device_id"),
            rs.getString("platform"),
            rs.getString("app_version"),
            rs.getString("location_permission"),
            rs.getString("notification_permission"),
            rs.getString("photo_permission"),
            rs.getString("camera_permission"),
            nullableDouble(rs, "latitude"),
            nullableDouble(rs, "longitude"),
            nullableInteger(rs, "location_accuracy_meters"),
            rs.getString("city_snapshot"),
            rs.getString("push_token"),
            lastLocatedAt == null ? null : lastLocatedAt.toInstant()
        );
    }

    private ClientContextPayload emptyClientContext() {
        return new ClientContextPayload(
            null,
            "ios",
            null,
            "unknown",
            "unknown",
            "unknown",
            "unknown",
            null,
            null,
            null,
            null,
            null,
            null
        );
    }

    private MembershipStatusPayload buildMembershipStatus(UUID userId) {
        MembershipStateRow state = jdbcTemplate.query(
            """
                SELECT tier, status, plan_code, started_at, expires_at, latest_order_id
                FROM user_memberships
                WHERE user_id = ?
                LIMIT 1
            """,
            rs -> rs.next()
                ? new MembershipStateRow(
                    rs.getString("tier"),
                    rs.getString("status"),
                    rs.getString("plan_code"),
                    timestampToInstant(rs.getTimestamp("started_at")),
                    timestampToInstant(rs.getTimestamp("expires_at")),
                    rs.getString("latest_order_id")
                )
                : null,
            userId.toString()
        );

        MembershipOrderPayload latestOrder = fetchLatestMembershipOrder(userId);
        List<MembershipPlanPayload> plans = listMembershipPlans();
        return new MembershipStatusPayload(
            state == null ? "free" : effectiveMembershipTier(state),
            state == null ? "inactive" : effectiveMembershipStatus(state),
            state == null ? null : state.planCode(),
            state == null ? null : state.startedAt(),
            state == null ? null : state.expiresAt(),
            latestOrder,
            plans
        );
    }

    private CloneSpacePayload buildCloneSpace(UUID userId, boolean includeHidden, int limit) {
        CloneProfilePayload profile = loadCloneProfile(userId);
        List<CloneNotePayload> items = listCloneNotes(userId, includeHidden, limit);
        int hiddenCount = cloneHiddenCount(userId);
        return new CloneSpacePayload(profile, items, hiddenCount);
    }

    private CloneProfilePayload loadCloneProfile(UUID userId) {
        CloneProfilePayload profile = jdbcTemplate.query(
            """
                SELECT nickname, gender, age, avatar_url, is_enabled, updated_at
                FROM clone_profiles
                WHERE user_id = ?
                LIMIT 1
            """,
            rs -> rs.next()
                ? new CloneProfilePayload(
                    rs.getBoolean("is_enabled"),
                    rs.getString("nickname"),
                    rs.getString("gender"),
                    optionalInt(rs, "age"),
                    rs.getString("avatar_url"),
                    timestampToInstant(rs.getTimestamp("updated_at"))
                )
                : null,
            userId.toString()
        );

        if (profile != null) {
            return profile;
        }

        UserSummaryPayload viewer = fetchUserSummary(userId);
        return new CloneProfilePayload(
            false,
            viewer.displayName(),
            viewer.gender(),
            viewer.age(),
            viewer.avatarUrl(),
            null
        );
    }

    private List<CloneNotePayload> listCloneNotes(UUID userId, boolean includeHidden, int limit) {
        int resolvedLimit = Math.min(Math.max(limit, 1), 100);
        String sql = """
            SELECT id, content, created_at
            FROM clone_notes
            WHERE user_id = ?
              AND (? OR is_hidden = FALSE)
            ORDER BY created_at DESC, id DESC
            LIMIT ?
        """;
        return jdbcTemplate.query(
            sql,
            (rs, rowNum) -> new CloneNotePayload(
                UUID.fromString(rs.getString("id")),
                rs.getString("content"),
                rs.getTimestamp("created_at").toInstant()
            ),
            userId.toString(),
            includeHidden,
            resolvedLimit
        );
    }

    private int cloneHiddenCount(UUID userId) {
        Integer count = jdbcTemplate.queryForObject(
            """
                SELECT COUNT(*)
                FROM clone_notes
                WHERE user_id = ?
                  AND is_hidden = TRUE
            """,
            Integer.class,
            userId.toString()
        );
        return count == null ? 0 : count;
    }

    private List<CloneCandidatePayload> listCloneReceiveCandidates(UserSummaryPayload viewer) {
        String viewerCity = normalizeText(viewer.city(), 64);
        Integer viewerAge = viewer.age();
        return jdbcTemplate.query(
            """
                SELECT n.id,
                       n.user_id,
                       n.content,
                       n.created_at,
                       COALESCE(cp.nickname, u.display_name) AS nickname,
                       COALESCE(cp.gender, u.gender, '保密') AS gender,
                       COALESCE(cp.age, u.age) AS age,
                       COALESCE(cp.avatar_url, u.avatar_url) AS avatar_url,
                       u.city
                FROM clone_notes n
                JOIN users u ON u.id = n.user_id
                LEFT JOIN clone_profiles cp ON cp.user_id = n.user_id
                WHERE n.user_id <> ?
                  AND n.is_hidden = FALSE
                ORDER BY n.created_at DESC, n.id DESC
                LIMIT 120
            """,
            (rs, rowNum) -> new CloneCandidatePayload(
                UUID.fromString(rs.getString("id")),
                UUID.fromString(rs.getString("user_id")),
                rs.getString("nickname"),
                rs.getString("gender"),
                optionalInt(rs, "age"),
                rs.getString("avatar_url"),
                rs.getString("content"),
                rs.getTimestamp("created_at").toInstant(),
                rs.getString("city"),
                cloneReceiveScore(
                    viewerCity,
                    normalizeText(rs.getString("city"), 64),
                    viewerAge,
                    optionalInt(rs, "age"),
                    rs.getTimestamp("created_at").toInstant()
                )
            ),
            viewer.id().toString()
        );
    }

    private int cloneReceiveScore(String viewerCity, String authorCity, Integer viewerAge, Integer authorAge, Instant noteCreatedAt) {
        int score = 0;
        if (!viewerCity.isBlank() && viewerCity.equalsIgnoreCase(authorCity)) {
            score += 20;
        }
        if (viewerAge != null && authorAge != null) {
            score += Math.max(0, 18 - Math.min(Math.abs(viewerAge - authorAge), 18));
        }
        long hours = Math.max(0, Duration.between(noteCreatedAt, Instant.now()).toHours());
        score += (int) Math.max(0, 24 - Math.min(hours, 24));
        return score;
    }

    private CloneCandidatePayload selectCloneReceivedNote(List<CloneCandidatePayload> candidates, UUID viewerUserId) {
        List<CloneCandidatePayload> ranked = candidates.stream()
            .sorted(
                Comparator.comparingInt(CloneCandidatePayload::score).reversed()
                    .thenComparing(CloneCandidatePayload::noteCreatedAt, Comparator.reverseOrder())
                    .thenComparing(CloneCandidatePayload::noteId)
            )
            .toList();
        int poolSize = Math.min(ranked.size(), 12);
        if (poolSize == 1) {
            return ranked.getFirst();
        }
        int seed = Math.abs((viewerUserId + ":clone:" + Instant.now().truncatedTo(ChronoUnit.MINUTES)).hashCode());
        return ranked.get(seed % poolSize);
    }

    private Set<UUID> receivedCloneNoteIds(UUID userId) {
        List<UUID> ids = jdbcTemplate.query(
            "SELECT note_id FROM clone_note_receipts WHERE user_id = ?",
            (rs, rowNum) -> UUID.fromString(rs.getString("note_id")),
            userId.toString()
        );
        return new HashSet<>(ids);
    }

    private void requireCloneNoteReceipt(UUID userId, UUID noteId) {
        Integer existing = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM clone_note_receipts WHERE user_id = ? AND note_id = ?",
            Integer.class,
            userId.toString(),
            noteId.toString()
        );
        require(existing != null && existing > 0, 404, "CLONE_RECEIPT_NOT_FOUND", "这条分身纸条暂时不可见。");
    }

    private CloneReceivedNotePayload fetchCloneReceivedNote(UUID viewerUserId, UUID noteId) {
        CloneReceivedNotePayload payload = jdbcTemplate.query(
            """
                SELECT r.id,
                       r.note_id,
                       r.created_at AS received_at,
                       r.user_id AS viewer_user_id,
                       n.content,
                       n.created_at AS note_created_at,
                       n.user_id AS author_user_id,
                       COALESCE(cp.nickname, u.display_name) AS nickname,
                       COALESCE(cp.gender, u.gender, '保密') AS gender,
                       COALESCE(cp.age, u.age) AS age,
                       COALESCE(cp.avatar_url, u.avatar_url) AS avatar_url
                FROM clone_note_receipts r
                JOIN clone_notes n ON n.id = r.note_id
                JOIN users u ON u.id = n.user_id
                LEFT JOIN clone_profiles cp ON cp.user_id = n.user_id
                WHERE r.user_id = ?
                  AND r.note_id = ?
                LIMIT 1
            """,
            rs -> rs.next() ? mapCloneReceivedNote(rs) : null,
            viewerUserId.toString(),
            noteId.toString()
        );
        require(payload != null, 404, "CLONE_RECEIPT_NOT_FOUND", "这条分身纸条暂时不可见。");
        return payload;
    }

    private List<ReplySnippetPayload> buildCloneReplies(UUID noteId) {
        return jdbcTemplate.query(
            """
                SELECT c.id,
                       c.content,
                       c.created_at,
                       COALESCE(cp.nickname, u.display_name) AS author_name
                FROM clone_note_comments c
                JOIN users u ON u.id = c.author_user_id
                LEFT JOIN clone_profiles cp ON cp.user_id = c.author_user_id
                WHERE c.note_id = ?
                ORDER BY c.created_at DESC, c.id DESC
                LIMIT 6
            """,
            (rs, rowNum) -> new ReplySnippetPayload(
                UUID.fromString(rs.getString("id")),
                rs.getString("author_name"),
                rs.getString("content"),
                rs.getTimestamp("created_at").toInstant()
            ),
            noteId.toString()
        );
    }

    private int cloneCommentCount(UUID noteId) {
        Integer count = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM clone_note_comments WHERE note_id = ?",
            Integer.class,
            noteId.toString()
        );
        return count == null ? 0 : count;
    }

    private boolean viewerHasCommentedOnCloneNote(UUID viewerUserId, UUID noteId) {
        Integer count = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM clone_note_comments WHERE note_id = ? AND author_user_id = ?",
            Integer.class,
            noteId.toString(),
            viewerUserId.toString()
        );
        return count != null && count > 0;
    }

    private String resolveCloneSpeakerName(UserSummaryPayload user) {
        String nickname = jdbcTemplate.query(
            "SELECT nickname FROM clone_profiles WHERE user_id = ? AND is_enabled = TRUE LIMIT 1",
            rs -> rs.next() ? rs.getString("nickname") : null,
            user.id().toString()
        );
        return normalizeText(nickname, 64).isBlank() ? user.displayName() : nickname;
    }

    private CloneReceivedNotePayload storeCloneNoteReceipt(UUID userId, CloneCandidatePayload selected) {
        jdbcTemplate.update(
            """
                INSERT INTO clone_note_receipts (id, user_id, note_id, is_hidden, created_at)
                VALUES (?, ?, ?, FALSE, UTC_TIMESTAMP(3))
                ON DUPLICATE KEY UPDATE
                  note_id = VALUES(note_id),
                  is_hidden = FALSE
            """,
            UUID.randomUUID().toString(),
            userId.toString(),
            selected.noteId().toString()
        );
        CloneNoteReceiptRow receipt = jdbcTemplate.query(
            """
                SELECT id, note_id, created_at
                FROM clone_note_receipts
                WHERE user_id = ?
                  AND note_id = ?
                LIMIT 1
            """,
            rs -> rs.next()
                ? new CloneNoteReceiptRow(
                    UUID.fromString(rs.getString("id")),
                    UUID.fromString(rs.getString("note_id")),
                    rs.getTimestamp("created_at").toInstant()
                )
                : null,
            userId.toString(),
            selected.noteId().toString()
        );
        require(receipt != null, 500, "CLONE_RECEIPT_PERSIST_FAILED", "分身纸条收取失败，请稍后再试。");
        return new CloneReceivedNotePayload(
            receipt.id(),
            selected.noteId(),
            new CloneAuthorPayload(
                selected.authorUserId(),
                selected.nickname(),
                selected.gender(),
                selected.age(),
                selected.avatarUrl()
            ),
            selected.content(),
            selected.noteCreatedAt(),
            receipt.createdAt(),
            cloneCommentCount(selected.noteId()),
            buildCloneReplies(selected.noteId()),
            viewerHasCommentedOnCloneNote(userId, selected.noteId())
        );
    }

    private CloneReceivedNotePayload mapCloneReceivedNote(ResultSet rs) throws SQLException {
        UUID noteId = UUID.fromString(rs.getString("note_id"));
        UUID receiptId = UUID.fromString(rs.getString("id"));
        UUID viewerUserId = UUID.fromString(rs.getString("viewer_user_id"));
        return new CloneReceivedNotePayload(
            receiptId,
            noteId,
            new CloneAuthorPayload(
                UUID.fromString(rs.getString("author_user_id")),
                rs.getString("nickname"),
                rs.getString("gender"),
                optionalInt(rs, "age"),
                rs.getString("avatar_url")
            ),
            rs.getString("content"),
            rs.getTimestamp("note_created_at").toInstant(),
            rs.getTimestamp("received_at").toInstant(),
            cloneCommentCount(noteId),
            buildCloneReplies(noteId),
            viewerHasCommentedOnCloneNote(viewerUserId, noteId)
        );
    }

    private int normalizeDirectoryLimit(int limit) {
        if (limit <= 0) {
            return 24;
        }
        return Math.min(limit, 60);
    }

    private void requireCloneMembership(UUID userId) {
        String tier = loadEffectiveMembershipTier(userId);
        require(!"free".equalsIgnoreCase(tier), 403, "CLONE_MEMBERSHIP_REQUIRED", "分身是更私密的会员空间，开通会员后即可使用。");
    }

    private void requireActiveCloneProfile(UUID userId) {
        Boolean enabled = jdbcTemplate.query(
            """
                SELECT is_enabled
                FROM clone_profiles
                WHERE user_id = ?
                LIMIT 1
            """,
            rs -> rs.next() ? rs.getBoolean("is_enabled") : null,
            userId.toString()
        );
        require(Boolean.TRUE.equals(enabled), 409, "CLONE_PROFILE_INACTIVE", "请先完善并开启分身资料，再继续使用分身互动。");
    }

    private String normalizeMembershipChannel(String raw) {
        String normalized = normalizeText(raw, 32).toLowerCase(Locale.ROOT).replace('-', '_');
        return switch (normalized) {
        case "online", "nearby", "recommended" -> normalized;
        case "superrecommended", "super_recommended" -> "super_recommended";
        default -> throw new ApiException(422, "MEMBERSHIP_CHANNEL_INVALID", "会员频道不合法。");
        };
    }

    private boolean isMembershipChannelUnlocked(String channel, String tier) {
        return switch (channel) {
        case "online" -> true;
        case "nearby", "recommended" -> "monthly".equalsIgnoreCase(tier) || "lifetime".equalsIgnoreCase(tier);
        case "super_recommended" -> "lifetime".equalsIgnoreCase(tier);
        default -> false;
        };
    }

    private String membershipChannelUnlockHint(String channel, boolean locked, String city) {
        return switch (channel) {
        case "online" -> "在线频道默认开放，适合先从实时在线的对象开始破冰。";
        case "nearby" -> locked
            ? "附近频道需要会员解锁，系统会结合你所在城市" + (city == null || city.isBlank() ? "进行同城推荐。" : "「" + city + "」进行同城推荐。")
            : "你已解锁附近频道，可继续查看同城用户并直接发起私信。";
        case "recommended" -> locked
            ? "推荐频道需要会员解锁，系统会根据资料、标签与活跃度给出更高匹配的人选。"
            : "你已解锁推荐频道，当前列表已按资料与表达倾向完成排序。";
        case "super_recommended" -> locked
            ? "超级推荐仅对终身 VIP 开放，用于展示更高质量、更稳定的长期交流对象。"
            : "你已进入超级推荐池，当前展示的是更高匹配质量的人选。";
        default -> "当前频道说明暂不可用。";
        };
    }

    private String resolveDirectoryCity(UUID userId, String fallbackCity) {
        String citySnapshot = jdbcTemplate.query(
            """
                SELECT city_snapshot
                FROM user_client_contexts
                WHERE user_id = ?
                LIMIT 1
            """,
            rs -> rs.next() ? rs.getString("city_snapshot") : null,
            userId.toString()
        );
        if (citySnapshot != null && !citySnapshot.isBlank()) {
            return citySnapshot;
        }
        return fallbackCity == null ? "" : fallbackCity;
    }

    private List<UserSummaryPayload> listMembershipChannelUsers(
        UserSummaryPayload viewer,
        String channel,
        String city,
        int limit
    ) {
        List<DirectoryUserRow> candidates = loadMembershipDirectoryCandidates(viewer.id(), city, channel, Math.max(limit * 4, 40));
        if (candidates.isEmpty()) {
            return List.of();
        }

        Comparator<DirectoryCandidate> comparator = Comparator
            .comparingInt(DirectoryCandidate::score).reversed()
            .thenComparing(DirectoryCandidate::activityAt, Comparator.reverseOrder())
            .thenComparing(candidate -> candidate.user().id().toString(), Comparator.reverseOrder());

        return candidates.stream()
            .map(candidate -> new DirectoryCandidate(
                candidate.user(),
                membershipDirectoryScore(viewer, candidate.user(), channel, city),
                candidate.activityAt()
            ))
            .sorted(comparator)
            .limit(limit)
            .map(DirectoryCandidate::user)
            .toList();
    }

    private List<DirectoryUserRow> loadMembershipDirectoryCandidates(UUID viewerUserId, String city, String channel, int limit) {
        StringBuilder sql = new StringBuilder(
            """
                SELECT
                  id,
                  display_name,
                  avatar_symbol,
                  avatar_url,
                  city,
                  tagline,
                  age,
                  gender,
                  profile_tags,
                  COALESCE(last_login_at, created_at) AS activity_at
                FROM users
                WHERE id <> ?
                  AND (account_status IS NULL OR account_status = 'active')
            """
        );
        List<Object> args = new ArrayList<>();
        args.add(viewerUserId.toString());
        if ("nearby".equals(channel) && city != null && !city.isBlank()) {
            sql.append(" AND city = ?");
            args.add(city);
        }
        sql.append(" ORDER BY activity_at DESC, id DESC LIMIT ?");
        args.add(limit);

        return jdbcTemplate.query(
            sql.toString(),
            (rs, rowNum) -> new DirectoryUserRow(
                mapUser(rs),
                rs.getTimestamp("activity_at").toInstant()
            ),
            args.toArray()
        );
    }

    private int membershipDirectoryScore(UserSummaryPayload viewer, UserSummaryPayload candidate, String channel, String city) {
        int sharedTags = sharedProfileTagCount(viewer.profileTags(), candidate.profileTags());
        int sameCityBonus = city != null && !city.isBlank() && city.equals(candidate.city()) ? 10 : 0;
        int ageGapPenalty = ageGapPenalty(viewer.age(), candidate.age());
        int profileCompleteness = candidate.profileTags().size() * 2 + (candidate.tagline() == null || candidate.tagline().isBlank() ? 0 : 4);

        return switch (channel) {
        case "online" -> 20 + profileCompleteness + sharedTags * 2 - ageGapPenalty;
        case "nearby" -> 40 + sameCityBonus + sharedTags * 3 + profileCompleteness - ageGapPenalty;
        case "recommended" -> 50 + sameCityBonus + sharedTags * 7 + profileCompleteness - ageGapPenalty;
        case "super_recommended" -> 70 + sameCityBonus * 2 + sharedTags * 10 + profileCompleteness * 2 - ageGapPenalty;
        default -> profileCompleteness;
        };
    }

    private int sharedProfileTagCount(List<String> left, List<String> right) {
        if (left == null || right == null || left.isEmpty() || right.isEmpty()) {
            return 0;
        }
        Set<String> leftSet = new HashSet<>();
        for (String item : left) {
            if (item != null && !item.isBlank()) {
                leftSet.add(item.trim().toLowerCase(Locale.ROOT));
            }
        }
        int count = 0;
        for (String item : right) {
            if (item != null && leftSet.contains(item.trim().toLowerCase(Locale.ROOT))) {
                count += 1;
            }
        }
        return count;
    }

    private int ageGapPenalty(Integer viewerAge, Integer candidateAge) {
        if (viewerAge == null || candidateAge == null) {
            return 0;
        }
        int gap = Math.abs(viewerAge - candidateAge);
        return gap <= 2 ? 0 : Math.min((gap - 2) * 2, 16);
    }

    private List<MembershipPlanPayload> listMembershipPlans() {
        return jdbcTemplate.query(
            """
                SELECT plan_code, tier, title, description_text, price, currency, duration_days, is_active
                FROM membership_plans
                WHERE is_active = 1
                ORDER BY sort_order ASC, plan_code ASC
            """,
            (rs, rowNum) -> new MembershipPlanPayload(
                rs.getString("plan_code"),
                rs.getString("tier"),
                rs.getString("title"),
                rs.getString("description_text"),
                rs.getDouble("price"),
                rs.getString("currency"),
                rs.getInt("duration_days"),
                rs.getBoolean("is_active")
            )
        );
    }

    private MembershipPlanRecord fetchMembershipPlan(String planCode) {
        MembershipPlanRecord plan = jdbcTemplate.query(
            """
                SELECT plan_code, tier, title, description_text, price, currency, duration_days, is_active
                FROM membership_plans
                WHERE plan_code = ?
                LIMIT 1
            """,
            rs -> rs.next()
                ? new MembershipPlanRecord(
                    rs.getString("plan_code"),
                    rs.getString("tier"),
                    rs.getString("title"),
                    rs.getString("description_text"),
                    rs.getDouble("price"),
                    rs.getString("currency"),
                    rs.getInt("duration_days"),
                    rs.getBoolean("is_active")
                )
                : null,
            planCode
        );
        require(plan != null, 404, "PLAN_NOT_FOUND", "会员套餐不存在。");
        return plan;
    }

    private MembershipOrderPayload fetchLatestMembershipOrder(UUID userId) {
        return jdbcTemplate.query(
            """
                SELECT id, plan_code, tier, status, amount, currency, purchased_at, expires_at
                FROM membership_orders
                WHERE user_id = ?
                ORDER BY purchased_at DESC
                LIMIT 1
            """,
            rs -> rs.next()
                ? new MembershipOrderPayload(
                    UUID.fromString(rs.getString("id")),
                    rs.getString("plan_code"),
                    rs.getString("tier"),
                    rs.getString("status"),
                    rs.getDouble("amount"),
                    rs.getString("currency"),
                    timestampToInstant(rs.getTimestamp("purchased_at")),
                    timestampToInstant(rs.getTimestamp("expires_at"))
                )
                : null,
            userId.toString()
        );
    }

    private Instant timestampToInstant(Timestamp timestamp) {
        return timestamp == null ? null : timestamp.toInstant();
    }

    private String effectiveMembershipTier(MembershipStateRow state) {
        if (state.expiresAt() != null && state.expiresAt().isBefore(Instant.now())) {
            return "free";
        }
        return state.tier() == null || state.tier().isBlank() ? "free" : state.tier();
    }

    private String effectiveMembershipStatus(MembershipStateRow state) {
        if (state.expiresAt() != null && state.expiresAt().isBefore(Instant.now())) {
            return "expired";
        }
        return state.status() == null || state.status().isBlank() ? "inactive" : state.status();
    }

    private Double nullableDouble(ResultSet rs, String column) throws SQLException {
        double value = rs.getDouble(column);
        return rs.wasNull() ? null : value;
    }

    private Integer nullableInteger(ResultSet rs, String column) throws SQLException {
        int value = rs.getInt(column);
        return rs.wasNull() ? null : value;
    }

    private String normalizePermissionState(String value) {
        String normalized = normalizeText(value, 16).toLowerCase(Locale.ROOT);
        return switch (normalized) {
        case "granted", "denied", "restricted", "provisional" -> normalized;
        case "", "unknown", "not_determined" -> "unknown";
        default -> "unknown";
        };
    }

    private Double normalizeLatitude(Double value) {
        if (value == null || value.isNaN() || value < -90 || value > 90) {
            return null;
        }
        return value;
    }

    private Double normalizeLongitude(Double value) {
        if (value == null || value.isNaN() || value < -180 || value > 180) {
            return null;
        }
        return value;
    }

    private Integer normalizeAccuracy(Integer value) {
        if (value == null || value < 0) {
            return null;
        }
        return Math.min(value, 50000);
    }

    private String normalizeCloneNickname(String value) {
        String clean = normalizeText(value, 64);
        require(clean.length() >= 2, 422, "CLONE_NICKNAME_REQUIRED", "分身昵称至少需要 2 个字。");
        return clean;
    }

    private String normalizeCloneGender(String value) {
        String clean = normalizeText(value, 16);
        require(List.of("男", "女", "保密").contains(clean), 422, "CLONE_GENDER_INVALID", "分身性别不合法。");
        return clean;
    }

    private int normalizeCloneAge(Integer value) {
        require(value != null, 422, "CLONE_AGE_REQUIRED", "请填写分身年龄。");
        require(value >= 18 && value <= 60, 422, "CLONE_AGE_INVALID", "分身年龄需在 18 到 60 岁之间。");
        return value;
    }

    private String normalizeCloneContent(String value) {
        String clean = normalizeText(value, 600);
        require(clean.length() >= 6, 422, "CLONE_CONTENT_TOO_SHORT", "分身内容至少需要 6 个字。");
        require(clean.length() <= 300, 422, "CLONE_CONTENT_TOO_LONG", "分身内容请控制在 300 字以内。");
        return clean;
    }

    private int markMessagesRead(UUID viewerUserId, UUID contactUserId) {
        return jdbcTemplate.update(
            """
                UPDATE direct_messages
                SET read_at = UTC_TIMESTAMP(3)
                WHERE sender_user_id = ?
                  AND recipient_user_id = ?
                  AND read_at IS NULL
            """,
            contactUserId.toString(),
            viewerUserId.toString()
        );
    }

    private void markChatNotificationsRead(UUID viewerUserId, UUID contactUserId) {
        jdbcTemplate.update(
            """
                UPDATE notifications
                SET is_unread = 0
                WHERE user_id = ?
                  AND kind = 'chat'
                  AND related_user_id = ?
                  AND is_unread = 1
            """,
            viewerUserId.toString(),
            contactUserId.toString()
        );
    }

    private boolean ownsInteraction(UUID userId, UUID interactionId) {
        Integer count = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM notifications WHERE id = ? AND user_id = ?",
            Integer.class,
            interactionId.toString(),
            userId.toString()
        );
        return count != null && count > 0;
    }

    private UserSummaryPayload fetchUserSummary(UUID userId) {
        UserSummaryPayload user = jdbcTemplate.query(
            "SELECT id, display_name, avatar_symbol, avatar_url, city, tagline, age, gender, profile_tags FROM users WHERE id = ? LIMIT 1",
            rs -> rs.next() ? mapUser(rs) : null,
            userId.toString()
        );
        if (user == null) {
            throw new ApiException(404, "USER_NOT_FOUND", "用户不存在。");
        }
        return user;
    }

    private UserSummaryPayload createRegisteredUser(String phone, String username, String email, String displayName, PasswordDigest passwordDigest) {
        UUID userId = UUID.randomUUID();
        String avatar = DEMO_AVATARS.get(Math.abs(phone.hashCode()) % DEMO_AVATARS.size());
        String city = DEMO_CITIES.get(Math.abs(phone.hashCode()) % DEMO_CITIES.size());
        String tagline = "同城交友里，也想认真交换一点情绪。";
        int age = 22 + Math.abs(phone.hashCode()) % 9;
        String gender = PROFILE_GENDERS.get(Math.abs(phone.hashCode()) % PROFILE_GENDERS.size());
        String profileTags = defaultProfileTagsForPhone(phone);

        jdbcTemplate.update(
            """
                INSERT INTO users (
                  id, phone, username, email, password_hash, password_salt, password_updated_at, auth_provider, account_status,
                  display_name, avatar_symbol, city, age, gender, tagline, profile_tags, created_at
                )
                VALUES (?, ?, ?, ?, ?, ?, UTC_TIMESTAMP(3), 'password', 'active', ?, ?, ?, ?, ?, ?, ?, UTC_TIMESTAMP(3))
            """,
            userId.toString(),
            phone,
            username,
            email.isBlank() ? null : email,
            passwordDigest.hash(),
            passwordDigest.salt(),
            displayName,
            avatar,
            city,
            age,
            gender,
            tagline,
            profileTags
        );

        return new UserSummaryPayload(userId, displayName, avatar, null, city, tagline, age, gender, parseProfileTags(profileTags));
    }

    private UserSummaryPayload findUserByPhone(String phone) {
        return jdbcTemplate.query(
            "SELECT id, display_name, avatar_symbol, avatar_url, city, tagline, age, gender, profile_tags FROM users WHERE phone = ? LIMIT 1",
            rs -> rs.next() ? mapUser(rs) : null,
            phone
        );
    }

    private AuthSessionPayload createSessionForUser(UserSummaryPayload user, String title, String detail) {
        Instant issuedAt = Instant.now().truncatedTo(ChronoUnit.SECONDS);
        Instant expiresAt = issuedAt.plus(sessionTtlDays, ChronoUnit.DAYS);
        UUID sessionId = UUID.randomUUID();
        String sessionToken = "jd_" + UUID.randomUUID();
        String sessionTokenHash = hashSessionToken(sessionToken);
        jdbcTemplate.update(
            """
                INSERT INTO sessions (
                    id,
                    token_hash,
                    user_id,
                    device_id,
                    platform,
                    app_version,
                    location_label,
                    notifications_enabled,
                    expires_at,
                    created_at,
                    last_seen_at
                )
                VALUES (?, ?, ?, NULL, 'unknown', NULL, NULL, 0, ?, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3))
            """,
            sessionId.toString(),
            sessionTokenHash,
            user.id().toString(),
            Timestamp.from(expiresAt)
        );
        jdbcTemplate.update("UPDATE users SET last_login_at = UTC_TIMESTAMP(3) WHERE id = ?", user.id().toString());
        if (title != null && detail != null) {
            insertNotification(user.id(), "system", title, detail, null, null);
        }
        ProfilePayload profile = buildProfile(user.id());
        return new AuthSessionPayload(
            issueSessionJwt(sessionToken, user.id(), issuedAt, expiresAt),
            "Bearer",
            issuedAt,
            expiresAt,
            isProfileCompleted(profile),
            resolvePrimaryAuthProvider(user.id()),
            user,
            profile
        );
    }

    private void validateVerificationCode(String phone, String code) {
        String universalCode = normalizedUniversalCode();
        boolean usingUniversalCode = !universalCode.isEmpty() && universalCode.equals(code);
        if (!usingUniversalCode) {
            Integer validCount = jdbcTemplate.queryForObject(
                """
                    SELECT COUNT(*) FROM verification_codes
                    WHERE phone = ? AND code = ? AND expires_at > UTC_TIMESTAMP(3)
                """,
                Integer.class,
                phone,
                code
            );
            require(validCount != null && validCount > 0, 422, "CODE_INVALID", "验证码不正确或已过期。");
            jdbcTemplate.update("DELETE FROM verification_codes WHERE phone = ?", phone);
        }
    }

    private String normalizeUsername(String raw) {
        String normalized = normalizeText(raw, 32).replaceAll("[^A-Za-z0-9_]", "");
        return normalized.toLowerCase(Locale.ROOT);
    }

    private String normalizeEmail(String raw) {
        String normalized = normalizeText(raw, 128).toLowerCase(Locale.ROOT);
        if (normalized.isBlank()) {
            return "";
        }
        require(normalized.contains("@") && normalized.contains("."), 422, "EMAIL_INVALID", "请输入正确的邮箱地址。");
        return normalized;
    }

    private String normalizeDisplayName(String raw, String phone) {
        String normalized = normalizeText(raw, 64);
        if (!normalized.isBlank()) {
            return normalized;
        }
        return "悸动用户" + phone.substring(phone.length() - 4);
    }

    private String normalizeLoginIdentifier(String raw) {
        if (raw == null) {
            return "";
        }
        String compact = raw.trim().replaceAll("\\s+", "");
        if (compact.contains("@")) {
            return compact.toLowerCase(Locale.ROOT);
        }
        String phoneCandidate = sanitizePhone(compact);
        if (phoneCandidate.length() == 11) {
            return phoneCandidate;
        }
        return compact.toLowerCase(Locale.ROOT);
    }

    private boolean isUsernameAvailable(String username) {
        Integer count = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM users WHERE username = ?",
            Integer.class,
            username
        );
        return count == null || count == 0;
    }

    private boolean isEmailAvailable(String email) {
        Integer count = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM users WHERE email = ?",
            Integer.class,
            email
        );
        return count == null || count == 0;
    }

    private void ensureFeatureQuotaAvailable(UUID userId, String featureKey, int freeDailyLimit, String errorCode, String message) {
        if (!"free".equalsIgnoreCase(loadEffectiveMembershipTier(userId))) {
            return;
        }
        int usedCount = loadTodayFeatureUsage(userId, featureKey);
        require(usedCount < freeDailyLimit, 403, errorCode, message);
    }

    private void consumeFeatureUsageIfNeeded(UUID userId, String featureKey) {
        if (!"free".equalsIgnoreCase(loadEffectiveMembershipTier(userId))) {
            return;
        }
        jdbcTemplate.update(
            """
                INSERT INTO user_daily_usage_counters (
                    id, user_id, feature_key, usage_date, used_count, created_at, updated_at
                )
                VALUES (?, ?, ?, UTC_DATE(), 1, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3))
                ON DUPLICATE KEY UPDATE
                    used_count = used_count + 1,
                    updated_at = UTC_TIMESTAMP(3)
            """,
            UUID.randomUUID().toString(),
            userId.toString(),
            featureKey
        );
    }

    private int loadTodayFeatureUsage(UUID userId, String featureKey) {
        Integer count = jdbcTemplate.queryForObject(
            """
                SELECT used_count
                FROM user_daily_usage_counters
                WHERE user_id = ?
                  AND feature_key = ?
                  AND usage_date = UTC_DATE()
                LIMIT 1
            """,
            Integer.class,
            userId.toString(),
            featureKey
        );
        return count == null ? 0 : count;
    }

    private String loadEffectiveMembershipTier(UUID userId) {
        MembershipStateRow state = jdbcTemplate.query(
            """
                SELECT tier, status, plan_code, started_at, expires_at, latest_order_id
                FROM user_memberships
                WHERE user_id = ?
                LIMIT 1
            """,
            rs -> rs.next()
                ? new MembershipStateRow(
                    rs.getString("tier"),
                    rs.getString("status"),
                    rs.getString("plan_code"),
                    timestampToInstant(rs.getTimestamp("started_at")),
                    timestampToInstant(rs.getTimestamp("expires_at")),
                    rs.getString("latest_order_id")
                )
                : null,
            userId.toString()
        );
        return state == null ? "free" : effectiveMembershipTier(state);
    }

    private UserAuthRecord findUserAuthRecord(String identifier) {
        String sql;
        if (identifier.contains("@")) {
            sql = """
                SELECT id, phone, username, email, password_hash, password_salt, account_status
                FROM users
                WHERE email = ?
                LIMIT 1
            """;
        } else if (identifier.chars().allMatch(Character::isDigit)) {
            sql = """
                SELECT id, phone, username, email, password_hash, password_salt, account_status
                FROM users
                WHERE phone = ?
                LIMIT 1
            """;
        } else {
            sql = """
                SELECT id, phone, username, email, password_hash, password_salt, account_status
                FROM users
                WHERE username = ?
                LIMIT 1
            """;
        }
        return jdbcTemplate.query(
            sql,
            rs -> rs.next() ? new UserAuthRecord(
                UUID.fromString(rs.getString("id")),
                rs.getString("phone"),
                rs.getString("username"),
                rs.getString("email"),
                rs.getString("password_hash"),
                rs.getString("password_salt"),
                rs.getString("account_status")
            ) : null,
            identifier
        );
    }

    private PasswordDigest generatePasswordDigest(String password) {
        String salt = UUID.randomUUID().toString().replace("-", "");
        return new PasswordDigest(salt, hashPassword(password, salt));
    }

    private boolean verifyPassword(String password, String salt, String expectedHash) {
        return hashPassword(password, salt).equals(expectedHash);
    }

    private String hashSessionToken(String token) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] bytes = digest.digest(token.getBytes(StandardCharsets.UTF_8));
            StringBuilder builder = new StringBuilder(bytes.length * 2);
            for (byte value : bytes) {
                builder.append(String.format("%02x", value));
            }
            return builder.toString();
        } catch (Exception exception) {
            throw new ApiException(500, "SESSION_HASH_FAILED", "登录服务暂时不可用。");
        }
    }

    private String hashPassword(String password, String salt) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] bytes = digest.digest((salt + ":" + password).getBytes(java.nio.charset.StandardCharsets.UTF_8));
            return Base64.getEncoder().encodeToString(bytes);
        } catch (Exception exception) {
            throw new ApiException(500, "PASSWORD_HASH_FAILED", "密码服务暂时不可用。");
        }
    }

    private void requirePostExists(UUID postId) {
        Integer exists = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM posts WHERE id = ? AND deleted_at IS NULL AND status = 'approved'",
            Integer.class,
            postId.toString()
        );
        require(exists != null && exists > 0, 404, "POST_NOT_FOUND", "动态不存在。");
    }

    private void requireHelpPostExists(UUID postId) {
        Integer exists = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM help_posts WHERE id = ? AND deleted_at IS NULL AND moderation_status = 'approved'",
            Integer.class,
            postId.toString()
        );
        require(exists != null && exists > 0, 404, "HELP_POST_NOT_FOUND", "求助内容不存在。");
    }

    private void requireHelpPostOwner(UUID ownerUserId, UUID postId) {
        UUID authorId = queryForUuid("SELECT author_user_id FROM help_posts WHERE id = ? AND deleted_at IS NULL", postId.toString());
        require(authorId != null && authorId.equals(ownerUserId), 403, "HELP_POST_FORBIDDEN", "只能管理自己发布的求助。");
    }

    private UserSession requireSession(String authorization) {
        String rawToken = extractToken(authorization);
        require(!rawToken.isBlank(), 401, "UNAUTHORIZED", "请先登录。");

        String sessionToken = rawToken;
        UUID userIdFromJwt = null;
        if (!rawToken.startsWith("jd_")) {
            JwtSessionClaims claims = verifySessionJwt(rawToken);
            sessionToken = claims.sessionToken();
            userIdFromJwt = claims.userId();
        }
        String sessionTokenHash = hashSessionToken(sessionToken);

        UserSession session = jdbcTemplate.query(
            """
                SELECT s.id, s.token_hash, u.id AS user_id, u.display_name, u.avatar_symbol, u.city, u.tagline, u.age, u.gender, u.profile_tags
                , u.avatar_url
                FROM sessions s
                JOIN users u ON u.id = s.user_id
                WHERE s.token_hash = ?
                  AND s.revoked_at IS NULL
                  AND s.expires_at > UTC_TIMESTAMP(3)
                LIMIT 1
            """,
            rs -> rs.next() ? new UserSession(
                UUID.fromString(rs.getString("id")),
                rs.getString("token_hash"),
                new UserSummaryPayload(
                    UUID.fromString(rs.getString("user_id")),
                    rs.getString("display_name"),
                    rs.getString("avatar_symbol"),
                    rs.getString("avatar_url"),
                    rs.getString("city"),
                    rs.getString("tagline"),
                    optionalInt(rs, "age"),
                    rs.getString("gender"),
                    parseProfileTags(rs.getString("profile_tags"))
                )
            ) : null,
            sessionTokenHash
        );

        require(session != null, 401, "UNAUTHORIZED", "登录状态已失效，请重新登录。");
        if (userIdFromJwt != null) {
            require(userIdFromJwt.equals(session.user().id()), 401, "UNAUTHORIZED", "登录状态校验失败，请重新登录。");
        }
        requireAccountAllowed(session.user().id(), false);
        if (!TransactionSynchronizationManager.isCurrentTransactionReadOnly()) {
            jdbcTemplate.update("UPDATE sessions SET last_seen_at = UTC_TIMESTAMP(3) WHERE id = ?", session.id().toString());
        }
        return session;
    }

    private SessionSecurityPayload buildSessionSecurityPayload(UserSession currentSession) {
        List<DeviceSessionPayload> sessions = jdbcTemplate.query(
            """
                SELECT id,
                       device_id,
                       platform,
                       app_version,
                       location_label,
                       created_at,
                       last_seen_at,
                       notifications_enabled
                FROM sessions
                WHERE user_id = ?
                  AND revoked_at IS NULL
                  AND expires_at > UTC_TIMESTAMP(3)
                ORDER BY CASE WHEN id = ? THEN 0 ELSE 1 END, last_seen_at DESC
            """,
            (rs, rowNum) -> mapDeviceSession(rs, currentSession.id(), currentSession.user().city()),
            currentSession.user().id().toString(),
            currentSession.id().toString()
        );
        DeviceSessionPayload currentDevice = sessions.stream()
            .filter(DeviceSessionPayload::isCurrent)
            .findFirst()
            .orElse(null);
        List<DeviceSessionPayload> otherDevices = sessions.stream()
            .filter(item -> !item.isCurrent())
            .toList();
        return new SessionSecurityPayload(currentSession.user(), currentDevice, otherDevices);
    }

    private DeviceSessionPayload mapDeviceSession(ResultSet rs, UUID currentSessionId, String currentCity) throws SQLException {
        UUID sessionId = UUID.fromString(rs.getString("id"));
        String deviceId = rs.getString("device_id");
        String platform = normalizeSessionPlatformLabel(rs.getString("platform"));
        String appVersion = rs.getString("app_version");
        String locationLabel = normalizeSessionLocationLabel(rs.getString("location_label"), currentCity);
        Instant createdAt = timestampToInstant(rs.getTimestamp("created_at"));
        Instant lastSeenAt = timestampToInstant(rs.getTimestamp("last_seen_at"));
        boolean isCurrent = sessionId.equals(currentSessionId);
        String riskNote = null;
        if (!isCurrent && currentCity != null && !currentCity.isBlank() && !locationLabel.equals(currentCity)) {
            riskNote = "登录城市与当前资料城市不一致，建议及时下线。";
        }
        return new DeviceSessionPayload(
            sessionId,
            deviceId == null || deviceId.isBlank() ? "unknown-session" : deviceId,
            composeSessionTitle(platform, appVersion, deviceId),
            platform,
            locationLabel,
            createdAt,
            lastSeenAt,
            isCurrent,
            rs.getBoolean("notifications_enabled"),
            riskNote
        );
    }

    private String normalizeSessionPlatformLabel(String rawPlatform) {
        if (rawPlatform == null || rawPlatform.isBlank()) {
            return "unknown";
        }
        return rawPlatform.trim().toLowerCase(Locale.ROOT);
    }

    private String normalizeSessionLocationLabel(String rawLocationLabel, String fallbackCity) {
        if (rawLocationLabel != null && !rawLocationLabel.isBlank()) {
            return rawLocationLabel.trim();
        }
        if (fallbackCity != null && !fallbackCity.isBlank()) {
            return fallbackCity.trim();
        }
        return "未知位置";
    }

    private String composeSessionTitle(String platform, String appVersion, String deviceId) {
        String platformTitle = switch (platform) {
            case "ios" -> "iPhone";
            case "android" -> "Android";
            case "web" -> "Web";
            default -> "未命名设备";
        };
        if (appVersion != null && !appVersion.isBlank()) {
            return platformTitle + " · " + appVersion.trim();
        }
        if (deviceId != null && !deviceId.isBlank()) {
            String compact = deviceId.length() > 8 ? deviceId.substring(0, 8) : deviceId;
            return platformTitle + " · " + compact;
        }
        return platformTitle;
    }

    private void revokeSessionsByClause(String whereClause, String revokedReason, String value) {
        jdbcTemplate.update(
            """
                UPDATE sessions
                SET revoked_at = UTC_TIMESTAMP(3),
                    revoked_reason = ?
                WHERE %s
                  AND revoked_at IS NULL
                  AND expires_at > UTC_TIMESTAMP(3)
            """.formatted(whereClause),
            revokedReason,
            value
        );
    }

    private AccountPayload fetchAccountPayload(UUID userId) {
        return jdbcTemplate.query(
            """
                SELECT phone, username, email, auth_provider, account_status, last_login_at
                FROM users
                WHERE id = ?
                LIMIT 1
            """,
            rs -> rs.next()
                ? new AccountPayload(
                    maskPhone(rs.getString("phone")),
                    rs.getString("username"),
                    rs.getString("email"),
                    blankToDefault(rs.getString("auth_provider"), "sms"),
                    blankToDefault(rs.getString("account_status"), "active"),
                    timestampToInstant(rs.getTimestamp("last_login_at"))
                )
                : new AccountPayload(null, null, null, "sms", "active", null),
            userId.toString()
        );
    }

    private boolean isProfileCompleted(ProfilePayload profile) {
        if (profile == null) {
            return false;
        }
        return profile.displayName() != null
            && !profile.displayName().isBlank()
            && profile.city() != null
            && !profile.city().isBlank()
            && profile.profileTags() != null
            && !profile.profileTags().isEmpty();
    }

    private String resolvePrimaryAuthProvider(UUID userId) {
        String authProvider = jdbcTemplate.query(
            "SELECT auth_provider FROM users WHERE id = ? LIMIT 1",
            rs -> rs.next() ? rs.getString("auth_provider") : null,
            userId.toString()
        );
        return blankToDefault(authProvider, "sms");
    }

    private String issueSessionJwt(String sessionToken, UUID userId, Instant issuedAt, Instant expiresAt) {
        String payload = base64UrlEncode(
            "{\"sub\":\"" + userId + "\",\"sid\":\"" + sessionToken + "\",\"iat\":" + issuedAt.getEpochSecond() + ",\"exp\":" + expiresAt.getEpochSecond() + "}"
        );
        String signingInput = JWT_HEADER_BASE64 + "." + payload;
        return signingInput + "." + signJwt(signingInput);
    }

    private JwtSessionClaims verifySessionJwt(String token) {
        String[] parts = token.split("\\.");
        require(parts.length == 3, 401, "UNAUTHORIZED", "登录凭证格式无效，请重新登录。");

        String signingInput = parts[0] + "." + parts[1];
        require(signJwt(signingInput).equals(parts[2]), 401, "UNAUTHORIZED", "登录凭证签名无效，请重新登录。");

        String payloadJson;
        try {
            payloadJson = new String(Base64.getUrlDecoder().decode(parts[1]), StandardCharsets.UTF_8);
        } catch (IllegalArgumentException exception) {
            throw new ApiException(401, "UNAUTHORIZED", "登录凭证解析失败，请重新登录。");
        }

        String subject = readJwtStringClaim(payloadJson, "sub");
        String sessionToken = readJwtStringClaim(payloadJson, "sid");
        long issuedAt = readJwtLongClaim(payloadJson, "iat");
        long expiresAt = readJwtLongClaim(payloadJson, "exp");

        require(!subject.isBlank() && !sessionToken.isBlank(), 401, "UNAUTHORIZED", "登录凭证字段缺失，请重新登录。");

        Instant expiresAtInstant = Instant.ofEpochSecond(expiresAt);
        require(expiresAtInstant.isAfter(Instant.now()), 401, "UNAUTHORIZED", "登录状态已过期，请重新登录。");

        try {
            return new JwtSessionClaims(
                UUID.fromString(subject),
                sessionToken,
                Instant.ofEpochSecond(issuedAt),
                expiresAtInstant
            );
        } catch (IllegalArgumentException exception) {
            throw new ApiException(401, "UNAUTHORIZED", "登录凭证用户字段无效，请重新登录。");
        }
    }

    private String signJwt(String signingInput) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(jwtSigningSecret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
            return Base64.getUrlEncoder().withoutPadding().encodeToString(mac.doFinal(signingInput.getBytes(StandardCharsets.UTF_8)));
        } catch (Exception exception) {
            throw new ApiException(500, "JWT_SIGN_FAILED", "登录凭证签名失败。");
        }
    }

    private String base64UrlEncode(String value) {
        return Base64.getUrlEncoder().withoutPadding().encodeToString(value.getBytes(StandardCharsets.UTF_8));
    }

    private String readJwtStringClaim(String json, String key) {
        Matcher matcher = Pattern.compile("\"" + Pattern.quote(key) + "\"\\s*:\\s*\"([^\"]*)\"").matcher(json);
        return matcher.find() ? matcher.group(1) : "";
    }

    private long readJwtLongClaim(String json, String key) {
        Matcher matcher = Pattern.compile("\"" + Pattern.quote(key) + "\"\\s*:\\s*(\\d+)").matcher(json);
        if (!matcher.find()) {
            throw new ApiException(401, "UNAUTHORIZED", "登录凭证字段缺失，请重新登录。");
        }
        return Long.parseLong(matcher.group(1));
    }

    private String blankToDefault(String value, String fallback) {
        return value == null || value.isBlank() ? fallback : value;
    }

    private String maskPhone(String phone) {
        if (phone == null || phone.length() < 7) {
            return phone;
        }
        return phone.substring(0, 3) + "****" + phone.substring(phone.length() - 4);
    }

    private void insertNotification(UUID userId, String kind, String title, String detail, UUID relatedPostId, UUID relatedUserId) {
        jdbcTemplate.update(
            """
                INSERT INTO notifications (id, user_id, kind, title, detail, related_post_id, related_user_id, is_unread, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, 1, UTC_TIMESTAMP(3))
            """,
            UUID.randomUUID().toString(),
            userId.toString(),
            kind,
            title,
            detail,
            relatedPostId == null ? null : relatedPostId.toString(),
            relatedUserId == null ? null : relatedUserId.toString()
        );
    }

    private UUID optionalUuid(ResultSet rs, String column) throws SQLException {
        String value = rs.getString(column);
        return value == null || value.isBlank() ? null : UUID.fromString(value);
    }

    private String generateVerificationCode() {
        int upperBound = (int) Math.pow(10, VERIFICATION_CODE_LENGTH);
        int lowerBound = upperBound / 10;
        int value = secureRandom.nextInt(upperBound - lowerBound) + lowerBound;
        return Integer.toString(value);
    }

    private void upsertVerificationCode(String phone, String code) {
        jdbcTemplate.update(
            """
                INSERT INTO verification_codes (phone, code, expires_at, created_at, updated_at)
                VALUES (?, ?, ?, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3))
                ON DUPLICATE KEY UPDATE
                  code = VALUES(code),
                  expires_at = VALUES(expires_at),
                  updated_at = UTC_TIMESTAMP(3)
            """,
            phone,
            code,
            Timestamp.from(Instant.now().plus(VERIFICATION_CODE_TTL))
        );
    }

    private String normalizedUniversalCode() {
        if (!authCodeDebugResponseEnabled) {
            return "";
        }
        return universalLoginCode == null ? "" : universalLoginCode.trim();
    }

    private void deliverVerificationCode(String phone, String code) {
        if (smsWebhookUrl == null || smsWebhookUrl.isBlank()) {
            require(
                authCodeDebugResponseEnabled,
                503,
                "SMS_NOT_CONFIGURED",
                "短信服务暂未配置，当前环境不能发送真实验证码。"
            );
            return;
        }

        try {
            HttpRequest request = HttpRequest.newBuilder(URI.create(smsWebhookUrl))
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString("{\"phone\":\"" + phone + "\",\"code\":\"" + code + "\"}"))
                .timeout(Duration.ofSeconds(5))
                .build();
            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());
            require(
                response.statusCode() >= 200 && response.statusCode() < 300,
                502,
                "SMS_DELIVERY_FAILED",
                "验证码发送失败，请稍后再试。"
            );
        } catch (ApiException exception) {
            throw exception;
        } catch (Exception exception) {
            throw new ApiException(502, "SMS_DELIVERY_FAILED", "验证码发送失败，请稍后再试。");
        }
    }

    private void seedLike(UUID postId, UUID userId) {
        jdbcTemplate.update(
            "INSERT INTO post_likes (id, post_id, user_id, created_at) VALUES (?, ?, ?, UTC_TIMESTAMP(3))",
            UUID.randomUUID().toString(),
            postId.toString(),
            userId.toString()
        );
    }

    private void seedComment(UUID postId, UUID userId, String content) {
        jdbcTemplate.update(
            "INSERT INTO post_comments (id, post_id, author_user_id, content, created_at) VALUES (?, ?, ?, ?, UTC_TIMESTAMP(3))",
            UUID.randomUUID().toString(),
            postId.toString(),
            userId.toString(),
            content
        );
    }

    private UUID seedHelpPost(UUID authorId, String content, String appendix, String category, String city) {
        UUID postId = UUID.randomUUID();
        jdbcTemplate.update(
            """
                INSERT INTO help_posts (
                    id, author_user_id, category, content, appendix, city, status, moderation_status, created_at, updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, 'open', 'approved', UTC_TIMESTAMP(3), UTC_TIMESTAMP(3))
            """,
            postId.toString(),
            authorId.toString(),
            category,
            content,
            appendix,
            city
        );
        return postId;
    }

    private void seedHelpComment(UUID postId, UUID userId, String content) {
        jdbcTemplate.update(
            """
                INSERT INTO help_post_comments (id, help_post_id, author_user_id, content, created_at)
                VALUES (?, ?, ?, ?, UTC_TIMESTAMP(3))
            """,
            UUID.randomUUID().toString(),
            postId.toString(),
            userId.toString(),
            content
        );
    }

    private void seedDirectMessage(UUID senderUserId, UUID recipientUserId, String content, boolean markRead) {
        jdbcTemplate.update(
            """
                INSERT INTO direct_messages (id, sender_user_id, recipient_user_id, content, created_at, read_at)
                VALUES (?, ?, ?, ?, UTC_TIMESTAMP(3), ?)
            """,
            UUID.randomUUID().toString(),
            senderUserId.toString(),
            recipientUserId.toString(),
            content,
            markRead ? Timestamp.from(Instant.now()) : null
        );
    }

    private UUID seedPost(UUID authorId, String content, String emotion, String city) {
        UUID postId = UUID.randomUUID();
        jdbcTemplate.update(
            "INSERT INTO posts (id, author_user_id, content, emotion, city, status, created_at) VALUES (?, ?, ?, ?, ?, 'approved', UTC_TIMESTAMP(3))",
            postId.toString(),
            authorId.toString(),
            content,
            emotion,
            city
        );
        return postId;
    }

    private UserSummaryPayload seedUser(String phone, String displayName, String avatar, String city, String tagline) {
        UUID userId = UUID.randomUUID();
        int age = 22 + Math.abs(displayName.hashCode()) % 8;
        String gender = displayName.contains("店") ? "保密" : (Math.abs(displayName.hashCode()) % 2 == 0 ? "女" : "男");
        String profileTags = defaultProfileTagsForPhone(phone);
        jdbcTemplate.update(
            "INSERT INTO users (id, phone, display_name, avatar_symbol, city, age, gender, tagline, profile_tags, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, UTC_TIMESTAMP(3))",
            userId.toString(),
            phone,
            displayName,
            avatar,
            city,
            age,
            gender,
            tagline,
            profileTags
        );
        return new UserSummaryPayload(userId, displayName, avatar, null, city, tagline, age, gender, parseProfileTags(profileTags));
    }

    private void linkMutual(UUID leftUserId, UUID rightUserId) {
        jdbcTemplate.update(
            """
                INSERT IGNORE INTO user_follows (id, follower_user_id, followee_user_id, created_at)
                VALUES (?, ?, ?, UTC_TIMESTAMP(3))
            """,
            UUID.randomUUID().toString(),
            leftUserId.toString(),
            rightUserId.toString()
        );
        jdbcTemplate.update(
            """
                INSERT IGNORE INTO user_follows (id, follower_user_id, followee_user_id, created_at)
                VALUES (?, ?, ?, UTC_TIMESTAMP(3))
            """,
            UUID.randomUUID().toString(),
            rightUserId.toString(),
            leftUserId.toString()
        );
    }

    private Map<UUID, List<ReplySnippetPayload>> loadReplies(List<PostRow> rows) {
        Map<UUID, List<ReplySnippetPayload>> repliesByPost = new HashMap<>();
        if (rows.isEmpty()) {
            return repliesByPost;
        }

        List<String> ids = rows.stream().map(row -> row.id().toString()).toList();
        String placeholders = String.join(",", ids.stream().map(id -> "?").toList());
        String sql = """
                SELECT pc.id, pc.post_id, u.display_name, pc.content, pc.created_at
                FROM post_comments pc
                JOIN users u ON u.id = pc.author_user_id
                WHERE pc.post_id IN (%s)
                ORDER BY pc.created_at DESC
            """.formatted(placeholders);
        List<ReplyRecord> replies = jdbcTemplate.query(
            sql,
            (rs, rowNum) -> new ReplyRecord(
                UUID.fromString(rs.getString("id")),
                UUID.fromString(rs.getString("post_id")),
                rs.getString("display_name"),
                rs.getString("content"),
                rs.getTimestamp("created_at").toInstant()
            ),
            ids.toArray()
        );

        for (ReplyRecord reply : replies) {
            repliesByPost.computeIfAbsent(reply.postId(), ignored -> new ArrayList<>())
                .add(new ReplySnippetPayload(reply.id(), reply.authorName(), reply.content(), reply.createdAt()));
        }
        return repliesByPost;
    }

    private PostPayload toPostPayload(UUID viewerUserId, PostRow row, List<ReplySnippetPayload> replies) {
        return new PostPayload(
            row.id(),
            new UserSummaryPayload(
                row.authorId(),
                row.displayName(),
                row.avatarSymbol(),
                row.avatarUrl(),
                row.authorCity(),
                row.tagline(),
                row.age(),
                row.gender(),
                row.profileTags()
            ),
            row.content(),
            row.emotion(),
            row.createdAt(),
            row.likeCount(),
            row.commentCount(),
            row.authorId().equals(viewerUserId),
            row.isLiked(),
            row.isFollowingAuthor(),
            row.isMutualFollow(),
            row.city(),
            replies.stream().limit(6).sorted(Comparator.comparing(ReplySnippetPayload::createdAt).reversed()).toList(),
            "treehole",
            null,
            null,
            null,
            row.createdAt(),
            false
        );
    }

    private PostPayload toHelpPostPayload(UUID viewerUserId, HelpPostRow row, List<ReplySnippetPayload> replies) {
        return new PostPayload(
            row.id(),
            new UserSummaryPayload(
                row.authorId(),
                row.displayName(),
                row.avatarSymbol(),
                row.avatarUrl(),
                row.authorCity(),
                row.tagline(),
                row.age(),
                row.gender(),
                row.profileTags()
            ),
            row.content(),
            helpCategoryEmotion(row.category()),
            row.createdAt(),
            row.likeCount(),
            row.commentCount(),
            row.authorId().equals(viewerUserId),
            row.isLiked(),
            row.isFollowingAuthor(),
            row.isMutualFollow(),
            row.city(),
            replies.stream().limit(6).sorted(Comparator.comparing(ReplySnippetPayload::createdAt).reversed()).toList(),
            "help",
            row.category(),
            row.status(),
            row.appendix(),
            row.updatedAt(),
            row.hiddenByAuthor()
        );
    }

    private RowMapper<PostRow> postRowMapper() {
        return (rs, rowNum) -> new PostRow(
            UUID.fromString(rs.getString("id")),
            UUID.fromString(rs.getString("author_user_id")),
            rs.getString("display_name"),
            rs.getString("avatar_symbol"),
            rs.getString("avatar_url"),
            rs.getString("author_city"),
            rs.getString("tagline"),
            optionalInt(rs, "age"),
            rs.getString("gender"),
            parseProfileTags(rs.getString("profile_tags")),
            rs.getString("content"),
            rs.getString("emotion"),
            rs.getString("city"),
            rs.getTimestamp("created_at").toInstant(),
            rs.getInt("like_count"),
            rs.getInt("comment_count"),
            rs.getBoolean("is_liked"),
            rs.getBoolean("is_following_author"),
            rs.getBoolean("is_mutual_follow")
        );
    }

    private RowMapper<HelpPostRow> helpPostRowMapper() {
        return (rs, rowNum) -> new HelpPostRow(
            UUID.fromString(rs.getString("id")),
            UUID.fromString(rs.getString("author_user_id")),
            rs.getString("display_name"),
            rs.getString("avatar_symbol"),
            rs.getString("avatar_url"),
            rs.getString("author_city"),
            rs.getString("tagline"),
            optionalInt(rs, "age"),
            rs.getString("gender"),
            parseProfileTags(rs.getString("profile_tags")),
            rs.getString("category"),
            rs.getString("content"),
            rs.getString("appendix"),
            rs.getString("status"),
            rs.getString("city"),
            rs.getTimestamp("created_at").toInstant(),
            rs.getTimestamp("updated_at").toInstant(),
            rs.getInt("like_count"),
            rs.getInt("comment_count"),
            rs.getBoolean("is_liked"),
            rs.getBoolean("is_following_author"),
            rs.getBoolean("is_mutual_follow"),
            rs.getBoolean("is_hidden_by_author")
        );
    }

    private UserSummaryPayload mapUser(ResultSet rs) throws SQLException {
        return new UserSummaryPayload(
            UUID.fromString(rs.getString("id")),
            rs.getString("display_name"),
            rs.getString("avatar_symbol"),
            rs.getString("avatar_url"),
            rs.getString("city"),
            rs.getString("tagline"),
            optionalInt(rs, "age"),
            rs.getString("gender"),
            parseProfileTags(rs.getString("profile_tags"))
        );
    }

    private DirectMessagePayload mapDirectMessage(ResultSet rs, UUID viewerUserId) throws SQLException {
        Timestamp readAt = rs.getTimestamp("read_at");
        UUID senderUserId = UUID.fromString(rs.getString("sender_user_id"));
        return new DirectMessagePayload(
            UUID.fromString(rs.getString("id")),
            new UserSummaryPayload(
                UUID.fromString(rs.getString("user_id")),
                rs.getString("display_name"),
                rs.getString("avatar_symbol"),
                rs.getString("avatar_url"),
                rs.getString("city"),
                rs.getString("tagline"),
                optionalInt(rs, "age"),
                rs.getString("gender"),
                parseProfileTags(rs.getString("profile_tags"))
            ),
            rs.getString("content"),
            rs.getTimestamp("created_at").toInstant(),
            readAt == null ? null : readAt.toInstant(),
            viewerUserId.equals(senderUserId)
        );
    }

    private Integer optionalInt(ResultSet rs, String column) throws SQLException {
        int value = rs.getInt(column);
        return rs.wasNull() ? null : value;
    }

    private String normalizeAvatarSymbol(String avatarSymbol) {
        String clean = normalizeText(avatarSymbol, 64);
        require(!clean.isBlank(), 422, "AVATAR_REQUIRED", "请选择一个头像。");
        require(DEMO_AVATARS.contains(clean), 422, "AVATAR_INVALID", "当前头像选项不合法。");
        return clean;
    }

    private String normalizeAvatarUrl(String avatarUrl) {
        String clean = normalizeText(avatarUrl, 512);
        if (clean.isBlank()) {
            return null;
        }
        require(clean.startsWith("media/avatars/"), 422, "AVATAR_URL_INVALID", "头像地址不合法。");
        return clean;
    }

    private Integer normalizeAge(Integer age) {
        require(age != null, 422, "AGE_REQUIRED", "请填写年龄。");
        require(age >= 18 && age <= 60, 422, "AGE_INVALID", "年龄需要在 18 到 60 岁之间。");
        return age;
    }

    private String normalizeGender(String gender) {
        String clean = normalizeText(gender, 16);
        require(PROFILE_GENDERS.contains(clean), 422, "GENDER_INVALID", "请选择有效的性别标签。");
        return clean;
    }

    private String normalizePlazaCategory(String raw, boolean allowBlank) {
        String clean = normalizeText(raw, 32).toLowerCase(Locale.ROOT);
        if (clean.isBlank()) {
            if (allowBlank) {
                return "";
            }
            throw new ApiException(422, "PLAZA_CATEGORY_REQUIRED", "请选择广场分类。");
        }
        return switch (clean) {
        case "personal_life", "work_office", "campus_study", "social_observation" -> clean;
        default -> throw new ApiException(422, "PLAZA_CATEGORY_INVALID", "广场分类不合法。");
        };
    }

    private String plazaEmotionForCategory(String category) {
        return switch (category) {
        case "personal_life" -> "sunlight";
        case "work_office" -> "confession";
        case "campus_study" -> "healing";
        case "social_observation" -> "heartbeat";
        default -> "confession";
        };
    }

    private String plazaCategoryTitle(String category) {
        return switch (category) {
        case "personal_life" -> "个人生活";
        case "work_office" -> "职场办公";
        case "campus_study" -> "校园学习";
        case "social_observation" -> "社会观察";
        default -> "广场";
        };
    }

    private String plazaEmotionTag(String emotion) {
        return switch (emotion == null ? "" : emotion.trim().toLowerCase(Locale.ROOT)) {
        case "heartbeat" -> "心动瞬间";
        case "healing" -> "想被安慰";
        case "confession" -> "认真表达";
        case "weekend" -> "同城搭子";
        case "missing" -> "有点想念";
        case "sunlight" -> "分享好心情";
        default -> "";
        };
    }

    private String normalizeHelpCategory(String category, boolean allowBlank) {
        String clean = normalizeText(category, 32);
        if (clean.isBlank()) {
            if (allowBlank) {
                return "";
            }
            throw new ApiException(422, "HELP_CATEGORY_REQUIRED", "请选择求助分类。");
        }
        return switch (clean) {
        case "personal", "work", "campus", "publicAffairs" -> clean;
        default -> throw new ApiException(422, "HELP_CATEGORY_INVALID", "求助分类不合法。");
        };
    }

    private String normalizeHelpStatus(String status, boolean allowBlank) {
        String clean = normalizeText(status, 16).toLowerCase(Locale.ROOT);
        if (clean.isBlank()) {
            if (allowBlank) {
                return "";
            }
            throw new ApiException(422, "HELP_STATUS_REQUIRED", "求助状态不能为空。");
        }
        return switch (clean) {
        case "open", "resolved" -> clean;
        default -> throw new ApiException(422, "HELP_STATUS_INVALID", "求助状态不合法。");
        };
    }

    private String helpCategoryEmotion(String category) {
        return switch (category) {
        case "personal" -> "healing";
        case "work" -> "confession";
        case "campus" -> "heartbeat";
        case "publicAffairs" -> "weekend";
        default -> "healing";
        };
    }

    private List<String> parseProfileTags(String raw) {
        if (raw == null || raw.isBlank()) {
            return List.of();
        }
        return List.of(raw.split(","))
            .stream()
            .map(item -> item.trim())
            .filter(item -> !item.isBlank())
            .distinct()
            .limit(5)
            .toList();
    }

    private String encodeProfileTags(List<String> tags) {
        List<String> cleaned = tags == null ? List.of() : tags.stream()
            .map(item -> normalizeText(item, 16))
            .filter(item -> !item.isBlank())
            .distinct()
            .limit(5)
            .toList();
        return String.join(",", cleaned);
    }

    private String defaultProfileTagsForPhone(String phone) {
        int seed = Math.abs(phone.hashCode());
        return String.join(
            ",",
            DEMO_PROFILE_TAGS.get(seed % DEMO_PROFILE_TAGS.size()),
            DEMO_PROFILE_TAGS.get((seed + 3) % DEMO_PROFILE_TAGS.size())
        );
    }

    private String contactSharedTopic(String rawTags) {
        List<String> tags = parseProfileTags(rawTags);
        return tags.isEmpty() ? "情绪陪伴" : tags.getFirst();
    }

    private Path ensureAvatarStorageDir() {
        Path storagePath = Paths.get(avatarStorageDir).toAbsolutePath().normalize();
        try {
            Files.createDirectories(storagePath);
        } catch (Exception exception) {
            throw new ApiException(500, "AVATAR_STORAGE_UNAVAILABLE", "头像存储目录暂时不可用。");
        }
        return storagePath;
    }

    private String resolveAvatarExtension(MultipartFile file) {
        String contentType = file.getContentType() == null ? "" : file.getContentType().toLowerCase(Locale.ROOT);
        return switch (contentType) {
        case "image/png" -> "png";
        case "image/webp" -> "webp";
        case "image/jpg", "image/jpeg", "image/heic", "image/heif" -> "jpg";
        default -> throw new ApiException(422, "AVATAR_FORMAT_UNSUPPORTED", "头像暂时只支持 JPG、PNG 或 WEBP。");
        };
    }

    private void deletePreviousAvatarIfManaged(String previousAvatarUrl, String currentAvatarUrl) {
        if (previousAvatarUrl == null || previousAvatarUrl.isBlank() || previousAvatarUrl.equals(currentAvatarUrl)) {
            return;
        }
        if (!previousAvatarUrl.startsWith("media/avatars/")) {
            return;
        }

        Path storageDir = ensureAvatarStorageDir();
        Path previousPath = storageDir.resolve(previousAvatarUrl.substring("media/avatars/".length())).normalize();
        if (!previousPath.startsWith(storageDir)) {
            return;
        }
        try {
            Files.deleteIfExists(previousPath);
        } catch (Exception ignored) {
            // Best-effort cleanup only; old avatar files should not break profile updates.
        }
    }

    private UUID queryForUuid(String sql, String value) {
        String id = jdbcTemplate.queryForObject(sql, String.class, value);
        return UUID.fromString(id);
    }

    private int count(String sql, Object... args) {
        Integer value = jdbcTemplate.queryForObject(sql, Integer.class, args);
        return value == null ? 0 : value;
    }

    private String extractToken(String authorization) {
        if (authorization == null || !authorization.startsWith("Bearer ")) {
            return "";
        }
        return authorization.substring(7).trim();
    }

    private UUID parseUuid(String raw, String code, String message) {
        try {
            return UUID.fromString(raw);
        } catch (Exception ignored) {
            throw new ApiException(422, code, message);
        }
    }

    private String sanitizePhone(String value) {
        if (value == null) {
            return "";
        }
        return value.replaceAll("\\D", "");
    }

    private String normalizeText(String value, int maxLength) {
        if (value == null) {
            return "";
        }
        String clean = value.trim().replaceAll("\\s+", " ");
        return clean.length() <= maxLength ? clean : clean.substring(0, maxLength);
    }

    private String normalizeOptionalText(String value, int maxLength) {
        String clean = normalizeText(value, maxLength);
        return clean.isBlank() ? null : clean;
    }

    private String relativeDayLabel(Instant createdAt) {
        long days = Math.max(1, Duration.between(createdAt, Instant.now()).toDays());
        return days + " 天";
    }

    private boolean isMutualFollow(UUID leftUserId, UUID rightUserId) {
        Integer count = jdbcTemplate.queryForObject(
            """
                SELECT COUNT(*)
                FROM user_follows uf1
                JOIN user_follows uf2
                  ON uf1.follower_user_id = uf2.followee_user_id
                 AND uf1.followee_user_id = uf2.follower_user_id
                WHERE uf1.follower_user_id = ?
                  AND uf1.followee_user_id = ?
            """,
            Integer.class,
            leftUserId.toString(),
            rightUserId.toString()
        );
        return count != null && count > 0;
    }

    private ReportPayload acceptedReport(String targetType, UUID targetId, String message) {
        return new ReportPayload(true, message, targetType, targetId, "open");
    }

    private void require(boolean expression, int status, String code, String message) {
        if (!expression) {
            throw new ApiException(status, code, message);
        }
    }

    private record UserSession(UUID id, String tokenHash, UserSummaryPayload user) {}

    private record JwtSessionClaims(UUID userId, String sessionToken, Instant issuedAt, Instant expiresAt) {}

    private record DirectoryUserRow(UserSummaryPayload user, Instant activityAt) {}

    private record DirectoryCandidate(UserSummaryPayload user, int score, Instant activityAt) {}

    private record PostRow(
        UUID id,
        UUID authorId,
        String displayName,
        String avatarSymbol,
        String avatarUrl,
        String authorCity,
        String tagline,
        Integer age,
        String gender,
        List<String> profileTags,
        String content,
        String emotion,
        String city,
        Instant createdAt,
        int likeCount,
        int commentCount,
        boolean isLiked,
        boolean isFollowingAuthor,
        boolean isMutualFollow
    ) {}

    private record ReplyRecord(
        UUID id,
        UUID postId,
        String authorName,
        String content,
        Instant createdAt
    ) {}

    private record HelpReplyRecord(
        UUID id,
        UUID postId,
        String authorName,
        String content,
        Instant createdAt
    ) {}

    private record TimeCursor(
        Instant createdAt,
        UUID postId
    ) {}

    private record RecommendationCursor(
        int score,
        Instant createdAt,
        UUID postId
    ) {}

    private record MembershipPlanRecord(
        String planCode,
        String tier,
        String title,
        String descriptionText,
        double price,
        String currency,
        int durationDays,
        boolean active
    ) {}

    private record MembershipStateRow(
        String tier,
        String status,
        String planCode,
        Instant startedAt,
        Instant expiresAt,
        String latestOrderId
    ) {}

    private record HelpPostRow(
        UUID id,
        UUID authorId,
        String displayName,
        String avatarSymbol,
        String avatarUrl,
        String authorCity,
        String tagline,
        Integer age,
        String gender,
        List<String> profileTags,
        String category,
        String content,
        String appendix,
        String status,
        String city,
        Instant createdAt,
        Instant updatedAt,
        int likeCount,
        int commentCount,
        boolean isLiked,
        boolean isFollowingAuthor,
        boolean isMutualFollow,
        boolean hiddenByAuthor
    ) {}

    private record AccountStatus(
        boolean isBanned,
        boolean isChatBlocked
    ) {
        private static AccountStatus normal() {
            return new AccountStatus(false, false);
        }
    }

    private record NoteReceiptRow(
        UUID id,
        UUID postId,
        Instant createdAt
    ) {}

    private record CloneNoteReceiptRow(
        UUID id,
        UUID noteId,
        Instant createdAt
    ) {}

    private record UserAuthRecord(
        UUID userId,
        String phone,
        String username,
        String email,
        String passwordHash,
        String passwordSalt,
        String accountStatus
    ) {}

    private record PasswordDigest(
        String salt,
        String hash
    ) {}

    private record PlazaPostMetadata(
        String category,
        String title,
        List<String> imageUrls,
        List<String> tags
    ) {}

    private record ScoredPost(
        PostPayload post,
        int score
    ) {}

    private record CloneCandidatePayload(
        UUID noteId,
        UUID authorUserId,
        String nickname,
        String gender,
        Integer age,
        String avatarUrl,
        String content,
        Instant noteCreatedAt,
        String city,
        int score
    ) {}
}

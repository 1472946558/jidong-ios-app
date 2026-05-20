import Combine
import SwiftUI

private enum GuestLoginField {
    case phone
    case code
    case identifier
    case password
    case confirmPassword
    case username
    case email
    case displayName
}

private enum GuestAuthMode: String, CaseIterable, Identifiable {
    case codeLogin
    case passwordLogin
    case register
    case resetPassword

    var id: String { rawValue }

    var title: String {
        switch self {
        case .codeLogin:
            return "验证码登录"
        case .passwordLogin:
            return "账号密码"
        case .register:
            return "注册"
        case .resetPassword:
            return "重置密码"
        }
    }

    var actionTitle: String {
        switch self {
        case .codeLogin:
            return "登录"
        case .passwordLogin:
            return "登录"
        case .register:
            return "注册并进入"
        case .resetPassword:
            return "重置并登录"
        }
    }

    var needsCode: Bool {
        switch self {
        case .codeLogin, .register, .resetPassword:
            return true
        case .passwordLogin:
            return false
        }
    }
}

struct GuestLoginSheet: View {
    @AppStorage(AppSession.phoneKey) private var storedPhone = ""

    @FocusState private var focusedField: GuestLoginField?

    @State private var phone = ""
    @State private var code = ""
    @State private var identifier = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var username = ""
    @State private var email = ""
    @State private var displayName = ""
    @State private var isRequesting = false
    @State private var isSubmitting = false
    @State private var hasAgreedToPolicies = false
    @State private var cooldownRemaining = 0
    @State private var activeDocument: JidongLegalDocument?
    @State private var authMode: GuestAuthMode = .codeLogin
    @State private var activeAuthPage: GuestAuthMode?
    @State private var revealsPassword = false

    let hint: String
    let onRequestCode: (String) async -> Bool
    let onSubmitCodeLogin: (String, String) async -> Bool
    let onSubmitPasswordLogin: (String, String) async -> Bool
    let onSubmitRegister: (String, String, String, String, String, String) async -> Bool
    let onSubmitResetPassword: (String, String, String) async -> Bool
    let onEnterDemo: (() async -> Void)?

    private let countdownTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var normalizedPhone: String {
        phone.filter(\.isNumber)
    }

    private var normalizedCode: String {
        code.filter(\.isNumber)
    }

    private var normalizedIdentifier: String {
        identifier.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canRequestCode: Bool {
        authMode.needsCode && normalizedPhone.count == 11 && cooldownRemaining == 0 && !isRequesting && hasAgreedToPolicies
    }

    private var canPrimarySubmit: Bool {
        !isSubmitting &&
        hasAgreedToPolicies &&
        !normalizedIdentifier.isEmpty &&
        password.trimmingCharacters(in: .whitespacesAndNewlines).count >= 8
    }

    private var canSubmit: Bool {
        guard !isSubmitting && hasAgreedToPolicies else { return false }
        switch authMode {
        case .codeLogin:
            return normalizedPhone.count == 11 && normalizedCode.count == 6
        case .passwordLogin:
            return !normalizedIdentifier.isEmpty && password.trimmingCharacters(in: .whitespacesAndNewlines).count >= 8
        case .register:
            return normalizedPhone.count == 11 &&
                normalizedCode.count == 6 &&
                username.trimmingCharacters(in: .whitespacesAndNewlines).count >= 4 &&
                password.trimmingCharacters(in: .whitespacesAndNewlines).count >= 8 &&
                password == confirmPassword
        case .resetPassword:
            return normalizedPhone.count == 11 &&
                normalizedCode.count == 6 &&
                password.trimmingCharacters(in: .whitespacesAndNewlines).count >= 8 &&
                password == confirmPassword
        }
    }

    private var requestCodeTitle: String {
        if isRequesting {
            return "发送中"
        }
        if cooldownRemaining > 0 {
            return "\(cooldownRemaining)s"
        }
        return "获取"
    }

    private var hintTint: Color {
        if hint.contains("已发送") || hint.contains("成功") || hint.contains("切换") {
            return TreeHoleTheme.Status.success
        }
        if hint.contains("请输入") || hint.contains("失败") || hint.contains("失效") || hint.contains("不可用") {
            return TreeHoleTheme.Status.error
        }
        return TreeHoleTheme.mutedInk
    }

    private var demoButtonTitle: String {
        isSubmitting ? "切换中…" : "进入 Mock 演示"
    }

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ZStack {
                    JidongAuthBackground()

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 28) {
                            landingHeroSection
                            primaryAuthCard
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 28)
                        .frame(
                            maxWidth: .infinity,
                            minHeight: max(proxy.size.height - 32, 0),
                            alignment: .center
                        )
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .fullScreenCover(item: $activeDocument) { document in
            NavigationStack {
                JidongLegalDocumentScreen(document: document, showsDismissButton: true)
            }
        }
        .fullScreenCover(item: $activeAuthPage) { mode in
            formalAuthPage(for: mode)
        }
        .onAppear {
            if phone.isEmpty {
                phone = storedPhone
            }
            authMode = .passwordLogin
        }
        .onChange(of: phone) { newValue in
            let normalized = String(newValue.filter(\.isNumber).prefix(11))
            if normalized != newValue {
                phone = normalized
            }
        }
        .onChange(of: code) { newValue in
            let normalized = String(newValue.filter(\.isNumber).prefix(6))
            if normalized != newValue {
                code = normalized
            }
        }
        .onReceive(countdownTimer) { _ in
            guard cooldownRemaining > 0 else { return }
            cooldownRemaining -= 1
        }
    }

    private var landingHeroSection: some View {
        VStack(spacing: 12) {
            Image("BrandLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 96, height: 96)
                .shadow(color: Color.black.opacity(0.22), radius: 18, y: 10)

            Text("登录 / 注册")
                .font(.system(size: 32, weight: .semibold))
                .foregroundStyle(TreeHoleTheme.Text.primary)
                .multilineTextAlignment(.center)

            Text("正式账号登录与演示浏览已分开")
                .font(.system(.subheadline, design: .default).weight(.regular))
                .foregroundStyle(TreeHoleTheme.Text.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var primaryAuthCard: some View {
        VStack(spacing: 22) {
            VStack(spacing: 14) {
                authSectionHeader(
                    title: "正式账号入口",
                    detail: "输入真实账号信息后才会触发登录 / 注册。"
                )
                primaryPasswordEntryCard
                inlineAgreementSection
            }

            primarySubmitButton
            secondaryEntryActions
            demoSection

            if !hint.isEmpty {
                hintBanner
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 24)
        .background(
            RoundedRectangle(cornerRadius: TreeHoleTheme.Radius.xLarge, style: .continuous)
                .fill(JidongAuthPalette.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: TreeHoleTheme.Radius.xLarge, style: .continuous)
                .stroke(JidongAuthPalette.border, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.22), radius: 30, y: 18)
        .frame(maxWidth: 380)
    }

    private func authSectionHeader(title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(TreeHoleTheme.Text.primary)

            Text(detail)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(TreeHoleTheme.Text.secondary)
                .lineSpacing(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var primaryPasswordEntryCard: some View {
        VStack(spacing: 14) {
            GuestLoginInputRow(
                systemImage: "person",
                text: $identifier,
                placeholder: "手机号 / 邮箱 / 用户名"
            )
            .focused($focusedField, equals: .identifier)

            GuestLoginPasswordRow(
                text: $password,
                revealsPassword: $revealsPassword,
                placeholder: "密码"
            )
            .focused($focusedField, equals: .password)
        }
    }

    private var primarySubmitButton: some View {
        Button {
            guard canPrimarySubmit else { return }
            focusedField = nil
            Task {
                isSubmitting = true
                let success = await onSubmitPasswordLogin(normalizedIdentifier, password)
                isSubmitting = false
                if success, normalizedIdentifier.allSatisfy(\.isNumber), normalizedIdentifier.count == 11 {
                    storedPhone = normalizedIdentifier
                }
            }
        } label: {
            Text(isSubmitting ? "处理中…" : "登录/注册")
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    LinearGradient(
                        colors: canPrimarySubmit
                            ? [JidongAuthPalette.accent, JidongAuthPalette.accent.opacity(0.9)]
                            : [JidongAuthPalette.accent.opacity(0.48), JidongAuthPalette.accent.opacity(0.36)],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous)
                )
                .foregroundStyle(JidongAuthPalette.background)
                .shadow(color: JidongAuthPalette.accent.opacity(0.24), radius: 16, y: 10)
        }
        .buttonStyle(.plain)
        .disabled(!canPrimarySubmit)
    }

    private var secondaryEntryActions: some View {
        HStack(spacing: 0) {
            compactModeButton(title: "注册账号", mode: .register)
            secondaryDivider
            compactModeButton(title: "验证码登录", mode: .codeLogin)
            secondaryDivider
            compactModeButton(title: "忘记密码", mode: .resetPassword)
        }
        .padding(.horizontal, 4)
    }

    private func compactModeButton(title: String, mode: GuestAuthMode) -> some View {
        Button {
            authMode = mode
            focusedField = nil
            cooldownRemaining = 0
            code = ""
            username = ""
            email = ""
            displayName = ""
            password = ""
            confirmPassword = ""
            revealsPassword = false
            activeAuthPage = mode
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(TreeHoleTheme.Text.secondary)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private var secondaryDivider: some View {
        Capsule()
            .fill(JidongAuthPalette.accent.opacity(0.18))
            .frame(width: 1, height: 12)
    }

    @ViewBuilder
    private var demoSection: some View {
        if onEnterDemo != nil {
            VStack(alignment: .leading, spacing: 12) {
                authSectionHeader(
                    title: "演示浏览入口",
                    detail: "只切换到本地 Mock 演示态，不代表真实账号登录成功。"
                )
                demoEntryButton
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(JidongAuthPalette.accent.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(JidongAuthPalette.accent.opacity(0.18), lineWidth: 1)
            )
        }
    }

    @ViewBuilder
    private var demoEntryButton: some View {
        if let onEnterDemo {
            Button {
                guard !isSubmitting && hasAgreedToPolicies else { return }
                focusedField = nil
                Task {
                    isSubmitting = true
                    await onEnterDemo()
                    isSubmitting = false
                }
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 15, weight: .bold))
                        Text(demoButtonTitle)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                        Spacer(minLength: 0)
                        Text("Mock")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(JidongAuthPalette.accent.opacity(0.12))
                            )
                    }

                    Text("适合预览页面与示例内容；如需进入真实账号，请使用上方正式登录入口。")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .padding(.horizontal, 14)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(JidongAuthPalette.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(JidongAuthPalette.accent.opacity(0.34), lineWidth: 1)
                )
                .foregroundStyle(hasAgreedToPolicies ? JidongAuthPalette.accent : TreeHoleTheme.Text.tertiary)
            }
            .buttonStyle(.plain)
            .disabled(isSubmitting || !hasAgreedToPolicies)
        }
    }

    private var inlineAgreementSection: some View {
        HStack(alignment: .center, spacing: 10) {
            Button {
                hasAgreedToPolicies.toggle()
            } label: {
                Image(systemName: hasAgreedToPolicies ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(hasAgreedToPolicies ? JidongAuthPalette.accent : TreeHoleTheme.Text.tertiary)
            }
            .buttonStyle(.plain)

            HStack(spacing: 4) {
                Text("已阅读并同意")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.Text.secondary)

                Button("用户协议") {
                    if !hasAgreedToPolicies {
                        hasAgreedToPolicies = true
                    }
                    activeDocument = .agreement
                }
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(JidongAuthPalette.accent)

                Text("和")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.Text.tertiary)

                Button("隐私政策") {
                    if !hasAgreedToPolicies {
                        hasAgreedToPolicies = true
                    }
                    activeDocument = .privacy
                }
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(JidongAuthPalette.accent)
            }

            Spacer(minLength: 0)
        }
    }

    private var hintBanner: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 13.6, weight: .bold))
                .foregroundStyle(hintTint)
                .padding(.top, 2)

            Text(hint)
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(hintTint)
                .lineSpacing(4)

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(JidongAuthPalette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(JidongAuthPalette.border, lineWidth: 1)
        )
    }

    private func formalAuthPage(for mode: GuestAuthMode) -> some View {
        NavigationStack {
            ZStack {
                JidongAuthBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        formalAuthHeader(for: mode)
                        authFormCard(for: mode)
                        actionSection(for: mode)
                        legalAgreementCard
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 28)
                    .padding(.bottom, 24)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        activeAuthPage = nil
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.white)
                    }
                }
            }
            .toolbar(.visible, for: .navigationBar)
            .toolbarBackground(.hidden, for: .navigationBar)
        }
    }

    private func formalAuthHeader(for mode: GuestAuthMode) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(pageTitle(for: mode))
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(TreeHoleTheme.Text.primary)

            Text(modeDescriptionText(for: mode))
                .font(.system(.subheadline, design: .default).weight(.regular))
                .foregroundStyle(TreeHoleTheme.Text.secondary)
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func authFormCard(for mode: GuestAuthMode) -> some View {
        VStack(spacing: 14) {
            authFields(for: mode)

            if !hint.isEmpty {
                hintBanner
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: TreeHoleTheme.Radius.xLarge, style: .continuous)
                .fill(JidongAuthPalette.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: TreeHoleTheme.Radius.xLarge, style: .continuous)
                .stroke(JidongAuthPalette.border, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.14), radius: 20, y: 14)
    }

    @ViewBuilder
    private func authFields(for mode: GuestAuthMode) -> some View {
        switch mode {
        case .codeLogin:
            codeLoginFields
        case .passwordLogin:
            passwordLoginFields
        case .register:
            registerFields
        case .resetPassword:
            resetPasswordFields
        }
    }

    private var codeLoginFields: some View {
        VStack(spacing: 10) {
            phoneInput
            codeInputRow
        }
    }

    private var passwordLoginFields: some View {
        VStack(spacing: 10) {
            GuestLoginInputRow(
                systemImage: "person.text.rectangle",
                text: $identifier,
                placeholder: "手机号 / 用户名 / 邮箱"
            )
            .focused($focusedField, equals: .identifier)

            GuestLoginPasswordRow(
                text: $password,
                revealsPassword: $revealsPassword,
                placeholder: "请输入密码"
            )
            .focused($focusedField, equals: .password)
        }
    }

    private var registerFields: some View {
        VStack(spacing: 10) {
            phoneInput
            codeInputRow
            GuestLoginInputRow(
                systemImage: "person.crop.circle.badge.plus",
                text: $username,
                placeholder: "用户名（4-32 位）"
            )
            .focused($focusedField, equals: .username)

            GuestLoginInputRow(
                systemImage: "person",
                text: $displayName,
                placeholder: "昵称（选填）"
            )
            .focused($focusedField, equals: .displayName)

            GuestLoginInputRow(
                systemImage: "envelope",
                text: $email,
                placeholder: "邮箱（选填）",
                keyboardType: .emailAddress
            )
            .focused($focusedField, equals: .email)

            GuestLoginPasswordRow(
                text: $password,
                revealsPassword: $revealsPassword,
                placeholder: "设置密码（至少 8 位）",
                systemImage: "lock"
            )
            .focused($focusedField, equals: .password)

            GuestLoginPasswordRow(
                text: $confirmPassword,
                revealsPassword: $revealsPassword,
                placeholder: "再次输入密码",
                systemImage: "checkmark.lock"
            )
            .focused($focusedField, equals: .confirmPassword)
        }
    }

    private var resetPasswordFields: some View {
        VStack(spacing: 10) {
            phoneInput
            codeInputRow
            GuestLoginPasswordRow(
                text: $password,
                revealsPassword: $revealsPassword,
                placeholder: "新密码（至少 8 位）",
                systemImage: "lock.rotation"
            )
            .focused($focusedField, equals: .password)

            GuestLoginPasswordRow(
                text: $confirmPassword,
                revealsPassword: $revealsPassword,
                placeholder: "再次输入新密码",
                systemImage: "checkmark.lock"
            )
            .focused($focusedField, equals: .confirmPassword)
        }
    }

    private var phoneInput: some View {
        GuestLoginInputRow(
            systemImage: "phone",
            text: $phone,
            placeholder: "请输入手机号",
            keyboardType: .numberPad
        )
        .focused($focusedField, equals: .phone)
    }

    private var codeInputRow: some View {
        HStack(spacing: 10) {
            GuestLoginInputRow(
                systemImage: "number",
                text: $code,
                placeholder: "请输入 6 位验证码",
                keyboardType: .numberPad
            )
            .focused($focusedField, equals: .code)

            Button {
                guard canRequestCode else { return }
                focusedField = nil
                Task {
                    isRequesting = true
                    let success = await onRequestCode(normalizedPhone)
                    if success {
                        cooldownRemaining = 60
                    }
                    isRequesting = false
                }
            } label: {
                Text(requestCodeTitle)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .frame(width: 102, height: 56)
                    .background(
                        canRequestCode ? JidongAuthPalette.accent : JidongAuthPalette.accent.opacity(0.45),
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(JidongAuthPalette.accent.opacity(0.25), lineWidth: 1)
                    )
                    .foregroundStyle(JidongAuthPalette.background)
            }
            .buttonStyle(.plain)
            .disabled(!canRequestCode)
        }
    }

    private func modeDescriptionText(for mode: GuestAuthMode) -> String {
        switch mode {
        case .codeLogin:
            return "通过手机号和验证码安全登录悸动。"
        case .passwordLogin:
            return "使用账号和密码登录。"
        case .register:
            return "完成基础信息填写，创建你的悸动账号。"
        case .resetPassword:
            return "验证手机号后重置密码，重新进入账号。"
        }
    }

    private func pageTitle(for mode: GuestAuthMode) -> String {
        switch mode {
        case .codeLogin:
            return "验证码登录"
        case .passwordLogin:
            return "账号登录"
        case .register:
            return "注册账号"
        case .resetPassword:
            return "重置密码"
        }
    }

    private func actionSection(for mode: GuestAuthMode) -> some View {
        VStack(spacing: 12) {
            Button {
                guard canSubmit else { return }
                focusedField = nil
                Task {
                    isSubmitting = true
                    let success: Bool
                    switch mode {
                    case .codeLogin:
                        success = await onSubmitCodeLogin(normalizedPhone, normalizedCode)
                    case .passwordLogin:
                        success = await onSubmitPasswordLogin(normalizedIdentifier, password)
                    case .register:
                        success = await onSubmitRegister(
                            normalizedPhone,
                            normalizedCode,
                            username.trimmingCharacters(in: .whitespacesAndNewlines),
                            email.trimmingCharacters(in: .whitespacesAndNewlines),
                            password,
                            displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                        )
                    case .resetPassword:
                        success = await onSubmitResetPassword(normalizedPhone, normalizedCode, password)
                    }
                    isSubmitting = false
                    if success {
                        storedPhone = normalizedPhone
                        activeAuthPage = nil
                    }
                }
            } label: {
                Text(isSubmitting ? "处理中…" : mode.actionTitle)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(
                            colors: canSubmit ? [JidongAuthPalette.accent, JidongAuthPalette.accent.opacity(0.9)] : [JidongAuthPalette.accent.opacity(0.45), JidongAuthPalette.accent.opacity(0.35)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: RoundedRectangle(cornerRadius: TreeHoleTheme.Radius.xLarge, style: .continuous)
                    )
                    .foregroundStyle(JidongAuthPalette.background)
            }
            .buttonStyle(.plain)
            .disabled(!canSubmit)
        }
    }

    private var legalAgreementCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                hasAgreedToPolicies.toggle()
            } label: {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: hasAgreedToPolicies ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(hasAgreedToPolicies ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.mutedInk)
                        .padding(.top, 1)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("我已阅读并同意相关条款")
                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                            .foregroundStyle(Color.white)

                        Text("登录或注册前请先同意用户协议与隐私政策。")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.Text.secondary)
                            .lineSpacing(2)
                    }

                    Spacer(minLength: 0)
                }
            }
            .buttonStyle(.plain)

            HStack(spacing: 12) {
                legalButton(.agreement)
                legalButton(.privacy)
            }
        }
        .padding(16)
        .background(JidongAuthPalette.surface, in: RoundedRectangle(cornerRadius: TreeHoleTheme.Radius.xLarge, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: TreeHoleTheme.Radius.xLarge, style: .continuous)
                .stroke(JidongAuthPalette.border, lineWidth: 1)
        )
    }

    private func legalButton(_ document: JidongLegalDocument) -> some View {
        Button {
            activeDocument = document
        } label: {
            Text(document.title)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(JidongAuthPalette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .foregroundStyle(JidongAuthPalette.accent)
        }
        .buttonStyle(.plain)
    }
}

private enum JidongAuthPalette {
    static let accent = TreeHoleTheme.Brand.primary
    static let background = TreeHoleTheme.Background.base
    static let surface = TreeHoleTheme.Surface.elevated
    static let border = TreeHoleTheme.Border.default
    static let placeholder = TreeHoleTheme.Text.placeholder
}

private struct JidongAuthBackground: View {
    var body: some View {
        ZStack {
            JidongAuthPalette.background
                .ignoresSafeArea()

            LinearGradient(
                colors: [
                    JidongAuthPalette.accent.opacity(0.34),
                    JidongAuthPalette.background.opacity(0)
                ],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()

            Circle()
                .fill(JidongAuthPalette.accent.opacity(0.16))
                .frame(width: 280, height: 280)
                .blur(radius: 42)
                .offset(x: 0, y: -320)
        }
    }
}

private struct GuestLoginInputRow: View {
    let systemImage: String
    @Binding var text: String
    let placeholder: String
    var keyboardType: UIKeyboardType = .default
    var isSecure = false

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(JidongAuthPalette.accent)
                .frame(width: 24)

            Group {
                if isSecure {
                    SecureField("", text: $text, prompt: Text(placeholder).foregroundColor(JidongAuthPalette.placeholder))
                } else {
                    TextField("", text: $text, prompt: Text(placeholder).foregroundColor(JidongAuthPalette.placeholder))
                }
            }
            .keyboardType(keyboardType)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .foregroundStyle(TreeHoleTheme.Text.primary)
            .font(.system(.title3, design: .default).weight(.semibold))
        }
        .padding(.horizontal, 18)
        .frame(minHeight: 52)
        .background(JidongAuthPalette.surface, in: RoundedRectangle(cornerRadius: TreeHoleTheme.Radius.xLarge, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: TreeHoleTheme.Radius.xLarge, style: .continuous)
                .stroke(JidongAuthPalette.border, lineWidth: 1)
        )
    }
}

private struct GuestLoginPasswordRow: View {
    @Binding var text: String
    @Binding var revealsPassword: Bool
    let placeholder: String
    var systemImage = "lock"

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(JidongAuthPalette.accent)
                .frame(width: 24)

            Group {
                if revealsPassword {
                    TextField("", text: $text, prompt: Text(placeholder).foregroundColor(JidongAuthPalette.placeholder))
                } else {
                    SecureField("", text: $text, prompt: Text(placeholder).foregroundColor(JidongAuthPalette.placeholder))
                }
            }
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .foregroundStyle(TreeHoleTheme.Text.primary)
            .font(.system(.title3, design: .default).weight(.semibold))

            Button {
                revealsPassword.toggle()
            } label: {
                Image(systemName: revealsPassword ? "eye.slash.fill" : "eye.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(JidongAuthPalette.accent.opacity(0.92))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .frame(minHeight: 52)
        .background(JidongAuthPalette.surface, in: RoundedRectangle(cornerRadius: TreeHoleTheme.Radius.xLarge, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: TreeHoleTheme.Radius.xLarge, style: .continuous)
                .stroke(JidongAuthPalette.border, lineWidth: 1)
        )
    }
}

#Preview {
    GuestLoginSheet(
        hint: "验证码已发送，请注意查收。",
        onRequestCode: { _ in true },
        onSubmitCodeLogin: { _, _ in true },
        onSubmitPasswordLogin: { _, _ in true },
        onSubmitRegister: { _, _, _, _, _, _ in true },
        onSubmitResetPassword: { _, _, _ in true },
        onEnterDemo: nil
    )
}

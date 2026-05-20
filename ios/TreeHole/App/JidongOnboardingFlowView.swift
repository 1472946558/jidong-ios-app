import PhotosUI
import SwiftUI
import UIKit

struct JidongOnboardingFlowView: View {
    let step: AppStore.OnboardingStep

    var body: some View {
        switch step {
        case .profile:
            JidongOnboardingProfileStepView()
        case .location:
            JidongOnboardingLocationStepView()
        case .notifications:
            JidongOnboardingNotificationStepView()
        }
    }
}

private struct JidongOnboardingProfileStepView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    @State private var avatarSymbol = ""
    @State private var avatarURL: String?
    @State private var displayName = ""
    @State private var tagline = ""
    @State private var city = ""
    @State private var age = 18
    @State private var gender = "女"
    @State private var tags: [String] = []
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var avatarPreviewImage: UIImage?
    @State private var isUploadingAvatar = false
    @State private var isSaving = false
    @State private var errorText: String?

    private let avatarOptions = [
        "sparkles",
        "moon.stars.fill",
        "camera.macro",
        "water.waves",
        "leaf.fill",
        "sun.max.fill",
        "heart.text.square.fill",
        "cloud.drizzle.fill"
    ]

    private let profileTagOptions = [
        "慢热",
        "认真聊天",
        "情绪稳定",
        "同城散步",
        "深夜陪伴",
        "周末搭子",
        "会认真回消息",
        "想认识新朋友"
    ]

    private let genderOptions = [
        JidongOnboardingGenderOption(value: "女", title: "女生", icon: "venus"),
        JidongOnboardingGenderOption(value: "男", title: "男生", icon: "mars"),
        JidongOnboardingGenderOption(value: "保密", title: "保密", icon: "lock.fill")
    ]

    private var photoPermissionSummary: String {
        store.photoLibraryPermissionState.detail
    }

    private var shouldShowPhotoPermissionRequest: Bool {
        store.photoLibraryPermissionState == .unknown
    }

    private var isProfileReadyToSave: Bool {
        !avatarSymbol.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !tagline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        age >= 18 &&
        age <= 60 &&
        tags.count <= 5
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    JidongOnboardingHeader(
                        progress: "1 / 3",
                        title: "完善你的个人资料",
                        detail: "先把头像、昵称、城市和标签保存下来，再顺着完成权限教育后进入主界面。"
                    )

                    if let errorText {
                        JidongOnboardingMessageCard(
                            title: "还差一点",
                            detail: errorText,
                            tint: TreeHoleTheme.accent
                        )
                    }

                    avatarCard
                    permissionEducationCard
                    handoffChecklistCard
                    basicProfileCard
                    tagsCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 22)
                .padding(.bottom, 160)
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Button(action: saveProfile) {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.right.circle.fill")
                        Text(isSaving ? "保存中…" : "保存并进入悸动")
                    }
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [TreeHoleTheme.accent, TreeHoleTheme.accent.opacity(0.90)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    )
                }
                .buttonStyle(.plain)
                .disabled(isSaving || isUploadingAvatar)

                Text("保存后会继续进入定位与通知教育；相册权限状态也会带到“我的”页继续回看。")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .background(.ultraThinMaterial)
        }
        .interactiveDismissDisabled()
        .task {
            hydrateFromStore()
            await store.refreshPhotoLibraryPermissionStatus()
        }
        .onChange(of: selectedPhotoItem) { newItem in
            guard let newItem else { return }
            Task {
                await store.refreshPhotoLibraryPermissionStatus()
                await uploadSelectedAvatar(from: newItem)
            }
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            Task {
                await store.refreshPhotoLibraryPermissionStatus()
            }
        }
    }

    private var handoffChecklistCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("登录后承接清单")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(.white)

            JidongOnboardingChecklistRow(
                index: 1,
                title: "资料保存",
                status: isProfileReadyToSave ? "已可保存" : "待补齐",
                detail: isProfileReadyToSave ? "当前页信息已经够完整，保存后会直接推进到定位教育。" : "头像、昵称、签名、城市和标签需要先补齐。",
                tint: isProfileReadyToSave ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent
            )

            JidongOnboardingChecklistRow(
                index: 2,
                title: "定位教育",
                status: "下一步",
                detail: "资料保存成功后会自动进入定位说明页，不需要重新登录。",
                tint: TreeHoleTheme.secondaryAccent
            )

            JidongOnboardingChecklistRow(
                index: 3,
                title: "通知教育",
                status: "最后一步",
                detail: "定位结束后继续进入通知提醒页，完成后就回到主界面。",
                tint: TreeHoleTheme.secondaryAccent
            )
        }
        .treeHoleCard()
    }

    private var avatarCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("头像与展示")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(.white)

            HStack(spacing: 16) {
                Group {
                    if let avatarPreviewImage {
                        Image(uiImage: avatarPreviewImage)
                            .resizable()
                            .scaledToFill()
                    } else {
                        AvatarBadgeView(
                            avatarSymbol: avatarSymbol,
                            avatarURL: avatarURL,
                            size: 78,
                            cornerRadius: 26,
                            backgroundColor: TreeHoleTheme.blush.opacity(0.34),
                            foregroundColor: .white,
                            font: .system(size: 25.5)
                        )
                    }
                }
                .frame(width: 78, height: 78)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))

                VStack(alignment: .leading, spacing: 8) {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Label(isUploadingAvatar ? "头像上传中…" : "从相册选择头像", systemImage: "photo.on.rectangle.angled")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(.white)
                    }
                    .disabled(isUploadingAvatar)

                    Text("也可以先使用系统头像，后面再更换真实图片。")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)

                    Text("相册权限：\(store.photoLibraryPermissionState.title)")
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(store.photoLibraryPermissionState == .denied ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk)

                    if shouldShowPhotoPermissionRequest {
                        Button("请求系统相册授权") {
                            Task {
                                _ = await store.requestPhotoLibraryPermission()
                            }
                        }
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)
                        .buttonStyle(.plain)
                    }
                }

                Spacer(minLength: 0)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(avatarOptions, id: \.self) { option in
                        Button {
                            avatarSymbol = option
                        } label: {
                            Image(systemName: option)
                                .font(.system(size: 15.3, weight: .semibold))
                                .foregroundStyle(avatarSymbol == option ? .white : TreeHoleTheme.accent)
                                .frame(width: 48, height: 48)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(avatarSymbol == option ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Text(photoPermissionSummary)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            if store.photoLibraryPermissionState == .denied {
                Button("打开系统设置重新开启相册") {
                    guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
                    openURL(settingsURL)
                }
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(.white)
                .buttonStyle(.plain)
            }
        }
        .treeHoleCard()
    }

    private var permissionEducationCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("头像权限说明")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(.white)

            JidongPermissionStatusRow(
                title: "相册",
                status: store.photoLibraryPermissionState.title,
                detail: store.photoLibraryPermissionState.detail,
                tint: store.photoLibraryPermissionState == .denied ? TreeHoleTheme.accent : TreeHoleTheme.secondaryAccent
            )

            JidongPermissionStatusRow(
                title: "相机",
                status: "本轮未触发系统授权",
                detail: "当前线程只接头像上传与页面承接，真实图片头像先走系统相册；没有 `NSCameraUsageDescription` 之前不直接弹相机授权，避免误导和崩溃。",
                tint: TreeHoleTheme.mutedInk
            )

            Text("资料保存后，这里的状态会继续保留到“我的”页，方便回看和二次调整。")
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
        }
        .treeHoleCard()
    }

    private var basicProfileCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("基础资料")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(.white)

            JidongOnboardingTextField(
                title: "昵称",
                prompt: "输入昵称",
                text: $displayName,
                icon: "person"
            )

            JidongOnboardingTextField(
                title: "签名",
                prompt: "用一句话介绍你想要的交流状态",
                text: $tagline,
                icon: "quote.bubble"
            )

            JidongOnboardingTextField(
                title: "城市",
                prompt: "可手动填写，下一步也能自动定位",
                text: $city,
                icon: "location"
            )

            HStack(alignment: .top, spacing: 12) {
                genderSelectionCard
                ageSelectionCard
            }
        }
        .treeHoleCard()
    }

    private var tagsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("个人标签")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)

                Spacer(minLength: 0)

                Text("\(tags.count) / 5")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(TreeHoleTheme.accent.opacity(0.14), in: Capsule())
            }

            Text("最多选择 5 个，用来展示你的聊天偏好和交友气质。")
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 102), spacing: 10)], spacing: 10) {
                ForEach(profileTagOptions, id: \.self) { option in
                    let selected = tags.contains(option)
                    Button {
                        if selected {
                            tags.removeAll { $0 == option }
                        } else if tags.count < 5 {
                            tags.append(option)
                        }
                    } label: {
                        HStack(spacing: 6) {
                            if selected {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                            }

                            Text(option)
                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(selected ? TreeHoleTheme.sand : TreeHoleTheme.ink.opacity(0.92))
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(selected ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveStrongFill)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(selected ? TreeHoleTheme.accent.opacity(0.42) : Color.white.opacity(0.08), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .treeHoleCard()
    }

    private var genderSelectionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("性别")
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            HStack(spacing: 10) {
                ForEach(genderOptions) { option in
                    let selected = gender == option.value
                    Button {
                        gender = option.value
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: option.icon)
                                .font(.system(size: 14, weight: .bold))

                            Text(option.title)
                                .font(.system(.caption, design: .rounded).weight(.bold))
                        }
                        .foregroundStyle(selected ? TreeHoleTheme.sand : .white.opacity(0.88))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(selected ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(selected ? TreeHoleTheme.accent.opacity(0.48) : Color.white.opacity(0.08), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var ageSelectionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("年龄")
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .foregroundStyle(TreeHoleTheme.mutedInk)

                Spacer(minLength: 0)

                Text("18 - 60")
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.mutedInk.opacity(0.88))
            }

            HStack(spacing: 12) {
                Image(systemName: "birthday.cake.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)

                Text("\(age) 岁")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)

                Spacer(minLength: 8)

                ageControlButton(icon: "minus", enabled: age > 18) {
                    age -= 1
                }

                ageControlButton(icon: "plus", enabled: age < 60) {
                    age += 1
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .frame(width: 154, alignment: .leading)
    }

    private func ageControlButton(icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(enabled ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.mutedInk.opacity(0.78))
                .frame(width: 34, height: 34)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(enabled ? TreeHoleTheme.secondaryAccent.opacity(0.18) : TreeHoleTheme.selectionInactiveFill)
                )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func hydrateFromStore() {
        avatarSymbol = store.onboardingDraftAvatarSymbol
        avatarURL = store.onboardingDraftAvatarURL
        displayName = store.onboardingDraftDisplayName
        tagline = store.onboardingDraftTagline
        city = store.onboardingDraftCity
        age = store.onboardingDraftAge
        gender = store.onboardingDraftGender
        tags = store.onboardingDraftProfileTags
    }

    private func saveProfile() {
        let cleanName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTagline = tagline.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCity = city.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !avatarSymbol.isEmpty else {
            errorText = "先选一个头像，这样首页和会员页会更完整。"
            return
        }
        guard !cleanName.isEmpty else {
            errorText = "昵称还没填。"
            return
        }
        guard !cleanTagline.isEmpty else {
            errorText = "签名还没填。"
            return
        }
        guard !cleanCity.isEmpty else {
            errorText = "城市先填一个，下一步也能再自动定位。"
            return
        }
        guard tags.count <= 5 else {
            errorText = "个人标签最多 5 个。"
            return
        }

        isSaving = true
        errorText = nil

        Task {
            let saved = await store.updateProfile(
                avatarSymbol: avatarSymbol,
                avatarURL: avatarURL,
                displayName: cleanName,
                tagline: cleanTagline,
                city: cleanCity,
                age: age,
                gender: gender,
                profileTags: tags
            )

            await MainActor.run {
                isSaving = false
                if saved {
                    store.completeProfileOnboardingAndArmSystemPermissionPrompts()
                } else {
                    errorText = "资料保存失败了，再试一次就行。"
                }
            }
        }
    }

    private func uploadSelectedAvatar(from item: PhotosPickerItem) async {
        await MainActor.run {
            isUploadingAvatar = true
            errorText = nil
        }

        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let jpegData = image.jpegData(compressionQuality: 0.85) else {
                throw NSError(domain: "JidongAvatar", code: -1, userInfo: [NSLocalizedDescriptionKey: "这张图片暂时处理不了。"])
            }

            let filename = "onboarding-avatar-\(UUID().uuidString).jpg"
            let result = await store.uploadProfileAvatar(data: jpegData, mimeType: "image/jpeg", filename: filename)

            await MainActor.run {
                avatarPreviewImage = image
                isUploadingAvatar = false
                switch result {
                case let .success(url):
                    avatarURL = url
                case let .failure(error):
                    errorText = error.localizedDescription
                }
            }
        } catch {
            await MainActor.run {
                isUploadingAvatar = false
                errorText = error.localizedDescription
            }
        }
    }
}

private struct JidongOnboardingLocationStepView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var locationService = ProfileLocationService()
    @State private var isSaving = false
    @State private var localError: String?
    @State private var shouldRetryAfterSettings = false

    var body: some View {
        ZStack {
            TreeHoleBackground()

            VStack(alignment: .leading, spacing: 20) {
                JidongOnboardingHeader(
                    progress: "2 / 3",
                    title: "补一下城市定位",
                    detail: "附近、同城收一条、推荐流都会用到城市信息。客户在这里能直接看到权限理由。"
                )

                JidongOnboardingMessageCard(
                    title: "当前展示城市",
                    detail: store.effectiveCurrentUser.city.isEmpty ? "还没有同步城市，你可以允许定位一键补齐。" : "当前账号城市：\(store.effectiveCurrentUser.city)",
                    tint: TreeHoleTheme.secondaryAccent
                )

                JidongOnboardingMessageCard(
                    title: "当前定位权限",
                    detail: "\(locationService.authorizationTitle)\n\(locationService.authorizationDetail)",
                    tint: locationService.needsSettingsRedirect ? TreeHoleTheme.accent : TreeHoleTheme.secondaryAccent
                )

                JidongOnboardingMessageCard(
                    title: "资料已同步",
                    detail: "上一页的头像、昵称和标签已经保存成功。这里开始补系统权限，首页展示会沿用刚刚保存的资料。",
                    tint: TreeHoleTheme.accent
                )

                if let localError {
                    JidongOnboardingMessageCard(
                        title: "定位提示",
                        detail: localError,
                        tint: TreeHoleTheme.accent
                    )
                }

                VStack(alignment: .leading, spacing: 14) {
                    Label("自动同步当前城市", systemImage: "location.circle.fill")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)

                    Text(locationService.statusText)
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)

                    VStack(alignment: .leading, spacing: 10) {
                        JidongPermissionReasonRow(title: "附近推荐", detail: "给会员页的“附近”分组提供真实城市。")
                        JidongPermissionReasonRow(title: "收一条", detail: "优先领取同城、更相关的悄悄话。")
                        JidongPermissionReasonRow(title: "求助展示", detail: "在公开卡片里带上城市标签。")
                    }
                }
                .treeHoleCard()

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)
            .padding(.bottom, 160)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Button {
                    requestLocation()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "location.fill")
                        Text(locationService.isLocating || isSaving ? "同步中…" : "允许定位并同步城市")
                    }
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(TreeHoleTheme.secondaryAccent, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(locationService.isLocating || isSaving)

                if locationService.needsSettingsRedirect {
                    Button("打开系统设置后继续") {
                        shouldRetryAfterSettings = true
                        guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
                        openURL(settingsURL)
                    }
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white)
                    .buttonStyle(.plain)

                    Text("从系统设置返回后，会自动再次尝试定位，不需要重新回到登录页。")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }

                Button("暂时跳过，先继续演示") {
                    store.completeLocationOnboarding()
                }
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .background(.ultraThinMaterial)
        }
        .interactiveDismissDisabled()
        .task {
            locationService.refreshAuthorizationStatus()
            if store.consumePendingAutomaticLocationPermissionPrompt() {
                requestLocation()
            }
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            locationService.refreshAuthorizationStatus()
            guard shouldRetryAfterSettings, !locationService.isLocating, !isSaving else { return }
            shouldRetryAfterSettings = false
            requestLocation()
        }
    }

    private func requestLocation() {
        localError = nil
        locationService.requestCurrentCity(onResolved: { location in
            Task {
                await syncLocation(location)
            }
        })
    }

    private func syncLocation(_ location: ProfileLocationService.ResolvedLocation) async {
        await MainActor.run {
            isSaving = true
        }

        let saved = await store.updateProfile(
            avatarSymbol: store.onboardingDraftAvatarSymbol,
            avatarURL: store.onboardingDraftAvatarURL,
            displayName: store.onboardingDraftDisplayName,
            tagline: store.onboardingDraftTagline,
            city: location.city,
            age: store.onboardingDraftAge,
            gender: store.onboardingDraftGender,
            profileTags: store.onboardingDraftProfileTags
        )

        await MainActor.run {
            isSaving = false
        }

        guard saved else {
            await MainActor.run {
                localError = "城市同步失败了，可以先跳过，稍后在“编辑资料”里再补。"
            }
            return
        }

        let synced = await store.syncLocationContext(
            city: location.city,
            latitude: location.latitude,
            longitude: location.longitude,
            accuracyMeters: Int(location.horizontalAccuracy.rounded()),
            permission: "granted"
        )

        await MainActor.run {
            if synced {
                store.completeLocationOnboarding()
            } else {
                localError = "定位状态没有成功回传到服务端，可以先继续演示，稍后再补同步。"
            }
        }
    }
}

private struct JidongOnboardingNotificationStepView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var isRequesting = false
    @State private var shouldRefreshAfterSettings = false
    @State private var requestOutcomeText: String?

    private var canFinishOnboarding: Bool {
        store.notificationPermissionState == .granted || store.notificationPermissionState == .provisional
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            VStack(alignment: .leading, spacing: 20) {
                JidongOnboardingHeader(
                    progress: "3 / 3",
                    title: "最后，开启消息提醒",
                    detail: "这样客户能看到私信、收到回应、互动提醒这条链路是完整的。"
                )

                JidongOnboardingMessageCard(
                    title: "当前通知状态",
                    detail: store.notificationPermissionState.title,
                    tint: store.notificationPermissionState == .granted ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent
                )

                if let requestOutcomeText {
                    JidongOnboardingMessageCard(
                        title: "下一步",
                        detail: requestOutcomeText,
                        tint: canFinishOnboarding ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent
                    )
                }

                JidongOnboardingMessageCard(
                    title: "前两步已经完成什么",
                    detail: "资料已经保存，城市定位完成后也会直接写回账号。现在只差通知提醒这一步就能结束 onboarding。",
                    tint: TreeHoleTheme.secondaryAccent
                )

                VStack(alignment: .leading, spacing: 14) {
                    Label("为什么建议打开通知", systemImage: "bell.badge.fill")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)

                    VStack(alignment: .leading, spacing: 10) {
                        JidongPermissionReasonRow(title: "私信提醒", detail: "有人回你消息时，不会错过第一条。")
                        JidongPermissionReasonRow(title: "悸动互动", detail: "收到回应、评论、留言时会给到提醒。")
                        JidongPermissionReasonRow(title: "会员转化", detail: "购买成功、恢复购买和权益更新会有反馈。")
                    }
                }
                .treeHoleCard()

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)
            .padding(.bottom, 160)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Button {
                    if canFinishOnboarding {
                        store.completeNotificationOnboarding()
                    } else {
                        Task {
                            await requestNotifications()
                        }
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: canFinishOnboarding ? "arrow.right.circle.fill" : "bell.fill")
                        Text(canFinishOnboarding ? "进入主界面" : (isRequesting ? "请求中…" : "开启通知"))
                    }
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(isRequesting)

                Button("稍后再说，先进入 app") {
                    store.completeNotificationOnboarding()
                }
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .buttonStyle(.plain)

                if store.notificationPermissionState == .denied {
                    Button("打开系统设置重新开启") {
                        shouldRefreshAfterSettings = true
                        guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
                        openURL(settingsURL)
                    }
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white)
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .background(.ultraThinMaterial)
        }
        .interactiveDismissDisabled()
        .task {
            await store.handleAppDidBecomeActive()
            if store.consumePendingAutomaticNotificationPermissionPrompt() {
                await requestNotifications()
            }
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            Task {
                await store.handleAppDidBecomeActive()
                if shouldRefreshAfterSettings,
                   store.notificationPermissionState == .granted || store.notificationPermissionState == .provisional {
                    shouldRefreshAfterSettings = false
                    requestOutcomeText = "通知已经开启，点击下方“进入主界面”就能结束这一步。"
                }
            }
        }
    }

    private func requestNotifications() async {
        await MainActor.run {
            isRequesting = true
        }
        let granted = await store.requestNotificationPermission()
        await MainActor.run {
            isRequesting = false
            if granted || store.notificationPermissionState == .provisional {
                requestOutcomeText = "通知已开启，私信、互动和会员权益提醒可以正常回流，现在直接进入主界面。"
            } else {
                requestOutcomeText = "通知暂未开启。你可以去系统设置重新打开，或者先进入主界面，稍后在“我的”页继续调整。"
            }
        }
    }
}

private struct JidongOnboardingHeader: View {
    let progress: String
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(progress)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.accent)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(TreeHoleTheme.accent.opacity(0.14), in: Capsule())

            Text(title)
                .font(.system(size: 25.5, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Text(detail)
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct JidongOnboardingMessageCard: View {
    let title: String
    let detail: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(tint)

            Text(detail)
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))
        }
        .treeHoleCard()
    }
}

private struct JidongOnboardingTextField: View {
    let title: String
    let prompt: String
    @Binding var text: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            HStack(spacing: 10) {
                Image(systemName: icon)
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                TextField("", text: $text, prompt: Text(prompt).foregroundColor(TreeHoleTheme.mutedInk))
                    .textInputAutocapitalization(.never)
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

private struct JidongOnboardingChecklistRow: View {
    let index: Int
    let title: String
    let status: String
    let detail: String
    let tint: Color

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(index)")
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(tint, in: Circle())

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title)
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)

                    Text(status)
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(tint)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(tint.opacity(0.14), in: Capsule())
                }

                Text(detail)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct JidongOnboardingGenderOption: Identifiable {
    let value: String
    let title: String
    let icon: String

    var id: String { value }
}

private struct JidongPermissionReasonRow: View {
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(TreeHoleTheme.secondaryAccent)
                .frame(width: 8, height: 8)
                .padding(.top, 7)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)

                Text(detail)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            }
        }
    }
}

private struct JidongPermissionStatusRow: View {
    let title: String
    let status: String
    let detail: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)

                Text(status)
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(tint)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(tint.opacity(0.14), in: Capsule())
            }

            Text(detail)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

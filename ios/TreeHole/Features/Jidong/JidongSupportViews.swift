import PhotosUI
import SwiftUI
import UIKit

struct JidongFeedbackView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let title: String
    let submitTitle: String
    let dismissOnSuccess: Bool
    let onSubmit: (JidongFeedbackKind, String) async -> Bool

    @State private var selectedKind: JidongFeedbackKind = .adult
    @State private var detail = ""
    @State private var isSubmitting = false
    @State private var isRefreshing = false
    @State private var resultBanner: String?
    @State private var hasRequestedInitialRefresh = false

    private var trimmedDetail: String {
        detail.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    init(
        title: String,
        submitTitle: String,
        dismissOnSuccess: Bool = false,
        onSubmit: @escaping (JidongFeedbackKind, String) async -> Bool
    ) {
        self.title = title
        self.submitTitle = submitTitle
        self.dismissOnSuccess = dismissOnSuccess
        self.onSubmit = onSubmit
    }

    private var recentSubmissions: [FeedbackSubmissionRecord] {
        Array(store.feedbackSubmissions.prefix(3))
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(title)
                                .font(.system(size: 25.5, weight: .bold, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.ink)

                            Text("如果你看到不适内容、遇到风险用户，或者想提建议，可以在这里留下描述。")
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .lineSpacing(4)
                        }

                        HStack(spacing: 12) {
                            JidongOverviewTile(title: "累计提交", value: "\(store.feedbackSubmissions.count)", detail: "系统会保留最近反馈记录")
                            JidongOverviewTile(title: "处理中", value: "\(store.pendingFeedbackCount)", detail: "新提交会进入处理队列")
                        }

                        if let latest = store.latestFeedbackSubmission {
                            VStack(alignment: .leading, spacing: 14) {
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("最新处理进度")
                                            .font(.system(.headline, design: .rounded).weight(.bold))
                                            .foregroundStyle(TreeHoleTheme.ink)

                                        Text(latest.status.title)
                                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                            .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                    }

                                    Spacer()

                                    VStack(alignment: .trailing, spacing: 8) {
                                        Button {
                                            refreshFeedbackHistory()
                                        } label: {
                                            HStack(spacing: 6) {
                                                Image(systemName: "arrow.clockwise")
                                                Text(isRefreshing ? "刷新中" : "刷新")
                                            }
                                            .font(.system(.caption, design: .rounded).weight(.bold))
                                            .foregroundStyle(TreeHoleTheme.ink)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 7)
                                            .background(Color.white.opacity(0.08), in: Capsule())
                                        }
                                        .buttonStyle(.plain)
                                        .disabled(isRefreshing)

                                        feedbackStatusBadge(latest.status.title)

                                        Text(latest.createdAt.formatted(date: .abbreviated, time: .shortened))
                                            .font(.system(.caption, design: .rounded).weight(.medium))
                                            .foregroundStyle(TreeHoleTheme.mutedInk)
                                    }
                                }

                                HStack(spacing: 8) {
                                    feedbackContextTag(latest.context.title)
                                    feedbackContextTag(latest.kind.title)
                                    if let reference = latest.referenceSummary, !reference.isEmpty {
                                        feedbackContextTag(reference)
                                    }
                                }

                                Text(latest.detail)
                                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.ink)
                                    .lineLimit(3)
                                    .lineSpacing(4)

                                Text("状态更新时间：\(latest.statusUpdatedAt.formatted(date: .numeric, time: .shortened))")
                                    .font(.system(.caption, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                            }
                            .treeHoleCard()
                        } else {
                            VStack(alignment: .leading, spacing: 14) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("反馈历史")
                                            .font(.system(.headline, design: .rounded).weight(.bold))
                                            .foregroundStyle(TreeHoleTheme.ink)

                                        Text("首次打开或刚提交后，可以手动刷新一次从后端同步记录。")
                                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                                            .foregroundStyle(TreeHoleTheme.mutedInk)
                                            .lineSpacing(4)
                                    }

                                    Spacer()

                                    Button {
                                        refreshFeedbackHistory()
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "arrow.clockwise")
                                            Text(isRefreshing ? "刷新中" : "刷新")
                                        }
                                        .font(.system(.caption, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.ink)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 7)
                                        .background(Color.white.opacity(0.08), in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(isRefreshing)
                                }
                            }
                            .treeHoleCard()
                        }

                        VStack(alignment: .leading, spacing: 14) {
                            Text("举报类型")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(JidongFeedbackKind.allCases) { kind in
                                        Button {
                                            selectedKind = kind
                                        } label: {
                                            Text(kind.title)
                                                .font(.system(.headline, design: .rounded).weight(.bold))
                                                .padding(.horizontal, 16)
                                                .padding(.vertical, 12)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                        .fill(selectedKind == kind ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                                                )
                                                .foregroundStyle(selectedKind == kind ? .white : TreeHoleTheme.ink)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                        .treeHoleCard()

                        VStack(alignment: .leading, spacing: 14) {
                            Text("详细描述")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            JidongNativeMultilineField(
                                text: $detail,
                                placeholder: "请尽量描述发生了什么、涉及哪个页面或哪位用户…",
                                minHeight: 220,
                                borderColor: TreeHoleTheme.accent
                            )

                            Text("越具体越方便处理，比如出现时间、内容类型、具体感受或页面位置。")
                                .font(.system(.caption, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                        }
                        .treeHoleCard()

                        if recentSubmissions.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("最近记录")
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)

                                Text("还没有同步到最近反馈。提交后会先进入处理队列，再回流到这里。")
                                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                                    .lineSpacing(4)
                            }
                            .treeHoleCard()
                        } else {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("最近记录")
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)

                                VStack(spacing: 12) {
                                    ForEach(recentSubmissions) { submission in
                                        VStack(alignment: .leading, spacing: 10) {
                                            HStack(alignment: .top) {
                                                VStack(alignment: .leading, spacing: 4) {
                                                    Text(submission.kind.title)
                                                        .font(.system(.headline, design: .rounded).weight(.bold))
                                                        .foregroundStyle(TreeHoleTheme.ink)

                                                    HStack(spacing: 6) {
                                                        Text(submission.context.title)
                                                            .font(.system(.caption, design: .rounded).weight(.semibold))
                                                            .foregroundStyle(TreeHoleTheme.secondaryAccent)

                                                        feedbackStatusBadge(submission.status.title, compact: true)
                                                    }
                                                }

                                                Spacer()

                                                Text(submission.createdAt.formatted(date: .numeric, time: .shortened))
                                                    .font(.system(.caption2, design: .rounded).weight(.medium))
                                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                                            }

                                            Text(submission.detail)
                                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                                .lineLimit(2)

                                            if let reference = submission.referenceSummary, !reference.isEmpty {
                                                Text("关联对象：\(reference)")
                                                    .font(.system(.caption, design: .rounded).weight(.semibold))
                                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                                            }
                                        }
                                        .padding(14)
                                        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                    }
                                }
                            }
                            .treeHoleCard()
                        }

                        Spacer(minLength: 120)
                    }
                    .padding(20)
                }
                .refreshable {
                    await store.loadFeedbackSubmissions()
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    Button {
                        guard !isSubmitting else { return }
                        let kindSnapshot = selectedKind
                        let detailSnapshot = NSString(string: detail).copy() as? NSString ?? NSString(string: detail)
                        let detailValue = detailSnapshot as String
                        isSubmitting = true
                        Task {
                            let success = await onSubmit(kindSnapshot, detailValue)
                            isSubmitting = false
                            if success {
                                detail = ""
                                resultBanner = "已提交，系统会尽快处理这条反馈。"
                                dismissResultBannerAfterDelay()
                                if dismissOnSuccess {
                                    dismiss()
                                }
                            }
                        }
                    } label: {
                        Text(isSubmitting ? "提交中…" : submitTitle)
                            .font(.system(.title2, design: .rounded).weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .disabled(trimmedDetail.isEmpty || isSubmitting)

                    Text("提交后会进入处理队列，必要时会结合审核记录进行复核。")
                        .font(.system(.caption, design: .rounded).weight(.medium))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 18)
                .background(
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .overlay(Color.black.opacity(0.08))
                )
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    refreshFeedbackHistory()
                } label: {
                    if isRefreshing {
                        ProgressView()
                            .tint(TreeHoleTheme.ink)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 14, weight: .bold))
                    }
                }
                .foregroundStyle(TreeHoleTheme.ink)
                .disabled(isRefreshing)
            }
        }
        .task {
            await store.loadFeedbackSubmissions()
        }
        .onAppear {
            guard !hasRequestedInitialRefresh else { return }
            hasRequestedInitialRefresh = true
            Task {
                await store.loadFeedbackSubmissions()
            }
        }
        .overlay(alignment: .bottom) {
            if let resultBanner {
                Text(resultBanner)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.78), in: Capsule())
                    .padding(.bottom, 112)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    private func feedbackContextTag(_ text: String) -> some View {
        Text(text)
            .font(.system(.caption, design: .rounded).weight(.bold))
            .foregroundStyle(TreeHoleTheme.ink)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.08), in: Capsule())
    }

    private func feedbackStatusBadge(_ text: String, compact: Bool = false) -> some View {
        Text(text)
            .font(.system(compact ? .caption2 : .caption, design: .rounded).weight(.bold))
            .foregroundStyle(TreeHoleTheme.Status.warning)
            .padding(.horizontal, compact ? 8 : 10)
            .padding(.vertical, compact ? 5 : 6)
            .background(TreeHoleTheme.Status.warning.opacity(0.14), in: Capsule())
    }

    private func dismissResultBannerAfterDelay() {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.8))
            withAnimation(.easeOut(duration: 0.2)) {
                resultBanner = nil
            }
        }
    }

    private func refreshFeedbackHistory() {
        guard !isRefreshing else { return }
        isRefreshing = true
        Task {
            await store.loadFeedbackSubmissions()
            await MainActor.run {
                isRefreshing = false
                resultBanner = store.feedbackSubmissions.isEmpty ? "暂未同步到线上反馈记录。" : "已从后端刷新反馈记录。"
                dismissResultBannerAfterDelay()
            }
        }
    }
}

struct JidongTreeholeComposerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var store: AppStore

    let title: String
    let submitTitle: String
    let draftKey: String?
    let onSubmit: (String, String?) async -> Bool

    @State private var content = ""
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var selectedImagePreview: UIImage?
    @State private var selectedImageURL: String?
    @State private var isSubmitting = false
    @State private var errorText: String?

    init(
        title: String,
        submitTitle: String,
        draftKey: String? = nil,
        onSubmit: @escaping (String, String?) async -> Bool
    ) {
        self.title = title
        self.submitTitle = submitTitle
        self.draftKey = draftKey
        self.onSubmit = onSubmit
    }

    private var cleanContent: String {
        content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var contentCount: Int {
        cleanContent.count
    }

    private var footerHintText: String {
        if let errorText {
            return errorText
        }
        if draftKey != nil, !cleanContent.isEmpty {
            return "草稿已保存在本机。"
        }
        if selectedImageURL != nil {
            return "已附带 1 张图片，发布后会和内容一起展示。"
        }
        return "发布后会进入“我的悄悄话”，也能继续收到回应。"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                TreeHoleBackground()

                VStack(spacing: 0) {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 18) {
                            HStack {
                                JidongBackIconButton {
                                    dismiss()
                                }
                                Spacer()
                                Text(title)
                                    .font(.system(.title2, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)
                                Spacer()
                                Color.clear.frame(width: 34, height: 34)
                            }

                            HStack(spacing: 10) {
                                JidongComposerHintPill(icon: "eye.slash.fill", text: "匿名展示")
                                JidongComposerHintPill(icon: "bubble.left.and.text.bubble.right.fill", text: "可收到回应")
                                if draftKey != nil, !cleanContent.isEmpty {
                                    JidongComposerHintPill(icon: "square.and.arrow.down.fill", text: "草稿已保存")
                                }
                            }

                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("正文内容")
                                        .font(.system(.headline, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.ink)
                                    Spacer()
                                    Text("\(contentCount)/300")
                                        .font(.system(.caption, design: .rounded).weight(.bold))
                                        .foregroundStyle(contentCount > 280 ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk)
                                }

                                JidongMultilineField(text: $content, placeholder: "请输入内容…", minHeight: 240)

                                Text("建议直接说今天最想表达的一件事。")
                                    .font(.system(.caption, design: .rounded))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                            }
                            .treeHoleCard()

                            imageAttachmentCard
                            .padding(.bottom, 128)
                        }
                        .padding(22)
                    }

                    VStack(spacing: 10) {
                        Button {
                            guard !isSubmitting else { return }
                            guard validate() else { return }
                            isSubmitting = true
                            errorText = nil
                            Task {
                                let success = await onSubmit(cleanContent, selectedImageURL)
                                await MainActor.run {
                                    isSubmitting = false
                                    if success {
                                        dismiss()
                                    } else {
                                        errorText = "发布失败了，再试一次就行。"
                                    }
                                }
                            }
                        } label: {
                            Text(isSubmitting ? "发布中…" : submitTitle)
                                .font(.system(.title2, design: .rounded).weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                        .disabled(cleanContent.isEmpty || isSubmitting)

                        Text(footerHintText)
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(errorText == nil ? TreeHoleTheme.mutedInk : TreeHoleTheme.accent)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 12)
                    .padding(.bottom, 10)
                    .background(.ultraThinMaterial)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .task {
            restoreDraftIfNeeded()
            await store.refreshPhotoLibraryPermissionStatus()
        }
        .onChange(of: content) { _ in
            persistDraftIfNeeded()
        }
        .onChange(of: selectedPhotoItem) { newItem in
            guard let newItem else { return }
            Task {
                await store.refreshPhotoLibraryPermissionStatus()
                await loadSelectedImage(from: newItem)
            }
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            Task {
                await store.refreshPhotoLibraryPermissionStatus()
            }
        }
    }

    private func validate() -> Bool {
        if cleanContent.count < 6 {
            errorText = "至少写 6 个字，这样更容易被认真接住。"
            return false
        }

        if cleanContent.count > 300 {
            errorText = "内容先控制在 300 字以内。"
            return false
        }

        return true
    }

    private func restoreDraftIfNeeded() {
        guard let draftKey, cleanContent.isEmpty else { return }
        let storedDraft = UserDefaults.standard.string(forKey: draftKey) ?? ""
        if !storedDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            content = storedDraft
        }
    }

    private func persistDraftIfNeeded() {
        guard let draftKey else { return }
        if cleanContent.isEmpty {
            UserDefaults.standard.removeObject(forKey: draftKey)
        } else {
            UserDefaults.standard.set(content, forKey: draftKey)
        }
    }

    @ViewBuilder
    private var imageAttachmentCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("配图")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)
                Spacer()
                Text(store.photoLibraryPermissionState.title)
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(store.photoLibraryPermissionState == .denied ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk)
            }

            if let selectedImagePreview {
                Image(uiImage: selectedImagePreview)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 180)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white.opacity(0.06))
                    .frame(height: 136)
                    .overlay(
                        VStack(spacing: 10) {
                            Image(systemName: "photo.on.rectangle.angled")
                                .font(.system(size: 26, weight: .semibold))
                            Text("可选 1 张图片一起发布")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                        }
                        .foregroundStyle(TreeHoleTheme.ink)
                    )
            }

            HStack(spacing: 10) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label(selectedImageURL == nil ? "从相册选择" : "重新选择", systemImage: "photo.fill")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(TreeHoleTheme.secondaryAccent.opacity(0.18), in: Capsule())
                        .foregroundStyle(TreeHoleTheme.ink)
                }
                .buttonStyle(.plain)

                if selectedImageURL != nil {
                    Button("移除图片") {
                        selectedPhotoItem = nil
                        selectedImagePreview = nil
                        selectedImageURL = nil
                    }
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.white.opacity(0.08), in: Capsule())
                    .foregroundStyle(TreeHoleTheme.ink)
                    .buttonStyle(.plain)
                } else if store.photoLibraryPermissionState == .unknown {
                    Button("请求授权") {
                        Task {
                            _ = await store.requestPhotoLibraryPermission()
                        }
                    }
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.white.opacity(0.08), in: Capsule())
                    .foregroundStyle(TreeHoleTheme.ink)
                    .buttonStyle(.plain)
                }
            }

            Text(store.photoLibraryPermissionState.detail)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            if store.photoLibraryPermissionState == .denied {
                Button("打开系统设置重新开启相册") {
                    guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
                    openURL(settingsURL)
                }
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.accent)
                .buttonStyle(.plain)
            }
        }
        .treeHoleCard()
    }

    private func loadSelectedImage(from item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let jpegData = image.jpegData(compressionQuality: 0.88) else {
                throw NSError(domain: "TreeHoleComposerImage", code: -1, userInfo: [NSLocalizedDescriptionKey: "这张图片暂时无法处理。"])
            }

            let stagedURL = try stageComposerImage(data: jpegData, prefix: "treehole-post")
            await MainActor.run {
                selectedImagePreview = image
                selectedImageURL = stagedURL
            }
        } catch {
            await MainActor.run {
                errorText = error.localizedDescription
            }
        }
    }
}

private func stageComposerImage(data: Data, prefix: String) throws -> String {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("treehole-composer-media", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let fileURL = directory.appendingPathComponent("\(prefix)-\(UUID().uuidString).jpg")
    try data.write(to: fileURL, options: .atomic)
    return fileURL.absoluteString
}

private struct JidongComposerHintPill: View {
    let icon: String
    let text: String

    var body: some View {
        Label(text, systemImage: icon)
            .font(.system(.caption, design: .rounded).weight(.semibold))
            .foregroundStyle(TreeHoleTheme.ink)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.08), in: Capsule())
    }
}

struct JidongInputField: View {
    let systemImage: String?
    @Binding var text: String
    let placeholder: String
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        HStack(spacing: 12) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 18.7, weight: .semibold))
                    .foregroundStyle(TreeHoleTheme.ink)
            }

            TextField("", text: $text, prompt: Text(placeholder).foregroundColor(TreeHoleTheme.mutedInk))
                .textInputAutocapitalization(.never)
                .keyboardType(keyboardType)
                .foregroundStyle(TreeHoleTheme.ink)
                .font(.system(.title3, design: .rounded).weight(.semibold))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(TreeHoleTheme.cardStroke, lineWidth: 1)
        )
    }
}

struct JidongMultilineField: View {
    @Binding var text: String
    let placeholder: String
    let minHeight: CGFloat
    var borderColor: Color = TreeHoleTheme.cardStroke

    var body: some View {
        JidongNativeMultilineField(
            text: $text,
            placeholder: placeholder,
            minHeight: minHeight,
            borderColor: borderColor
        )
        .frame(minHeight: minHeight)
    }
}

struct JidongNativeMultilineField: UIViewRepresentable {
    @Binding var text: String
    let placeholder: String
    let minHeight: CGFloat
    var borderColor: Color = TreeHoleTheme.cardStroke

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text, placeholder: placeholder)
    }

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.delegate = context.coordinator
        textView.backgroundColor = UIColor(Color.white.opacity(0.06))
        textView.layer.cornerRadius = 22
        textView.layer.borderWidth = 1
        textView.layer.borderColor = UIColor(borderColor).cgColor
        textView.textContainerInset = UIEdgeInsets(top: 20, left: 16, bottom: 20, right: 16)
        textView.textColor = UIColor(TreeHoleTheme.ink)
        textView.tintColor = UIColor(TreeHoleTheme.accent)
        textView.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        textView.isScrollEnabled = true
        textView.autocorrectionType = .yes
        textView.autocapitalizationType = .sentences
        context.coordinator.apply(text: text, to: textView)
        return textView
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        uiView.layer.borderColor = UIColor(borderColor).cgColor
        context.coordinator.placeholder = placeholder
        context.coordinator.apply(text: text, to: uiView)
    }

    static func dismantleUIView(_ uiView: UITextView, coordinator: Coordinator) {
        uiView.delegate = nil
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        @Binding private var text: String
        var placeholder: String
        private var isApplyingProgrammaticUpdate = false

        init(text: Binding<String>, placeholder: String) {
            _text = text
            self.placeholder = placeholder
        }

        func textViewDidChange(_ textView: UITextView) {
            guard !isApplyingProgrammaticUpdate else { return }
            if textView.textColor == .placeholderText {
                text = ""
            } else {
                text = textView.text ?? ""
            }
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            if textView.textColor == .placeholderText {
                isApplyingProgrammaticUpdate = true
                textView.text = nil
                textView.textColor = UIColor(TreeHoleTheme.ink)
                isApplyingProgrammaticUpdate = false
            }
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            apply(text: text, to: textView)
        }

        func apply(text value: String, to textView: UITextView) {
            let currentText = textView.text ?? ""
            if value.isEmpty {
                guard currentText != placeholder || textView.textColor != .placeholderText else { return }
                isApplyingProgrammaticUpdate = true
                textView.text = placeholder
                textView.textColor = .placeholderText
                isApplyingProgrammaticUpdate = false
                return
            }

            guard currentText != value || textView.textColor == .placeholderText else { return }
            isApplyingProgrammaticUpdate = true
            textView.text = value
            textView.textColor = UIColor(TreeHoleTheme.ink)
            isApplyingProgrammaticUpdate = false
        }
    }
}

struct JidongGenderButton: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(.title2, design: .rounded).weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(selected ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                )
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }
}

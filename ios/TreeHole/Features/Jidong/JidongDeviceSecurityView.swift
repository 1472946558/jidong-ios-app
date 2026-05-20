import SwiftUI

struct JidongDeviceSecurityView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var isRefreshing = false
    @State private var lastRefreshedAt: Date?
    @State private var displayedCurrentSession: DeviceSessionRecord?
    @State private var revokingSessionID: UUID?
    @State private var forceOfflineReceipt: ForceOfflineReceipt?

    private var currentSession: DeviceSessionRecord? {
        store.deviceSessions.first(where: { $0.isCurrent })
    }

    private var otherSessions: [DeviceSessionRecord] {
        store.deviceSessions.filter { !$0.isCurrent }
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    headerCard
                    currentDeviceCard
                    recentDevicesCard
                    securityHintCard
                }
                .padding(18)
                .padding(.bottom, 32)
            }
            .refreshable {
                await refreshSecuritySnapshot()
            }
        }
        .navigationTitle("设备安全")
        .navigationBarTitleDisplayMode(.inline)
        .jidongSubpageBackButton()
        .onAppear {
            refreshDisplayedCurrentSession()
        }
        .task {
            await refreshSecuritySnapshot()
        }
        .onChange(of: store.deviceSessions) { _ in
            refreshDisplayedCurrentSession()
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            Task {
                await refreshSecuritySnapshot()
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("先把当前设备和最近登录记录说清楚，再给“强制下线”一个能演示的前台闭环。")
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text("当前版本先在本地维护会话列表：当前设备会持续刷新在线状态，其他设备可模拟为历史登录记录，用来演示安全页与强制下线流程。")
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(4)

            HStack(spacing: 10) {
                Label(isRefreshing ? "正在刷新设备记录…" : "设备记录已同步", systemImage: isRefreshing ? "arrow.clockwise.circle.fill" : "checkmark.seal.fill")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(isRefreshing ? TreeHoleTheme.accent : TreeHoleTheme.secondaryAccent)

                Spacer()

                if let lastRefreshedAt {
                    Text("最近刷新 \(lastRefreshedAt.formatted(date: .omitted, time: .shortened))")
                        .font(.system(.caption, design: .rounded).weight(.medium))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }
            }

            if let forceOfflineReceipt {
                receiptBanner(forceOfflineReceipt)
            }

            HStack(spacing: 12) {
                JidongOverviewTile(
                    title: "活跃设备",
                    value: "\(store.deviceSessions.count)",
                    detail: currentSession == nil ? "当前还没有记录到本机会话" : "已把本机和历史设备统一展示"
                )
                JidongOverviewTile(
                    title: "风险提醒",
                    value: "\(store.riskyDeviceSessionCount)",
                    detail: store.riskyDeviceSessionCount == 0 ? "当前没有异常登录提醒" : "建议先把异常设备强制下线"
                )
            }
        }
        .treeHoleCard()
    }

    private var currentDeviceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("当前设备")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            if let currentSession = currentSession ?? displayedCurrentSession {
                sessionRow(currentSession, actionTitle: "当前设备", actionTint: TreeHoleTheme.secondaryAccent, action: nil)

                VStack(spacing: 10) {
                    JidongStatusLine(
                        icon: "iphone",
                        title: "设备 ID",
                        detail: store.clientContext.deviceID ?? AppSession.deviceID
                    )
                    JidongStatusLine(
                        icon: "location.fill",
                        title: "最近定位",
                        detail: currentSession.locationLabel
                    )
                    JidongStatusLine(
                        icon: currentSession.notificationsEnabled ? "bell.badge.fill" : "bell.slash.fill",
                        title: "系统通知",
                        detail: currentSession.notificationsEnabled ? "当前设备通知已授权" : "当前设备通知尚未授权"
                    )
                }
            } else {
                Text(isRefreshing ? "正在同步本机会话记录…" : "当前还没有拿到本机会话记录。重新进入页面后会自动补齐。")
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            }
        }
        .treeHoleCard()
    }

    private var recentDevicesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("最近登录设备")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            if otherSessions.isEmpty {
                Text("当前没有其他设备记录。")
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            } else {
                VStack(spacing: 12) {
                    ForEach(otherSessions) { session in
                        sessionRow(
                            session,
                            actionTitle: revokingSessionID == session.id ? "处理中…" : "强制下线",
                            actionTint: TreeHoleTheme.accent,
                            isActionDisabled: revokingSessionID != nil
                        ) {
                            Task {
                                await revoke(session: session)
                            }
                        }
                    }
                }
            }
        }
        .treeHoleCard()
    }

    private var securityHintCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("当前演示口径")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            VStack(spacing: 10) {
                JidongGuideRow(icon: "shield.checkered", title: "当前设备会持续刷新", detail: "每次打开 App 或刷新通知权限后，当前设备会更新最近在线时间。")
                JidongGuideRow(icon: "desktopcomputer", title: "其他设备可被强制下线", detail: "下线后会从列表里移除，重新进入页面也会保持结果。")
                JidongGuideRow(icon: "exclamationmark.triangle.fill", title: "异常提醒先用前台标注", detail: "当前先把异地登录提示体现在 UI 上，后续再接真实设备接口和风控判断。")
            }
        }
        .treeHoleCard()
    }

    private func sessionRow(
        _ session: DeviceSessionRecord,
        actionTitle: String,
        actionTint: Color,
        isActionDisabled: Bool = false,
        action: (() -> Void)?
    ) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 54, height: 54)

                Image(systemName: session.isCurrent ? "iphone" : "desktopcomputer")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(actionTint)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(session.title)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text("\(session.locationLabel) · \(session.lastSeenAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)

                if let riskNote = session.riskNote {
                    Text(riskNote)
                        .font(.system(.caption2, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.accent)
                } else {
                    Text(session.notificationsEnabled ? "通知已授权" : "通知未授权")
                        .font(.system(.caption2, design: .rounded).weight(.semibold))
                        .foregroundStyle(TreeHoleTheme.secondaryAccent)
                }
            }

            Spacer()

            if let action {
                Button(action: action) {
                    HStack(spacing: 6) {
                        if revokingSessionID == session.id {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.white)
                        }

                        Text(actionTitle)
                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(actionTint.opacity(isActionDisabled ? 0.55 : 1), in: Capsule())
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .disabled(isActionDisabled)
            } else {
                Text(actionTitle)
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(actionTint.opacity(0.16), in: Capsule())
                    .foregroundStyle(actionTint)
            }
        }
        .padding(16)
        .background(TreeHoleTheme.panelStrong, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(TreeHoleTheme.outline, lineWidth: 1)
        )
    }

    private func receiptBanner(_ receipt: ForceOfflineReceipt) -> some View {
        HStack(spacing: 10) {
            Image(systemName: receipt.state.iconName)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(receipt.state.tint)

            Text(receipt.message)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(receipt.state.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(receipt.state.tint.opacity(0.28), lineWidth: 1)
        )
    }

    private func refreshSecuritySnapshot() async {
        await MainActor.run {
            isRefreshing = true
        }

        await store.handleAppDidBecomeActive()
        await store.refreshShell()

        await MainActor.run {
            lastRefreshedAt = .now
            isRefreshing = false
            refreshDisplayedCurrentSession()
        }
    }

    private func revoke(session: DeviceSessionRecord) async {
        guard revokingSessionID == nil else { return }

        await MainActor.run {
            revokingSessionID = session.id
            forceOfflineReceipt = ForceOfflineReceipt(
                state: .processing,
                message: "正在强制下线 \(session.title)，当前设备不会受影响。"
            )
        }

        await store.revokeDeviceSession(session.id)

        let revokeSucceeded = !store.deviceSessions.contains(where: { $0.id == session.id })

        await MainActor.run {
            revokingSessionID = nil
            forceOfflineReceipt = ForceOfflineReceipt(
                state: revokeSucceeded ? .success : .failure,
                message: revokeSucceeded
                    ? "\(session.title) 已强制下线，当前设备仍保持在线展示。"
                    : "\(session.title) 下线未完成，请稍后重试。"
            )
            refreshDisplayedCurrentSession()
        }
    }

    private func refreshDisplayedCurrentSession() {
        if let currentSession {
            displayedCurrentSession = currentSession
        }
    }
}

private struct ForceOfflineReceipt: Equatable {
    enum State: Equatable {
        case processing
        case success
        case failure

        var iconName: String {
            switch self {
            case .processing:
                return "arrow.triangle.2.circlepath.circle.fill"
            case .success:
                return "checkmark.circle.fill"
            case .failure:
                return "exclamationmark.triangle.fill"
            }
        }

        var tint: Color {
            switch self {
            case .processing:
                return TreeHoleTheme.accent
            case .success:
                return TreeHoleTheme.secondaryAccent
            case .failure:
                return Color(red: 0.86, green: 0.31, blue: 0.33)
            }
        }
    }

    let state: State
    let message: String
}

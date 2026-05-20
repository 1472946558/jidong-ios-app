import SwiftUI
import UIKit

struct JidongNotificationSettingsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    @State private var isRequestingPermission = false
    @State private var localBanner: String?

    private let hourOptions = Array(0 ... 23)

    private var preferences: NotificationPreferences {
        store.notificationPreferences
    }

    private var permissionSummary: String {
        switch store.notificationPermissionState {
        case .granted:
            return "系统通知已开启，应用内偏好会即时生效。"
        case .provisional:
            return "系统通知当前为静默授权，提醒会送达通知中心。"
        case .denied:
            return "系统通知已关闭，需要去系统设置重新开启。"
        case .unknown:
            return "还没有请求过系统通知授权。"
        }
    }

    private var quietHoursSummary: String {
        if !preferences.quietHoursEnabled {
            return "当前没有开启免打扰。"
        }
        return "每天 \(hourLabel(preferences.quietHoursStartHour)) - \(hourLabel(preferences.quietHoursEndHour)) 期间静默提醒。"
    }

    private var pushRegistrationIcon: String {
        switch store.pushRegistrationState {
        case .registered:
            return "dot.radiowaves.left.and.right"
        case .registering:
            return "antenna.radiowaves.left.and.right"
        case .idle, .failed:
            return "antenna.radiowaves.left.and.right.slash"
        }
    }

    private var lastUpdatedText: String {
        guard let updatedAt = preferences.updatedAt else { return "还没有调整过应用内提醒偏好" }
        return "最近保存于 \(updatedAt.formatted(date: .omitted, time: .shortened))"
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    headerCard
                    permissionCard
                    pushRegistrationCard
                    preferenceCard
                    quietHoursCard
                    syncHintCard
                }
                .padding(18)
                .padding(.bottom, 32)
            }

            if let localBanner {
                VStack {
                    Spacer()
                    Text(localBanner)
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(Color.black.opacity(0.82), in: Capsule())
                        .padding(.bottom, 24)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .task(id: localBanner) {
                            try? await Task.sleep(for: .seconds(1.4))
                            withAnimation(.easeOut(duration: 0.2)) {
                                self.localBanner = nil
                            }
                        }
                }
            }
        }
        .navigationTitle("通知设置")
        .navigationBarTitleDisplayMode(.inline)
        .jidongSubpageBackButton()
        .task {
            await store.handleAppDidBecomeActive()
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            Task {
                await store.handleAppDidBecomeActive()
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("把真正重要的提醒留下，把打扰感降下来。")
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text("这里分两层控制：系统通知授权决定能不能推送，应用内偏好决定哪些提醒值得打扰你。")
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(4)

            HStack(spacing: 12) {
                JidongOverviewTile(
                    title: "系统状态",
                    value: store.notificationPermissionState.title,
                    detail: permissionSummary
                )
                JidongOverviewTile(
                    title: "免打扰",
                    value: preferences.quietHoursEnabled ? "已开启" : "未开启",
                    detail: quietHoursSummary
                )
            }
        }
        .treeHoleCard()
    }

    private var permissionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("系统通知")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            JidongStatusLine(
                icon: store.notificationPermissionState == .granted ? "bell.badge.fill" : "bell.slash.fill",
                title: store.notificationPermissionState.title,
                detail: permissionSummary
            )

            HStack(spacing: 12) {
                Button {
                    guard !isRequestingPermission else { return }
                    isRequestingPermission = true
                    Task {
                        _ = await store.requestNotificationPermission()
                        store.completeNotificationOnboarding()
                        localBanner = store.notificationPermissionState == .granted || store.notificationPermissionState == .provisional
                            ? "系统通知状态已刷新"
                            : "系统通知仍未开启"
                        isRequestingPermission = false
                    }
                } label: {
                    Text(store.notificationPermissionState == .granted ? "刷新授权状态" : "请求系统授权")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(TreeHoleTheme.accent, in: Capsule())
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Button {
                    guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
                    openURL(settingsURL)
                } label: {
                    Text("打开系统设置")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.white.opacity(0.08), in: Capsule())
                        .foregroundStyle(TreeHoleTheme.ink)
                }
                .buttonStyle(.plain)
            }
        }
        .treeHoleCard()
    }

    private var preferenceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("应用内提醒")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            VStack(spacing: 12) {
                toggleRow(
                    title: "私信提醒",
                    detail: "联系人回复、已读同步和新的会话变化。",
                    binding: binding(for: \.privateMessagesEnabled)
                )
                toggleRow(
                    title: "互动提醒",
                    detail: "评论、点赞和新的悸动互动。",
                    binding: binding(for: \.interactionsEnabled)
                )
                toggleRow(
                    title: "求助回应",
                    detail: "公开求助收到新留言或状态变更时提醒。",
                    binding: binding(for: \.helpResponsesEnabled)
                )
                toggleRow(
                    title: "会员活动",
                    detail: "套餐到期提醒、恢复购买结果和权益通知。",
                    binding: binding(for: \.membershipOffersEnabled)
                )
            }
        }
        .treeHoleCard()
    }

    private var pushRegistrationCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("推送注册")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            JidongStatusLine(
                icon: pushRegistrationIcon,
                title: store.pushRegistrationState.title,
                detail: store.pushRegistrationState.detail
            )

            Text("只有系统授权和 APNs 注册都成功，设备才能进入正式推送链路。")
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(4)
        }
        .treeHoleCard()
    }

    private var quietHoursCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("免打扰")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            toggleRow(
                title: "夜间静默",
                detail: "开启后，应用内提醒会在指定时段统一静默。",
                binding: Binding(
                    get: { preferences.quietHoursEnabled },
                    set: {
                        store.setNotificationQuietHoursEnabled($0)
                        announceLocalSave()
                    }
                )
            )

            if preferences.quietHoursEnabled {
                HStack(spacing: 12) {
                    hourPickerCard(
                        title: "开始时间",
                        selection: Binding(
                            get: { preferences.quietHoursStartHour },
                            set: {
                                store.setNotificationQuietHours(startHour: $0)
                                announceLocalSave()
                            }
                        )
                    )
                    hourPickerCard(
                        title: "结束时间",
                        selection: Binding(
                            get: { preferences.quietHoursEndHour },
                            set: {
                                store.setNotificationQuietHours(endHour: $0)
                                announceLocalSave()
                            }
                        )
                    )
                }

                Text(quietHoursSummary)
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            }
        }
        .treeHoleCard()
    }

    private var syncHintCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("同步说明")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text("系统授权状态和 APNs token 会回写到客户端上下文；应用内提醒偏好当前仍先保存在本机，后续再接正式通知偏好接口。")
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(4)

            Text(lastUpdatedText)
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)
        }
        .treeHoleCard()
    }

    private func binding(for keyPath: WritableKeyPath<NotificationPreferences, Bool>) -> Binding<Bool> {
        Binding(
            get: { store.notificationPreferences[keyPath: keyPath] },
            set: {
                store.setNotificationPreference(keyPath, enabled: $0)
                announceLocalSave()
            }
        )
    }

    private func toggleRow(title: String, detail: String, binding: Binding<Bool>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(.body, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)

                    Text(detail)
                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                        .lineSpacing(3)
                }

                Spacer()

                Toggle("", isOn: binding)
                    .labelsHidden()
                    .tint(TreeHoleTheme.accent)
            }
            .padding(16)
            .background(TreeHoleTheme.panelStrong, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(TreeHoleTheme.outline, lineWidth: 1)
            )
        }
    }

    private func hourPickerCard(title: String, selection: Binding<Int>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            Picker(title, selection: selection) {
                ForEach(hourOptions, id: \.self) { hour in
                    Text(hourLabel(hour)).tag(hour)
                }
            }
            .pickerStyle(.menu)
            .tint(TreeHoleTheme.ink)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TreeHoleTheme.panelStrong, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(TreeHoleTheme.outline, lineWidth: 1)
        )
    }

    private func hourLabel(_ hour: Int) -> String {
        String(format: "%02d:00", hour)
    }

    private func announceLocalSave() {
        localBanner = "提醒偏好已保存"
    }
}

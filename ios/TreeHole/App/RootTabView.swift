import SwiftUI

private enum AppTab: Hashable {
    case treehole
    case members
    case phrases
    case help
    case me

    var title: String {
        switch self {
        case .treehole:
            return "悸动"
        case .members:
            return "会员"
        case .phrases:
            return "快捷语"
        case .help:
            return "求助"
        case .me:
            return "我的"
        }
    }

    var icon: String {
        switch self {
        case .treehole:
            return "ellipsis.bubble.fill"
        case .members:
            return "person.2.fill"
        case .phrases:
            return "rectangle.and.text.magnifyingglass"
        case .help:
            return "questionmark.circle.fill"
        case .me:
            return "person.crop.circle.fill"
        }
    }
}

struct RootTabView: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("jidong.membership.tier") private var membershipRaw = JidongMembershipTier.free.rawValue
    @StateObject private var store = AppStore()
    @StateObject private var router = AppRouter()
    @State private var selectedTab: AppTab = .treehole
    @State private var membershipBanner: String?

    var body: some View {
        Group {
            switch router.route {
            case .loggedOut:
                loggedOutView
                    .transition(.opacity)
            case .profileIncomplete:
                JidongOnboardingFlowView(step: .profile)
                    .environmentObject(store)
                    .transition(.opacity)
            case let .permissionsEducating(step):
                JidongOnboardingFlowView(step: step)
                    .environmentObject(store)
                    .transition(.opacity)
            case .ready:
                readyView
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: TreeHoleTheme.Motion.quick), value: router.route)
        .fullScreenCover(isPresented: $store.membershipPaywallPresented) {
            JidongMembershipPaywallView(
                currentTier: store.currentMembershipTier,
                onPurchase: { tier in
                    Task {
                        if let resolvedTier = await store.purchaseMembership(tier) {
                            membershipRaw = resolvedTier.rawValue
                            membershipBanner = "已开通 \(resolvedTier.title)，权益已经解锁。"
                        } else {
                            membershipBanner = "会员开通失败，请稍后再试。"
                        }
                    }
                },
                onRestore: {
                    Task {
                        if let tier = await store.restoreMembership() {
                            membershipRaw = tier.rawValue
                            membershipBanner = "已恢复 \(tier.title) 权益。"
                        } else {
                            membershipBanner = "暂无可恢复购买记录。"
                        }
                    }
                }
            )
            .environmentObject(store)
        }
        .environmentObject(store)
        .overlay(alignment: .bottom) {
            if let membershipBanner {
                Text(membershipBanner)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(TreeHoleTheme.sand.opacity(0.92), in: Capsule())
                    .padding(.bottom, 108)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task(id: membershipBanner) {
                        try? await Task.sleep(for: .seconds(1.8))
                        withAnimation(.easeOut(duration: 0.2)) {
                            self.membershipBanner = nil
                        }
                }
            }
        }
        .dynamicTypeSize(.small)
        .task {
            await store.loadIfNeeded()
            router.sync(with: store)
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            Task {
                await store.handleAppDidBecomeActive()
                await store.refreshShell()
                router.sync(with: store)
            }
        }
        .onChange(of: store.needsAuth) { _ in
            router.sync(with: store)
        }
        .onChange(of: store.activeOnboardingStep?.id) { _ in
            router.sync(with: store)
        }
    }

    private var loggedOutView: some View {
        GuestLoginSheet(
            hint: store.authHint,
            onRequestCode: { phone in
                await store.requestCode(phone: phone)
            },
            onSubmitCodeLogin: { phone, code in
                await store.login(phone: phone, code: code)
            },
            onSubmitPasswordLogin: { identifier, password in
                await store.passwordLogin(identifier: identifier, password: password)
            },
            onSubmitRegister: { phone, code, username, email, password, displayName in
                await store.register(
                    phone: phone,
                    code: code,
                    username: username,
                    email: email,
                    password: password,
                    displayName: displayName
                )
            },
            onSubmitResetPassword: { phone, code, newPassword in
                await store.resetPassword(phone: phone, code: code, newPassword: newPassword)
            },
            onEnterDemo: {
                await store.enterDemoMode()
            }
        )
    }

    private var readyView: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                JidongTreeholeHomeView()
                    .environmentObject(store)
            }
            .tabItem {
                Label(AppTab.treehole.title, systemImage: AppTab.treehole.icon)
            }
            .tag(AppTab.treehole)

            NavigationStack {
                JidongMembershipHubView()
                    .environmentObject(store)
            }
            .tabItem {
                Label(AppTab.members.title, systemImage: AppTab.members.icon)
            }
            .badge(store.unreadContactCount)
            .tag(AppTab.members)

            NavigationStack {
                JidongPhraseBookView()
            }
            .tabItem {
                Label(AppTab.phrases.title, systemImage: AppTab.phrases.icon)
            }
            .tag(AppTab.phrases)

            NavigationStack {
                JidongHelpCenterView()
                    .environmentObject(store)
            }
            .tabItem {
                Label(AppTab.help.title, systemImage: AppTab.help.icon)
            }
            .tag(AppTab.help)

            NavigationStack {
                JidongMeView()
                    .environmentObject(store)
            }
            .tabItem {
                Label(AppTab.me.title, systemImage: AppTab.me.icon)
            }
            .tag(AppTab.me)
        }
        .tint(TreeHoleTheme.accent)
        .toolbarBackground(TreeHoleTheme.TabBar.background, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}

#Preview {
    RootTabView()
}

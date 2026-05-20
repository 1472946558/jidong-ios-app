import SwiftUI
import UIKit

final class TreeHoleAppDelegate: NSObject, UIApplicationDelegate {
    override init() {
        super.init()
        configureGlobalAppearance()
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02x", $0) }.joined()
        NotificationCenter.default.post(
            name: .treeHoleDidRegisterRemoteNotifications,
            object: nil,
            userInfo: ["deviceToken": token]
        )
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        NotificationCenter.default.post(
            name: .treeHoleDidFailToRegisterRemoteNotifications,
            object: nil,
            userInfo: ["errorDescription": error.localizedDescription]
        )
    }

    private func configureGlobalAppearance() {
        let selectedTint = TreeHoleTheme.UIKitPalette.brandPrimary
        let elevatedTint = TreeHoleTheme.UIKitPalette.surfaceElevated
        let borderTint = TreeHoleTheme.UIKitPalette.borderDefault
        let normalTextColor = TreeHoleTheme.UIKitPalette.textSecondary
        let selectedTextColor = TreeHoleTheme.UIKitPalette.textPrimary

        let appearance = UISegmentedControl.appearance()
        appearance.selectedSegmentTintColor = selectedTint
        appearance.backgroundColor = elevatedTint
        appearance.setTitleTextAttributes([.foregroundColor: normalTextColor], for: .normal)
        appearance.setTitleTextAttributes([.foregroundColor: selectedTextColor], for: .selected)

        let tabBarAppearance = UITabBarAppearance()
        tabBarAppearance.configureWithTransparentBackground()
        tabBarAppearance.backgroundColor = TreeHoleTheme.UIKitPalette.backgroundBase.withAlphaComponent(0.88)
        tabBarAppearance.shadowColor = borderTint

        let itemAppearance = tabBarAppearance.stackedLayoutAppearance
        itemAppearance.normal.iconColor = TreeHoleTheme.UIKitPalette.textTertiary
        itemAppearance.normal.titleTextAttributes = [.foregroundColor: TreeHoleTheme.UIKitPalette.textTertiary]
        itemAppearance.selected.iconColor = selectedTint
        itemAppearance.selected.titleTextAttributes = [.foregroundColor: selectedTint]

        let tabBar = UITabBar.appearance()
        tabBar.standardAppearance = tabBarAppearance
        tabBar.scrollEdgeAppearance = tabBarAppearance
        tabBar.unselectedItemTintColor = TreeHoleTheme.UIKitPalette.textTertiary
    }
}

extension Notification.Name {
    static let treeHoleDidRegisterRemoteNotifications = Notification.Name("treehole.didRegisterRemoteNotifications")
    static let treeHoleDidFailToRegisterRemoteNotifications = Notification.Name("treehole.didFailToRegisterRemoteNotifications")
}

@main
struct TreeHoleApp: App {
    @UIApplicationDelegateAdaptor(TreeHoleAppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            RootTabView()
        }
    }
}

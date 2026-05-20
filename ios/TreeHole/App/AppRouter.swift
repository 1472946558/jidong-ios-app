import Combine
import Foundation

@MainActor
final class AppRouter: ObservableObject {
    enum Route: Equatable {
        case loggedOut
        case profileIncomplete
        case permissionsEducating(AppStore.OnboardingStep)
        case ready
    }

    @Published private(set) var route: Route = .loggedOut

    func sync(with store: AppStore) {
        if store.needsAuth {
            route = .loggedOut
            return
        }

        switch store.activeOnboardingStep {
        case .profile?:
            route = .profileIncomplete
        case let step?:
            route = .permissionsEducating(step)
        case nil:
            route = .ready
        }
    }

    func presentPermissionEducation(for step: AppStore.OnboardingStep) {
        guard step != .profile else {
            route = .profileIncomplete
            return
        }
        route = .permissionsEducating(step)
    }
}

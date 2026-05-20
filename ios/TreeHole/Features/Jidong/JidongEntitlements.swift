import Foundation

enum JidongUsageFeature: String {
    case privateMessage
    case receiveOne
    case helpPublish

    var freeDailyLimit: Int {
        switch self {
        case .privateMessage:
            return 3
        case .receiveOne:
            return 1
        case .helpPublish:
            return 1
        }
    }

    var blockMessage: String {
        switch self {
        case .privateMessage:
            return "今日免费私信次数已用完，开通会员后可无限畅聊。"
        case .receiveOne:
            return "今日免费收一条次数已用完，开通会员后可无限领取。"
        case .helpPublish:
            return "今日免费求助发布次数已用完，开通会员后可无限发布。"
        }
    }

    var freeHint: String {
        switch self {
        case .privateMessage:
            return "免费用户每日可发 3 条私信"
        case .receiveOne:
            return "免费用户每日可收 1 条"
        case .helpPublish:
            return "免费用户每日可发布 1 条求助"
        }
    }
}

enum JidongEntitlements {
    private static let defaults = UserDefaults.standard
    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static func remainingCount(for feature: JidongUsageFeature, tier: JidongMembershipTier) -> Int? {
        guard tier == .free else { return nil }
        let used = defaults.integer(forKey: storageKey(for: feature))
        return max(feature.freeDailyLimit - used, 0)
    }

    static func canUse(_ feature: JidongUsageFeature, tier: JidongMembershipTier) -> Bool {
        guard tier == .free else { return true }
        return (remainingCount(for: feature, tier: tier) ?? 0) > 0
    }

    @discardableResult
    static func consume(_ feature: JidongUsageFeature, tier: JidongMembershipTier) -> Bool {
        guard canUse(feature, tier: tier) else { return false }
        guard tier == .free else { return true }
        let key = storageKey(for: feature)
        defaults.set(defaults.integer(forKey: key) + 1, forKey: key)
        return true
    }

    static func blockMessage(for feature: JidongUsageFeature, tier: JidongMembershipTier) -> String? {
        canUse(feature, tier: tier) ? nil : feature.blockMessage
    }

    static func cloneRequiresMembership(_ tier: JidongMembershipTier) -> Bool {
        tier == .free
    }

    static func cloneBlockMessage(for tier: JidongMembershipTier) -> String? {
        cloneRequiresMembership(tier) ? "分身是更私密的会员空间，开通会员后即可使用。" : nil
    }

    private static func storageKey(for feature: JidongUsageFeature) -> String {
        "jidong.usage.\(feature.rawValue).\(formatter.string(from: .now))"
    }
}

import SwiftUI
import UIKit

enum JidongMembershipTier: String, CaseIterable, Identifiable, Codable {
    case free
    case monthly
    case lifetime

    var id: String { rawValue }

    var title: String {
        switch self {
        case .free:
            return "未开通"
        case .monthly:
            return "月 VIP"
        case .lifetime:
            return "终身 VIP"
        }
    }

    var badgeText: String? {
        switch self {
        case .free:
            return nil
        case .monthly:
            return "VIP"
        case .lifetime:
            return "SUPER"
        }
    }

    var unlockedTabs: Set<JidongMemberChannel> {
        switch self {
        case .free:
            return [.online]
        case .monthly:
            return [.online, .nearby, .recommended]
        case .lifetime:
            return Set(JidongMemberChannel.allCases)
        }
    }

    var displayPrice: String {
        switch self {
        case .free:
            return "0.00"
        case .monthly:
            return "28.00"
        case .lifetime:
            return "148.00"
        }
    }

    var capabilityLines: [String] {
        switch self {
        case .free:
            return ["基础在线列表", "有限私信", "有限收一条"]
        case .monthly:
            return ["无限制私信", "无限制收一条", "无限制求助", "更多推荐", "分身无限玩", "VIP30 日有效"]
        case .lifetime:
            return ["无限制私信", "无限制收一条", "无限制求助", "超级推荐", "分身无限玩", "VIP36500 日有效"]
        }
    }
}

enum JidongMemberChannel: String, CaseIterable, Identifiable {
    case online
    case nearby
    case recommended
    case superRecommended

    var id: String { rawValue }

    var serverValue: String {
        switch self {
        case .online:
            return "online"
        case .nearby:
            return "nearby"
        case .recommended:
            return "recommended"
        case .superRecommended:
            return "super_recommended"
        }
    }

    var title: String {
        switch self {
        case .online:
            return "在线"
        case .nearby:
            return "附近"
        case .recommended:
            return "推荐"
        case .superRecommended:
            return "超级推荐"
        }
    }

    init?(serverValue: String) {
        switch serverValue {
        case "online":
            self = .online
        case "nearby":
            self = .nearby
        case "recommended":
            self = .recommended
        case "super_recommended", "superRecommended":
            self = .superRecommended
        default:
            return nil
        }
    }
}

enum JidongPhraseSection: String, CaseIterable, Identifiable {
    case opening
    case share
    case comfort
    case ending

    var id: String { rawValue }

    var title: String {
        switch self {
        case .opening:
            return "开场语"
        case .share:
            return "分享语"
        case .comfort:
            return "安慰语"
        case .ending:
            return "结束语"
        }
    }

    var items: [String] {
        switch self {
        case .opening:
            return [
                "嗨，我想找个地方说说心里话…",
                "不知道为什么，今天特别想找人聊聊",
                "有些事憋在心里好久了，想在悸动里倾诉一下",
                "你好，能听听我的故事吗？"
            ]
        case .share:
            return [
                "最近发生了一些事，有点复杂，想从最简单的开场开始慢慢讲",
                "今天脑子里一直在想这件事，不说出来有点难受",
                "我其实不太擅长表达，但还是想认真把它说出来",
                "如果你愿意听，我想从今天最触动我的一刻开始讲"
            ]
        case .comfort:
            return [
                "你已经很努力了，这种累不是你的错。",
                "先别急着责怪自己，能说出来已经很勇敢。",
                "如果今天只想被安静地陪一会儿，也很好。",
                "这件事听起来真的不容易，我在认真看。"
            ]
        case .ending:
            return [
                "谢谢你愿意听我说这些。",
                "今天先说到这里，已经比刚才轻松一点了。",
                "和你聊完之后，心里没那么堵了。",
                "先休息一下，改天如果你愿意我们再接着聊。"
            ]
        }
    }
}

enum JidongHelpCategory: String, CaseIterable, Identifiable {
    case all
    case personal
    case work
    case campus
    case publicAffairs

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:
            return "全部"
        case .personal:
            return "个人生活"
        case .work:
            return "职场办公"
        case .campus:
            return "校园学习"
        case .publicAffairs:
            return "社会公共"
        }
    }

    var publishTitle: String {
        self == .all ? "个人生活" : title
    }

    var mappedEmotion: EmotionTag {
        switch self {
        case .all, .personal:
            return .healing
        case .work:
            return .confession
        case .campus:
            return .heartbeat
        case .publicAffairs:
            return .weekend
        }
    }

    static func resolve(from post: Post) -> JidongHelpCategory {
        if let helpCategory = post.helpCategory, let category = JidongHelpCategory(rawValue: helpCategory) {
            return category
        }

        switch post.emotion {
        case .healing:
            return .personal
        case .confession:
            return .work
        case .heartbeat:
            return .campus
        case .weekend:
            return .publicAffairs
        case .missing, .sunlight:
            return .personal
        }
    }
}

enum JidongFeedbackKind: String, CaseIterable, Identifiable, Codable {
    case adult
    case violence
    case fraud
    case suggestion

    var id: String { rawValue }

    var title: String {
        switch self {
        case .adult:
            return "色情/暴露"
        case .violence:
            return "暴力/血腥"
        case .fraud:
            return "欺诈/诈骗"
        case .suggestion:
            return "建议/意见"
        }
    }
}

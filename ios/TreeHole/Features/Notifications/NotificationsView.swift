import SwiftUI

struct NotificationsView: View {
    private enum InteractionFilter: String, CaseIterable, Identifiable {
        case all
        case unread
        case chat
        case activity
        case system

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all:
                return "全部"
            case .unread:
                return "未读"
            case .chat:
                return "聊天"
            case .activity:
                return "动态"
            case .system:
                return "提醒"
            }
        }
    }

    @EnvironmentObject private var store: AppStore

    let activities: [InteractionMessage]

    @State private var selectedFilter: InteractionFilter = .all

    private var sortedItems: [InteractionMessage] {
        activities.sorted { lhs, rhs in
            if lhs.isUnread != rhs.isUnread {
                return lhs.isUnread && !rhs.isUnread
            }
            return lhs.createdAt > rhs.createdAt
        }
    }

    private var filteredItems: [InteractionMessage] {
        sortedItems.filter { item in
            switch selectedFilter {
            case .all:
                return true
            case .unread:
                return item.isUnread
            case .chat:
                return item.kind == .chat || item.kind == .match || item.kind == .follow
            case .activity:
                return item.kind == .like || item.kind == .comment
            case .system:
                return item.kind == .system
            }
        }
    }

    private var unreadItems: [InteractionMessage] {
        filteredItems.filter(\.isUnread)
    }

    private var readItems: [InteractionMessage] {
        filteredItems.filter { !$0.isUnread }
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    headerCard

                    if filteredItems.isEmpty {
                        emptyState
                    } else {
                        if !unreadItems.isEmpty {
                            messageSection(title: "新的消息", items: unreadItems)
                        }

                        if !readItems.isEmpty {
                            messageSection(title: unreadItems.isEmpty ? "最近消息" : "更早之前", items: readItems)
                        }
                    }
                }
                .padding(16)
                .padding(.bottom, 30)
            }
            .refreshable {
                await store.refresh()
            }
        }
        .navigationTitle("互动消息")
        .navigationBarTitleDisplayMode(.inline)
        .jidongSubpageBackButton()
    }

    private func messageSection(title: String, items: [InteractionMessage]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .padding(.leading, 4)

            ForEach(items) { item in
                row(for: item)
            }
        }
    }

    @ViewBuilder
    private func row(for item: InteractionMessage) -> some View {
        if let contact = conversationContact(for: item) {
            NavigationLink {
                ConversationView(contact: contact)
                    .environmentObject(store)
            } label: {
                notificationCard(item, accessory: accessoryTitle(for: item))
            }
            .buttonStyle(.plain)
            .simultaneousGesture(TapGesture().onEnded {
                Task {
                    await store.markInteractionRead(item.id)
                }
            })
        } else if let post = relatedPost(for: item) {
            NavigationLink {
                PostDetailView(post: post)
                    .environmentObject(store)
            } label: {
                notificationCard(item, accessory: accessoryTitle(for: item))
            }
            .buttonStyle(.plain)
            .simultaneousGesture(TapGesture().onEnded {
                Task {
                    await store.markInteractionRead(item.id)
                }
            })
        } else {
            Button {
                Task {
                    await store.markInteractionRead(item.id)
                }
            } label: {
                notificationCard(item, accessory: item.isUnread ? "知道了" : nil)
            }
            .buttonStyle(.plain)
        }
    }

    private func notificationCard(_ item: InteractionMessage, accessory: String?) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: item.kind.icon)
                .font(.headline)
                .foregroundStyle(item.kind.tint)
                .frame(width: 44, height: 44)
                .background(item.kind.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 15, style: .continuous))

            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(item.title)
                        .font(.system(.headline, design: .rounded).weight(.semibold))
                        .foregroundStyle(TreeHoleTheme.ink)
                    if item.isUnread {
                        Circle()
                            .fill(item.kind.tint)
                            .frame(width: 8, height: 8)
                    }
                    Spacer(minLength: 0)
                    if let accessory {
                        Text(accessory)
                            .font(.system(.caption, design: .rounded).weight(.bold))
                            .foregroundStyle(item.kind.tint)
                    }
                }

                Text(item.detail)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.ink.opacity(0.88))

                RelativeTimeText(date: item.createdAt)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            }

            if accessory != nil {
                Image(systemName: "chevron.right")
                    .font(.system(size: 10.2, weight: .semibold))
                    .foregroundStyle(TreeHoleTheme.mutedInk.opacity(0.7))
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .treeHoleCard()
    }

    private func conversationContact(for item: InteractionMessage) -> ContactSummary? {
        guard let relatedUserID = item.relatedUserID else { return nil }
        guard item.kind == .chat || item.kind == .match else { return nil }
        return store.contact(for: relatedUserID)
    }

    private func relatedPost(for item: InteractionMessage) -> Post? {
        guard let relatedPostID = item.relatedPostID else { return nil }
        return store.post(for: relatedPostID)
    }

    private func accessoryTitle(for item: InteractionMessage) -> String? {
        switch item.kind {
        case .chat, .match, .follow:
            return "去聊天"
        case .comment:
            return "去回复"
        case .like:
            return "看动态"
        case .system:
            return item.isUnread ? "知道了" : nil
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("每一次认真回应，都值得被看见。")
                        .font(.system(.title3, design: .serif).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)
                    Text("这里收别人给你的评论、消息和联系人提醒。")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }
                Spacer()
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(InteractionFilter.allCases) { filter in
                        Button {
                            selectedFilter = filter
                        } label: {
                            Text(filter.title)
                                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                .foregroundStyle(selectedFilter == filter ? .white : TreeHoleTheme.mutedInk)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(
                                    Capsule()
                                        .fill(selectedFilter == filter ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .treeHoleCard()
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 23.8, weight: .semibold))
                .foregroundStyle(TreeHoleTheme.mutedInk.opacity(0.85))

            Text(emptyTitle)
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text("消息会随着评论、聊天、关注和系统提醒真实进入这里。")
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .treeHoleCard()
    }

    private var emptyTitle: String {
        switch selectedFilter {
        case .all:
            return "暂时还没有互动消息"
        case .unread:
            return "未读消息已经看完了"
        case .chat:
            return "还没有新的聊天提醒"
        case .activity:
            return "还没有新的动态互动"
        case .system:
            return "暂时还没有系统提醒"
        }
    }
}

#Preview {
    NavigationStack {
        NotificationsView(activities: MockSeed.interactions)
    }
}

import SwiftUI

struct ContactsView: View {
    private enum ContactFilter: String, CaseIterable, Identifiable {
        case all
        case unread
        case nearby

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all:
                return "全部"
            case .unread:
                return "未读"
            case .nearby:
                return "同城"
            }
        }
    }

    @EnvironmentObject private var store: AppStore

    let contacts: [ContactSummary]

    @State private var searchText = ""
    @State private var selectedFilter: ContactFilter = .all

    private var filteredContacts: [ContactSummary] {
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let visibleContacts = store.visibleContacts(from: contacts)

        return visibleContacts.filter { rawContact in
            let contact = store.effectiveContactSummary(for: rawContact)
            let latestMessagePreview = conversationPreview(for: contact.user.id, fallback: contact.latestNote)
            let matchesFilter: Bool
            switch selectedFilter {
            case .all:
                matchesFilter = true
            case .unread:
                matchesFilter = contact.unreadMessageCount > 0
            case .nearby:
                matchesFilter = contact.user.city == store.currentUser.city
            }

            let matchesKeyword =
                keyword.isEmpty ||
                store.contactDisplayName(contact).localizedCaseInsensitiveContains(keyword) ||
                contact.user.displayName.localizedCaseInsensitiveContains(keyword) ||
                contact.user.city.localizedCaseInsensitiveContains(keyword) ||
                contact.sharedTopic.localizedCaseInsensitiveContains(keyword) ||
                latestMessagePreview.localizedCaseInsensitiveContains(keyword)

            return matchesFilter && matchesKeyword
        }
        .sorted { lhs, rhs in
            let left = store.effectiveContactSummary(for: lhs)
            let right = store.effectiveContactSummary(for: rhs)

            if left.unreadMessageCount != right.unreadMessageCount {
                return left.unreadMessageCount > right.unreadMessageCount
            }

            let leftDate = store.latestConversationMessage(for: lhs.user.id)?.createdAt
            let rightDate = store.latestConversationMessage(for: rhs.user.id)?.createdAt
            if leftDate != rightDate {
                return (leftDate ?? .distantPast) > (rightDate ?? .distantPast)
            }
            return lhs.matchedAtLabel > rhs.matchedAtLabel
        }
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    headerCard

                    if filteredContacts.isEmpty {
                        emptyState
                    } else {
                        ForEach(filteredContacts) { contact in
                            NavigationLink {
                                ConversationView(contact: contact)
                                    .environmentObject(store)
                            } label: {
                                contactCard(contact)
                            }
                            .buttonStyle(.plain)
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
        .navigationTitle("联系人")
        .navigationBarTitleDisplayMode(.inline)
        .jidongSubpageBackButton()
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text("互相关注以后，你们会出现在这里。")
                    .font(.system(.title3, design: .serif).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)
                Text("联系人更适合慢一点继续聊，也方便你筛出真正聊得来的人。")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            }

            HStack(spacing: 10) {
                statPill(value: "\(store.visibleContacts(from: contacts).count)", title: "联系人")
                statPill(value: "\(store.visibleContacts(from: contacts).filter { $0.unreadMessageCount > 0 }.count)", title: "有未读")
                statPill(value: store.currentUser.city.isEmpty ? "同城" : store.currentUser.city, title: "当前城市")
            }

            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                    TextField("搜索联系人、城市或最近话题", text: $searchText)
                        .textInputAutocapitalization(.never)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(ContactFilter.allCases) { filter in
                        Button {
                            selectedFilter = filter
                        } label: {
                        Text(filter.title)
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(selectedFilter == filter ? .white : TreeHoleTheme.ink)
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

    private func statPill(value: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)
            Text(title)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.86), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func contactCard(_ contact: ContactSummary) -> some View {
        let effectiveContact = store.effectiveContactSummary(for: contact)
        let displayName = store.contactDisplayName(effectiveContact)
        let syncedReadCount = store.conversation(for: contact.user.id)?.newlyReadCount ?? 0
        let latestMessage = store.latestConversationMessage(for: contact.user.id)
        let unreadCount = effectiveContact.unreadMessageCount
        let previewText = conversationPreview(for: contact.user.id, fallback: effectiveContact.latestNote)

        return HStack(alignment: .top, spacing: 14) {
            AvatarBadgeView(
                avatarSymbol: effectiveContact.user.avatarSymbol,
                avatarURL: effectiveContact.user.avatarURL,
                size: 48,
                cornerRadius: 16
            )

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(displayName)
                            .font(.system(.headline, design: .rounded).weight(.semibold))
                            .foregroundStyle(TreeHoleTheme.ink)
                        if displayName != effectiveContact.user.displayName {
                            Text(effectiveContact.user.displayName)
                                .font(.system(.caption, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                        }
                    }
                    Spacer()
                    if unreadCount > 0 {
                        Text("\(unreadCount)")
                            .font(.system(.caption2, design: .rounded).weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(TreeHoleTheme.accent, in: Capsule())
                            .foregroundStyle(.white)
                    }
                    if let latestMessage {
                        RelativeTimeText(date: latestMessage.createdAt)
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                    } else {
                        Text(effectiveContact.matchedAtLabel)
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                    }
                }

                Text(effectiveContact.user.identityLine.isEmpty ? "\(effectiveContact.user.city) · \(effectiveContact.sharedTopic)" : "\(effectiveContact.user.identityLine) · \(effectiveContact.sharedTopic)")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)

                Text(effectiveContact.user.tagline)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(TreeHoleTheme.ink.opacity(0.88))

                if !effectiveContact.user.profileTags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(effectiveContact.user.profileTags.prefix(3), id: \.self) { tag in
                                Text(tag)
                                    .font(.system(.caption2, design: .rounded).weight(.semibold))
                                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: Capsule())
                            }
                        }
                    }
                }

                Text(previewText)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(latestMessage?.localState == .failed ? TreeHoleTheme.accent : TreeHoleTheme.mutedInk)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    if unreadCount > 0 {
                        contactStatePill(
                            text: "待查看 \(unreadCount) 条",
                            tint: TreeHoleTheme.accent,
                            fill: TreeHoleTheme.accent.opacity(0.14)
                        )
                    } else if latestMessage?.localState == .failed {
                        contactStatePill(
                            text: "有 1 条发送失败",
                            tint: TreeHoleTheme.accent,
                            fill: TreeHoleTheme.accent.opacity(0.12)
                        )
                    } else if let latestMessage, latestMessage.isMine {
                        contactStatePill(
                            text: latestMessage.readAt == nil ? "刚发出，等待对方查看" : "对方刚读过",
                            tint: latestMessage.readAt == nil ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent,
                            fill: (latestMessage.readAt == nil ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent).opacity(0.12)
                        )
                    } else if syncedReadCount > 0 {
                        contactStatePill(
                            text: "刚同步已读 \(syncedReadCount) 条",
                            tint: TreeHoleTheme.secondaryAccent,
                            fill: TreeHoleTheme.secondaryAccent.opacity(0.12)
                        )
                    } else {
                        contactStatePill(
                            text: "当前没有未读",
                            tint: TreeHoleTheme.mutedInk,
                            fill: Color.white.opacity(0.08)
                        )
                    }

                    Spacer(minLength: 0)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .treeHoleCard()
    }

    private func contactStatePill(text: String, tint: Color, fill: Color) -> some View {
        Text(text)
            .font(.system(.caption, design: .rounded).weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(fill, in: Capsule())
    }

    private func conversationPreview(for userID: UUID, fallback: String) -> String {
        guard let latestMessage = store.latestConversationMessage(for: userID) else {
            return fallback
        }

        let prefix = latestMessage.isMine ? "我：" : ""
        return prefix + latestMessage.content
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.2.slash")
                .font(.system(size: 23.8, weight: .semibold))
                .foregroundStyle(TreeHoleTheme.mutedInk.opacity(0.85))

            Text(emptyTitle)
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text("当你和别人互相关注后，会话和最近近况都会真实进入这里。")
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .treeHoleCard()
    }

    private var emptyTitle: String {
        if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "没有找到匹配的联系人"
        }

        switch selectedFilter {
        case .all:
            return "暂时还没有联系人"
        case .unread:
            return "联系人里没有未读消息"
        case .nearby:
            return "暂时还没有同城联系人"
        }
    }
}

#Preview {
    NavigationStack {
        ContactsView(contacts: MockSeed.contacts)
    }
}

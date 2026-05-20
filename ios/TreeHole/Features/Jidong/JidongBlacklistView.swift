import SwiftUI

struct JidongBlacklistView: View {
    @EnvironmentObject private var store: AppStore
    @State private var localBanner: String?

    private var blockedUsers: [BlockedUserRecord] {
        store.blockedUsers
    }

    private var candidates: [UserSummary] {
        Array(store.blacklistCandidates.prefix(8))
    }

    private var latestBlockedRecord: BlockedUserRecord? {
        blockedUsers.first
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    headerCard
                    blockedListCard
                    candidateCard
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
        .navigationTitle("黑名单")
        .navigationBarTitleDisplayMode(.inline)
        .jidongSubpageBackButton()
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("不想继续看到的人，先从联系人和推荐入口里静默移开。")
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text("加入黑名单后，当前版本会先把对方从联系人、会员推荐列表和私信继续发送入口里移除，方便前台演示完整闭环。")
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(4)

            HStack(spacing: 12) {
                JidongOverviewTile(
                    title: "已拉黑",
                    value: "\(blockedUsers.count)",
                    detail: blockedUsers.isEmpty ? "当前还没有黑名单用户" : "可随时解除并恢复展示"
                )
                JidongOverviewTile(
                    title: "隐藏联系人",
                    value: "\(store.blockedContactCount)",
                    detail: store.blockedContactCount == 0 ? "当前没有联系人被隐藏" : "这些联系人不会再出现在互动入口里"
                )
            }

            if let latestBlockedRecord {
                Text("最近一次加入：\(store.displayName(for: latestBlockedRecord.user)) · \(latestBlockedRecord.blockedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
            }
        }
        .treeHoleCard()
    }

    private var blockedListCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("当前黑名单")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            if !blockedUsers.isEmpty {
                Button {
                    restoreAllBlockedUsers()
                } label: {
                    Label("全部恢复展示", systemImage: "arrow.uturn.backward.circle.fill")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.secondaryAccent)
                }
                .buttonStyle(.plain)
            }

            if blockedUsers.isEmpty {
                Text("还没有加入任何人。你可以先从下方候选里拉黑一个用户，模拟设置页和私信风控的前台效果。")
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineSpacing(4)
            } else {
                VStack(spacing: 12) {
                    ForEach(blockedUsers) { record in
                        blockedUserRow(record)
                    }
                }
            }
        }
        .treeHoleCard()
    }

    private var candidateCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("可加入黑名单")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            if candidates.isEmpty {
                Text("当前没有新的候选用户。你已经把主要联系人都移走了，或者还没有加载足够多的关系数据。")
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineSpacing(4)
            } else {
                VStack(spacing: 12) {
                    ForEach(candidates) { user in
                        candidateRow(user)
                    }
                }
            }
        }
        .treeHoleCard()
    }

    private func blockedUserRow(_ record: BlockedUserRecord) -> some View {
        HStack(spacing: 14) {
            AvatarBadgeView(
                avatarSymbol: record.user.avatarSymbol,
                avatarURL: record.user.avatarURL,
                size: 52,
                cornerRadius: 18
            )

            VStack(alignment: .leading, spacing: 6) {
                Text(store.displayName(for: record.user))
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text(record.user.identityLine.isEmpty ? "资料页未补充完整" : record.user.identityLine)
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)

                Text("加入方式：\(record.source) · \(record.blockedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.system(.caption2, design: .rounded).weight(.semibold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
            }

            Spacer()

            Button {
                store.unblock(userID: record.user.id)
                localBanner = "已恢复 \(store.displayName(for: record.user))"
            } label: {
                Text("解除")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(TreeHoleTheme.secondaryAccent.opacity(0.16), in: Capsule())
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(TreeHoleTheme.panelStrong, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(TreeHoleTheme.outline, lineWidth: 1)
        )
    }

    private func candidateRow(_ user: UserSummary) -> some View {
        HStack(spacing: 14) {
            AvatarBadgeView(
                avatarSymbol: user.avatarSymbol,
                avatarURL: user.avatarURL,
                size: 48,
                cornerRadius: 16
            )

            VStack(alignment: .leading, spacing: 5) {
                Text(user.displayName)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text(user.identityLine.isEmpty ? "资料页未补充完整" : user.identityLine)
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)

                Text(user.tagline.isEmpty ? "建议从联系人、推荐池和私信入口里先隐藏这个用户。" : user.tagline)
                    .font(.system(.caption2, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineLimit(2)
            }

            Spacer()

            Button {
                store.block(user: user, source: "设置页手动拉黑")
                 localBanner = "已拉黑 \(user.displayName)"
            } label: {
                Text("拉黑")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(TreeHoleTheme.accent, in: Capsule())
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(TreeHoleTheme.panelStrong, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(TreeHoleTheme.outline, lineWidth: 1)
        )
    }

    private func restoreAllBlockedUsers() {
        let names = blockedUsers.prefix(2).map { store.displayName(for: $0.user) }
        let moreCount = max(blockedUsers.count - names.count, 0)
        let summary = if moreCount > 0 {
            "\(names.joined(separator: "、")) 等 \(blockedUsers.count) 人"
        } else {
            names.joined(separator: "、")
        }

        let ids = blockedUsers.map { $0.user.id }
        for userID in ids {
            store.unblock(userID: userID)
        }
        localBanner = summary.isEmpty ? "已恢复全部用户展示" : "已恢复 \(summary)"
    }
}

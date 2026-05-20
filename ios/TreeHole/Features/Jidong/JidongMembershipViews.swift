import SwiftUI

struct JidongMembershipHubView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("jidong.membership.tier") private var membershipRaw = JidongMembershipTier.free.rawValue

    @State private var selectedChannel: JidongMemberChannel = .online
    @State private var bannerMessage: String?

    private var membershipTier: JidongMembershipTier {
        get { JidongMembershipTier(rawValue: membershipRaw) ?? .free }
        set { membershipRaw = newValue.rawValue }
    }

    private var filteredUsers: [UserSummary] {
        store.membershipUsers(for: selectedChannel)
    }

    private var isLocked: Bool {
        store.membershipDirectory(for: selectedChannel)?.locked ?? !membershipTier.unlockedTabs.contains(selectedChannel)
    }

    private var heroSubtitle: String {
        switch selectedChannel {
        case .online:
            return "先从在线用户里找一个愿意说话的人，降低私信冷启动。"
        case .nearby:
            return "附近更适合同城交流，但需要会员才能完整解锁。"
        case .recommended:
            return "系统会根据资料和内容倾向，优先给你更匹配的人。"
        case .superRecommended:
            return "超级推荐是更高质量的匹配池，偏向长期交流意愿更强的人。"
        }
    }

    private var unlockedChannelSummary: String {
        membershipTier.unlockedTabs.map(\.title).sorted().joined(separator: " / ")
    }

    private var lockedChannelSummary: String {
        let locked = JidongMemberChannel.allCases.filter { !membershipTier.unlockedTabs.contains($0) }
        return locked.isEmpty ? "已解锁全部频道" : locked.map(\.title).joined(separator: " / ")
    }

    private var selectedChannelUnlockHint: String {
        if let hint = store.membershipDirectory(for: selectedChannel)?.unlockHint,
           !hint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return hint
        }
        switch selectedChannel {
        case .online:
            return "在线频道默认开放，适合先把冷启动聊起来。"
        case .nearby:
            return membershipTier.unlockedTabs.contains(.nearby) ? "你已经可以查看附近用户，并直接发起私信。" : "附近频道需要会员解锁，适合同城交流与快速破冰。"
        case .recommended:
            return membershipTier.unlockedTabs.contains(.recommended) ? "你已经解锁推荐池，会看到更匹配你资料与表达风格的人。" : "推荐频道需要会员解锁，用于展示更高匹配度的人选。"
        case .superRecommended:
            return membershipTier.unlockedTabs.contains(.superRecommended) ? "你已经进入超级推荐池，适合演示高阶匹配能力。" : "超级推荐需要更高权益，主打更强的匹配质量与长期交流意愿。"
        }
    }

    private var recommendedUpgradeTitle: String {
        switch selectedChannel {
        case .online:
            return "先用在线频道开始演示"
        case .nearby, .recommended:
            return "开通月 VIP 即可解锁"
        case .superRecommended:
            return "终身 VIP 可解锁超级推荐"
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("会员")
                            .font(.system(size: 28.9, weight: .bold, design: .rounded))
                            .foregroundStyle(TreeHoleTheme.ink)

                        Text(heroSubtitle)
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                            .lineSpacing(4)
                    }
                    .padding(.top, 18)

                    topTabs

                    inboxShortcuts

                    HStack(spacing: 12) {
                        JidongOverviewTile(title: "当前状态", value: membershipTier == .free ? "免费" : membershipTier.title, detail: membershipTier == .free ? "私信、收一条、推荐能力有限" : "已解锁更多匹配与互动")
                        JidongOverviewTile(title: "当前频道", value: selectedChannel.title, detail: isLocked ? "该频道需要更高权益" : "\(filteredUsers.count) 位候选")
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("当前权益")
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)

                                Text(membershipTier == .free ? "当前处于免费体验档，部分能力每日有限额。" : "已进入 \(membershipTier.title) 权益状态，可连续使用更多互动玩法。")
                                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                                    .lineSpacing(4)
                            }

                            Spacer()

                            Text(membershipTier == .free ? "FREE" : (membershipTier.badgeText ?? membershipTier.title))
                                .font(.system(.caption, design: .rounded).weight(.black))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background((membershipTier == .free ? Color.white.opacity(0.10) : TreeHoleTheme.secondaryAccent.opacity(0.18)), in: Capsule())
                                .foregroundStyle(membershipTier == .free ? TreeHoleTheme.ink : TreeHoleTheme.secondaryAccent)
                        }

                        VStack(spacing: 12) {
                            membershipRuleRow(title: "私信额度", detail: membershipTier == .free ? JidongUsageFeature.privateMessage.freeHint : "会员可无限私信，不受每日次数限制")
                            membershipRuleRow(title: "收一条", detail: membershipTier == .free ? JidongUsageFeature.receiveOne.freeHint : "会员可无限领取悄悄话，并持续扩展收件池")
                            membershipRuleRow(title: "求助发布", detail: membershipTier == .free ? JidongUsageFeature.helpPublish.freeHint : "会员可无限发布公开求助，并获得更高曝光")
                            membershipRuleRow(title: "分身玩法", detail: membershipTier == .free ? "需要开通会员后才能进入分身私密空间" : "已解锁分身资料、记录和私密发布能力")
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("频道权限")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            Text("已解锁：\(unlockedChannelSummary)")
                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                .foregroundStyle(TreeHoleTheme.mutedInk)

                            Text("待解锁：\(lockedChannelSummary)")
                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(membershipTier.capabilityLines, id: \.self) { line in
                                    Text(line)
                                        .font(.system(.caption, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.ink)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(Color.white.opacity(0.07), in: Capsule())
                                }
                            }
                        }
                    }
                    .treeHoleCard()

                    VStack(alignment: .leading, spacing: 14) {
                        Text("频道说明")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.mutedInk)

                        JidongStatusLine(
                            icon: selectedChannel == .online ? "dot.radiowaves.left.and.right" : "lock.open.fill",
                            title: selectedChannel.title,
                            detail: selectedChannelUnlockHint
                        )

                        JidongStatusLine(
                            icon: "sparkles",
                            title: recommendedUpgradeTitle,
                            detail: isLocked ? "当前频道还未开放，开通后可以看到完整列表并继续私信或进入用户详情页。" : "当前频道已经开放，建议直接点进任意用户资料页，继续演示私信和关系转化。"
                        )

                        if let latestMembershipActivity = store.latestMembershipActivity {
                            JidongStatusLine(
                                icon: "crown.fill",
                                title: "最近权益变更",
                                detail: "\(latestMembershipActivity.kind.title) \(latestMembershipActivity.tier.title) · \(latestMembershipActivity.createdAt.formatted(date: .abbreviated, time: .shortened))"
                            )
                        }
                    }
                    .treeHoleCard()

                    if isLocked {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("当前频道未解锁")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            Text(selectedChannel == .superRecommended ? "开通终身 VIP 后可进入超级推荐池，优先看到更高质量的匹配对象。" : "开通会员后可查看完整列表并直接私信，不再受附近和推荐池限制。")
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .lineSpacing(4)
                        }
                        .treeHoleCard()
                    }

                    LazyVStack(spacing: 14) {
                        ForEach(filteredUsers) { user in
                            NavigationLink {
                                JidongUserProfileView(user: user, membershipTier: membershipTier) {
                                    store.membershipPaywallPresented = true
                                }
                            } label: {
                                JidongUserDirectoryCard(user: user, badge: membershipTier.badgeText(for: selectedChannel))
                                    .opacity(isLocked ? 0.35 : 1.0)
                                    .blur(radius: isLocked ? 8 : 0)
                            }
                            .buttonStyle(.plain)
                            .disabled(isLocked)
                        }
                    }
                    .padding(.bottom, isLocked ? 150 : 30)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
            }

            if isLocked {
                VStack(spacing: 10) {
                    Button {
                        store.membershipPaywallPresented = true
                    } label: {
                        Text("开通会员 解锁全部")
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(TreeHoleTheme.accent, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)

                    Text(selectedChannel == .superRecommended ? "终身 VIP 可进入超级推荐频道" : "月 VIP 与终身 VIP 都可解锁当前频道")
                        .font(.system(.caption, design: .rounded).weight(.medium))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 18)
                .background(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(.ultraThinMaterial)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(Color.white.opacity(0.16), lineWidth: 1)
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("")
        .toolbar(.hidden, for: .tabBar)
        .task {
            await store.ensureMembershipDirectoryLoaded(selectedChannel)
        }
        .task(id: selectedChannel) {
            await store.ensureMembershipDirectoryLoaded(selectedChannel)
        }
        .overlay(alignment: .center) {
            if let bannerMessage {
                Text(bannerMessage)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .padding(.horizontal, 26)
                    .padding(.vertical, 14)
                    .background(Color.black.opacity(0.86), in: Capsule())
                    .foregroundStyle(.white)
                    .transition(.opacity.combined(with: .scale))
                    .task(id: bannerMessage) {
                        try? await Task.sleep(for: .seconds(1.6))
                        withAnimation(.easeOut(duration: 0.2)) {
                            self.bannerMessage = nil
                        }
                    }
            }
        }
    }

    private var topTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(JidongMemberChannel.allCases) { channel in
                    Button {
                        selectedChannel = channel
                    } label: {
                        Text(channel.title)
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(
                                Capsule()
                                    .fill(selectedChannel == channel ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                            )
                            .overlay(
                                Capsule()
                                    .stroke(selectedChannel == channel ? TreeHoleTheme.accent.opacity(0.22) : Color.clear, lineWidth: 1)
                            )
                            .foregroundStyle(selectedChannel == channel ? .white : TreeHoleTheme.mutedInk)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var inboxShortcuts: some View {
        HStack(spacing: 12) {
            NavigationLink {
                NotificationsView(activities: store.interactions)
                    .environmentObject(store)
            } label: {
                communicationShortcutCard(
                    title: "互动消息",
                    value: "\(store.unreadInteractionCount)",
                    detail: store.unreadInteractionCount == 0 ? "当前没有新的提醒" : "有 \(store.unreadInteractionCount) 条新提醒"
                )
            }
            .buttonStyle(.plain)

            NavigationLink {
                ContactsView(contacts: store.contacts)
                    .environmentObject(store)
            } label: {
                communicationShortcutCard(
                    title: "联系人",
                    value: "\(store.visibleContacts(from: store.contacts).count)",
                    detail: store.unreadContactCount == 0 ? "当前没有未读私信" : "有 \(store.unreadContactCount) 条未读私信"
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func communicationShortcutCard(title: String, value: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)

            Text(detail)
                .font(.system(.caption, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(3)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .treeHoleCard()
    }

    private func membershipRuleRow(title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 12.8, weight: .bold))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text(detail)
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineSpacing(3)
            }
        }
    }
}

extension JidongMembershipTier {
    func badgeText(for channel: JidongMemberChannel) -> String? {
        switch channel {
        case .superRecommended:
            return self == .lifetime ? "SUPER" : nil
        case .recommended:
            return self == .free ? nil : "VIP"
        default:
            return nil
        }
    }
}

struct JidongUserDirectoryCard: View {
    let user: UserSummary
    let badge: String?

    var body: some View {
        HStack(spacing: 14) {
            AvatarBadgeView(
                avatarSymbol: user.avatarSymbol,
                avatarURL: user.avatarURL,
                size: 62,
                cornerRadius: 22,
                backgroundColor: Color.white.opacity(0.10),
                foregroundColor: .white,
                font: .title2
            )

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(user.displayName)
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)

                    if let badge {
                        Text(badge)
                            .font(.system(.caption2, design: .rounded).weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 4)
                            .background(TreeHoleTheme.secondaryAccent.opacity(0.55), in: Capsule())
                            .foregroundStyle(.white)
                    }
                }

                Text(user.identityLine)
                    .font(.system(.headline, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)

                if !user.tagline.isEmpty {
                    Text(user.tagline)
                        .font(.system(.caption, design: .rounded).weight(.medium))
                        .foregroundStyle(TreeHoleTheme.mutedInk)
                        .lineLimit(2)
                }
            }

            Spacer()

            HStack(spacing: 6) {
                Image(systemName: "bubble.left")
                Text("私信")
            }
            .font(.system(.headline, design: .rounded).weight(.bold))
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(TreeHoleTheme.accent, in: Capsule())
            .foregroundStyle(.white)
        }
        .treeHoleCard()
    }
}

struct JidongMembershipPaywallView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedTier: JidongMembershipTier

    let onPurchase: (JidongMembershipTier) -> Void
    let onRestore: () -> Void

    init(
        currentTier: JidongMembershipTier,
        onPurchase: @escaping (JidongMembershipTier) -> Void,
        onRestore: @escaping () -> Void
    ) {
        _selectedTier = State(initialValue: currentTier == .free ? .lifetime : currentTier)
        self.onPurchase = onPurchase
        self.onRestore = onRestore
    }

    private var latestActivity: MembershipActivityRecord? {
        store.latestMembershipActivity
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()
            Color.black.opacity(0.14).ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    JidongBackIconButton {
                        dismiss()
                    }
                    Spacer()
                    Text("开通会员")
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)
                    Spacer()
                    Color.clear.frame(width: 34, height: 34)
                }
                .padding(.horizontal, 20)
                .padding(.top, 58)
                .padding(.bottom, 18)

                VStack(spacing: 10) {
                    Text("解锁无限私信、无限收一条和分身玩法")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(TreeHoleTheme.mutedInk)

                    Text(selectedTier == .lifetime ? "终身权益，一次开通" : "限时体验，更轻松进入关系")
                        .font(.system(.caption, design: .rounded).weight(.medium))
                        .foregroundStyle(TreeHoleTheme.mutedInk.opacity(0.92))
                }
                .padding(.bottom, 18)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        VStack(spacing: 12) {
                            HStack(spacing: 12) {
                                JidongOverviewTile(
                                    title: "当前档位",
                                    value: selectedTier.title,
                                    detail: selectedTier == .lifetime ? "适合长期交友与私密表达" : "适合先体验更完整的互动能力"
                                )

                                JidongOverviewTile(
                                    title: "支付说明",
                                    value: selectedTier.displayPrice,
                                    detail: selectedTier == .lifetime ? "一次开通，长期有效" : "按月体验，可随时续开"
                                )
                            }

                            if let latestActivity {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Text("最近一次会员记录")
                                            .font(.system(.headline, design: .rounded).weight(.bold))
                                            .foregroundStyle(TreeHoleTheme.ink)

                                        Spacer()

                                        Text(latestActivity.createdAt.formatted(date: .numeric, time: .shortened))
                                            .font(.system(.caption, design: .rounded).weight(.medium))
                                            .foregroundStyle(TreeHoleTheme.mutedInk)
                                    }

                                    HStack(spacing: 8) {
                                        Text(latestActivity.kind.title)
                                        Text(latestActivity.tier.title)
                                    }
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(TreeHoleTheme.ink)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(16)
                                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            }
                        }
                        .padding(.horizontal, 16)

                        Group {
                            if horizontalSizeClass == .compact {
                                VStack(spacing: 14) {
                                    membershipCard(.lifetime, highlighted: selectedTier == .lifetime)
                                    membershipCard(.monthly, highlighted: selectedTier == .monthly)
                                }
                            } else {
                                HStack(spacing: 14) {
                                    membershipCard(.lifetime, highlighted: selectedTier == .lifetime)
                                    membershipCard(.monthly, highlighted: selectedTier == .monthly)
                                }
                            }
                        }
                        .padding(.horizontal, 16)

                        VStack(alignment: .leading, spacing: 12) {
                            Text("开通后立即生效")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            VStack(spacing: 10) {
                                membershipBenefitRow("私信不限次，聊天页不再受免费次数限制")
                                membershipBenefitRow("收一条、求助发布和分身玩法同步解锁")
                                membershipBenefitRow(selectedTier == .lifetime ? "超级推荐频道将一并开放" : "附近与推荐频道将一并开放")
                            }
                        }
                        .treeHoleCard()
                        .padding(.horizontal, 16)
                    }
                    .padding(.bottom, 18)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 14) {
                Button {
                    onPurchase(selectedTier)
                    dismiss()
                } label: {
                    Text("立即开通")
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(TreeHoleTheme.secondaryAccent, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Button {
                    onRestore()
                    dismiss()
                } label: {
                    Text("恢复购买")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundStyle(TreeHoleTheme.ink)
                }
                .buttonStyle(.plain)

                Text("演示版会直接更新本地权益状态，并记录本次开通或恢复结果。")
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 18)
            .background(
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(Color.black.opacity(0.08))
            )
        }
        .ignoresSafeArea()
    }

    private func membershipCard(_ tier: JidongMembershipTier, highlighted: Bool) -> some View {
        Button {
            selectedTier = tier
        } label: {
            VStack(spacing: 18) {
                Text(tier == .lifetime ? "终身 VIP" : "月 VIP")
                    .font(.system(size: 20.4, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text(tier.displayPrice)
                    .font(.system(size: 27.2, weight: .black, design: .rounded))
                    .foregroundStyle(.white)

                VStack(spacing: 8) {
                    ForEach(tier.capabilityLines, id: \.self) { line in
                        Text(line)
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white.opacity(0.92))
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(Color.black.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .padding(22)
            .frame(maxWidth: .infinity, minHeight: horizontalSizeClass == .compact ? 228 : 320, alignment: .top)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(highlighted ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(highlighted ? TreeHoleTheme.accent.opacity(0.22) : TreeHoleTheme.cardStroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func membershipBenefitRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 12.8, weight: .bold))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                .padding(.top, 1)

            Text(text)
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineSpacing(3)
        }
    }
}

struct JidongUserProfileView: View {
    @EnvironmentObject private var store: AppStore
    let user: UserSummary
    let membershipTier: JidongMembershipTier
    let requestMembership: () -> Void

    @State private var activeContact: ContactSummary?
    @State private var feedbackPresented = false

    private var actionSubtitle: String {
        if store.isBlocked(userID: user.id) {
            return "这个用户已经在黑名单里，当前不会继续出现在正常私信流转里。"
        }
        return membershipTier == .free ? "免费档私信次数有限，开通会员后可持续聊天。" : "资料看顺眼就先从一句近况开始，关系会更自然。"
    }

    var body: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    VStack(spacing: 18) {
                        AvatarBadgeView(
                            avatarSymbol: user.avatarSymbol,
                            avatarURL: user.avatarURL,
                            size: 130,
                            cornerRadius: 40,
                            backgroundColor: Color.white.opacity(0.16),
                            foregroundColor: .white,
                            font: .system(size: 39.1)
                        )

                        VStack(spacing: 8) {
                            Text(user.displayName)
                                .font(.system(size: 25.5, weight: .bold, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.ink)

                            Text(user.identityLine)
                                .font(.system(.title3, design: .rounded).weight(.semibold))
                                .foregroundStyle(TreeHoleTheme.mutedInk)

                            Text(user.tagline.isEmpty ? "先从一句舒服的开场开始，也许就能把关系接住。" : user.tagline)
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                                .multilineTextAlignment(.center)
                                .lineSpacing(4)
                                .padding(.horizontal, 18)
                        }
                    }
                    .padding(.top, 26)
                    .treeHoleCard()

                    HStack(spacing: 12) {
                        JidongOverviewTile(title: "交流方式", value: "私信", detail: membershipTier == .free ? "免费次数有限" : "当前可直接开始聊天")
                        JidongOverviewTile(title: "城市", value: user.city.isEmpty ? "未填写" : user.city, detail: "资料页会展示基础公开信息")
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Text("匹配印象")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        VStack(spacing: 12) {
                            profileInfoRow(icon: "sparkles", title: "适合从什么开始", detail: "建议从今天的心情、附近生活或轻一点的日常话题开场。")
                            profileInfoRow(icon: "shield.lefthalf.filled", title: "资料展示范围", detail: "这里只展示公开资料，不会直接暴露你的真实身份信息。")
                            profileInfoRow(icon: "ellipsis.message.fill", title: "私信前提示", detail: actionSubtitle)
                        }
                    }
                    .treeHoleCard()

                    if !user.profileTags.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("资料标签")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 8)], alignment: .leading, spacing: 8) {
                                ForEach(user.profileTags, id: \.self) { tag in
                                    Text(tag)
                                        .font(.system(.caption, design: .rounded).weight(.bold))
                                        .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .frame(maxWidth: .infinity)
                                        .background(TreeHoleTheme.secondaryAccent.opacity(0.12), in: Capsule())
                                }
                            }
                        }
                        .treeHoleCard()
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("开始交流前")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(TreeHoleTheme.ink)

                        Text("建议先用一句轻一点的开场确认对方在线，再慢慢进入更私人一点的话题。如果你看到不适内容，也可以右上角直接举报或反馈。")
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                            .foregroundStyle(TreeHoleTheme.mutedInk)
                            .lineSpacing(4)
                    }
                    .treeHoleCard()
                    .padding(.bottom, 110)
                }
                .padding(18)
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Button {
                    if store.isBlocked(userID: user.id) {
                        store.unblock(userID: user.id)
                    } else if membershipTier == .free {
                        requestMembership()
                    } else {
                        activeContact = store.contact(for: user.id) ?? ContactSummary(
                            user: user,
                            matchedAtLabel: "刚刚看见",
                            latestNote: "还没有开始聊天",
                            sharedTopic: "私信交流"
                        )
                    }
                } label: {
                    Text(store.isBlocked(userID: user.id) ? "从黑名单移除" : "私信交流")
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background((store.isBlocked(userID: user.id) ? TreeHoleTheme.secondaryAccent : TreeHoleTheme.accent), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Text(actionSubtitle)
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 18)
            .background(
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(Color.black.opacity(0.08))
            )
        }
        .navigationTitle("")
        .toolbar(.hidden, for: .tabBar)
        .jidongSubpageBackButton()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    feedbackPresented = true
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 18.7, weight: .semibold))
                        .foregroundStyle(TreeHoleTheme.ink)
                }
            }
        }
        .navigationDestination(
            isPresented: Binding(
                get: { activeContact != nil },
                set: { isPresented in
                    if !isPresented {
                        activeContact = nil
                    }
                }
            )
        ) {
            if let activeContact {
                ConversationView(contact: activeContact)
                    .environmentObject(store)
            }
        }
        .fullScreenCover(isPresented: $feedbackPresented) {
            NavigationStack {
                JidongFeedbackView(
                    title: "举报/反馈/建议",
                    submitTitle: "提交",
                    dismissOnSuccess: true
                ) { kind, detail in
                    await store.submitFeedback(
                        kind: kind,
                        detail: detail,
                        context: .user,
                        referenceSummary: user.displayName
                    )
                }
            }
            .environmentObject(store)
        }
    }

    private func profileInfoRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 13.6, weight: .bold))
                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                .frame(width: 20)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text(detail)
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineSpacing(3)
            }
        }
    }
}

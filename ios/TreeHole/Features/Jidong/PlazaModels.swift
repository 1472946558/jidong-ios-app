import Foundation

enum PlazaCategory: String, CaseIterable, Identifiable, Codable {
    case all
    case personalLife = "personal_life"
    case workOffice = "work_office"
    case campusStudy = "campus_study"
    case socialObservation = "social_observation"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:
            return "全部"
        case .personalLife:
            return "个人生活"
        case .workOffice:
            return "职场办公"
        case .campusStudy:
            return "校园学习"
        case .socialObservation:
            return "社会观察"
        }
    }

    var serverValue: String? {
        self == .all ? nil : rawValue
    }
}

struct PlazaComposePayloadDTO: Codable {
    let category: PlazaCategory
    let title: String?
    let content: String
    let imageURLs: [String]
    let tags: [String]

    private enum CodingKeys: String, CodingKey {
        case category
        case title
        case content
        case imageURLs = "imageUrls"
        case tags
    }
}

struct PlazaFeedPageDTO: Codable {
    let items: [PlazaPostDTO]
    let nextCursor: String?
    let hasMore: Bool
}

struct PlazaPostDTO: Identifiable, Hashable, Codable {
    let id: UUID
    let author: UserSummary
    let category: PlazaCategory
    let title: String?
    let content: String
    let imageURLs: [String]
    let tags: [String]
    let createdAt: Date
    let city: String
    let isMine: Bool

    private enum CodingKeys: String, CodingKey {
        case id
        case author
        case category
        case title
        case content
        case imageURLs = "imageUrls"
        case tags
        case createdAt
        case city
        case isMine
    }

    var identityLine: String {
        let genderText = author.gender == "保密" ? "未填性别" : author.gender
        let ageText = author.age.map { "\($0)岁" } ?? "年龄未填"
        let cityText = city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "城市未填" : city
        return [genderText, ageText, cityText].joined(separator: " · ")
    }

    var summaryText: String {
        let clean = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count > 78 else { return clean }
        return String(clean.prefix(78)) + "…"
    }

    var coverImageURLs: [String] {
        Array(imageURLs.prefix(3))
    }

    var displayTags: [String] {
        var resolved = [category.title]
        for tag in tags where !resolved.contains(tag) {
            resolved.append(tag)
        }
        return Array(resolved.prefix(4))
    }
}

enum PlazaMockSeed {
    static func page(category: PlazaCategory, cursor: String?, limit: Int, currentUser: UserSummary) -> PlazaFeedPageDTO {
        let source = posts(currentUser: currentUser)
        let filtered = category == .all ? source : source.filter { $0.category == category }
        let offset = Int(cursor ?? "") ?? 0
        let pageItems = Array(filtered.dropFirst(offset).prefix(limit))
        let nextOffset = offset + pageItems.count
        let hasMore = nextOffset < filtered.count
        return PlazaFeedPageDTO(items: pageItems, nextCursor: hasMore ? "\(nextOffset)" : nil, hasMore: hasMore)
    }

    static func createPost(payload: PlazaComposePayloadDTO, currentUser: UserSummary) -> PlazaPostDTO {
        let resolvedTitle = payload.title?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty ?? title(from: payload.content)
        return PlazaPostDTO(
            id: UUID(),
            author: normalizedAuthor(currentUser, index: 8),
            category: payload.category,
            title: resolvedTitle,
            content: payload.content,
            imageURLs: Array(payload.imageURLs.prefix(3)),
            tags: payload.tags.isEmpty ? [payload.category.title, "新发布"] : payload.tags,
            createdAt: .now,
            city: currentUser.city,
            isMine: true
        )
    }

    static func title(from content: String) -> String? {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let firstLine = trimmed
            .split(whereSeparator: { $0.isNewline })
            .map(String.init)
            .first?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let firstLine, !firstLine.isEmpty else { return nil }
        return firstLine.count > 20 ? String(firstLine.prefix(20)) + "…" : firstLine
    }

    private static func posts(currentUser: UserSummary) -> [PlazaPostDTO] {
        let categories: [PlazaCategory] = [.personalLife, .workOffice, .campusStudy, .socialObservation]

        return MockSeed.posts.enumerated().map { index, post in
            let category = categories[index % categories.count]
            let author = normalizedAuthor(post.author.id == MockSeed.currentUser.id ? currentUser : post.author, index: index)
            let title = index.isMultiple(of: 2) ? title(from: post.content) : nil
            let sourceTags: [String] = [tag(for: post.emotion), author.profileTags.first, topicTag(for: category, index: index)].compactMap { $0 }
            return PlazaPostDTO(
                id: post.id,
                author: author,
                category: category,
                title: title,
                content: post.content,
                imageURLs: post.imageURL.map { [$0] } ?? [],
                tags: sourceTags,
                createdAt: post.createdAt,
                city: post.city,
                isMine: post.isMine
            )
        }
        .sorted { $0.createdAt > $1.createdAt }
    }

    private static func normalizedAuthor(_ author: UserSummary, index: Int) -> UserSummary {
        let fallbackAges = [24, 27, 22, 29, 26, 23, 25, 28, 30]
        let fallbackGenders = ["女", "女", "男", "女", "男", "女", "女", "男", "女"]
        let fallbackTags = [
            ["慢热", "愿意倾听"],
            ["通勤搭子", "周末散步"],
            ["情绪稳定", "真诚表达"],
            ["咖啡馆办公", "城市观察"]
        ]

        return UserSummary(
            id: author.id,
            displayName: author.displayName,
            avatarSymbol: author.avatarSymbol,
            avatarURL: author.avatarURL,
            city: author.city,
            tagline: author.tagline,
            age: author.age ?? fallbackAges[index % fallbackAges.count],
            gender: author.gender == "保密" ? fallbackGenders[index % fallbackGenders.count] : author.gender,
            profileTags: author.profileTags.isEmpty ? fallbackTags[index % fallbackTags.count] : author.profileTags
        )
    }

    private static func tag(for emotion: EmotionTag) -> String {
        switch emotion {
        case .heartbeat:
            return "想认识新朋友"
        case .healing:
            return "求安慰"
        case .confession:
            return "认真表达"
        case .weekend:
            return "同城搭子"
        case .missing:
            return "有点想念"
        case .sunlight:
            return "分享日常"
        }
    }

    private static func topicTag(for category: PlazaCategory, index: Int) -> String {
        switch category {
        case .all:
            return "广场"
        case .personalLife:
            return index.isMultiple(of: 2) ? "生活记录" : "情绪陪伴"
        case .workOffice:
            return index.isMultiple(of: 2) ? "下班以后" : "通勤碎片"
        case .campusStudy:
            return index.isMultiple(of: 2) ? "学习状态" : "校园相处"
        case .socialObservation:
            return index.isMultiple(of: 2) ? "公共话题" : "城市观察"
        }
    }
}

private extension String {
    var nilIfEmpty: String? {
        let clean = trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.isEmpty ? nil : clean
    }
}

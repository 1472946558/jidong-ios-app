import Combine
import Foundation
import PhotosUI
import SwiftUI
import UIKit

struct PlazaComposerImageItem: Identifiable {
    let id = UUID()
    let preview: UIImage
    let stagedURL: String
}

@MainActor
final class PlazaFeedViewModel: ObservableObject {
    private static let pageLimit = 10

    @Published private(set) var posts: [PlazaPostDTO] = []
    @Published private(set) var isInitialLoading = false
    @Published private(set) var isRefreshing = false
    @Published private(set) var isLoadingMore = false
    @Published private(set) var recentlyPublishedPostID: UUID?
    @Published var selectedCategory: PlazaCategory = .all
    @Published var errorText: String?
    @Published var actionBanner: String?

    private weak var store: AppStore?
    private var nextCursor: String?
    private var hasMore = true
    private var hiddenPostIDs = Set<UUID>()

    var visiblePosts: [PlazaPostDTO] {
        posts.filter { !hiddenPostIDs.contains($0.id) }
    }

    func bind(store: AppStore) {
        self.store = store
    }

    func loadIfNeeded() async {
        guard posts.isEmpty else { return }
        await load(reset: true, reason: .initial)
    }

    func selectCategory(_ category: PlazaCategory) async {
        guard selectedCategory != category else { return }
        selectedCategory = category
        await load(reset: true, reason: .initial)
    }

    func refresh() async {
        await load(reset: true, reason: .refresh)
    }

    func loadMoreIfNeeded(currentPostID: UUID) async {
        guard currentPostID == visiblePosts.last?.id else { return }
        guard hasMore, !isLoadingMore, !isInitialLoading else { return }
        await load(reset: false, reason: .pagination)
    }

    func handlePublishedPost(_ post: PlazaPostDTO) {
        let switchedToAll = selectedCategory != .all && selectedCategory != post.category
        if switchedToAll {
            selectedCategory = .all
        }
        hiddenPostIDs.remove(post.id)
        posts.removeAll { $0.id == post.id }
        posts.insert(post, at: 0)
        recentlyPublishedPostID = post.id
        actionBanner = switchedToAll ? "已发布并切回全部" : "已发布到广场"
    }

    func copyContent(_ post: PlazaPostDTO) {
        UIPasteboard.general.string = post.content
        actionBanner = "已复制正文"
    }

    func dismissRecommendation(for postID: UUID) {
        hiddenPostIDs.insert(postID)
        if recentlyPublishedPostID == postID {
            recentlyPublishedPostID = nil
        }
        actionBanner = "已减少此类内容推荐"
    }

    func report(_ post: PlazaPostDTO) async {
        guard let store else { return }
        let success = await store.report(postID: post.id, reason: "plaza_card_menu")
        actionBanner = success ? "已提交举报" : "举报失败，请稍后重试"
    }

    private func load(reset: Bool, reason: LoadReason) async {
        guard let store else { return }

        switch reason {
        case .initial:
            isInitialLoading = true
        case .refresh:
            isRefreshing = true
        case .pagination:
            isLoadingMore = true
        }
        defer {
            isInitialLoading = false
            isRefreshing = false
            isLoadingMore = false
        }

        do {
            let page = try await store.loadPlazaFeed(
                category: selectedCategory,
                cursor: reset ? nil : nextCursor,
                limit: Self.pageLimit
            )
            let merged = reset ? page.items : deduplicated(posts + page.items)
            posts = merged
            nextCursor = page.nextCursor
            hasMore = page.hasMore
            errorText = nil
        } catch {
            errorText = error.localizedDescription
            if reset {
                posts = []
            }
        }
    }

    private func deduplicated(_ source: [PlazaPostDTO]) -> [PlazaPostDTO] {
        var seen = Set<UUID>()
        return source.filter { seen.insert($0.id).inserted }
    }

    private enum LoadReason {
        case initial
        case refresh
        case pagination
    }
}

@MainActor
final class PlazaComposerViewModel: ObservableObject {
    @Published var content = ""
    @Published var selectedCategory: PlazaCategory = .personalLife
    @Published private(set) var selectedImages: [PlazaComposerImageItem] = []
    @Published private(set) var isSubmitting = false
    @Published var errorText: String?

    private weak var store: AppStore?

    var contentCountText: String {
        "\(cleanContent.count) / 600"
    }

    var canAddMoreImages: Bool {
        selectedImages.count < 3
    }

    var publishDisabled: Bool {
        cleanContent.count < 6 || isSubmitting
    }

    func bind(store: AppStore) {
        self.store = store
    }

    func addPhoto(from item: PhotosPickerItem) async {
        guard canAddMoreImages else { return }

        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let jpegData = image.jpegData(compressionQuality: 0.88) else {
                throw NSError(domain: "PlazaComposerImage", code: -1, userInfo: [NSLocalizedDescriptionKey: "这张图片暂时无法处理。"])
            }

            let stagedURL = try stageComposerImage(data: jpegData, prefix: "plaza")
            selectedImages.append(PlazaComposerImageItem(preview: image, stagedURL: stagedURL))
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
    }

    func removeImage(_ imageID: UUID) {
        selectedImages.removeAll { $0.id == imageID }
    }

    func publish() async -> PlazaPostDTO? {
        guard let store else { return nil }
        guard !publishDisabled else { return nil }

        isSubmitting = true
        defer { isSubmitting = false }

        let payload = PlazaComposePayloadDTO(
            category: selectedCategory,
            title: PlazaMockSeed.title(from: cleanContent),
            content: cleanContent,
            imageURLs: selectedImages.map(\.stagedURL),
            tags: [selectedCategory.title, selectedImages.isEmpty ? "纯文字" : "带图发布"]
        )

        do {
            var created = try await store.publishPlazaPost(payload: payload)
            if created.imageURLs.isEmpty {
                created = PlazaPostDTO(
                    id: created.id,
                    author: created.author,
                    category: created.category,
                    title: created.title,
                    content: created.content,
                    imageURLs: payload.imageURLs,
                    tags: created.tags,
                    createdAt: created.createdAt,
                    city: created.city,
                    isMine: created.isMine
                )
            }
            return created
        } catch {
            errorText = error.localizedDescription
            return nil
        }
    }

    private var cleanContent: String {
        content.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private func stageComposerImage(data: Data, prefix: String) throws -> String {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("treehole-composer-media", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let fileURL = directory.appendingPathComponent("\(prefix)-\(UUID().uuidString).jpg")
    try data.write(to: fileURL, options: .atomic)
    return fileURL.absoluteString
}

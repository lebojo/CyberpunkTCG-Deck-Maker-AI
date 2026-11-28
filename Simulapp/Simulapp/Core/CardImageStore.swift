import CoreGraphics
import Foundation
import ImageIO
import SimCore

nonisolated enum CardImageError: Error {
    case unknownCard
    case badResponse
    case undecodable
}

actor CardImageStore {
    static let source = "https://api.netdeck.gg/api/cards/cyberpunk"
    static let maxPixelSize = 720

    private var urlsTask: Task<[String: URL], Error>?
    private var images: [String: CGImage] = [:]
    private var pending: [String: Task<CGImage, Error>] = [:]

    private var folder: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("CardImages", isDirectory: true)
    }

    func image(for card: CardData) async throws -> CGImage {
        if let cached = images[card.key] { return cached }
        if let running = pending[card.key] { return try await running.value }
        let task = Task { try await self.loadImage(for: card) }
        pending[card.key] = task
        defer { pending[card.key] = nil }
        let image = try await task.value
        images[card.key] = image
        return image
    }

    private func loadImage(for card: CardData) async throws -> CGImage {
        let file = folder.appendingPathComponent(card.key + ".img")
        if let stored = try? Data(contentsOf: file), let image = Self.decode(stored) { return image }
        let data = try await download(card, refreshing: false)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: file)
        guard let image = Self.decode(data) else { throw CardImageError.undecodable }
        return image
    }

    private static func decode(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    private func download(_ card: CardData, refreshing: Bool) async throws -> Data {
        guard let url = try await imageURLs(refreshing: refreshing)[CardName.normalize(card.canonicalName)] else { throw CardImageError.unknownCard }
        let (data, response) = try await URLSession.shared.data(from: url)
        if (response as? HTTPURLResponse)?.statusCode == 200 { return data }
        guard !refreshing else { throw CardImageError.badResponse }
        return try await download(card, refreshing: true)
    }

    private func imageURLs(refreshing: Bool) async throws -> [String: URL] {
        if refreshing || urlsTask == nil {
            urlsTask = Task { try await Self.fetchImageURLs() }
        }
        do {
            return try await urlsTask!.value
        } catch {
            urlsTask = nil
            throw error
        }
    }

    private static func fetchImageURLs() async throws -> [String: URL] {
        var result: [String: URL] = [:]
        var offset = 0
        var total = Int.max
        while offset < total {
            guard let url = URL(string: "\(source)?limit=100&offset=\(offset)") else { throw CardImageError.badResponse }
            let (data, _) = try await URLSession.shared.data(from: url)
            let page = try JSONDecoder().decode(CardPage.self, from: data)
            total = page.total
            guard !page.items.isEmpty else { break }
            offset += page.items.count
            for item in page.items {
                guard let link = (item.imageUrl ?? item.sourceImageUrl).flatMap(URL.init(string:)) else { continue }
                result[CardName.normalize(item.canonicalName ?? item.name)] = link
            }
        }
        return result
    }
}

nonisolated struct CardPage: Decodable, Sendable {
    let items: [CardPageItem]
    let total: Int
}

nonisolated struct CardPageItem: Decodable, Sendable {
    let name: String
    let canonicalName: String?
    let imageUrl: String?
    let sourceImageUrl: String?

    enum CodingKeys: String, CodingKey {
        case name
        case canonicalName = "canonical_name"
        case imageUrl = "image_url"
        case sourceImageUrl = "source_image_url"
    }
}

import CoreTransferable
import Foundation
import SimCore
import UniformTypeIdentifiers

nonisolated struct DeckTextFile: Transferable, Sendable {
    let draft: DeckDraft
    let catalog: CardCatalog

    var fileName: String { draft.fileName }
    var text: String { DeckTextCodec.encode(draft, catalog: catalog) }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .plainText) { file in
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appendingPathComponent(file.fileName)
            try file.text.write(to: url, atomically: true, encoding: .utf8)
            return SentTransferredFile(url)
        }
        ProxyRepresentation(exporting: \.text)
    }
}

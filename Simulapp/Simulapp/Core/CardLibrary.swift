import Foundation
import Observation
import SimCore

@Observable
final class CardLibrary {
    let catalog: CardCatalog
    let images = CardImageStore()

    init() {
        catalog = (try? CardCatalog.embedded()) ?? CardCatalog(data: [])
    }

    func data(_ id: Int) -> CardData {
        catalog.data[id]
    }

    func name(_ id: Int) -> String {
        catalog.data[id].canonicalName
    }

    var sortedIds: [Int] {
        catalog.data.indices.sorted { catalog.data[$0].canonicalName < catalog.data[$1].canonicalName }
    }
}

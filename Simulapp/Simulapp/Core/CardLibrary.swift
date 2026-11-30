import Foundation
import Observation
import SimCore

@Observable
final class CardLibrary {
    let catalog: CardCatalog
    let images = CardImageStore()
    let sortedIds: [Int]

    init() {
        let catalog = (try? CardCatalog.embedded()) ?? CardCatalog(data: [])
        self.catalog = catalog
        sortedIds = catalog.data.indices.sorted { catalog.data[$0].canonicalName < catalog.data[$1].canonicalName }
    }

    func data(_ id: Int) -> CardData {
        catalog.data[id]
    }

    func name(_ id: Int) -> String {
        catalog.data[id].canonicalName
    }

    func id(named name: String) -> Int? {
        catalog.id(named: name)
    }
}

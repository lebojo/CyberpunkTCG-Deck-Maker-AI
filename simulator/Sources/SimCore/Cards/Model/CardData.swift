public struct CardData: Sendable, Hashable {
    final class Storage: Sendable {
        let key: String
        let name: String
        let subname: String?
        let canonicalName: String
        let kind: CardKind
        let color: CardColor?
        let cost: Int?
        let power: Int
        let ram: Int?
        let isSellable: Bool
        let tags: Set<CardTag>
        let rulesText: String
        let printNumber: String?
        let legality: String?

        init(_ fields: (key: String, name: String, subname: String?, canonicalName: String, kind: CardKind, color: CardColor?, cost: Int?, power: Int, ram: Int?, isSellable: Bool, tags: Set<CardTag>, rulesText: String, printNumber: String?, legality: String?)) {
            key = fields.key
            name = fields.name
            subname = fields.subname
            canonicalName = fields.canonicalName
            kind = fields.kind
            color = fields.color
            cost = fields.cost
            power = fields.power
            ram = fields.ram
            isSellable = fields.isSellable
            tags = fields.tags
            rulesText = fields.rulesText
            printNumber = fields.printNumber
            legality = fields.legality
        }
    }

    let storage: Storage

    public var key: String { storage.key }
    public var name: String { storage.name }
    public var subname: String? { storage.subname }
    public var canonicalName: String { storage.canonicalName }
    public var kind: CardKind { storage.kind }
    public var color: CardColor? { storage.color }
    public var cost: Int? { storage.cost }
    public var power: Int { storage.power }
    public var ram: Int? { storage.ram }
    public var isSellable: Bool { storage.isSellable }
    public var tags: Set<CardTag> { storage.tags }
    public var rulesText: String { storage.rulesText }
    public var printNumber: String? { storage.printNumber }
    public var legality: String? { storage.legality }

    public init(
        key: String,
        name: String,
        subname: String? = nil,
        canonicalName: String,
        kind: CardKind,
        color: CardColor?,
        cost: Int?,
        power: Int,
        ram: Int? = nil,
        isSellable: Bool,
        tags: Set<CardTag>,
        rulesText: String,
        printNumber: String? = nil,
        legality: String? = nil
    ) {
        storage = Storage((key: key, name: name, subname: subname, canonicalName: canonicalName, kind: kind, color: color, cost: cost, power: power, ram: ram, isSellable: isSellable, tags: tags, rulesText: rulesText, printNumber: printNumber, legality: legality))
    }

    public var costValue: Int { cost ?? 0 }

    public static func == (lhs: CardData, rhs: CardData) -> Bool {
        if lhs.storage === rhs.storage { return true }
        return lhs.key == rhs.key
            && lhs.name == rhs.name
            && lhs.subname == rhs.subname
            && lhs.canonicalName == rhs.canonicalName
            && lhs.kind == rhs.kind
            && lhs.color == rhs.color
            && lhs.cost == rhs.cost
            && lhs.power == rhs.power
            && lhs.ram == rhs.ram
            && lhs.isSellable == rhs.isSellable
            && lhs.tags == rhs.tags
            && lhs.rulesText == rhs.rulesText
            && lhs.printNumber == rhs.printNumber
            && lhs.legality == rhs.legality
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(key)
        hasher.combine(name)
        hasher.combine(subname)
        hasher.combine(canonicalName)
        hasher.combine(kind)
        hasher.combine(color)
        hasher.combine(cost)
        hasher.combine(power)
        hasher.combine(ram)
        hasher.combine(isSellable)
        hasher.combine(tags)
        hasher.combine(rulesText)
        hasher.combine(printNumber)
        hasher.combine(legality)
    }

    var isolatedCopy: CardData {
        CardData(
            key: Self.fresh(key),
            name: Self.fresh(name),
            subname: subname.map(Self.fresh),
            canonicalName: Self.fresh(canonicalName),
            kind: kind,
            color: color,
            cost: cost,
            power: power,
            ram: ram,
            isSellable: isSellable,
            tags: Set(tags.map { CardTag(rawValue: Self.fresh($0.rawValue)) }),
            rulesText: Self.fresh(rulesText),
            printNumber: printNumber.map(Self.fresh),
            legality: legality.map(Self.fresh)
        )
    }

    static func fresh(_ text: String) -> String {
        String(decoding: Array(text.utf8), as: UTF8.self)
    }

    public func has(_ tag: CardTag) -> Bool { tags.contains(tag) }

    public func isColor(_ wanted: CardColor) -> Bool { color == wanted }

    public var mentionsMinGig: Bool { rulesText.lowercased().contains("min gig") }

    public var hasGoSolo: Bool { rulesText.contains("{Go Solo}") }
}

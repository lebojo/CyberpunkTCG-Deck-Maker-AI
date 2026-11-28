extension Array where Element: Hashable {
    var occurrences: [Occurrence<Element>] {
        var counts: [Element: Int] = [:]
        return map { element in
            let index = counts[element, default: 0]
            counts[element] = index + 1
            return Occurrence(element: element, index: index)
        }
    }
}

import Foundation

struct ValueNetworkFile: Decodable {
    struct Layer: Decodable {
        let inputs: Int
        let outputs: Int
        let weights: [Float]
        let bias: [Float]
    }

    let denseCount: Int
    let bagCount: Int
    let cardKeys: [String]
    let layers: [Layer]
}

enum ValueNetworkError: Error {
    case missingResource
    case incompatible(String)
}

struct ValueNetwork: @unchecked Sendable {
    struct Layer {
        let inputs: Int
        let outputs: Int
        let weights: UnsafeMutablePointer<Float>
        let bias: UnsafeMutablePointer<Float>
    }

    static let environmentKey = "DECKSIM_VALUE_NET"
    static let alternateEnvironmentKey = "DECKSIM_VALUE_NET_B"
    static let shared: ValueNetwork? = try? ValueNetwork.loadDefault()
    static let alternate: ValueNetwork? = ValueNetwork.loadAlternate()

    static func loadAlternate() -> ValueNetwork? {
        guard let path = ProcessInfo.processInfo.environment[alternateEnvironmentKey], !path.isEmpty else { return shared }
        return try? load(Data(contentsOf: URL(fileURLWithPath: path)))
    }

    let denseCount: Int
    let modelCards: Int
    let cardRows: UnsafeMutablePointer<Int32>
    let catalogSize: Int
    let layers: UnsafeMutablePointer<Layer>
    let layerCount: Int
    let widest: Int
    let usesDeck: Bool

    static func loadDefault() throws -> ValueNetwork {
        if let path = ProcessInfo.processInfo.environment[environmentKey], !path.isEmpty {
            return try load(Data(contentsOf: URL(fileURLWithPath: path)))
        }
        guard let url = Bundle.module.url(forResource: "value_net", withExtension: "json") else { throw ValueNetworkError.missingResource }
        return try load(Data(contentsOf: url))
    }

    static func load(_ data: Data) throws -> ValueNetwork {
        let file = try JSONDecoder().decode(ValueNetworkFile.self, from: data)
        return try ValueNetwork(file, catalogKeys: try CardDatabase.load().map(\.key))
    }

    init(_ file: ValueNetworkFile, catalogKeys: [String]) throws {
        guard file.denseCount == ValueEncoding.denseCount, file.bagCount == ValueEncoding.bagCount else {
            throw ValueNetworkError.incompatible("encodage \(file.denseCount)/\(file.bagCount), attendu \(ValueEncoding.denseCount)/\(ValueEncoding.bagCount)")
        }
        guard let first = file.layers.first, first.inputs == file.denseCount + file.bagCount * file.cardKeys.count, file.layers.last?.outputs == 1 else {
            throw ValueNetworkError.incompatible("couches")
        }
        for (layer, next) in zip(file.layers, file.layers.dropFirst()) where layer.outputs != next.inputs {
            throw ValueNetworkError.incompatible("couches")
        }
        for layer in file.layers where layer.weights.count != layer.inputs * layer.outputs || layer.bias.count != layer.outputs {
            throw ValueNetworkError.incompatible("poids")
        }
        denseCount = file.denseCount
        modelCards = file.cardKeys.count
        catalogSize = catalogKeys.count
        var rowByKey: [String: Int32] = [:]
        for (index, key) in file.cardKeys.enumerated() { rowByKey[key] = Int32(index) }
        cardRows = .allocate(capacity: max(1, catalogKeys.count))
        for (id, key) in catalogKeys.enumerated() { cardRows[id] = rowByKey[key] ?? -1 }
        let built = file.layers.map { layer in
            let weights = UnsafeMutablePointer<Float>.allocate(capacity: layer.weights.count)
            weights.initialize(from: layer.weights, count: layer.weights.count)
            let bias = UnsafeMutablePointer<Float>.allocate(capacity: layer.bias.count)
            bias.initialize(from: layer.bias, count: layer.bias.count)
            return Layer(inputs: layer.inputs, outputs: layer.outputs, weights: weights, bias: bias)
        }
        layers = .allocate(capacity: built.count)
        layers.initialize(from: built, count: built.count)
        layerCount = built.count
        widest = file.layers.map(\.outputs).max() ?? 1
        let deckStart = (file.denseCount + 4 * file.cardKeys.count) * first.outputs
        usesDeck = first.weights[deckStart..<(deckStart + file.cardKeys.count * first.outputs)].contains { $0 != 0 }
    }

    static func forward(_ layer: Layer, offsets: UnsafeMutablePointer<Int>, values: UnsafeMutablePointer<Float>, count: Int, into output: UnsafeMutablePointer<Float>) {
        let lanes = SIMD16<Float>.scalarCount
        let width = layer.outputs
        var block = 0
        while block + lanes <= width {
            var sum = UnsafeRawPointer(layer.bias + block).loadUnaligned(as: SIMD16<Float>.self)
            let column = layer.weights + block
            for entry in 0..<count {
                sum.addProduct(SIMD16<Float>(repeating: values[entry]), UnsafeRawPointer(column + offsets[entry]).loadUnaligned(as: SIMD16<Float>.self))
            }
            UnsafeMutableRawPointer(output + block).storeBytes(of: sum, as: SIMD16<Float>.self)
            block += lanes
        }
        while block < width {
            var sum = layer.bias[block]
            for entry in 0..<count { sum += values[entry] * layer.weights[offsets[entry] + block] }
            output[block] = sum
            block += 1
        }
    }

    func probability(dense: UnsafeBufferPointer<Float>, cards: UnsafeBufferPointer<Int32>, catalogSize size: Int) -> Double {
        let capacity = max(denseCount + cards.count, widest)
        return withUnsafeTemporaryAllocation(of: Int.self, capacity: capacity) { offsetBuffer in
            withUnsafeTemporaryAllocation(of: Float.self, capacity: capacity) { valueBuffer in
                withUnsafeTemporaryAllocation(of: Float.self, capacity: widest) { activationBuffer in
                    let offsets = offsetBuffer.baseAddress!
                    let values = valueBuffer.baseAddress!
                    let activations = activationBuffer.baseAddress!
                    let first = layers[0]
                    var count = 0
                    for input in 0..<denseCount where dense[input] != 0 {
                        offsets[count] = input * first.outputs
                        values[count] = dense[input]
                        count += 1
                    }
                    if size == catalogSize {
                        for entry in cards {
                            let bag = Int(entry) / size
                            let row = cardRows[Int(entry) % size]
                            guard row >= 0, bag < ValueEncoding.bagCount else { continue }
                            offsets[count] = (denseCount + bag * modelCards + Int(row)) * first.outputs
                            values[count] = 1
                            count += 1
                        }
                    }
                    ValueNetwork.forward(first, offsets: offsets, values: values, count: count, into: activations)
                    var width = first.outputs
                    for index in 1..<layerCount {
                        let layer = layers[index]
                        count = 0
                        for input in 0..<width where activations[input] > 0 {
                            offsets[count] = input * layer.outputs
                            values[count] = activations[input]
                            count += 1
                        }
                        ValueNetwork.forward(layer, offsets: offsets, values: values, count: count, into: activations)
                        width = layer.outputs
                    }
                    return 1 / (1 + exp(-Double(activations[0])))
                }
            }
        }
    }
}

extension Game {
    static let learnedScale = 2000.0

    func learnedWinProbability(_ me: Int) -> Double? {
        guard let network = uses(.learnedAlternate, me) ? ValueNetwork.alternate : ValueNetwork.shared else { return nil }
        return withUnsafeTemporaryAllocation(of: Float.self, capacity: ValueEncoding.denseCount) { dense in
            withUnsafeTemporaryAllocation(of: Int32.self, capacity: ValueEncoding.cardSlots) { cards in
                var writer = ValueFeatureWriter(dense: dense, cards: cards, catalogSize: catalog.count)
                writeValueFeatures(for: me, into: &writer, includeDeck: network.usesDeck)
                return network.probability(dense: UnsafeBufferPointer(dense), cards: UnsafeBufferPointer(rebasing: cards[0..<writer.cardIndex]), catalogSize: catalog.count)
            }
        }
    }

    func learnedScore(_ me: Int) -> Double? {
        guard let probability = learnedWinProbability(me) else { return nil }
        var score = Game.learnedScale * (probability - 0.5)
        if players[me].gigs.count >= 7 && holdsSevenSafely(me) { score += 100_000 }
        if players[1 - me].gigs.count >= 7 && holdsSevenSafely(1 - me) { score -= 100_000 }
        return score
    }
}

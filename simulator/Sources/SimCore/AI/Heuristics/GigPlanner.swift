extension Game {
    func gigScore(_ gigs: [Gig], wantsMin: Bool, replacing replaced: Int = -1, with replacement: Int = 0) -> Double {
        gigScore(GigSummary(gigs, replacing: replaced, with: replacement), wantsMin: wantsMin)
    }

    func gigScore(_ summary: GigSummary, wantsMin: Bool) -> Double {
        var score = 0.0
        score += Double(summary.pairs) * 3
        if wantsMin { score += Double(summary.minCount) * 4 }
        if summary.hasHigh { score += 1.5 }
        if summary.distinct >= 3 { score += 1 }
        if !wantsMin { score += Double(summary.sum) * 0.05 }
        return score
    }

    func bestAdjustment(_ p: Int, up: Int, down: Int) -> (index: Int, value: Int)? {
        let gigs = players[p].gigs
        let wantsMin = players[p].wantsMinGigs
        let tally = GigTally(gigs)
        let baseline = gigScore(gigs, wantsMin: wantsMin)
        var best: (index: Int, value: Int, score: Double)?
        for index in gigs.indices {
            let gig = gigs[index]
            let low = max(1, gig.value - down)
            let high = min(gig.sides, gig.value + up)
            guard low <= high else { continue }
            for value in low...high where value != gig.value {
                let score = tally.map { gigScore($0.replacing(gig.value, with: value), wantsMin: wantsMin) }
                    ?? gigScore(gigs, wantsMin: wantsMin, replacing: index, with: value)
                if score > baseline, score > (best?.score ?? -1) { best = (index, value, score) }
            }
        }
        return best.map { ($0.index, $0.value) }
    }

    @discardableResult
    mutating func adjustGigBest(_ p: Int, maxDelta: Int) -> Bool {
        guard let choice = bestAdjustment(p, up: maxDelta, down: maxDelta) else { return false }
        adjustGig(p, index: choice.index, to: choice.value)
        return true
    }

    @discardableResult
    mutating func increaseGigBest(_ p: Int, by amount: Int) -> Bool {
        guard let choice = bestAdjustment(p, up: amount, down: 0) else { return false }
        adjustGig(p, index: choice.index, to: choice.value)
        return true
    }

    @discardableResult
    mutating func decreaseGigBest(_ p: Int, by amount: Int) -> Bool {
        guard let choice = bestAdjustment(p, up: 0, down: amount) else { return false }
        adjustGig(p, index: choice.index, to: choice.value)
        return true
    }

    func bestMatchingSet(_ p: Int) -> (index: Int, value: Int)? {
        let gigs = players[p].gigs
        let wantsMin = players[p].wantsMinGigs
        let baseline = gigScore(gigs, wantsMin: wantsMin)
        var best: (index: Int, value: Int, score: Double)?
        for index in gigs.indices {
            for other in gigs.indices where other != index {
                let value = gigs[other].value
                guard value != gigs[index].value, value <= gigs[index].sides else { continue }
                let score = gigScore(gigs, wantsMin: wantsMin, replacing: index, with: value)
                if score > baseline, score > (best?.score ?? -1) { best = (index, value, score) }
            }
        }
        return best.map { ($0.index, $0.value) }
    }

    @discardableResult
    mutating func setGigToMatchBest(_ p: Int) -> Bool {
        guard let choice = bestMatchingSet(p) else { return false }
        adjustGig(p, index: choice.index, to: choice.value)
        return true
    }

    func gigStealPriority(_ owner: Int, _ gig: Gig) -> Double {
        var score = Double(gig.value) * 0.1
        if players[owner].wantsMinGigs && gig.isMin { score += 5 }
        if players[owner].gigs.contains(where: { $0.value == gig.value }) { score += 3 }
        if gig.value >= 8 { score += 1 }
        return score
    }

    func bestGigSwap(_ p: Int, margin: Double) -> (mine: Int, theirs: Int)? {
        let wantsMin = players[p].wantsMinGigs
        let baseline = gigScore(players[p].gigs, wantsMin: wantsMin)
        var best: (mine: Int, theirs: Int, score: Double)?
        for i in players[p].gigs.indices {
            for j in players[1 - p].gigs.indices {
                let score = gigScore(players[p].gigs, wantsMin: wantsMin, replacing: i, with: players[1 - p].gigs[j].value)
                if score > baseline + margin, score > (best?.score ?? 0) { best = (i, j, score) }
            }
        }
        return best.map { ($0.mine, $0.theirs) }
    }

    func bestNetGigSwap(_ p: Int) -> (mine: Int, theirs: Int)? {
        let mine = players[p].gigs
        let theirs = players[1 - p].gigs
        guard !mine.isEmpty, !theirs.isEmpty else { return nil }
        var best: (own: Int, rival: Int, net: Double)?
        let ownBefore = gigScore(mine, wantsMin: players[p].wantsMinGigs)
        let rivalBefore = gigScore(theirs, wantsMin: players[1 - p].wantsMinGigs)
        for own in mine.indices {
            for rival in theirs.indices where mine[own].value != theirs[rival].value {
                let gain = gigScore(mine, wantsMin: players[p].wantsMinGigs, replacing: own, with: theirs[rival].value) - ownBefore
                let loss = gigScore(theirs, wantsMin: players[1 - p].wantsMinGigs, replacing: rival, with: mine[own].value) - rivalBefore
                let net = gain - loss
                if net > 1, net > (best?.net ?? 0) { best = (own, rival, net) }
            }
        }
        return best.map { ($0.own, $0.rival) }
    }
}

struct GigSummary {
    var pairs = 0
    var distinct = 0
    var minCount = 0
    var sum = 0
    var hasHigh = false

    init(_ gigs: [Gig], replacing replaced: Int = -1, with replacement: Int = 0) {
        gigs.withUnsafeBufferPointer { buffer in
            let count = buffer.count
            func value(_ index: Int) -> Int { index == replaced ? replacement : buffer[index].value }
            for index in 0..<count {
                let current = value(index)
                if current == 1 { minCount += 1 }
                if current >= 8 { hasHigh = true }
                sum += current
                var earlier = false
                for other in 0..<index where value(other) == current {
                    earlier = true
                    break
                }
                guard !earlier else { continue }
                distinct += 1
                var copies = 1
                for other in (index + 1)..<count where value(other) == current { copies += 1 }
                pairs += copies / 2
            }
        }
    }
}

struct GigTally {
    static let range = 1...31
    var counts = SIMD32<Int16>(repeating: 0)
    var summary = GigSummary([])
    var highCount = 0

    init?(_ gigs: [Gig]) {
        for gig in gigs {
            guard GigTally.range.contains(gig.value) else { return nil }
            counts[gig.value] += 1
            summary.sum += gig.value
            if gig.value == 1 { summary.minCount += 1 }
            if gig.value >= 8 { highCount += 1 }
        }
        for value in GigTally.range where counts[value] > 0 {
            summary.distinct += 1
            summary.pairs += Int(counts[value]) / 2
        }
        summary.hasHigh = highCount > 0
    }

    func replacing(_ old: Int, with new: Int) -> GigSummary {
        guard old != new, GigTally.range.contains(new) else { return summary }
        var result = summary
        let oldCount = Int(counts[old])
        let newCount = Int(counts[new])
        result.pairs += (oldCount - 1) / 2 - oldCount / 2 + (newCount + 1) / 2 - newCount / 2
        if oldCount == 1 { result.distinct -= 1 }
        if newCount == 0 { result.distinct += 1 }
        result.minCount += (new == 1 ? 1 : 0) - (old == 1 ? 1 : 0)
        result.sum += new - old
        result.hasHigh = highCount + (new >= 8 ? 1 : 0) - (old >= 8 ? 1 : 0) > 0
        return result
    }
}

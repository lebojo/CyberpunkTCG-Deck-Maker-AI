import Foundation

struct MCTSNode {
    let action: SearchAction?
    var children: [Int] = []
    var visits = 0
    var available = 0
    var total = 0.0
    var leafTotal = 0.0
    var leafVisits = 0
    var value = 0.0

    var mean: Double { visits > 0 ? total / Double(visits) : 0 }
}

struct MCTSTree {
    var nodes = [MCTSNode(action: nil)]
    var sum = 0.0
    var squares = 0.0
    var count = 0

    static let valueClamp = 3000.0
    static let trustedVisits = 2
    static let priorWeight = 0.001

    static func clamped(_ value: Double) -> Double {
        min(valueClamp, max(-valueClamp, value))
    }

    func child(of node: Int, playing action: SearchAction) -> Int? {
        nodes[node].children.first { nodes[$0].action == action }
    }

    mutating func addChild(to node: Int, action: SearchAction) -> Int {
        let index = nodes.count
        nodes.append(MCTSNode(action: action, available: 1))
        nodes[node].children.append(index)
        return index
    }

    var center: Double { count > 0 ? sum / Double(count) : 0 }

    var spread: Double {
        guard count > 1 else { return 1 }
        let mean = sum / Double(count)
        return max(1, (squares / Double(count) - mean * mean).squareRoot())
    }

    func select(from node: Int, legal: [SearchAction], exploration: Double) -> Int? {
        var best: (index: Int, score: Double)?
        let spread = self.spread
        let center = self.center
        for index in nodes[node].children {
            guard let action = nodes[index].action, legal.contains(action) else { continue }
            let child = nodes[index]
            let bonus = exploration * (log(Double(max(child.available, 1))) / Double(max(child.visits, 1))).squareRoot()
            let score = 0.5 + 0.5 * tanh((child.value - center) / spread) + bonus
            if score > (best?.score ?? -Double.infinity) { best = (index, score) }
        }
        return best?.index
    }

    mutating func backpropagate(_ path: [Int], value: Double) {
        sum += value
        squares += value * value
        count += 1
        if let leaf = path.last {
            nodes[leaf].leafTotal += value
            nodes[leaf].leafVisits += 1
        }
        for index in path {
            nodes[index].visits += 1
            nodes[index].total += value
        }
        for index in path.reversed() { refreshValue(index) }
    }

    mutating func refreshValue(_ index: Int) {
        let node = nodes[index]
        var best = node.leafVisits > 0 ? node.leafTotal / Double(node.leafVisits) : -Double.infinity
        for child in node.children where nodes[child].visits >= MCTSTree.trustedVisits {
            best = max(best, nodes[child].value)
        }
        nodes[index].value = best > -Double.infinity ? best : node.mean
    }

    func rerooted(at child: Int) -> MCTSTree {
        var tree = MCTSTree()
        tree.sum = sum
        tree.squares = squares
        tree.count = count
        let old = nodes[child]
        tree.nodes[0] = MCTSNode(action: nil, visits: old.visits, total: old.total, leafTotal: old.leafTotal, leafVisits: old.leafVisits, value: old.value)
        var queue = [(from: child, to: 0)]
        var head = 0
        while head < queue.count {
            let (from, to) = queue[head]
            head += 1
            for grandchild in nodes[from].children {
                let index = tree.nodes.count
                tree.nodes.append(nodes[grandchild])
                tree.nodes[index].children = []
                tree.nodes[to].children.append(index)
                queue.append((grandchild, index))
            }
        }
        return tree
    }

    func bestRootAction(among legal: [SearchAction], prior: [SearchAction: Double] = [:], minimumVisits: Int = 1) -> SearchAction? {
        var best: (action: SearchAction, score: Double)?
        for index in nodes[0].children {
            let child = nodes[index]
            guard let action = child.action, legal.contains(action), child.visits >= minimumVisits else { continue }
            let score = child.value + (prior[action] ?? 0) * MCTSTree.priorWeight
            if score > (best?.score ?? -Double.infinity) { best = (action, score) }
        }
        if best == nil, minimumVisits > 1 { return bestRootAction(among: legal, prior: prior, minimumVisits: 1) }
        return best?.action
    }
}

extension Game {
    func leafValue(_ world: Game, for p: Int, turnEnded: Bool, depth: Int) -> Double {
        if world.isOver { return world.evaluate(p) }
        var stopped = world
        stopped.finishTurn(p)
        let stopValue = deepValue(stopped, for: p, depth: depth)
        if turnEnded { return stopValue }
        var continued = world
        continued.greedyMainPhase(p)
        continued.finishTurn(p)
        return max(stopValue, deepValue(continued, for: p, depth: depth))
    }

    mutating func mctsMainPhase(_ p: Int) {
        let config = policies[p].config
        var steps = 0
        var tree = MCTSTree()
        while steps < config.maxSteps, !isOver {
            steps += 1
            let actions = candidateActions(p)
            guard actions.count > 1 else { return }
            let budget = max(config.iterations / 3, config.iterations - tree.nodes[0].visits)
            guard let action = mctsChoice(p, rootActions: actions, config: config, tree: &tree, iterations: budget) else { return }
            guard action != .endTurn, apply(action, p), !action.endsTurn else { return }
            if let child = tree.child(of: 0, playing: action) { tree = tree.rerooted(at: child) } else { tree = MCTSTree() }
        }
    }

    mutating func mctsChoice(_ p: Int, rootActions: [SearchAction], config: SearchConfig) -> SearchAction? {
        var tree = MCTSTree()
        return mctsChoice(p, rootActions: rootActions, config: config, tree: &tree, iterations: config.iterations)
    }

    mutating func mctsChoice(_ p: Int, rootActions candidates: [SearchAction], config: SearchConfig, tree: inout MCTSTree, iterations: Int) -> SearchAction? {
        let pool = (0..<max(1, config.worlds)).map { _ in determinizedWorld(for: p) }
        let baselines = pool.map { MCTSTree.clamped(leafValue($0, for: p, turnEnded: false, depth: config.depth)) }
        let scores = quickScores(candidates, worlds: Array(pool.prefix(3)), for: p)
        var shortlist = Array(scores.ranked.prefix(max(1, config.shortlist)))
        if let endIndex = candidates.firstIndex(of: .endTurn), scores.mean[endIndex] > -Double.infinity, !shortlist.contains(endIndex) {
            shortlist.append(endIndex)
        }
        var prior: [SearchAction: Double] = [:]
        for index in shortlist { prior[candidates[index]] = scores.mean[index] }
        let rootActions = shortlist.map { candidates[$0] }
        guard !rootActions.isEmpty else { return nil }

        for _ in 0..<max(1, iterations) {
            var world = pool[0]
            var worldIndex = 0
            var node = 0
            var path = [0]
            var turnEnded = false
            var depth = 0
            while depth < config.treeDepth, depth == 0 || !world.isOver {
                let legal = depth == 0 ? rootActions : world.candidateActions(p)
                for index in tree.nodes[node].children {
                    if let action = tree.nodes[index].action, legal.contains(action) { tree.nodes[index].available += 1 }
                }
                let next: Int
                if let untried = legal.first(where: { tree.child(of: node, playing: $0) == nil }) {
                    next = tree.addChild(to: node, action: untried)
                } else if let chosen = tree.select(from: node, legal: legal, exploration: config.exploration) {
                    next = chosen
                } else {
                    break
                }
                guard let action = tree.nodes[next].action else { break }
                if depth == 0 {
                    worldIndex = tree.nodes[next].visits % pool.count
                    world = pool[worldIndex]
                }
                path.append(next)
                node = next
                depth += 1
                let applied = world.apply(action, p)
                if action.endsTurn {
                    turnEnded = true
                    break
                }
                if !applied || tree.nodes[next].visits == 0 { break }
            }
            guard path.count > 1 else { break }
            let raw = MCTSTree.clamped(leafValue(world, for: p, turnEnded: turnEnded, depth: config.depth))
            tree.backpropagate(path, value: raw - baselines[worldIndex])
        }

        let minimumVisits = min(pool.count, max(1, iterations / rootActions.count))
        let choice = tree.bestRootAction(among: rootActions, prior: prior, minimumVisits: minimumVisits)
        if tracing, let choice {
            let ranked = tree.nodes[0].children.map { tree.nodes[$0] }.sorted { $0.value > $1.value }.prefix(5)
            note("P\(p) MCTS \(iterations) it: " + ranked.map { "\(String(describing: $0.action!)) n=\($0.visits) v=\(Int($0.value))" }.joined(separator: ", ") + " -> \(choice)")
        }
        return choice
    }
}

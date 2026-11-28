extension Game {
    static let gigDieHorizon = 2

    mutating func chooseGigDie(_ p: Int, options: [Int]) -> Int {
        if let controller = humanController(p) {
            let choice = controller.chooseGigDie(snapshot(for: p), options: options)
            return options.contains(choice) ? choice : heuristicGigDie(p, options: options)
        }
        let config = policies[p].config
        guard options.count > 1, policies[p].search, !config.legacy, !config.isSimulatedOpponent else { return heuristicGigDie(p, options: options) }
        let fallback = heuristicGigDie(p, options: options)
        var totals = [Double](repeating: 0, count: options.count)
        for _ in 0..<max(1, config.samples) {
            var world = determinizedWorld(for: p)
            world.policies = SidePair(Policy(search: false, config: config), Policy(search: false, config: policies[1 - p].config))
            for (index, sides) in options.enumerated() {
                var branch = world
                branch.rollGig(p, sides: sides)
                if !branch.isOver { branch.greedyMainPhase(p) }
                branch.finishTurn(p)
                totals[index] += deepValue(branch, for: p, depth: Game.gigDieHorizon)
            }
        }
        let best = options.indices.max { (totals[$0], options[$0] == fallback ? 1 : 0) < (totals[$1], options[$1] == fallback ? 1 : 0) }!
        if tracing {
            note("P\(p) gig die values: " + zip(options, totals).map { "d\($0) \(Int($1 / Double(max(1, config.samples))))" }.joined(separator: ", "))
        }
        return options[best]
    }
}

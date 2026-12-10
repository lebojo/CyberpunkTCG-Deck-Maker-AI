extension SiteDecider {
    mutating func answer(_ pending: SitePending, actions: [SiteAction]) -> SiteResponse {
        if let followUp = quickFollowUp(pending, actions: actions) { return followUp }
        switch pending.type ?? "" {
        case "attack_target": return attackTarget(pending, actions: actions)
        case "choose_steal_gig": return stealGig(actions)
        case "defense": return defense(pending, actions: actions)
        case "detonate_gear_choice": return gearToDefeat(actions)
        case "fixer_die_roll_choice": return fixerRollChoice(pending, actions: actions)
        case "johnny_rocking_renegade_target": return johnnyTarget(actions)
        default: return bestTarget(actions)
        }
    }

    func attackTarget(_ pending: SitePending, actions: [SiteAction]) -> SiteResponse {
        let targets = actions.all(.chooseAttackTarget)
        if let wanted = memo?["target"]?.stringValue, let action = targets.first(where: { matches($0, target: wanted) }) {
            return SiteResponse(action: action, reason: "Cible de l'attaque choisie au coup précédent.")
        }
        let attackerId = memo?["attacker"]?.stringValue ?? pending.sourceCard?.id
        guard let attackerId, let uid = index.unitUid[attackerId], let attacker = game.unit(me, uid) else {
            let fallback = targets.first { $0.payload?["targetType"]?.stringValue == "player" } ?? targets.first ?? actions[0]
            return SiteResponse(action: fallback, reason: "Attaquant inconnu : j'attaque les Gigs.")
        }
        let myPower = game.power(me, attacker, attacking: true)
        var best: (action: SiteAction, value: Double)?
        for action in targets {
            let value = attackValue(action, power: myPower, attacker: attacker)
            if value > (best?.value ?? -Double.infinity) { best = (action, value) }
        }
        return SiteResponse(action: best?.action ?? actions[0], reason: "Cible de l'attaque recalculée.")
    }

    func matches(_ action: SiteAction, target: String) -> Bool {
        if target == "player" { return action.payload?["targetType"]?.stringValue == "player" }
        return action.payload?["targetId"]?.stringValue == target
    }

    func attackValue(_ action: SiteAction, power: Int, attacker: FieldUnit) -> Double {
        if action.payload?["targetType"]?.stringValue == "player" {
            guard game.canStealGigs(me, attacker) else { return -1 }
            return Double(min(game.stealCount(forPower: power), game.players[rival].gigs.count)) * 30
        }
        guard let targetId = action.payload?["targetId"]?.stringValue, let uid = index.unitUid[targetId], let target = game.unit(rival, uid) else { return -2 }
        let targetPower = game.power(rival, target, attacking: false)
        if power > targetPower { return game.unitThreat(rival, target) * 1.3 }
        if power == targetPower && power > 0 { return game.unitThreat(rival, target) - game.unitThreat(me, attacker) * 0.9 }
        return -3
    }

    func stealGig(_ actions: [SiteAction]) -> SiteResponse {
        let ids = index.gigSiteIds[rival]
        var best: (action: SiteAction, value: Double)?
        for action in actions {
            guard let gigId = action.payload?["gigId"]?.stringValue, let position = ids.firstIndex(of: gigId), game.players[rival].gigs.indices.contains(position) else { continue }
            let value = game.gigStealPriority(me, game.players[rival].gigs[position])
            if value > (best?.value ?? -Double.infinity) { best = (action, value) }
        }
        return SiteResponse(action: best?.action ?? actions[0], reason: "Je vole le Gig le plus utile.")
    }

    mutating func defense(_ pending: SitePending, actions: [SiteAction]) -> SiteResponse {
        let pass = actions.first(.passDefense)
        let incoming = incomingAttack(pending)
        if let incoming, let block = blockChoice(incoming, actions: actions) { return block }
        var note = ""
        if let incoming, let window = actions.first(where: isQuickWindow), let plan = quickPlan(attackerUid: incoming.uid, target: incoming.target) {
            let name = siteName(of: plan.siteCardId) ?? game.name(plan.cardId)
            let gain = Int(plan.gain.rounded())
            if quickReactions {
                let memo: SiteJSON = .object([
                    "quick": .string(plan.siteCardId),
                    "quickCard": .string(name),
                    "quickAttacker": .string(incoming.siteId),
                    "turn": .integer(state.game?.turnNumber ?? 0),
                ])
                return SiteResponse(action: window, reason: "Je réagis avec \(name) (Quick, gain estimé \(gain)).", memo: memo)
            }
            note = " Quick jugé utile : \(name) (gain estimé \(gain)), non joué car les réactions Quick sont désactivées."
        }
        if game.canCallInReaction(me), let call = actions.first(.call) {
            return SiteResponse(action: call, reason: "J'appelle une Légende en réaction à l'attaque." + note)
        }
        return SiteResponse(action: pass ?? actions[0], reason: "Je laisse passer l'attaque." + note)
    }

    func incomingAttack(_ pending: SitePending) -> (uid: Int, siteId: String, target: AttackTarget)? {
        guard let attackerId = pending.sourceCard?.id ?? attackerNamed(in: pending.prompt), let uid = index.unitUid[attackerId],
              game.unit(rival, uid) != nil else { return nil }
        return (uid, attackerId, attackedTarget(in: pending.prompt))
    }

    func attackedTarget(in prompt: String?) -> AttackTarget {
        guard let prompt, let range = prompt.range(of: " unit attack on ") else { return .gigs }
        let tail = prompt[range.upperBound...]
        let name = String(tail.range(of: ". ").map { tail[..<$0.lowerBound] } ?? tail)
        guard let card = (mapper.me.field ?? []).first(where: { $0.name == name }), let uid = index.unitUid[card.id], game.unit(me, uid) != nil else { return .gigs }
        return .unit(uid)
    }

    func siteName(of siteId: String) -> String? {
        let mine = mapper.me
        let cards = (mine.hand ?? []) + (mine.field ?? []) + (mine.legends ?? [])
        return (cards + cards.flatMap { $0.attachments ?? [] }).first { $0.id == siteId }?.name
    }

    func gearToDefeat(_ actions: [SiteAction]) -> SiteResponse {
        let attackerId = memo?["quickAttacker"]?.stringValue
        var best: (action: SiteAction, value: Double)?
        for action in actions {
            guard let gearId = action.payload?["cardId"]?.stringValue else { continue }
            var value = -1.0
            for host in (state.rival?.field ?? []) + (state.rival?.legends ?? []) {
                guard let gear = (host.attachments ?? []).first(where: { $0.id == gearId }), let id = resolver.id(of: gear) else { continue }
                value = Double(game.profile(id).hints.gearRemovalPriority) * 10 + Double(game.stats(id).costValue)
                if let uid = index.unitUid[host.id], let unit = game.unit(rival, uid) { value += game.unitThreat(rival, unit) }
                if host.id == attackerId { value += 1000 }
            }
            if value > (best?.value ?? -Double.infinity) { best = (action, value) }
        }
        return SiteResponse(action: best?.action ?? actions[0], reason: "Je détruis le Gear le plus gênant.")
    }

    mutating func blockChoice(_ incoming: (uid: Int, siteId: String, target: AttackTarget), actions: [SiteAction]) -> SiteResponse? {
        let blocks = actions.all(.block)
        guard !blocks.isEmpty, let attacker = game.unit(rival, incoming.uid) else { return nil }
        let attackerUid = incoming.uid
        let target = incoming.target
        let attackPower = game.power(rival, attacker, attacking: true)
        guard let blocker = game.chooseBlocker(defender: me, attacker: rival, attackerUid: attackerUid, attackPower: attackPower, attackerCard: attacker.cardId, target: target),
              let blockerId = index.unitSiteId[blocker.uid],
              let action = blocks.first(where: { $0.referencedIds.contains(blockerId) }) else { return nil }
        return SiteResponse(action: action, reason: "Je bloque avec \(game.name(blocker.cardId)).")
    }

    func attackerNamed(in prompt: String?) -> String? {
        guard let prompt, let range = prompt.range(of: " is making a") else { return nil }
        let head = String(prompt[..<range.lowerBound])
        let candidates = (state.rival?.field ?? []).filter { card in
            guard let name = card.name else { return false }
            return head == name || head.hasSuffix(": " + name)
        }
        return (candidates.first { $0.exhausted == true } ?? candidates.first)?.id
    }

    func fixerRollChoice(_ pending: SitePending, actions: [SiteAction]) -> SiteResponse {
        let keep = actions.first { $0.type == "finish_pending_choice" }
        let reroll = actions.first { $0.type != "finish_pending_choice" }
        guard let roll = rolledDie(in: pending.prompt), let keep, let reroll else { return SiteResponse(action: keep ?? actions[0], reason: "Je garde le résultat.") }
        if roll.value * 2 >= roll.sides + 1 { return SiteResponse(action: keep, reason: "Je garde \(roll.value) sur le d\(roll.sides).") }
        return SiteResponse(action: reroll, reason: "Je relance le d\(roll.sides) : \(roll.value) est sous la moyenne.")
    }

    func rolledDie(in prompt: String?) -> (sides: Int, value: Int)? {
        guard let prompt, let match = prompt.firstMatch(of: /d(\d+) rolled (\d+)/), let sides = Int(match.1), let value = Int(match.2) else { return nil }
        return (sides, value)
    }

    func johnnyTarget(_ actions: [SiteAction]) -> SiteResponse {
        var best: (action: SiteAction, power: Int)?
        for action in actions {
            for id in action.referencedIds {
                guard let uid = index.unitUid[id], let unit = game.unit(me, uid), unit.lagging, !game.canAttackAtAll(me, unit) else { continue }
                let power = game.power(me, unit, attacking: true)
                if power > (best?.power ?? Int.min) { best = (action, power) }
            }
        }
        guard let choice = best?.action else { return bestTarget(actions) }
        return SiteResponse(action: choice, reason: "Johnny : l'Unit jouée ce tour peut attaquer les Units épuisées.")
    }

    func bestTarget(_ actions: [SiteAction]) -> SiteResponse {
        var best: (action: SiteAction, value: Double)?
        for action in actions where !SiteVerb.cancelAttack.matches(action) {
            let value = targetValue(action)
            if value > (best?.value ?? -Double.infinity) { best = (action, value) }
        }
        return SiteResponse(action: best?.action ?? actions[0], reason: "Choix de cible.")
    }

    func targetValue(_ action: SiteAction) -> Double {
        for id in action.referencedIds {
            guard let uid = index.unitUid[id], let side = index.side(ofUnit: id), let unit = game.unit(side, uid) else { continue }
            return side == rival ? game.unitThreat(rival, unit) : Double(game.power(me, unit, attacking: true)) * 0.1
        }
        return 0
    }
}

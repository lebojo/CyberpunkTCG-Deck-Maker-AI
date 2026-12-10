import Foundation

public enum DeckCheckupReport {
    static let listed = 5

    static func percent(_ value: Double?) -> String {
        value.map { Report.percent($0) } ?? "-"
    }

    static func points(_ value: Double?) -> String {
        value.map { String(format: "%+.1f", $0 * 100) } ?? "-"
    }

    static func group(_ group: DeckCheckup.ColorGroup) -> String {
        "\(group.id) \(percent(group.score)) ±\(percent(group.margin)) (\(group.decks) decks)"
    }

    public static func text(_ checkup: DeckCheckup) -> String {
        let pad = Report.pad
        var lines: [String] = []
        lines.append("Bilan de \(checkup.deckName) (\(checkup.colors)) : \(percent(checkup.score)) ±\(percent(checkup.margin)) sur \(checkup.games) parties contre \(checkup.opponents.count) decks")
        lines.append("")
        lines.append("Faiblesses (sous ta moyenne) : " + (checkup.weaknesses.isEmpty ? "aucune" : checkup.weaknesses.map(group).joined(separator: ", ")))
        lines.append("Forces (au-dessus de ta moyenne) : " + (checkup.strengths.isEmpty ? "aucune" : checkup.strengths.map(group).joined(separator: ", ")))
        lines.append("")
        lines.append("Pires adversaires :")
        for opponent in checkup.opponents.prefix(listed) {
            lines.append("  \(pad(opponent.name, 40)) \(pad(opponent.colors, 4)) \(percent(opponent.score))")
        }
        lines.append("Meilleurs adversaires :")
        for opponent in checkup.opponents.suffix(listed).reversed() {
            lines.append("  \(pad(opponent.name, 40)) \(pad(opponent.colors, 4)) \(percent(opponent.score))")
        }
        lines.append("")
        lines.append("Cartes (écart = win rate quand la carte est parmi les \(CardUsage.earlyCards) premières piochées − quand elle n'y est pas ; jouée / vendue / bloquée : part des parties où elle est piochée)")
        lines.append("  \(pad("Carte", 34)) Ex.  Piochée  Écart   Jouée  Vendue  Bloquée")
        for card in checkup.cards {
            lines.append("  \(pad(card.name, 34)) \(pad("\(card.copies)", 4)) \(pad(percent(card.drawnRate), 8)) \(pad(points(card.delta), 7)) \(pad(percent(card.playedRate), 6)) \(pad(percent(card.soldRate), 7)) \(percent(card.stuckRate))")
        }
        lines.append("")
        lines.append("Légendes (impact = variation de la probabilité de victoire estimée par l'IA, en points ; décisif = impact d'au moins +\(Int(ImpactTally.swingThreshold * 100)) points)")
        for legend in checkup.legends {
            var parts = ["appelée \(percent(legend.calledRate))"]
            if let turn = legend.averageCallTurn { parts.append(String(format: "tour %.1f", turn)) }
            if legend.callImpact != nil { parts.append("appel : impact \(points(legend.callImpact)), décisif \(percent(legend.callSwingRate))") }
            if legend.abilityUsesPerGame > 0 { parts.append(String(format: "capacité : %.2f par partie", legend.abilityUsesPerGame) + ", impact \(points(legend.abilityImpact)), décisive \(percent(legend.abilitySwingRate))") }
            if legend.goSoloRate > 0 { parts.append("Go Solo \(percent(legend.goSoloRate))") }
            lines.append("  \(pad(legend.name, 34)) " + parts.joined(separator: " · "))
        }
        lines.append("")
        lines.append("Combos (gain quand les deux cartes sont parmi les \(CardUsage.earlyCards) premières piochées, au-delà de chacune seule) :")
        lines.append(contentsOf: checkup.combos.isEmpty ? ["  aucun de significatif"] : checkup.combos.map(combo))
        lines.append("Anti-combos :")
        lines.append(contentsOf: checkup.antiCombos.isEmpty ? ["  aucun de significatif"] : checkup.antiCombos.map(combo))
        return lines.joined(separator: "\n")
    }

    static func combo(_ combo: DeckCheckup.Combo) -> String {
        "  \(combo.firstName) + \(combo.secondName) : \(points(combo.synergy)) ±\(String(format: "%.1f", combo.margin * 100)) (\(combo.gamesTogether) parties)"
    }

    public static func markdown(_ checkup: DeckCheckup) -> String {
        let cell = Report.markdownCell
        var lines: [String] = []
        lines.append("# Bilan : \(cell(checkup.deckName)) (\(checkup.colors))")
        lines.append("")
        lines.append("**\(percent(checkup.score))** ±\(percent(checkup.margin)) sur \(checkup.games) parties contre \(checkup.opponents.count) decks.")
        lines.append("")
        lines.append("| Couleurs | Win rate | Marge | Decks |")
        lines.append("|---|---|---|---|")
        for group in checkup.colorGroups {
            lines.append("| \(group.id) | **\(percent(group.score))** | ±\(percent(group.margin)) | \(group.decks) |")
        }
        lines.append("")
        lines.append("| Carte | Ex. | Piochée | Écart | Jouée | Vendue | Bloquée |")
        lines.append("|---|---|---|---|---|---|---|")
        for card in checkup.cards {
            lines.append("| \(cell(card.name)) | \(card.copies) | \(percent(card.drawnRate)) | \(points(card.delta)) | \(percent(card.playedRate)) | \(percent(card.soldRate)) | \(percent(card.stuckRate)) |")
        }
        lines.append("")
        lines.append("| Légende | Appelée | Tour | Impact appel | Appel décisif | Capacité / partie | Impact capacité | Go Solo |")
        lines.append("|---|---|---|---|---|---|---|---|")
        for legend in checkup.legends {
            lines.append("| \(cell(legend.name)) | \(percent(legend.calledRate)) | \(legend.averageCallTurn.map { String(format: "%.1f", $0) } ?? "-") | \(points(legend.callImpact)) | \(percent(legend.callSwingRate)) | \(String(format: "%.2f", legend.abilityUsesPerGame)) | \(points(legend.abilityImpact)) | \(percent(legend.goSoloRate)) |")
        }
        lines.append("")
        lines.append("| Combo | Gain | Marge | Parties ensemble |")
        lines.append("|---|---|---|---|")
        for combo in checkup.combos + checkup.antiCombos {
            lines.append("| \(cell(combo.firstName)) + \(cell(combo.secondName)) | \(points(combo.synergy)) | ±\(String(format: "%.1f", combo.margin * 100)) | \(combo.gamesTogether) |")
        }
        return lines.joined(separator: "\n") + "\n"
    }
}

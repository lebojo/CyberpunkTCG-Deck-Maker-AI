import Foundation

struct WithinOpponentEffects {
    let strata: [CardUsageStats]

    func cardEffect(_ card: Int) -> Double? {
        var covariance = 0.0
        var variance = 0.0
        for stats in strata where stats.all.games > 0 {
            let games = Double(stats.all.games)
            let early = stats.line(card).early
            let count = Double(early.games)
            covariance += early.score - count * stats.all.score / games
            variance += count - count * count / games
        }
        return variance > 0 ? covariance / variance : nil
    }

    func interaction(_ first: Int, _ second: Int) -> (effect: Double, margin: Double)? {
        var cross = [[Double]](repeating: [0, 0, 0], count: 3)
        var outcome = [0.0, 0.0, 0.0]
        var noise = 0.0
        var total = 0.0
        for stats in strata where stats.all.games > 0 {
            let games = Double(stats.all.games)
            let a = stats.line(first).early
            let b = stats.line(second).early
            let both = stats.pair(first, second)
            let means = [Double(a.games), Double(b.games), Double(both.games)]
            let raw = [[means[0], means[2], means[2]], [means[2], means[1], means[2]], [means[2], means[2], means[2]]]
            let scores = [a.score, b.score, both.score]
            let rate = stats.all.score / games
            for i in 0..<3 {
                outcome[i] += scores[i] - means[i] * stats.all.score / games
                for j in 0..<3 { cross[i][j] += raw[i][j] - means[i] * means[j] / games }
            }
            noise += games * rate * (1 - rate)
            total += games
        }
        guard total > 0, let inverse = Self.inverse(cross) else { return nil }
        let effect = (0..<3).reduce(0.0) { $0 + inverse[2][$1] * outcome[$1] }
        let variance = noise / total * inverse[2][2]
        guard variance > 0 else { return nil }
        return (effect, 1.96 * variance.squareRoot())
    }

    static func inverse(_ m: [[Double]]) -> [[Double]]? {
        let determinant = m[0][0] * (m[1][1] * m[2][2] - m[1][2] * m[2][1])
            - m[0][1] * (m[1][0] * m[2][2] - m[1][2] * m[2][0])
            + m[0][2] * (m[1][0] * m[2][1] - m[1][1] * m[2][0])
        guard abs(determinant) > 1e-9 else { return nil }
        let cofactors = (0..<3).map { i in
            (0..<3).map { j -> Double in
                let rows = (0..<3).filter { $0 != i }
                let columns = (0..<3).filter { $0 != j }
                let minor = m[rows[0]][columns[0]] * m[rows[1]][columns[1]] - m[rows[0]][columns[1]] * m[rows[1]][columns[0]]
                return (i + j) % 2 == 0 ? minor : -minor
            }
        }
        return (0..<3).map { i in (0..<3).map { j in cofactors[j][i] / determinant } }
    }
}

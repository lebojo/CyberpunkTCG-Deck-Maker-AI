public enum InteractiveGame {
    public static func play(catalog: CardCatalog, decks: [DeckList], humanSide: Int, seed: UInt64, firstPlayer: Int, policy: Policy, controller: any SeatController) -> GameSnapshot {
        var game = Game(catalog: catalog, decks: decks, seed: seed, firstPlayer: firstPlayer, tracing: true, policies: [policy, policy],
                        human: HumanSeat(side: humanSide, controller: controller))
        controller.gameDidUpdate(game.snapshot(for: humanSide))
        while !game.isOver, !controller.isAbandoned {
            game.playTurn()
            controller.gameDidUpdate(game.snapshot(for: humanSide))
        }
        return game.snapshot(for: humanSide)
    }
}

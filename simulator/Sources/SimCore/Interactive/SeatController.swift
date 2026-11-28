public protocol SeatController: AnyObject, Sendable {
    var isAbandoned: Bool { get }
    func keepOpeningHand(_ state: GameSnapshot) -> Bool
    func chooseGigDie(_ state: GameSnapshot, options: [Int]) -> Int
    func chooseAction(_ state: GameSnapshot, actions: [PlayerAction]) -> PlayerAction
    func chooseReaction(_ state: GameSnapshot, attack: IncomingAttack, stage: ReactionStage, options: [ReactionOption]) -> ReactionOption
    func chooseStolenGig(_ state: GameSnapshot, gigs: [Gig], remaining: Int) -> Int
    func gameDidUpdate(_ state: GameSnapshot)
}

struct HumanSeat: Sendable {
    let side: Int
    let controller: any SeatController
}

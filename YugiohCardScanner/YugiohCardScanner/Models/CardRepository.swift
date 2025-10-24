import Foundation

/// Protocol for card data persistence - allows easy swapping between SwiftData, Firebase, etc.
protocol CardRepository {
    func fetchAll() async throws -> [Card]
    func fetchSorted(by sortOption: CardSortOption) async throws -> [Card]
    func save(_ card: Card) async throws
    func delete(_ card: Card) async throws
    func cardExists(setCode: String) async throws -> Bool
}

enum CardSortOption {
    case dateNewest
    case dateOldest
    case priceHighest
    case priceLowest
    case nameAZ
    case nameZA
}

import SwiftUI

@MainActor
@Observable
final class CollectionViewModel {
    private let repository: CardRepository

    var cards: [Card] = []
    var sortOption: CardSortOption = .dateNewest {
        didSet {
            Task {
                await loadCards()
            }
        }
    }
    var isLoading = false
    var error: String?

    var totalValue: Double {
        cards.compactMap(\.price).reduce(0, +)
    }

    var cardCount: Int {
        cards.count
    }

    init(repository: CardRepository) {
        self.repository = repository
    }

    func loadCards() async {
        isLoading = true
        error = nil

        do {
            cards = try await repository.fetchSorted(by: sortOption)
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    func deleteCard(_ card: Card) async {
        do {
            try await repository.delete(card)
            await loadCards()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

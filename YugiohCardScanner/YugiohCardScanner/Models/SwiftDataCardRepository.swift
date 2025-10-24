import Foundation
import SwiftData

/// SwiftData implementation of CardRepository for local storage
final class SwiftDataCardRepository: CardRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetchAll() async throws -> [Card] {
        let descriptor = FetchDescriptor<Card>()
        return try modelContext.fetch(descriptor)
    }

    func fetchSorted(by sortOption: CardSortOption) async throws -> [Card] {
        var descriptor = FetchDescriptor<Card>()

        switch sortOption {
        case .dateNewest:
            descriptor.sortBy = [SortDescriptor(\Card.dateScanned, order: .reverse)]
        case .dateOldest:
            descriptor.sortBy = [SortDescriptor(\Card.dateScanned, order: .forward)]
        case .priceHighest:
            descriptor.sortBy = [SortDescriptor(\Card.price, order: .reverse)]
        case .priceLowest:
            descriptor.sortBy = [SortDescriptor(\Card.price, order: .forward)]
        case .nameAZ:
            descriptor.sortBy = [SortDescriptor(\Card.name, order: .forward)]
        case .nameZA:
            descriptor.sortBy = [SortDescriptor(\Card.name, order: .reverse)]
        }

        return try modelContext.fetch(descriptor)
    }

    func save(_ card: Card) async throws {
        modelContext.insert(card)
        try modelContext.save()
    }

    func delete(_ card: Card) async throws {
        modelContext.delete(card)
        try modelContext.save()
    }

    func cardExists(setCode: String) async throws -> Bool {
        var descriptor = FetchDescriptor<Card>(
            predicate: #Predicate { $0.setCode == setCode }
        )
        descriptor.fetchLimit = 1

        let results = try modelContext.fetch(descriptor)
        return !results.isEmpty
    }
}

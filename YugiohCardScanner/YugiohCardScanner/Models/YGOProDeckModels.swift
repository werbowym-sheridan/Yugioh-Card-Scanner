import Foundation

// MARK: - API Response Models (DTOs)

struct YGOProDeckResponse: Codable {
    let data: [CardDTO]
}

struct CardDTO: Codable {
    let id: Int
    let name: String
    let type: String
    let desc: String?
    let race: String?
    let cardSets: [CardSetDTO]?
    let cardImages: [CardImageDTO]
    let cardPrices: [CardPriceDTO]

    enum CodingKeys: String, CodingKey {
        case id, name, type, desc, race
        case cardSets = "card_sets"
        case cardImages = "card_images"
        case cardPrices = "card_prices"
    }
}

struct CardSetDTO: Codable {
    let setName: String
    let setCode: String
    let setRarity: String
    let setPrice: String

    enum CodingKeys: String, CodingKey {
        case setName = "set_name"
        case setCode = "set_code"
        case setRarity = "set_rarity"
        case setPrice = "set_price"
    }
}

struct CardImageDTO: Codable {
    let id: Int
    let imageUrl: String
    let imageUrlSmall: String

    enum CodingKeys: String, CodingKey {
        case id
        case imageUrl = "image_url"
        case imageUrlSmall = "image_url_small"
    }
}

struct CardPriceDTO: Codable {
    let cardmarketPrice: String?
    let tcgplayerPrice: String?
    let ebayPrice: String?
    let amazonPrice: String?

    enum CodingKeys: String, CodingKey {
        case cardmarketPrice = "cardmarket_price"
        case tcgplayerPrice = "tcgplayer_price"
        case ebayPrice = "ebay_price"
        case amazonPrice = "amazon_price"
    }
}

// MARK: - Mapping Extensions

extension CardDTO {
    /// Convert API DTO to domain Card model with specific set code
    /// - Parameters:
    ///   - setCode: The set code to match (e.g., "LOB-EN005"). If nil, uses first set.
    ///   - imageData: Optional image data for the card
    /// - Returns: Card model with data from the matching set, or nil if set code not found
    func toCard(setCode: String?, imageData: Data? = nil) -> Card? {
        guard let cardSets = cardSets, !cardSets.isEmpty else {
            // No sets available - can't create card without set code
            return nil
        }

        // If we have a set code, find the exact matching printing
        if let setCode = setCode {
            guard let matchingSet = cardSets.first(where: {
                $0.setCode.caseInsensitiveCompare(setCode) == .orderedSame
            }) else {
                // Set code provided but not found in this card's sets
                return nil
            }

            return Card(
                id: String(id),
                setCode: matchingSet.setCode,
                name: name,
                setName: matchingSet.setName,
                rarity: matchingSet.setRarity,
                price: Double(matchingSet.setPrice) ?? 0.0,
                imageData: imageData
            )
        }

        // No set code provided - use first set as fallback
        let firstSet = cardSets[0]
        return Card(
            id: String(id),
            setCode: firstSet.setCode,
            name: name,
            setName: firstSet.setName,
            rarity: firstSet.setRarity,
            price: Double(firstSet.setPrice) ?? 0.0,
            imageData: imageData
        )
    }

    /// Get all available printings of this card
    var allPrintings: [CardPrinting] {
        guard let cardSets = cardSets else { return [] }

        return cardSets.map { set in
            CardPrinting(
                setCode: set.setCode,
                setName: set.setName,
                rarity: set.setRarity,
                price: Double(set.setPrice) ?? 0.0
            )
        }
    }

    /// Get the best available price from all marketplaces
    var bestPrice: Double? {
        guard let prices = cardPrices.first else { return nil }

        let allPrices = [
            prices.tcgplayerPrice,
            prices.cardmarketPrice,
            prices.ebayPrice,
            prices.amazonPrice
        ]
        .compactMap { $0 }
        .compactMap { Double($0) }

        return allPrices.isEmpty ? nil : allPrices.min()
    }
}

// MARK: - Card Printing Model

struct CardPrinting {
    let setCode: String
    let setName: String
    let rarity: String
    let price: Double
}

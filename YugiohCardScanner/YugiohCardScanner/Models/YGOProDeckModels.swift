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
    /// Convert API DTO to domain Card model
    func toCard(imageData: Data? = nil) -> Card {
        // Get the first set's rarity and price, or use defaults
        let rarity = cardSets?.first?.setRarity
        let price = cardPrices.first?.tcgplayerPrice.flatMap { Double($0) } ?? 0.0

        return Card(
            id: String(id),
            name: name,
            rarity: rarity,
            price: price,
            imageData: imageData
        )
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

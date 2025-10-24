import Foundation
import SwiftData

@Model
final class Card {
    var id: String // YGOProdeck card ID (same for all printings)
    var setCode: String // Unique identifier for this specific printing (e.g., "LOB-EN005")
    var name: String // Card name
    var setName: String? // Set name (e.g., "Legend of Blue Eyes White Dragon")
    var rarity: String? // Rarity for this specific printing
    var price: Double? // Price for this specific printing
    var imageData: Data? // Stored card image
    var dateScanned: Date

    init(id: String, setCode: String, name: String, setName: String? = nil, rarity: String? = nil, price: Double? = nil, imageData: Data? = nil) {
        self.id = id
        self.setCode = setCode
        self.name = name
        self.setName = setName
        self.rarity = rarity
        self.price = price
        self.imageData = imageData
        self.dateScanned = Date()
    }
}

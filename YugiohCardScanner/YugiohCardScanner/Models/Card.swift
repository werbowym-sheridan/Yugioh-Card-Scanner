import Foundation
import SwiftData

@Model
final class Card {
    var id: String // YGOProdeck card ID
    var name: String
    var rarity: String?
    var price: Double?
    var imageData: Data? // Stored card image
    var dateScanned: Date

    init(id: String, name: String, rarity: String? = nil, price: Double? = nil, imageData: Data? = nil) {
        self.id = id
        self.name = name
        self.rarity = rarity
        self.price = price
        self.imageData = imageData
        self.dateScanned = Date()
    }
}

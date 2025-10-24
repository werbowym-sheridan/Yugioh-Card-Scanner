import SwiftUI

struct CardRowView: View {
    let card: Card

    var body: some View {
        HStack(spacing: 12) {
            // Card image
            cardImage
                .frame(width: 60, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 6))

            // Card info
            VStack(alignment: .leading, spacing: 4) {
                Text(card.name)
                    .font(.headline)
                    .lineLimit(2)

                if let rarity = card.rarity {
                    Text(rarity)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                HStack {
                    if let price = card.price {
                        Text("$\(price, specifier: "%.2f")")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(.green)
                    }

                    Spacer()

                    Text(card.dateScanned.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private var cardImage: some View {
        if let imageData = card.imageData,
           let uiImage = UIImage(data: imageData) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            ZStack {
                Rectangle()
                    .fill(.quaternary)

                Image(systemName: "photo")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    List {
        CardRowView(card: Card(
            id: "12345",
            name: "Dark Magician",
            rarity: "Ultra Rare",
            price: 15.99
        ))

        CardRowView(card: Card(
            id: "67890",
            name: "Blue-Eyes White Dragon",
            rarity: "Secret Rare",
            price: 45.50
        ))
    }
}

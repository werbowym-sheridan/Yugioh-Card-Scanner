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

                HStack(spacing: 4) {
                    if let setName = card.setName {
                        Text(setName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    if let rarity = card.rarity {
                        Text("•")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text(rarity)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Text(card.setCode)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .fontWeight(.medium)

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
            id: "46986414",
            setCode: "LOB-EN005",
            name: "Dark Magician",
            setName: "Legend of Blue Eyes White Dragon",
            rarity: "Ultra Rare",
            price: 15.99
        ))

        CardRowView(card: Card(
            id: "89631139",
            setCode: "SDK-001",
            name: "Blue-Eyes White Dragon",
            setName: "Starter Deck: Kaiba",
            rarity: "Ultra Rare",
            price: 45.50
        ))
    }
}

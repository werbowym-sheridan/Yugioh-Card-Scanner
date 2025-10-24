import SwiftUI

struct CardDetailView: View {
    @Environment(\.dismiss) private var dismiss
    let card: Card

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Card image
                    cardImage
                        .frame(maxWidth: 300)
                        .aspectRatio(0.7, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .shadow(radius: 10)

                    // Card details
                    VStack(alignment: .leading, spacing: 16) {
                        detailRow(label: "Name", value: card.name)

                        detailRow(label: "Set Code", value: card.setCode)

                        if let setName = card.setName {
                            detailRow(label: "Set", value: setName)
                        }

                        if let rarity = card.rarity {
                            detailRow(label: "Rarity", value: rarity)
                        }

                        if let price = card.price {
                            detailRow(label: "Price", value: "$\(price, specifier: "%.2f")")
                        }

                        detailRow(
                            label: "Scanned",
                            value: card.dateScanned.formatted(date: .long, time: .shortened)
                        )

                        detailRow(label: "Card ID", value: card.id)
                    }
                    .padding()
                    .background(.quaternary.opacity(0.3))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding()
            }
            .navigationTitle("Card Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var cardImage: some View {
        if let imageData = card.imageData,
           let uiImage = UIImage(data: imageData) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
        } else {
            ZStack {
                Rectangle()
                    .fill(.quaternary)
                    .aspectRatio(0.7, contentMode: .fit)

                VStack(spacing: 12) {
                    Image(systemName: "photo")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)

                    Text("No Image")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func detailRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
        }
    }
}

#Preview {
    CardDetailView(card: Card(
        id: "46986414",
        setCode: "LOB-EN005",
        name: "Dark Magician",
        setName: "Legend of Blue Eyes White Dragon",
        rarity: "Ultra Rare",
        price: 15.99
    ))
}

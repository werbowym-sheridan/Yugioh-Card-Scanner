import SwiftUI
import SwiftData

struct CollectionView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: CollectionViewModel?
    @State private var selectedCard: Card?

    var body: some View {
        NavigationStack {
            Group {
                if let viewModel = viewModel {
                    collectionContent(viewModel: viewModel)
                } else {
                    ProgressView()
                        .onAppear {
                            setupViewModel()
                        }
                }
            }
            .navigationTitle("Collection")
            .sheet(item: $selectedCard) { card in
                CardDetailView(card: card)
            }
        }
    }

    @ViewBuilder
    private func collectionContent(viewModel: CollectionViewModel) -> some View {
        if viewModel.isLoading {
            ProgressView()
        } else if viewModel.cards.isEmpty {
            emptyState
        } else {
            VStack(spacing: 0) {
                // Stats header
                statsHeader(viewModel: viewModel)

                // Cards list
                List {
                    ForEach(viewModel.cards) { card in
                        Button {
                            selectedCard = card
                        } label: {
                            CardRowView(card: card)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                Task {
                                    await viewModel.deleteCard(card)
                                }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    sortMenu(viewModel: viewModel)
                }
            }
            .task {
                await viewModel.loadCards()
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "rectangle.stack")
                .font(.system(size: 60))
                .foregroundStyle(.gray)

            Text("No Cards Yet")
                .font(.title2)
                .fontWeight(.bold)

            Text("Start scanning cards to build your collection")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .padding()
    }

    private func statsHeader(viewModel: CollectionViewModel) -> some View {
        HStack(spacing: 30) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Total Cards")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text("\(viewModel.cardCount)")
                    .font(.title2)
                    .fontWeight(.bold)
            }

            Divider()
                .frame(height: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text("Total Value")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text("$\(viewModel.totalValue, specifier: "%.2f")")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(.green)
            }

            Spacer()
        }
        .padding()
        .background(.quaternary.opacity(0.3))
    }

    private func sortMenu(viewModel: CollectionViewModel) -> some View {
        Menu {
            Section("Sort By") {
                Button {
                    viewModel.sortOption = .dateNewest
                } label: {
                    Label("Date (Newest)", systemImage: viewModel.sortOption == .dateNewest ? "checkmark" : "")
                }

                Button {
                    viewModel.sortOption = .dateOldest
                } label: {
                    Label("Date (Oldest)", systemImage: viewModel.sortOption == .dateOldest ? "checkmark" : "")
                }

                Button {
                    viewModel.sortOption = .priceHighest
                } label: {
                    Label("Price (Highest)", systemImage: viewModel.sortOption == .priceHighest ? "checkmark" : "")
                }

                Button {
                    viewModel.sortOption = .priceLowest
                } label: {
                    Label("Price (Lowest)", systemImage: viewModel.sortOption == .priceLowest ? "checkmark" : "")
                }

                Button {
                    viewModel.sortOption = .nameAZ
                } label: {
                    Label("Name (A-Z)", systemImage: viewModel.sortOption == .nameAZ ? "checkmark" : "")
                }

                Button {
                    viewModel.sortOption = .nameZA
                } label: {
                    Label("Name (Z-A)", systemImage: viewModel.sortOption == .nameZA ? "checkmark" : "")
                }
            }
        } label: {
            Label("Sort", systemImage: "arrow.up.arrow.down")
        }
    }

    private func setupViewModel() {
        let repository = SwiftDataCardRepository(modelContext: modelContext)
        viewModel = CollectionViewModel(repository: repository)
    }
}

#Preview {
    CollectionView()
        .modelContainer(for: Card.self, inMemory: true)
}

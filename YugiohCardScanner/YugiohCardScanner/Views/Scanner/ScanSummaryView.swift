import SwiftUI

struct ScanSummaryView: View {
    let sessionResults: [ScannedCardResult]
    let onClose: () -> Void
    let onGoToCollection: () -> Void

    private var successfulCards: [ScannedCardResult] {
        sessionResults.filter {
            if case .success = $0.status {
                return true
            }
            return false
        }
    }

    private var failedCards: [ScannedCardResult] {
        sessionResults.filter {
            if case .success = $0.status {
                return false
            }
            return true
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Stats Header
                VStack(spacing: 16) {
                    Image(systemName: successfulCards.isEmpty ? "exclamationmark.triangle" : "checkmark.circle.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(successfulCards.isEmpty ? .orange : .green)

                    Text(successfulCards.isEmpty ? "No Cards Added" : "Scan Complete!")
                        .font(.title)
                        .fontWeight(.bold)

                    HStack(spacing: 40) {
                        StatView(
                            value: "\(successfulCards.count)",
                            label: "Added",
                            color: .green
                        )

                        StatView(
                            value: "\(failedCards.count)",
                            label: "Failed",
                            color: .orange
                        )

                        StatView(
                            value: "\(sessionResults.count)",
                            label: "Total",
                            color: .blue
                        )
                    }
                }
                .padding()
                .background(.quaternary.opacity(0.3))

                // Results List
                if !sessionResults.isEmpty {
                    List {
                        if !successfulCards.isEmpty {
                            Section("Successfully Added") {
                                ForEach(successfulCards) { result in
                                    ScanResultRow(result: result)
                                }
                            }
                        }

                        if !failedCards.isEmpty {
                            Section("Issues") {
                                ForEach(failedCards) { result in
                                    ScanResultRow(result: result)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                } else {
                    ContentUnavailableView(
                        "No Cards Detected",
                        systemImage: "camera.viewfinder",
                        description: Text("Try scanning again with better lighting or positioning")
                    )
                }

                // Action Buttons
                VStack(spacing: 12) {
                    Button {
                        onGoToCollection()
                    } label: {
                        Label("View Collection", systemImage: "rectangle.stack")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(.blue)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button {
                        onClose()
                    } label: {
                        Text("Scan More Cards")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(.quaternary.opacity(0.3))
                            .foregroundStyle(.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding()
            }
            .navigationTitle("Scan Results")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        onClose()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

// MARK: - Stat View

struct StatView: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundStyle(color)

            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    ScanSummaryView(
        sessionResults: [
            ScannedCardResult(
                detectedName: "Dark Magician",
                detectedSetCode: "LOB-EN005",
                status: .success(cardName: "Dark Magician (LOB-EN005)")
            ),
            ScannedCardResult(
                detectedName: "Blue-Eyes White Dragon",
                detectedSetCode: "SDK-001",
                status: .success(cardName: "Blue-Eyes White Dragon (SDK-001)")
            ),
            ScannedCardResult(
                detectedName: "Unknown Card",
                detectedSetCode: nil,
                status: .notFound
            )
        ],
        onClose: {},
        onGoToCollection: {}
    )
}

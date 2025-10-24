import SwiftUI
import SwiftData

struct ScannerView: View {
    @Environment(\.modelContext) private var modelContext
    @Binding var selectedTab: Int
    @State private var viewModel: ScannerViewModel?

    var body: some View {
        NavigationStack {
            ZStack {
                if let viewModel = viewModel {
                    if viewModel.showingSummary {
                        // Show summary after scanning
                        ScanSummaryView(
                            sessionResults: viewModel.currentSessionCards,
                            onClose: {
                                viewModel.startNewScan()
                            },
                            onGoToCollection: {
                                // Switch to Collection tab (tab index 1)
                                selectedTab = 1
                                viewModel.showingSummary = false
                            }
                        )
                    } else {
                        // Show scanner
                        scannerContent(viewModel: viewModel)
                    }
                } else {
                    ProgressView()
                        .onAppear {
                            setupViewModel()
                        }
                }
            }
            .navigationTitle(viewModel?.showingSummary == true ? "" : "Scan Cards")
        }
    }

    @ViewBuilder
    private func scannerContent(viewModel: ScannerViewModel) -> some View {
        if viewModel.cameraPermissionGranted {
            ZStack {
                CameraView(
                    detectedCards: Bindable(viewModel).detectedCards,
                    isScanning: Bindable(viewModel).isScanning
                )
                .ignoresSafeArea()

                VStack {
                    // Live stats overlay at top
                    if viewModel.isScanning {
                        HStack(spacing: 20) {
                            StatBadge(
                                icon: "eye",
                                value: "\(viewModel.totalDetectionsCount)",
                                label: "Detected",
                                color: .blue
                            )

                            StatBadge(
                                icon: "checkmark.circle",
                                value: "\(viewModel.successfulScansCount)",
                                label: "Added",
                                color: .green
                            )
                        }
                        .padding()
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding()
                    }

                    Spacer()

                    // Control buttons at bottom
                    HStack(spacing: 16) {
                        if viewModel.isScanning {
                            Button {
                                viewModel.finishScanning()
                            } label: {
                                Label("Done", systemImage: "checkmark.circle.fill")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 32)
                                    .padding(.vertical, 16)
                                    .background(.green)
                                    .clipShape(Capsule())
                            }
                        } else {
                            Button {
                                viewModel.startScanning()
                            } label: {
                                Label("Start Scanning", systemImage: "camera.viewfinder")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 32)
                                    .padding(.vertical, 16)
                                    .background(.blue)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    .padding(.bottom, 40)
                }
            }
        } else {
            VStack(spacing: 20) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.gray)

                Text("Camera Access Required")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("Please allow camera access to scan Yu-Gi-Oh! cards")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)

                Button("Enable Camera") {
                    viewModel.checkCameraPermission()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
    }

    private func setupViewModel() {
        let repository = SwiftDataCardRepository(modelContext: modelContext)
        viewModel = ScannerViewModel(repository: repository)
        viewModel?.checkCameraPermission()
    }
}

// MARK: - Stat Badge

struct StatBadge: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption)
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
            }
            .foregroundStyle(color)

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Scan Result Row

struct ScanResultRow: View {
    let result: ScannedCardResult

    var body: some View {
        HStack {
            Image(systemName: result.status.icon)
                .foregroundStyle(result.status.color)
                .font(.title3)

            VStack(alignment: .leading) {
                Text(result.displayText)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text(result.status.message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding()
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

#Preview {
    @Previewable @State var selectedTab = 0
    return ScannerView(selectedTab: $selectedTab)
        .modelContainer(for: Card.self, inMemory: true)
}

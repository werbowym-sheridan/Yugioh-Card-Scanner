import SwiftUI
import SwiftData

struct ScannerView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: ScannerViewModel?

    var body: some View {
        NavigationStack {
            ZStack {
                if let viewModel = viewModel {
                    scannerContent(viewModel: viewModel)
                } else {
                    ProgressView()
                        .onAppear {
                            setupViewModel()
                        }
                }
            }
            .navigationTitle("Scan Cards")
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
                    Spacer()

                    // Scanned cards results
                    if !viewModel.scannedCards.isEmpty {
                        ScrollView {
                            VStack(spacing: 8) {
                                ForEach(viewModel.scannedCards) { result in
                                    ScanResultRow(result: result)
                                }
                            }
                            .padding()
                        }
                        .frame(maxHeight: 300)
                        .background(.ultraThinMaterial)
                    }

                    // Control buttons
                    HStack(spacing: 20) {
                        if viewModel.isScanning {
                            Button {
                                viewModel.stopScanning()
                            } label: {
                                Label("Stop", systemImage: "stop.circle.fill")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .padding()
                                    .background(.red)
                                    .clipShape(Capsule())
                            }
                        } else {
                            Button {
                                viewModel.startScanning()
                            } label: {
                                Label("Scan", systemImage: "camera.viewfinder")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .padding()
                                    .background(.blue)
                                    .clipShape(Capsule())
                            }
                        }

                        if !viewModel.scannedCards.isEmpty {
                            Button {
                                viewModel.clearResults()
                            } label: {
                                Label("Clear", systemImage: "trash")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .padding()
                                    .background(.gray)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    .padding(.bottom, 40)
                }

                // Detected cards overlay
                if viewModel.isScanning && !viewModel.detectedCards.isEmpty {
                    VStack {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Detected: \(viewModel.detectedCards.count)")
                                    .font(.headline)

                                Button("Process Cards") {
                                    viewModel.processDetectedCards()
                                }
                                .buttonStyle(.borderedProminent)
                            }
                            .padding()
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                            Spacer()
                        }
                        .padding()

                        Spacer()
                    }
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

// MARK: - Scan Result Row

struct ScanResultRow: View {
    let result: ScannedCardResult

    var body: some View {
        HStack {
            Image(systemName: result.status.icon)
                .foregroundStyle(result.status.color)
                .font(.title3)

            VStack(alignment: .leading) {
                Text(result.detectedName)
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
    ScannerView()
        .modelContainer(for: Card.self, inMemory: true)
}

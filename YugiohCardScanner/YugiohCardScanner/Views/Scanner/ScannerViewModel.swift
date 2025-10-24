import SwiftUI
import AVFoundation

@MainActor
@Observable
final class ScannerViewModel {
    private let apiService = YGOProDeckService.shared
    private let repository: CardRepository

    var isScanning = false
    var detectedCards: [DetectedCard] = []
    var scannedCards: [ScannedCardResult] = []
    var error: String?
    var cameraPermissionGranted = false

    init(repository: CardRepository) {
        self.repository = repository
    }

    func checkCameraPermission() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            cameraPermissionGranted = true
        case .notDetermined:
            requestCameraPermission()
        default:
            cameraPermissionGranted = false
            error = "Camera permission denied. Please enable in Settings."
        }
    }

    private func requestCameraPermission() {
        Task {
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            await MainActor.run {
                cameraPermissionGranted = granted
                if !granted {
                    error = "Camera permission is required to scan cards."
                }
            }
        }
    }

    func startScanning() {
        guard cameraPermissionGranted else {
            checkCameraPermission()
            return
        }

        isScanning = true
        scannedCards.removeAll()
        error = nil
    }

    func stopScanning() {
        isScanning = false
    }

    func processDetectedCards() {
        Task {
            for detectedCard in detectedCards {
                // Skip if already processing or processed
                if scannedCards.contains(where: { $0.detectedName == detectedCard.name }) {
                    continue
                }

                // Add as processing
                let result = ScannedCardResult(
                    detectedName: detectedCard.name,
                    status: .processing
                )
                scannedCards.append(result)

                // Search for card in API
                await searchAndSaveCard(detectedCard: detectedCard, result: result)
            }
        }
    }

    private func searchAndSaveCard(detectedCard: DetectedCard, result: ScannedCardResult) async {
        do {
            // Try exact match first
            var cardDTO = try await apiService.searchCard(name: detectedCard.name)

            // If no exact match, try fuzzy search
            if cardDTO == nil {
                let fuzzyResults = try await apiService.searchCardFuzzy(name: detectedCard.name)
                cardDTO = fuzzyResults.first
            }

            guard let cardDTO = cardDTO else {
                updateResult(result, status: .notFound)
                return
            }

            // Check if card already exists in collection
            let exists = try await repository.cardExists(id: String(cardDTO.id))
            if exists {
                updateResult(result, status: .alreadyExists(cardName: cardDTO.name))
                return
            }

            // Download card image
            var imageData: Data?
            if let imageURL = cardDTO.cardImages.first?.imageUrl {
                imageData = try? await apiService.downloadImage(from: imageURL)
            }

            // Create and save card
            let card = cardDTO.toCard(imageData: imageData)
            try await repository.save(card)

            updateResult(result, status: .success(cardName: cardDTO.name))

        } catch {
            updateResult(result, status: .error(error.localizedDescription))
        }
    }

    private func updateResult(_ result: ScannedCardResult, status: ScanStatus) {
        if let index = scannedCards.firstIndex(where: { $0.id == result.id }) {
            scannedCards[index].status = status
        }
    }

    func clearResults() {
        scannedCards.removeAll()
        detectedCards.removeAll()
    }
}

// MARK: - Scanned Card Result

struct ScannedCardResult: Identifiable {
    let id = UUID()
    let detectedName: String
    var status: ScanStatus
}

enum ScanStatus {
    case processing
    case success(cardName: String)
    case alreadyExists(cardName: String)
    case notFound
    case error(String)

    var icon: String {
        switch self {
        case .processing:
            return "hourglass"
        case .success:
            return "checkmark.circle.fill"
        case .alreadyExists:
            return "exclamationmark.circle.fill"
        case .notFound:
            return "questionmark.circle.fill"
        case .error:
            return "xmark.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .processing:
            return .blue
        case .success:
            return .green
        case .alreadyExists:
            return .orange
        case .notFound:
            return .yellow
        case .error:
            return .red
        }
    }

    var message: String {
        switch self {
        case .processing:
            return "Processing..."
        case .success(let name):
            return "Added: \(name)"
        case .alreadyExists(let name):
            return "Already have: \(name)"
        case .notFound:
            return "Card not found"
        case .error(let message):
            return "Error: \(message)"
        }
    }
}

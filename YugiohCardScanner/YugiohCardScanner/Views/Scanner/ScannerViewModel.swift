import SwiftUI
import AVFoundation

@MainActor
@Observable
final class ScannerViewModel {
    private let apiService = YGOProDeckService.shared
    private let repository: CardRepository

    var isScanning = false
    var detectedCards: [DetectedCard] = [] {
        didSet {
            // Auto-process new detections in real-time
            if isScanning && !detectedCards.isEmpty {
                processNewDetections()
            }
        }
    }
    var scannedCards: [ScannedCardResult] = []
    var error: String?
    var cameraPermissionGranted = false
    var showingSummary = false
    var currentSessionCards: [ScannedCardResult] = [] // Cards added in current scan session

    private var processedKeys = Set<String>() // Track what we've already processed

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

        // Start new scan session
        isScanning = true
        scannedCards.removeAll()
        currentSessionCards.removeAll()
        processedKeys.removeAll()
        detectedCards.removeAll()
        error = nil
        showingSummary = false
    }

    func finishScanning() {
        // Stop scanning and show summary
        isScanning = false
        currentSessionCards = scannedCards
        showingSummary = true
    }

    func startNewScan() {
        // Reset for a new scan session
        showingSummary = false
        startScanning()
    }

    private func processNewDetections() {
        // Auto-process newly detected cards in real-time
        Task {
            for detectedCard in detectedCards {
                // Create unique key for this detection
                let detectionKey = "\(detectedCard.name ?? "")|\(detectedCard.setCode ?? "")"

                // Skip if already processed in this session
                if processedKeys.contains(detectionKey) {
                    continue
                }

                processedKeys.insert(detectionKey)

                // Add as processing
                let result = ScannedCardResult(
                    detectedName: detectedCard.name,
                    detectedSetCode: detectedCard.setCode,
                    status: .processing
                )
                scannedCards.append(result)

                // Search for card in API (runs automatically!)
                await searchAndSaveCard(detectedCard: detectedCard, result: result)
            }
        }
    }

    private func searchAndSaveCard(detectedCard: DetectedCard, result: ScannedCardResult) async {
        do {
            // Need at least a name or set code to search
            guard detectedCard.name != nil || detectedCard.setCode != nil else {
                updateResult(result, status: .error("No card name or set code detected"))
                return
            }

            var cardDTO: CardDTO?

            // If we have a set code, we can be more precise
            if let setCode = detectedCard.setCode {
                // Check if this specific printing already exists
                let exists = try await repository.cardExists(setCode: setCode)
                if exists {
                    updateResult(result, status: .alreadyExists(cardName: detectedCard.name ?? setCode))
                    return
                }
            }

            // Search by name if available
            if let name = detectedCard.name {
                // Try exact match first
                cardDTO = try await apiService.searchCard(name: name)

                // If no exact match, try fuzzy search
                if cardDTO == nil {
                    let fuzzyResults = try await apiService.searchCardFuzzy(name: name)
                    cardDTO = fuzzyResults.first
                }
            }

            guard let cardDTO = cardDTO else {
                updateResult(result, status: .notFound)
                return
            }

            // Download card image
            var imageData: Data?
            if let imageURL = cardDTO.cardImages.first?.imageUrl {
                imageData = try? await apiService.downloadImage(from: imageURL)
            }

            // Create card with set code if available
            guard let card = cardDTO.toCard(setCode: detectedCard.setCode, imageData: imageData) else {
                if let setCode = detectedCard.setCode {
                    updateResult(result, status: .error("Set code \(setCode) not found for this card"))
                } else {
                    updateResult(result, status: .error("Could not create card"))
                }
                return
            }

            // Save the card
            try await repository.save(card)

            let displayName = "\(card.name)\(card.setCode != "" ? " (\(card.setCode))" : "")"
            updateResult(result, status: .success(cardName: displayName))

        } catch {
            updateResult(result, status: .error(error.localizedDescription))
        }
    }

    private func updateResult(_ result: ScannedCardResult, status: ScanStatus) {
        if let index = scannedCards.firstIndex(where: { $0.id == result.id }) {
            scannedCards[index].status = status
        }
    }

    var successfulScansCount: Int {
        scannedCards.filter {
            if case .success = $0.status {
                return true
            }
            return false
        }.count
    }

    var totalDetectionsCount: Int {
        scannedCards.count
    }
}

// MARK: - Scanned Card Result

struct ScannedCardResult: Identifiable {
    let id = UUID()
    let detectedName: String?
    let detectedSetCode: String?
    var status: ScanStatus

    var detectionKey: String {
        "\(detectedName ?? "")|\(detectedSetCode ?? "")"
    }

    var displayText: String {
        if let name = detectedName, let setCode = detectedSetCode {
            return "\(name) (\(setCode))"
        } else if let name = detectedName {
            return name
        } else if let setCode = detectedSetCode {
            return setCode
        } else {
            return "Unknown"
        }
    }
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

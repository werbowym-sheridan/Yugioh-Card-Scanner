import SwiftUI
import AVFoundation
import Vision

struct CameraView: UIViewControllerRepresentable {
    @Binding var detectedCards: [DetectedCard]
    @Binding var isScanning: Bool

    func makeUIViewController(context: Context) -> CameraViewController {
        let controller = CameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: CameraViewController, context: Context) {
        if isScanning {
            uiViewController.startScanning()
        } else {
            uiViewController.stopScanning()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(detectedCards: $detectedCards)
    }

    class Coordinator: NSObject, CameraViewControllerDelegate {
        @Binding var detectedCards: [DetectedCard]

        init(detectedCards: Binding<[DetectedCard]>) {
            _detectedCards = detectedCards
        }

        func didDetectCards(_ cards: [DetectedCard]) {
            DispatchQueue.main.async {
                self.detectedCards = cards
            }
        }
    }
}

// MARK: - Camera View Controller

protocol CameraViewControllerDelegate: AnyObject {
    func didDetectCards(_ cards: [DetectedCard])
}

class CameraViewController: UIViewController {
    weak var delegate: CameraViewControllerDelegate?

    private var captureSession: AVCaptureSession?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private let videoOutput = AVCaptureVideoDataOutput()

    private var isScanning = false
    private var detectedCardNames: Set<String> = []
    private var lastScanTime = Date()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupCamera()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    private func setupCamera() {
        let captureSession = AVCaptureSession()
        captureSession.sessionPreset = .high

        guard let videoCaptureDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let videoInput = try? AVCaptureDeviceInput(device: videoCaptureDevice),
              captureSession.canAddInput(videoInput) else {
            return
        }

        captureSession.addInput(videoInput)

        videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "videoQueue"))
        if captureSession.canAddOutput(videoOutput) {
            captureSession.addOutput(videoOutput)
        }

        let previewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        previewLayer.frame = view.bounds
        previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(previewLayer)

        self.captureSession = captureSession
        self.previewLayer = previewLayer
    }

    func startScanning() {
        guard let captureSession = captureSession, !captureSession.isRunning else {
            return
        }

        isScanning = true
        detectedCardNames.removeAll()

        DispatchQueue.global(qos: .userInitiated).async {
            captureSession.startRunning()
        }
    }

    func stopScanning() {
        guard let captureSession = captureSession, captureSession.isRunning else {
            return
        }

        isScanning = false

        DispatchQueue.global(qos: .userInitiated).async {
            captureSession.stopRunning()
        }
    }
}

// MARK: - Video Output Delegate

extension CameraViewController: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard isScanning else { return }

        // Throttle scanning to avoid excessive processing
        let now = Date()
        guard now.timeIntervalSince(lastScanTime) > 0.5 else { return }
        lastScanTime = now

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            return
        }

        performTextDetection(on: pixelBuffer)
    }

    private func performTextDetection(on pixelBuffer: CVPixelBuffer) {
        let request = VNRecognizeTextRequest { [weak self] request, error in
            guard let observations = request.results as? [VNRecognizedTextObservation] else {
                return
            }

            self?.processTextObservations(observations)
        }

        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US"]
        request.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])

        do {
            try handler.perform([request])
        } catch {
            print("Text detection error: \(error)")
        }
    }

    private func processTextObservations(_ observations: [VNRecognizedTextObservation]) {
        var detectedCardNames: [String] = []
        var detectedSetCodes: [String] = []

        // First pass: collect all card names and set codes
        for observation in observations {
            guard let topCandidate = observation.topCandidates(1).first else {
                continue
            }

            let text = topCandidate.string.trimmingCharacters(in: .whitespaces)

            // Check if it's a set code
            if isSetCode(text) {
                if !detectedSetCodes.contains(text) {
                    detectedSetCodes.append(text)
                }
            }
            // Check if it's a card name
            else if isLikelyCardName(text) {
                if !detectedCardNames.contains(text) {
                    detectedCardNames.append(text)
                }
            }
        }

        // Second pass: create DetectedCard objects
        // Strategy: If we have equal numbers, pair them. Otherwise, report all separately.
        var cards: [DetectedCard] = []

        if !detectedSetCodes.isEmpty && detectedSetCodes.count == detectedCardNames.count {
            // Perfect pairing - create cards with both name and set code
            for (index, name) in detectedCardNames.enumerated() {
                let setCode = detectedSetCodes[index]
                let cardKey = "\(name)|\(setCode)"
                if !self.detectedCardNames.contains(cardKey) {
                    cards.append(DetectedCard(name: name, setCode: setCode, confidence: 1.0))
                    self.detectedCardNames.insert(cardKey)
                }
            }
        } else {
            // Unpaired - create cards with whatever we have
            for name in detectedCardNames {
                if !self.detectedCardNames.contains(name) {
                    cards.append(DetectedCard(name: name, setCode: nil, confidence: 1.0))
                    self.detectedCardNames.insert(name)
                }
            }

            // Also add set codes separately if we have them
            for setCode in detectedSetCodes {
                if !self.detectedCardNames.contains(setCode) {
                    cards.append(DetectedCard(name: nil, setCode: setCode, confidence: 1.0))
                    self.detectedCardNames.insert(setCode)
                }
            }
        }

        if !cards.isEmpty {
            delegate?.didDetectCards(cards)
        }
    }

    private func isSetCode(_ text: String) -> Bool {
        // Yu-Gi-Oh set codes follow patterns like:
        // LOB-EN005, SDK-001, YGLD-ENA03, MAGO-EN031
        // Format: [2-5 letters]-[2-3 letters/numbers][2-4 digits]

        let trimmed = text.trimmingCharacters(in: .whitespaces)

        // Basic length check
        guard trimmed.count >= 7 && trimmed.count <= 15 else { return false }

        // Must contain a hyphen
        guard trimmed.contains("-") else { return false }

        // Pattern matching for set codes
        // Matches: LOB-EN005, SDK-001, YGLD-ENA03, etc.
        let patterns = [
            "^[A-Z]{2,5}-[A-Z]{2}[0-9]{3,4}$",      // LOB-EN005
            "^[A-Z]{2,5}-[A-Z]{3}[0-9]{2,3}$",      // YGLD-ENA03
            "^[A-Z]{2,5}-[0-9]{3}$",                 // SDK-001
            "^[A-Z0-9]{2,5}-[A-Z]{2}[0-9]{3,4}$"   // More flexible
        ]

        for pattern in patterns {
            if trimmed.range(of: pattern, options: .regularExpression) != nil {
                return true
            }
        }

        return false
    }

    private func isLikelyCardName(_ text: String) -> Bool {
        // Basic filtering - card names are usually 3+ characters
        guard text.count >= 3 else { return false }

        // Skip if it looks like a set code
        if isSetCode(text) {
            return false
        }

        // Filter out common OCR artifacts
        let lowercased = text.lowercased()
        let excludedWords = ["copyright", "konami", "©", "atk", "def", "level", "attribute"]

        return !excludedWords.contains(where: { lowercased.contains($0) })
    }
}

// MARK: - Detected Card Model

struct DetectedCard: Identifiable {
    let id = UUID()
    let name: String?
    let setCode: String?
    let confidence: Float

    var displayText: String {
        if let name = name, let setCode = setCode {
            return "\(name) (\(setCode))"
        } else if let name = name {
            return name
        } else if let setCode = setCode {
            return setCode
        } else {
            return "Unknown"
        }
    }
}

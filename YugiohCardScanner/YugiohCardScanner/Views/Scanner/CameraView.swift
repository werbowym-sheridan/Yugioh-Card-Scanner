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
        var detectedCards: [DetectedCard] = []

        for observation in observations {
            guard let topCandidate = observation.topCandidates(1).first else {
                continue
            }

            let text = topCandidate.string

            // Filter out common non-card text
            guard isLikelyCardName(text) else {
                continue
            }

            // Avoid duplicate detections
            if !detectedCardNames.contains(text) {
                detectedCardNames.insert(text)
                detectedCards.append(DetectedCard(name: text, confidence: topCandidate.confidence))
            }
        }

        if !detectedCards.isEmpty {
            delegate?.didDetectCards(detectedCards)
        }
    }

    private func isLikelyCardName(_ text: String) -> Bool {
        // Basic filtering - card names are usually 3+ characters
        // and don't start with numbers
        guard text.count >= 3 else { return false }
        guard let firstChar = text.first, !firstChar.isNumber else { return false }

        // Filter out common OCR artifacts
        let lowercased = text.lowercased()
        let excludedWords = ["copyright", "konami", "©", "atk", "def", "level"]

        return !excludedWords.contains(where: { lowercased.contains($0) })
    }
}

// MARK: - Detected Card Model

struct DetectedCard: Identifiable {
    let id = UUID()
    let name: String
    let confidence: Float
}

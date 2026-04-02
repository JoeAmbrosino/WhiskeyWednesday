import SwiftUI
import UIKit
@preconcurrency import Vision
import AVFoundation

// MARK: - Camera Preloader (for warming up the camera system)

/// A hidden view that initializes the camera system without displaying it.
/// Use this in a parent view to pre-warm the camera before showing the full scanner.
struct CameraPreloader: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.allowsEditing = false
        picker.delegate = context.coordinator
        // Don't show it - just create it to warm up the system
        picker.view.isHidden = true
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        // No-op delegate - we're just warming up the camera
    }
}

// MARK: - UIImagePickerController wrapper

struct ImagePickerView: UIViewControllerRepresentable {
    let sourceType: UIImagePickerController.SourceType
    let onImage: (UIImage) -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.allowsEditing = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePickerView

        init(_ parent: ImagePickerView) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImage(image)
            }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.onCancel()
        }
    }
}

// MARK: - Vision OCR helper

enum BottleOCR {
    private static let noisePatterns: [String] = [
        "distilled", "bottled", "product of", "produced", "distributed",
        "imported", "established", "contents", "serving", "alcohol",
        "net contents", "government warning", "contains sulfites",
        "aged in oak", "aged in new", "matured in", "casked",
        "registered", "trademark", "all rights", "reserved",
        "batch", "barrel", "cask no", "bottle no", "lot no",
        "vol", "proof", "abv"
    ]

    static func extractWhiskeyName(from image: UIImage) async -> String {
        await withCheckedContinuation { continuation in
            guard let cgImage = image.cgImage else {
                continuation.resume(returning: "")
                return
            }

            let request = VNRecognizeTextRequest { request, _ in
                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: "")
                    return
                }

                let sorted = observations.sorted {
                    ($0.boundingBox.width * $0.boundingBox.height) >
                    ($1.boundingBox.width * $1.boundingBox.height)
                }

                var candidates: [String] = []
                for obs in sorted.prefix(12) {
                    guard let text = obs.topCandidates(1).first?.string else { continue }
                    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard trimmed.count >= 3 else { continue }
                    let lower = trimmed.lowercased()
                    let isPureNumeric = trimmed.allSatisfy { $0.isNumber || $0 == "." || $0 == "," }
                    if isPureNumeric { continue }
                    if lower.hasSuffix("ml") || lower.hasSuffix("cl") || lower.hasSuffix("l") { continue }
                    if lower.hasSuffix("%") || lower.hasSuffix("% vol") || lower.hasSuffix("proof") { continue }
                    if noisePatterns.contains(where: { lower.contains($0) }) { continue }
                    candidates.append(trimmed)
                    if candidates.count == 3 { break }
                }

                continuation.resume(returning: candidates.joined(separator: " "))
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false

            DispatchQueue.global(qos: .userInitiated).async {
                let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                try? handler.perform([request])
            }
        }
    }
}

// MARK: - Main scanner view (presented as fullScreenCover from SearchView)

struct BottleScannerView: View {
    let onSearch: (String) -> Void

    @State private var showPicker = false
    @State private var permissionDenied = false
    @State private var capturedImage: UIImage?
    @State private var recognizedQuery = ""
    @State private var isProcessing = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            if permissionDenied {
                CameraPermissionDeniedView(onCancel: { dismiss() })
            } else if let image = capturedImage {
                ConfirmationView(
                    image: image,
                    query: $recognizedQuery,
                    isProcessing: isProcessing,
                    onSearch: {
                        let q = recognizedQuery.trimmingCharacters(in: .whitespaces)
                        guard !q.isEmpty else { return }
                        dismiss()
                        onSearch(q)
                    },
                    onRetake: {
                        capturedImage = nil
                        recognizedQuery = ""
                        showPicker = true
                    },
                    onCancel: { dismiss() }
                )
            }
        }
        .task { await checkCameraPermission() }
        .fullScreenCover(isPresented: $showPicker, onDismiss: {
            if capturedImage == nil && !permissionDenied {
                dismiss()
            }
        }) {
            ImagePickerView(sourceType: .camera) { image in
                capturedImage = image
                showPicker = false
                Task {
                    isProcessing = true
                    recognizedQuery = await BottleOCR.extractWhiskeyName(from: image)
                    isProcessing = false
                }
            } onCancel: {
                showPicker = false
            }
        }
    }

    private func checkCameraPermission() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            showPicker = true
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            if granted {
                showPicker = true
            } else {
                permissionDenied = true
            }
        case .denied, .restricted:
            permissionDenied = true
        @unknown default:
            permissionDenied = true
        }
    }
}

// MARK: - Camera permission denied screen

private struct CameraPermissionDeniedView: View {
    let onCancel: () -> Void

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            VStack(spacing: 24) {
                Spacer()
                Image(systemName: "camera.fill")
                    .font(.system(size: 56))
                    .foregroundColor(AppTheme.textSecondary.opacity(0.4))
                VStack(spacing: 8) {
                    Text("Camera Access Required")
                        .font(.title3.bold())
                        .foregroundColor(AppTheme.textPrimary)
                    Text("Allow camera access in Settings to scan whiskey bottle labels.")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Text("Open Settings")
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(AppTheme.accentGradient)
                        .cornerRadius(14)
                }
                .padding(.horizontal, 32)
                Button("Cancel", action: onCancel)
                    .foregroundColor(AppTheme.textSecondary)
                Spacer()
            }
        }
    }
}

// MARK: - Confirmation screen

private struct ConfirmationView: View {
    let image: UIImage
    @Binding var query: String
    let isProcessing: Bool
    let onSearch: () -> Void
    let onRetake: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Nav bar — fixed, always visible above keyboard
            HStack {
                Button("Cancel", action: onCancel)
                    .foregroundColor(AppTheme.textSecondary)
                Spacer()
                Text("Scan Bottle")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                Spacer()
                Button("Retake", action: onRetake)
                    .foregroundColor(AppTheme.accent)
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            .background(AppTheme.background)

            Divider().opacity(0.3)

            // Scrollable body — scrolls so text field stays visible above keyboard
            ScrollView {
                VStack(spacing: 16) {
                    // Compact image preview
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 160)
                        .clipped()
                        .cornerRadius(12)
                        .padding(.horizontal)
                        .padding(.top, 12)

                    // OCR text field
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "text.viewfinder")
                                .foregroundColor(AppTheme.accent)
                            Text("Recognized Text")
                                .font(.caption.bold())
                                .foregroundColor(AppTheme.textSecondary)
                            Spacer()
                            if isProcessing {
                                ProgressView().scaleEffect(0.8).tint(AppTheme.accent)
                            }
                        }

                        if isProcessing {
                            Text("Reading bottle label…")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                        } else {
                            TextField("Edit if needed…", text: $query, axis: .vertical)
                                .textFieldStyle(.plain)
                                .font(.body)
                                .foregroundColor(AppTheme.textPrimary)
                                .padding(12)
                                .background(AppTheme.inputBackground)
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(AppTheme.border, lineWidth: 1)
                                )
                        }

                        if !isProcessing {
                            Text("Edit the text above if needed, then tap Search")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 16)
                }
            }
            .scrollDismissesKeyboard(.interactively)

            // Search button — fixed, pinned above keyboard
            Button(action: onSearch) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                    Text("Search Reviews").fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    isProcessing || query.trimmingCharacters(in: .whitespaces).isEmpty
                        ? AnyShapeStyle(AppTheme.accent.opacity(0.4))
                        : AnyShapeStyle(AppTheme.accentGradient)
                )
                .cornerRadius(14)
            }
            .disabled(isProcessing || query.trimmingCharacters(in: .whitespaces).isEmpty)
            .padding(.horizontal)
            .padding(.vertical, 16)
            .background(AppTheme.background)
        }
        .background(AppTheme.background.ignoresSafeArea())
    }
}

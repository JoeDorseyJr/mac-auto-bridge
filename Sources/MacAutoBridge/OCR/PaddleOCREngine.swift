// PaddleOCREngine.swift — PP-OCRv5 fallback stub (ONNX disabled for Magentical v1.0.0)
//
// The upstream mac-auto-bridge uses microsoft/onnxruntime-swift-package-manager for
// PaddleOCR as a Tier-2 OCR fallback when Apple Vision confidence is low. For
// Magentical v1.0.0 we decided Apple Vision OCR alone is sufficient (confirmed in the
// Phase 0 spike). The onnxruntime-swift-package-manager GitHub repository was removed
// by Microsoft and is no longer fetchable, so we stub out this file.
//
// CaptureGate wraps PaddleOCREngine in a do/catch — when init() throws, paddleOCR
// is set to nil and Tier 2 is simply unavailable. Apple Vision (Tier 1) handles all OCR.

import Foundation

final class PaddleOCREngine: @unchecked Sendable {
    // Always throws so CaptureGate falls back to Vision-only mode.
    init() throws {
        throw PaddleOCRError.modelNotFound("PaddleOCR disabled (Magentical v1.0.0 uses Apple Vision OCR only)")
    }

    func recognize(image _: CGImage) throws -> [OCRTextEntry] {
        throw PaddleOCRError.modelNotFound("unavailable")
    }
}

import CoreGraphics

enum PaddleOCRError: Error, LocalizedError {
    case modelNotFound(String)
    case missingOutput(String)
    case unexpectedShape(String)

    var errorDescription: String? {
        switch self {
        case .modelNotFound(let detail): "PaddleOCR: model not found — \(detail)"
        case .missingOutput(let detail): "PaddleOCR: \(detail)"
        case .unexpectedShape(let detail): "PaddleOCR: \(detail)"
        }
    }
}

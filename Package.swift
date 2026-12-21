// swift-tools-version: 5.10
// Magentical fork: removed onnxruntime-swift-package-manager dependency.
// PaddleOCR (Tier 2 OCR) is stubbed out; Apple Vision OCR is used exclusively.
// See Sources/MacAutoBridge/OCR/PaddleOCREngine.swift for details.
import PackageDescription

let package = Package(
    name: "MacAutoBridge",
    platforms: [.macOS(.v14)],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "MacAutoBridge",
            dependencies: [],
            path: "Sources/MacAutoBridge",
            resources: [
                .copy("Resources"),
            ]
        )
    ]
)

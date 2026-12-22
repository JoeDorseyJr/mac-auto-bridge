import Foundation
import CoreGraphics
import ImageIO

struct CaptureToFileTool: BridgeTool {

    static let name = "capture_to_file"

    static let schema = ToolSchema(
        description:
            "Capture a window or main display screenshot and save as PNG file. Omit bundle_id to capture the full main display.",
        properties: [
            "bundle_id": str("Optional: app bundle identifier (omit to capture main display)"),
            "window_title": str("Optional: window title substring (only when bundle_id is set)"),
            "file_path": str(
                "Optional: output file path (default: /tmp/mac-auto-bridge-capture-{timestamp}.png)"),
        ],
        required: [])

    func execute(args: [String: Any], ctx: ToolContext) async throws -> [String: Any] {
        let bid = args["bundle_id"] as? String
        let windowTitle = args["window_title"] as? String
        let filePath = (args["file_path"] as? String) ?? (args["path"] as? String)

        let image: CGImage
        if let bid, !bid.isEmpty {
            image = try await ctx.capture.captureOnly(
                bundleID: bid, windowTitle: windowTitle)
        } else {
            image = try await ctx.capture.captureMainDisplay()
        }

        let path = filePath
            ?? "/tmp/mac-auto-bridge-capture-\(Int(Date().timeIntervalSince1970)).png"
        let url = URL(fileURLWithPath: path)
        guard
            let dest = CGImageDestinationCreateWithURL(
                url as CFURL, "public.png" as CFString, 1, nil)
        else {
            throw BridgeError.elementNotFound("Cannot create image file at \(path)")
        }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else {
            throw BridgeError.elementNotFound("Failed to write image to \(path)")
        }
        let bounds = CGDisplayBounds(CGMainDisplayID())
        return jsonResult([
            "path": path,
            "logical_width": Int(bounds.width),
            "logical_height": Int(bounds.height),
            "pixel_width": image.width,
            "pixel_height": image.height,
        ])
    }
}

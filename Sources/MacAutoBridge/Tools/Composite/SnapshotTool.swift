@preconcurrency import AppKit
import Foundation

struct SnapshotTool: BridgeTool {

    static let name = "snapshot"

    static let schema = ToolSchema(
        description:
            "All-in-one observation: returns window list + focused window AX tree. Defaults to the frontmost app when bundle_id is omitted. Set include_ocr=true to also capture+OCR (slower).",
        properties: [
            "bundle_id": str("Optional: app bundle identifier (defaults to frontmost app)"),
            "max_depth": int("Optional: max AX tree depth (default 3)"),
            "include_ocr": bool("Include OCR text entries (slower, default false)"),
        ],
        required: [])

    func execute(args: [String: Any], ctx: ToolContext) async throws -> [String: Any] {
        let bid: String
        if let explicit = args["bundle_id"] as? String, !explicit.isEmpty {
            bid = explicit
        } else if let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier, !front.isEmpty {
            bid = front
        } else {
            throw BridgeError.elementNotFound("No frontmost application available")
        }
        let includeOCR = args["include_ocr"] as? Bool ?? false
        let maxDepth = args["max_depth"] as? Int ?? 3
        let result = try await Self.buildSnapshot(
            bundleID: bid, includeOCR: includeOCR, maxDepth: maxDepth, ctx: ctx)
        return jsonResult(result)
    }

    /// Shared snapshot logic, callable from other tools (e.g. WatchProgressTool).
    static func buildSnapshot(
        bundleID: String, includeOCR: Bool, maxDepth: Int = 3, ctx: ToolContext
    ) async throws -> [String: Any] {
        let windows = await ctx.input.listWindows(bundleID: bundleID)
        let axTree: AXNode? = try? await ctx.ax.snapshotFocusedWindow(
            bundleID: bundleID, maxDepth: maxDepth)

        var result: [String: Any] = [:]
        result["bundle_id"] = bundleID
        result["windows"] = windows.map { $0.toJSON() }
        result["window_count"] = windows.count

        if let ax = axTree {
            result["focused_window_ax"] = ax.toJSON()
        }

        if includeOCR {
            if let (image, entries) = try? await ctx.capture.captureAndRecognize(
                bundleID: bundleID, fast: true)
            {
                result["ocr_width"] = image.width
                result["ocr_height"] = image.height
                result["ocr_entries"] = entries.map { $0.toJSON() }
                result["ocr_entry_count"] = entries.count
            }
        }

        return result
    }
}

// Convenience for internal callers.
extension SnapshotTool {
    func buildSnapshot(
        bundleID: String, includeOCR: Bool, ctx: ToolContext
    ) async throws -> [String: Any] {
        try await Self.buildSnapshot(bundleID: bundleID, includeOCR: includeOCR, ctx: ctx)
    }
}

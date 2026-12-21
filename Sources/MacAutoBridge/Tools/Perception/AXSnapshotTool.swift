@preconcurrency import AppKit
import Foundation

struct AXSnapshotTool: BridgeTool {

    static let name = "ax_snapshot"

    static let schema = ToolSchema(
        description: "Get the accessibility tree for an app's focused window (defaults to frontmost app when bundle_id is omitted)",
        properties: [
            "bundle_id": str("Optional: app bundle identifier (defaults to frontmost app)"),
            "max_depth": int("Max tree depth (default 5)"),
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
        let depth = args["max_depth"] as? Int ?? 5
        let tree = try await ctx.ax.snapshotFocusedWindow(bundleID: bid, maxDepth: depth)
        return jsonResult(tree.toJSON())
    }
}

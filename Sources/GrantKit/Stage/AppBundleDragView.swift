import AppKit
import SwiftUI

/// Native AppKit drag overlay enabling single-gesture left-click-and-drag of the host `.app` bundle
/// from a `.nonactivatingPanel` directly into macOS System Settings privacy lists.
struct AppBundleDragView: NSViewRepresentable {
    let appURL: URL
    let appIcon: NSImage
    var onDraggingChange: ((Bool) -> Void)?

    func makeNSView(context: Context) -> AppBundleDragNSView {
        let view = AppBundleDragNSView(appURL: appURL, appIcon: appIcon)
        view.onDraggingChange = onDraggingChange
        return view
    }

    func updateNSView(_ nsView: AppBundleDragNSView, context: Context) {
        nsView.appURL = appURL
        nsView.appIcon = appIcon
        nsView.onDraggingChange = onDraggingChange
    }
}

final class AppBundleDragNSView: NSView, NSDraggingSource {
    var appURL: URL
    var appIcon: NSImage
    var onDraggingChange: ((Bool) -> Void)?

    private var mouseDownPoint: NSPoint?
    private var didStartDrag = false

    init(appURL: URL, appIcon: NSImage) {
        self.appURL = appURL
        self.appIcon = appIcon
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var mouseDownCanMoveWindow: Bool {
        // Prevent the non-activating panel from dragging the entire window instead of starting a file drag.
        false
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        // Allow dragging straight from the non-activating companion panel without a prior focus click.
        true
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .openHand)
    }

    override func mouseDown(with event: NSEvent) {
        mouseDownPoint = convert(event.locationInWindow, from: nil)
        didStartDrag = false
    }

    override func mouseUp(with event: NSEvent) {
        mouseDownPoint = nil
        didStartDrag = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard !didStartDrag, let start = mouseDownPoint else { return }
        let current = convert(event.locationInWindow, from: nil)
        let distance = hypot(current.x - start.x, current.y - start.y)
        guard distance >= 3 else { return }

        didStartDrag = true
        onDraggingChange?(true)

        let iconSize = CGSize(width: 48, height: 48)
        let draggingItem = NSDraggingItem(pasteboardWriter: appURL as NSURL)
        let previewFrame = CGRect(
            x: current.x - iconSize.width / 2,
            y: current.y - iconSize.height / 2,
            width: iconSize.width,
            height: iconSize.height
        )
        let snapshot = appIcon.copy() as? NSImage ?? appIcon
        snapshot.size = iconSize
        draggingItem.setDraggingFrame(previewFrame, contents: snapshot)

        let session = beginDraggingSession(with: [draggingItem], event: event, source: self)
        session.animatesToStartingPositionsOnCancelOrFail = true
    }

    func draggingSession(
        _ session: NSDraggingSession,
        sourceOperationMaskFor context: NSDraggingContext
    ) -> NSDragOperation {
        switch context {
        case .outsideApplication:
            return .copy
        case .withinApplication:
            return [.copy, .generic]
        @unknown default:
            return .copy
        }
    }

    func draggingSession(
        _ session: NSDraggingSession,
        endedAt screenPoint: NSPoint,
        operation: NSDragOperation
    ) {
        didStartDrag = false
        mouseDownPoint = nil
        onDraggingChange?(false)
    }
}

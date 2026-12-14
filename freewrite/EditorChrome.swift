//
//  EditorChrome.swift
//  freewrite
//
//  Helpers that let the writing text scroll all the way to the window
//  edges (under soft fades) while keeping room above/below the text and a
//  draggable strip at the top of the window.
//

import SwiftUI
import AppKit

/// Insets for the text editor's scroll view. Text starts below `top` and the
/// caret is kept above `bottom` while typing, but scrolled text can still be
/// seen through those regions (under the fade gradients).
enum EditorInsets {
    static let top: CGFloat = 68
    static let bottom: CGFloat = 110
    static let topFadeHeight: CGFloat = 60
    static let bottomFadeHeight: CGFloat = 50
    static let dragStripHeight: CGFloat = 28
}

/// Invisible helper placed behind the TextEditor. It finds the editor's
/// underlying NSScrollView and sets its content insets.
struct TextEditorInsetConfigurator: NSViewRepresentable {
    let top: CGFloat
    let bottom: CGFloat

    func makeNSView(context: Context) -> ProbeView {
        let view = ProbeView()
        view.top = top
        view.bottom = bottom
        return view
    }

    func updateNSView(_ nsView: ProbeView, context: Context) {
        nsView.top = top
        nsView.bottom = bottom
        nsView.scheduleApply()
    }

    final class ProbeView: NSView {
        var top: CGFloat = 0
        var bottom: CGFloat = 0
        private weak var observedScrollView: NSScrollView?

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            scheduleApply()
        }

        deinit {
            NotificationCenter.default.removeObserver(self)
        }

        func scheduleApply() {
            // Run after SwiftUI has finished building the editor's views.
            for delay in [0.0, 0.15, 0.5] {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                    self?.apply()
                }
            }
        }

        @objc private func scrollViewFrameChanged(_ note: Notification) {
            apply()
        }

        private func findScrollView() -> NSScrollView? {
            var ancestor = superview
            while let current = ancestor {
                if let textView = current.findSubview(ofType: NSTextView.self),
                   let scrollView = textView.enclosingScrollView {
                    return scrollView
                }
                ancestor = current.superview
            }
            return nil
        }

        func apply() {
            guard window != nil, let scrollView = findScrollView() else { return }

            if observedScrollView !== scrollView {
                if let old = observedScrollView {
                    NotificationCenter.default.removeObserver(self, name: NSView.frameDidChangeNotification, object: old)
                }
                observedScrollView = scrollView
                scrollView.postsFrameChangedNotifications = true
                NotificationCenter.default.addObserver(
                    self,
                    selector: #selector(scrollViewFrameChanged(_:)),
                    name: NSView.frameDidChangeNotification,
                    object: scrollView
                )
            }

            if scrollView.automaticallyAdjustsContentInsets {
                scrollView.automaticallyAdjustsContentInsets = false
            }
            let current = scrollView.contentInsets
            if current.top != top || current.bottom != bottom || current.left != 0 || current.right != 0 {
                scrollView.contentInsets = NSEdgeInsets(top: top, left: 0, bottom: bottom, right: 0)
            }
            // No scroller insets: scrollers are hidden anyway.
            scrollView.scrollerInsets = NSEdgeInsets()
        }
    }
}

/// A transparent strip that moves the window when dragged, like a title bar.
struct WindowDragArea: NSViewRepresentable {
    func makeNSView(context: Context) -> DragView { DragView() }
    func updateNSView(_ nsView: DragView, context: Context) {}

    final class DragView: NSView {
        override var mouseDownCanMoveWindow: Bool { true }

        override func mouseDown(with event: NSEvent) {
            guard let window = window else { return }
            if event.clickCount == 2 {
                // Match the system "double-click a window's title bar" setting.
                switch UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") {
                case "Minimize": window.miniaturize(nil)
                case "None": break
                default: window.zoom(nil)
                }
                return
            }
            window.performDrag(with: event)
        }
    }
}

/// Fades at the top and bottom of the writing area plus the drag strip.
struct EditorEdgeFades: View {
    let background: Color

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                LinearGradient(
                    colors: [background, background.opacity(0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: EditorInsets.topFadeHeight)
                .allowsHitTesting(false)

                WindowDragArea()
                    .frame(height: EditorInsets.dragStripHeight)
            }

            Spacer(minLength: 0)

            LinearGradient(
                colors: [background.opacity(0), background],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: EditorInsets.bottomFadeHeight)
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}

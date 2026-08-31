import SwiftUI
import UIKit

// UITextView wrapper so we can control font, 1.5x line spacing,
// and block the delete key when "no backspace" mode is on.
struct FreewriteTextView: UIViewRepresentable {
    @Binding var text: String
    var fontName: String
    var fontSize: CGFloat
    var isDark: Bool
    var backspaceDisabled: Bool

    func makeUIView(context: Context) -> UITextView {
        let tv = UITextView()
        tv.backgroundColor = .clear
        tv.delegate = context.coordinator
        tv.keyboardDismissMode = .interactive
        tv.autocorrectionType = .yes
        tv.alwaysBounceVertical = true
        tv.textContainerInset = UIEdgeInsets(top: 24, left: 12, bottom: 120, right: 12)
        tv.text = text
        applyStyle(tv, coordinator: context.coordinator)
        return tv
    }

    func updateUIView(_ tv: UITextView, context: Context) {
        context.coordinator.parent = self
        if tv.text != text {
            tv.text = text
            applyStyle(tv, coordinator: context.coordinator, force: true)
        }
        applyStyle(tv, coordinator: context.coordinator)
    }

    private func applyStyle(_ tv: UITextView, coordinator: Coordinator, force: Bool = false) {
        let styleKey = "\(fontName)-\(fontSize)-\(isDark)"
        guard force || coordinator.lastStyleKey != styleKey else { return }
        coordinator.lastStyleKey = styleKey

        let font: UIFont = fontName == "System"
            ? .systemFont(ofSize: fontSize)
            : (UIFont(name: fontName, size: fontSize) ?? .systemFont(ofSize: fontSize))
        let color: UIColor = isDark
            ? UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1)
            : UIColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1)
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = max(0, (fontSize * 1.5) - font.lineHeight)

        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraph,
        ]
        let selected = tv.selectedRange
        tv.attributedText = NSAttributedString(string: tv.text ?? "", attributes: attrs)
        tv.typingAttributes = attrs
        tv.selectedRange = selected
        tv.tintColor = isDark ? .white : .darkGray
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: FreewriteTextView
        var lastStyleKey = ""

        init(_ parent: FreewriteTextView) { self.parent = parent }

        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
            if parent.backspaceDisabled && text.isEmpty && range.length > 0 {
                return false
            }
            return true
        }

        func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text
        }
    }
}

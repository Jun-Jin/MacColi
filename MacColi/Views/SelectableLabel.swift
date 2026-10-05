import SwiftUI
import AppKit

/// AppKit-backed single-line label with full text selection.
///
/// SwiftUI's `Text.textSelection(.enabled)` only gave word selection by
/// double-click here; a selectable `NSTextField` adds what a native label has:
/// drag to select a range, ⌘C, and dragging the selection out to another app.
struct SelectableLabel: NSViewRepresentable {
    let text: String
    var font: NSFont = .preferredFont(forTextStyle: .headline)

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.isSelectable = true
        field.font = font
        field.lineBreakMode = .byTruncatingTail
        // Hug the text so the label is no wider than its content, but give way
        // (truncate) before pushing the header's trailing controls out.
        field.setContentHuggingPriority(.required, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        // Assigning stringValue drops the selection, so only do it on a change.
        if field.stringValue != text { field.stringValue = text }
        if field.font != font { field.font = font }
    }
}

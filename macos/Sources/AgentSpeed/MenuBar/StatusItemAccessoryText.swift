import AppKit
import CoreText

/// Measures and paints localized balance and quota labels without AppKit's string drawing engine.
struct StatusItemAccessoryText {
    private let line: CTLine
    private let capHeight: CGFloat

    init(_ text: String) {
        // Build native attributes so font fallback never has to copy a Swift-bridged attribute dictionary.
        let font = NSFont.monospacedSystemFont(ofSize: 12, weight: .medium) as CTFont
        capHeight = CTFontGetCapHeight(font)
        let attributed = CFAttributedStringCreateMutable(kCFAllocatorDefault, 0)!
        CFAttributedStringReplaceString(attributed, CFRange(location: 0, length: 0), text as CFString)
        let range = CFRange(location: 0, length: CFAttributedStringGetLength(attributed))
        CFAttributedStringSetAttribute(attributed, range, kCTFontAttributeName, font)
        CFAttributedStringSetAttribute(attributed, range, kCTForegroundColorFromContextAttributeName, kCFBooleanTrue)
        line = CTLineCreateWithAttributedString(attributed)
    }

    var width: CGFloat { CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil)) }

    func draw(in context: CGContext, x: CGFloat, height: CGFloat, color: CGColor) {
        let baseline = (height / 2 + capHeight / 2 - 0.5).rounded()
        context.saveGState()
        context.setFillColor(color)
        context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        context.textPosition = CGPoint(x: x, y: baseline)
        CTLineDraw(line, context)
        context.restoreGState()
    }
}

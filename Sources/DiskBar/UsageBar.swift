import AppKit

extension DiskBar {
    static func usageBar(percent: Int, label: String, color: NSColor?) -> NSImage {
        let image = NSImage(size: NSSize(width: 60, height: 16), flipped: false) { rect in
            let font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .semibold)
            func drawLabel(_ ink: NSColor) {
                let text = NSAttributedString(string: label, attributes: [.font: font, .foregroundColor: ink])
                let size = text.size()
                text.draw(at: NSPoint(x: (rect.midX - size.width / 2).rounded(),
                                      y: (rect.midY - size.height / 2).rounded()))
            }

            NSGraphicsContext.saveGraphicsState()
            defer { NSGraphicsContext.restoreGraphicsState() }
            NSBezierPath(roundedRect: rect, xRadius: 5, yRadius: 5).addClip()
            NSColor.labelColor.withAlphaComponent(0.16).setFill()
            rect.fill()
            drawLabel(.labelColor)

            // Redraw the part of the percentage over the fill in a contrasting color.
            var fill = rect
            fill.size.width *= CGFloat(percent) / 100
            NSBezierPath(rect: fill).addClip()
            (color ?? .labelColor).setFill()
            fill.fill()
            drawLabel(color == .systemRed ? .black : .textBackgroundColor)
            return true
        }
        image.cacheMode = .never
        return image
    }
}

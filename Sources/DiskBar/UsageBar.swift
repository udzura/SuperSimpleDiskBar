import AppKit

extension DiskBar {
    static func diskIcon(color: NSColor?) -> NSImage? {
        let symbol = NSImage(systemSymbolName: "internaldrive", accessibilityDescription: nil)
        let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .medium)
            .applying(.init(paletteColors: [color ?? .labelColor]))
        return symbol?.withSymbolConfiguration(config)
    }

    static func usageBar(percent: Int, label: String, color: NSColor?, withIcon: Bool = false) -> NSImage {
        let icon = withIcon ? diskIcon(color: color) : nil
        let leading = icon.map { $0.size.width + 5 } ?? 0
        let image = NSImage(size: NSSize(width: leading + 60, height: 16), flipped: false) { bounds in
            if let icon {
                let y = (bounds.midY - icon.size.height / 2).rounded()
                icon.draw(at: NSPoint(x: bounds.minX, y: y), from: .zero, operation: .sourceOver, fraction: 1)
            }
            let rect = bounds.divided(atDistance: leading, from: .minXEdge).remainder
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

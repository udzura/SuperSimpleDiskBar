import AppKit
import Testing
@testable import DiskBar

@Test @MainActor
func lowSpaceColorFollowsAppearance() throws {
    let color = DiskBar.lowSpaceColor
    let light = try #require(NSAppearance(named: .aqua))
    let dark = try #require(NSAppearance(named: .darkAqua))
    let amber = NSColor(srgbRed: 138 / 255.0, green: 101 / 255.0, blue: 0, alpha: 1)

    light.performAsCurrentDrawingAppearance {
        #expect(color.usingColorSpace(.sRGB) == amber)
    }
    dark.performAsCurrentDrawingAppearance {
        #expect(color.usingColorSpace(.sRGB) == NSColor.systemYellow.usingColorSpace(.sRGB))
    }
}

@Test(arguments: [(0, false, false), (50, true, false), (100, true, true)], [false, true])
@MainActor
func progressBarFillsFromLeft(reading: (Int, Bool, Bool), withIcon: Bool) throws {
    let (percent, leftFilled, rightFilled) = reading
    let bar = DiskBar.usageBar(percent: percent, label: "\(percent)%", color: .systemRed, withIcon: withIcon)
    let plainWidth = DiskBar.usageBar(percent: percent, label: "\(percent)%", color: .systemRed).size.width
    #expect((bar.size.width > plainWidth) == withIcon)
    let data = try #require(bar.tiffRepresentation)
    let pixels = try #require(NSBitmapImageRep(data: data))
    // Sample on either side of the label, away from the rounded corners.
    let y = pixels.pixelsHigh / 2
    let width = Int((CGFloat(pixels.pixelsWide) * plainWidth / bar.size.width).rounded())
    let inset = width / 8
    let left = try #require(pixels.colorAt(x: pixels.pixelsWide - width + inset, y: y))
    let right = try #require(pixels.colorAt(x: pixels.pixelsWide - 1 - inset, y: y))
    #expect((left.alphaComponent > 0.5) == leftFilled)
    #expect((right.alphaComponent > 0.5) == rightFilled)
}

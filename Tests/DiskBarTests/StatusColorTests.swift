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

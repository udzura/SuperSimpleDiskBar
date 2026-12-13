import Foundation
import Testing
@testable import DiskBar

private let resources = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .appendingPathComponent("../../Resources")
    .standardizedFileURL

private func translations(_ language: String) throws -> [String: String] {
    let url = resources.appendingPathComponent("\(language).lproj/Localizable.strings")
    let data = try Data(contentsOf: url)
    let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
    return try #require(plist as? [String: String])
}

@Test(arguments: [
    ("en", "Select Volume", "174Gi free · 60% used"),
    ("ja", "対象設定", "174Gi 空き · 60% 使用"),
    ("es", "Seleccionar volumen", "174Gi libres · 60% en uso"),
    ("ko", "볼륨 선택", "174Gi 남음 · 60% 사용 중"),
    ("zh-Hans", "选择宗卷", "可用 174Gi · 已用 60%"),
    ("zh-Hant", "選擇卷宗", "可用 174Gi · 已使用 60%"),
])
func localizesMenuAndStatus(language: String, title: String, status: String) throws {
    let table = try translations(language)
    let english = try translations("en")
    #expect(Set(table.keys) == Set(english.keys))
    #expect(table.values.allSatisfy { !$0.isEmpty })

    let bundle = try #require(Bundle(url: resources.appendingPathComponent("\(language).lproj")))
    let strings = DiskBarStrings(bundle: bundle)
    #expect(strings.selectVolume == title)
    #expect(strings.displayUnits == table["Display Units"])
    #expect(strings.displayStyle == table["Display Style"])
    #expect(strings.styleName(.text) == table["Free Space and Percentage"])
    #expect(strings.styleName(.iconPercentage) == table["Disk Icon and Percentage"])
    #expect(strings.styleName(.progressBar) == table["Free Space and Progress Bar"])
    #expect(strings.styleName(.iconProgressBar) == table["Disk Icon and Progress Bar"])
    #expect(Set(DisplayStyle.allCases.map(strings.styleName)).count == 4)
    #expect(strings.freeSpace("174Gi") == table["%@ free"]?.replacingOccurrences(of: "%@", with: "174Gi"))
    #expect(strings.percentageUsed("60%") == table["%@ used"]?.replacingOccurrences(of: "%@", with: "60%"))
    #expect(strings.openStorage == table["Open Storage Settings"])
    #expect(strings.openAtLogin == table["Open at Login"])
    #expect(strings.loginApprovalRequired == table["Allow SuperSimpleDiskBar to open at login in System Settings."])
    #expect(strings.loginChangeFailed == table["Couldn’t change the login item for SuperSimpleDiskBar."])
    #expect(strings.openLoginItems == table["Open Login Items"])
    #expect(strings.cancel == table["Cancel"])
    #expect(strings.quit == table["Quit"])
    #expect(strings.startupDisk == table["Startup Disk (Default)"])
    #expect(strings.noOtherVolumes == table["No other volumes available"])
    #expect(strings.status(nil) == table["Disk —"])
    let usage = DiskUsage(size: "460Gi", available: "174Gi", capacity: "60%")
    #expect(strings.status(usage) == status)
    let summary = try #require(table["%@ free · %@ total · %@ used"])
    #expect(strings.menuSummary(usage) == String(format: summary, "174Gi", "460Gi", "60%"))
    #expect(strings.menuSummary(nil) == String(format: summary, "—", "—", "—"))

    let path = "/Volumes/予備 100% %@"
    #expect(strings.disconnected(path) == table["%@ (disconnected)"]?.replacingOccurrences(of: "%@", with: path))
}

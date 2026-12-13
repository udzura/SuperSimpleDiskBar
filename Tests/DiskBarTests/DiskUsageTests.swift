import Foundation
import Testing
@testable import DiskBar

private let header = "Filesystem Size Used Avail Capacity iused ifree %iused Mounted on"
private let row = "/dev/disk3s5 460Gi 258Gi 174Gi 60% 4.1M 1.8G 0% /System/Volumes/Data"

@Test func usesAvailAndCapacityVerbatim() {
    let expected = DiskUsage(size: "460Gi", available: "174Gi", capacity: "60%")
    #expect(DiskUsage.parse(from: row) == expected)
    #expect(DiskUsage.parse(from: "\(header)\n\(row)\n") == expected)
}

@Test func usesDecimalAvailAndCapacityVerbatim() {
    let output = "/dev/disk3s5 494G 276G 187G 60% 4.1M 1.8G 0% /System/Volumes/Data"
    #expect(DiskUsage.parse(from: "\(header)\n\(output)\n") == DiskUsage(size: "494G", available: "187G", capacity: "60%"))
}

@Test(arguments: ["0B", "512k", "9.5M", "1.2T", "512Ki", "9.5Mi", "1.2Ti"])
func keepsScaledUnits(_ available: String) {
    let output = "/dev/disk8s1 2.0T 1.0T \(available) 50% 20 1.2G 0% /Volumes/Backup"
    #expect(DiskUsage.parse(from: output, volume: "/Volumes/Backup")
        == DiskUsage(size: "2.0T", available: available, capacity: "50%"))
}

@Test func handlesWhitespaceAndDifferentDevices() {
    let output = """
        \(header)
          /dev/disk12s1  1.8Ti\t1.7Ti    9.0Gi   99%  1.3M   12M   10%    /System/Volumes/Data\t

        """
    #expect(DiskUsage.parse(from: output) == DiskUsage(size: "1.8Ti", available: "9.0Gi", capacity: "99%"))
}

@Test func handlesFullVolume() {
    let output = "/dev/disk1s2 460Gi 460Gi 0Bi 100% 4.1M 0 100% /System/Volumes/Data"
    #expect(DiskUsage.parse(from: output) == DiskUsage(size: "460Gi", available: "0Bi", capacity: "100%"))
}

@Test(arguments: [
    ("0%", DiskUsage.SpaceLevel.normal),
    ("79%", .normal),
    ("80%", .low),
    ("89%", .low),
    ("90%", .critical),
    ("100%", .critical),
])
func spaceLevelUsesReportedCapacity(capacity: String, expected: DiskUsage.SpaceLevel) {
    for available in ["42Gi", "45G"] {
        let usage = DiskUsage(size: "460Gi", available: available, capacity: capacity)
        #expect(usage.spaceLevel == expected)
    }
}

@Test(arguments: [("0%", 0), ("60%", 60), ("100%", 100), ("105%", 100)])
func barUsesCapacityAndStopsAtFull(capacity: String, expected: Int) throws {
    let usage = try #require(DiskUsage.parse(from: row.replacingOccurrences(of: "60%", with: capacity)))
    #expect(usage.usedPercent == expected)
    #expect(usage.capacity == capacity)
}

@Test(arguments: [
    "", " \t\n", header, "df: No such file or directory",
    "/dev/disk3s5 460Gi 258Gi 174Gi 60%",
    "/dev/disk3s5 460Gi 258Gi 174Gi 60% 4.1M 1.8G 0% /",
    "/dev/disk3s5 ??? 258Gi 174Gi 60% 4.1M 1.8G 0% /System/Volumes/Data",
    "/dev/disk3s5 460Gi 258Gi ??? 60% 4.1M 1.8G 0% /System/Volumes/Data",
    "/dev/disk3s5 460Gi 258Gi 174Gi 60 4.1M 1.8G 0% /System/Volumes/Data",
])
func rejectsInvalidOutput(_ output: String) {
    #expect(DiskUsage.parse(from: output) == nil)
}

@Test func keepsTheSelectedVolumeInOneArgument() {
    let volume = "/Volumes/外付け SSD; $(example) & 'backup'"
    #expect(DiskUsage.arguments(for: volume) == ["-h", volume])
    #expect(DiskUsage.arguments(for: volume, unit: .binary) == ["-h", volume])
    #expect(DiskUsage.arguments(for: volume, unit: .decimal) == ["-H", volume])
    let external = "/dev/disk8s1 931Gi 100Gi 831Gi 11% 20 1.2G 0% \(volume)"
    #expect(DiskUsage.parse(from: "\(header)\n\(row)\n\(external)", volume: volume)
        == DiskUsage(size: "931Gi", available: "831Gi", capacity: "11%"))
}

@Test func allowsSpacesInFilesystemAndMountPoint() {
    let output = "//server/Shared Disk 1.0Ti 120Gi 904Gi 12% 0 0 - /Volumes/Shared Disk"
    #expect(DiskUsage.parse(from: output, volume: "/Volumes/Shared Disk")
        == DiskUsage(size: "1.0Ti", available: "904Gi", capacity: "12%"))
}

@Test func rejectsAnotherMountAfterDisconnection() {
    #expect(DiskUsage.parse(from: row, volume: "/Volumes/Backup") == nil)
    #expect(DiskUsage.parse(from: row, volume: "/Data") == nil)
}

@Test(arguments: ["", "-a", "relative/path", "/Volumes/a\nb", "/Volumes/a\0b"])
func rejectsInvalidArguments(_ path: String) {
    #expect(DiskUsage.arguments(for: path) == nil)
    #expect(DiskUsage.arguments(for: path, unit: .decimal) == nil)
}

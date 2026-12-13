import Testing
@testable import DiskBar

private let header = "Filesystem Size Used Avail Capacity iused ifree %iused Mounted on"
private let row = "/dev/disk3s5 460Gi 258Gi 174Gi 60% 4.1M 1.8G 0% /System/Volumes/Data"

@Test func usesAvailAndCapacityVerbatim() {
    #expect(DiskUsage.parseTitle(from: row) == "174Gi 空き · 60% 使用")
    #expect(DiskUsage.parseTitle(from: "\(header)\n\(row)\n") == "174Gi 空き · 60% 使用")
}

@Test func usesDecimalAvailAndCapacityVerbatim() {
    let output = "/dev/disk3s5 494G 276G 187G 60% 4.1M 1.8G 0% /System/Volumes/Data"
    #expect(DiskUsage.parseTitle(from: "\(header)\n\(output)\n") == "187G 空き · 60% 使用")
}

@Test(arguments: ["0B", "512k", "9.5M", "1.2T", "512Ki", "9.5Mi", "1.2Ti"])
func keepsScaledUnits(_ available: String) {
    let output = "/dev/disk8s1 2.0T 1.0T \(available) 50% 20 1.2G 0% /Volumes/Backup"
    #expect(DiskUsage.parseTitle(from: output, volume: "/Volumes/Backup") == "\(available) 空き · 50% 使用")
}

@Test func handlesWhitespaceAndDifferentDevices() {
    let output = """
        \(header)
          /dev/disk12s1  1.8Ti\t1.7Ti    9.0Gi   99%  1.3M   12M   10%    /System/Volumes/Data\t

        """
    #expect(DiskUsage.parseTitle(from: output) == "9.0Gi 空き · 99% 使用")
}

@Test func handlesFullVolume() {
    let output = "/dev/disk1s2 460Gi 460Gi 0Bi 100% 4.1M 0 100% /System/Volumes/Data"
    #expect(DiskUsage.parseTitle(from: output) == "0Bi 空き · 100% 使用")
}

@Test(arguments: [
    "", " \t\n", header, "df: No such file or directory",
    "/dev/disk3s5 460Gi 258Gi 174Gi 60%",
    "/dev/disk3s5 460Gi 258Gi 174Gi 60% 4.1M 1.8G 0% /",
    "/dev/disk3s5 460Gi 258Gi ??? 60% 4.1M 1.8G 0% /System/Volumes/Data",
    "/dev/disk3s5 460Gi 258Gi 174Gi 60 4.1M 1.8G 0% /System/Volumes/Data",
])
func rejectsInvalidOutput(_ output: String) {
    #expect(DiskUsage.parseTitle(from: output) == nil)
}

@Test func keepsTheSelectedVolumeInOneArgument() {
    let volume = "/Volumes/外付け SSD; $(example) & 'backup'"
    #expect(DiskUsage.arguments(for: volume) == ["-h", volume])
    #expect(DiskUsage.arguments(for: volume, unit: .binary) == ["-h", volume])
    #expect(DiskUsage.arguments(for: volume, unit: .decimal) == ["-H", volume])
    let external = "/dev/disk8s1 931Gi 100Gi 831Gi 11% 20 1.2G 0% \(volume)"
    #expect(DiskUsage.parseTitle(from: "\(header)\n\(row)\n\(external)", volume: volume)
        == "831Gi 空き · 11% 使用")
}

@Test func allowsSpacesInFilesystemAndMountPoint() {
    let output = "//server/Shared Disk 1.0Ti 120Gi 904Gi 12% 0 0 - /Volumes/Shared Disk"
    #expect(DiskUsage.parseTitle(from: output, volume: "/Volumes/Shared Disk") == "904Gi 空き · 12% 使用")
}

@Test func rejectsAnotherMountAfterDisconnection() {
    #expect(DiskUsage.parseTitle(from: row, volume: "/Volumes/Backup") == nil)
    #expect(DiskUsage.parseTitle(from: row, volume: "/Data") == nil)
}

@Test(arguments: ["", "-a", "relative/path", "/Volumes/a\nb", "/Volumes/a\0b"])
func rejectsInvalidArguments(_ path: String) {
    #expect(DiskUsage.arguments(for: path) == nil)
    #expect(DiskUsage.arguments(for: path, unit: .decimal) == nil)
}

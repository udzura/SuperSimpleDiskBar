import Testing
@testable import DiskBar

private let header = "Filesystem Size Used Avail Capacity iused ifree %iused Mounted on"
private let row = "/dev/disk3s5 460Gi 258Gi 174Gi 60% 4.1M 1.8G 0% /System/Volumes/Data"

@Test func usesAvailAndCapacityVerbatim() {
    #expect(DiskUsage.parseTitle(from: row) == "174Gi 空き · 60% 使用")
    #expect(DiskUsage.parseTitle(from: "\(header)\n\(row)\n") == "174Gi 空き · 60% 使用")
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

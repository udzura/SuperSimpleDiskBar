import Foundation

enum DiskUsage {
    private static let volume = "/System/Volumes/Data"

    static func readTitle() -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/df")
        process.arguments = ["-h", volume]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
            let data = try output.fileHandleForReading.readToEnd()
            process.waitUntilExit()
            guard process.terminationReason == .exit, process.terminationStatus == 0,
                  let data, let text = String(data: data, encoding: .utf8) else {
                return nil
            }
            return parseTitle(from: text)
        } catch {
            return nil
        }
    }

    static func parseTitle(from output: String) -> String? {
        for line in output.split(whereSeparator: \.isNewline) {
            let fields = line.split(whereSeparator: \.isWhitespace)
            guard fields.count == 9, fields[8] == volume else { continue }

            let available = fields[3]
            let capacity = fields[4]
            guard available.wholeMatch(of: /-?[0-9]+(?:\.[0-9]+)?[BKMGTPE]i/) != nil,
                  capacity.wholeMatch(of: /[0-9]+%/) != nil else { continue }
            return "\(available) 空き · \(capacity) 使用"
        }
        return nil
    }
}

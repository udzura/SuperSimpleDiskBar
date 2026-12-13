import Foundation

enum DisplayUnit: String, CaseIterable, Sendable {
    case binary = "GiB"
    case decimal = "GB"

    var dfOption: String {
        switch self {
        case .binary: "-h"
        case .decimal: "-H"
        }
    }
}

struct DiskUsage: Equatable, Sendable {
    let size: String
    let available: String
    let capacity: String

    enum SpaceLevel: Sendable {
        case normal, low, critical
    }

    var usedPercent: Int? {
        guard capacity.hasSuffix("%"), let used = Int(capacity.dropLast()), used >= 0 else { return nil }
        return min(used, 100)
    }

    var spaceLevel: SpaceLevel {
        guard let used = usedPercent else { return .normal }
        switch 100 - used {
        case ...10: return .critical
        case ...20: return .low
        default: return .normal
        }
    }

    static let defaultVolume = "/System/Volumes/Data"

    static func isValidVolumePath(_ path: String) -> Bool {
        path.hasPrefix("/") && path.rangeOfCharacter(from: .controlCharacters.union(.newlines)) == nil
    }

    static func arguments(for volume: String, unit: DisplayUnit = .binary) -> [String]? {
        guard isValidVolumePath(volume) else { return nil }
        return [unit.dfOption, volume]
    }

    static func read(for volume: String, unit: DisplayUnit) -> DiskUsage? {
        guard let arguments = arguments(for: volume, unit: unit) else { return nil }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/df")
        process.arguments = arguments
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
            return parse(from: text, volume: volume)
        } catch {
            return nil
        }
    }

    static func parse(from output: String, volume: String = defaultVolume) -> DiskUsage? {
        for line in output.split(whereSeparator: \.isNewline) {
            guard let mount = line.range(of: volume, options: .backwards),
                  line[mount.upperBound...].allSatisfy(\.isWhitespace) else { continue }
            let prefix = line[..<mount.lowerBound]
            guard prefix.last?.isWhitespace == true else { continue }

            // Both the filesystem name and the mount point may contain spaces.
            let fields = prefix.split(whereSeparator: \.isWhitespace)
            guard fields.count >= 8 else { continue }
            let size = fields[fields.count - 7]
            let available = fields[fields.count - 5]
            let capacity = fields[fields.count - 4]
            let amount = /[0-9]+(?:\.[0-9]+)?(?:[BKMGTPE]i?|k)/
            let unsignedAvailable = available.first == "-" ? available.dropFirst() : available
            guard size.wholeMatch(of: amount) != nil,
                  unsignedAvailable.wholeMatch(of: amount) != nil,
                  capacity.wholeMatch(of: /[0-9]+%/) != nil else { continue }
            return DiskUsage(size: String(size), available: String(available), capacity: String(capacity))
        }
        return nil
    }
}

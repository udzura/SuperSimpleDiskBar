import Foundation

struct DiskBarStrings {
    let bundle: Bundle

    var selectVolume: String { String(localized: "Select Volume", bundle: bundle) }
    var displayUnits: String { String(localized: "Display Units", bundle: bundle) }
    var openStorage: String { String(localized: "Open Storage Settings", bundle: bundle) }
    var quit: String { String(localized: "Quit", bundle: bundle) }
    var startupDisk: String { String(localized: "Startup Disk (Default)", bundle: bundle) }
    var noOtherVolumes: String { String(localized: "No other volumes available", bundle: bundle) }

    func disconnected(_ path: String) -> String {
        String(localized: "\(path) (disconnected)", bundle: bundle)
    }

    func status(_ usage: DiskUsage?) -> String {
        guard let usage else { return String(localized: "Disk —", bundle: bundle) }
        return String(localized: "\(usage.available) free · \(usage.capacity) used", bundle: bundle)
    }
}

import Foundation

struct DiskBarStrings {
    let bundle: Bundle

    var selectVolume: String { String(localized: "Select Volume", bundle: bundle) }
    var displayUnits: String { String(localized: "Display Units", bundle: bundle) }
    var displayStyle: String { String(localized: "Display Style", bundle: bundle) }
    var openStorage: String { String(localized: "Open Storage Settings", bundle: bundle) }
    var openAtLogin: String { String(localized: "Open at Login", bundle: bundle) }
    var loginApprovalRequired: String {
        String(localized: "Allow SuperSimpleDiskBar to open at login in System Settings.", bundle: bundle)
    }
    var loginChangeFailed: String {
        String(localized: "Couldn’t change the login item for SuperSimpleDiskBar.", bundle: bundle)
    }
    var openLoginItems: String { String(localized: "Open Login Items", bundle: bundle) }
    var cancel: String { String(localized: "Cancel", bundle: bundle) }
    var quit: String { String(localized: "Quit", bundle: bundle) }
    var startupDisk: String { String(localized: "Startup Disk (Default)", bundle: bundle) }
    var noOtherVolumes: String { String(localized: "No other volumes available", bundle: bundle) }

    func styleName(_ style: DisplayStyle) -> String {
        switch style {
        case .text: String(localized: "Free Space and Percentage", bundle: bundle)
        case .iconPercentage: String(localized: "Disk Icon and Percentage", bundle: bundle)
        case .progressBar: String(localized: "Free Space and Progress Bar", bundle: bundle)
        case .iconProgressBar: String(localized: "Disk Icon and Progress Bar", bundle: bundle)
        }
    }

    func freeSpace(_ available: String) -> String {
        String(localized: "\(available) free", bundle: bundle)
    }

    func percentageUsed(_ capacity: String) -> String {
        String(localized: "\(capacity) used", bundle: bundle)
    }

    func menuSummary(_ usage: DiskUsage?) -> String {
        let available = usage?.available ?? "—"
        let size = usage?.size ?? "—"
        let capacity = usage?.capacity ?? "—"
        return String(localized: "\(available) free · \(size) total · \(capacity) used", bundle: bundle)
    }

    func disconnected(_ path: String) -> String {
        String(localized: "\(path) (disconnected)", bundle: bundle)
    }

    func status(_ usage: DiskUsage?) -> String {
        guard let usage else { return String(localized: "Disk —", bundle: bundle) }
        return String(localized: "\(usage.available) free · \(usage.capacity) used", bundle: bundle)
    }
}

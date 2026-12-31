import Foundation
import IOKit.ps

enum Battery {
    static func shouldPin(charge: Int, capacity: Int, charging: Bool) -> Bool {
        guard capacity > 0 else { return true }
        return charging ? charge * 100 < capacity * 50 : charge * 100 <= capacity * 30
    }

    static func shouldPin() -> Bool {
        if CommandLine.arguments.contains("--low") {
            return shouldPin(charge: 30, capacity: 100, charging: false)
        }
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
        else { return true }
        for source in list {
            guard let details = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  details[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let charge = details[kIOPSCurrentCapacityKey] as? Int,
                  let capacity = details[kIOPSMaxCapacityKey] as? Int,
                  let charging = details[kIOPSIsChargingKey] as? Bool else { continue }
            return shouldPin(charge: charge, capacity: capacity, charging: charging)
        }
        // If the battery cannot be read, leave the system indicator visible.
        return true
    }
}

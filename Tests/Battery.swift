import Foundation

// Exact boundaries matter when a Mac changes from charging to battery power.
for (charging, percent, pinned) in [(true, 49, true), (true, 50, false),
                                    (false, 30, true), (false, 31, false)] {
    precondition(Battery.shouldPin(charge: percent * 2, capacity: 200, charging: charging) == pinned)
}
print("Charging and discharging thresholds passed")

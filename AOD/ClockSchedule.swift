import Foundation

struct ClockWindow: Equatable {
    let startMinute: Int
    let endMinute: Int

    func contains(_ minute: Int) -> Bool {
        guard (0..<1_440).contains(minute),
              (0..<1_440).contains(startMinute),
              (0..<1_440).contains(endMinute),
              startMinute != endMinute else {
            return false
        }

        if startMinute < endMinute {
            return minute >= startMinute && minute < endMinute
        }

        return minute >= startMinute || minute < endMinute
    }
}

enum ClockSchedule {
    static func isVisible(
        at date: Date,
        windows: [ClockWindow],
        calendar: Calendar = .current
    ) -> Bool {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        guard let hour = components.hour, let minute = components.minute else {
            return false
        }

        let minuteOfDay = hour * 60 + minute
        return windows.contains { $0.contains(minuteOfDay) }
    }
}

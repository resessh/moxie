import Foundation
import MoxieCore

extension Day {
    static var today: Day { Day(containing: .now, in: .current) }

    init(containing date: Date, in calendar: Calendar) {
        // 端末のタイムゾーンのまま経過秒を日数に割ると、タイムゾーンが変わったとき記録済みの日と食い違う。
        // 端末の暦で見た年月日を UTC の 0 時に置き直してから数える。
        var utc = calendar
        utc.timeZone = .gmt
        let midnight = utc.date(from: calendar.dateComponents([.era, .year, .month, .day], from: date))!
        self.init(rawValue: Int((midnight.timeIntervalSince1970 / 86_400).rounded(.down)))
    }
}

import Foundation

/// 某一天的法定节假日 / 调休信息
struct HolidayInfo: Hashable {
    /// 假期名称，如「春节」「国庆」
    let name: String
    /// true = 放假（休）；false = 调休上班（班）
    let isOffDay: Bool

    /// 日历格子里的小徽标文字
    var badgeText: String { isOffDay ? "休" : "班" }
}

/// 一个法定假期：连续的放假日期 + 对应的调休上班日
struct HolidayPeriod: Identifiable, Hashable {
    /// 假期名称，如「春节」
    let name: String
    /// 放假首日，如 "2027-02-05"
    let startKey: String
    /// 放假日末日，如 "2027-02-13"
    let endKey: String
    /// 调休上班日列表，如 ["2027-01-31", "2027-02-14"]
    let makeupKeys: [String]

    var id: String { "\(name)-\(startKey)" }

    /// 放假首日所在公历年，如 2027
    var year: Int { Int(startKey.prefix(4)) ?? 0 }

    var startDate: Date { ChineseCalendarHelper.date(fromKey: startKey) ?? Date() }
    var endDate: Date { ChineseCalendarHelper.date(fromKey: endKey) ?? startDate }
    var makeupDates: [Date] { makeupKeys.compactMap { ChineseCalendarHelper.date(fromKey: $0) } }

    /// 放假总天数（首尾都算）
    var dayCount: Int {
        let cal = Calendar.current
        let start = cal.startOfDay(for: startDate)
        let end = cal.startOfDay(for: endDate)
        let diff = cal.dateComponents([.day], from: start, to: end).day ?? 0
        return max(diff + 1, 1)
    }

    enum Status: Equatable {
        /// 还没到，days 为距离放假首日的天数（≥ 1）
        case upcoming(days: Int)
        /// 正在放假
        case ongoing
        /// 已经结束
        case past
    }

    func status(on day: Date) -> Status {
        let cal = Calendar.current
        let today = cal.startOfDay(for: day)
        let start = cal.startOfDay(for: startDate)
        let end = cal.startOfDay(for: endDate)
        if today < start {
            let days = cal.dateComponents([.day], from: today, to: start).day ?? 0
            return .upcoming(days: max(days, 1))
        } else if today <= end {
            return .ongoing
        }
        return .past
    }

    /// 若这一天在该假期内，返回是假期第几天（从 1 开始）
    func dayIndex(on day: Date) -> Int? {
        let cal = Calendar.current
        let today = cal.startOfDay(for: day)
        let start = cal.startOfDay(for: startDate)
        let end = cal.startOfDay(for: endDate)
        guard today >= start, today <= end else { return nil }
        return (cal.dateComponents([.day], from: start, to: today).day ?? 0) + 1
    }
}

extension Calendar {
    /// 所在月份的第一天 0 点
    func startOfMonth(for date: Date) -> Date {
        let comps = dateComponents([.year, .month], from: date)
        return self.date(from: comps) ?? startOfDay(for: date)
    }
}

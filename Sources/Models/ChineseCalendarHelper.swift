import Foundation

/// 农历信息
struct LunarDate {
    /// 六十甲子序号 1...60
    let cycleYear: Int
    /// 农历月 1...12
    let month: Int
    /// 农历日 1...30
    let day: Int
    /// 是否闰月
    let isLeapMonth: Bool
    /// 干支年名，如「丙午」
    let yearName: String
    /// 生肖，如「马」
    let zodiacName: String
    /// 月名，如「冬月」「闰六月」
    let monthName: String
    /// 日名，如「十八」
    let dayName: String

    /// 例：「农历丙午年冬月十八」
    var fullString: String { "农历\(yearName)年\(monthName)\(dayName)" }
}

/// 日历格子 / 详情里显示的小标签
struct DayLabel: Equatable {
    let text: String
    /// 是否节日 / 假期（用强调色显示）
    let isFestival: Bool
}

/// 农历、传统节日、2027 年法定节假日 / 调休的全部计算
enum ChineseCalendarHelper {

    // MARK: - Calendars

    private static let chineseCalendar: Calendar = {
        var cal = Calendar(identifier: .chinese)
        cal.locale = Locale(identifier: "zh_CN")
        cal.timeZone = TimeZone.current
        return cal
    }()

    private static let gregorian: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.locale = Locale(identifier: "zh_CN")
        cal.timeZone = TimeZone.current
        return cal
    }()

    private static let stems = ["甲", "乙", "丙", "丁", "戊", "己", "庚", "辛", "壬", "癸"]
    private static let branches = ["子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥"]
    private static let zodiacs = ["鼠", "牛", "虎", "兔", "龙", "蛇", "马", "羊", "猴", "鸡", "狗", "猪"]
    private static let monthNames = ["正月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "冬月", "腊月"]
    private static let dayNames = [
        "初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
        "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
        "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十"
    ]

    // MARK: - Lunar date

    /// 公历日期 → 农历（基于 Foundation `Calendar(identifier: .chinese)`，自动处理闰月）
    static func lunarDate(for date: Date) -> LunarDate {
        let comps = chineseCalendar.dateComponents([.year, .month, .day], from: date)
        let cycle = comps.year ?? 1
        let month = min(max(comps.month ?? 1, 1), 12)
        let day = min(max(comps.day ?? 1, 1), 30)
        let isLeap = comps.isLeapMonth ?? false

        let stemIndex = ((cycle - 1) % 10 + 10) % 10
        let branchIndex = ((cycle - 1) % 12 + 12) % 12
        let yearName = stems[stemIndex] + branches[branchIndex]
        let zodiacName = zodiacs[branchIndex]
        let monthName = (isLeap ? "闰" : "") + monthNames[month - 1]

        return LunarDate(
            cycleYear: cycle,
            month: month,
            day: day,
            isLeapMonth: isLeap,
            yearName: yearName,
            zodiacName: zodiacName,
            monthName: monthName,
            dayName: dayNames[day - 1]
        )
    }

    // MARK: - Festivals

    /// 农历传统节日：月 * 100 + 日
    private static let lunarFestivalTable: [Int: String] = [
        101: "春节",
        115: "元宵",
        505: "端午",
        707: "七夕",
        715: "中元",
        815: "中秋",
        909: "重阳",
        1208: "腊八"
    ]

    /// 农历传统节日（含除夕；闰月不计）
    static func lunarFestival(for date: Date) -> String? {
        let lunar = lunarDate(for: date)
        guard !lunar.isLeapMonth else { return nil }
        if let name = lunarFestivalTable[lunar.month * 100 + lunar.day] {
            return name
        }
        // 除夕：腊月里，次日为正月初一的那一天（腊月可能是廿九或三十）
        if lunar.month == 12, let next = gregorian.date(byAdding: .day, value: 1, to: date) {
            let nextComps = chineseCalendar.dateComponents([.month, .day], from: next)
            if nextComps.month == 1, nextComps.day == 1, !(nextComps.isLeapMonth ?? false) {
                return "除夕"
            }
        }
        return nil
    }

    /// 固定公历节日
    static func solarFestival(for date: Date) -> String? {
        let comps = gregorian.dateComponents([.month, .day], from: date)
        switch (comps.month ?? 0, comps.day ?? 0) {
        case (1, 1): return "元旦"
        case (5, 1): return "劳动节"
        case (10, 1): return "国庆节"
        default: return nil
        }
    }

    // MARK: - 法定节假日 / 调休（内置基线 + 云端热更新覆盖）
    //
    // 内置基线：2027 年法定节假日安排（国办发明电〔2026〕10 号，2026-11-05 发布），
    // 与 likeclj/Other 仓库 moyu-calendar-qx.js 中已核对过的数据完全一致：
    //   元旦        1月1日–3日，共3天
    //   春节        2月5日（除夕）–13日，共9天；1月31日、2月14日调休上班
    //   清明        4月3日–5日，共3天
    //   劳动节      5月1日–5日，共5天；5月8日调休上班
    //   端午        6月9日，共1天
    //   中秋        9月15日，共1天
    //   国庆        10月1日–7日，共7天；9月26日、10月9日调休上班
    //
    // 运行后会由 HolidaySyncService 从开源 holiday-cn 自动同步各年数据，
    // 同步到的年份整年覆盖内置基线；未同步到的年份继续用内置数据。

    static let builtInPeriods: [HolidayPeriod] = [
        HolidayPeriod(name: "元旦", startKey: "2027-01-01", endKey: "2027-01-03", makeupKeys: []),
        HolidayPeriod(name: "春节", startKey: "2027-02-05", endKey: "2027-02-13", makeupKeys: ["2027-01-31", "2027-02-14"]),
        HolidayPeriod(name: "清明", startKey: "2027-04-03", endKey: "2027-04-05", makeupKeys: []),
        HolidayPeriod(name: "劳动节", startKey: "2027-05-01", endKey: "2027-05-05", makeupKeys: ["2027-05-08"]),
        HolidayPeriod(name: "端午", startKey: "2027-06-09", endKey: "2027-06-09", makeupKeys: []),
        HolidayPeriod(name: "中秋", startKey: "2027-09-15", endKey: "2027-09-15", makeupKeys: []),
        HolidayPeriod(name: "国庆", startKey: "2027-10-01", endKey: "2027-10-07", makeupKeys: ["2027-09-26", "2027-10-09"])
    ]

    /// 云端同步到的各年数据（整年覆盖内置基线），只在主线程写入
    private static var syncedPeriodsByYear: [Int: [HolidayPeriod]] = [:]
    /// 云端同步到的逐日索引（"yyyy-MM-dd" → HolidayInfo）
    private static var syncedLookup: [String: HolidayInfo] = [:]

    /// 当前生效的全部法定假期（内置基线 + 云端同步年份覆盖），按放假首日排序
    static var holidayPeriods: [HolidayPeriod] {
        let overriddenYears = Set(syncedPeriodsByYear.keys)
        var result = builtInPeriods.filter { !overriddenYears.contains($0.year) }
        for year in syncedPeriodsByYear.keys.sorted() {
            if let periods = syncedPeriodsByYear[year] {
                result.append(contentsOf: periods)
            }
        }
        return result.sorted { $0.startKey < $1.startKey }
    }

    /// 当前生效数据覆盖的年份（升序），如 [2026, 2027]
    static var holidayYears: [Int] {
        Array(Set(holidayPeriods.map { $0.year })).sorted()
    }

    /// 写入云端同步到的某年数据：该年份整年覆盖内置基线
    static func applySyncedPeriods(_ periods: [HolidayPeriod], forYear year: Int) {
        guard !periods.isEmpty else { return }
        var lookup: [String: HolidayInfo] = [:]
        let cal = gregorian
        for period in periods {
            guard var cursor = date(fromKey: period.startKey),
                  let end = date(fromKey: period.endKey) else { continue }
            while cursor <= end {
                lookup[dateKey(for: cursor)] = HolidayInfo(name: period.name, isOffDay: true)
                guard let next = cal.date(byAdding: .day, value: 1, to: cursor) else { break }
                cursor = next
            }
            for makeupKey in period.makeupKeys {
                lookup[makeupKey] = HolidayInfo(name: period.name, isOffDay: false)
            }
        }
        guard !lookup.isEmpty else { return }
        // 先清掉该年份上一次同步留下的旧索引，避免修订前的日期残留
        let yearPrefix = String(format: "%04d-", year)
        syncedLookup = syncedLookup.filter { !$0.key.hasPrefix(yearPrefix) }
        syncedLookup.merge(lookup) { _, new in new }
        syncedPeriodsByYear[year] = periods
    }

    private static let builtInLookup: [String: HolidayInfo] = {
        var map: [String: HolidayInfo] = [:]
        let cal = Calendar(identifier: .gregorian)
        for period in builtInPeriods {
            guard var cursor = ChineseCalendarHelper.date(fromKey: period.startKey),
                  let end = ChineseCalendarHelper.date(fromKey: period.endKey) else { continue }
            while cursor <= end {
                map[ChineseCalendarHelper.dateKey(for: cursor)] = HolidayInfo(name: period.name, isOffDay: true)
                guard let next = cal.date(byAdding: .day, value: 1, to: cursor) else { break }
                cursor = next
            }
            for makeupKey in period.makeupKeys {
                map[makeupKey] = HolidayInfo(name: period.name, isOffDay: false)
            }
        }
        return map
    }()

    static func holidayInfo(for date: Date) -> HolidayInfo? {
        let key = dateKey(for: date)
        let year = gregorian.component(.year, from: date)
        if syncedPeriodsByYear[year] != nil {
            // 该年份已被云端数据整年覆盖，避免旧内置数据残留
            return syncedLookup[key]
        }
        return builtInLookup[key]
    }

    /// 当天假期 / 调休的说明文字（选中日详情卡片用）
    static func holidayDetail(for date: Date) -> String? {
        guard let info = holidayInfo(for: date) else { return nil }
        if info.isOffDay {
            let key = dateKey(for: date)
            if let period = holidayPeriods.first(where: {
                $0.name == info.name && key >= $0.startKey && key <= $0.endKey
            }),
               let index = period.dayIndex(on: date) {
                return "\(info.name)假期 第\(index)天 · 共\(period.dayCount)天"
            }
            return "\(info.name)假期"
        }
        return "\(info.name)调休上班"
    }

    // MARK: - Day label（日历格子下方的文字）

    /// 优先级：农历节日 > 放假日名 > 公历节日 > 初一显示月名 > 农历日
    /// （调休上班日照常显示农历日，只用「班」徽标提示）
    static func dayLabel(for date: Date) -> DayLabel {
        if let festival = lunarFestival(for: date) {
            return DayLabel(text: festival, isFestival: true)
        }
        if let info = holidayInfo(for: date), info.isOffDay {
            return DayLabel(text: info.name, isFestival: true)
        }
        if let solar = solarFestival(for: date) {
            return DayLabel(text: solar, isFestival: true)
        }
        let lunar = lunarDate(for: date)
        if lunar.day == 1 {
            return DayLabel(text: lunar.monthName, isFestival: false)
        }
        return DayLabel(text: lunar.dayName, isFestival: false)
    }

    // MARK: - Date key helpers（"yyyy-MM-dd"，按本地时区）

    static func dateKey(for date: Date) -> String {
        let comps = gregorian.dateComponents([.year, .month, .day], from: date)
        return key(year: comps.year ?? 0, month: comps.month ?? 0, day: comps.day ?? 0)
    }

    static func key(year: Int, month: Int, day: Int) -> String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    static func date(fromKey key: String) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        let comps = DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 0, minute: 0, second: 0)
        return gregorian.date(from: comps)
    }
}

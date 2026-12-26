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

/// 月历日期格下方纯文字胶囊的类别（决定配色）
enum DayTagKind: Equatable {
    /// 法定放假日（珊瑚红）
    case holidayOff
    /// 调休上班日（石板蓝）
    case makeup
    /// 二十四节气（玫瑰粉）
    case solarTerm
    /// 传统 / 常见节日（淡紫）
    case festival
}

/// 月历日期格下方的一枚纯文字标签
struct DayTag: Equatable {
    let text: String
    let kind: DayTagKind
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

    // MARK: - 二十四节气（低精度天文公式，按日期精确到天）

    private struct SolarTermDefinition {
        let name: String
        /// 太阳视黄经（度）：春分 0°、夏至 90°、秋分 180°、冬至 270°
        let longitude: Double
        /// 大致所在公历月 / 日（牛顿迭代的初始猜测）
        let month: Int
        let approxDay: Int
    }

    private static let solarTermDefinitions: [SolarTermDefinition] = [
        SolarTermDefinition(name: "小寒", longitude: 285, month: 1, approxDay: 6),
        SolarTermDefinition(name: "大寒", longitude: 300, month: 1, approxDay: 20),
        SolarTermDefinition(name: "立春", longitude: 315, month: 2, approxDay: 5),
        SolarTermDefinition(name: "雨水", longitude: 330, month: 2, approxDay: 19),
        SolarTermDefinition(name: "惊蛰", longitude: 345, month: 3, approxDay: 6),
        SolarTermDefinition(name: "春分", longitude: 0, month: 3, approxDay: 21),
        SolarTermDefinition(name: "清明", longitude: 15, month: 4, approxDay: 5),
        SolarTermDefinition(name: "谷雨", longitude: 30, month: 4, approxDay: 20),
        SolarTermDefinition(name: "立夏", longitude: 45, month: 5, approxDay: 6),
        SolarTermDefinition(name: "小满", longitude: 60, month: 5, approxDay: 21),
        SolarTermDefinition(name: "芒种", longitude: 75, month: 6, approxDay: 6),
        SolarTermDefinition(name: "夏至", longitude: 90, month: 6, approxDay: 21),
        SolarTermDefinition(name: "小暑", longitude: 105, month: 7, approxDay: 7),
        SolarTermDefinition(name: "大暑", longitude: 120, month: 7, approxDay: 23),
        SolarTermDefinition(name: "立秋", longitude: 135, month: 8, approxDay: 8),
        SolarTermDefinition(name: "处暑", longitude: 150, month: 8, approxDay: 23),
        SolarTermDefinition(name: "白露", longitude: 165, month: 9, approxDay: 8),
        SolarTermDefinition(name: "秋分", longitude: 180, month: 9, approxDay: 23),
        SolarTermDefinition(name: "寒露", longitude: 195, month: 10, approxDay: 8),
        SolarTermDefinition(name: "霜降", longitude: 210, month: 10, approxDay: 23),
        SolarTermDefinition(name: "立冬", longitude: 225, month: 11, approxDay: 7),
        SolarTermDefinition(name: "小雪", longitude: 240, month: 11, approxDay: 22),
        SolarTermDefinition(name: "大雪", longitude: 255, month: 12, approxDay: 7),
        SolarTermDefinition(name: "冬至", longitude: 270, month: 12, approxDay: 22)
    ]

    /// 公历日期 → 儒略日（UT 近似，忽略 TT-UT 约 70 秒，对日期无影响）
    private static func julianDay(from date: Date) -> Double {
        date.timeIntervalSince1970 / 86400.0 + 2440587.5
    }

    private static func date(fromJulianDay jd: Double) -> Date {
        Date(timeIntervalSince1970: (jd - 2440587.5) * 86400.0)
    }

    /// 太阳视黄经（度），Meeus 低精度公式，误差约 0.01°（对应节气时刻约 ±15 分钟）
    private static func apparentSolarLongitude(julianDay jd: Double) -> Double {
        let t = (jd - 2451545.0) / 36525.0
        let meanLongitude = 280.46646 + 36000.76983 * t + 0.0003032 * t * t
        let meanAnomaly = 357.52911 + 35999.05029 * t - 0.0001537 * t * t
        let m = meanAnomaly * .pi / 180.0
        let equationOfCenter = (1.914602 - 0.004817 * t - 0.000014 * t * t) * sin(m)
            + (0.019993 - 0.000101 * t) * sin(2 * m)
            + 0.000289 * sin(3 * m)
        let trueLongitude = meanLongitude + equationOfCenter
        let omega = (125.04 - 1934.136 * t) * .pi / 180.0
        let apparent = trueLongitude - 0.00569 - 0.00478 * sin(omega)
        let normalized = apparent.truncatingRemainder(dividingBy: 360.0)
        return normalized < 0 ? normalized + 360.0 : normalized
    }

    /// 牛顿迭代求太阳视黄经等于 target 的时刻（一年内该黄经只出现一次）
    private static func solarTermInstant(_ term: SolarTermDefinition, year: Int) -> Date? {
        let comps = DateComponents(year: year, month: term.month, day: term.approxDay, hour: 12)
        guard let guess = gregorian.date(from: comps) else { return nil }
        var jd = julianDay(from: guess)
        for _ in 0..<10 {
            let lambda = apparentSolarLongitude(julianDay: jd)
            var diff = term.longitude - lambda
            if diff > 180 { diff -= 360 }
            if diff < -180 { diff += 360 }
            if abs(diff) < 0.0001 { break }
            // 太阳平均每天走约 0.9856°
            jd += diff / 0.98564736
        }
        return date(fromJulianDay: jd)
    }

    /// 每年 24 节气的 "月-日" → 名称缓存
    private static var solarTermYearCache: [Int: [String: String]] = [:]
    private static let solarTermCacheLock = NSLock()

    /// 某天的二十四节气名称（如「大雪」「冬至」），不是节气日返回 nil
    static func solarTermName(for date: Date) -> String? {
        let comps = gregorian.dateComponents([.year, .month, .day], from: date)
        guard let year = comps.year, let month = comps.month, let day = comps.day else { return nil }
        let key = "\(month)-\(day)"
        solarTermCacheLock.lock()
        defer { solarTermCacheLock.unlock() }
        if let cached = solarTermYearCache[year] {
            return cached[key]
        }
        var map: [String: String] = [:]
        for term in solarTermDefinitions {
            guard let instant = solarTermInstant(term, year: year) else { continue }
            let c = gregorian.dateComponents([.month, .day], from: instant)
            if let m = c.month, let d = c.day {
                map["\(m)-\(d)"] = term.name
            }
        }
        solarTermYearCache[year] = map
        return map[key]
    }

    // MARK: - 常见公历节日（含母亲节 / 父亲节）

    /// 常见公历节日名称
    static func commonFestival(for date: Date) -> String? {
        let comps = gregorian.dateComponents([.month, .day, .weekday], from: date)
        let month = comps.month ?? 0
        let day = comps.day ?? 0
        let weekday = comps.weekday ?? 1
        switch (month, day) {
        case (1, 1): return "元旦"
        case (2, 14): return "情人节"
        case (3, 8): return "妇女节"
        case (3, 12): return "植树节"
        case (4, 1): return "愚人节"
        case (5, 1): return "劳动节"
        case (5, 4): return "青年节"
        case (6, 1): return "儿童节"
        case (9, 10): return "教师节"
        case (10, 1): return "国庆节"
        case (10, 31): return "万圣夜"
        case (12, 24): return "平安夜"
        case (12, 25): return "圣诞节"
        default: break
        }
        // 母亲节：5 月第二个星期日（8–14 日）；父亲节：6 月第三个星期日（15–21 日）
        if month == 5, weekday == 1, (8...14).contains(day) { return "母亲节" }
        if month == 6, weekday == 1, (15...21).contains(day) { return "父亲节" }
        return nil
    }

    /// 传统 / 常见节日（标签用名：元宵→元宵节、重阳→重阳节），当天没有则 nil
    static func festivalTagName(for date: Date) -> String? {
        if let lunar = lunarFestival(for: date) {
            switch lunar {
            case "元宵": return "元宵节"
            case "重阳": return "重阳节"
            default: return lunar
            }
        }
        return commonFestival(for: date)
    }

    // MARK: - 月历格子标签（法定假期 / 调休 → 节气 → 节日，去重、限数）

    /// 假期全名 → 格子里的简称（元旦 / 春节 / 清明 / 劳动 / 端午 / 中秋 / 国庆）
    static func shortHolidayName(_ name: String) -> String {
        switch name {
        case "劳动节": return "劳动"
        case "清明节": return "清明"
        case "端午节": return "端午"
        case "中秋节": return "中秋"
        case "国庆节": return "国庆"
        default: return name
        }
    }

    /// 是不是这个假期第一个放假日（首日显示节日简称，其余放假日显示「休」）
    static func isFirstOffDay(of holiday: HolidayInfo, on date: Date) -> Bool {
        guard let yesterday = gregorian.date(byAdding: .day, value: -1, to: date) else { return true }
        let previous = holidayInfo(for: yesterday)
        return !(previous?.isOffDay == true && previous?.name == holiday.name)
    }

    /// 某天日期格下方要显示的标签：法定放假 / 调休 → 二十四节气 → 传统与常见节日；
    /// 与假期同名的标签只留假期那一枚（如「劳动」不再重复「劳动节」、「休」不再配「清明」节气），
    /// 最多 maxCount 枚。
    static func dayTags(for date: Date, maxCount: Int = 3) -> [DayTag] {
        var tags: [DayTag] = []
        var seen = Set<String>()
        var holidayNames = Set<String>()
        func append(_ text: String, _ kind: DayTagKind) {
            let key = shortHolidayName(text)
            guard !text.isEmpty, !holidayNames.contains(key), !seen.contains(key), tags.count < maxCount else { return }
            seen.insert(key)
            tags.append(DayTag(text: text, kind: kind))
        }
        if let holiday = holidayInfo(for: date) {
            if holiday.isOffDay {
                append(isFirstOffDay(of: holiday, on: date) ? shortHolidayName(holiday.name) : "休", .holidayOff)
            } else {
                append("班", .makeup)
            }
            holidayNames.insert(shortHolidayName(holiday.name))
        }
        if let term = solarTermName(for: date) {
            append(term, .solarTerm)
        }
        if let festival = festivalTagName(for: date) {
            append(festival, .festival)
        }
        return tags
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
        guard let date = gregorian.date(from: comps) else { return nil }
        // 严格回读校验：拒绝 "2027-02-30" 这类会被日历自动进位的非法日期，避免脏数据变成假期
        let back = gregorian.dateComponents([.year, .month, .day], from: date)
        guard back.year == parts[0], back.month == parts[1], back.day == parts[2] else { return nil }
        return date
    }
}

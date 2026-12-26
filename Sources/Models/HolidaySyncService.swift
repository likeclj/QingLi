import Foundation
import Combine

/// 法定节假日云端热更新服务。
///
/// 数据源：开源项目 holiday-cn（依据国务院办公厅公告整理）
/// - 主源：https://fastly.jsdelivr.net/gh/NateScarlet/holiday-cn@master/{year}.json
/// - 备源：https://raw.githubusercontent.com/NateScarlet/holiday-cn/master/{year}.json
///
/// 每次成功后把原始 JSON 缓存到 Application Support/HolidayCache/holidays_cache_{year}.json，
/// 并按年份整年覆盖内置基线；离线时照常使用缓存。
/// 启动 / 回到前台时静默检查（每年最多 24 小时一次），不阻塞界面、不弹任何提示。
final class HolidaySyncService: ObservableObject {

    static let shared = HolidaySyncService()

    /// 生效的节假日数据每变化一次就自增，驱动界面刷新
    @Published private(set) var dataVersion: Int = 0

    /// 当前本地数据已覆盖的年份（升序），如 [2026, 2027]
    @Published private(set) var coveredYears: [Int] = []

    private let primaryTemplate = "https://fastly.jsdelivr.net/gh/NateScarlet/holiday-cn@master/%d.json"
    private let fallbackTemplate = "https://raw.githubusercontent.com/NateScarlet/holiday-cn/master/%d.json"
    private let throttleInterval: TimeInterval = 24 * 60 * 60

    private let session: URLSession
    private var inFlightYears: Set<Int> = []
    private var didLoadCache = false

    private struct Feed: Decodable {
        let year: Int?
        let days: [Day]

        struct Day: Decodable {
            let name: String
            let date: String
            let isOffDay: Bool
        }
    }

    private init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 15
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        session = URLSession(configuration: config)
        coveredYears = ChineseCalendarHelper.holidayYears
    }

    // MARK: - 对外入口

    /// App 启动 / 回到前台时调用：
    /// 先读本地缓存（立即可用），再按 24 小时节流静默拉取当年与次年数据。
    func refreshIfNeeded() {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { [weak self] in self?.refreshIfNeeded() }
            return
        }
        loadCacheIfNeeded()

        let now = Date()
        let currentYear = Calendar.current.component(.year, from: now)
        // 当年 + 次年（10–12 月公告陆续发布；无论何时都每天静默看一眼，404 也不打扰）
        let targets = [currentYear, currentYear + 1]
        for year in targets where shouldAttempt(year: year, now: now) {
            fetch(year: year)
        }
    }

    private func shouldAttempt(year: Int, now: Date) -> Bool {
        if inFlightYears.contains(year) { return false }
        guard let last = UserDefaults.standard.object(forKey: attemptKey(year)) as? Date else { return true }
        return now.timeIntervalSince(last) >= throttleInterval
    }

    // MARK: - 本地缓存

    private var cacheDirectory: URL? {
        guard let base = try? FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        ) else { return nil }
        let dir = base.appendingPathComponent("HolidayCache", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    /// 只加载一次：读取 Application Support/HolidayCache/holidays_cache_{year}.json 并应用
    private func loadCacheIfNeeded() {
        guard !didLoadCache else { return }
        didLoadCache = true
        guard let dir = cacheDirectory,
              let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else {
            return
        }
        var applied = false
        for url in files {
            let name = url.lastPathComponent
            guard name.hasPrefix("holidays_cache_"), url.pathExtension == "json" else { continue }
            guard let data = try? Data(contentsOf: url), let parsed = Self.parse(data) else { continue }
            ChineseCalendarHelper.applySyncedPeriods(parsed.periods, forYear: parsed.year)
            applied = true
        }
        if applied { publishChange() }
    }

    private func writeCache(_ data: Data, year: Int) {
        guard let dir = cacheDirectory else { return }
        let url = dir.appendingPathComponent("holidays_cache_\(year).json")
        try? data.write(to: url, options: .atomic)
    }

    // MARK: - 网络拉取

    private func fetch(year: Int) {
        inFlightYears.insert(year)
        UserDefaults.standard.set(Date(), forKey: attemptKey(year))
        request(year: year, usingFallback: false)
    }

    private func request(year: Int, usingFallback: Bool) {
        let template = usingFallback ? fallbackTemplate : primaryTemplate
        guard let url = URL(string: String(format: template, year)) else {
            finish(year: year)
            return
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 10)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("QingLiCalendar/1.3.5 (iOS)", forHTTPHeaderField: "User-Agent")

        session.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if error == nil, let data = data, (200...299).contains(status), let parsed = Self.parse(data) {
                self.writeCache(data, year: parsed.year)
                DispatchQueue.main.async {
                    self.apply(parsed: parsed)
                    self.finish(year: year)
                }
            } else if !usingFallback {
                // 主源失败（含 404）→ 静默换备源再试一次
                DispatchQueue.main.async {
                    self.request(year: year, usingFallback: true)
                }
            } else {
                // 两个源都失败（如次年尚未发布）：静默结束，明天再试
                DispatchQueue.main.async {
                    self.finish(year: year)
                }
            }
        }.resume()
    }

    private func apply(parsed: (year: Int, periods: [HolidayPeriod])) {
        ChineseCalendarHelper.applySyncedPeriods(parsed.periods, forYear: parsed.year)
        publishChange()
    }

    private func finish(year: Int) {
        inFlightYears.remove(year)
    }

    private func publishChange() {
        let years = ChineseCalendarHelper.holidayYears
        if years != coveredYears { coveredYears = years }
        dataVersion += 1
    }

    private func attemptKey(_ year: Int) -> String {
        "qingli.holidays.attempt.\(year)"
    }

    // MARK: - 解析 holiday-cn JSON

    /// 返回 (year, HolidayPeriod 列表)；格式不符或为空返回 nil
    private static func parse(_ data: Data) -> (year: Int, periods: [HolidayPeriod])? {
        guard let feed = try? JSONDecoder().decode(Feed.self, from: data) else { return nil }
        // 过滤脏条目：空假期名、或非法日期（如 "2027-02-30"），不让它们变成错误假期
        let validDays = feed.days.filter { day in
            !day.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            ChineseCalendarHelper.date(fromKey: day.date) != nil
        }
        let periods = makePeriods(from: validDays)
        guard !periods.isEmpty else { return nil }
        let year = feed.year ?? Int(periods[0].startKey.prefix(4)) ?? 0
        guard year > 0 else { return nil }
        return (year, periods)
    }

    /// 把逐日数据整理成 HolidayPeriod：同名连续放假日合成一段，调休上班日归到最近的假期段
    private static func makePeriods(from days: [Feed.Day]) -> [HolidayPeriod] {
        var offByName: [String: [String]] = [:]
        var workByName: [String: [String]] = [:]
        for day in days {
            let name = displayName(for: day.name)
            if day.isOffDay {
                offByName[name, default: []].append(day.date)
            } else {
                workByName[name, default: []].append(day.date)
            }
        }

        var result: [HolidayPeriod] = []
        for (name, rawOff) in offByName {
            let offDays = Array(Set(rawOff)).sorted()
            let workDays = Array(Set(workByName[name] ?? [])).sorted()
            let runs = contiguousRuns(in: offDays)
            for (runIndex, run) in runs.enumerated() {
                guard let start = run.first, let end = run.last else { continue }
                let makeup: [String]
                if runs.count == 1 {
                    makeup = workDays
                } else {
                    makeup = workDays.filter { nearestRunIndex(for: $0, runs: runs) == runIndex }
                }
                result.append(HolidayPeriod(name: name, startKey: start, endKey: end, makeupKeys: makeup))
            }
        }
        return result.sorted { $0.startKey < $1.startKey }
    }

    /// 把 holiday-cn 里的名字统一成界面惯用简称（清明 / 端午 / 中秋 / 国庆）
    private static func displayName(for rawName: String) -> String {
        switch rawName.trimmingCharacters(in: .whitespacesAndNewlines) {
        case "清明节": return "清明"
        case "端午节": return "端午"
        case "中秋节": return "中秋"
        case "国庆节": return "国庆"
        default: return rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    private static func contiguousRuns(in keys: [String]) -> [[String]] {
        var runs: [[String]] = []
        var current: [String] = []
        for key in keys {
            if let last = current.last, !areAdjacent(last, key) {
                runs.append(current)
                current = []
            }
            current.append(key)
        }
        if !current.isEmpty { runs.append(current) }
        return runs
    }

    private static func areAdjacent(_ first: String, _ second: String) -> Bool {
        guard let a = ChineseCalendarHelper.date(fromKey: first),
              let b = ChineseCalendarHelper.date(fromKey: second) else { return false }
        return Calendar(identifier: .gregorian).dateComponents([.day], from: a, to: b).day == 1
    }

    private static func nearestRunIndex(for key: String, runs: [[String]]) -> Int? {
        guard let date = ChineseCalendarHelper.date(fromKey: key) else { return nil }
        let cal = Calendar(identifier: .gregorian)
        var bestIndex: Int?
        var bestDistance = Int.max
        for (index, run) in runs.enumerated() {
            guard let start = run.first.flatMap({ ChineseCalendarHelper.date(fromKey: $0) }),
                  let end = run.last.flatMap({ ChineseCalendarHelper.date(fromKey: $0) }) else { continue }
            if date >= start && date <= end { return index }
            let dStart = abs(cal.dateComponents([.day], from: date, to: start).day ?? 0)
            let dEnd = abs(cal.dateComponents([.day], from: date, to: end).day ?? 0)
            let distance = min(dStart, dEnd)
            if distance < bestDistance {
                bestDistance = distance
                bestIndex = index
            }
        }
        return bestIndex
    }
}

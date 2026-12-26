import Foundation

/// 某一天的「宜 / 忌」
struct DailyAlmanac: Equatable {
    /// 今日宜（3 项）
    let suitable: [String]
    /// 今日忌（3 项）
    let avoid: [String]
}

/// 纯本地、确定性的每日宜忌生成器。
/// 以公历年月日（year * 10000 + month * 100 + day）为随机种子：
/// - 同一天无论何时打开，得到的宜 / 忌完全一致；
/// - 「宜」与「忌」取自两个互不相交的词池，同一天绝不会出现重复或互相矛盾的条目；
/// - 不联网、不依赖任何系统权限。
enum DailyAlmanacHelper {

    /// 每天展示的条数（宜 3 条、忌 3 条）
    static let dailyCount = 3

    /// 宜池：适合做的日常小事与传统历书里的吉事
    static let suitablePool: [String] = [
        "出行", "会友", "读书", "整理", "纳财", "理发", "健身", "早睡",
        "烹饪", "散步", "拍照", "购置", "签约", "修缮", "静心", "喝茶",
        "复盘", "搬迁", "祈福", "疗愈", "早起", "观星", "赏花", "扫除",
        "写作", "冥想", "种花", "归家", "赠礼", "储蓄", "沐浴", "晒被",
        "煮茶", "听雨", "临帖", "赴约", "洗衣", "独处", "听歌", "记账",
        "练字", "谈心", "远足", "买菜", "手作", "静坐", "浇花", "开窗"
    ]

    /// 忌池：传统历书里的凶事与日常里该避开的小毛病
    static let avoidPool: [String] = [
        "熬夜", "争执", "冲动消费", "久坐", "暴饮暴食", "借贷", "远行", "拖延",
        "熬心", "动土", "裁衣", "冒进", "敷衍", "酗酒", "赖床", "多疑",
        "翻旧账", "说谎", "赌气", "内耗", "贪凉", "暴怒", "犹豫", "轻信",
        "失信", "晚归", "久视", "沉迷", "抱怨", "催促", "挥霍", "攀比",
        "独断", "夜宵", "冷饮", "浮躁", "空想", "逞强", "迁怒", "推责",
        "爽约", "苛责"
    ]

    /// 按日期取当天的宜忌（使用本地日历的年月日）
    static func almanac(for date: Date, calendar: Calendar = .current) -> DailyAlmanac {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return almanac(
            year: comps.year ?? 1970,
            month: comps.month ?? 1,
            day: comps.day ?? 1
        )
    }

    /// 由年月日直接计算（便于单元验证）
    static func almanac(year: Int, month: Int, day: Int) -> DailyAlmanac {
        almanac(seed: seed(year: year, month: month, day: day))
    }

    /// 日期种子：year * 10000 + month * 100 + day
    static func seed(year: Int, month: Int, day: Int) -> Int {
        year * 10000 + month * 100 + day
    }

    /// 由种子确定性地生成当天的宜 / 忌
    static func almanac(seed: Int) -> DailyAlmanac {
        var generator = SplitMix64(seed: UInt64(bitPattern: Int64(seed)))
        let suitable = pick(dailyCount, from: suitablePool, using: &generator)
        let avoid = pick(dailyCount, from: avoidPool, using: &generator)
        return DailyAlmanac(suitable: suitable, avoid: avoid)
    }

    /// 用带种子的 Fisher–Yates 洗牌从词池中取 count 个不重复条目
    private static func pick(_ count: Int, from pool: [String], using generator: inout SplitMix64) -> [String] {
        guard !pool.isEmpty else { return [] }
        var indices = Array(pool.indices)
        var i = indices.count - 1
        while i > 0 {
            let j = Int(generator.next() % UInt64(i + 1))
            indices.swapAt(i, j)
            i -= 1
        }
        return indices.prefix(min(count, indices.count)).map { pool[$0] }
    }
}

/// SplitMix64：轻量、确定性的带种子伪随机数发生器
private struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

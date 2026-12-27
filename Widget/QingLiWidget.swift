import SwiftUI
import WidgetKit

// MARK: - Timeline

/// 一条小组件时间线条目：`date` 是当天 00:00（本地时区），视图里的所有内容都由它推算。
struct QingLiEntry: TimelineEntry {
    let date: Date
}

/// 时间线提供者：一次给出今天、明天、后天三个午夜条目——
/// 即使系统对刷新限流，过了 00:00 小组件也会准时滚到新的一天；
/// 同时在下一个午夜请求刷新一次。
struct QingLiTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> QingLiEntry {
        QingLiEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (QingLiEntry) -> Void) {
        completion(QingLiEntry(date: Calendar.current.startOfDay(for: Date())))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QingLiEntry>) -> Void) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var entries: [QingLiEntry] = []
        for offset in 0..<3 {
            if let day = calendar.date(byAdding: .day, value: offset, to: today) {
                entries.append(QingLiEntry(date: day))
            }
        }
        let nextMidnight = calendar.date(byAdding: .day, value: 1, to: today)
            ?? today.addingTimeInterval(24 * 60 * 60)
        completion(Timeline(entries: entries, policy: .after(nextMidnight)))
    }
}

// MARK: - Today info

/// 小组件所需的当日数据（与 App 今日首页同一口径，直接复用共享的纯 Swift 计算）。
struct QingLiTodayInfo {
    struct Badge {
        let text: String
        let foreground: Color
        let background: Color
        let spoken: String
    }

    /// 顶部小字：「12月 · 周六」
    let monthWeekday: String
    /// 大字日号：「26」
    let dayNumber: String
    /// 农历：「冬月十八」
    let lunarText: String
    /// 下一个假期倒计时：「元旦 6天」/「元旦 明天」/「假期中」
    let countdown: String?
    /// 倒计时读屏文案
    let countdownSpoken: String?
    /// 状态徽标：休 / 班 / 周末 / 工作日
    let badge: Badge
    /// 大字日号配色：假日红 / 补班蓝 / 主色
    let dayColor: Color
    /// 读屏日期：「12月26日 周六」
    let spokenDate: String

    init(date: Date, calendar: Calendar = .current) {
        let comps = calendar.dateComponents([.month, .day, .weekday], from: date)
        let month = comps.month ?? 1
        let day = comps.day ?? 1
        let weekday = comps.weekday ?? 1
        let shortWeekdays = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
        let weekdayText = shortWeekdays[((weekday - 1) % 7 + 7) % 7]
        monthWeekday = "\(month)月 · \(weekdayText)"
        dayNumber = "\(day)"
        spokenDate = "\(month)月\(day)日 \(weekdayText)"

        let lunar = ChineseCalendarHelper.lunarDate(for: date)
        lunarText = lunar.monthName + lunar.dayName

        let holiday = ChineseCalendarHelper.holidayInfo(for: date)
        let weekend = calendar.isDateInWeekend(date)

        // 大字配色与 TodayView v1.3.5 完全一致：
        // 法定放假（休）→ 假日红；调休补班（班，即使在周末）→ 补班蓝；
        // 普通周六 / 周日 → 假日红；普通工作日 → 系统主色。
        if let holiday = holiday {
            dayColor = holiday.isOffDay ? Color.holidayRed : Color.makeupBlue
        } else {
            dayColor = weekend ? Color.holidayRed : Color.primary
        }

        // 状态徽标（与 TodayView 的 badgeInfo 同一口径）：
        // 法定放假「休」/ 调休上班「班」为实心胶囊；周末 / 工作日为淡色胶囊。
        if let holiday = holiday {
            if holiday.isOffDay {
                badge = Badge(text: "休", foreground: .white, background: .offDayCoral, spoken: "\(holiday.name)假期")
            } else {
                badge = Badge(text: "班", foreground: .white, background: .makeupSlate, spoken: "\(holiday.name)调休上班")
            }
        } else if weekend {
            badge = Badge(
                text: "周末",
                foreground: .offDayCoral,
                background: Color.offDayCoral.opacity(0.12),
                spoken: "周末"
            )
        } else {
            badge = Badge(
                text: "工作日",
                foreground: .secondary,
                background: Color.primary.opacity(0.06),
                spoken: "工作日"
            )
        }

        // 下一个还没结束的法定假期（正在放假则显示「假期中」）
        var countdownText: String?
        var spokenText: String?
        if let period = ChineseCalendarHelper.holidayPeriods.first(where: { period -> Bool in
            if case .past = period.status(on: date) { return false }
            return true
        }) {
            switch period.status(on: date) {
            case .upcoming(let days):
                if days <= 1 {
                    countdownText = "\(period.name) 明天"
                    spokenText = "\(period.name)明天开始"
                } else {
                    countdownText = "\(period.name) \(days)天"
                    spokenText = "\(period.name)还有\(days)天"
                }
            case .ongoing:
                countdownText = "假期中"
                spokenText = "\(period.name)假期中"
            case .past:
                break
            }
        }
        countdown = countdownText
        countdownSpoken = spokenText
    }

    /// 整块小组件的读屏文案
    var spokenText: String {
        var parts: [String] = [spokenDate]
        parts.append(badge.spoken)
        parts.append("农历\(lunarText)")
        if let countdownSpoken = countdownSpoken { parts.append("下一个假期，\(countdownSpoken)") }
        return parts.joined(separator: "，")
    }
}

// MARK: - Widget view（systemSmall：大字日号为绝对主角）

struct QingLiWidgetEntryView: View {
    let entry: QingLiEntry

    var body: some View {
        let info = QingLiTodayInfo(date: entry.date)
        VStack(spacing: 0) {
            topRow(info)

            Spacer(minLength: 2)

            Text(verbatim: info.dayNumber)
                .font(.system(size: 66, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundColor(info.dayColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)

            Spacer(minLength: 2)

            bottomRow(info)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(info.spokenText)
        .qingLiWidgetBackground(Color.todayBackground)
    }

    /// 顶行：月份 · 短星期（次要小字）+ 右上角状态徽标（休 / 班 / 周末 / 工作日，淡色胶囊）
    private func topRow(_ info: QingLiTodayInfo) -> some View {
        HStack(alignment: .center, spacing: 4) {
            Text(verbatim: info.monthWeekday)
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer(minLength: 2)

            Text(verbatim: info.badge.text)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(info.badge.foreground)
                .lineLimit(1)
                .padding(.horizontal, 6)
                .padding(.vertical, 2.5)
                .background(Capsule().fill(info.badge.background))
        }
    }

    /// 底行：农历（左）+ 下一个假期倒计时胶囊（右）
    private func bottomRow(_ info: QingLiTodayInfo) -> some View {
        HStack(alignment: .center, spacing: 5) {
            Text(verbatim: info.lunarText)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(Color.primary.opacity(0.82))
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Spacer(minLength: 0)

            if let countdown = info.countdown {
                Text(verbatim: countdown)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundColor(.brandCoral)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.brandCoral.opacity(0.12)))
                    .layoutPriority(1)
            }
        }
    }
}

// MARK: - Background（iOS 14–16 / iOS 17+ 两套实现）

private extension View {
    /// iOS 17+ 使用 `.containerBackground(for: .widget)`（系统在 StandBy / 锁屏等场景可自动移除背景）；
    /// iOS 14–16 没有该 API：退回整块暖米纸底 + 16pt 内边距（与 iOS 17 的默认内容边距一致）。
    @ViewBuilder
    func qingLiWidgetBackground(_ color: Color) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            containerBackground(for: .widget) { color }
        } else {
            ZStack {
                color
                self.padding(16)
            }
        }
    }
}

// MARK: - Widget

@main
struct QingLiWidgetBundle: WidgetBundle {
    var body: some Widget {
        QingLiTodayWidget()
    }
}

struct QingLiTodayWidget: Widget {
    private let kind = "QingLiTodayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QingLiTimelineProvider()) { entry in
            QingLiWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("今朝 · 今日")
        .description("大字今天，附农历与下一个假期倒计时。")
        .supportedFamilies([.systemSmall])
    }
}

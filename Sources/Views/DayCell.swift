import SwiftUI

/// 月视图里的单个日期格子（v1.3.0 全屏苹果风）。
/// 顶部对齐：日号（周末柔和灰）→ 农历小字（初一显示月名，下方一道 1.5pt 珊瑚红细线）→
/// 纯文字圆角胶囊标签（法定放假 / 调休「班」/ 二十四节气 / 传统与常见节日，无图标、无角标）。
/// 今天：整块（日号 + 农历）包在实心珊瑚红圆里，文字全白，与苹果日历的今日圆一致。
/// 相邻月份的日期整体淡化，保留胶囊标签但降为 55% 透明度。
struct DayCell: View {
    let date: Date
    let isToday: Bool
    let isCurrentMonth: Bool
    /// 6 周月份 / 小屏行高较矮时收紧字号与间距
    let compact: Bool
    let tags: [DayTag]
    let onTap: () -> Void

    private let calendar = Calendar.current

    private var dayNumber: String {
        String(calendar.component(.day, from: date))
    }

    /// 周六、周日（weekday: 1 = 周日，7 = 周六）
    private var isWeekend: Bool {
        let weekday = calendar.component(.weekday, from: date)
        return weekday == 1 || weekday == 7
    }

    private var lunar: LunarDate {
        ChineseCalendarHelper.lunarDate(for: date)
    }

    /// 农历小字：初一显示月名（冬月 / 腊月 / 正月…），其余显示农历日
    private var lunarText: String {
        lunar.day == 1 ? lunar.monthName : lunar.dayName
    }

    /// 农历月初一：月名下方画珊瑚红细线
    private var isLunarMonthStart: Bool {
        lunar.day == 1
    }

    private var circleSize: CGFloat { compact ? 38 : 44 }

    private var numberColor: Color {
        if isToday { return .white }
        if !isCurrentMonth { return Color.primary.opacity(0.22) }
        if isWeekend { return .monthWeekendText }
        return .primary
    }

    private var lunarColor: Color {
        if isToday { return Color.white.opacity(0.95) }
        if !isCurrentMonth { return Color.primary.opacity(0.20) }
        if isWeekend { return .monthWeekendText.opacity(0.88) }
        return Color.primary.opacity(0.72)
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 0) {
                dayBlock
                    .frame(height: circleSize, alignment: .top)

                if !tags.isEmpty {
                    VStack(spacing: compact ? 2 : 3) {
                        ForEach(Array(tags.enumerated()), id: \.offset) { _, tag in
                            DayTagPill(tag: tag, faded: !isCurrentMonth, compact: compact)
                        }
                    }
                    .padding(.top, compact ? 3 : 4)
                }

                Spacer(minLength: 0)
            }
            .padding(.top, compact ? 4 : 6)
            .padding(.horizontal, 2)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    /// 日号 + 农历：今天用实心珊瑚红圆包住两行白字
    private var dayBlock: some View {
        ZStack {
            if isToday {
                Circle()
                    .fill(Color.brandCoral)
                    .frame(width: circleSize, height: circleSize)
            }

            VStack(spacing: isToday ? 0 : 1) {
                Text(dayNumber)
                    .font(.system(size: isToday ? (compact ? 16 : 18) : (compact ? 17 : 19), weight: .bold))
                    .foregroundColor(numberColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(lunarText)
                    .font(.system(size: compact ? 9.5 : 10.5, weight: isToday ? .semibold : .medium))
                    .foregroundColor(lunarColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .overlay(lunarUnderline, alignment: .bottom)
            }
            .padding(.horizontal, 2)
            .padding(.top, isToday ? 0 : (compact ? 3 : 5))
        }
        .frame(maxWidth: .infinity)
    }

    /// 农历月初一：农历小字下方 1.5pt 珊瑚红细线（iOS 14 用经典 overlay(_:alignment:) 重载）
    @ViewBuilder
    private var lunarUnderline: some View {
        if isLunarMonthStart && !isToday {
            Capsule()
                .fill(Color.brandCoral)
                .frame(height: 1.5)
                .offset(y: 2)
        }
    }

    private var accessibilityText: String {
        var text = "\(calendar.component(.month, from: date))月\(dayNumber)日，农历\(lunar.monthName)\(lunar.dayName)"
        if isToday { text = "今天，" + text }
        if !tags.isEmpty {
            text += "，" + tags.map(\.text).joined(separator: "、")
        }
        return text
    }
}

/// 日期格下方的纯文字圆角胶囊：无图标、无角标，只有文字 + 柔和底色
struct DayTagPill: View {
    let tag: DayTag
    /// 相邻月份格子整体淡化
    let faded: Bool
    let compact: Bool

    private var background: Color {
        switch tag.kind {
        case .holidayOff: return .tagOffDayBackground
        case .makeup: return .tagMakeupBackground
        case .solarTerm: return .tagSolarTermBackground
        case .festival: return .tagFestivalBackground
        }
    }

    private var foreground: Color {
        switch tag.kind {
        case .holidayOff: return .tagOffDayText
        case .makeup: return .tagMakeupText
        case .solarTerm: return .tagSolarTermText
        case .festival: return .tagFestivalText
        }
    }

    private var weight: Font.Weight {
        switch tag.kind {
        case .holidayOff, .makeup: return .bold
        case .solarTerm, .festival: return .semibold
        }
    }

    var body: some View {
        Text(tag.text)
            .font(.system(size: compact ? 9.5 : 10, weight: weight))
            .foregroundColor(foreground.opacity(faded ? 0.55 : 1))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, compact ? 3.5 : 4)
            .padding(.vertical, compact ? 1.5 : 2)
            .background(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(background.opacity(faded ? 0.55 : 1))
            )
    }
}

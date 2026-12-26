import SwiftUI

/// 月视图里的单个日期格子。
/// 从上到下三行：公历日号 → 农历小字（初一显示月名，传统节日用强调色）→ 法定假期 / 调休状态行
/// （放假首日显示节日简称、其余放假日「休」为朱砂红；调休「班」为石板蓝；
/// 相邻月份的灰色格子保留状态但降为 55% 透明度，月底照样一眼看出接上的假期）。
/// 没有假期 / 调休的日子第三行留空，保证整行高度一致、农历对齐。
struct DayCell: View {
    let date: Date
    let isSelected: Bool
    let isToday: Bool
    let isCurrentMonth: Bool
    let label: DayLabel
    let holiday: HolidayInfo?
    let onTap: () -> Void

    private var dayNumber: String {
        String(Calendar.current.component(.day, from: date))
    }

    /// 是不是这个假期的第一个放假日（首日显示节日名，其余放假日显示「休」）
    private var isFirstOffDay: Bool {
        guard let holiday = holiday else { return false }
        guard let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: date) else { return true }
        let previous = ChineseCalendarHelper.holidayInfo(for: yesterday)
        return !(previous?.isOffDay == true && previous?.name == holiday.name)
    }

    /// 法定假期全名 → 格子里用的两字简称（元旦 / 春节 / 清明 / 劳动 / 端午 / 中秋 / 国庆）
    private var shortHolidayName: String {
        switch holiday?.name ?? "" {
        case "劳动节": return "劳动"
        case "清明节": return "清明"
        case "端午节": return "端午"
        case "中秋节": return "中秋"
        case "国庆节": return "国庆"
        default: return holiday?.name ?? ""
        }
    }

    /// 状态行：放假 → 首日节日简称 / 其余「休」（朱砂红）；调休 → 「班」（石板蓝）
    /// 相邻月份的灰色格子保留状态但用 55% 透明度。
    private var holidayIndicator: (text: String, color: Color)? {
        guard let holiday = holiday else { return nil }
        let base: Color = holiday.isOffDay ? .holidayRed : .makeupBlue
        let color = isCurrentMonth ? base : base.opacity(0.55)
        if holiday.isOffDay {
            return (isFirstOffDay ? shortHolidayName : "休", color)
        }
        return ("班", color)
    }

    /// 农历小字：农历传统节日用强调色，初一显示月名，其余显示农历日；
    /// 节日与法定假期同名（端午 / 中秋）时让位给状态行，改写农历日，避免两行重复。
    private var lunarLabel: DayLabel {
        let lunar = ChineseCalendarHelper.lunarDate(for: date)
        let plain = DayLabel(text: lunar.day == 1 ? lunar.monthName : lunar.dayName, isFestival: false)
        guard let festival = ChineseCalendarHelper.lunarFestival(for: date) else { return plain }
        if holiday != nil, festival == shortHolidayName {
            return plain
        }
        return DayLabel(text: festival, isFestival: true)
    }

    /// 有假期时农历行不受 dayLabel（会返回假期名）影响，始终显示农历 / 传统节日
    private var displayedLabel: DayLabel {
        holiday == nil ? label : lunarLabel
    }

    private var numberColor: Color {
        if isSelected { return .white }
        if isToday { return .brandCoral }
        if !isCurrentMonth { return Color.primary.opacity(0.28) }
        return .primary
    }

    private var labelColor: Color {
        if !isCurrentMonth { return Color.secondary.opacity(0.45) }
        if displayedLabel.isFestival { return .offDayCoral.opacity(0.9) }
        if isSelected { return .brandCoral }
        return .secondary
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 1) {
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(Color.brandCoral)
                            .frame(width: 32, height: 32)
                    } else if isToday {
                        Circle()
                            .fill(Color.brandCoral.opacity(0.12))
                            .frame(width: 32, height: 32)
                    }
                    Text(dayNumber)
                        .font(.system(size: 17, weight: isSelected || isToday ? .semibold : .regular, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(numberColor)
                }
                .frame(height: 32)

                Text(displayedLabel.text)
                    .font(.system(size: 10, weight: displayedLabel.isFestival ? .semibold : .regular))
                    .foregroundColor(labelColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(height: 13)

                if let indicator = holidayIndicator {
                    Text(indicator.text)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(indicator.color)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(height: 13)
                } else {
                    Color.clear
                        .frame(height: 13)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? Color.brandCoral.opacity(0.08) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

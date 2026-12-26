import SwiftUI

/// 月视图里的单个日期格子。
/// 日期下方一栏：当月有法定假期 / 调休时直接标「休 / 班」（放假首日显示节日名），
/// 用鲜明的红色 / 石板蓝区分；其余日子显示农历或传统节日。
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

    /// 底部标记（仅当月）：放假 → 首日节日名 / 其余「休」（朱疹红）；调休 → 「班」（石板蓝）
    private var holidayIndicator: (text: String, color: Color)? {
        guard isCurrentMonth, let holiday = holiday else { return nil }
        if holiday.isOffDay {
            return (isFirstOffDay ? holiday.name : "休", .holidayRed)
        }
        return ("班", .makeupBlue)
    }

    private var numberColor: Color {
        if isSelected { return .white }
        if isToday { return .brandCoral }
        if !isCurrentMonth { return Color.primary.opacity(0.28) }
        return .primary
    }

    private var labelColor: Color {
        if !isCurrentMonth { return Color.secondary.opacity(0.45) }
        if label.isFestival { return .offDayCoral.opacity(0.9) }
        if isSelected { return .brandCoral }
        return .secondary
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 2) {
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

                if let indicator = holidayIndicator {
                    Text(indicator.text)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(indicator.color)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                } else {
                    Text(label.text)
                        .font(.system(size: 10, weight: label.isFestival ? .semibold : .regular))
                        .foregroundColor(labelColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? Color.brandCoral.opacity(0.08) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

import SwiftUI

/// 月视图里的单个日期格子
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

    private var badgeText: String? {
        guard isCurrentMonth, let holiday = holiday else { return nil }
        return holiday.badgeText
    }

    private var badgeColor: Color {
        (holiday?.isOffDay ?? true) ? Color.offDayCoral : Color.makeupSlate
    }

    private var numberColor: Color {
        if isSelected { return .white }
        if isToday { return .brandCoral }
        if !isCurrentMonth { return Color.primary.opacity(0.28) }
        return .primary
    }

    private var labelColor: Color {
        if !isCurrentMonth { return Color.secondary.opacity(0.45) }
        if label.isFestival { return .offDayCoral }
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

                Text(label.text)
                    .font(.system(size: 10, weight: label.isFestival ? .semibold : .regular))
                    .foregroundColor(labelColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? Color.brandCoral.opacity(0.08) : Color.clear)
            )
            .overlay(alignment: .topTrailing) {
                if let badgeText = badgeText {
                    Text(badgeText)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 14, height: 14)
                        .background(RoundedRectangle(cornerRadius: 3.5, style: .continuous).fill(badgeColor))
                        .padding(.top, 1)
                        .padding(.trailing, 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

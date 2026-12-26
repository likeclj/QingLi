import SwiftUI

/// 2027 年法定节假日一览（放假 + 调休上班 + 距今天数），点一行可跳到对应日期
struct HolidayListView: View {
    let onPick: (HolidayPeriod) -> Void

    private var today: Date { Calendar.current.startOfDay(for: Date()) }
    private let periods = ChineseCalendarHelper.holidayPeriods

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("2027 法定节假日")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Spacer(minLength: 8)
                Text("国办发明电〔2026〕10 号")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 6)
            .padding(.top, 6)

            VStack(spacing: 0) {
                ForEach(periods.indices, id: \.self) { index in
                    let period = periods[index]
                    Button {
                        onPick(period)
                    } label: {
                        HolidayRow(period: period, today: today)
                    }
                    .buttonStyle(.plain)

                    if index < periods.count - 1 {
                        Divider()
                            .padding(.leading, 68)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.cardBackground)
                    .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 4)
            )

            Text("2028 年放假安排通常要到 2027 年 11 月左右公布。")
                .font(.system(size: 11))
                .foregroundColor(.secondary.opacity(0.85))
                .padding(.horizontal, 6)
        }
    }
}

/// 单个假期行
struct HolidayRow: View {
    let period: HolidayPeriod
    let today: Date

    private var status: HolidayPeriod.Status { period.status(on: today) }

    var body: some View {
        HStack(spacing: 12) {
            dateBadge

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(period.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                    Text("\(period.dayCount)天")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.offDayCoral)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(Color.offDayCoral.opacity(0.12)))
                }
                Text(rangeText)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                if !makeupText.isEmpty {
                    HStack(spacing: 4) {
                        Text("班")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 13, height: 13)
                            .background(RoundedRectangle(cornerRadius: 3, style: .continuous).fill(Color.makeupSlate))
                        Text("调休上班：\(makeupText)")
                            .font(.system(size: 11))
                            .foregroundColor(.makeupSlate)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
            }

            Spacer(minLength: 6)

            countdownView
        }
        .padding(.vertical, 9)
        .contentShape(Rectangle())
    }

    private var dateBadge: some View {
        let cal = Calendar.current
        let month = cal.component(.month, from: period.startDate)
        let day = cal.component(.day, from: period.startDate)
        return VStack(spacing: -1) {
            Text("\(month)月")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.offDayCoral)
            Text("\(day)")
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.offDayCoral)
        }
        .frame(width: 44, height: 44)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.offDayCoral.opacity(0.1)))
    }

    @ViewBuilder
    private var countdownView: some View {
        switch status {
        case .upcoming(let days):
            if days == 1 {
                Text("明天")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.brandCoral)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.brandCoral.opacity(0.12)))
            } else {
                VStack(alignment: .trailing, spacing: 0) {
                    Text("还有")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text("\(days)")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(.brandCoral)
                        Text("天")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
            }
        case .ongoing:
            Text("假期中")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.offDayCoral))
        case .past:
            Text("已结束")
                .font(.system(size: 12))
                .foregroundColor(.secondary.opacity(0.7))
        }
    }

    private var rangeText: String {
        let start = DateFormatText.monthDay.string(from: period.startDate)
        if period.startKey == period.endKey {
            return start
        }
        let end = DateFormatText.monthDay.string(from: period.endDate)
        return "\(start) – \(end)"
    }

    private var makeupText: String {
        period.makeupDates
            .map { DateFormatText.monthDay.string(from: $0) }
            .joined(separator: "、")
    }
}

import SwiftUI

/// 年月快速选择（点击顶栏「2026年12月 ▾」弹出）
struct MonthPickerSheet: View {
    @Environment(\.presentationMode) private var presentationMode
    @Binding var displayedMonth: Date
    @Binding var selectedDate: Date

    @State private var year: Int

    private let months = Array(1...12)
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)

    init(displayedMonth: Binding<Date>, selectedDate: Binding<Date>) {
        _displayedMonth = displayedMonth
        _selectedDate = selectedDate
        _year = State(initialValue: Calendar.current.component(.year, from: displayedMonth.wrappedValue))
    }

    var body: some View {
        let cal = Calendar.current
        let displayedYear = cal.component(.year, from: displayedMonth)
        let displayedMonthNumber = cal.component(.month, from: displayedMonth)

        VStack(spacing: 16) {
            HStack {
                Button {
                    year -= 1
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color(ui: .secondarySystemFill)))
                }
                .buttonStyle(PlainButtonStyle())

                Spacer()

                Text("\(String(year))年")
                    .font(.system(size: 20, weight: .bold, design: .rounded))

                Spacer()

                Button {
                    year += 1
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color(ui: .secondarySystemFill)))
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, 24)

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(months, id: \.self) { month in
                    let isSelected = (year == displayedYear) && (month == displayedMonthNumber)
                    Button {
                        pick(month: month, year: year)
                    } label: {
                        Text("\(month)月")
                            .font(.system(size: 15, weight: isSelected ? .semibold : .regular))
                            .foregroundColor(isSelected ? .white : .primary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 42)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(isSelected ? Color.brandCoral : Color(ui: .secondarySystemFill))
                            )
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 24)

            Spacer(minLength: 0)

            Button {
                goToday()
            } label: {
                Text("回到今天")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.brandCoral)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.brandCoral.opacity(0.12)))
            }
            .buttonStyle(PlainButtonStyle())
            .padding(.bottom, 14)
        }
        .padding(.top, 22)
        .frame(maxWidth: .infinity)
        .background(Color.pageBackground.ignoresSafeArea())
    }

    private func pick(month: Int, year: Int) {
        let cal = Calendar.current
        let comps = DateComponents(year: year, month: month, day: 1, hour: 0, minute: 0, second: 0)
        guard let first = cal.date(from: comps) else { return }
        displayedMonth = cal.startOfMonth(for: first)
        let today = Date()
        if cal.isDate(today, equalTo: first, toGranularity: .month) {
            selectedDate = cal.startOfDay(for: today)
        } else {
            selectedDate = cal.startOfDay(for: first)
        }
        dismiss()
    }

    private func goToday() {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        displayedMonth = cal.startOfMonth(for: today)
        selectedDate = today
        dismiss()
    }

    /// iOS 14 兼容：用 presentationMode 关闭弹层（@Environment(\.dismiss) 需 iOS 15+）
    private func dismiss() {
        presentationMode.wrappedValue.dismiss()
    }
}

import SwiftUI

/// 首页的两个页面：今日大字页 / 月历页
enum HomeTab: String {
    case today
    case month
}

struct ContentView: View {
    /// 打开 App 默认就是「今日」大字首页
    @State private var selectedTab: HomeTab = .today

    /// 节假日云端热更新：数据一有变化，今日页 / 月历 / 假期列表立即刷新
    @ObservedObject private var holidaySync = HolidaySyncService.shared
    @Environment(\.scenePhase) private var scenePhase

    // 月历页签
    @State private var displayedMonth: Date = Calendar.current.startOfMonth(for: Date())
    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var showingMonthPicker = false
    @State private var dragOffset: CGFloat = 0

    private let calendar = Calendar.current
    private let weekdayNames = ["一", "二", "三", "四", "五", "六", "日"]

    var body: some View {
        let _ = holidaySync.dataVersion
        Group {
            if selectedTab == .today {
                TodayView(
                    onOpenMonth: { openMonthFromToday() },
                    onJumpToHoliday: { period in jumpFromToday(period) }
                )
            } else {
                monthTab
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.easeInOut(duration: 0.22), value: selectedTab)
        .onAppear {
            HolidaySyncService.shared.refreshIfNeeded()
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                HolidaySyncService.shared.refreshIfNeeded()
            }
        }
        .sheet(isPresented: $showingMonthPicker) {
            MonthPickerSheet(displayedMonth: $displayedMonth, selectedDate: $selectedDate)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    private func switchTab(to tab: HomeTab) {
        withAnimation(.easeInOut(duration: 0.22)) {
            selectedTab = tab
        }
    }

    /// 今日页右上角「月历」快捷入口：回到当月并切到月历
    private func openMonthFromToday() {
        goToToday()
        switchTab(to: .month)
    }

    /// 今日页假期卡片：跳到该假期并切到月历
    private func jumpFromToday(_ period: HolidayPeriod) {
        jumpToHoliday(period)
        switchTab(to: .month)
    }

    // MARK: - 月历页签

    private var monthTab: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 10)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    calendarCard
                    holidaySyncFooter
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 24)
            }
        }
        .background(Color.pageBackground.ignoresSafeArea())
    }

    /// 月历页脚：一行轻量同步说明（替代原来的底部「法定节假日」列表；假期直接标在日期格下方）
    private var holidaySyncFooter: some View {
        Text(footerText)
            .font(.system(size: 11))
            .foregroundColor(.secondary.opacity(0.85))
            .frame(maxWidth: .infinity, alignment: .center)
    }

    private var footerText: String {
        let years = holidaySync.coveredYears
        guard !years.isEmpty else { return "节假日数据自动同步" }
        return "节假日数据自动同步 · 当前已含 \(yearsText(years)) 年"
    }

    /// 连续年份写成「2026–2027」，不连续写成「2026、2028」
    private func yearsText(_ years: [Int]) -> String {
        guard let first = years.first, let last = years.last else { return "" }
        if years.count == 1 { return "\(first)" }
        if years == Array(first...last) { return "\(first)–\(last)" }
        return years.map(String.init).joined(separator: "、")
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 6) {
            // 返回「今日」首页（月历页唯一入口为今日页右上角「月历」按钮）
            Button {
                switchTab(to: .today)
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12, weight: .bold))
                    Text("今日")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundColor(.brandCoral)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Capsule().fill(Color.brandCoral.opacity(0.12)))
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("返回今日")

            Button {
                showingMonthPicker = true
            } label: {
                HStack(spacing: 4) {
                    Text(monthTitle)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("选择年月")

            Spacer(minLength: 4)

            Button {
                shiftMonth(-1)
            } label: {
                chevronIcon("chevron.left")
            }
            .buttonStyle(.plain)
            .accessibilityLabel("上个月")

            Button {
                shiftMonth(1)
            } label: {
                chevronIcon("chevron.right")
            }
            .buttonStyle(.plain)
            .accessibilityLabel("下个月")
        }
    }

    private func chevronIcon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(.primary)
            .frame(width: 30, height: 30)
            .background(Circle().fill(Color.cardBackground))
            .contentShape(Rectangle())
    }

    // MARK: - Calendar card

    private var calendarCard: some View {
        VStack(spacing: 8) {
            weekdayHeader
                .padding(.top, 4)

            monthGrid

            dayInfoCard
                .padding(.top, 2)
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.cardBackground)
                .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 4)
        )
        .simultaneousGesture(monthSwipeGesture)
    }

    private var weekdayHeader: some View {
        HStack(spacing: 0) {
            ForEach(weekdayNames.indices, id: \.self) { index in
                Text(weekdayNames[index])
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(index >= 5 ? Color.offDayCoral.opacity(0.85) : Color.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    /// 按周分行的月历网格：每两周之间画一道 0.5pt 细横线（如手账 / 编辑日历的周分隔）
    private var monthGrid: some View {
        let days = gridDays
        let weeks = stride(from: 0, to: days.count, by: 7).map {
            Array(days[$0..<min($0 + 7, days.count)])
        }
        return VStack(spacing: 0) {
            ForEach(Array(weeks.enumerated()), id: \.offset) { weekIndex, week in
                HStack(spacing: 0) {
                    ForEach(week, id: \.self) { date in
                        DayCell(
                            date: date,
                            isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                            isToday: calendar.isDateInToday(date),
                            isCurrentMonth: calendar.isDate(date, equalTo: displayedMonth, toGranularity: .month),
                            label: ChineseCalendarHelper.dayLabel(for: date),
                            holiday: ChineseCalendarHelper.holidayInfo(for: date),
                            onTap: { select(date) }
                        )
                    }
                }

                if weekIndex < weeks.count - 1 {
                    Rectangle()
                        .fill(Color.secondary.opacity(0.12))
                        .frame(height: 0.5)
                        .padding(.horizontal, 2)
                }
            }
        }
        .offset(x: dragOffset)
    }

    private var monthSwipeGesture: some Gesture {
        DragGesture(minimumDistance: 24)
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                dragOffset = max(-64, min(64, value.translation.width * 0.35))
            }
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                let isHorizontal = abs(dx) > abs(dy) && abs(dx) > 48
                withAnimation(.easeOut(duration: 0.18)) {
                    dragOffset = 0
                }
                if isHorizontal {
                    shiftMonth(dx < 0 ? 1 : -1)
                }
            }
    }

    // MARK: - Selected day info card

    private var dayInfoCard: some View {
        let lunar = ChineseCalendarHelper.lunarDate(for: selectedDate)
        let holiday = ChineseCalendarHelper.holidayInfo(for: selectedDate)
        let festival = ChineseCalendarHelper.lunarFestival(for: selectedDate)
        let comps = calendar.dateComponents([.year, .month, .day, .weekday], from: selectedDate)
        let weekday = comps.weekday ?? 1
        let weekdayName = fullWeekdayName(weekday)
        let isWeekend = weekday == 1 || weekday == 7

        let extraTag: String? = {
            if let festival = festival, festival != holiday?.name {
                return festival
            }
            if holiday == nil {
                return ChineseCalendarHelper.solarFestival(for: selectedDate)
            }
            return nil
        }()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(comps.month ?? 1)月\(comps.day ?? 1)日")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Text(weekdayName)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.secondary)
                Spacer(minLength: 0)
                // 年份用 String 拼接，避免 SwiftUI 本地化把 2026 格式化成「2,026」
                Text(verbatim: "\(comps.year ?? 0)年")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary.opacity(0.85))
                    .monospacedDigit()
            }

            HStack(spacing: 8) {
                Text(lunar.fullString)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.primary.opacity(0.85))
                Text("\(lunar.zodiacName)年")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color(uiColor: .tertiarySystemFill)))
                Spacer(minLength: 0)
            }

            Rectangle()
                .fill(Color.primary.opacity(0.06))
                .frame(height: 1)

            HStack(spacing: 8) {
                if let holiday = holiday {
                    let color = holiday.isOffDay ? Color.offDayCoral : Color.makeupSlate
                    Text(holiday.badgeText)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 18, height: 18)
                        .background(RoundedRectangle(cornerRadius: 4.5, style: .continuous).fill(color))
                    Text(ChineseCalendarHelper.holidayDetail(for: selectedDate) ?? holiday.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(color)
                } else {
                    Text(isWeekend ? "周末" : "工作日")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.secondary)
                }
                Spacer(minLength: 0)
                if let tag = extraTag {
                    Text(tag)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.brandCoral)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.brandCoral.opacity(0.12)))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.pageBackground)
        )
    }

    // MARK: - Helpers

    private var monthTitle: String {
        let comps = calendar.dateComponents([.year, .month], from: displayedMonth)
        return "\(comps.year ?? 0)年\(comps.month ?? 1)月"
    }

    /// 当前月网格：周一起始，首尾补齐相邻月份日期，保证整周
    private var gridDays: [Date] {
        let firstOfMonth = calendar.startOfMonth(for: displayedMonth)
        let weekday = calendar.component(.weekday, from: firstOfMonth) // 1 = 周日
        let leading = (weekday + 5) % 7                                 // 周一为一周第一天
        let daysInMonth = calendar.range(of: .day, in: .month, for: firstOfMonth)?.count ?? 30
        let totalCells = ((leading + daysInMonth + 6) / 7) * 7
        guard let start = calendar.date(byAdding: .day, value: -leading, to: firstOfMonth) else { return [] }
        return (0..<totalCells).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    private func fullWeekdayName(_ weekday: Int) -> String {
        let names = ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"]
        let index = (weekday - 1 + 7) % 7
        return names[index]
    }

    private func select(_ date: Date) {
        selectedDate = calendar.startOfDay(for: date)
        if !calendar.isDate(date, equalTo: displayedMonth, toGranularity: .month) {
            withAnimation(.easeInOut(duration: 0.2)) {
                displayedMonth = calendar.startOfMonth(for: date)
            }
        }
    }

    private func shiftMonth(_ delta: Int) {
        guard let newMonth = calendar.date(byAdding: .month, value: delta, to: displayedMonth) else { return }
        let newStart = calendar.startOfMonth(for: newMonth)
        withAnimation(.easeInOut(duration: 0.2)) {
            displayedMonth = newStart
        }
        // 选中日期跟着翻月，日号尽量保持不变（月底自动收缩）
        let day = calendar.component(.day, from: selectedDate)
        let daysInNew = calendar.range(of: .day, in: .month, for: newStart)?.count ?? 28
        var comps = calendar.dateComponents([.year, .month], from: newStart)
        comps.day = min(day, daysInNew)
        if let newSelected = calendar.date(from: comps) {
            selectedDate = calendar.startOfDay(for: newSelected)
        }
    }

    private func goToToday() {
        let today = calendar.startOfDay(for: Date())
        withAnimation(.easeInOut(duration: 0.2)) {
            displayedMonth = calendar.startOfMonth(for: today)
            selectedDate = today
        }
    }

    private func jumpToHoliday(_ period: HolidayPeriod) {
        let start = calendar.startOfDay(for: period.startDate)
        let end = calendar.startOfDay(for: period.endDate)
        let today = calendar.startOfDay(for: Date())
        let target: Date
        if today >= start && today <= end {
            target = today
        } else {
            target = start
        }
        withAnimation(.easeInOut(duration: 0.25)) {
            displayedMonth = calendar.startOfMonth(for: target)
            selectedDate = target
        }
    }
}

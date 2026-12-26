import SwiftUI

/// 首页的两个页面：今日大字页 / 月历页
enum HomeTab: String {
    case today
    case month
}

struct ContentView: View {
    /// 打开 App 默认就是「今日」大字首页
    @State private var selectedTab: HomeTab = .today

    /// 节假日云端热更新：数据一有变化，今日页 / 月历立即刷新
    @ObservedObject private var holidaySync = HolidaySyncService.shared
    @Environment(\.scenePhase) private var scenePhase

    // 月历页签
    @State private var displayedMonth: Date = Calendar.current.startOfMonth(for: Date())
    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var showingMonthPicker = false
    @State private var dragOffset: CGFloat = 0

    private let calendar = Calendar.current
    /// 周日为一周第一天（与苹果日历 / 参考设计一致）
    private let weekdayNames = ["日", "一", "二", "三", "四", "五", "六"]
    private let monthTitles = ["一月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "十一月", "十二月"]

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

    // MARK: - 月历页签（v1.3.0 全屏苹果风）

    /// 整屏月历：白色 / 纯黑底，无卡片容器、无底栏；顶栏 → 星期栏 → 撑满剩余高度的周行网格
    private var monthTab: some View {
        let weeks = weekRows
        return GeometryReader { proxy in
            VStack(spacing: 0) {
                topBar
                weekdayHeader
                monthGrid(weeks: weeks)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
        }
        .background(Color.monthBackground.ignoresSafeArea())
    }

    // MARK: - Top bar（‹ 今日 + 右侧年份/翻月 + 大号月份标题）

    private var topBar: some View {
        VStack(alignment: .leading, spacing: 2) {
            // 第一行：左侧「‹ 今日」返回今日首页；右侧年份 + 上/下月
            HStack(spacing: 0) {
                Button {
                    switchTab(to: .today)
                } label: {
                    HStack(spacing: 2) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .semibold))
                        Text("今日")
                            .font(.system(size: 15, weight: .medium))
                    }
                    .foregroundColor(.brandCoral)
                    .padding(.vertical, 6)
                    .padding(.trailing, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("返回今日")

                Spacer(minLength: 8)

                HStack(spacing: 0) {
                    Button {
                        showingMonthPicker = true
                    } label: {
                        // 年份用 String 拼接，避免 SwiftUI 本地化把 2026 格式化成「2,026」
                        Text(verbatim: "\(displayedYear)年")
                            .font(.system(size: 15, weight: .medium))
                            .monospacedDigit()
                            .foregroundColor(.secondary)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 4)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("选择年月")

                    Button {
                        shiftMonth(-1)
                    } label: {
                        navChevron("chevron.left")
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("上个月")

                    Button {
                        shiftMonth(1)
                    } label: {
                        navChevron("chevron.right")
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("下个月")
                }
            }

            // 第二行：大号月份标题（如「十二月」），轻点打开年月选择
            Button {
                showingMonthPicker = true
            } label: {
                HStack(alignment: .center, spacing: 6) {
                    Text(bigMonthTitle)
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary.opacity(0.5))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("选择年月，当前 \(displayedYear)年\(bigMonthTitle)")
        }
        .padding(.horizontal, 20)
        .padding(.top, 2)
        .padding(.bottom, 6)
    }

    private func navChevron(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.primary.opacity(0.82))
            .frame(width: 34, height: 30)
            .contentShape(Rectangle())
    }

    // MARK: - Weekday header（日 一 二 三 四 五 六 + 0.5pt 细线）

    private var weekdayHeader: some View {
        HStack(spacing: 0) {
            ForEach(weekdayNames.indices, id: \.self) { index in
                Text(weekdayNames[index])
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(index == 0 || index == 6 ? Color.primary.opacity(0.30) : Color.primary.opacity(0.55))
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 6)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.monthHairline)
                .frame(height: 0.5)
        }
    }

    // MARK: - 全高周行网格（GeometryReader 均分剩余高度，周与周之间 0.5pt 细线）

    private func monthGrid(weeks: [[Date]]) -> some View {
        GeometryReader { geo in
            let weekCount = max(weeks.count, 1)
            let lineHeight: CGFloat = 0.5
            let totalLines = lineHeight * CGFloat(weekCount - 1)
            let rowHeight = max(56, (geo.size.height - totalLines) / CGFloat(weekCount))
            // 6 周月份 / 小屏行高较矮：收紧字号；极矮时只显示前 2 枚胶囊，绝不溢出
            let compact = rowHeight < 112
            let maxTags = rowHeight >= 100 ? 3 : 2
            VStack(spacing: 0) {
                ForEach(Array(weeks.enumerated()), id: \.offset) { weekIndex, week in
                    HStack(spacing: 0) {
                        ForEach(week, id: \.self) { date in
                            DayCell(
                                date: date,
                                isToday: calendar.isDateInToday(date),
                                isCurrentMonth: calendar.isDate(date, equalTo: displayedMonth, toGranularity: .month),
                                compact: compact,
                                tags: ChineseCalendarHelper.dayTags(for: date, maxCount: maxTags),
                                onTap: { select(date) }
                            )
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(height: rowHeight)

                    if weekIndex < weekCount - 1 {
                        Rectangle()
                            .fill(Color.monthHairline)
                            .frame(height: lineHeight)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
            .offset(x: dragOffset)
            .clipped()
            .contentShape(Rectangle())
            .simultaneousGesture(monthSwipeGesture)
        }
    }

    /// 左右滑动切换上 / 下个月
    private var monthSwipeGesture: some Gesture {
        DragGesture(minimumDistance: 24)
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                dragOffset = max(-72, min(72, value.translation.width * 0.32))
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

    // MARK: - Helpers

    private var displayedYear: Int {
        calendar.component(.year, from: displayedMonth)
    }

    /// 大号月份标题：十二月 / 一月 …
    private var bigMonthTitle: String {
        let month = calendar.component(.month, from: displayedMonth)
        return monthTitles[(month - 1 + 12) % 12]
    }

    /// 当前月网格按周分行：周日起始，首尾补齐相邻月份日期，保证整周（5 或 6 行）
    private var weekRows: [[Date]] {
        let days = gridDays
        return stride(from: 0, to: days.count, by: 7).map {
            Array(days[$0..<min($0 + 7, days.count)])
        }
    }

    private var gridDays: [Date] {
        let firstOfMonth = calendar.startOfMonth(for: displayedMonth)
        let weekday = calendar.component(.weekday, from: firstOfMonth) // 1 = 周日
        let leading = weekday - 1                                       // 周日为一周第一天
        let daysInMonth = calendar.range(of: .day, in: .month, for: firstOfMonth)?.count ?? 30
        let totalCells = ((leading + daysInMonth + 6) / 7) * 7
        guard let start = calendar.date(byAdding: .day, value: -leading, to: firstOfMonth) else { return [] }
        return (0..<totalCells).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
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

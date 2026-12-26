import SwiftUI
import Combine

/// 今日首页：打开 App 第一眼就看到上方的一言、超大字号当日日期、农历、
/// 每日宜忌，以及下一个法定假期倒计时。
/// 暖米纸感 + 东方极简，浅色 / 深色自适应；纯只读，不申请任何权限。
///
/// v1.3.2：首页支持左右滑动切换日期。`displayedDate` 是当前查看的日期，
/// `actualToday` 始终记录真正的今天；不在今天时顶栏出现「回今天」。
struct TodayView: View {
    /// 右上角「月历」快捷入口
    let onOpenMonth: () -> Void
    /// 点按假期倒计时卡片：跳到月历并定位到该假期
    let onJumpToHoliday: (HolidayPeriod) -> Void

    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var holidaySync = HolidaySyncService.shared
    @State private var actualToday: Date = Calendar.current.startOfDay(for: Date())
    @State private var displayedDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var quote: HitokotoQuote?
    @State private var quoteRequestID: Int = 0

    // 左右滑动切日期
    @State private var dragOffset: CGFloat = 0
    @State private var swapOffset: CGFloat = 0
    @State private var contentOpacity: Double = 1
    @State private var swapToken: Int = 0
    @State private var pendingDate: Date?

    private let calendar = Calendar.current
    private let weekdayNames = ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"]

    var body: some View {
        let _ = holidaySync.dataVersion
        GeometryReader { proxy in
            let compact = proxy.size.height < 700
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 0) {
                    header
                        .padding(.horizontal, 22)
                        .padding(.top, compact ? 6 : 10)

                    Spacer(minLength: compact ? 8 : 16)

                    quoteBlock(compact: compact)
                        .padding(.horizontal, 26)

                    Spacer(minLength: compact ? 8 : 16)

                    dayContent(compact: compact)
                }
                .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .top)
            }
            .background(Color.todayBackground.ignoresSafeArea())
            .simultaneousGesture(dateSwipeGesture)
        }
        .onAppear {
            refreshToday(snapIfViewingToday: true)
            if quote == nil {
                quote = HitokotoService.nextFallbackQuote()
            }
            loadQuote(rotateFallbackOnFailure: false)
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                // 回到前台时刷新日期与一言：确保始终显示真正的「今天」，且每次都是新的一句
                refreshToday(snapIfViewingToday: true)
                loadQuote(rotateFallbackOnFailure: quote?.isFallback == true)
            }
        }
    }

    // MARK: - 当日内容（大字 + 宜忌 + 假期倒计时，随 displayedDate 变化）

    private func dayContent(compact: Bool) -> some View {
        VStack(spacing: 0) {
            hero(compact: compact)
                .padding(.horizontal, 20)

            almanacCard(compact: compact)
                .padding(.horizontal, 20)
                .padding(.top, compact ? 10 : 16)

            nextHolidayCard
                .padding(.horizontal, 20)
                .padding(.top, compact ? 10 : 16)
                .padding(.bottom, compact ? 20 : 28)
        }
        .offset(x: dragOffset + swapOffset)
        .opacity(contentOpacity)
    }

    // MARK: - 顶部：年月 + 「回今天」 + 月历快捷入口

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            Text(verbatim: monthTitle)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundColor(.secondary)
                .accessibilityLabel("当前月份 \(monthTitle)")

            if !isViewingActualToday {
                Button {
                    returnToToday()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 10, weight: .bold))
                        Text("回今天")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundColor(.brandCoral)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.brandCoral.opacity(0.10)))
                    .overlay(Capsule().stroke(Color.brandCoral.opacity(0.16), lineWidth: 0.5))
                    .contentShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())
                .transition(.opacity.combined(with: .scale(scale: 0.88)))
                .accessibilityLabel("回到今天")
            }

            Spacer(minLength: 8)

            Button(action: onOpenMonth) {
                HStack(spacing: 6) {
                    Image(systemName: "calendar")
                        .font(.system(size: 13, weight: .semibold))
                    Text("月历")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundColor(.brandCoral)
                .padding(.horizontal, 13)
                .padding(.vertical, 8)
                .background(Capsule().fill(Color.brandCoral.opacity(0.10)))
                .overlay(Capsule().stroke(Color.brandCoral.opacity(0.16), lineWidth: 0.5))
                .contentShape(Capsule())
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel("打开月历")
        }
    }

    // MARK: - 上方留白处：一言

    /// 轻点可立即换一句；新句加载时淡入淡出。切日期不触发刷新。
    private func quoteBlock(compact: Bool) -> some View {
        let displayed = quote ?? HitokotoService.defaultQuote
        return ZStack {
            Button {
                Haptics.light()
                loadQuote(rotateFallbackOnFailure: true)
            } label: {
                VStack(spacing: compact ? 4 : 5) {
                    Text(displayed.text)
                        .font(.system(size: compact ? 13.5 : 15, weight: .regular, design: .serif))
                        .lineSpacing(compact ? 3 : 5)
                        .multilineTextAlignment(.center)
                        .foregroundColor(Color.primary.opacity(0.74))
                        .lineLimit(3)
                        .minimumScaleFactor(0.8)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("— \(displayed.attribution)")
                        .font(.system(size: compact ? 11 : 11.5, weight: .medium))
                        .foregroundColor(.secondary.opacity(0.85))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, minHeight: compact ? 52 : 62, alignment: .center)
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .id(displayed.signature)
            .transition(.opacity)
            .accessibilityLabel("一言：\(displayed.text)，\(displayed.attribution)")
            .accessibilityHint("轻点换一句")
        }
    }

    // MARK: - 主视觉：超大日号 + 星期徽标 + 农历

    private func hero(compact: Bool) -> some View {
        let date = displayedDate
        let comps = calendar.dateComponents([.year, .month, .day, .weekday], from: date)
        let dayNumber = comps.day ?? 1
        let weekday = comps.weekday ?? 1
        let weekdayName = weekdayNames[(weekday - 1 + 7) % 7]
        let isWeekendDay = isWeekend(date)
        let lunar = ChineseCalendarHelper.lunarDate(for: date)
        let holiday = ChineseCalendarHelper.holidayInfo(for: date)
        let festival = ChineseCalendarHelper.lunarFestival(for: date)
            ?? ChineseCalendarHelper.solarFestival(for: date)
        let badge = badgeInfo(holiday: holiday, isWeekend: isWeekendDay)
        let holidayTag: String? = (holiday?.isOffDay == true) ? holiday?.name : nil
        let festivalTag: String? = festival ?? holidayTag
        let eyebrow = eyebrowInfo
        let numberSize: CGFloat = compact ? 128 : 152
        let numberFont = Font.system(size: numberSize, weight: .bold, design: .rounded).monospacedDigit()

        return VStack(spacing: 0) {
            Text(verbatim: eyebrow.text)
                .font(.system(size: 13, weight: .bold))
                .tracking(eyebrow.isMuted ? 2.5 : 5)
                .foregroundColor(eyebrow.isMuted ? Color.secondary : Color.brandCoral)
                .padding(.leading, eyebrow.isMuted ? 2.5 : 5)

            // 用不可见的「88」占位锁定行高：个位（1–9）与两位（10–31）日号切换时大字区域高度完全一致，
            // 下方星期 / 农历 / 宜忌不会上下跳动；等宽数字（Font.monospacedDigit，iOS 13+）让日号宽度也保持稳定。
            ZStack {
                Text(verbatim: "88")
                    .font(numberFont)
                    .lineLimit(1)
                    .opacity(0)
                    .accessibilityHidden(true)

                Text("\(dayNumber)")
                    .font(numberFont)
                    .foregroundColor(dayNumberColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityLabel("\(dayNumber)日")
            }
            .frame(maxWidth: .infinity)

            HStack(alignment: .center, spacing: 10) {
                Text(weekdayName)
                    .font(.system(size: compact ? 28 : 32, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)

                Text(badge.text)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(badge.foreground)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(badge.background))
                    .accessibilityLabel(badge.accessibilityText)
            }
            .padding(.top, -4)

            VStack(spacing: compact ? 7 : 9) {
                Text("农历 \(lunar.monthName)\(lunar.dayName)")
                    .font(.system(size: compact ? 24 : 27, weight: .medium))
                    .foregroundColor(.primary.opacity(0.86))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .accessibilityLabel(lunar.fullString)

                // 不可见的占位胶囊锁定这一行高度（与真实胶囊同字号同内边距）：
                // 节日 / 调休胶囊出现或消失时，这一行高度不变，下方内容不会上下跳动。
                ZStack {
                    Text(verbatim: "占位")
                        .font(.system(size: 13, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .opacity(0)
                        .accessibilityHidden(true)

                    HStack(spacing: 8) {
                        Text("\(lunar.yearName)\(lunar.zodiacName)年")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.primary.opacity(0.06)))

                        if let festivalTag = festivalTag {
                            Text(festivalTag)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.brandCoral)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(Color.brandCoral.opacity(0.12)))
                        } else if let holiday = holiday, !holiday.isOffDay {
                            Text("\(holiday.name)调休上班")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.makeupSlate)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(Color.makeupSlate.opacity(0.12)))
                        }
                    }
                    .lineLimit(1)
                }
            }
            .padding(.top, compact ? 8 : 10)
        }
    }

    // MARK: - 每日宜忌卡片（丙午马年 与 下一个假期 之间）

    private func almanacCard(compact: Bool) -> some View {
        let almanac = DailyAlmanacHelper.almanac(for: displayedDate)
        return HStack(spacing: 0) {
            almanacColumn(title: "宜", items: almanac.suitable, tint: .almanacSuitable, compact: compact)

            Rectangle()
                .fill(Color.primary.opacity(0.07))
                .frame(width: 1, height: 22)

            almanacColumn(title: "忌", items: almanac.avoid, tint: .almanacAvoid, compact: compact)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.todayCard)
                .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.todayCardBorder, lineWidth: 1)
        )
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(daySpokenPrefix)宜：\(almanac.suitable.joined(separator: "、"))；忌：\(almanac.avoid.joined(separator: "、"))"
        )
    }

    private func almanacColumn(title: String, items: [String], tint: Color, compact: Bool) -> some View {
        let badgeSize: CGFloat = compact ? 22 : 25
        return HStack(spacing: compact ? 6 : 8) {
            Text(title)
                .font(.system(size: compact ? 12 : 13, weight: .bold))
                .foregroundColor(tint)
                .frame(width: badgeSize, height: badgeSize)
                .background(Circle().fill(tint.opacity(0.14)))
                .overlay(Circle().stroke(tint.opacity(0.24), lineWidth: 0.5))

            Text(items.joined(separator: " · "))
                .font(.system(size: compact ? 13 : 14, weight: .semibold))
                .foregroundColor(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, compact ? 6 : 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 左右滑动切日期

    /// 横向滑动主导（> 纵向 1.2 倍）才跟手；轻滑 / 快速一甩都能翻一天。
    private var dateSwipeGesture: some Gesture {
        DragGesture(minimumDistance: 20, coordinateSpace: .local)
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) * 1.2 else {
                    if dragOffset != 0 { dragOffset = 0 }
                    return
                }
                // 跟手阻尼：最多偏移 72pt
                dragOffset = max(-72, min(72, value.translation.width * 0.32))
            }
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                let isHorizontal = abs(dx) > abs(dy) * 1.2
                let projected = value.predictedEndTranslation.width
                let isFlick = abs(dx) >= 24 && abs(projected) > 110 && (projected < 0) == (dx < 0)

                if isHorizontal && (dx <= -48 || (isFlick && dx < 0)) {
                    shiftDay(1)   // 向左滑 → 下一天
                } else if isHorizontal && (dx >= 48 || (isFlick && dx > 0)) {
                    shiftDay(-1)  // 向右滑 → 前一天
                } else {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                        dragOffset = 0
                    }
                }
            }
    }

    /// 在 `displayedDate` 基础上前后平移若干天（带轻滑淡出 → 换日 → 滑入）。
    private func shiftDay(_ delta: Int) {
        let base = pendingDate ?? displayedDate
        guard let target = calendar.date(byAdding: .day, value: delta, to: base) else { return }
        goToDay(target, slide: delta)
    }

    /// 点「回今天」：平滑回到真正的今天。
    private func returnToToday() {
        let today = calendar.startOfDay(for: Date())
        actualToday = today
        let base = pendingDate ?? displayedDate
        guard !calendar.isDate(base, inSameDayAs: today) else { return }
        let delta = calendar.dateComponents([.day], from: calendar.startOfDay(for: base), to: today).day ?? 0
        goToDay(today, slide: delta >= 0 ? 1 : -1)
    }

    private func goToDay(_ target: Date, slide: Int) {
        let newDate = calendar.startOfDay(for: target)
        // 真的换了一天（滑动换日 / 点「回今天」）→ 一记很轻的触感反馈
        Haptics.light()
        swapToken += 1
        let token = swapToken
        pendingDate = newDate
        // 先快速淡出并朝滑动方向微移，在不可见时换日，再轻滑淡入
        withAnimation(.easeIn(duration: 0.09)) {
            swapOffset = CGFloat(-slide) * 22
            contentOpacity = 0
            dragOffset = 0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
            guard token == swapToken else { return }
            pendingDate = nil
            swapOffset = CGFloat(slide) * 22
            withAnimation(.easeOut(duration: 0.17)) {
                displayedDate = newDate
                swapOffset = 0
                contentOpacity = 1
            }
        }
    }

    // MARK: - 一言加载

    /// 拉取新的一言：成功则淡入新句；失败时按需轮换内置兜底句，界面永不为空。
    private func loadQuote(rotateFallbackOnFailure: Bool) {
        quoteRequestID += 1
        let requestID = quoteRequestID
        let previous = quote
        HitokotoService.fetchQuote(excluding: previous?.signature) { fetched in
            // 回调保证在主线程
            guard requestID == quoteRequestID else { return }

            if let fetched = fetched {
                withAnimation(.easeInOut(duration: 0.45)) {
                    quote = fetched
                }
                HitokotoService.lastHitokotoUUID = fetched.uuid
            } else if rotateFallbackOnFailure {
                let fallback = HitokotoService.nextFallbackQuote(excluding: previous?.signature)
                withAnimation(.easeInOut(duration: 0.45)) {
                    quote = fallback
                }
            }
        }
    }

    // MARK: - 下一个法定假期倒计时卡片（相对 displayedDate）

    private var nextHolidayCard: some View {
        Group {
            if let period = nextUpcomingPeriod() {
                let status = period.status(on: displayedDate)
                Button {
                    onJumpToHoliday(period)
                } label: {
                    holidayCard(period: period, status: status)
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityLabel(accessibilityText(for: period, status: status))
            } else {
                Text(noUpcomingHolidayText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
        }
    }

    private func holidayCard(period: HolidayPeriod, status: HolidayPeriod.Status) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Text("下一个假期")
                    .font(.system(size: 12, weight: .bold))
                    .tracking(1.5)
                    .foregroundColor(.secondary)
                Text("·")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary.opacity(0.5))
                Text(period.name)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.brandCoral)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary.opacity(0.55))
            }

            Rectangle()
                .fill(Color.primary.opacity(0.06))
                .frame(height: 1)

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(rangeLine(for: period))
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                                .foregroundColor(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(detailLine(for: period, status: status))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                Spacer(minLength: 4)

                countdownLabel(for: period, status: status)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.todayCard)
                .shadow(color: Color.black.opacity(0.05), radius: 14, x: 0, y: 6)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.todayCardBorder, lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    @ViewBuilder
    private func countdownLabel(for period: HolidayPeriod, status: HolidayPeriod.Status) -> some View {
        switch status {
        case .upcoming(let days):
            if days == 1 {
                Text("明天")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.brandCoral)
                    .fixedSize(horizontal: true, vertical: false)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(days)")
                        .font(.system(size: 38, weight: .bold, design: .rounded))
                                .foregroundColor(.brandCoral)
                    Text("天后")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.brandCoral.opacity(0.9))
                }
                .fixedSize(horizontal: true, vertical: false)
            }
        case .ongoing:
            Text("假期中")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(Color.offDayCoral))
                .fixedSize(horizontal: true, vertical: false)
        case .past:
            EmptyView()
        }
    }

    // MARK: - 数据辅助

    private struct DayBadge {
        let text: String
        let foreground: Color
        let background: Color
        let accessibilityText: String
    }

    private func badgeInfo(holiday: HolidayInfo?, isWeekend: Bool) -> DayBadge {
        if let holiday = holiday {
            if holiday.isOffDay {
                return DayBadge(
                    text: "休",
                    foreground: .white,
                    background: .offDayCoral,
                    accessibilityText: "\(holiday.name)假期"
                )
            }
            return DayBadge(
                text: "班",
                foreground: .white,
                background: .makeupSlate,
                accessibilityText: "\(holiday.name)调休上班"
            )
        }
        if isWeekend {
            return DayBadge(
                text: "周末",
                foreground: .offDayCoral,
                background: Color.offDayCoral.opacity(0.12),
                accessibilityText: "周末"
            )
        }
        return DayBadge(
            text: "工作日",
            foreground: .secondary,
            background: Color.primary.opacity(0.06),
            accessibilityText: "工作日"
        )
    }

    /// 顶栏年月跟随正在查看的日期（如 2026年12月 → 2027年1月）
    private var monthTitle: String {
        let comps = calendar.dateComponents([.year, .month], from: displayedDate)
        return "\(comps.year ?? 0)年\(comps.month ?? 1)月"
    }

    /// 首页大字日号配色（v1.3.5）：
    /// 1. 法定放假日（休）→ 假日红 `holidayRed`（浅 #D9483B / 深 #F06B5E）；
    ///    调休补班日（班，即使落在周六 / 周日）→ 补班蓝 `makeupBlue`（浅 #3B6E9C / 深 #73A9DC）；
    /// 2. 不在法定安排内的普通周六 / 周日 → 同样假日红 `holidayRed`（与节假日一致）；
    /// 3. 普通工作日 → 系统主色 `.primary`。
    /// 优先级自上而下：法定安排永远盖过「周末」判断（如周日调休补班显示补班蓝）。
    private var dayNumberColor: Color {
        if let holiday = ChineseCalendarHelper.holidayInfo(for: displayedDate) {
            return holiday.isOffDay ? .holidayRed : .makeupBlue
        }
        return calendar.isDateInWeekend(displayedDate) ? .holidayRed : .primary
    }

    /// 周六 / 周日判断（与 `dayNumberColor` 的周末判定同一口径：随日历 / 地区设置）
    private func isWeekend(_ date: Date) -> Bool {
        calendar.isDateInWeekend(date)
    }

    /// 所有已知假期都已结束时的兜底文案（年份跟随当前生效数据，不写死）
    private var noUpcomingHolidayText: String {
        let lastYear = ChineseCalendarHelper.holidayPeriods.map(\.year).max() ?? 2027
        return "\(lastYear) 年法定假期已全部结束 · \(lastYear + 1) 年安排待公布"
    }

    /// 是否正看着真正的今天
    private var isViewingActualToday: Bool {
        calendar.isDate(displayedDate, inSameDayAs: actualToday)
    }

    /// displayedDate 相对 actualToday 的天数（正 = 未来）
    private var dayDeltaFromToday: Int {
        let from = calendar.startOfDay(for: actualToday)
        let to = calendar.startOfDay(for: displayedDate)
        return calendar.dateComponents([.day], from: from, to: to).day ?? 0
    }

    /// 大字上方的小字：今日 / 昨天 / 明天 / 前天 / 后天；更远则弱化为「N 天前 / N 天后」
    private var eyebrowInfo: (text: String, isMuted: Bool) {
        let delta = dayDeltaFromToday
        switch delta {
        case 0: return ("今日", false)
        case 1: return ("明天", false)
        case 2: return ("后天", false)
        case -1: return ("昨天", false)
        case -2: return ("前天", false)
        default:
            return (delta > 0 ? "\(delta) 天后" : "\(-delta) 天前", true)
        }
    }

    /// 宜忌卡片的读屏前缀：今天沿用「今日」，其他日期用「12月27日」
    private var daySpokenPrefix: String {
        isViewingActualToday ? "今日" : DateFormatText.monthDay.string(from: displayedDate)
    }

    /// 刷新「真正的今天」；若此前正停在旧今天（或已跨过午夜）则自动对齐到新今天
    private func refreshToday(snapIfViewingToday: Bool) {
        let today = calendar.startOfDay(for: Date())
        let wasViewingToday = calendar.isDate(displayedDate, inSameDayAs: actualToday)
        actualToday = today
        if snapIfViewingToday && (wasViewingToday || calendar.isDate(displayedDate, inSameDayAs: today)) {
            displayedDate = today
            pendingDate = nil
        }
    }

    /// 第一个还没结束的法定假期（正在放假则显示正在进行的这个）——以 displayedDate 为基准
    private func nextUpcomingPeriod() -> HolidayPeriod? {
        ChineseCalendarHelper.holidayPeriods.first { period in
            if case .past = period.status(on: displayedDate) { return false }
            return true
        }
    }

    /// 例：「1月1日 – 1月3日（3天）」或单日「6月9日（1天）」
    private func rangeLine(for period: HolidayPeriod) -> String {
        let start = DateFormatText.monthDay.string(from: period.startDate)
        if period.startKey == period.endKey {
            return "\(start)（\(period.dayCount)天）"
        }
        let end = DateFormatText.monthDay.string(from: period.endDate)
        return "\(start) – \(end)（\(period.dayCount)天）"
    }

    private func detailLine(for period: HolidayPeriod, status: HolidayPeriod.Status) -> String {
        switch status {
        case .ongoing:
            if let index = period.dayIndex(on: displayedDate) {
                return "假期第\(index)天 · 共\(period.dayCount)天"
            }
            return "假期中 · 共\(period.dayCount)天"
        case .upcoming, .past:
            if !period.makeupDates.isEmpty {
                let makeup = period.makeupDates
                    .map { DateFormatText.monthDay.string(from: $0) }
                    .joined(separator: "、")
                return "调休上班：\(makeup)"
            }
            let year = calendar.component(.year, from: period.startDate)
            return "\(year)年 · 放假 \(period.dayCount) 天"
        }
    }

    private func accessibilityText(for period: HolidayPeriod, status: HolidayPeriod.Status) -> String {
        let base = "下一个假期 \(period.name)，\(rangeLine(for: period))"
        switch status {
        case .upcoming(let days):
            let countdown = days == 1 ? "明天开始" : "\(days) 天后开始"
            return "\(base)，\(countdown)，轻点查看月历"
        case .ongoing:
            return "\(base)，假期中，轻点查看月历"
        case .past:
            return base
        }
    }
}

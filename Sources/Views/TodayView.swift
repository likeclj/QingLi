import SwiftUI
import Combine

/// 今日首页：打开 App 第一眼就看到上方的一言、超大字号当日日期、农历、
/// 每日宜忌，以及下一个法定假期倒计时。
/// 暖米纸感 + 东方极简，浅色 / 深色自适应；纯只读，不申请任何权限。
struct TodayView: View {
    /// 右上角「月历」快捷入口
    let onOpenMonth: () -> Void
    /// 点按假期倒计时卡片：跳到月历并定位到该假期
    let onJumpToHoliday: (HolidayPeriod) -> Void

    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var holidaySync = HolidaySyncService.shared
    @State private var now: Date = Date()
    @State private var quote: HitokotoQuote?
    @State private var quoteRequestID: Int = 0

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

                    hero(compact: compact)
                        .padding(.horizontal, 20)

                    almanacCard(compact: compact)
                        .padding(.horizontal, 20)
                        .padding(.top, compact ? 8 : 12)

                    nextHolidayCard
                        .padding(.horizontal, 20)
                        .padding(.top, compact ? 10 : 14)
                        .padding(.bottom, compact ? 20 : 28)
                }
                .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .top)
            }
            .background(Color.todayBackground.ignoresSafeArea())
        }
        .onAppear {
            now = Date()
            if quote == nil {
                quote = HitokotoService.nextFallbackQuote()
            }
            loadQuote(rotateFallbackOnFailure: false)
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                // 回到前台时刷新日期与一言：确保始终显示真正的「今天」，且每次都是新的一句
                now = Date()
                loadQuote(rotateFallbackOnFailure: quote?.isFallback == true)
            }
        }
    }

    // MARK: - 顶部：年月 + 月历快捷入口

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            Text(monthTitle)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.secondary)
                .accessibilityLabel("当前月份 \(monthTitle)")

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
            .buttonStyle(.plain)
            .accessibilityLabel("打开月历")
        }
    }

    // MARK: - 上方留白处：一言

    /// 轻点可立即换一句；新句加载时淡入淡出。
    private func quoteBlock(compact: Bool) -> some View {
        let displayed = quote ?? HitokotoService.fallbackQuotes[0]
        return ZStack {
            Button {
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
            .buttonStyle(.plain)
            .id(displayed.signature)
            .transition(.opacity)
            .accessibilityLabel("一言：\(displayed.text)，\(displayed.attribution)")
            .accessibilityHint("轻点换一句")
        }
        .animation(.easeInOut(duration: 0.45), value: displayed.signature)
    }

    // MARK: - 主视觉：超大日号 + 星期徽标 + 农历

    private func hero(compact: Bool) -> some View {
        let comps = calendar.dateComponents([.year, .month, .day, .weekday], from: now)
        let dayNumber = comps.day ?? 1
        let weekday = comps.weekday ?? 1
        let weekdayName = weekdayNames[(weekday - 1 + 7) % 7]
        let isWeekend = weekday == 1 || weekday == 7
        let lunar = ChineseCalendarHelper.lunarDate(for: now)
        let holiday = ChineseCalendarHelper.holidayInfo(for: now)
        let festival = ChineseCalendarHelper.lunarFestival(for: now)
            ?? ChineseCalendarHelper.solarFestival(for: now)
        let badge = badgeInfo(holiday: holiday, isWeekend: isWeekend)
        let holidayTag: String? = (holiday?.isOffDay == true) ? holiday?.name : nil
        let festivalTag: String? = festival ?? holidayTag

        return VStack(spacing: 0) {
            Text("今日")
                .font(.system(size: 13, weight: .bold))
                .tracking(5)
                .foregroundColor(.brandCoral)
                .padding(.leading, 5)

            Text("\(dayNumber)")
                .font(.system(size: compact ? 112 : 134, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .accessibilityLabel("\(dayNumber)日")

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
            }
            .padding(.top, compact ? 8 : 10)
        }
    }

    // MARK: - 每日宜忌卡片（丙午马年 与 下一个假期 之间）

    private func almanacCard(compact: Bool) -> some View {
        let almanac = DailyAlmanacHelper.almanac(for: now)
        return HStack(spacing: 0) {
            almanacColumn(title: "宜", items: almanac.suitable, tint: .almanacSuitable, compact: compact)

            Rectangle()
                .fill(Color.primary.opacity(0.07))
                .frame(width: 1)
                .padding(.vertical, compact ? 2 : 3)

            almanacColumn(title: "忌", items: almanac.avoid, tint: .almanacAvoid, compact: compact)
        }
        .padding(.vertical, compact ? 10 : 12)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.todayCard)
                .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.todayCardBorder, lineWidth: 1)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "今日宜：\(almanac.suitable.joined(separator: "、"))；忌：\(almanac.avoid.joined(separator: "、"))"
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

    // MARK: - 一言加载

    /// 拉取新的一言：成功则淡入新句；失败时按需轮换内置兜底句，界面永不为空。
    private func loadQuote(rotateFallbackOnFailure: Bool) {
        quoteRequestID += 1
        let requestID = quoteRequestID
        let previous = quote
        Task { @MainActor in
            let fetched = await HitokotoService.fetchQuote(excluding: previous?.signature)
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

    // MARK: - 下一个法定假期倒计时卡片

    private var nextHolidayCard: some View {
        Group {
            if let period = nextUpcomingPeriod() {
                let status = period.status(on: now)
                Button {
                    onJumpToHoliday(period)
                } label: {
                    holidayCard(period: period, status: status)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(accessibilityText(for: period, status: status))
            } else {
                Text("2027 年法定假期已全部结束 · 2028 年安排待公布")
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
                        .monospacedDigit()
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
                        .monospacedDigit()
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

    private var monthTitle: String {
        let comps = calendar.dateComponents([.year, .month], from: now)
        return "\(comps.year ?? 0)年\(comps.month ?? 1)月"
    }

    /// 第一个还没结束的法定假期（正在放假则显示正在进行的这个）
    private func nextUpcomingPeriod() -> HolidayPeriod? {
        ChineseCalendarHelper.holidayPeriods.first { period in
            if case .past = period.status(on: now) { return false }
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
            if let index = period.dayIndex(on: now) {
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

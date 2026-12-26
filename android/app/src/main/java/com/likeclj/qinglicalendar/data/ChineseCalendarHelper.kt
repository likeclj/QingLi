package com.likeclj.qinglicalendar.data

import android.icu.util.ChineseCalendar
import android.icu.util.TimeZone
import android.icu.util.ULocale
import com.likeclj.qinglicalendar.model.DayLabel
import com.likeclj.qinglicalendar.model.DayTag
import com.likeclj.qinglicalendar.model.DayTagKind
import com.likeclj.qinglicalendar.model.HolidayInfo
import com.likeclj.qinglicalendar.model.HolidayPeriod
import com.likeclj.qinglicalendar.model.LunarDate
import java.time.DayOfWeek
import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import kotlin.math.abs
import kotlin.math.roundToLong

/**
 * 农历、传统节日、法定节假日 / 调休的全部计算 —— iOS 清历 v1.3.5
 * `ChineseCalendarHelper.swift` 的 1:1 Kotlin 移植。
 *
 * 农历基于 Android 平台自带的 ICU `android.icu.util.ChineseCalendar`（API 24+，自动处理闰月），
 * 与 iOS Foundation 的 `Calendar(identifier: .chinese)` 同源（ICU）。
 */
object ChineseCalendarHelper {

    // MARK: - 基础表

    private val stems = arrayOf("甲", "乙", "丙", "丁", "戊", "己", "庚", "辛", "壬", "癸")
    private val branches = arrayOf("子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥")
    private val zodiacs = arrayOf("鼠", "牛", "虎", "兔", "龙", "蛇", "马", "羊", "猴", "鸡", "狗", "猪")
    private val monthNames = arrayOf("正月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "冬月", "腊月")
    private val dayNames = arrayOf(
        "初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
        "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
        "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十"
    )

    private val lunarCalendar: ThreadLocal<ChineseCalendar> = ThreadLocal.withInitial {
        ChineseCalendar(TimeZone.getDefault(), ULocale.CHINA)
    }

    /** 农历结果的小缓存（同一渲染帧里同一日期会被多处查询） */
    private val lunarCache = HashMap<LocalDate, LunarDate>()

    private data class RawLunar(val cycleYear: Int, val month: Int, val day: Int, val isLeapMonth: Boolean)

    // MARK: - Lunar date

    /** 未经修正的 ICU 农历（与 android.icu.util.ChineseCalendar 输出一致） */
    private fun rawLunar(date: LocalDate): RawLunar {
        val cc = lunarCalendar.get() ?: ChineseCalendar(TimeZone.getDefault(), ULocale.CHINA)
        cc.timeZone = TimeZone.getDefault()
        // 取当地正午，避开时区 / 夏令时跨界把农历日推错
        val noonMillis = date.atTime(12, 0).atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()
        cc.timeInMillis = noonMillis

        val cycle = cc.get(ChineseCalendar.YEAR)            // 1...60
        val month = cc.get(ChineseCalendar.MONTH) + 1        // 1...12
        val day = cc.get(ChineseCalendar.DATE)               // 1...30
        val isLeap = cc.get(ChineseCalendar.IS_LEAP_MONTH) == 1
        return RawLunar(cycleYear = cycle, month = month, day = day, isLeapMonth = isLeap)
    }

    // MARK: - 香港天文台（HKO）农历表修正
    //
    // ICU 的 ChineseCalendar 用天文算法推算朔望（CalendarAstronomer，误差可达数分钟到二十余分钟）。
    // 当“朔”或“中气”落在北京时间午夜前后数分钟内时，ICU 会把一个农历月的初一定早或定晚一天：
    // 1901–2100 共 11 个农历月与香港天文台《公历与农历日期对照表》不一致（另 2057 年那一个月现代天文学反而支持 ICU，不改）。
    // 最典型的是 2027 年春节：官方/HKO 为正月初一 = 2 月 6 日（朔在 2 月 6 日 23:56:47 北京时间），
    // ICU 把朔算到 2 月 7 日 00:03，于是整整一个月都晚一天（除夕变成 2 月 6 日）。
    // Apple 的 ICU 已按 HKO 修正，iOS 清历（Foundation Calendar .chinese）显示 2 月 5 日除夕、2 月 6 日春节；
    // 这里对 Android ICU 的输出做同样修正，保证与 iOS / 官方历书一致。数据来源：
    // 香港天文台转换表 + unicode-org/icu#4070（ICU-23274）对照结果（agereckoner.com/notes/icu-chinese-calendar）。

    /** ICU 晚一天：窗口首日 = 官方初一（ICU 当天是上月最后一天）；窗口其余日 = ICU 农历日 + 1 */
    private val icuLateWindows: List<Pair<LocalDate, LocalDate>> = listOf(
        LocalDate.of(1954, 2, 3) to LocalDate.of(1954, 3, 4),
        LocalDate.of(1955, 2, 22) to LocalDate.of(1955, 3, 23),
        LocalDate.of(1999, 1, 17) to LocalDate.of(1999, 2, 15),
        LocalDate.of(2012, 8, 17) to LocalDate.of(2012, 9, 15),
        LocalDate.of(2027, 2, 6) to LocalDate.of(2027, 3, 7),
        LocalDate.of(2070, 3, 12) to LocalDate.of(2070, 4, 10)
    )

    /** ICU 早一天：窗口首日 = 官方上月最后一天（取 ICU 前一日 + 1）；窗口其余日 = ICU 农历日 - 1 */
    private val icuEarlyWindows: List<Pair<LocalDate, LocalDate>> = listOf(
        LocalDate.of(2018, 11, 7) to LocalDate.of(2018, 12, 6),
        LocalDate.of(2030, 2, 2) to LocalDate.of(2030, 3, 3)
    )

    /** 闰月错位（中气在午夜后数分钟）：ICU 把「闰 m 月 + m+1 月」错成「m+1 月 + 闰 m+1 月」，日期数字不变 */
    private data class LeapSwapWindow(val start: LocalDate, val end: LocalDate, val leapMonth: Int)

    private val leapSwapWindows: List<LeapSwapWindow> = listOf(
        LeapSwapWindow(LocalDate.of(1917, 3, 23), LocalDate.of(1917, 5, 20), 2),
        LeapSwapWindow(LocalDate.of(1922, 6, 25), LocalDate.of(1922, 8, 22), 5),
        LeapSwapWindow(LocalDate.of(1987, 7, 26), LocalDate.of(1987, 9, 22), 6)
    )

    private fun applyHkoCorrections(date: LocalDate, raw: RawLunar): RawLunar {
        for ((start, end) in icuLateWindows) {
            if (!date.isBefore(start) && !date.isAfter(end)) {
                return if (date == start) rawLunar(start.plusDays(1)) else raw.copy(day = raw.day + 1)
            }
        }
        for ((start, end) in icuEarlyWindows) {
            if (!date.isBefore(start) && !date.isAfter(end)) {
                return if (date == start) {
                    val prev = rawLunar(start.minusDays(1))
                    prev.copy(day = prev.day + 1)
                } else {
                    raw.copy(day = raw.day - 1)
                }
            }
        }
        for (window in leapSwapWindows) {
            if (!date.isBefore(window.start) && !date.isAfter(window.end)) {
                val m = window.leapMonth
                return when {
                    !raw.isLeapMonth && raw.month == m + 1 -> raw.copy(month = m, isLeapMonth = true)
                    raw.isLeapMonth && raw.month == m + 1 -> raw.copy(isLeapMonth = false)
                    else -> raw
                }
            }
        }
        return raw
    }

    /**
     * 公历日期 → 农历（ICU `ChineseCalendar` + HKO 修正，自动处理闰月）。
     * ICU 字段口径：YEAR = 六十甲子序号 1…60；MONTH = 0…11（0 = 正月）；DATE = 1…30；IS_LEAP_MONTH = 0/1。
     */
    fun lunarDate(date: LocalDate): LunarDate {
        lunarCache[date]?.let { return it }
        val corrected = applyHkoCorrections(date, rawLunar(date))
        val cycle = corrected.cycleYear
        val month = corrected.month.coerceIn(1, 12)
        val day = corrected.day.coerceIn(1, 30)
        val isLeap = corrected.isLeapMonth

        val stemIndex = ((cycle - 1) % 10 + 10) % 10
        val branchIndex = ((cycle - 1) % 12 + 12) % 12
        val yearName = stems[stemIndex] + branches[branchIndex]
        val zodiacName = zodiacs[branchIndex]
        val monthName = (if (isLeap) "闰" else "") + monthNames[month - 1]

        val result = LunarDate(
            cycleYear = cycle,
            month = month,
            day = day,
            isLeapMonth = isLeap,
            yearName = yearName,
            zodiacName = zodiacName,
            monthName = monthName,
            dayName = dayNames[day - 1]
        )
        if (lunarCache.size > 4096) lunarCache.clear()
        lunarCache[date] = result
        return result
    }

    // MARK: - Festivals

    /** 农历传统节日：月 * 100 + 日 */
    private val lunarFestivalTable: Map<Int, String> = mapOf(
        101 to "春节",
        115 to "元宵",
        505 to "端午",
        707 to "七夕",
        715 to "中元",
        815 to "中秋",
        909 to "重阳",
        1208 to "腊八"
    )

    /** 农历传统节日（含除夕；闰月不计） */
    fun lunarFestival(date: LocalDate): String? {
        val lunar = lunarDate(date)
        if (lunar.isLeapMonth) return null
        lunarFestivalTable[lunar.month * 100 + lunar.day]?.let { return it }
        // 除夕：腊月里，次日为正月初一的那一天（腊月可能是廿九或三十）
        if (lunar.month == 12) {
            val next = lunarDate(date.plusDays(1))
            if (next.month == 1 && next.day == 1 && !next.isLeapMonth) {
                return "除夕"
            }
        }
        return null
    }

    /** 固定公历节日 */
    fun solarFestival(date: LocalDate): String? = when (date.monthValue to date.dayOfMonth) {
        1 to 1 -> "元旦"
        5 to 1 -> "劳动节"
        10 to 1 -> "国庆节"
        else -> null
    }

    // MARK: - 法定节假日 / 调休（内置基线 + 云端热更新覆盖）
    //
    // 内置基线：2027 年法定节假日安排（国办发明电〔2026〕10 号，2026-11-05 发布）：
    //   元旦        1月1日–3日，共3天
    //   春节        2月5日（除夕）–13日，共9天；1月31日、2月14日调休上班
    //   清明        4月3日–5日，共3天
    //   劳动节      5月1日–5日，共5天；5月8日调休上班
    //   端午        6月9日，共1天
    //   中秋        9月15日，共1天
    //   国庆        10月1日–7日，共7天；9月26日、10月9日调休上班
    //
    // 运行后由 HolidaySyncService 从开源 holiday-cn 自动同步各年数据，
    // 同步到的年份整年覆盖内置基线；未同步到的年份继续用内置数据。

    val builtInPeriods: List<HolidayPeriod> = listOf(
        HolidayPeriod(name = "元旦", startKey = "2027-01-01", endKey = "2027-01-03", makeupKeys = emptyList()),
        HolidayPeriod(name = "春节", startKey = "2027-02-05", endKey = "2027-02-13", makeupKeys = listOf("2027-01-31", "2027-02-14")),
        HolidayPeriod(name = "清明", startKey = "2027-04-03", endKey = "2027-04-05", makeupKeys = emptyList()),
        HolidayPeriod(name = "劳动节", startKey = "2027-05-01", endKey = "2027-05-05", makeupKeys = listOf("2027-05-08")),
        HolidayPeriod(name = "端午", startKey = "2027-06-09", endKey = "2027-06-09", makeupKeys = emptyList()),
        HolidayPeriod(name = "中秋", startKey = "2027-09-15", endKey = "2027-09-15", makeupKeys = emptyList()),
        HolidayPeriod(name = "国庆", startKey = "2027-10-01", endKey = "2027-10-07", makeupKeys = listOf("2027-09-26", "2027-10-09"))
    )

    /** 云端同步到的各年数据（整年覆盖内置基线），只在主线程写入 */
    private var syncedPeriodsByYear: MutableMap<Int, List<HolidayPeriod>> = HashMap()

    /** 云端同步到的逐日索引（"yyyy-MM-dd" → HolidayInfo） */
    private var syncedLookup: MutableMap<String, HolidayInfo> = HashMap()

    /** 当前生效的全部法定假期（内置基线 + 云端同步年份覆盖），按放假首日排序 */
    val holidayPeriods: List<HolidayPeriod>
        get() {
            val overriddenYears = syncedPeriodsByYear.keys
            val result = ArrayList<HolidayPeriod>()
            result.addAll(builtInPeriods.filter { it.year !in overriddenYears })
            for (year in syncedPeriodsByYear.keys.sorted()) {
                syncedPeriodsByYear[year]?.let { result.addAll(it) }
            }
            return result.sortedBy { it.startKey }
        }

    /** 当前生效数据覆盖的年份（升序），如 [2026, 2027] */
    val holidayYears: List<Int>
        get() = holidayPeriods.map { it.year }.distinct().sorted()

    /** 写入云端同步到的某年数据：该年份整年覆盖内置基线 */
    fun applySyncedPeriods(periods: List<HolidayPeriod>, year: Int) {
        if (periods.isEmpty()) return
        val lookup = HashMap<String, HolidayInfo>()
        for (period in periods) {
            var cursor = parseKey(period.startKey) ?: continue
            val end = parseKey(period.endKey) ?: continue
            while (!cursor.isAfter(end)) {
                lookup[dateKey(cursor)] = HolidayInfo(name = period.name, isOffDay = true)
                cursor = cursor.plusDays(1)
            }
            for (makeupKey in period.makeupKeys) {
                lookup[makeupKey] = HolidayInfo(name = period.name, isOffDay = false)
            }
        }
        if (lookup.isEmpty()) return
        // 先清掉该年份上一次同步留下的旧索引，避免修订前的日期残留
        val yearPrefix = String.format(Locale.US, "%04d-", year)
        syncedLookup = syncedLookup.filterKeys { !it.startsWith(yearPrefix) }.toMutableMap()
        syncedLookup.putAll(lookup)
        syncedPeriodsByYear[year] = periods
    }

    private val builtInLookup: Map<String, HolidayInfo> by lazy {
        val map = HashMap<String, HolidayInfo>()
        for (period in builtInPeriods) {
            var cursor = parseKey(period.startKey) ?: continue
            val end = parseKey(period.endKey) ?: continue
            while (!cursor.isAfter(end)) {
                map[dateKey(cursor)] = HolidayInfo(name = period.name, isOffDay = true)
                cursor = cursor.plusDays(1)
            }
            for (makeupKey in period.makeupKeys) {
                map[makeupKey] = HolidayInfo(name = period.name, isOffDay = false)
            }
        }
        map
    }

    fun holidayInfo(date: LocalDate): HolidayInfo? {
        val key = dateKey(date)
        val year = date.year
        if (syncedPeriodsByYear.containsKey(year)) {
            // 该年份已被云端数据整年覆盖，避免旧内置数据残留
            return syncedLookup[key]
        }
        return builtInLookup[key]
    }

    /** 当天假期 / 调休的说明文字（选中日详情卡片用） */
    fun holidayDetail(date: LocalDate): String? {
        val info = holidayInfo(date) ?: return null
        if (info.isOffDay) {
            val key = dateKey(date)
            val period = holidayPeriods.firstOrNull {
                it.name == info.name && key >= it.startKey && key <= it.endKey
            }
            val index = period?.dayIndex(date)
            if (period != null && index != null) {
                return "${info.name}假期 第${index}天 · 共${period.dayCount}天"
            }
            return "${info.name}假期"
        }
        return "${info.name}调休上班"
    }

    // MARK: - Day label（日历格子下方的文字）

    /**
     * 优先级：农历节日 > 放假日名 > 公历节日 > 初一显示月名 > 农历日
     * （调休上班日照常显示农历日，只用「班」徽标提示）
     */
    fun dayLabel(date: LocalDate): DayLabel {
        lunarFestival(date)?.let { return DayLabel(text = it, isFestival = true) }
        holidayInfo(date)?.let { info ->
            if (info.isOffDay) return DayLabel(text = info.name, isFestival = true)
        }
        solarFestival(date)?.let { return DayLabel(text = it, isFestival = true) }
        val lunar = lunarDate(date)
        if (lunar.day == 1) {
            return DayLabel(text = lunar.monthName, isFestival = false)
        }
        return DayLabel(text = lunar.dayName, isFestival = false)
    }

    // MARK: - 二十四节气（低精度天文公式，按日期精确到天）

    private data class SolarTermDefinition(
        val name: String,
        /** 太阳视黄经（度）：春分 0°、夏至 90°、秋分 180°、冬至 270° */
        val longitude: Double,
        /** 大致所在公历月 / 日（牛顿迭代的初始猜测） */
        val month: Int,
        val approxDay: Int
    )

    private val solarTermDefinitions = arrayOf(
        SolarTermDefinition("小寒", 285.0, 1, 6),
        SolarTermDefinition("大寒", 300.0, 1, 20),
        SolarTermDefinition("立春", 315.0, 2, 5),
        SolarTermDefinition("雨水", 330.0, 2, 19),
        SolarTermDefinition("惊蛰", 345.0, 3, 6),
        SolarTermDefinition("春分", 0.0, 3, 21),
        SolarTermDefinition("清明", 15.0, 4, 5),
        SolarTermDefinition("谷雨", 30.0, 4, 20),
        SolarTermDefinition("立夏", 45.0, 5, 6),
        SolarTermDefinition("小满", 60.0, 5, 21),
        SolarTermDefinition("芒种", 75.0, 6, 6),
        SolarTermDefinition("夏至", 90.0, 6, 21),
        SolarTermDefinition("小暑", 105.0, 7, 7),
        SolarTermDefinition("大暑", 120.0, 7, 23),
        SolarTermDefinition("立秋", 135.0, 8, 8),
        SolarTermDefinition("处暑", 150.0, 8, 23),
        SolarTermDefinition("白露", 165.0, 9, 8),
        SolarTermDefinition("秋分", 180.0, 9, 23),
        SolarTermDefinition("寒露", 195.0, 10, 8),
        SolarTermDefinition("霜降", 210.0, 10, 23),
        SolarTermDefinition("立冬", 225.0, 11, 7),
        SolarTermDefinition("小雪", 240.0, 11, 22),
        SolarTermDefinition("大雪", 255.0, 12, 7),
        SolarTermDefinition("冬至", 270.0, 12, 22)
    )

    /** 太阳视黄经（度），Meeus 低精度公式，误差约 0.01°（对应节气时刻约 ±15 分钟） */
    private fun apparentSolarLongitude(jd: Double): Double {
        val t = (jd - 2451545.0) / 36525.0
        val meanLongitude = 280.46646 + 36000.76983 * t + 0.0003032 * t * t
        val meanAnomaly = 357.52911 + 35999.05029 * t - 0.0001537 * t * t
        val m = meanAnomaly * Math.PI / 180.0
        val equationOfCenter = (1.914602 - 0.004817 * t - 0.000014 * t * t) * kotlin.math.sin(m) +
            (0.019993 - 0.000101 * t) * kotlin.math.sin(2 * m) +
            0.000289 * kotlin.math.sin(3 * m)
        val trueLongitude = meanLongitude + equationOfCenter
        val omega = (125.04 - 1934.136 * t) * Math.PI / 180.0
        val apparent = trueLongitude - 0.00569 - 0.00478 * kotlin.math.sin(omega)
        val normalized = apparent % 360.0
        return if (normalized < 0) normalized + 360.0 else normalized
    }

    /** 牛顿迭代求太阳视黄经等于 target 的儒略日（一年内该黄经只出现一次） */
    private fun solarTermJulianDay(term: SolarTermDefinition, year: Int): Double? {
        val guess = try {
            LocalDateTime.of(year, term.month, term.approxDay, 12, 0)
                .atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()
        } catch (e: Exception) {
            return null
        }
        var jd = guess / 86400000.0 + 2440587.5
        repeat(10) {
            val lambda = apparentSolarLongitude(jd)
            var diff = term.longitude - lambda
            if (diff > 180) diff -= 360.0
            if (diff < -180) diff += 360.0
            if (abs(diff) < 0.0001) return jd
            // 太阳平均每天走约 0.9856°
            jd += diff / 0.98564736
        }
        return jd
    }

    /** 每年 24 节气的 "月-日" → 名称缓存 */
    private val solarTermYearCache = ConcurrentHashMap<Int, Map<String, String>>()

    /** 某天的二十四节气名称（如「大雪」「冬至」），不是节气日返回 null */
    fun solarTermName(date: LocalDate): String? {
        val year = date.year
        val map = solarTermYearCache[year] ?: run {
            val computed = HashMap<String, String>()
            for (term in solarTermDefinitions) {
                val jd = solarTermJulianDay(term, year) ?: continue
                val millis = ((jd - 2440587.5) * 86400000.0).roundToLong()
                val local = Instant.ofEpochMilli(millis).atZone(ZoneId.systemDefault())
                computed["${local.monthValue}-${local.dayOfMonth}"] = term.name
            }
            solarTermYearCache[year] = computed
            computed
        }
        return map["${date.monthValue}-${date.dayOfMonth}"]
    }

    // MARK: - 常见公历节日（含母亲节 / 父亲节）

    /** 常见公历节日名称 */
    fun commonFestival(date: LocalDate): String? {
        val month = date.monthValue
        val day = date.dayOfMonth
        when (month to day) {
            1 to 1 -> return "元旦"
            2 to 14 -> return "情人节"
            3 to 8 -> return "妇女节"
            3 to 12 -> return "植树节"
            4 to 1 -> return "愚人节"
            5 to 1 -> return "劳动节"
            5 to 4 -> return "青年节"
            6 to 1 -> return "儿童节"
            9 to 10 -> return "教师节"
            10 to 1 -> return "国庆节"
            10 to 31 -> return "万圣夜"
            12 to 24 -> return "平安夜"
            12 to 25 -> return "圣诞节"
            else -> Unit
        }
        // 母亲节：5 月第二个星期日（8–14 日）；父亲节：6 月第三个星期日（15–21 日）
        if (month == 5 && date.dayOfWeek == DayOfWeek.SUNDAY && day in 8..14) return "母亲节"
        if (month == 6 && date.dayOfWeek == DayOfWeek.SUNDAY && day in 15..21) return "父亲节"
        return null
    }

    /** 传统 / 常见节日（标签用名：元宵→元宵节、重阳→重阳节），当天没有则 nil */
    fun festivalTagName(date: LocalDate): String? {
        lunarFestival(date)?.let { lunar ->
            return when (lunar) {
                "元宵" -> "元宵节"
                "重阳" -> "重阳节"
                else -> lunar
            }
        }
        return commonFestival(date)
    }

    // MARK: - 月历格子标签（法定假期 / 调休 → 节气 → 节日，去重、限数）

    /** 假期全名 → 格子里的简称（元旦 / 春节 / 清明 / 劳动 / 端午 / 中秋 / 国庆） */
    fun shortHolidayName(name: String): String = when (name) {
        "劳动节" -> "劳动"
        "清明节" -> "清明"
        "端午节" -> "端午"
        "中秋节" -> "中秋"
        "国庆节" -> "国庆"
        else -> name
    }

    /** 是不是这个假期第一个放假日（首日显示节日简称，其余放假日显示「休」） */
    fun isFirstOffDay(holiday: HolidayInfo, date: LocalDate): Boolean {
        val previous = holidayInfo(date.minusDays(1))
        return !(previous?.isOffDay == true && previous.name == holiday.name)
    }

    /**
     * 某天日期格下方要显示的标签：法定放假 / 调休 → 二十四节气 → 传统与常见节日；
     * 与假期同名的标签只留假期那一枚（如「劳动」不再重复「劳动节」、「休」不再配「清明」节气），
     * 最多 [maxCount] 枚。
     */
    fun dayTags(date: LocalDate, maxCount: Int = 3): List<DayTag> {
        val tags = ArrayList<DayTag>()
        val seen = HashSet<String>()
        val holidayNames = HashSet<String>()
        fun append(text: String, kind: DayTagKind) {
            val key = shortHolidayName(text)
            if (text.isEmpty() || key in holidayNames || key in seen || tags.size >= maxCount) return
            seen.add(key)
            tags.add(DayTag(text = text, kind = kind))
        }
        holidayInfo(date)?.let { holiday ->
            if (holiday.isOffDay) {
                append(if (isFirstOffDay(holiday, date)) shortHolidayName(holiday.name) else "休", DayTagKind.HolidayOff)
            } else {
                append("班", DayTagKind.Makeup)
            }
            holidayNames.add(shortHolidayName(holiday.name))
        }
        solarTermName(date)?.let { append(it, DayTagKind.SolarTerm) }
        festivalTagName(date)?.let { append(it, DayTagKind.Festival) }
        return tags
    }

    // MARK: - Date key helpers（"yyyy-MM-dd"，按本地时区）

    private val keyFormatter: DateTimeFormatter = DateTimeFormatter.ofPattern("yyyy-MM-dd", Locale.US)

    fun dateKey(date: LocalDate): String = date.format(keyFormatter)

    fun key(year: Int, month: Int, day: Int): String = String.format(Locale.US, "%04d-%02d-%02d", year, month, day)

    /**
     * 严格解析 "yyyy-MM-dd"：拒绝 "2027-02-30"、"2027-13-01" 这类非法日期
     * （`LocalDate.of` 对越界月 / 日直接抛 `DateTimeException`，不会像宽松日历那样自动进位）。
     */
    fun parseKey(key: String): LocalDate? {
        val parts = key.split("-")
        if (parts.size != 3) return null
        if (parts[0].length != 4 || parts[1].length != 2 || parts[2].length != 2) return null
        val year = parts[0].toIntOrNull() ?: return null
        val month = parts[1].toIntOrNull() ?: return null
        val day = parts[2].toIntOrNull() ?: return null
        return try {
            LocalDate.of(year, month, day)
        } catch (e: Exception) {
            null
        }
    }
}

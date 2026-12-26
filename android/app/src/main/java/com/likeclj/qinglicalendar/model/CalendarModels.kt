package com.likeclj.qinglicalendar.model

import com.likeclj.qinglicalendar.data.ChineseCalendarHelper
import java.time.LocalDate
import java.time.temporal.ChronoUnit

/** 农历信息（与 iOS 清历 `LunarDate` 一一对应） */
data class LunarDate(
    /** 六十甲子序号 1...60 */
    val cycleYear: Int,
    /** 农历月 1...12 */
    val month: Int,
    /** 农历日 1...30 */
    val day: Int,
    /** 是否闰月 */
    val isLeapMonth: Boolean,
    /** 干支年名，如「丙午」 */
    val yearName: String,
    /** 生肖，如「马」 */
    val zodiacName: String,
    /** 月名，如「冬月」「闰六月」 */
    val monthName: String,
    /** 日名，如「十八」 */
    val dayName: String
) {
    /** 例：「农历丙午年冬月十八」 */
    val fullString: String get() = "农历${yearName}年${monthName}${dayName}"
}

/** 日历格子 / 详情里显示的小标签 */
data class DayLabel(
    val text: String,
    /** 是否节日 / 假期（用强调色显示） */
    val isFestival: Boolean
)

/** 月历日期格下方纯文字胶囊的类别（决定配色） */
enum class DayTagKind {
    /** 法定放假日（珊瑚红） */
    HolidayOff,

    /** 调休上班日（石板蓝） */
    Makeup,

    /** 二十四节气（玫瑰粉） */
    SolarTerm,

    /** 传统 / 常见节日（淡紫） */
    Festival
}

/** 月历日期格下方的一枚纯文字标签 */
data class DayTag(
    val text: String,
    val kind: DayTagKind
)

/** 某一天的法定节假日 / 调休信息 */
data class HolidayInfo(
    /** 假期名称，如「春节」「国庆」 */
    val name: String,
    /** true = 放假（休）；false = 调休上班（班） */
    val isOffDay: Boolean
) {
    /** 日历格子里的小徽标文字 */
    val badgeText: String get() = if (isOffDay) "休" else "班"
}

/**
 * 一个法定假期：连续的放假日期 + 对应的调休上班日。
 * 与 iOS 版 `HolidayPeriod` 一致，日期以 "yyyy-MM-dd" 键保存。
 */
data class HolidayPeriod(
    /** 假期名称，如「春节」 */
    val name: String,
    /** 放假首日，如 "2027-02-05" */
    val startKey: String,
    /** 放假日末日，如 "2027-02-13" */
    val endKey: String,
    /** 调休上班日列表，如 ["2027-01-31", "2027-02-14"] */
    val makeupKeys: List<String>
) {
    val id: String get() = "$name-$startKey"

    /** 放假首日所在公历年，如 2027 */
    val year: Int get() = startKey.take(4).toIntOrNull() ?: 0

    val startDate: LocalDate get() = ChineseCalendarHelper.parseKey(startKey) ?: LocalDate.now()
    val endDate: LocalDate get() = ChineseCalendarHelper.parseKey(endKey) ?: startDate
    val makeupDates: List<LocalDate> get() = makeupKeys.mapNotNull { ChineseCalendarHelper.parseKey(it) }

    /** 放假总天数（首尾都算） */
    val dayCount: Int
        get() {
            val diff = ChronoUnit.DAYS.between(startDate, endDate).toInt()
            return maxOf(diff + 1, 1)
        }

    sealed interface Status {
        /** 还没到，days 为距离放假首日的天数（≥ 1） */
        data class Upcoming(val days: Int) : Status

        /** 正在放假 */
        data object Ongoing : Status

        /** 已经结束 */
        data object Past : Status
    }

    fun status(on: LocalDate): Status {
        val start = startDate
        val end = endDate
        return when {
            on < start -> {
                val days = ChronoUnit.DAYS.between(on, start).toInt()
                Status.Upcoming(maxOf(days, 1))
            }
            on <= end -> Status.Ongoing
            else -> Status.Past
        }
    }

    /** 若这一天在该假期内，返回是假期第几天（从 1 开始） */
    fun dayIndex(on: LocalDate): Int? {
        val start = startDate
        val end = endDate
        if (on < start || on > end) return null
        return ChronoUnit.DAYS.between(start, on).toInt() + 1
    }
}

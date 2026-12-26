package com.likeclj.qinglicalendar.data

import com.likeclj.qinglicalendar.model.HolidayPeriod
import org.json.JSONObject
import java.time.temporal.ChronoUnit
import kotlin.math.abs

/**
 * holiday-cn JSON 解析器（与 iOS `HolidaySyncService.parse / makePeriods` 1:1 对应，纯函数、无 Android 依赖）。
 *
 * 输入形如：
 * ```json
 * {"year": 2027, "days": [{"name": "春节", "date": "2027-02-05", "isOffDay": true}, ...]}
 * ```
 * - 过滤脏条目：空假期名、或非法日期（如 "2027-02-30"，由 `parseKey` 严格回读校验拒绝）；
 * - 把逐日数据整理成 `HolidayPeriod`：同名连续放假日合成一段，调休上班日归到最近的假期段。
 */
object HolidayFeedParser {

    data class FeedDay(val name: String, val date: String, val isOffDay: Boolean)

    data class ParsedFeed(val year: Int, val periods: List<HolidayPeriod>)

    /** 返回 (year, HolidayPeriod 列表)；格式不符或为空返回 null */
    fun parse(text: String): ParsedFeed? {
        val root = try {
            JSONObject(text)
        } catch (e: Exception) {
            return null
        }
        val daysArray = root.optJSONArray("days") ?: return null
        // 过滤脏条目：空假期名、或非法日期（如 "2027-02-30"），不让它们变成错误假期
        val validDays = ArrayList<FeedDay>()
        for (i in 0 until daysArray.length()) {
            val obj = daysArray.optJSONObject(i) ?: continue
            val name = displayName(obj.optString("name", ""))
            val date = obj.optString("date", "").trim()
            if (name.isEmpty()) continue
            if (ChineseCalendarHelper.parseKey(date) == null) continue
            val isOffDay = obj.optBoolean("isOffDay", false)
            validDays.add(FeedDay(name = name, date = date, isOffDay = isOffDay))
        }
        val periods = makePeriods(validDays)
        if (periods.isEmpty()) return null
        val feedYear = if (root.has("year") && !root.isNull("year")) root.optInt("year", 0) else 0
        val year = if (feedYear > 0) feedYear else (periods.first().startKey.take(4).toIntOrNull() ?: 0)
        if (year <= 0) return null
        return ParsedFeed(year = year, periods = periods)
    }

    /** 把逐日数据整理成 HolidayPeriod：同名连续放假日合成一段，调休上班日归到最近的假期段 */
    fun makePeriods(days: List<FeedDay>): List<HolidayPeriod> {
        val offByName = LinkedHashMap<String, MutableList<String>>()
        val workByName = LinkedHashMap<String, MutableList<String>>()
        for (day in days) {
            if (day.isOffDay) {
                offByName.getOrPut(day.name) { ArrayList() }.add(day.date)
            } else {
                workByName.getOrPut(day.name) { ArrayList() }.add(day.date)
            }
        }

        val result = ArrayList<HolidayPeriod>()
        for ((name, rawOff) in offByName) {
            val offDays = rawOff.distinct().sorted()
            val workDays = (workByName[name] ?: emptyList()).distinct().sorted()
            val runs = contiguousRuns(offDays)
            for ((runIndex, run) in runs.withIndex()) {
                val start = run.firstOrNull() ?: continue
                val end = run.lastOrNull() ?: continue
                val makeup = if (runs.size == 1) {
                    workDays
                } else {
                    workDays.filter { nearestRunIndex(it, runs) == runIndex }
                }
                result.add(HolidayPeriod(name = name, startKey = start, endKey = end, makeupKeys = makeup))
            }
        }
        return result.sortedBy { it.startKey }
    }

    /** 把 holiday-cn 里的名字统一成界面惯用简称（清明 / 端午 / 中秋 / 国庆） */
    fun displayName(rawName: String): String {
        val trimmed = rawName.trim()
        return when (trimmed) {
            "清明节" -> "清明"
            "端午节" -> "端午"
            "中秋节" -> "中秋"
            "国庆节" -> "国庆"
            else -> trimmed
        }
    }

    private fun contiguousRuns(keys: List<String>): List<List<String>> {
        val runs = ArrayList<List<String>>()
        var current = ArrayList<String>()
        for (key in keys) {
            val last = current.lastOrNull()
            if (last != null && !areAdjacent(last, key)) {
                runs.add(current)
                current = ArrayList()
            }
            current.add(key)
        }
        if (current.isNotEmpty()) runs.add(current)
        return runs
    }

    private fun areAdjacent(first: String, second: String): Boolean {
        val a = ChineseCalendarHelper.parseKey(first) ?: return false
        val b = ChineseCalendarHelper.parseKey(second) ?: return false
        return ChronoUnit.DAYS.between(a, b) == 1L
    }

    private fun nearestRunIndex(key: String, runs: List<List<String>>): Int? {
        val date = ChineseCalendarHelper.parseKey(key) ?: return null
        var bestIndex: Int? = null
        var bestDistance = Int.MAX_VALUE
        for ((index, run) in runs.withIndex()) {
            val start = run.firstOrNull()?.let { ChineseCalendarHelper.parseKey(it) } ?: continue
            val end = run.lastOrNull()?.let { ChineseCalendarHelper.parseKey(it) } ?: continue
            if (date >= start && date <= end) return index
            val dStart = abs(ChronoUnit.DAYS.between(date, start).toInt())
            val dEnd = abs(ChronoUnit.DAYS.between(date, end).toInt())
            val distance = minOf(dStart, dEnd)
            if (distance < bestDistance) {
                bestDistance = distance
                bestIndex = index
            }
        }
        return bestIndex
    }
}

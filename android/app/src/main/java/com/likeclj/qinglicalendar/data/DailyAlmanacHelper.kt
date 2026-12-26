package com.likeclj.qinglicalendar.data

import java.time.LocalDate

/** 某一天的「宜 / 忌」 */
data class DailyAlmanac(
    /** 今日宜（3 项） */
    val suitable: List<String>,
    /** 今日忌（3 项） */
    val avoid: List<String>
)

/**
 * 纯本地、确定性的每日宜忌生成器 —— iOS `DailyAlmanacHelper.swift` 的 1:1 移植。
 *
 * 以公历年月日（year * 10000 + month * 100 + day）为随机种子：
 * - 同一天无论何时打开，得到的宜 / 忌完全一致（与 iOS 版同一天完全相同）；
 * - 「宜」与「忌」取自两个互不相交的词池，同一天绝不会出现重复或互相矛盾的条目；
 * - 不联网、不依赖任何系统权限。
 */
object DailyAlmanacHelper {

    /** 每天展示的条数（宜 3 条、忌 3 条） */
    const val dailyCount = 3

    /** 宜池：适合做的日常小事与传统历书里的吉事（与 iOS 版逐条一致） */
    val suitablePool: List<String> = listOf(
        "出行", "会友", "读书", "整理", "纳财", "理发", "健身", "早睡",
        "烹饪", "散步", "拍照", "购置", "签约", "修缮", "静心", "喝茶",
        "复盘", "搬迁", "祈福", "疗愈", "早起", "观星", "赏花", "扫除",
        "写作", "冥想", "种花", "归家", "赠礼", "储蓄", "沐浴", "晒被",
        "煮茶", "听雨", "临帖", "赴约", "洗衣", "独处", "听歌", "记账",
        "练字", "谈心", "远足", "买菜", "手作", "静坐", "浇花", "开窗"
    )

    /** 忌池：传统历书里的凶事与日常里该避开的小毛病（与 iOS 版逐条一致） */
    val avoidPool: List<String> = listOf(
        "熬夜", "争执", "冲动消费", "久坐", "暴饮暴食", "借贷", "远行", "拖延",
        "熬心", "动土", "裁衣", "冒进", "敷衍", "酗酒", "赖床", "多疑",
        "翻旧账", "说谎", "赌气", "内耗", "贪凉", "暴怒", "犹豫", "轻信",
        "失信", "晚归", "久视", "沉迷", "抱怨", "催促", "挥霍", "攀比",
        "独断", "夜宵", "冷饮", "浮躁", "空想", "逞强", "迁怒", "推责",
        "爽约", "苛责"
    )

    /** 按日期取当天的宜忌（使用本地日历的年月日） */
    fun almanac(forDate: LocalDate): DailyAlmanac =
        almanac(forDate.year, forDate.monthValue, forDate.dayOfMonth)

    /** 由年月日直接计算（便于单元验证） */
    fun almanac(year: Int, month: Int, day: Int): DailyAlmanac = almanac(seed(year, month, day))

    /** 日期种子：year * 10000 + month * 100 + day */
    fun seed(year: Int, month: Int, day: Int): Int = year * 10000 + month * 100 + day

    /** 由种子确定性地生成当天的宜 / 忌 */
    fun almanac(seed: Int): DailyAlmanac {
        val generator = SplitMix64(seed.toLong())
        val suitable = pick(dailyCount, suitablePool, generator)
        val avoid = pick(dailyCount, avoidPool, generator)
        return DailyAlmanac(suitable = suitable, avoid = avoid)
    }

    /** 用带种子的 Fisher–Yates 洗牌从词池中取 count 个不重复条目 */
    private fun pick(count: Int, pool: List<String>, generator: SplitMix64): List<String> {
        if (pool.isEmpty()) return emptyList()
        val indices = MutableList(pool.size) { it }
        var i = indices.size - 1
        while (i > 0) {
            val j = java.lang.Long.remainderUnsigned(generator.next(), (i + 1).toLong()).toInt()
            val tmp = indices[i]
            indices[i] = indices[j]
            indices[j] = tmp
            i -= 1
        }
        return indices.take(minOf(count, indices.size)).map { pool[it] }
    }
}

/** SplitMix64：轻量、确定性的带种子伪随机数发生器（与 iOS 版逐位一致） */
private class SplitMix64(seed: Long) {
    private var state: Long = seed

    fun next(): Long {
        state += GOLDEN_GAMMA
        var z = state
        z = (z xor (z ushr 30)) * MIX_1
        z = (z xor (z ushr 27)) * MIX_2
        return z xor (z ushr 31)
    }

    companion object {
        private val GOLDEN_GAMMA: Long = 0x9E3779B97F4A7C15uL.toLong()
        private val MIX_1: Long = 0xBF58476D1CE4E5B9uL.toLong()
        private val MIX_2: Long = 0x94D049BB133111EBuL.toLong()
    }
}

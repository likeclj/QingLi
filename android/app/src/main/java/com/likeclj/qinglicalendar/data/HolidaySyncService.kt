package com.likeclj.qinglicalendar.data

import android.content.Context
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.time.LocalDate
import java.util.Locale

/**
 * 法定节假日云端热更新服务 —— iOS `HolidaySyncService.swift` 的 Kotlin 移植。
 *
 * 数据源：开源项目 holiday-cn（依据国务院办公厅公告整理）
 * - 主源：https://fastly.jsdelivr.net/gh/NateScarlet/holiday-cn@master/{year}.json
 * - 备源：https://raw.githubusercontent.com/NateScarlet/holiday-cn/master/{year}.json
 *
 * 每次成功后把原始 JSON 缓存在 `filesDir/holiday_cache/holidays_cache_{year}.json`，
 * 并按年份整年覆盖内置基线；离线时照常使用缓存。
 * 启动 / 回到前台时静默检查（每年最多 24 小时一次），不阻塞界面、不弹任何提示。
 */
class HolidaySyncService(context: Context) {

    private val appContext = context.applicationContext
    private val prefs = appContext.getSharedPreferences("qingli.holidays", Context.MODE_PRIVATE)

    /** 主线程即时调度：解析 / 应用都在主线程，网络在 IO 线程 */
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    private val _dataVersion = MutableStateFlow(0)

    /** 生效的节假日数据每变化一次就自增，驱动界面刷新 */
    val dataVersion: StateFlow<Int> = _dataVersion.asStateFlow()

    private val _coveredYears = MutableStateFlow(ChineseCalendarHelper.holidayYears)

    /** 当前本地数据已覆盖的年份（升序），如 [2026, 2027] */
    val coveredYears: StateFlow<List<Int>> = _coveredYears.asStateFlow()

    private val inFlightYears = HashSet<Int>()
    private var didLoadCache = false

    // MARK: - 对外入口

    /**
     * App 启动 / 回到前台时调用（主线程）：
     * 先读本地缓存（立即可用），再按 24 小时节流静默拉取当年与次年数据。
     */
    fun refreshIfNeeded() {
        loadCacheIfNeeded()

        val now = System.currentTimeMillis()
        val currentYear = LocalDate.now().year
        // 当年 + 次年（10–12 月公告陆续发布；无论何时都每天静默看一眼，404 也不打扰）
        for (year in intArrayOf(currentYear, currentYear + 1)) {
            if (shouldAttempt(year, now)) fetch(year)
        }
    }

    private fun shouldAttempt(year: Int, now: Long): Boolean {
        if (year in inFlightYears) return false
        val last = prefs.getLong(attemptKey(year), 0L)
        if (last <= 0L) return true
        return now - last >= THROTTLE_MS
    }

    // MARK: - 本地缓存

    private val cacheDir: File
        get() = File(appContext.filesDir, "holiday_cache").apply {
            if (!exists()) runCatching { mkdirs() }
        }

    private fun cacheFile(year: Int): File = File(cacheDir, "holidays_cache_$year.json")

    /** 只加载一次：读取 filesDir/holiday_cache/holidays_cache_{year}.json 并应用 */
    private fun loadCacheIfNeeded() {
        if (didLoadCache) return
        didLoadCache = true
        val files = runCatching { cacheDir.listFiles() }.getOrNull() ?: return
        var applied = false
        for (file in files) {
            val name = file.name
            if (!name.startsWith("holidays_cache_") || !name.endsWith(".json")) continue
            val text = runCatching { file.readText(Charsets.UTF_8) }.getOrNull() ?: continue
            val parsed = HolidayFeedParser.parse(text) ?: continue
            ChineseCalendarHelper.applySyncedPeriods(parsed.periods, parsed.year)
            applied = true
        }
        if (applied) publishChange()
    }

    private fun writeCache(text: String, year: Int) {
        runCatching { cacheFile(year).writeText(text, Charsets.UTF_8) }
    }

    // MARK: - 网络拉取

    private fun fetch(year: Int) {
        inFlightYears.add(year)
        prefs.edit().putLong(attemptKey(year), System.currentTimeMillis()).apply()
        scope.launch { request(year, usingFallback = false) }
    }

    private suspend fun request(year: Int, usingFallback: Boolean) {
        val template = if (usingFallback) FALLBACK_TEMPLATE else PRIMARY_TEMPLATE
        val url = String.format(Locale.US, template, year)
        val body = withContext(Dispatchers.IO) { httpGet(url) }
        val parsed = if (body != null) HolidayFeedParser.parse(body) else null
        if (parsed != null && body != null) {
            withContext(Dispatchers.IO) { writeCache(body, parsed.year) }
            apply(parsed)
            finish(year)
            return
        }
        if (!usingFallback) {
            // 主源失败（含 404）→ 静默换备源再试一次
            request(year, usingFallback = true)
        } else {
            // 两个源都失败（如次年尚未发布）：静默结束，明天再试
            finish(year)
        }
    }

    private fun httpGet(url: String): String? {
        var conn: HttpURLConnection? = null
        return try {
            conn = (URL(url).openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = 10_000
                readTimeout = 10_000
                useCaches = false
                instanceFollowRedirects = true
                setRequestProperty("Accept", "application/json")
                setRequestProperty("User-Agent", USER_AGENT)
            }
            val status = conn.responseCode
            if (status !in 200..299) return null
            conn.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
        } catch (e: Exception) {
            null
        } finally {
            runCatching { conn?.disconnect() }
        }
    }

    private fun apply(parsed: HolidayFeedParser.ParsedFeed) {
        ChineseCalendarHelper.applySyncedPeriods(parsed.periods, parsed.year)
        publishChange()
    }

    private fun finish(year: Int) {
        inFlightYears.remove(year)
    }

    private fun publishChange() {
        val years = ChineseCalendarHelper.holidayYears
        if (years != _coveredYears.value) _coveredYears.value = years
        _dataVersion.value = _dataVersion.value + 1
    }

    private fun attemptKey(year: Int): String = "qingli.holidays.attempt.$year"

    companion object {
        const val USER_AGENT = "QingLiCalendar-Android/1.0.0"

        private const val PRIMARY_TEMPLATE =
            "https://fastly.jsdelivr.net/gh/NateScarlet/holiday-cn@master/%d.json"
        private const val FALLBACK_TEMPLATE =
            "https://raw.githubusercontent.com/NateScarlet/holiday-cn/master/%d.json"
        private const val THROTTLE_MS = 24L * 60L * 60L * 1000L
    }
}

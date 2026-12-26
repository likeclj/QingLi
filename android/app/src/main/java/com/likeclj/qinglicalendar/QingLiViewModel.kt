package com.likeclj.qinglicalendar

import android.app.Application
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.likeclj.qinglicalendar.data.HitokotoQuote
import com.likeclj.qinglicalendar.data.HitokotoService
import com.likeclj.qinglicalendar.data.HolidaySyncService
import com.likeclj.qinglicalendar.model.HolidayPeriod
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch
import java.time.LocalDate

/** 首页的两个页面：今日大字页 / 月历页 */
enum class HomeTab { Today, Month }

/**
 * 清历的界面状态（对应 iOS 的 ContentView / TodayView @State 与 HolidaySyncService）：
 * - 今日页：actualToday / displayedDate / quote
 * - 月历页：displayedMonth / selectedDate / showingMonthPicker
 * - 节假日云同步：holidaySync（StateFlow 驱动界面刷新）
 */
class QingLiViewModel(app: Application) : AndroidViewModel(app) {

    val holidaySync = HolidaySyncService(app)
    private val hitokoto = HitokotoService(app)

    var selectedTab by mutableStateOf(HomeTab.Today)

    /** 真正的今天 */
    var actualToday by mutableStateOf(LocalDate.now())

    /** 今日页当前查看的日期（可左右滑动切换） */
    var displayedDate by mutableStateOf(LocalDate.now())

    /** 月历页当前展示的月份（当月 1 日） */
    var displayedMonth by mutableStateOf(LocalDate.now().withDayOfMonth(1))

    /** 月历页选中日期（翻月时尽量保持日号） */
    var selectedDate by mutableStateOf(LocalDate.now())

    /** 年月选择弹层 */
    var showingMonthPicker by mutableStateOf(false)

    /** 当前展示的一言 */
    var quote by mutableStateOf<HitokotoQuote?>(null)
        private set

    private var quoteJob: Job? = null
    private var quoteRequestID = 0

    // MARK: - 生命周期

    /** ContentView.onAppear：启动时静默同步节假日 */
    fun onAppStart() {
        holidaySync.refreshIfNeeded()
    }

    /** 回到前台（scenePhase == .active）：刷新今天与一言、再静默检查节假日 */
    fun onAppResume() {
        holidaySync.refreshIfNeeded()
        refreshToday(snapIfViewingToday = true)
        loadQuote(rotateFallbackOnFailure = quote?.isFallback == true)
    }

    /** TodayView.onAppear：每次进入今日页都对齐今天、确保一言不为空并尝试换一条 */
    fun onTodayScreenAppear() {
        actualToday = LocalDate.now()
        displayedDate = actualToday
        if (quote == null) {
            quote = hitokoto.nextFallbackQuote()
        }
        loadQuote(rotateFallbackOnFailure = false)
    }

    /** 刷新「真正的今天」；若此前正停在旧今天（或已跨过午夜）则自动对齐到新今天 */
    private fun refreshToday(snapIfViewingToday: Boolean) {
        val today = LocalDate.now()
        val wasViewingToday = displayedDate == actualToday
        actualToday = today
        if (snapIfViewingToday && (wasViewingToday || displayedDate == today)) {
            displayedDate = today
        }
    }

    // MARK: - 一言加载

    /**
     * 拉取新的一言：成功则更新为新句；失败时按需轮换内置兜底句，界面永不为空。
     * 连点换句时取消上一请求（旧连接立即断开，迟到结果按请求号丢弃）。
     */
    fun loadQuote(rotateFallbackOnFailure: Boolean) {
        quoteRequestID += 1
        val requestID = quoteRequestID
        val previous = quote
        quoteJob?.cancel()
        quoteJob = viewModelScope.launch {
            val fetched = hitokoto.fetchQuote(previous?.signature)
            if (requestID != quoteRequestID) return@launch
            if (fetched != null) {
                quote = fetched
                hitokoto.lastHitokotoUUID = fetched.uuid
            } else if (rotateFallbackOnFailure) {
                quote = hitokoto.nextFallbackQuote(previous?.signature)
            }
        }
    }

    // MARK: - 页面切换与定位

    fun switchTab(tab: HomeTab) {
        selectedTab = tab
    }

    /** 今日页右上角「月历」快捷入口：回到当月并切到月历 */
    fun openMonthFromToday() {
        goToToday()
        selectedTab = HomeTab.Month
    }

    /** 今日页假期卡片：跳到该假期并切到月历 */
    fun jumpFromToday(period: HolidayPeriod) {
        jumpToHoliday(period)
        selectedTab = HomeTab.Month
    }

    fun jumpToHoliday(period: HolidayPeriod) {
        val start = period.startDate
        val end = period.endDate
        val today = LocalDate.now()
        val target = if (today >= start && today <= end) today else start
        displayedMonth = target.withDayOfMonth(1)
        selectedDate = target
    }

    fun goToToday() {
        val today = LocalDate.now()
        actualToday = today
        displayedMonth = today.withDayOfMonth(1)
        selectedDate = today
    }
}

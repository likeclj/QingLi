package com.likeclj.qinglicalendar.ui

import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.animate
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.likeclj.qinglicalendar.QingLiViewModel
import com.likeclj.qinglicalendar.data.ChineseCalendarHelper
import com.likeclj.qinglicalendar.ui.theme.QingLiTheme
import kotlinx.coroutines.launch
import java.time.LocalDate
import kotlin.math.abs

private val MONTH_TITLES = arrayOf("一月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "十一月", "十二月")
private val WEEKDAY_HEADERS = arrayOf("日", "一", "二", "三", "四", "五", "六")

/**
 * 全屏苹果风月历（与 iOS `ContentView.monthTab` 1:1 对应）：
 * 白色 / 纯黑整屏，无卡片容器、无底栏；顶栏 → 星期栏 → 撑满剩余高度的周行网格。
 * 单行三栏顶栏：左「今日」胶囊 · 中当前月份（纯展示文字，随手势自动变化）· 右「2026年」（点按选年月）。
 * 周日起始，周与周之间 0.5dp 发丝线；左右滑动切换月份。
 */
@Composable
fun MonthScreen(
    vm: QingLiViewModel,
    dataVersion: Int,
    onSwitchToToday: () -> Unit
) {
    val colors = QingLiTheme.colors
    val haptics = rememberQingLiHaptics()
    val scope = rememberCoroutineScope()
    val density = LocalDensity.current

    val displayedMonth = vm.displayedMonth
    val displayedYear = displayedMonth.year
    val bigMonthTitle = MONTH_TITLES[displayedMonth.monthValue - 1]
    // dataVersion 变化（节假日云同步更新）时重新计算周网格与标签
    val weeks = remember(displayedMonth, dataVersion) { weekRows(displayedMonth) }

    var dragOffsetPx by remember { mutableFloatStateOf(0f) }
    val maxDragPx = with(density) { 72.dp.toPx() }
    val threshold48 = with(density) { 48.dp.toPx() }

    fun shiftMonth(delta: Int) {
        val newStart = displayedMonth.plusMonths(delta.toLong()).withDayOfMonth(1)
        // 月历左右滑动真的翻了一月 → 一记很轻的触感反馈
        haptics.light()
        vm.displayedMonth = newStart
        // 选中日期跟着翻月，日号尽量保持不变（月底自动收缩）
        val day = vm.selectedDate.dayOfMonth
        vm.selectedDate = LocalDate.of(newStart.year, newStart.monthValue, minOf(day, newStart.lengthOfMonth()))
    }

    fun selectDate(date: LocalDate) {
        vm.selectedDate = date
        if (date.year != displayedMonth.year || date.monthValue != displayedMonth.monthValue) {
            vm.displayedMonth = date.withDayOfMonth(1)
        }
    }

    Box(Modifier.fillMaxSize().background(colors.monthBackground)) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .windowInsetsPadding(WindowInsets.safeDrawing)
        ) {
            // MARK: Top bar（单行三栏：左「今日」胶囊 · 中「十二月」 · 右「2026年」）
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp)
                    .padding(top = 8.dp, bottom = 10.dp)
            ) {
                Text(
                    text = bigMonthTitle,
                    fontSize = 26.sp,
                    fontWeight = FontWeight.Bold,
                    color = colors.primaryText,
                    maxLines = 1,
                    modifier = Modifier
                        .align(Alignment.Center)
                        .semantics { contentDescription = "当前月份 $bigMonthTitle" }
                )
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(50))
                            .background(colors.brandCoral.copy(alpha = 0.12f))
                            .clickable(role = Role.Button, onClickLabel = "返回今日", onClick = onSwitchToToday)
                            .padding(horizontal = 14.dp, vertical = 7.dp)
                    ) {
                        Text("今日", fontSize = 14.sp, fontWeight = FontWeight.SemiBold, color = colors.brandCoral, maxLines = 1)
                    }
                    Spacer(Modifier.weight(1f))
                    Text(
                        text = "${displayedYear}年",
                        fontSize = 15.sp,
                        fontWeight = FontWeight.Medium,
                        color = colors.secondaryText,
                        maxLines = 1,
                        modifier = Modifier
                            .clip(RoundedCornerShape(8.dp))
                            .clickable(role = Role.Button, onClickLabel = "选择年份") { vm.showingMonthPicker = true }
                            .semantics { contentDescription = "选择年份，当前 ${displayedYear}年" }
                            .padding(vertical = 6.dp)
                    )
                }
            }

            // MARK: Weekday header（日 一 二 三 四 五 六 + 0.5dp 细线）
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 6.dp)
            ) {
                WEEKDAY_HEADERS.forEachIndexed { index, name ->
                    Text(
                        text = name,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Medium,
                        color = colors.primaryText.copy(alpha = if (index == 0 || index == 6) 0.30f else 0.55f),
                        textAlign = TextAlign.Center,
                        modifier = Modifier.weight(1f)
                    )
                }
            }
            Box(
                Modifier
                    .fillMaxWidth()
                    .height(0.5.dp)
                    .background(colors.monthHairline)
            )

            // MARK: 全高周行网格（按周数均分剩余高度，周与周之间 0.5dp 细线）
            BoxWithConstraints(
                modifier = Modifier
                    .fillMaxWidth()
                    .weight(1f)
            ) {
                val weekCount = maxOf(weeks.size, 1)
                val lineHeight = 0.5.dp
                val totalLines = lineHeight * (weekCount - 1)
                // 行高严格 = (剩余高度 - 发丝线) / 周数，不设最小行高下限：
                // 5 周 / 6 周的整月网格都恰好铺满到底部安全区上沿，末周不会被挤出屏幕
                val rowHeight = ((maxHeight - totalLines) / weekCount).coerceAtLeast(0.dp)
                // 6 周月份 / 小屏行高较矮：收紧字号；极矮时只显示前 2 枚胶囊，绝不溢出
                val compact = rowHeight < 112.dp
                val maxTags = if (rowHeight >= 100.dp) 3 else 2

                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .clipToBounds()
                        .graphicsLayer { translationX = dragOffsetPx }
                        .horizontalSwipe(
                            onDrag = { dx -> dragOffsetPx = (dx * 0.32f).coerceIn(-maxDragPx, maxDragPx) },
                            onEnd = { dx, dy, _ ->
                                val isHorizontal = abs(dx) > abs(dy) && abs(dx) > threshold48
                                scope.launch {
                                    animate(dragOffsetPx, 0f, animationSpec = tween(180, easing = LinearEasing)) { v, _ -> dragOffsetPx = v }
                                }
                                if (isHorizontal) shiftMonth(if (dx < 0) 1 else -1)
                            }
                        )
                ) {
                    weeks.forEachIndexed { weekIndex, week ->
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(rowHeight)
                        ) {
                            week.forEach { date ->
                                DayCell(
                                    date = date,
                                    isToday = date == vm.actualToday,
                                    isCurrentMonth = date.year == displayedMonth.year && date.monthValue == displayedMonth.monthValue,
                                    compact = compact,
                                    tags = ChineseCalendarHelper.dayTags(date, maxTags),
                                    onTap = { selectDate(date) },
                                    modifier = Modifier
                                        .weight(1f)
                                        .fillMaxHeight()
                                )
                            }
                        }
                        if (weekIndex < weekCount - 1) {
                            Box(
                                Modifier
                                    .fillMaxWidth()
                                    .height(lineHeight)
                                    .background(colors.monthHairline)
                            )
                        }
                    }
                }
            }
        }

        if (vm.showingMonthPicker) {
            MonthPickerSheet(vm)
        }
    }
}

/**
 * 当前月网格按周分行：周日起始，首尾补齐相邻月份日期，保证整周（5 或 6 行）。
 */
private fun weekRows(displayedMonth: LocalDate): List<List<LocalDate>> {
    val firstOfMonth = displayedMonth.withDayOfMonth(1)
    // DayOfWeek: MONDAY=1 … SATURDAY=6, SUNDAY=7 → 周日为 0、周一为 1 … 周六为 6
    val leading = firstOfMonth.dayOfWeek.value % 7
    val daysInMonth = firstOfMonth.lengthOfMonth()
    val totalCells = ((leading + daysInMonth + 6) / 7) * 7
    val start = firstOfMonth.minusDays(leading.toLong())
    return (0 until totalCells).map { start.plusDays(it.toLong()) }.chunked(7)
}

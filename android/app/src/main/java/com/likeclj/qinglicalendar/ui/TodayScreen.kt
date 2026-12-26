package com.likeclj.qinglicalendar.ui

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.Crossfade
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animate
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.DateRange
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.likeclj.qinglicalendar.QingLiViewModel
import com.likeclj.qinglicalendar.data.ChineseCalendarHelper
import com.likeclj.qinglicalendar.data.DailyAlmanacHelper
import com.likeclj.qinglicalendar.data.HitokotoQuote
import com.likeclj.qinglicalendar.data.HitokotoService
import com.likeclj.qinglicalendar.model.HolidayInfo
import com.likeclj.qinglicalendar.model.HolidayPeriod
import com.likeclj.qinglicalendar.ui.theme.QingLiTheme
import kotlinx.coroutines.Job
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.launch
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.temporal.ChronoUnit
import kotlin.math.abs

private val WEEKDAY_NAMES = arrayOf("星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六")
private val EASE_OUT = CubicBezierEasing(0f, 0f, 0.58f, 1f)

/**
 * 今日首页（与 iOS `TodayView.swift` 1:1 对应）：
 * 上方的一言、超大字号当日日期、农历、每日宜忌，以及下一个法定假期倒计时。
 * 暖米纸感 + 东方极简，浅色 / 深色自适应；纯只读，不申请额外权限。
 * 支持左右滑动切换日期；不在今天时顶栏出现「回今天」。
 */
@Composable
fun TodayScreen(
    vm: QingLiViewModel,
    dataVersion: Int,
    onOpenMonth: () -> Unit,
    onJumpToHoliday: (HolidayPeriod) -> Unit
) {
    val colors = QingLiTheme.colors
    val haptics = rememberQingLiHaptics()
    val density = LocalDensity.current
    val scope = rememberCoroutineScope()

    // iOS TodayView.onAppear：每次进入「今日」页都对齐今天，并在需要时拉一条新的一言
    LaunchedEffect(Unit) { vm.onTodayScreenAppear() }

    var dragOffsetPx by remember { mutableFloatStateOf(0f) }
    var swapOffsetPx by remember { mutableFloatStateOf(0f) }
    var contentAlpha by remember { mutableFloatStateOf(1f) }
    var pendingDate by remember { mutableStateOf<LocalDate?>(null) }
    var swapJob by remember { mutableStateOf<Job?>(null) }

    val displayedDate = vm.displayedDate
    val actualToday = vm.actualToday

    val maxDragPx = with(density) { 72.dp.toPx() }
    val swapShiftPx = with(density) { 22.dp.toPx() }
    val threshold48 = with(density) { 48.dp.toPx() }
    val threshold24 = with(density) { 24.dp.toPx() }
    val projectedLimit = with(density) { 110.dp.toPx() }

    /** 在 displayedDate 基础上前后平移若干天（带轻滑淡出 → 换日 → 滑入） */
    fun goToDay(target: LocalDate, slide: Int) {
        haptics.light()
        swapJob?.cancel()
        pendingDate = target
        swapJob = scope.launch {
            // 1) 快速淡出并朝滑动方向微移
            coroutineScope {
                launch { animate(dragOffsetPx, 0f, animationSpec = tween(90, easing = LinearEasing)) { v, _ -> dragOffsetPx = v } }
                launch { animate(swapOffsetPx, -slide * swapShiftPx, animationSpec = tween(90, easing = LinearEasing)) { v, _ -> swapOffsetPx = v } }
                launch { animate(contentAlpha, 0f, animationSpec = tween(90, easing = LinearEasing)) { v, _ -> contentAlpha = v } }
            }
            // 2) 不可见时换日，再轻滑淡入
            pendingDate = null
            swapOffsetPx = slide * swapShiftPx
            vm.displayedDate = target
            coroutineScope {
                launch { animate(swapOffsetPx, 0f, animationSpec = tween(170, easing = EASE_OUT)) { v, _ -> swapOffsetPx = v } }
                launch { animate(contentAlpha, 1f, animationSpec = tween(170, easing = EASE_OUT)) { v, _ -> contentAlpha = v } }
            }
        }
    }

    fun shiftDay(delta: Int) {
        val base = pendingDate ?: vm.displayedDate
        goToDay(base.plusDays(delta.toLong()), delta)
    }

    fun returnToToday() {
        val today = LocalDate.now()
        vm.actualToday = today
        val base = pendingDate ?: vm.displayedDate
        if (base == today) return
        val delta = ChronoUnit.DAYS.between(base, today)
        goToDay(today, if (delta >= 0) 1 else -1)
    }

    BoxWithConstraints(Modifier.fillMaxSize().background(colors.todayBackground)) {
        BoxWithConstraints(Modifier.fillMaxSize().windowInsetsPadding(WindowInsets.safeDrawing)) {
            val viewportHeight = maxHeight
            val compact = viewportHeight < 700.dp
            val baseGap = if (compact) 8.dp else 16.dp

            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .verticalScroll(rememberScrollState())
                    .horizontalSwipe(
                        onDrag = { dx -> dragOffsetPx = (dx * 0.32f).coerceIn(-maxDragPx, maxDragPx) },
                        onEnd = { dx, dy, velocity ->
                            val isHorizontal = abs(dx) > abs(dy) * 1.2f
                            val projected = dx + velocity * 0.3f
                            val isFlick = abs(dx) >= threshold24 && abs(projected) > projectedLimit && ((projected < 0f) == (dx < 0f))
                            when {
                                isHorizontal && (dx <= -threshold48 || (isFlick && dx < 0f)) -> shiftDay(1)   // 向左滑 → 下一天
                                isHorizontal && (dx >= threshold48 || (isFlick && dx > 0f)) -> shiftDay(-1)  // 向右滑 → 前一天
                                else -> scope.launch {
                                    animate(
                                        dragOffsetPx, 0f,
                                        animationSpec = spring(dampingRatio = 0.82f, stiffness = Spring.StiffnessMediumLow)
                                    ) { v, _ -> dragOffsetPx = v }
                                }
                            }
                        }
                    )
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(min = viewportHeight),
                    verticalArrangement = Arrangement.SpaceBetween,
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    TodayHeader(
                        monthTitle = "${displayedDate.year}年${displayedDate.monthValue}月",
                        isViewingActualToday = displayedDate == actualToday,
                        compact = compact,
                        onReturnToday = { returnToToday() },
                        onOpenMonth = onOpenMonth
                    )

                    QuoteBlock(
                        quote = vm.quote ?: HitokotoService.defaultQuote,
                        compact = compact,
                        onClick = {
                            haptics.light()
                            vm.loadQuote(rotateFallbackOnFailure = true)
                        },
                        modifier = Modifier.padding(horizontal = 26.dp).padding(vertical = baseGap)
                    )

                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .graphicsLayer {
                                translationX = dragOffsetPx + swapOffsetPx
                                alpha = contentAlpha
                            },
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Hero(
                            date = displayedDate,
                            actualToday = actualToday,
                            compact = compact,
                            modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp)
                        )

                        AlmanacCard(
                            date = displayedDate,
                            compact = compact,
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(horizontal = 20.dp)
                                .padding(top = if (compact) 10.dp else 16.dp)
                        )

                        NextHolidayCard(
                            date = displayedDate,
                            compact = compact,
                            dataVersion = dataVersion,
                            onJump = onJumpToHoliday,
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(horizontal = 20.dp)
                                .padding(top = if (compact) 10.dp else 16.dp)
                                .padding(bottom = if (compact) 20.dp else 28.dp)
                        )
                    }
                }
            }
        }
    }
}

// MARK: - 顶部：年月 + 「回今天」 + 月历快捷入口

@Composable
private fun TodayHeader(
    monthTitle: String,
    isViewingActualToday: Boolean,
    compact: Boolean,
    onReturnToday: () -> Unit,
    onOpenMonth: () -> Unit
) {
    val colors = QingLiTheme.colors
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 22.dp)
            .padding(top = if (compact) 6.dp else 10.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Text(
            text = monthTitle,
            fontSize = 17.sp,
            fontWeight = FontWeight.SemiBold,
            color = colors.secondaryText,
            maxLines = 1,
            modifier = Modifier.semantics { contentDescription = "当前月份 $monthTitle" }
        )

        AnimatedVisibility(
            visible = !isViewingActualToday,
            enter = fadeIn() + scaleIn(initialScale = 0.88f),
            exit = fadeOut() + scaleOut(targetScale = 0.88f)
        ) {
            Row(
                modifier = Modifier
                    .clip(RoundedCornerShape(50))
                    .background(colors.brandCoral.copy(alpha = 0.10f))
                    .border(0.5.dp, colors.brandCoral.copy(alpha = 0.16f), RoundedCornerShape(50))
                    .clickable(role = Role.Button, onClickLabel = "回到今天", onClick = onReturnToday)
                    .padding(horizontal = 10.dp, vertical = 5.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Icon(
                    imageVector = UndoIcon,
                    contentDescription = null,
                    tint = colors.brandCoral,
                    modifier = Modifier.size(10.dp)
                )
                Text("回今天", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = colors.brandCoral, maxLines = 1)
            }
        }

        Spacer(Modifier.weight(1f))

        Row(
            modifier = Modifier
                .clip(RoundedCornerShape(50))
                .background(colors.brandCoral.copy(alpha = 0.10f))
                .border(0.5.dp, colors.brandCoral.copy(alpha = 0.16f), RoundedCornerShape(50))
                .clickable(role = Role.Button, onClickLabel = "打开月历", onClick = onOpenMonth)
                .padding(horizontal = 13.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            Icon(
                imageVector = Icons.Default.DateRange,
                contentDescription = null,
                tint = colors.brandCoral,
                modifier = Modifier.size(14.dp)
            )
            Text("月历", fontSize = 14.sp, fontWeight = FontWeight.SemiBold, color = colors.brandCoral, maxLines = 1)
        }
    }
}

// MARK: - 上方留白处：一言（轻点可立即换一句；新句加载时淡入淡出）

@Composable
private fun QuoteBlock(
    quote: HitokotoQuote,
    compact: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    val colors = QingLiTheme.colors
    Crossfade(
        targetState = quote,
        animationSpec = tween(450),
        label = "quote",
        modifier = modifier.fillMaxWidth()
    ) { q ->
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .heightIn(min = if (compact) 52.dp else 62.dp)
                .clickable(
                    interactionSource = remember { MutableInteractionSource() },
                    indication = null,
                    onClickLabel = "轻点换一句",
                    onClick = onClick
                )
                .padding(horizontal = 4.dp)
                .semantics { contentDescription = "一言：${q.text}，${q.attribution}" },
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            AutoShrinkText(
                text = q.text,
                fontSize = if (compact) 13.5.sp else 15.sp,
                minScale = 0.8f,
                maxLines = 3,
                fontWeight = FontWeight.Normal,
                fontFamily = FontFamily.Serif,
                color = colors.primaryText.copy(alpha = 0.74f),
                lineHeight = if (compact) 19.sp else 23.sp,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth()
            )
            Spacer(Modifier.height(if (compact) 4.dp else 5.dp))
            AutoShrinkText(
                text = "— ${q.attribution}",
                fontSize = if (compact) 11.sp else 11.5.sp,
                minScale = 0.72f,
                maxLines = 1,
                fontWeight = FontWeight.Medium,
                color = colors.secondaryText.copy(alpha = 0.85f),
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth()
            )
        }
    }
}

// MARK: - 主视觉：超大日号 + 星期徽标 + 农历

private data class DayBadge(
    val text: String,
    val foreground: Color,
    val background: Color,
    val accessibilityText: String
)

private fun badgeInfo(holiday: HolidayInfo?, isWeekend: Boolean, colors: com.likeclj.qinglicalendar.ui.theme.QingLiColors): DayBadge {
    if (holiday != null) {
        if (holiday.isOffDay) {
            return DayBadge("休", Color.White, colors.offDayCoral, "${holiday.name}假期")
        }
        return DayBadge("班", Color.White, colors.makeupSlate, "${holiday.name}调休上班")
    }
    if (isWeekend) {
        return DayBadge("周末", colors.offDayCoral, colors.offDayCoral.copy(alpha = 0.12f), "周末")
    }
    return DayBadge("工作日", colors.secondaryText, colors.primaryText.copy(alpha = 0.06f), "工作日")
}

/**
 * 首页大字日号配色（v1.3.5）：
 * 1. 法定放假日（休）→ 假日红 `holidayRed`（浅 #D9483B / 深 #F06B5E）；
 *    调休补班日（班，即使落在周六 / 周日）→ 补班蓝 `makeupBlue`（浅 #3B6E9C / 深 #73A9DC）；
 * 2. 不在法定安排内的普通周六 / 周日 → 同样假日红 `holidayRed`（与节假日一致）；
 * 3. 普通工作日 → 系统主色 primary。
 */
private fun dayNumberColor(
    holiday: HolidayInfo?,
    isWeekend: Boolean,
    colors: com.likeclj.qinglicalendar.ui.theme.QingLiColors
): Color {
    if (holiday != null) {
        return if (holiday.isOffDay) colors.holidayRed else colors.makeupBlue
    }
    return if (isWeekend) colors.holidayRed else colors.primaryText
}

private fun eyebrowInfo(date: LocalDate, actualToday: LocalDate): Pair<String, Boolean> {
    val delta = ChronoUnit.DAYS.between(actualToday, date).toInt()
    return when (delta) {
        0 -> "今日" to false
        1 -> "明天" to false
        2 -> "后天" to false
        -1 -> "昨天" to false
        -2 -> "前天" to false
        else -> (if (delta > 0) "$delta 天后" else "${-delta} 天前") to true
    }
}

@Composable
private fun Hero(
    date: LocalDate,
    actualToday: LocalDate,
    compact: Boolean,
    modifier: Modifier = Modifier
) {
    val colors = QingLiTheme.colors
    val dayNumber = date.dayOfMonth
    val weekdayName = WEEKDAY_NAMES[date.dayOfWeek.value % 7]
    val isWeekend = date.dayOfWeek == DayOfWeek.SATURDAY || date.dayOfWeek == DayOfWeek.SUNDAY
    val lunar = ChineseCalendarHelper.lunarDate(date)
    val holiday = ChineseCalendarHelper.holidayInfo(date)
    val festival = ChineseCalendarHelper.lunarFestival(date) ?: ChineseCalendarHelper.solarFestival(date)
    val badge = badgeInfo(holiday, isWeekend, colors)
    val holidayTag = if (holiday?.isOffDay == true) holiday.name else null
    val festivalTag = festival ?: holidayTag
    val (eyebrowText, eyebrowMuted) = eyebrowInfo(date, actualToday)
    val numberColor = dayNumberColor(holiday, isWeekend, colors)
    val numberSize = if (compact) 128.sp else 152.sp

    val numberStyle = TextStyle(
        fontSize = numberSize,
        fontWeight = FontWeight.Bold,
        fontFeatureSettings = "tnum"
    )

    Column(
        modifier = modifier,
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(
            text = eyebrowText,
            fontSize = 13.sp,
            fontWeight = FontWeight.Bold,
            letterSpacing = if (eyebrowMuted) 2.5.sp else 5.sp,
            color = if (eyebrowMuted) colors.secondaryText else colors.brandCoral,
            maxLines = 1,
            modifier = Modifier.padding(start = if (eyebrowMuted) 2.5.dp else 5.dp)
        )

        // 用不可见的「88」占位锁定行高：个位（1–9）与两位（10–31）日号切换时大字区域高度完全一致，
        // 下方星期 / 农历 / 宜忌不会上下跳动；等宽数字（fontFeatureSettings = "tnum"）让日号宽度也保持稳定。
        Box(
            modifier = Modifier.fillMaxWidth(),
            contentAlignment = Alignment.Center
        ) {
            Text(
                text = "88",
                style = numberStyle,
                color = Color.Transparent,
                maxLines = 1,
                softWrap = false
            )
            Text(
                text = dayNumber.toString(),
                style = numberStyle,
                color = numberColor,
                maxLines = 1,
                softWrap = false,
                modifier = Modifier.semantics { contentDescription = "${dayNumber}日" }
            )
        }

        Row(
            modifier = Modifier.offset(y = (-4).dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Text(
                text = weekdayName,
                fontSize = if (compact) 28.sp else 32.sp,
                fontWeight = FontWeight.Bold,
                color = colors.primaryText,
                maxLines = 1
            )
            Box(
                modifier = Modifier
                    .clip(RoundedCornerShape(50))
                    .background(badge.background)
                    .semantics { contentDescription = badge.accessibilityText }
                    .padding(horizontal = 10.dp, vertical = 5.dp)
            ) {
                Text(
                    text = badge.text,
                    fontSize = 14.sp,
                    fontWeight = FontWeight.Bold,
                    color = badge.foreground,
                    maxLines = 1,
                    softWrap = false
                )
            }
        }

        Column(
            modifier = Modifier.padding(top = if (compact) 8.dp else 10.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(if (compact) 7.dp else 9.dp)
        ) {
            Text(
                text = "农历 ${lunar.monthName}${lunar.dayName}",
                fontSize = if (compact) 24.sp else 27.sp,
                fontWeight = FontWeight.Medium,
                color = colors.primaryText.copy(alpha = 0.86f),
                maxLines = 1,
                modifier = Modifier.semantics { contentDescription = lunar.fullString }
            )

            // 不可见的占位胶囊锁定这一行高度（与真实胶囊同字号同内边距）：
            // 节日 / 调休胶囊出现或消失时，这一行高度不变，下方内容不会上下跳动。
            Box(contentAlignment = Alignment.Center) {
                Text(
                    text = "占位",
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier
                        .padding(horizontal = 10.dp, vertical = 4.dp)
                        .alpha(0f)
                )
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Pill(
                        text = "${lunar.yearName}${lunar.zodiacName}年",
                        foreground = colors.secondaryText,
                        background = colors.primaryText.copy(alpha = 0.06f),
                        fontWeight = FontWeight.SemiBold
                    )
                    if (festivalTag != null) {
                        Pill(
                            text = festivalTag,
                            foreground = colors.brandCoral,
                            background = colors.brandCoral.copy(alpha = 0.12f),
                            fontWeight = FontWeight.Bold
                        )
                    } else if (holiday != null && !holiday.isOffDay) {
                        Pill(
                            text = "${holiday.name}调休上班",
                            foreground = colors.makeupSlate,
                            background = colors.makeupSlate.copy(alpha = 0.12f),
                            fontWeight = FontWeight.Bold
                        )
                    }
                }
            }
        }
    }
}

// MARK: - 每日宜忌卡片（丙午马年 与 下一个假期 之间）

@Composable
private fun AlmanacCard(date: LocalDate, compact: Boolean, modifier: Modifier = Modifier) {
    val colors = QingLiTheme.colors
    val almanac = DailyAlmanacHelper.almanac(date)
    val shape = RoundedCornerShape(18.dp)
    Row(
        modifier = modifier
            .shadow(
                elevation = 5.dp,
                shape = shape,
                ambientColor = Color.Black.copy(alpha = 0.10f),
                spotColor = Color.Black.copy(alpha = 0.10f)
            )
            .clip(shape)
            .background(colors.todayCard)
            .border(1.dp, colors.todayCardBorder, shape)
            .semantics {
                contentDescription = "宜：${almanac.suitable.joinToString("、")}；忌：${almanac.avoid.joinToString("、")}"
            }
            .padding(vertical = 14.dp, horizontal = 14.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        AlmanacColumn(
            title = "宜",
            items = almanac.suitable,
            tint = colors.almanacSuitable,
            compact = compact,
            modifier = Modifier.weight(1f)
        )
        Box(
            Modifier
                .width(1.dp)
                .height(22.dp)
                .background(colors.primaryText.copy(alpha = 0.07f))
        )
        AlmanacColumn(
            title = "忌",
            items = almanac.avoid,
            tint = colors.almanacAvoid,
            compact = compact,
            modifier = Modifier.weight(1f)
        )
    }
}

@Composable
private fun AlmanacColumn(
    title: String,
    items: List<String>,
    tint: Color,
    compact: Boolean,
    modifier: Modifier = Modifier
) {
    val badgeSize = if (compact) 22.dp else 25.dp
    Row(
        modifier = modifier.padding(horizontal = if (compact) 6.dp else 8.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(if (compact) 6.dp else 8.dp)
    ) {
        Box(
            modifier = Modifier
                .size(badgeSize)
                .clip(CircleShape)
                .background(tint.copy(alpha = 0.14f))
                .border(0.5.dp, tint.copy(alpha = 0.24f), CircleShape),
            contentAlignment = Alignment.Center
        ) {
            Text(title, fontSize = if (compact) 12.sp else 13.sp, fontWeight = FontWeight.Bold, color = tint)
        }
        AutoShrinkText(
            text = items.joinToString(" · "),
            fontSize = if (compact) 13.sp else 14.sp,
            minScale = 0.68f,
            maxLines = 1,
            fontWeight = FontWeight.SemiBold,
            color = tint,
            modifier = Modifier.weight(1f)
        )
    }
}

// MARK: - 下一个法定假期倒计时卡片（相对 displayedDate）

@Composable
private fun NextHolidayCard(
    date: LocalDate,
    compact: Boolean,
    dataVersion: Int,
    onJump: (HolidayPeriod) -> Unit,
    modifier: Modifier = Modifier
) {
    val colors = QingLiTheme.colors
    val period = remember(date, dataVersion) {
        ChineseCalendarHelper.holidayPeriods.firstOrNull { it.status(date) != HolidayPeriod.Status.Past }
    }
    if (period != null) {
        val status = period.status(date)
        val shape = RoundedCornerShape(22.dp)
        Column(
            modifier = modifier
                .shadow(
                    elevation = 6.dp,
                    shape = shape,
                    ambientColor = Color.Black.copy(alpha = 0.10f),
                    spotColor = Color.Black.copy(alpha = 0.10f)
                )
                .clip(shape)
                .background(colors.todayCard)
                .border(1.dp, colors.todayCardBorder, shape)
                .clickable(role = Role.Button, onClick = { onJump(period) })
                .padding(horizontal = 18.dp, vertical = 16.dp)
                .semantics(mergeDescendants = true) {},
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp),
                modifier = Modifier.fillMaxWidth()
            ) {
                Text("下一个假期", fontSize = 12.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.5.sp, color = colors.secondaryText)
                Text("·", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = colors.secondaryText.copy(alpha = 0.5f))
                Text(period.name, fontSize = 13.sp, fontWeight = FontWeight.Bold, color = colors.brandCoral)
                Spacer(Modifier.weight(1f))
                Icon(
                    imageVector = Icons.AutoMirrored.Filled.KeyboardArrowRight,
                    contentDescription = null,
                    tint = colors.secondaryText.copy(alpha = 0.55f),
                    modifier = Modifier.size(16.dp)
                )
            }

            Box(
                Modifier
                    .fillMaxWidth()
                    .height(1.dp)
                    .background(colors.primaryText.copy(alpha = 0.06f))
            )

            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Column(
                    modifier = Modifier.weight(1f),
                    verticalArrangement = Arrangement.spacedBy(5.dp)
                ) {
                    AutoShrinkText(
                        text = rangeLine(period),
                        fontSize = 17.sp,
                        minScale = 0.75f,
                        maxLines = 1,
                        fontWeight = FontWeight.SemiBold,
                        color = colors.primaryText,
                        modifier = Modifier.fillMaxWidth()
                    )
                    AutoShrinkText(
                        text = detailLine(period, status, date),
                        fontSize = 12.sp,
                        minScale = 0.8f,
                        maxLines = 1,
                        fontWeight = FontWeight.Medium,
                        color = colors.secondaryText,
                        modifier = Modifier.fillMaxWidth()
                    )
                }
                Spacer(Modifier.width(4.dp))
                CountdownLabel(status)
            }
        }
    } else {
        Text(
            text = noUpcomingHolidayText(),
            fontSize = 12.sp,
            fontWeight = FontWeight.Medium,
            color = colors.secondaryText,
            textAlign = TextAlign.Center,
            modifier = modifier.fillMaxWidth().padding(vertical = 14.dp)
        )
    }
}

@Composable
private fun CountdownLabel(status: HolidayPeriod.Status) {
    val colors = QingLiTheme.colors
    when (status) {
        is HolidayPeriod.Status.Upcoming -> {
            if (status.days == 1) {
                Text(
                    text = "明天",
                    fontSize = 28.sp,
                    fontWeight = FontWeight.Bold,
                    color = colors.brandCoral,
                    maxLines = 1,
                    softWrap = false
                )
            } else {
                Row {
                    Text(
                        text = status.days.toString(),
                        fontSize = 38.sp,
                        fontWeight = FontWeight.Bold,
                        color = colors.brandCoral,
                        maxLines = 1,
                        softWrap = false,
                        modifier = Modifier.alignByBaseline()
                    )
                    Spacer(Modifier.width(3.dp))
                    Text(
                        text = "天后",
                        fontSize = 14.sp,
                        fontWeight = FontWeight.SemiBold,
                        color = colors.brandCoral.copy(alpha = 0.9f),
                        maxLines = 1,
                        softWrap = false,
                        modifier = Modifier.alignByBaseline()
                    )
                }
            }
        }
        HolidayPeriod.Status.Ongoing -> {
            Box(
                modifier = Modifier
                    .clip(RoundedCornerShape(50))
                    .background(colors.offDayCoral)
                    .padding(horizontal = 12.dp, vertical = 7.dp)
            ) {
                Text("假期中", fontSize = 16.sp, fontWeight = FontWeight.Bold, color = Color.White, maxLines = 1, softWrap = false)
            }
        }
        HolidayPeriod.Status.Past -> Unit
    }
}

private fun rangeLine(period: HolidayPeriod): String {
    val start = monthDay(period.startDate)
    if (period.startKey == period.endKey) {
        return "$start（${period.dayCount}天）"
    }
    val end = monthDay(period.endDate)
    return "$start – $end（${period.dayCount}天）"
}

private fun detailLine(period: HolidayPeriod, status: HolidayPeriod.Status, date: LocalDate): String {
    return when (status) {
        HolidayPeriod.Status.Ongoing -> {
            val index = period.dayIndex(date)
            if (index != null) "假期第${index}天 · 共${period.dayCount}天" else "假期中 · 共${period.dayCount}天"
        }
        else -> {
            if (period.makeupDates.isNotEmpty()) {
                val makeup = period.makeupDates.joinToString("、") { monthDay(it) }
                "调休上班：$makeup"
            } else {
                "${period.startDate.year}年 · 放假 ${period.dayCount} 天"
            }
        }
    }
}

private fun noUpcomingHolidayText(): String {
    val lastYear = ChineseCalendarHelper.holidayPeriods.map { it.year }.maxOrNull() ?: 2027
    return "$lastYear 年法定假期已全部结束 · ${lastYear + 1} 年安排待公布"
}

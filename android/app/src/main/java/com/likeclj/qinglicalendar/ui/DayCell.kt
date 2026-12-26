package com.likeclj.qinglicalendar.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.likeclj.qinglicalendar.data.ChineseCalendarHelper
import com.likeclj.qinglicalendar.model.DayTag
import com.likeclj.qinglicalendar.model.DayTagKind
import com.likeclj.qinglicalendar.ui.theme.QingLiTheme
import java.time.DayOfWeek
import java.time.LocalDate

/**
 * 月视图里的单个日期格子（v1.3.0 全屏苹果风，与 iOS `DayCell.swift` 一致）。
 * 顶部对齐：日号（周末柔和灰）→ 农历小字（初一显示月名，下方一道 1.5pt 珊瑚红细线）→
 * 纯文字圆角胶囊标签（法定放假 / 调休「班」/ 二十四节气 / 传统与常见节日，无图标、无角标）。
 * 今天：整块（日号 + 农历）包在实心珊瑚红圆里，文字全白，与苹果日历的今日圆一致。
 * 相邻月份的日期整体淡化，保留胶囊标签但降为 55% 透明度。
 */
@Composable
fun DayCell(
    date: LocalDate,
    isToday: Boolean,
    isCurrentMonth: Boolean,
    compact: Boolean,
    tags: List<DayTag>,
    onTap: () -> Unit,
    modifier: Modifier = Modifier
) {
    val colors = QingLiTheme.colors
    val dayNumber = date.dayOfMonth.toString()
    val isWeekend = date.dayOfWeek == DayOfWeek.SATURDAY || date.dayOfWeek == DayOfWeek.SUNDAY
    val lunar = ChineseCalendarHelper.lunarDate(date)
    // 农历小字：初一显示月名（冬月 / 腊月 / 正月…），其余显示农历日
    val lunarText = if (lunar.day == 1) lunar.monthName else lunar.dayName
    val isLunarMonthStart = lunar.day == 1
    val circleSize = if (compact) 38.dp else 44.dp

    val numberColor = when {
        isToday -> Color.White
        !isCurrentMonth -> colors.primaryText.copy(alpha = 0.22f)
        isWeekend -> colors.monthWeekendText
        else -> colors.primaryText
    }
    val lunarColor = when {
        isToday -> Color.White.copy(alpha = 0.95f)
        !isCurrentMonth -> colors.primaryText.copy(alpha = 0.20f)
        isWeekend -> colors.monthWeekendText.copy(alpha = 0.88f)
        else -> colors.primaryText.copy(alpha = 0.72f)
    }

    val accessibilityText = buildString {
        if (isToday) append("今天，")
        append("${date.monthValue}月${dayNumber}日，农历${lunar.monthName}${lunar.dayName}")
        if (tags.isNotEmpty()) {
            append("，")
            append(tags.joinToString("、") { it.text })
        }
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .clearAndSetSemantics {
                contentDescription = accessibilityText
                role = Role.Button
                onClick {
                    onTap()
                    true
                }
            }
            .clickable(onClick = onTap)
            .padding(top = if (compact) 4.dp else 6.dp, start = 2.dp, end = 2.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        // 日号 + 农历：今天用实心珊瑚红圆包住两行白字
        Box(
            modifier = Modifier.fillMaxWidth().height(circleSize),
            contentAlignment = Alignment.TopCenter
        ) {
            if (isToday) {
                Box(
                    Modifier
                        .size(circleSize)
                        .clip(CircleShape)
                        .background(colors.brandCoral)
                )
            }
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(if (isToday) 0.dp else 1.dp),
                modifier = Modifier
                    .padding(horizontal = 2.dp)
                    .padding(top = if (isToday) 0.dp else if (compact) 3.dp else 5.dp)
            ) {
                Text(
                    text = dayNumber,
                    fontSize = if (isToday) (if (compact) 16.sp else 18.sp) else (if (compact) 17.sp else 19.sp),
                    fontWeight = FontWeight.Bold,
                    color = numberColor,
                    maxLines = 1
                )
                Box(contentAlignment = Alignment.Center) {
                    Text(
                        text = lunarText,
                        fontSize = if (compact) 9.5.sp else 10.5.sp,
                        fontWeight = if (isToday) FontWeight.SemiBold else FontWeight.Medium,
                        color = lunarColor,
                        maxLines = 1
                    )
                    // 农历月初一：农历小字下方 1.5dp 珊瑚红细线
                    if (isLunarMonthStart && !isToday) {
                        Box(
                            Modifier
                                .align(Alignment.BottomCenter)
                                .offset(y = 2.dp)
                                .fillMaxWidth()
                                .height(1.5.dp)
                                .clip(RoundedCornerShape(50))
                                .background(colors.brandCoral)
                        )
                    }
                }
            }
        }

        if (tags.isNotEmpty()) {
            Column(
                modifier = Modifier.padding(top = if (compact) 3.dp else 4.dp),
                verticalArrangement = Arrangement.spacedBy(if (compact) 2.dp else 3.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                tags.forEach { tag ->
                    DayTagPill(tag = tag, faded = !isCurrentMonth, compact = compact)
                }
            }
        }
    }
}

/** 日期格下方的纯文字圆角胶囊：无图标、无角标，只有文字 + 柔和底色 */
@Composable
fun DayTagPill(tag: DayTag, faded: Boolean, compact: Boolean) {
    val colors = QingLiTheme.colors
    val background: Color
    val foreground: Color
    val weight: FontWeight
    when (tag.kind) {
        DayTagKind.HolidayOff -> {
            background = colors.tagOffDayBackground
            foreground = colors.tagOffDayText
            weight = FontWeight.Bold
        }
        DayTagKind.Makeup -> {
            background = colors.tagMakeupBackground
            foreground = colors.tagMakeupText
            weight = FontWeight.Bold
        }
        DayTagKind.SolarTerm -> {
            background = colors.tagSolarTermBackground
            foreground = colors.tagSolarTermText
            weight = FontWeight.SemiBold
        }
        DayTagKind.Festival -> {
            background = colors.tagFestivalBackground
            foreground = colors.tagFestivalText
            weight = FontWeight.SemiBold
        }
    }
    val alpha = if (faded) 0.55f else 1f
    Box(
        modifier = Modifier
            .clip(RoundedCornerShape(4.dp))
            .background(background.copy(alpha = alpha))
            .padding(horizontal = if (compact) 3.5.dp else 4.dp, vertical = if (compact) 1.5.dp else 2.dp)
    ) {
        AutoShrinkText(
            text = tag.text,
            fontSize = if (compact) 9.5.sp else 10.sp,
            minScale = 0.7f,
            maxLines = 1,
            fontWeight = weight,
            color = foreground.copy(alpha = alpha)
        )
    }
}

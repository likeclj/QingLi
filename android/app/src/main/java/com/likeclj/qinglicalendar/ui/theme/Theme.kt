package com.likeclj.qinglicalendar.ui.theme

import android.app.Activity
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalView
import androidx.core.view.WindowCompat

/**
 * 清历配色 —— 与 iOS 清历 v1.3.5 `Theme.swift` 逐项一致（浅色 / 深色自适应）。
 */
@Immutable
data class QingLiColors(
    val isDark: Boolean,

    // 品牌色
    val brandCoral: Color,
    val offDayCoral: Color,
    val makeupSlate: Color,

    // 今日首页（暖米纸感 · 东方极简）
    val todayBackground: Color,
    val todayCard: Color,
    val todayCardBorder: Color,
    val almanacSuitable: Color,
    val almanacAvoid: Color,
    val holidayRed: Color,
    val makeupBlue: Color,

    // 全屏苹果风月历
    val monthBackground: Color,
    val monthHairline: Color,
    val monthWeekendText: Color,
    val tagOffDayBackground: Color,
    val tagOffDayText: Color,
    val tagMakeupBackground: Color,
    val tagMakeupText: Color,
    val tagSolarTermBackground: Color,
    val tagSolarTermText: Color,
    val tagFestivalBackground: Color,
    val tagFestivalText: Color,

    // 系统语义色（与 iOS systemGroupedBackground / secondarySystemFill / primary / secondary 对应）
    val pageBackground: Color,
    val cardBackground: Color,
    val secondarySystemFill: Color,
    val primaryText: Color,
    val secondaryText: Color
)

private val LightColors = QingLiColors(
    isDark = false,

    brandCoral = Color(0xFFD9483B),
    offDayCoral = Color(0xFFE04F42),
    makeupSlate = Color(0xFF6B7280),

    todayBackground = Color(0xFFFAF7F2),
    todayCard = Color(0xFFFFFDF9),
    todayCardBorder = Color(0xFFEAE2D6),
    almanacSuitable = Color(0xFF2E7D5B),
    almanacAvoid = Color(0xFFB84336),
    holidayRed = Color(0xFFD9483B),
    makeupBlue = Color(0xFF3B6E9C),

    monthBackground = Color(0xFFFFFFFF),
    monthHairline = Color(0xFFD1D1D6),
    monthWeekendText = Color(0xFF8E8E93),
    tagOffDayBackground = Color(0xFFFFE4E1),
    tagOffDayText = Color(0xFFD9483B),
    tagMakeupBackground = Color(0xFFE1ECF5),
    tagMakeupText = Color(0xFF3B6E9C),
    tagSolarTermBackground = Color(0xFFFCE8EC),
    tagSolarTermText = Color(0xFFC94A61),
    tagFestivalBackground = Color(0xFFEFE5FA),
    tagFestivalText = Color(0xFF7B4BB7),

    pageBackground = Color(0xFFF2F2F7),
    cardBackground = Color(0xFFFFFFFF),
    secondarySystemFill = Color(0x29787880), // rgba(120,120,128,0.16)
    primaryText = Color(0xFF000000),
    secondaryText = Color(0x993C3C43)       // rgba(60,60,67,0.6)
)

private val DarkColors = QingLiColors(
    isDark = true,

    brandCoral = Color(0xFFD9483B),
    offDayCoral = Color(0xFFE04F42),
    makeupSlate = Color(0xFF6B7280),

    todayBackground = Color(0xFF0E0E10),
    todayCard = Color(0xFF1A1A1D),
    todayCardBorder = Color(0x14FFFFFF),    // white 8%
    almanacSuitable = Color(0xFF5CC296),
    almanacAvoid = Color(0xFFEA7A6A),
    holidayRed = Color(0xFFF06B5E),
    makeupBlue = Color(0xFF73A9DC),

    monthBackground = Color(0xFF000000),
    monthHairline = Color(0x24FFFFFF),      // white 14%
    monthWeekendText = Color(0x85FFFFFF),   // white 52%
    tagOffDayBackground = Color(0xFF4A2220),
    tagOffDayText = Color(0xFFF57B6F),
    tagMakeupBackground = Color(0xFF1E3245),
    tagMakeupText = Color(0xFF7FB4E6),
    tagSolarTermBackground = Color(0xFF44252B),
    tagSolarTermText = Color(0xFFF28A9C),
    tagFestivalBackground = Color(0xFF342847),
    tagFestivalText = Color(0xFFC4A0F2),

    pageBackground = Color(0xFF000000),
    cardBackground = Color(0xFF1C1C1E),
    secondarySystemFill = Color(0x52787880), // rgba(120,120,128,0.32)
    primaryText = Color(0xFFFFFFFF),
    secondaryText = Color(0x99EBEBF5)        // rgba(235,235,245,0.6)
)

val LocalQingLiColors = staticCompositionLocalOf { LightColors }

/** 清历主题入口：浅色 / 深色自适应，跟随系统 */
@Composable
fun QingLiTheme(content: @Composable () -> Unit) {
    val dark = isSystemInDarkTheme()
    val colors = if (dark) DarkColors else LightColors
    val view = LocalView.current
    if (!view.isInEditMode) {
        SideEffect {
            val window = (view.context as? Activity)?.window ?: return@SideEffect
            val controller = WindowCompat.getInsetsController(window, view)
            controller.isAppearanceLightStatusBars = !dark
            controller.isAppearanceLightNavigationBars = !dark
        }
    }
    val colorScheme = if (dark) {
        darkColorScheme(
            primary = colors.brandCoral,
            background = colors.todayBackground,
            surface = colors.todayCard,
            onBackground = colors.primaryText,
            onSurface = colors.primaryText
        )
    } else {
        lightColorScheme(
            primary = colors.brandCoral,
            background = colors.todayBackground,
            surface = colors.todayCard,
            onBackground = colors.primaryText,
            onSurface = colors.primaryText
        )
    }
    CompositionLocalProvider(LocalQingLiColors provides colors) {
        MaterialTheme(colorScheme = colorScheme, content = content)
    }
}

/** 主题配色访问器：`QingLiTheme.colors` */
object QingLiTheme {
    val colors: QingLiColors
        @Composable get() = LocalQingLiColors.current
}

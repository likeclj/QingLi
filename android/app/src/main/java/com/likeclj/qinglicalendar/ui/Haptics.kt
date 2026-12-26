package com.likeclj.qinglicalendar.ui

import android.view.HapticFeedbackConstants
import android.view.View
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Stable
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalView

/**
 * 克制的原生触感反馈 —— iOS `Haptics.swift` 的 Android 对应实现。
 * 只在关键动作上给一记很轻的震感；零权限、无振动权限声明（`View.performHapticFeedback` 走系统默认触感）。
 */
@Stable
class QingLiHaptics(private val view: View) {

    /** 轻震：首页滑日 / 月历滑月（真的换了一天才触发）、点「回今天」、轻点换一言 */
    fun light() {
        view.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
    }

    /** 选择震感：切换页面（今日 ⇄ 月历） */
    fun selection() {
        view.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
    }
}

@Composable
fun rememberQingLiHaptics(): QingLiHaptics {
    val view = LocalView.current
    return remember(view) { QingLiHaptics(view) }
}

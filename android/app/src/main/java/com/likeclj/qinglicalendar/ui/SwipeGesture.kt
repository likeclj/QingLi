package com.likeclj.qinglicalendar.ui

import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.awaitHorizontalTouchSlopOrCancellation
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.PointerInputChange
import androidx.compose.ui.input.pointer.pointerInput

/**
 * 与 iOS 清历 `DragGesture` 对应的横向滑动识别器：
 * - 只有横向移动先超过系统触摸阈值才会接管（纵向滚动完整让给 `verticalScroll`）；
 * - 拖动中回调 `onDrag(总横向位移 px)`；
 * - 松手回调 `onEnd(总横向位移 px, 总纵向位移 px, 横向速度 px/s)`。
 */
@Composable
fun Modifier.horizontalSwipe(
    enabled: Boolean = true,
    onDrag: (dxPx: Float) -> Unit,
    onEnd: (dxPx: Float, dyPx: Float, velocityX: Float) -> Unit
): Modifier {
    val currentOnDrag by rememberUpdatedState(onDrag)
    val currentOnEnd by rememberUpdatedState(onEnd)
    return this.pointerInput(enabled) {
        if (!enabled) return@pointerInput
        awaitEachGesture {
            val down = awaitFirstDown(requireUnconsumed = false)
            val startX = down.position.x
            val startY = down.position.y

            // 等待横向触摸阈值；若纵向先滚动或只是轻点，直接交给其他手势
            val slop: PointerInputChange? = awaitHorizontalTouchSlopOrCancellation(down.id) { change, _ ->
                change.consume()
            }
            if (slop == null) return@awaitEachGesture
            val slopChange: PointerInputChange = slop

            var dx = slopChange.position.x - startX
            var dy = slopChange.position.y - startY
            currentOnDrag(dx)

            // 速度采样：保留最近 ~120ms 的 (时间, x) 样本
            val samples = ArrayDeque<Pair<Long, Float>>()
            samples.add(down.uptimeMillis to startX)
            samples.add(slopChange.uptimeMillis to slopChange.position.x)

            while (true) {
                val event = awaitPointerEvent()
                val change = event.changes.firstOrNull { it.id == down.id } ?: break
                samples.add(change.uptimeMillis to change.position.x)
                while (samples.size > 2 && change.uptimeMillis - samples.first().first > 120L) {
                    samples.removeFirst()
                }
                if (!change.pressed) break
                dx = change.position.x - startX
                dy = change.position.y - startY
                change.consume()
                currentOnDrag(dx)
            }

            var velocityX = 0f
            val firstSample = samples.firstOrNull()
            val lastSample = samples.lastOrNull()
            if (firstSample != null && lastSample != null && lastSample.first > firstSample.first) {
                val dtSeconds = (lastSample.first - firstSample.first) / 1000f
                if (dtSeconds > 0f) {
                    velocityX = (lastSample.second - firstSample.second) / dtSeconds
                    // 方向需与总位移一致，否则视为甩回
                    if ((velocityX > 0f) != (dx > 0f)) velocityX = 0f
                }
            }
            currentOnEnd(dx, dy, velocityX)
        }
    }
}

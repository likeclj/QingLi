package com.likeclj.qinglicalendar.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import java.time.LocalDate

/**
 * 单行 / 多行自动缩小的文本 —— 对应 iOS SwiftUI 的
 * `.lineLimit(n).minimumScaleFactor(minScale)`：放不下时先缩小字号（不低于 minScale），仍放不下再省略。
 */
@Composable
fun AutoShrinkText(
    text: String,
    fontSize: TextUnit,
    color: Color,
    fontWeight: FontWeight,
    minScale: Float = 0.7f,
    maxLines: Int = 1,
    modifier: Modifier = Modifier,
    lineHeight: TextUnit = TextUnit.Unspecified,
    fontFamily: FontFamily? = null,
    textAlign: TextAlign? = null,
    letterSpacing: TextUnit = TextUnit.Unspecified
) {
    var scale by remember(text, fontSize) { mutableFloatStateOf(1f) }
    Text(
        text = text,
        modifier = modifier,
        color = color,
        fontSize = fontSize * scale,
        fontWeight = fontWeight,
        fontFamily = fontFamily,
        letterSpacing = if (letterSpacing == TextUnit.Unspecified) TextUnit.Unspecified else letterSpacing * scale,
        lineHeight = if (lineHeight == TextUnit.Unspecified) TextUnit.Unspecified else lineHeight * scale,
        textAlign = textAlign,
        maxLines = maxLines,
        softWrap = maxLines > 1,
        overflow = TextOverflow.Ellipsis,
        onTextLayout = { result ->
            val overflow = result.didOverflowWidth || result.didOverflowHeight || result.hasVisualOverflow
            if (overflow && scale > minScale) {
                val next = if (maxLines == 1) {
                    val needed = result.multiParagraph.intrinsics.maxIntrinsicWidth
                    val avail = result.layoutInput.constraints.maxWidth
                    if (needed > 0f && avail != Int.MAX_VALUE && avail > 0) {
                        scale * (avail / needed) * 0.985f
                    } else {
                        scale - 0.05f
                    }
                } else {
                    scale - 0.05f
                }
                scale = next.coerceAtLeast(minScale)
            }
        }
    )
}

/** 今日首页的小圆角胶囊（干支年、节日、调休提示） */
@Composable
fun Pill(
    text: String,
    foreground: Color,
    background: Color,
    fontWeight: FontWeight,
    modifier: Modifier = Modifier,
    fontSize: TextUnit = 13.sp
) {
    Box(
        modifier = modifier
            .clip(RoundedCornerShape(50))
            .background(background)
            .padding(horizontal = 10.dp, vertical = 4.dp)
    ) {
        Text(
            text = text,
            color = foreground,
            fontSize = fontSize,
            fontWeight = fontWeight,
            maxLines = 1,
            softWrap = false
        )
    }
}

/** 例：「2月5日」 */
fun monthDay(date: LocalDate): String = "${date.monthValue}月${date.dayOfMonth}日"

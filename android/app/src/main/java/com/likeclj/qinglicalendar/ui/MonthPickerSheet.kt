package com.likeclj.qinglicalendar.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material3.BottomSheetDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.likeclj.qinglicalendar.QingLiViewModel
import com.likeclj.qinglicalendar.ui.theme.QingLiTheme
import java.time.LocalDate

/**
 * 年月快速选择（点击月历顶栏「2026年」弹出）—— iOS `MonthPickerSheet.swift` 的 Compose 版：
 * 上 / 下一年圆形按钮 + 年份标题、4×3 月份网格（当前月珊瑚红实心）、「回到今天」胶囊。
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun MonthPickerSheet(vm: QingLiViewModel) {
    val colors = QingLiTheme.colors
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    ModalBottomSheet(
        onDismissRequest = { vm.showingMonthPicker = false },
        sheetState = sheetState,
        containerColor = colors.pageBackground,
        dragHandle = { BottomSheetDefaults.DragHandle(color = colors.primaryText.copy(alpha = 0.18f)) }
    ) {
        MonthPickerContent(vm)
    }
}

@Composable
private fun MonthPickerContent(vm: QingLiViewModel) {
    val colors = QingLiTheme.colors
    var year by remember { mutableIntStateOf(vm.displayedMonth.year) }
    val displayedYear = vm.displayedMonth.year
    val displayedMonthNumber = vm.displayedMonth.monthValue

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(top = 4.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 24.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            YearStepButton(
                icon = Icons.AutoMirrored.Filled.KeyboardArrowLeft,
                description = "上一年",
                onClick = { year -= 1 }
            )
            Spacer(Modifier.weight(1f))
            Text("${year}年", fontSize = 20.sp, fontWeight = FontWeight.Bold, color = colors.primaryText)
            Spacer(Modifier.weight(1f))
            YearStepButton(
                icon = Icons.AutoMirrored.Filled.KeyboardArrowRight,
                description = "下一年",
                onClick = { year += 1 }
            )
        }

        Spacer(Modifier.height(16.dp))

        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 24.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            for (row in 0..2) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    for (col in 0..3) {
                        val month = row * 4 + col + 1
                        val isSelected = year == displayedYear && month == displayedMonthNumber
                        MonthCell(
                            month = month,
                            isSelected = isSelected,
                            modifier = Modifier.weight(1f),
                            onClick = { pickMonth(vm, year, month) }
                        )
                    }
                }
            }
        }

        Spacer(Modifier.height(16.dp))

        Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
            Box(
                modifier = Modifier
                    .clip(RoundedCornerShape(50))
                    .background(colors.brandCoral.copy(alpha = 0.12f))
                    .clickable(role = Role.Button, onClick = { goToday(vm) })
                    .padding(horizontal = 18.dp, vertical = 8.dp)
            ) {
                Text("回到今天", fontSize = 14.sp, fontWeight = FontWeight.SemiBold, color = colors.brandCoral)
            }
        }

        Spacer(Modifier.height(14.dp))
    }
}

@Composable
private fun YearStepButton(icon: ImageVector, description: String, onClick: () -> Unit) {
    val colors = QingLiTheme.colors
    Box(
        modifier = Modifier
            .size(36.dp)
            .clip(CircleShape)
            .background(colors.secondarySystemFill)
            .clickable(role = Role.Button, onClickLabel = description, onClick = onClick),
        contentAlignment = Alignment.Center
    ) {
        Icon(
            imageVector = icon,
            contentDescription = description,
            tint = colors.primaryText,
            modifier = Modifier.size(20.dp)
        )
    }
}

@Composable
private fun MonthCell(month: Int, isSelected: Boolean, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val colors = QingLiTheme.colors
    Box(
        modifier = modifier
            .height(42.dp)
            .clip(RoundedCornerShape(10.dp))
            .background(if (isSelected) colors.brandCoral else colors.secondarySystemFill)
            .clickable(role = Role.Button, onClick = onClick),
        contentAlignment = Alignment.Center
    ) {
        Text(
            text = "${month}月",
            fontSize = 15.sp,
            fontWeight = if (isSelected) FontWeight.SemiBold else FontWeight.Normal,
            color = if (isSelected) Color.White else colors.primaryText
        )
    }
}

private fun pickMonth(vm: QingLiViewModel, year: Int, month: Int) {
    val first = LocalDate.of(year, month, 1)
    vm.displayedMonth = first
    val today = LocalDate.now()
    vm.selectedDate = if (today.year == year && today.monthValue == month) today else first
    vm.showingMonthPicker = false
}

private fun goToday(vm: QingLiViewModel) {
    val today = LocalDate.now()
    vm.actualToday = today
    vm.displayedMonth = today.withDayOfMonth(1)
    vm.selectedDate = today
    vm.showingMonthPicker = false
}

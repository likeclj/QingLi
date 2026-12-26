package com.likeclj.qinglicalendar

import androidx.activity.compose.BackHandler
import androidx.compose.animation.Crossfade
import androidx.compose.animation.core.tween
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LifecycleEventEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.likeclj.qinglicalendar.ui.MonthScreen
import com.likeclj.qinglicalendar.ui.TodayScreen
import com.likeclj.qinglicalendar.ui.rememberQingLiHaptics
import com.likeclj.qinglicalendar.ui.theme.QingLiTheme

/**
 * 清历 App 根组件：今日大字页 ⇄ 全屏月历，淡入淡出切换（0.22s）。
 * 打开 App 默认就是「今日」大字首页。
 */
@Composable
fun QingLiApp(vm: QingLiViewModel = viewModel()) {
    val dataVersion by vm.holidaySync.dataVersion.collectAsStateWithLifecycle()
    val haptics = rememberQingLiHaptics()

    LaunchedEffect(Unit) { vm.onAppStart() }
    // 回到前台：刷新日期 / 一言 + 节假日静默检查（与 iOS scenePhase == .active 一致）
    LifecycleEventEffect(Lifecycle.Event.ON_RESUME) { vm.onAppResume() }

    // Android 习惯：月历页按系统返回键回到今日
    BackHandler(enabled = vm.selectedTab == HomeTab.Month) {
        haptics.selection()
        vm.switchTab(HomeTab.Today)
    }

    QingLiTheme {
        Box(Modifier.fillMaxSize()) {
            Crossfade(
                targetState = vm.selectedTab,
                animationSpec = tween(220),
                label = "home-tab",
                modifier = Modifier.fillMaxSize()
            ) { tab ->
                when (tab) {
                    HomeTab.Today -> TodayScreen(
                        vm = vm,
                        dataVersion = dataVersion,
                        onOpenMonth = {
                            haptics.selection()
                            vm.openMonthFromToday()
                        },
                        onJumpToHoliday = { period ->
                            haptics.selection()
                            vm.jumpFromToday(period)
                        }
                    )
                    HomeTab.Month -> MonthScreen(
                        vm = vm,
                        dataVersion = dataVersion,
                        onSwitchToToday = {
                            haptics.selection()
                            vm.switchTab(HomeTab.Today)
                        }
                    )
                }
            }
        }
    }
}

package com.likeclj.qinglicalendar

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge

/**
 * 清历 —— 极简原生 Jetpack Compose 中国日历（月视图 · 农历 · 2027 法定节假日/调休 · 每日一言与宜忌）
 * 近乎零权限、纯只读：唯一权限 INTERNET 仅用于「一言」与 holiday-cn 节假日热更新（均走 HTTPS）。
 */
class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            QingLiApp()
        }
    }
}

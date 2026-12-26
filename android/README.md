# 清历 · Android（QingLiCalendar Android）

iOS **清历 v1.3.5 (build 10)** 的原生 Android 姊妹版 —— **Kotlin + Jetpack Compose + Material 3**，Gradle Kotlin DSL，JDK 17。
只做一件事：把日历看清楚。

**当前版本：1.0.0 (`versionCode = 1`) · 最低 Android 8.0 (API 26) · compileSdk / targetSdk 35 · 包名 `com.likeclj.qinglicalendar`**

- **纯原生 Kotlin + Jetpack Compose + Material 3**，零第三方网络 / 图片库（一言与节假日同步直接用 `HttpURLConnection` + `org.json`）
- **唯一权限 `android.permission.INTERNET`**（一言与 holiday-cn 节假日热更新均走 HTTPS）；不申请日历、通知、存储、定位、通讯录等任何权限，不收集任何数据（`allowBackup=false`，明文流量关闭）
  - 安装包里另有一条 `com.likeclj.qinglicalendar.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`，是 androidx.core 自动生成的 **signature 级自限权限**（只约束本应用自己的动态广播接收器），没有授权弹窗、用户不可见
- **浅色 / 深色自适应主题**：`Theme.kt` 与 iOS `Theme.swift` 逐项同色（今日页暖米纸 `#FAF7F2` / 黑曜 `#0E0E10`，月历纯白 / 纯黑）

## 功能（与 iOS v1.3.5 1:1 对齐）

### 1. 今日首页（启动默认页）
- **单行顶栏**：年月（如 `2026年12月`）· 滑离今天时出现的「回今天」小胶囊（带回转箭头图标）· 右侧「月历」入口
- **每日一言**：公开接口 `https://v1.hitokoto.cn/`（`encode=json&c=i&c=d&max_length=44`，仅取诗词 / 文学类、≤44 字）；连点换句时**断开上一请求并丢弃迟到结果**；离线 / 超时自动轮换 **16 句内置兜底诗**（与 iOS 版逐字一致），轻点可立即换一句
- **152sp（小屏 128sp）超大日号**：粗体等宽数字（`fontFeatureSettings = "tnum"`）+ 不可见「88」占位锁定行高，个位 / 两位数切换不上下跳动
  - 大字日号四态配色（v1.3.5）：法定放假日（休）→ **假日红** `#D9483B` / 深色 `#F06B5E`；调休补班日（班，即使落在周六 / 周日）→ **补班蓝** `#3B6E9C` / 深色 `#73A9DC`；不在法定安排内的普通周六 / 周日 → 同样假日红；普通工作日 → 主色
- **日期眉题**：`今日` / `昨天` / `明天` / `前天` / `后天`，更远弱化为 `N 天前 / N 天后`
- **星期 + 徽标**：`休`（珊瑚红）/ `班`（石板灰）/ `周末` / `工作日`；下方「农历 冬月十八」+ 干支生肖胶囊（如 `丙午马年`）+ 节日 / `XX调休上班` 胶囊（占位锁定高度，出现 / 消失不跳动）
- **宜 / 忌卡片**：单行双列、3 宜 3 忌，纯本地确定性生成（SplitMix64 + Fisher–Yates，与 iOS 版**同一天结果逐字相同**）；宜 `#2E7D5B` / 深 `#5CC296`，忌 `#B84336` / 深 `#EA7A6A`
- **下一个假期倒计时卡片**：假期名、日期范围（如 `1月1日 – 1月3日（3天）`）、调休上班日或「N年 · 放假 N 天」、右侧「N 天后 / 明天 / 假期中」；轻点跳到月历并定位到该假期；所有假期已结束时显示动态年份兜底文案
- **左右滑动切日期**：横向滑动（含轻甩）切前一天 / 后一天，带淡出 → 换日 → 滑入动画；大字日号、徽标、农历、宜忌、假期倒计时全部联动
- **原生轻震反馈**：`HapticFeedbackConstants.VIRTUAL_KEY`（滑日 / 点「回今天」/ 换一言）与 `CLOCK_TICK`（切页），无需振动权限

### 2. 全屏苹果风月历
- **单行三栏顶栏**：左「今日」珊瑚胶囊（点按回今日首页）· 中 大号粗体月份标题（如 `十二月`，纯展示、随滑动翻月自动变化）· 右 `2026年`（点按弹出年月快速选择）
- **周日起始网格**：星期栏 `日 一 二 三 四 五 六` + 0.5dp 发丝线；`BoxWithConstraints` 按周数均分剩余高度（5 / 6 周都恰好铺满），周与周之间 0.5dp 发丝线；整屏纯白（深色纯黑）
- **日期格**：顶部对齐 —— 日号（周末柔和灰 `#8E8E93`）→ 农历小字（初一显示月名如 `冬月`，下方 1.5dp 珊瑚红细线）→ 纯文字圆角胶囊标签（最多 3 枚，相邻月份淡化 55%）；**今天**包在 44dp 实心珊瑚红圆里、文字全白
- **四类胶囊**：法定放假（首日显示简称 `元旦/春节/清明/劳动/端午/中秋/国庆`，其余显示 `休`）· 调休 `班` · 二十四节气（Meeus 低精度天文公式按年计算，与 iOS 版同一公式）· 传统与常见节日（春节、元宵节、端午、七夕、中元、中秋、重阳节、腊八、除夕 + 元旦、情人节、妇女节、植树节、愚人节、劳动节、青年节、儿童节、教师节、国庆节、万圣夜、平安夜、圣诞节、母亲节、父亲节）；与假期同名的标签自动去重
- **左右滑动切换月份**：选中日期随翻月尽量保持日号（月底自动收缩）+ 轻震
- **年月选择弹层**（`ModalBottomSheet`）：‹ › 切换年份、4×3 月份网格（当前月珊瑚红实心）、「回到今天」胶囊
- Android 习惯：月历页按系统返回键回到今日

### 3. 法定节假日云端热更新（`HolidaySyncService`）
- 数据源开源项目 holiday-cn（国务院办公厅公告整理）：主源 `fastly.jsdelivr.net/gh/NateScarlet/holiday-cn@master/{year}.json`，备源 `raw.githubusercontent.com/NateScarlet/holiday-cn/master/{year}.json`
- 启动 / 回到前台时静默检查当年 + 次年（每年 24 小时节流、`inFlightYears` 防重、`User-Agent: QingLiCalendar-Android/1.0.0`），主源失败静默切备源，双源失败静默结束、次日再试
- **严格日期键校验**（`LocalDate.of` 拒绝 `2027-02-30` / `2027-13-01` 等会被宽松日历进位的非法日期）与空假期名过滤
- 缓存到 `context.filesDir/holiday_cache/holidays_cache_{year}.json`；按年份整年覆盖内置基线（先清该年旧索引再写入），离线照常使用缓存
- 解析 / 分段（`HolidayFeedParser`）与 iOS 版 `makePeriods` 同算法：同名连续放假日合成一段，调休上班日归到最近的假期段；`清明节→清明` 等名称归一

### 4. 农历与节气
- 农历基于 Android 平台自带的 ICU `android.icu.util.ChineseCalendar`（API 24+，自动处理闰月），与 iOS Foundation `Calendar(identifier: .chinese)` 同源
- **香港天文台（HKO）农历表修正**：ICU 用天文算法推算朔望，遇到朔 / 中气落在北京时间午夜前后数分钟时会把某些初一判早或判晚一天（1901–2100 共 11 个农历月）。最典型的是 **2027 年春节**：官方 / HKO / iOS 为 `2月6日 正月初一`（`2月5日 除夕`），ICU 会算成 `2月7日 初一`。`ChineseCalendarHelper` 内置了这份 HKO 修正表（1954、1955、1999、2012、2018、2027、2030、2070 月首错位 + 1917 / 1922 / 1987 闰月错位），保证与 iOS 清历和官方历书一致（2057 年那一个月现代天文学支持 ICU，不改）
- 2026、2027 年的 24 节气日期与官方一致（如 2027 立春 2 月 4 日、雨水 2 月 19 日、2026 冬至 12 月 22 日）

## 2027 年法定节假日数据（内置基线，可被云端同步整年覆盖）

| 假期 | 放假日期 | 天数 | 调休上班 |
| --- | --- | --- | --- |
| 元旦 | 1月1日 – 1月3日 | 3 天 | — |
| 春节 | 2月5日（除夕）– 2月13日 | 9 天 | 1月31日、2月14日 |
| 清明 | 4月3日 – 4月5日 | 3 天 | — |
| 劳动节 | 5月1日 – 5月5日 | 5 天 | 5月8日 |
| 端午 | 6月9日 | 1 天 | — |
| 中秋 | 9月15日 | 1 天 | — |
| 国庆 | 10月1日 – 10月7日 | 7 天 | 9月26日、10月9日 |

> 2028 年及以后由 `HolidaySyncService` 每年自动静默拉取 holiday-cn 的 `{年份}.json`，按年份整年覆盖；内置 2027 基线仅作离线兜底。

## 构建与安装

### 本地构建（需要 JDK 17 + Android SDK Platform 35 + Build-Tools 35.0.0）

```bash
cd android
./gradlew assembleRelease
# 产物：app/build/outputs/apk/release/app-release.apk
```

### 云端构建（GitHub Actions）

仓库根目录工作流 `.github/workflows/build-android-apk.yml`：

1. 触发：`push` 到 `main` 且改动 `android/**` 或工作流文件本身；或在 Actions 页面手动 `Run workflow`
2. 运行环境 `ubuntu-latest`：`actions/setup-java@v4`（Temurin JDK 17）→ `android-actions/setup-android@v3` → `sdkmanager` 安装 `platforms;android-35`、`build-tools;35.0.0` → `gradle/actions/setup-gradle@v4`
3. `./gradlew --no-daemon assembleRelease` 构建 **已签名** 的 release APK（见下）
4. 复制为 `QingLiCalendar-v1.0.0-android.apk` 并上传为 Actions artifact `QingLiCalendar-v1.0.0-android-apk`（保留 30 天）

下载产物：

```bash
gh run download -R likeclj/QingLi -n QingLiCalendar-v1.0.0-android-apk -D downloads
```

### 签名说明（为什么下载即可安装）

Android 要求 APK 必须签名才能安装。本工程 `release` 构建类型复用 Gradle 自动生成的 **debug 证书**（`signingConfig = signingConfigs.getByName("debug")`）签名（APK Signature Scheme v2），**无需在仓库或 CI 里配置任何密钥**；代价是证书固定为本机 / runner 的 debug 证书，不能上架应用商店（自用安装没问题）。`isMinifyEnabled = false`，不启用 R8，避免混淆带来的隐性风险。

### 安装

把 `QingLiCalendar-v1.0.0-android.apk` 传到手机（下载 / 微信文件 / 数据线皆可）→ 点开 → 允许「安装未知应用」→ 安装。Android 8.0 (API 26) 及以上通用。

## 目录结构

```
android/
├── app/
│   ├── build.gradle.kts                  app 模块（AGP 8.7.3 · Kotlin 2.0.21 · Compose BOM 2024.12.01）
│   └── src/main/
│       ├── AndroidManifest.xml           仅 INTERNET 权限；allowBackup=false；usesCleartextTraffic=false
│       ├── java/com/likeclj/qinglicalendar/
│       │   ├── MainActivity.kt           入口（edge-to-edge）
│       │   ├── QingLiApp.kt              根组件：今日 ⇄ 月历淡入淡出
│       │   ├── QingLiViewModel.kt        界面状态 + 一言加载 + 页面定位
│       │   ├── model/CalendarModels.kt   LunarDate / DayTag / HolidayInfo / HolidayPeriod
│       │   ├── data/
│       │   │   ├── ChineseCalendarHelper.kt  农历（ICU + HKO 修正）、节日、节气、节假日规则
│       │   │   ├── DailyAlmanacHelper.kt     每日宜忌（SplitMix64，与 iOS 同结果）
│       │   │   ├── HitokotoService.kt        一言客户端 + 16 句兜底
│       │   │   ├── HolidaySyncService.kt     holiday-cn 同步 + 缓存
│       │   │   └── HolidayFeedParser.kt      holiday-cn JSON 解析 / 分段（纯函数）
│       │   └── ui/
│       │       ├── theme/Theme.kt        清历配色：与 iOS Theme.swift 逐项同色
│       │       ├── TodayScreen.kt        今日首页（一言 / 大字 / 宜忌 / 假期倒计时 / 滑动切日）
│       │       ├── MonthScreen.kt        全屏月历（三栏顶栏 / 周行网格 / 滑动翻月）
│       │       ├── DayCell.kt            日期格 + 纯文字胶囊
│       │       ├── MonthPickerSheet.kt   年月选择弹层
│       │       ├── Components.kt         AutoShrinkText（minimumScaleFactor 等价）、Pill
│       │       ├── SwipeGesture.kt       横向滑动识别器
│       │       ├── Haptics.kt            原生轻震
│       │       └── Icons.kt              「回今天」回转箭头矢量
│       └── res/                          字符串 / 颜色 / 主题 / 自适应 + 传统启动图标
├── gradle/wrapper/                       Gradle 8.9 wrapper
├── tools/make_icons.py                   由 iOS AppIcon-1024 生成各密度图标
├── .gitignore
└── README.md
```

## 技术栈

| 项 | 版本 |
| --- | --- |
| Kotlin | 2.0.21（Compose Compiler 插件同版本） |
| Android Gradle Plugin | 8.7.3 |
| Gradle | 8.9（wrapper） |
| JDK | 17 |
| compileSdk / targetSdk / minSdk | 35 / 35 / 26（Android 8.0+） |
| Compose BOM | 2024.12.01（Compose 1.7.x · Material3 1.3.x） |
| activity-compose / core-ktx / lifecycle | 1.9.3 / 1.15.0 / 2.8.7 |
| kotlinx-coroutines-android | 1.9.0 |

## 与 iOS 版的功能对照（有意差异）

- 平台差异：月历页的「年月选择」用 Material 3 `ModalBottomSheet` 呈现（iOS 为 `.medium` sheet）；系统返回键在月历页回到今日（iOS 无硬件返回键）
- 一言 / 节假日同步的 `User-Agent` 为 `QingLiCalendar-Android/1.0.0`（iOS 为 `QingLiCalendar/1.3.5 (iOS)`）
- 所有文案、配色、计算规则、交互（滑动切日、滑动翻月、占位防跳动、轻震、HKO 农历修正）均按 iOS 清历 v1.3.5 对齐

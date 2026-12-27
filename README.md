# 今朝 · QingLiCalendar

极简、专注、零权限的原生 SwiftUI 中国日历 App。只做一件事：把日历看清楚。

**当前版本：1.4.1 (12) · 最低系统 iOS 14.0+**（iPhone 与 iPad 通用，浅色 / 深色自适应）

- **纯原生 SwiftUI**，零第三方依赖，零权限申请（不申请通知、定位、通讯录等任何权限，也不收集任何数据）
- **今日首页（152pt 超大日号）**：
  - **大字日号配色（v1.3.5）**：**法定节假日与周六周日 = 假日红** `holidayRed`（浅色 `#D9483B` / 深色 `#F06B5E`），**调休补班日（「班」，即使落在周六 / 周日）= 补班蓝** `makeupBlue`（浅色 `#3B6E9C` / 深色 `#73A9DC`），**普通工作日 = 系统主色** `.primary` 原样；小屏（高度 < 700pt）自动收到 128pt
  - **左右滑动切日期（v1.3.2）**：左滑看明天、右滑看昨天，大字日号、星期 / 休班徽标、农历、节日胶囊、每日宜忌与下一个假期倒计时全部跟着 `displayedDate` 实时联动；滑离今天时左上角出现「回今天」小胶囊一键回到今天
  - **排版稳态（v1.3.4）**：大字日号用不可见「88」占位锁定行高 + 等宽数字（`Font.monospacedDigit`），个位（1–9）与两位（10–31）日号切换不上下跳动；农历下方的「年干支 + 节日 / 调休」胶囊行也有同字号占位锁定高度，节日胶囊出现或消失时下方内容不跳动
  - **每日一言**：首页上方每天打开都换一句的一言短句（公开接口 `v1.hitokoto.cn`，仅取诗词 / 文学类、≤44 字；HTTPS 直连，不进任何 ATS 例外），轻点可立即换一句；离线或超时自动轮换内置兜底诗句，永不为空
  - **每日宜忌**：首页「干支年」下方并排的「宜 / 忌」双列卡片，每天 3 宜 3 忌；纯本地确定性地按公历年月日生成，同一天永远一致且宜忌互不重叠。宜用玉青（#2E7D5B，深色 #5CC296）、忌用砖红（#B84336，深色 #EA7A6A），徽标与文字同色区分
  - **下一个假期倒计时卡片**：显示假期名、日期范围、天数 / 调休上班日与「N 天后 / 明天 / 假期中」，轻点跳到月历并定位到该假期
- **桌面小组件（v1.4.0 · WidgetKit · 仅小号 `systemSmall`）**：与今日首页同一套暖米纸底（浅 `#FAF7F2` / 深 `#0E0E10`）与东方极简排版——**66pt 圆体大字日号是绝对主角**（等宽数字，`minimumScaleFactor(0.7)`），配色与首页 v1.3.5 完全一致：法定节假日与周末假日红 `holidayRed`、调休补班蓝 `makeupBlue`、普通工作日主色 `.primary`；顶行左侧「12月 · 周六」，右侧状态徽标胶囊（`休` 实心珊瑚 / `班` 石板蓝 / `周末` 淡珊瑚 / `工作日` 淡灰）；底行左侧农历（`冬月十八`）+ 右侧下一个假期倒计时胶囊（`元旦 6天` / `元旦 明天` / `假期中`）；点按小组件直接打开今朝；时间线一次给出今天 / 明天 / 后天三个午夜条目，即使刷新被限流也会在 00:00 准时翻日，并在下一个午夜请求刷新。iOS 17+ 使用 `.containerBackground(for: .widget)`，iOS 14–16 退回 `.background` + 16pt 内边距；**不依赖 App Group 等任何 entitlement**（纯 Swift 日历计算直接编入扩展），TrollStore / AltStore / SideStore / Sideloadly 重签不会多出额外授权
- **全屏苹果风月历（v1.3.0 起，v1.3.3 定稿顶栏）**：整屏纯白（深色纯黑）无卡片容器；顶栏是单行三栏 `ZStack`——**左**「今日」珊瑚色胶囊（点按回到今日首页）· **中** 大号粗体月份标题（如「十二月」，纯展示文字、不响应点按，随左右滑动翻月自动变化）· **右**「2026年」（点按弹出年月快速选择）；星期栏 `日 一 二 三 四 五 六`（周日起始）下方一道 0.5pt 发丝线；`GeometryReader` 按周数均分剩余高度，所有 5 / 6 周行铺满整屏到底部安全区，周与周之间 0.5pt 发丝线；支持左右滑动切换月份，选中日期随翻月尽量保持日号
- **日期格（顶部对齐，无角标、标签内无图标）**：大号粗体日号（周末柔和灰 #8E8E93）+ 农历小字；农历初一显示月名（冬月 / 腊月 / 正月…），月名下方一道 1.5pt 珊瑚红细线；**今天** = 实心珊瑚红圆（44pt）包住白色日号 + 白色农历；相邻月份日期淡化
- **纯文字圆角胶囊标签**（4pt 圆角、10pt、最多 3 枚，相邻月份淡化 55%）：法定放假（浅珊瑚底 #FFE4E1 / 珊瑚红字 #D9483B，深色 #4A2220 / #F57B6F）：首日显示节日简称（元旦 / 春节 / 清明 / 劳动 / 端午 / 中秋 / 国庆），其余放假日显示「休」；调休上班（淡蓝底 #E1ECF5 / 石板蓝字 #3B6E9C，深色 #1E3245 / #7FB4E6）：「班」；二十四节气（玫瑰粉底 #FCE8EC / 玫红字 #C94A61，深色 #44252B / #F28A9C）：小寒、大寒、立春 … 冬至，内置低精度天文公式按年计算；传统与常见节日（淡紫底 #EFE5FA / 紫字 #7B4BB7，深色 #342847 / #C4A0F2）：春节、元宵节、端午、七夕、中元、中秋、重阳节、腊八、除夕，以及元旦、情人节、妇女节、植树节、愚人节、劳动节、青年节、儿童节、教师节、国庆节、万圣夜、平安夜、圣诞节、母亲节、父亲节
- **克制的原生触感反馈（v1.3.4）**：`UIImpactFeedbackGenerator(style: .light)` / `UISelectionFeedbackGenerator`（iOS 10+，零权限，无 Taptic Engine 的机器自动静默降级）——首页滑动**真的换了一天**或点「回今天」、月历滑动**真的翻了一月**、轻点一言换一句 → 一记 `light` 轻震；点「今日」/「月历」切换页面 → 一记极轻的 `selection` 选择震感
- **农历**：基于 Foundation 原生 `Calendar(identifier: .chinese)`（自动处理闰月）
- **节假日云端热更新**：自动从开源 holiday-cn（国务院办公厅公告整理，jsDelivr 主源 + GitHub 备源）静默同步当年与次年数据，按年份整年覆盖内置基线；缓存于 `Application Support/HolidayCache/`，离线照常可用；2028、2029… 一发布自动生效，无需重新打包（同步在后台静默进行）
- **iOS 14.0 兼容**：全程未使用 iOS 15+ 专属 API（`Color(uiColor:)`、`presentationDetents` 均带 `#available` 守卫；`@Environment(\.dismiss)` 用 `presentationMode` 替代；数字等宽用 iOS 13+ 的 `Font.monospacedDigit()`；小组件的 `.containerBackground(for: .widget)` 带 `#available(iOSApplicationExtension 17.0, *)` 守卫，iOS 14–16 退回 `.background`）
- 支持浅色 / 深色模式、iPhone 与 iPad

## 2027 年法定节假日数据

数据来源：国务院办公厅关于 2027 年部分节假日安排的通知（国办发明电〔2026〕10 号，2026-11-05 发布），与 `likeclj/Other` 仓库 `moyu-calendar-qx.js` 中已核对的数据一致。全部集中在 `Sources/Models/ChineseCalendarHelper.swift`：

| 假期 | 放假日期 | 天数 | 调休上班 |
| --- | --- | --- | --- |
| 元旦 | 1月1日 – 1月3日 | 3 天 | — |
| 春节 | 2月5日（除夕）– 2月13日 | 9 天 | 1月31日、2月14日 |
| 清明 | 4月3日 – 4月5日 | 3 天 | — |
| 劳动节 | 5月1日 – 5月5日 | 5 天 | 5月8日 |
| 端午 | 6月9日 | 1 天 | — |
| 中秋 | 9月15日 | 1 天 | — |
| 国庆 | 10月1日 – 10月7日 | 7 天 | 9月26日、10月9日 |

> 2028 年及以后的放假安排由 `HolidaySyncService` 在每年 10–12 月自动静默拉取 holiday-cn 的 `{年份}.json`（主源 `fastly.jsdelivr.net/gh/NateScarlet/holiday-cn@master/{年份}.json`，备源 `raw.githubusercontent.com/NateScarlet/holiday-cn/master/{年份}.json`），成功后按年份整年覆盖内置基线；两个源都失败（如次年尚未发布）则静默跳过、次日再试。内置的 2027 基线仅作为离线兜底保留在 `ChineseCalendarHelper.builtInPeriods`。

## 云端打包未签名 IPA

仓库内置 GitHub Actions 工作流 `.github/workflows/build-ipa.yml`：

1. 运行环境 `macos-latest`，用 `brew install xcodegen` 安装 XcodeGen
2. `xcodegen generate` 由 `project.yml` 生成 `QingLiCalendar.xcodeproj`
3. `xcodebuild` 以 `iphoneos` SDK、Release 配置构建，关闭签名：
   `CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""`（主 App 通过「Embed App Extensions」自动嵌入 `PlugIns/QingLiWidget.appex`）
4. 把 `QingLiCalendar.app`（含 `PlugIns/QingLiWidget.appex`）放进 `Payload/` 并压缩为 `QingLiCalendar-unsigned.ipa`
5. 上传为 Actions artifact `QingLiCalendar-unsigned-ipa`（保留 30 天）

触发方式：推送到 `main`，或在 Actions 页面手动 `Run workflow`。

下载产物：

```bash
gh run download -R likeclj/QingLi -n QingLiCalendar-unsigned-ipa -D downloads
```

## 安装未签名 IPA

产物是**未签名**的 `.ipa`（没有开发者证书签名），不能直接「双击安装」，需要下面任一方式：

### 1. TrollStore（推荐，无需 Apple ID）

适用于支持 TrollStore 的系统版本（如 iOS 14.0–16.6.1、17.0 等，以 TrollStore 官网兼容列表为准）：

1. 先把 `QingLiCalendar-unsigned.ipa` 传到手机（AirDrop、文件 App、Safari 下载等）
2. 用 TrollStore 打开：`TrollStore → + → 选择 ipa`，或直接在「文件」中分享到 TrollStore
3. 安装后为一个永不过期的正式 App（TrollStore 使用系统级权限安装，不需要重签）

### 2. AltStore / SideStore / Sideloadly（用你自己的 Apple ID 重签）

这类工具会自动用你的 Apple ID 对未签名 IPA 重新签名后安装（免费账号有效期 7 天，到期需刷新）：

- **AltStore**（需要电脑装 AltServer，同一 Wi-Fi 下刷新）：AltStore 的 `My Apps → +` 选择 ipa
- **SideStore**（免电脑安装 AltStore 同类工具，需配合 WireGuard / StosVPN）
- **Sideloadly**（Windows / macOS 桌面工具）：把 ipa 拖进去，填 Apple ID，点 Start 安装
- 也可以直接用 Xcode：`File → Open` 不行，需要自签证书；更简单的是在电脑上 `xcodebuild` 时设置 `DEVELOPMENT_TEAM` 用自己账号重签

> 免费 Apple ID 签名有效期 7 天、最多同时 3 个自签 App；付费开发者账号 1 年。

## 项目结构

```
QingLiCalendar/
├── project.yml                          # XcodeGen 工程描述（iOS 14.0，Swift 5，MARKETING_VERSION 1.4.1 / build 12；App + QingLiWidget 扩展两个 target）
├── .github/workflows/build-ipa.yml      # macOS 云端打包未签名 IPA
├── Widget/
│   └── QingLiWidget.swift               # 桌面小组件（WidgetKit · systemSmall）：时间线（今天 / 明天 / 后天午夜 + 下个 00:00 刷新）、当日数据、大字日号视图、iOS 17+ containerBackground 适配
├── Sources/
│   ├── QingLiCalendarApp.swift          # @main 入口
│   ├── Models/
│   │   ├── CalendarModels.swift         # HolidayInfo / HolidayPeriod / Calendar 扩展
│   │   ├── ChineseCalendarHelper.swift  # 农历、二十四节气、传统/常见节日、法定节假日/调休与日期格标签
│   │   ├── HolidaySyncService.swift     # holiday-cn 节假日云端热更新（24h 节流 + 本地缓存）
│   │   ├── DailyAlmanacHelper.swift     # 每日宜 / 忌（纯本地、按日期确定性生成）
│   │   └── HitokotoService.swift        # 公开一言 API 客户端 + 内置兜底句
│   └── Views/
│       ├── Theme.swift                  # 配色（珊瑚红 #D9483B、假日红 浅 #D9483B / 深 #F06B5E、补班蓝 浅 #3B6E9C / 深 #73A9DC、宜玉青 #2E7D5B、忌砖红 #B84336 等）
│       ├── Haptics.swift                # 克制的原生触感反馈（light / selection，零权限）
│       ├── ContentView.swift            # 全屏月历：单行三栏顶栏（左 今日 · 中 月份纯展示 · 右 年份选年月）+ 星期栏 + 全高周行网格 + 滑动翻月
│       ├── TodayView.swift              # 今日首页：一言 + 超大日号（152pt，节假日与周末假日红 / 调休补班蓝）+ 农历 + 紧凑宜忌条 + 假期倒计时 + 左右滑切日期
│       ├── DayCell.swift                # 日期格子（顶部对齐：日号 / 农历 / 纯文字胶囊标签；今日珊瑚红圆）
│       ├── MonthPickerSheet.swift       # 年月选择弹层
│       └── HolidayListView.swift        # 节假日列表组件（月历页已改为日期格直接标注，暂未展示）
├── Assets.xcassets/
│   ├── AppIcon.appiconset/              # 1024×1024 单尺寸 App 图标
│   └── AccentColor.colorset/            # 珊瑚红 #D9483B（深色模式更亮一档）
└── tools/make_icon.py                   # 用 Pillow 生成 App 图标
```

## 本地构建（macOS，可选）

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project QingLiCalendar.xcodeproj -scheme QingLiCalendar \
  -configuration Release -sdk iphoneos -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build
```

Bundle ID：`com.likeclj.qinglicalendar`（小组件扩展 `com.likeclj.qinglicalendar.widget`） · 显示名称：今朝 · 版本 1.4.1 (12) · 最低系统 iOS 14.0

## 更新记录

- **v1.4.1 (12)**：App 显示名称改为「今朝」（主 App 与小组件 `CFBundleDisplayName`、Widget 图库名称同步更新；Bundle ID 不变，可覆盖安装）；App 图标换新——暖陶质感 3D 日历（珊瑚红顶栏 + 暖米白浮雕日历，满幅居中，1024×1024 不透明 RGB PNG）；版本号升至 1.4.1 (12)；一言 / 节假日同步 `User-Agent` 升至 `QingLiCalendar/1.4.1 (iOS)`；其余功能与 v1.4.0 一致
- **v1.4.0 (11)**：新增桌面小组件 `清历Widget`（`com.likeclj.qinglicalendar.widget`，WidgetKit，**目前只做小号 `systemSmall`**）：暖米纸 / 深色自适应底上的 66pt 圆体大字日号（节假日与周末假日红、调休补班蓝、普通工作日主色，与首页同一口径）+ 顶行「12月 · 周六」与状态徽标（休 / 班 / 周末 / 工作日）+ 底行农历与下一个假期倒计时胶囊（元旦 6天 / 明天 / 假期中）；时间线含今天 / 明天 / 后天三个午夜条目并在 00:00 请求刷新；iOS 17+ 用 `containerBackground(for: .widget)`、iOS 14–16 退回 `.background`；共享纯 Swift 日历计算直接编入扩展，**零 App Group、零新增 entitlement、零新增权限**；主 App 自动嵌入 `PlugIns/QingLiWidget.appex`；一言 / 节假日同步 `User-Agent` 升至 1.4.0
- **v1.3.5 (10)**：首页 152pt 大字日号普通周六 / 周日也改为假日红（与法定节假日同色；调休补班日即使落在周末仍为补班蓝，普通工作日保持系统主色）；顺手审计加固：一言连点时取消上一请求避免并发堆积；节假日云端 JSON 解析严格校验日期键（拒绝非法日期），杜绝脏数据；兜底句不再裸下标；一言 / 节日同步的 `User-Agent` 升至 1.3.5
- **v1.3.4 (9)**：首页 152pt 大字日号按法定状态着色——法定节假日红色、调休补班蓝色、其余保持原色不变（浅 / 深色两套自适应色值）；加入克制的原生轻震反馈（滑日 / 滑月 / 回今天 / 换一言 / 切页）；大字与节日胶囊行占位锁定行高 + 等宽数字，消除个位 / 两位日号与胶囊出现消失时的纵向跳动；README 同步到当前版本
- **v1.3.3 (8)**：月历顶栏收成单行三栏——左「今日」胶囊 · 中 月份纯展示文字 · 右 年份点按选年月
- **v1.3.2 (7)**：首页左右滑动切日期（「回今天」、宜忌 / 假期倒计时随日期联动）；最低系统降至 iOS 14.0
- **v1.3.1 (6)**：去掉月历右上角年份翻月整块；周行严格均分剩余高度
- **v1.3.0 (5)**：全屏苹果风月历
- **v1.2.1 (4)**：宜忌收紧单行条、恢复 152pt 大字
- **v1.2.0 (3)**：每日一言与每日宜忌
- **v1.1.0 (2)**：暖米纸感新图标与大字今日首页
- **v1.0.0 (1)**：首个版本

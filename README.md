# 清历 · QingLiCalendar

极简、专注、零权限的原生 SwiftUI 中国日历 App。只做一件事：把日历看清楚。

- **纯原生 SwiftUI**，零第三方依赖，零权限申请（不申请通知、定位、通讯录等任何权限，也不收集任何数据）
- **每日一言**：首页上方每天打开都换一句的一言短句（公开接口 `v1.hitokoto.cn`，仅取诗词 / 文学类、≤44 字；HTTPS 直连，不进任何 ATS 例外），轻点可立即换一句；离线或超时自动轮换内置兜底诗句，永不为空
- **每日宜忌**：首页「丙午马年」下方并排的「宜 / 忌」双列卡片，每天 3 宜 3 忌；纯本地确定性地按公历年月日生成，同一天永远一致且宜忌互不重叠。宜用玉青（#2E7D5B）、忌用砖红（#B84336），徽标与文字同色区分
- **全屏苹果风月历（v1.3.1）**：整屏纯白（深色纯黑）无卡片容器；顶部只有左侧 `‹ 今日` 返回今日首页，下方大号粗体月份标题（如「十二月」），轻点打开年月选择（v1.3.1 起去掉了右上角 `2026年 ‹ ›` 整块，翻月用左右滑动或点月份标题）；星期栏 `日 一 二 三 四 五 六`（周日起始）下方一道 0.5pt 发丝线；`GeometryReader` 按周数均分剩余高度，所有 5 / 6 周行铺满整屏到底部安全区，周与周之间 0.5pt 发丝线；支持左右滑动切换月份
- **日期格（顶部对齐，无角标、标签内无图标）**：大号粗体日号（周末柔和灰 #8E8E93）+ 农历小字；农历初一显示月名（冬月 / 腊月 / 正月…），月名下方一道 1.5pt 珊瑚红细线；**今天** = 实心珊瑚红圆（44pt）包住白色日号 + 白色农历；相邻月份日期淡化
- **纯文字圆角胶囊标签**（4pt 圆角、10pt、最多 3 枚，相邻月份淡化 55%）：
  - 法定放假（浅珊瑚底 #FFE4E1 / 珊瑚红字 #D9483B，深色 #4A2220 / #F57B6F）：首日显示节日简称（元旦 / 春节 / 清明 / 劳动 / 端午 / 中秋 / 国庆），其余放假日显示「休」
  - 调休上班（淡蓝底 #E1ECF5 / 石板蓝字 #3B6E9C，深色 #1E3245 / #7FB4E6）：「班」
  - 二十四节气（玫瑰粉底 #FCE8EC / 玫红字 #C94A61，深色 #44252B / #F28A9C）：小寒、大寒、立春 … 冬至，内置低精度天文公式按年计算
  - 传统与常见节日（淡紫底 #EFE5FA / 紫字 #7B4BB7，深色 #342847 / #C4A0F2）：春节、元宵节、端午、七夕、中元、中秋、重阳节、腊八、除夕，以及元旦、情人节、妇女节、植树节、愚人节、劳动节、青年节、儿童节、教师节、国庆节、万圣夜、平安夜、圣诞节、母亲节、父亲节
- **农历**：基于 Foundation 原生 `Calendar(identifier: .chinese)`（自动处理闰月）
- **节假日云端热更新**：自动从开源 holiday-cn（国务院办公厅公告整理，jsDelivr 主源 + GitHub 备源）静默同步当年与次年数据，按年份整年覆盖内置基线；缓存于 `Application Support/HolidayCache/`，离线照常可用；2028、2029… 一发布自动生效，无需重新打包（月历页不再显示同步页脚，同步在后台静默进行）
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
   `CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""`
4. 把 `QingLiCalendar.app` 放进 `Payload/` 并压缩为 `QingLiCalendar-unsigned.ipa`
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
├── project.yml                          # XcodeGen 工程描述（iOS 16.0，Swift 5）
├── .github/workflows/build-ipa.yml      # macOS 云端打包未签名 IPA
├── Sources/
│   ├── QingLiCalendarApp.swift          # @main 入口
│   ├── Models/
│   │   ├── CalendarModels.swift         # HolidayInfo / HolidayPeriod / Calendar 扩展
│   │   ├── ChineseCalendarHelper.swift  # 农历、二十四节气、传统/常见节日、法定节假日/调休与日期格标签
│   │   ├── HolidaySyncService.swift     # holiday-cn 节假日云端热更新（24h 节流 + 本地缓存）
│   │   ├── DailyAlmanacHelper.swift     # 每日宜 / 忌（纯本地、按日期确定性生成）
│   │   └── HitokotoService.swift        # 公开一言 API 客户端 + 内置兜底句
│   └── Views/
│       ├── Theme.swift                  # 配色（珊瑚红 #D9483B、假期红 #F06B5E、调班蓝 #3B6E9C、宜玉青 #2E7D5B、忌砖红 #B84336 等）
│       ├── ContentView.swift            # 全屏月历：顶栏（‹ 今日 / 年份翻月 / 大号月份标题）+ 星期栏 + 全高周行网格 + 滑动翻月
│       ├── TodayView.swift              # 今日首页：一言 + 超大日号（152pt）+ 农历 + 紧凑宜忌条 + 假期倒计时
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

Bundle ID：`com.likeclj.qinglicalendar` · 显示名称：清历 · 版本 1.3.1 (6) · 最低系统 iOS 16.0

import SwiftUI
import UIKit

extension Color {
    /// iOS 14 兼容的 UIColor → Color 桥接。
    /// `Color(uiColor:)` 从 iOS 15 才开始提供；iOS 14 用旧的 `Color(_ color: UIColor)`（iOS 13+）。
    init(ui uiColor: UIColor) {
        if #available(iOS 15.0, *) {
            self.init(uiColor: uiColor)
        } else {
            self.init(uiColor)
        }
    }

    /// 品牌珊瑚红 #D9483B（与 AccentColor 资产一致）
    static let brandCoral = Color(red: 0xD9 / 255.0, green: 0x48 / 255.0, blue: 0x3B / 255.0)
    /// 「休」徽标 / 假期强调色
    static let offDayCoral = Color(red: 0xE0 / 255.0, green: 0x4F / 255.0, blue: 0x42 / 255.0)
    /// 「班」徽标 / 调休弱化色
    static let makeupSlate = Color(red: 0x6B / 255.0, green: 0x72 / 255.0, blue: 0x80 / 255.0)

    /// 卡片底色（浅色为白，深色为 #1C1C1E）
    static let cardBackground = Color(ui: .secondarySystemGroupedBackground)
    /// 页面底色
    static let pageBackground = Color(ui: .systemGroupedBackground)

    // MARK: - 今日首页（暖米纸感 · 东方极简）

    /// 今日首页底色：浅色暖米纸 #FAF7F2，深色黑曜 #0E0E10
    static let todayBackground = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x0E / 255.0, green: 0x0E / 255.0, blue: 0x10 / 255.0, alpha: 1)
        }
        return UIColor(red: 0xFA / 255.0, green: 0xF7 / 255.0, blue: 0xF2 / 255.0, alpha: 1)
    })

    /// 今日首页卡片底色：浅色暖白 #FFFDF9，深色 #1A1A1D
    static let todayCard = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x1A / 255.0, green: 0x1A / 255.0, blue: 0x1D / 255.0, alpha: 1)
        }
        return UIColor(red: 0xFF / 255.0, green: 0xFD / 255.0, blue: 0xF9 / 255.0, alpha: 1)
    })

    /// 今日首页卡片描边：浅色米纸线 #EAE2D6，深色 8% 白
    static let todayCardBorder = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor.white.withAlphaComponent(0.08)
        }
        return UIColor(red: 0xEA / 255.0, green: 0xE2 / 255.0, blue: 0xD6 / 255.0, alpha: 1)
    })

    /// 今日宜：温润玉青 #2E7D5B（深色模式提亮为 #5CC296）
    static let almanacSuitable = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x5C / 255.0, green: 0xC2 / 255.0, blue: 0x96 / 255.0, alpha: 1)
        }
        return UIColor(red: 0x2E / 255.0, green: 0x7D / 255.0, blue: 0x5B / 255.0, alpha: 1)
    })

    /// 今日忌：沉稳砖红 #B84336（深色模式提亮为 #EA7A6A）
    static let almanacAvoid = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0xEA / 255.0, green: 0x7A / 255.0, blue: 0x6A / 255.0, alpha: 1)
        }
        return UIColor(red: 0xB8 / 255.0, green: 0x43 / 255.0, blue: 0x36 / 255.0, alpha: 1)
    })

    /// 月历格子：法定放假日标记（朱疹红 #D9483B，深色模式 #F06B5E）
    static let holidayRed = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0xF0 / 255.0, green: 0x6B / 255.0, blue: 0x5E / 255.0, alpha: 1)
        }
        return UIColor(red: 0xD9 / 255.0, green: 0x48 / 255.0, blue: 0x3B / 255.0, alpha: 1)
    })

    /// 月历格子：调休上班日标记（石板蓝 #3B6E9C，深色模式 #73A9DC）
    static let makeupBlue = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x73 / 255.0, green: 0xA9 / 255.0, blue: 0xDC / 255.0, alpha: 1)
        }
        return UIColor(red: 0x3B / 255.0, green: 0x6E / 255.0, blue: 0x9C / 255.0, alpha: 1)
    })

    /// 底部悬浮切换器底色
    static let tabSwitcherBackground = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x1C / 255.0, green: 0x1C / 255.0, blue: 0x1E / 255.0, alpha: 0.96)
        }
        return UIColor(red: 0xFF / 255.0, green: 0xFD / 255.0, blue: 0xF9 / 255.0, alpha: 0.96)
    })

    /// 底部悬浮切换器描边
    static let tabSwitcherBorder = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor.white.withAlphaComponent(0.08)
        }
        return UIColor(red: 0xEA / 255.0, green: 0xE2 / 255.0, blue: 0xD6 / 255.0, alpha: 1)
    })

    // MARK: - 月历（v1.3.0 全屏苹果风）

    /// 月历整屏底色：浅色纯白 #FFFFFF，深色纯黑 #000000
    static let monthBackground = Color(ui: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor.black : UIColor.white
    })

    /// 月历细线：星期栏下方与周与周之间的 0.5pt 发丝线
    static let monthHairline = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor.white.withAlphaComponent(0.14)
        }
        return UIColor(red: 0xD1 / 255.0, green: 0xD1 / 255.0, blue: 0xD6 / 255.0, alpha: 1)
    })

    /// 月历周末日号（周六 / 周日）：柔和灰 #8E8E93
    static let monthWeekendText = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor.white.withAlphaComponent(0.52)
        }
        return UIColor(red: 0x8E / 255.0, green: 0x8E / 255.0, blue: 0x93 / 255.0, alpha: 1)
    })

    /// 月历胶囊：法定放假日（浅 #FFE4E1 / 深 #4A2220，字 浅 #D9483B / 深 #F57B6F）
    static let tagOffDayBackground = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x4A / 255.0, green: 0x22 / 255.0, blue: 0x20 / 255.0, alpha: 1)
        }
        return UIColor(red: 0xFF / 255.0, green: 0xE4 / 255.0, blue: 0xE1 / 255.0, alpha: 1)
    })
    static let tagOffDayText = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0xF5 / 255.0, green: 0x7B / 255.0, blue: 0x6F / 255.0, alpha: 1)
        }
        return UIColor(red: 0xD9 / 255.0, green: 0x48 / 255.0, blue: 0x3B / 255.0, alpha: 1)
    })

    /// 月历胶囊：调休上班（浅 #E1ECF5 / 深 #1E3245，字 浅 #3B6E9C / 深 #7FB4E6）
    static let tagMakeupBackground = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x1E / 255.0, green: 0x32 / 255.0, blue: 0x45 / 255.0, alpha: 1)
        }
        return UIColor(red: 0xE1 / 255.0, green: 0xEC / 255.0, blue: 0xF5 / 255.0, alpha: 1)
    })
    static let tagMakeupText = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x7F / 255.0, green: 0xB4 / 255.0, blue: 0xE6 / 255.0, alpha: 1)
        }
        return UIColor(red: 0x3B / 255.0, green: 0x6E / 255.0, blue: 0x9C / 255.0, alpha: 1)
    })

    /// 月历胶囊：二十四节气（浅 #FCE8EC / 深 #44252B，字 浅 #C94A61 / 深 #F28A9C）
    static let tagSolarTermBackground = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x44 / 255.0, green: 0x25 / 255.0, blue: 0x2B / 255.0, alpha: 1)
        }
        return UIColor(red: 0xFC / 255.0, green: 0xE8 / 255.0, blue: 0xEC / 255.0, alpha: 1)
    })
    static let tagSolarTermText = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0xF2 / 255.0, green: 0x8A / 255.0, blue: 0x9C / 255.0, alpha: 1)
        }
        return UIColor(red: 0xC9 / 255.0, green: 0x4A / 255.0, blue: 0x61 / 255.0, alpha: 1)
    })

    /// 月历胶囊：传统 / 常见节日（浅 #EFE5FA / 深 #342847，字 浅 #7B4BB7 / 深 #C4A0F2）
    static let tagFestivalBackground = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x34 / 255.0, green: 0x28 / 255.0, blue: 0x47 / 255.0, alpha: 1)
        }
        return UIColor(red: 0xEF / 255.0, green: 0xE5 / 255.0, blue: 0xFA / 255.0, alpha: 1)
    })
    static let tagFestivalText = Color(ui: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0xC4 / 255.0, green: 0xA0 / 255.0, blue: 0xF2 / 255.0, alpha: 1)
        }
        return UIColor(red: 0x7B / 255.0, green: 0x4B / 255.0, blue: 0xB7 / 255.0, alpha: 1)
    })
}

enum DateFormatText {
    /// 例：「2月5日」
    static let monthDay: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日"
        return f
    }()
}

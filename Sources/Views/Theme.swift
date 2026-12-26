import SwiftUI
import UIKit

extension Color {
    /// 品牌珊瑚红 #D9483B（与 AccentColor 资产一致）
    static let brandCoral = Color(red: 0xD9 / 255.0, green: 0x48 / 255.0, blue: 0x3B / 255.0)
    /// 「休」徽标 / 假期强调色
    static let offDayCoral = Color(red: 0xE0 / 255.0, green: 0x4F / 255.0, blue: 0x42 / 255.0)
    /// 「班」徽标 / 调休弱化色
    static let makeupSlate = Color(red: 0x6B / 255.0, green: 0x72 / 255.0, blue: 0x80 / 255.0)

    /// 卡片底色（浅色为白，深色为 #1C1C1E）
    static let cardBackground = Color(uiColor: .secondarySystemGroupedBackground)
    /// 页面底色
    static let pageBackground = Color(uiColor: .systemGroupedBackground)

    // MARK: - 今日首页（暖米纸感 · 东方极简）

    /// 今日首页底色：浅色暖米纸 #FAF7F2，深色黑曜 #0E0E10
    static let todayBackground = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x0E / 255.0, green: 0x0E / 255.0, blue: 0x10 / 255.0, alpha: 1)
        }
        return UIColor(red: 0xFA / 255.0, green: 0xF7 / 255.0, blue: 0xF2 / 255.0, alpha: 1)
    })

    /// 今日首页卡片底色：浅色暖白 #FFFDF9，深色 #1A1A1D
    static let todayCard = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x1A / 255.0, green: 0x1A / 255.0, blue: 0x1D / 255.0, alpha: 1)
        }
        return UIColor(red: 0xFF / 255.0, green: 0xFD / 255.0, blue: 0xF9 / 255.0, alpha: 1)
    })

    /// 今日首页卡片描边：浅色米纸线 #EAE2D6，深色 8% 白
    static let todayCardBorder = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor.white.withAlphaComponent(0.08)
        }
        return UIColor(red: 0xEA / 255.0, green: 0xE2 / 255.0, blue: 0xD6 / 255.0, alpha: 1)
    })

    /// 今日宜：温润玉青 #2E7D5B（深色模式提亮为 #5CC296）
    static let almanacSuitable = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x5C / 255.0, green: 0xC2 / 255.0, blue: 0x96 / 255.0, alpha: 1)
        }
        return UIColor(red: 0x2E / 255.0, green: 0x7D / 255.0, blue: 0x5B / 255.0, alpha: 1)
    })

    /// 今日忌：沉稳砖红 #B84336（深色模式提亮为 #EA7A6A）
    static let almanacAvoid = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0xEA / 255.0, green: 0x7A / 255.0, blue: 0x6A / 255.0, alpha: 1)
        }
        return UIColor(red: 0xB8 / 255.0, green: 0x43 / 255.0, blue: 0x36 / 255.0, alpha: 1)
    })

    /// 月历格子：法定放假日标记（朱疹红 #D9483B，深色模式 #F06B5E）
    static let holidayRed = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0xF0 / 255.0, green: 0x6B / 255.0, blue: 0x5E / 255.0, alpha: 1)
        }
        return UIColor(red: 0xD9 / 255.0, green: 0x48 / 255.0, blue: 0x3B / 255.0, alpha: 1)
    })

    /// 月历格子：调休上班日标记（石板蓝 #3B6E9C，深色模式 #73A9DC）
    static let makeupBlue = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x73 / 255.0, green: 0xA9 / 255.0, blue: 0xDC / 255.0, alpha: 1)
        }
        return UIColor(red: 0x3B / 255.0, green: 0x6E / 255.0, blue: 0x9C / 255.0, alpha: 1)
    })

    /// 底部悬浮切换器底色
    static let tabSwitcherBackground = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0x1C / 255.0, green: 0x1C / 255.0, blue: 0x1E / 255.0, alpha: 0.96)
        }
        return UIColor(red: 0xFF / 255.0, green: 0xFD / 255.0, blue: 0xF9 / 255.0, alpha: 0.96)
    })

    /// 底部悬浮切换器描边
    static let tabSwitcherBorder = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor.white.withAlphaComponent(0.08)
        }
        return UIColor(red: 0xEA / 255.0, green: 0xE2 / 255.0, blue: 0xD6 / 255.0, alpha: 1)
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

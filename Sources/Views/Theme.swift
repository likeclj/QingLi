import SwiftUI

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

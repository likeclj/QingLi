import UIKit

/// 克制的原生触感反馈：只在关键动作上给一记很轻的震感。
/// 零权限、零依赖；`UIImpactFeedbackGenerator` / `UISelectionFeedbackGenerator` 自 iOS 10 起可用，
/// iOS 14.0 最低系统（含无 Taptic Engine 的旧机型）会自动安静降级，不产生任何副作用。
enum Haptics {
    private static let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private static let selectionGenerator = UISelectionFeedbackGenerator()

    /// 轻震：首页滑日 / 月历滑月（真的换了一天才触发）、点「回今天」、轻点换一言
    static func light() {
        lightImpact.prepare()
        lightImpact.impactOccurred()
    }

    /// 选择震感：切换页面（今日 ⇄ 月历）
    static func selection() {
        selectionGenerator.prepare()
        selectionGenerator.selectionChanged()
    }
}

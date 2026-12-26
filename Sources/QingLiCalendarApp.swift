import SwiftUI

/// 清历 —— 极简原生 SwiftUI 日历（月视图 · 农历 · 2027 法定节假日/调休）
/// 零权限、纯只读：不申请任何系统权限，不联网，不收集任何数据。
@main
struct QingLiCalendarApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .tint(Color.brandCoral)
        }
    }
}

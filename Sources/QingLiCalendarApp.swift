import SwiftUI

/// 清历 —— 极简原生 SwiftUI 日历（月视图 · 农历 · 2027 法定节假日/调休 · 每日一言与宜忌）
/// 零权限、纯只读：不申请任何系统权限，不收集任何数据。
/// 仅「一言」通过 HTTPS 读取公开接口 v1.hitokoto.cn 的一句随机短句，不上传任何信息。
@main
struct QingLiCalendarApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .accentColor(Color.brandCoral)
        }
    }
}

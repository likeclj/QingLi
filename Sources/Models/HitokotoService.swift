import Foundation

/// 一条「一言」引文
struct HitokotoQuote: Equatable {
    /// 引文正文
    let text: String
    /// 出处（如「山居秋暝」）
    let from: String?
    /// 作者（如「王维」）
    let author: String?
    /// 一言 uuid（内置兜底句为 nil）
    let uuid: String?

    /// 用于判重的标识：接口句子用 uuid，兜底句用正文
    var signature: String {
        if let uuid = uuid, !uuid.isEmpty { return uuid }
        return text
    }

    /// 是否是内置兜底句
    var isFallback: Bool { uuid == nil }

    /// 署名行，如「王维《山居秋暝》」「《诗经·郑风·子衿》」；都没有时返回「一言」
    var attribution: String {
        let cleanAuthor = author?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let cleanFrom = from?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        var line = ""
        if !cleanAuthor.isEmpty, cleanAuthor != cleanFrom {
            line += cleanAuthor
        }
        if !cleanFrom.isEmpty {
            if cleanFrom.hasPrefix("《") && cleanFrom.hasSuffix("》") {
                line += cleanFrom
            } else {
                line += "《\(cleanFrom)》"
            }
        }
        return line.isEmpty ? "一言" : line
    }
}

/// 公开一言 API（v1.hitokoto.cn）客户端。
/// 只做一件事：每次取一句随机中文短句；不登录、不上传任何用户信息。
/// 接口走 HTTPS，无需任何 ATS 例外。
enum HitokotoService {

    /// 公开一言接口（HTTPS）
    static let endpoint = "https://v1.hitokoto.cn/?encode=json"

    /// 网络请求超时（秒）
    static let timeout: TimeInterval = 8

    private static let lastUUIDKey = "qingli.hitokoto.lastUUID"
    private static let lastFallbackIndexKey = "qingli.hitokoto.lastFallbackIndex"

    private struct Response: Decodable {
        let hitokoto: String
        let from: String?
        let from_who: String?
        let uuid: String?
    }

    /// 内置兜底短句：离线或接口超时时轮换展示，保证一言区永不为空
    static let fallbackQuotes: [HitokotoQuote] = [
        HitokotoQuote(text: "行到水穷处，坐看云起时。", from: "终南别业", author: "王维", uuid: nil),
        HitokotoQuote(text: "明月松间照，清泉石上流。", from: "山居秋暝", author: "王维", uuid: nil),
        HitokotoQuote(text: "人间有味是清欢。", from: "浣溪沙", author: "苏轼", uuid: nil),
        HitokotoQuote(text: "此心安处是吾乡。", from: "定风波", author: "苏轼", uuid: nil),
        HitokotoQuote(text: "采菊东篱下，悠然见南山。", from: "饮酒·其五", author: "陶渊明", uuid: nil),
        HitokotoQuote(text: "天朗气清，惠风和畅。", from: "兰亭集序", author: "王羲之", uuid: nil),
        HitokotoQuote(text: "落霞与孤鹜齐飞，秋水共长天一色。", from: "滕王阁序", author: "王勃", uuid: nil),
        HitokotoQuote(text: "海内存知己，天涯若比邻。", from: "送杜少府之任蜀州", author: "王勃", uuid: nil),
        HitokotoQuote(text: "长风破浪会有时，直挂云帆济沧海。", from: "行路难", author: "李白", uuid: nil),
        HitokotoQuote(text: "莫听穿林打叶声，何妨吟啸且徐行。", from: "定风波", author: "苏轼", uuid: nil),
        HitokotoQuote(text: "春有百花秋有月，夏有凉风冬有雪。", from: "颂古", author: "无门慧开", uuid: nil),
        HitokotoQuote(text: "岁月不居，时节如流。", from: "论盛孝章书", author: "孔融", uuid: nil),
        HitokotoQuote(text: "日出江花红胜火，春来江水绿如蓝。", from: "忆江南", author: "白居易", uuid: nil),
        HitokotoQuote(text: "万物静观皆自得。", from: "秋日", author: "程颢", uuid: nil),
        HitokotoQuote(text: "青青子衿，悠悠我心。", from: "诗经·郑风·子衿", author: nil, uuid: nil),
        HitokotoQuote(text: "桃之夭夭，灼灼其华。", from: "诗经·周南·桃夭", author: nil, uuid: nil)
    ]

    /// 兜底清单里的第一句（清单恒非空；仍用 first + 最终兜底，不做裸下标）
    static var defaultQuote: HitokotoQuote {
        fallbackQuotes.first ?? HitokotoQuote(text: "行到水穷处，坐看云起时。", from: "终南别业", author: "王维", uuid: nil)
    }

    /// 最近一次成功展示的接口句子 uuid（跨启动记住，避免下次打开重复）
    static var lastHitokotoUUID: String? {
        get { UserDefaults.standard.string(forKey: lastUUIDKey) }
        set {
            guard let newValue = newValue, !newValue.isEmpty else { return }
            UserDefaults.standard.set(newValue, forKey: lastUUIDKey)
        }
    }

    /// 取下一条内置兜底句：每次调用都轮换到下一句，并尽量避开上一句
    static func nextFallbackQuote(excluding signature: String? = nil) -> HitokotoQuote {
        guard !fallbackQuotes.isEmpty else {
            return HitokotoQuote(text: "行到水穷处，坐看云起时。", from: "终南别业", author: "王维", uuid: nil)
        }
        let defaults = UserDefaults.standard
        let last = defaults.object(forKey: lastFallbackIndexKey) as? Int ?? -1
        let count = fallbackQuotes.count
        var index = ((last % count) + count + 1) % count
        if let signature = signature, fallbackQuotes[index].signature == signature, count > 1 {
            index = (index + 1) % count
        }
        defaults.set(index, forKey: lastFallbackIndexKey)
        return fallbackQuotes[index]
    }

    /// 当前请求链的代号：每次 `fetchQuote` 自增，旧请求链的迟到回调直接丢弃
    private static var generation: Int = 0
    /// 当前在途的 URLSessionDataTask：发起新请求前取消，避免连点时并发堆积
    private static var activeTask: URLSessionDataTask?

    /// 取一条新的一言。返回 nil 表示网络失败 / 超时（由调用方改用兜底句）。
    /// 如果接口返回的 uuid 和上次显示的一样，会自动再试一次，保证每次打开都是不同的一句。
    /// 全程使用经典 `URLSession.dataTask`（iOS 14 可用），回调固定回到主线程；仅在主线程调用。
    static func fetchQuote(excluding signature: String? = nil, completion: @escaping (HitokotoQuote?) -> Void) {
        generation += 1
        let gen = generation
        activeTask?.cancel()
        activeTask = nil
        let exclude = signature ?? lastHitokotoUUID
        requestOnce(generation: gen) { first in
            guard gen == generation else { return }
            guard let first = first else {
                // 第一次失败 → 再试一次；仍失败则交给兜底句
                requestOnce(generation: gen) { second in
                    guard gen == generation else { return }
                    completion(second)
                }
                return
            }
            if first.signature != exclude {
                completion(first)
                return
            }
            // 与上次重复 → 再取一次；第二次失败时仍用第一次
            requestOnce(generation: gen) { second in
                guard gen == generation else { return }
                completion(second ?? first)
            }
        }
    }

    // MARK: - 单次请求

    private static func requestOnce(generation gen: Int, _ completion: @escaping (HitokotoQuote?) -> Void) {
        guard gen == generation else { completion(nil); return }
        guard var components = URLComponents(string: endpoint) else { completion(nil); return }
        // 只取诗词 / 文学类，更衬暖米纸的东方气质；长度上限保证 2–3 行内排得下
        let extraItems = [
            URLQueryItem(name: "c", value: "i"),
            URLQueryItem(name: "c", value: "d"),
            URLQueryItem(name: "max_length", value: "44"),
            // 时间戳 + 随机数破掉接口与 CDN 缓存，确保每次都是新的一句
            URLQueryItem(name: "_t", value: "\(Int(Date().timeIntervalSince1970 * 1000))\(Int.random(in: 100...999))")
        ]
        components.queryItems = (components.queryItems ?? []) + extraItems
        guard let url = components.url else { completion(nil); return }

        var request = URLRequest(
            url: url,
            cachePolicy: .reloadIgnoringLocalAndRemoteCacheData,
            timeoutInterval: timeout
        )
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("QingLiCalendar/1.4.1 (iOS)", forHTTPHeaderField: "User-Agent")

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            var quote: HitokotoQuote?
            if error == nil,
               let data = data,
               let http = response as? HTTPURLResponse,
               (200...299).contains(http.statusCode),
               let decoded = try? JSONDecoder().decode(Response.self, from: data) {
                let text = decoded.hitokoto.trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty {
                    quote = HitokotoQuote(
                        text: text,
                        from: decoded.from?.trimmingCharacters(in: .whitespacesAndNewlines),
                        author: decoded.from_who?.trimmingCharacters(in: .whitespacesAndNewlines),
                        uuid: decoded.uuid
                    )
                }
            }
            DispatchQueue.main.async {
                // 已被更新的 fetchQuote 取代：静默丢弃，不打扰回调方
                guard gen == generation else { return }
                completion(quote)
            }
        }
        activeTask = task
        task.resume()
    }
}

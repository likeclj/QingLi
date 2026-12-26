package com.likeclj.qinglicalendar.data

import android.content.Context
import android.content.SharedPreferences
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/** 一条「一言」引文（与 iOS `HitokotoQuote` 一致） */
data class HitokotoQuote(
    /** 引文正文 */
    val text: String,
    /** 出处（如「山居秋暝」） */
    val from: String?,
    /** 作者（如「王维」） */
    val author: String?,
    /** 一言 uuid（内置兜底句为 null） */
    val uuid: String?
) {
    /** 用于判重的标识：接口句子用 uuid，兜底句用正文 */
    val signature: String
        get() = if (!uuid.isNullOrEmpty()) uuid else text

    /** 是否是内置兜底句 */
    val isFallback: Boolean get() = uuid == null

    /** 署名行，如「王维《山居秋暝》」「《诗经·郑风·子衿》」；都没有时返回「一言」 */
    val attribution: String
        get() {
            val cleanAuthor = author?.trim().orEmpty()
            val cleanFrom = from?.trim().orEmpty()
            val sb = StringBuilder()
            if (cleanAuthor.isNotEmpty() && cleanAuthor != cleanFrom) sb.append(cleanAuthor)
            if (cleanFrom.isNotEmpty()) {
                if (cleanFrom.startsWith("《") && cleanFrom.endsWith("》")) {
                    sb.append(cleanFrom)
                } else {
                    sb.append("《").append(cleanFrom).append("》")
                }
            }
            return sb.toString().ifEmpty { "一言" }
        }
}

/**
 * 公开一言 API（v1.hitokoto.cn）客户端 —— iOS `HitokotoService.swift` 的 Kotlin 移植。
 * 只做一件事：每次取一句随机中文短句；不登录、不上传任何用户信息。
 * 接口走 HTTPS，无需任何网络安全例外。
 */
class HitokotoService(context: Context) {

    private val prefs: SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    /** 当前请求链的代号：每次 `fetchQuote` 自增，旧请求链的迟到回调直接丢弃 */
    @Volatile
    private var generation: Int = 0

    /** 当前在途连接：发起新请求前断开，避免连点时并发堆积 */
    @Volatile
    private var activeConnection: HttpURLConnection? = null

    /** 最近一次成功展示的接口句子 uuid（跨启动记住，避免下次打开重复） */
    var lastHitokotoUUID: String?
        get() = prefs.getString(KEY_LAST_UUID, null)
        set(value) {
            if (!value.isNullOrEmpty()) {
                prefs.edit().putString(KEY_LAST_UUID, value).apply()
            }
        }

    /** 取下一条内置兜底句：每次调用都轮换到下一句，并尽量避开上一句 */
    fun nextFallbackQuote(excluding: String? = null): HitokotoQuote {
        if (fallbackQuotes.isEmpty()) {
            return HitokotoQuote("行到水穷处，坐看云起时。", "终南别业", "王维", null)
        }
        val last = prefs.getInt(KEY_LAST_FALLBACK_INDEX, -1)
        val count = fallbackQuotes.size
        var index = ((last % count) + count + 1) % count
        if (excluding != null && fallbackQuotes[index].signature == excluding && count > 1) {
            index = (index + 1) % count
        }
        prefs.edit().putInt(KEY_LAST_FALLBACK_INDEX, index).apply()
        return fallbackQuotes[index]
    }

    /**
     * 取一条新的一言（挂起函数，在主线程调用）。返回 null 表示网络失败 / 超时（由调用方改用兜底句）。
     * 如果接口返回的 uuid 和上次显示的一样，会自动再试一次，保证每次打开都是不同的一句。
     * 连点换句时：上一请求的连接立即断开，迟到的结果按代号丢弃。
     */
    suspend fun fetchQuote(excluding: String?): HitokotoQuote? {
        val gen = ++generation
        activeConnection?.let { runCatching { it.disconnect() } }
        activeConnection = null
        val exclude = excluding ?: lastHitokotoUUID

        val first = withContext(Dispatchers.IO) { requestOnce(gen) }
        if (gen != generation) return null
        if (first == null) {
            // 第一次失败 → 再试一次；仍失败则交给兜底句
            val second = withContext(Dispatchers.IO) { requestOnce(gen) }
            return if (gen == generation) second else null
        }
        if (first.signature != exclude) return first
        // 与上次重复 → 再取一次；第二次失败时仍用第一次
        val second = withContext(Dispatchers.IO) { requestOnce(gen) }
        if (gen != generation) return null
        return second ?: first
    }

    // MARK: - 单次请求

    private fun requestOnce(gen: Int): HitokotoQuote? {
        if (gen != generation) return null
        var conn: HttpURLConnection? = null
        return try {
            // 只取诗词 / 文学类，更衬暖米纸的东方气质；长度上限保证 2–3 行内排得下
            // 时间戳 + 随机数破掉接口与 CDN 缓存，确保每次都是新的一句
            val stamp = "${System.currentTimeMillis()}${(100..999).random()}"
            val url = URL("$ENDPOINT?encode=json&c=i&c=d&max_length=44&_t=$stamp")
            conn = (url.openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = TIMEOUT_MS
                readTimeout = TIMEOUT_MS
                useCaches = false
                instanceFollowRedirects = true
                setRequestProperty("Accept", "application/json")
                setRequestProperty("User-Agent", USER_AGENT)
            }
            activeConnection = conn
            val status = conn.responseCode
            if (gen != generation || status !in 200..299) return null
            val body = conn.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
            if (gen != generation) return null
            val root = JSONObject(body)
            val text = root.optString("hitokoto", "").trim()
            if (text.isEmpty()) return null
            HitokotoQuote(
                text = text,
                from = nullableString(root, "from")?.trim(),
                author = nullableString(root, "from_who")?.trim(),
                uuid = nullableString(root, "uuid")?.trim()?.takeIf { it.isNotEmpty() }
            )
        } catch (e: Exception) {
            null
        } finally {
            if (activeConnection === conn) activeConnection = null
            runCatching { conn?.disconnect() }
        }
    }

    private fun nullableString(obj: JSONObject, key: String): String? =
        if (!obj.has(key) || obj.isNull(key)) null else obj.optString(key)

    companion object {
        /** 公开一言接口（HTTPS） */
        const val ENDPOINT = "https://v1.hitokoto.cn/"

        /** 网络请求超时（毫秒） */
        const val TIMEOUT_MS = 8_000

        const val USER_AGENT = "QingLiCalendar-Android/1.0.0"

        private const val PREFS_NAME = "qingli.hitokoto"
        private const val KEY_LAST_UUID = "qingli.hitokoto.lastUUID"
        private const val KEY_LAST_FALLBACK_INDEX = "qingli.hitokoto.lastFallbackIndex"

        /** 兜底清单里的第一句（清单恒非空；仍用 firstOrNull + 最终兜底，不做裸下标） */
        val defaultQuote: HitokotoQuote
            get() = fallbackQuotes.firstOrNull()
                ?: HitokotoQuote("行到水穷处，坐看云起时。", "终南别业", "王维", null)

        /** 内置兜底短句：离线或接口超时时轮换展示，保证一言区永不为空（与 iOS 版 16 句逐字一致） */
        val fallbackQuotes: List<HitokotoQuote> = listOf(
            HitokotoQuote("行到水穷处，坐看云起时。", "终南别业", "王维", null),
            HitokotoQuote("明月松间照，清泉石上流。", "山居秋暝", "王维", null),
            HitokotoQuote("人间有味是清欢。", "浣溪沙", "苏轼", null),
            HitokotoQuote("此心安处是吾乡。", "定风波", "苏轼", null),
            HitokotoQuote("采菊东篱下，悠然见南山。", "饮酒·其五", "陶渊明", null),
            HitokotoQuote("天朗气清，惠风和畅。", "兰亭集序", "王羲之", null),
            HitokotoQuote("落霞与孤鹜齐飞，秋水共长天一色。", "滕王阁序", "王勃", null),
            HitokotoQuote("海内存知己，天涯若比邻。", "送杜少府之任蜀州", "王勃", null),
            HitokotoQuote("长风破浪会有时，直挂云帆济沧海。", "行路难", "李白", null),
            HitokotoQuote("莫听穿林打叶声，何妨吟啸且徐行。", "定风波", "苏轼", null),
            HitokotoQuote("春有百花秋有月，夏有凉风冬有雪。", "颂古", "无门慧开", null),
            HitokotoQuote("岁月不居，时节如流。", "论盛孝章书", "孔融", null),
            HitokotoQuote("日出江花红胜火，春来江水绿如蓝。", "忆江南", "白居易", null),
            HitokotoQuote("万物静观皆自得。", "秋日", "程颢", null),
            HitokotoQuote("青青子衿，悠悠我心。", "诗经·郑风·子衿", null, null),
            HitokotoQuote("桃之夭夭，灼灼其华。", "诗经·周南·桃夭", null, null)
        )
    }
}

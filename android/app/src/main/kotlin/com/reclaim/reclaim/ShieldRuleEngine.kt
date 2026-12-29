package com.reclaim.reclaim

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.regex.Pattern

data class BlockDecision(
    val shouldBlock: Boolean,
    val label: String = "",
    val reason: String = "",
    val strictLock: Boolean = false
)

/**
 * Single source of truth on native Android for:
 * - Epoch-based Focus / Strict Mode sessions
 * - Instant Quick Lock (timed or until turned off)
 * - Live schedule evaluation (including class auto-focus schedules)
 * - Always-blocked apps & Daily App Quotas (UsageEvents)
 * - Always-on or focus-only Website Blocking with clean domain matching
 * - Live Accessibility diagnostic heartbeat (proves blocker is alive!)
 */
object ShieldRuleEngine {
    const val PREFS_NAME = "reclaim_shield_prefs"
    const val KEY_CONFIG = "shield_config_json"
    const val KEY_BLOCKED_COUNT = "blocked_distractions_count"
    const val KEY_BLOCKED_DATE = "blocked_count_date"
    const val KEY_BLOCK_LOG = "blocked_events_log"

    @Volatile
    var serviceConnected: Boolean = false
    @Volatile
    var lastHeartbeatMs: Long = 0L
    @Volatile
    var lastSeenPackage: String = ""
    @Volatile
    var lastUrlDetected: String = ""
    @Volatile
    var watchdogRunning: Boolean = false
    @Volatile
    var lastError: String = ""

    private val DOMAIN_REGEX = Pattern.compile(
        "(?:https?://)?(?:www\\.|m\\.|mobile\\.)?([a-z0-9-]+(?:\\.[a-z0-9-]+)+)(/[^\\s]*)?",
        Pattern.CASE_INSENSITIVE
    )

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun saveConfig(context: Context, configJson: String) {
        prefs(context).edit().putString(KEY_CONFIG, configJson).apply()
    }

    fun getConfig(context: Context): JSONObject? {
        val raw = prefs(context).getString(KEY_CONFIG, null) ?: return null
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            null
        }
    }

    fun isQuickBlockActive(cfg: JSONObject, nowMs: Long = System.currentTimeMillis()): Boolean {
        val until = cfg.optLong("quickBlockUntilEpochMs", 0L)
        if (until == -1L) return true // Until turned off manually
        return until > nowMs
    }

    fun quickBlockRemainingLabel(cfg: JSONObject, nowMs: Long = System.currentTimeMillis()): String {
        val until = cfg.optLong("quickBlockUntilEpochMs", 0L)
        if (until == -1L) return "Quick Lock (Until Off)"
        if (until <= nowMs) return ""
        val totalSec = ((until - nowMs) / 1000L).coerceAtLeast(0L)
        val h = totalSec / 3600L
        val m = (totalSec % 3600L) / 60L
        val s = totalSec % 60L
        return if (h > 0) String.format("Quick Lock • %dh %02dm left", h, m)
        else String.format("Quick Lock • %02d:%02d left", m, s)
    }

    fun hasAnyActiveProtection(context: Context): Boolean {
        val cfg = getConfig(context) ?: return false
        val now = System.currentTimeMillis()
        if (isFocusSessionActive(cfg, now)) return true
        if (isQuickBlockActive(cfg, now)) return true
        val always = cfg.optJSONArray("alwaysBlockedPackages")
        if (always != null && always.length() > 0) return true
        if (cfg.optBoolean("siteBlockingEnabled", false) && cfg.optBoolean("siteBlockingAlways", true)) {
            val sites = cfg.optJSONArray("blockedSites")
            if (sites != null && sites.length() > 0) return true
        }
        val schedules = cfg.optJSONArray("schedules")
        if (schedules != null) {
            for (i in 0 until schedules.length()) {
                val s = schedules.optJSONObject(i) ?: continue
                if (s.optBoolean("enabled", false)) return true
            }
        }
        val quotas = cfg.optJSONArray("appQuotas")
        if (quotas != null) {
            for (i in 0 until quotas.length()) {
                val q = quotas.optJSONObject(i) ?: continue
                if (q.optInt("dailyLimitMinutes", 0) > 0) return true
            }
        }
        return false
    }

    fun isFocusSessionActive(cfg: JSONObject, nowMs: Long = System.currentTimeMillis()): Boolean {
        val activeFlag = cfg.optBoolean("sessionActive", false)
        if (!activeFlag) return false
        val isStopwatch = cfg.optBoolean("isStopwatch", false)
        if (isStopwatch) return true
        val endEpoch = cfg.optLong("sessionEndEpochMs", 0L)
        if (endEpoch <= 0L) return true
        return nowMs < endEpoch
    }

    fun isStrictActive(cfg: JSONObject, nowMs: Long = System.currentTimeMillis()): Boolean {
        return cfg.optBoolean("strictMode", false) && isFocusSessionActive(cfg, nowMs)
    }

    fun remainingLabel(cfg: JSONObject, nowMs: Long = System.currentTimeMillis()): String {
        if (isFocusSessionActive(cfg, nowMs)) {
            val isStopwatch = cfg.optBoolean("isStopwatch", false)
            if (isStopwatch) return "Stopwatch focus running"
            val endEpoch = cfg.optLong("sessionEndEpochMs", 0L)
            if (endEpoch <= nowMs) return "Focus session"
            val totalSec = ((endEpoch - nowMs) / 1000L).coerceAtLeast(0L)
            val h = totalSec / 3600L
            val m = (totalSec % 3600L) / 60L
            val s = totalSec % 60L
            return if (h > 0) String.format("%d:%02d:%02d left", h, m, s)
            else String.format("%02d:%02d left", m, s)
        }
        if (isQuickBlockActive(cfg, nowMs)) return quickBlockRemainingLabel(cfg, nowMs)
        return activeScheduleName(cfg) ?: "Shield rule active"
    }

    fun activeScheduleName(cfg: JSONObject, nowCal: Calendar = Calendar.getInstance()): String? {
        val arr = cfg.optJSONArray("schedules") ?: return null
        val dow = nowCal.get(Calendar.DAY_OF_WEEK)
        val isoDay = if (dow == Calendar.SUNDAY) 7 else dow - 1
        val nowMins = nowCal.get(Calendar.HOUR_OF_DAY) * 60 + nowCal.get(Calendar.MINUTE)

        for (i in 0 until arr.length()) {
            val s = arr.optJSONObject(i) ?: continue
            if (!s.optBoolean("enabled", false)) continue
            val days = s.optJSONArray("weekdays") ?: continue
            var matchesDay = false
            for (d in 0 until days.length()) {
                if (days.optInt(d) == isoDay) {
                    matchesDay = true
                    break
                }
            }
            if (!matchesDay) continue
            val start = s.optInt("startMinutes", 0)
            val end = s.optInt("endMinutes", 0)
            val inRange = if (start <= end) nowMins in start until end
            else nowMins >= start || nowMins < end
            if (inRange) return s.optString("name", "Scheduled Study Block")
        }
        return null
    }

    fun shouldEnforceWebsites(cfg: JSONObject, nowMs: Long = System.currentTimeMillis()): Boolean {
        if (!cfg.optBoolean("siteBlockingEnabled", true)) return false
        if (cfg.optBoolean("siteBlockingAlways", true)) return true
        return isFocusSessionActive(cfg, nowMs) ||
            isQuickBlockActive(cfg, nowMs) ||
            activeScheduleName(cfg) != null
    }

    /**
     * Checks if extracted browser URL bar text matches any blocked domain or short-video path.
     * Returns matched rule label (e.g., "instagram.com" or "youtube.com/shorts"), or null.
     */
    fun matchBlockedUrl(rawUrlText: String, cfg: JSONObject): String? {
        val trimmed = rawUrlText.trim().lowercase()
        if (trimmed.isEmpty() || trimmed.contains(' ')) return null // skip Google search sentences!
        if (!trimmed.contains('.')) return null

        val matcher = DOMAIN_REGEX.matcher(trimmed)
        if (!matcher.find()) return null
        val host = matcher.group(1)?.lowercase() ?: return null
        val path = matcher.group(2)?.lowercase() ?: ""

        // Check short-video paths inside browser (Reels/Shorts even if main domain allowed)
        if (cfg.optBoolean("blockYoutubeShorts", true) &&
            (host == "youtube.com" || host.endsWith(".youtube.com")) &&
            path.startsWith("/shorts")
        ) {
            return "youtube.com/shorts"
        }
        if (cfg.optBoolean("blockInstagramReels", true) &&
            (host == "instagram.com" || host.endsWith(".instagram.com")) &&
            (path.startsWith("/reels") || path.startsWith("/reel/"))
        ) {
            return "instagram.com/reels"
        }
        if (cfg.optBoolean("blockFacebookReels", true) &&
            (host == "facebook.com" || host.endsWith(".facebook.com")) &&
            (path.startsWith("/reel") || path.startsWith("/reels"))
        ) {
            return "facebook.com/reels"
        }

        val blockedSites = jsonArrayToSet(cfg.optJSONArray("blockedSites"))
        for (rawRule in blockedSites) {
            val clean = rawRule.trim().lowercase()
                .removePrefix("https://")
                .removePrefix("http://")
                .removePrefix("www.")
                .removePrefix("m.")
                .trimEnd('/')
            if (clean.isEmpty()) continue
            val ruleHost = clean.substringBefore('/')
            val rulePath = if (clean.contains('/')) "/" + clean.substringAfter('/') else ""
            val hostMatch = host == ruleHost || host.endsWith(".$ruleHost")
            val pathMatch = rulePath.isEmpty() || path.startsWith(rulePath)
            if (hostMatch && pathMatch) return clean
        }
        return null
    }

    fun evaluateApp(context: Context, pkg: String): BlockDecision {
        if (pkg == context.packageName ||
            pkg == "com.android.systemui" ||
            pkg == "android" ||
            pkg.contains("launcher", ignoreCase = true) ||
            pkg.contains("inputmethod", ignoreCase = true) ||
            pkg.contains("permissioncontroller", ignoreCase = true)
        ) {
            return BlockDecision(false)
        }

        val cfg = getConfig(context) ?: return BlockDecision(false)
        val nowMs = System.currentTimeMillis()
        val focusActive = isFocusSessionActive(cfg, nowMs)
        val quickActive = isQuickBlockActive(cfg, nowMs)
        val strict = isStrictActive(cfg, nowMs)
        val schedName = activeScheduleName(cfg)

        val alwaysPkgs = jsonArrayToSet(cfg.optJSONArray("alwaysBlockedPackages"))
        val focusPkgs = jsonArrayToSet(cfg.optJSONArray("blockedPackages"))
        val label = resolveAppName(context, pkg)

        // 1. Always-blocked apps
        if (alwaysPkgs.contains(pkg)) {
            return BlockDecision(
                shouldBlock = true,
                label = label,
                reason = "Blocked by your Always-Block rule",
                strictLock = strict
            )
        }

        // 2. Instant Quick Lock blocks all selected distracting apps immediately!
        if (quickActive && focusPkgs.contains(pkg)) {
            return BlockDecision(
                shouldBlock = true,
                label = label,
                reason = quickBlockRemainingLabel(cfg, nowMs),
                strictLock = strict
            )
        }

        // 3. Focus session
        if (focusActive && focusPkgs.contains(pkg)) {
            val rem = remainingLabel(cfg, nowMs)
            return BlockDecision(
                shouldBlock = true,
                label = label,
                reason = if (strict) "Strict Mode active • $rem" else "Focus session active • $rem",
                strictLock = strict
            )
        }

        // 4. Live schedule (including Class Timetable auto-block!)
        if (schedName != null && focusPkgs.contains(pkg)) {
            return BlockDecision(
                shouldBlock = true,
                label = label,
                reason = "Schedule active • $schedName",
                strictLock = false
            )
        }

        // 5. Real Daily App Quota check via UsageMonitor
        val quotas = cfg.optJSONArray("appQuotas")
        if (quotas != null) {
            for (i in 0 until quotas.length()) {
                val q = quotas.optJSONObject(i) ?: continue
                if (q.optString("packageName") != pkg) continue
                val limitMins = q.optInt("dailyLimitMinutes", 0)
                if (limitMins > 0 && UsageMonitor.hasUsagePermission(context)) {
                    val usedMins = UsageMonitor.getAppMinutesToday(context, pkg)
                    if (usedMins >= limitMins) {
                        return BlockDecision(
                            shouldBlock = true,
                            label = label,
                            reason = "Daily quota reached (${usedMins}m / ${limitMins}m)",
                            strictLock = false
                        )
                    }
                }
            }
        }

        return BlockDecision(false)
    }

    fun recordBlockedEvent(context: Context, label: String, reason: String) {
        val p = prefs(context)
        val today = todayKey()
        val prevDate = p.getString(KEY_BLOCKED_DATE, "")
        val count = if (prevDate == today) p.getInt(KEY_BLOCKED_COUNT, 0) + 1 else 1

        val logArr = try {
            JSONArray(p.getString(KEY_BLOCK_LOG, "[]"))
        } catch (_: Exception) {
            JSONArray()
        }
        val entry = JSONObject().apply {
            put("label", label)
            put("reason", reason)
            put("timestamp", System.currentTimeMillis())
        }
        val updated = JSONArray().apply {
            put(entry)
            for (i in 0 until logArr.length().coerceAtMost(39)) {
                put(logArr.get(i))
            }
        }

        p.edit()
            .putString(KEY_BLOCKED_DATE, today)
            .putInt(KEY_BLOCKED_COUNT, count)
            .putString(KEY_BLOCK_LOG, updated.toString())
            .apply()
    }

    fun getTodayBlockedCount(context: Context): Int {
        val p = prefs(context)
        return if (p.getString(KEY_BLOCKED_DATE, "") == todayKey()) {
            p.getInt(KEY_BLOCKED_COUNT, 0)
        } else {
            0
        }
    }

    fun getBlockedLog(context: Context): List<Map<String, Any>> {
        val raw = prefs(context).getString(KEY_BLOCK_LOG, "[]") ?: "[]"
        val out = mutableListOf<Map<String, Any>>()
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                out.add(
                    mapOf(
                        "label" to obj.optString("label", "App"),
                        "reason" to obj.optString("reason", "Blocked"),
                        "timestamp" to obj.optLong("timestamp", 0L)
                    )
                )
            }
        } catch (_: Exception) {}
        return out
    }

    fun jsonArrayToSet(arr: JSONArray?): Set<String> {
        if (arr == null) return emptySet()
        val out = mutableSetOf<String>()
        for (i in 0 until arr.length()) {
            val v = arr.optString(i)
            if (!v.isNullOrBlank()) out.add(v)
        }
        return out
    }

    fun resolveAppName(context: Context, pkg: String): String {
        return try {
            val info = context.packageManager.getApplicationInfo(pkg, 0)
            context.packageManager.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            pkg.substringAfterLast('.')
        }
    }

    private fun todayKey(): String {
        val c = Calendar.getInstance()
        return "${c.get(Calendar.YEAR)}-${c.get(Calendar.MONTH) + 1}-${c.get(Calendar.DAY_OF_MONTH)}"
    }
}

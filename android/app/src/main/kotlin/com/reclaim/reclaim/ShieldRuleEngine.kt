package com.reclaim.reclaim

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

data class BlockDecision(
    val shouldBlock: Boolean,
    val label: String = "",
    val reason: String = "",
    val strictLock: Boolean = false
)

/**
 * Single source of truth on the native Android side for:
 * - Epoch-based active Focus / Strict Mode sessions (survives Flutter UI kill & reboot)
 * - Live schedule evaluation (no stale booleans!)
 * - Always-blocked apps & Daily App Quota enforcement
 * - Reels / Shorts / Spotlight / FB Reels & Website rules
 * - Real blocked distraction counters & recent log
 */
object ShieldRuleEngine {
    const val PREFS_NAME = "reclaim_shield_prefs"
    const val KEY_CONFIG = "shield_config_json"
    const val KEY_BLOCKED_COUNT = "blocked_distractions_count"
    const val KEY_BLOCKED_DATE = "blocked_count_date"
    const val KEY_BLOCK_LOG = "blocked_events_log"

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

    fun hasAnyActiveProtection(context: Context): Boolean {
        val cfg = getConfig(context) ?: return false
        if (isFocusSessionActive(cfg)) return true
        val always = cfg.optJSONArray("alwaysBlockedPackages")
        if (always != null && always.length() > 0) return true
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
        val isStopwatch = cfg.optBoolean("isStopwatch", false)
        if (isStopwatch) return "Stopwatch focus running"
        val endEpoch = cfg.optLong("sessionEndEpochMs", 0L)
        if (endEpoch <= nowMs) return "Focus session"
        val totalSec = ((endEpoch - nowMs) / 1000L).coerceAtLeast(0L)
        val h = totalSec / 3600L
        val m = (totalSec % 3600L) / 60L
        val s = totalSec % 60L
        return if (h > 0) {
            String.format("%d:%02d:%02d left", h, m, s)
        } else {
            String.format("%02d:%02d left", m, s)
        }
    }

    fun activeScheduleName(cfg: JSONObject, nowCal: Calendar = Calendar.getInstance()): String? {
        val arr = cfg.optJSONArray("schedules") ?: return null
        // Android Calendar: SUN=1, MON=2..SAT=7 -> Convert to Dart ISO: MON=1..SUN=7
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
            val inRange = if (start <= end) {
                nowMins in start until end
            } else {
                nowMins >= start || nowMins < end
            }
            if (inRange) return s.optString("name", "Scheduled Study Block")
        }
        return null
    }

    fun evaluateApp(context: Context, pkg: String): BlockDecision {
        if (pkg == context.packageName ||
            pkg == "com.android.systemui" ||
            pkg.contains("launcher", ignoreCase = true) ||
            pkg.contains("inputmethod", ignoreCase = true)
        ) {
            return BlockDecision(false)
        }

        val cfg = getConfig(context) ?: return BlockDecision(false)
        val nowMs = System.currentTimeMillis()
        val focusActive = isFocusSessionActive(cfg, nowMs)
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

        // 2. Focus session or active schedule block
        if (focusActive && focusPkgs.contains(pkg)) {
            val rem = remainingLabel(cfg, nowMs)
            return BlockDecision(
                shouldBlock = true,
                label = label,
                reason = if (strict) "Strict Mode active • $rem" else "Focus session active • $rem",
                strictLock = strict
            )
        }

        if (schedName != null && focusPkgs.contains(pkg)) {
            return BlockDecision(
                shouldBlock = true,
                label = label,
                reason = "Schedule active • $schedName",
                strictLock = false
            )
        }

        // 3. Real Daily App Quota check via UsageMonitor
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
            for (i in 0 until logArr.length().coerceAtMost(29)) {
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

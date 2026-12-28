package com.reclaim.reclaim

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.os.Build
import android.os.Process
import java.util.Calendar

data class AppUsageEntry(
    val packageName: String,
    val appName: String,
    val minutes: Int,
    val launches: Int
)

/**
 * High-accuracy UsageEvents-based screen time & foreground package monitor.
 * Uses ACTIVITY_RESUMED/PAUSED events since local midnight so numbers match
 * Android Digital Wellbeing far better than INTERVAL_DAILY alone.
 */
object UsageMonitor {
    private var cachedDayStart = 0L
    private var cachedAtMs = 0L
    private var cachedMap: Map<String, Pair<Long, Int>> = emptyMap()

    fun hasUsagePermission(context: Context): Boolean {
        return try {
            val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            }
            mode == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            false
        }
    }

    /** Returns the package currently in the foreground, using recent UsageEvents. */
    fun getCurrentForegroundPackage(context: Context): String? {
        if (!hasUsagePermission(context)) return null
        return try {
            val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val end = System.currentTimeMillis()
            val start = end - 30_000L
            val events = usm.queryEvents(start, end)
            val event = UsageEvents.Event()
            var lastPkg: String? = null
            var lastTs = 0L
            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                val type = event.eventType
                val isResume = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    type == UsageEvents.Event.ACTIVITY_RESUMED
                } else {
                    @Suppress("DEPRECATION")
                    type == UsageEvents.Event.MOVE_TO_FOREGROUND
                }
                if (isResume && event.timeStamp >= lastTs) {
                    lastTs = event.timeStamp
                    lastPkg = event.packageName
                }
            }
            lastPkg
        } catch (_: Exception) {
            null
        }
    }

    fun getAppMinutesToday(context: Context, pkg: String): Int {
        val map = getTodayUsageMap(context, cacheMs = 8_000L)
        return ((map[pkg]?.first ?: 0L) / 60_000L).toInt()
    }

    fun queryTodayApps(context: Context): Map<String, Any> {
        if (!hasUsagePermission(context)) {
            return mapOf(
                "granted" to false,
                "totalMinutes" to 0,
                "totalLaunches" to 0,
                "apps" to emptyList<Map<String, Any>>()
            )
        }
        val map = getTodayUsageMap(context, cacheMs = 1_500L)
        val entries = map.entries
            .filter { it.key != context.packageName && it.value.first >= 30_000L }
            .sortedByDescending { it.value.first }
            .take(25)
            .map { (pkg, pair) ->
                val label = ShieldRuleEngine.resolveAppName(context, pkg)
                mapOf(
                    "packageName" to pkg,
                    "appName" to label,
                    "minutes" to (pair.first / 60_000L).toInt().coerceAtLeast(1),
                    "launches" to pair.second
                )
            }
        val totalMs = map.entries
            .filter { it.key != context.packageName }
            .sumOf { it.value.first }
        val totalLaunches = map.entries
            .filter { it.key != context.packageName }
            .sumOf { it.value.second }

        return mapOf(
            "granted" to true,
            "totalMinutes" to (totalMs / 60_000L).toInt(),
            "totalLaunches" to totalLaunches,
            "apps" to entries
        )
    }

    private fun getTodayUsageMap(context: Context, cacheMs: Long): Map<String, Pair<Long, Int>> {
        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val start = cal.timeInMillis
        val now = System.currentTimeMillis()
        if (start == cachedDayStart && now - cachedAtMs < cacheMs && cachedMap.isNotEmpty()) {
            return cachedMap
        }

        return try {
            val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val events = usm.queryEvents(start, now)
            val event = UsageEvents.Event()
            val activeStart = mutableMapOf<String, Long>()
            val totals = mutableMapOf<String, Long>()
            val launches = mutableMapOf<String, Int>()

            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                val pkg = event.packageName ?: continue
                val t = event.timeStamp
                val type = event.eventType

                val isResume = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    type == UsageEvents.Event.ACTIVITY_RESUMED
                } else {
                    @Suppress("DEPRECATION")
                    type == UsageEvents.Event.MOVE_TO_FOREGROUND
                }
                val isPause = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    type == UsageEvents.Event.ACTIVITY_PAUSED || type == UsageEvents.Event.ACTIVITY_STOPPED
                } else {
                    @Suppress("DEPRECATION")
                    type == UsageEvents.Event.MOVE_TO_BACKGROUND
                }

                if (isResume) {
                    activeStart[pkg] = t
                    launches[pkg] = (launches[pkg] ?: 0) + 1
                } else if (isPause) {
                    val prev = activeStart.remove(pkg)
                    if (prev != null && t > prev) {
                        totals[pkg] = (totals[pkg] ?: 0L) + (t - prev).coerceAtMost(4 * 3_600_000L)
                    }
                }
            }

            // Close any app still actively open right now
            for ((pkg, prev) in activeStart) {
                if (now > prev && now - prev < 3 * 3_600_000L) {
                    totals[pkg] = (totals[pkg] ?: 0L) + (now - prev)
                }
            }

            val result = mutableMapOf<String, Pair<Long, Int>>()
            for ((pkg, ms) in totals) {
                result[pkg] = Pair(ms, launches[pkg] ?: 1)
            }
            cachedDayStart = start
            cachedAtMs = now
            cachedMap = result
            result
        } catch (_: Exception) {
            emptyMap()
        }
    }
}

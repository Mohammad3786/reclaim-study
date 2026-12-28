package com.reclaim.reclaim

import android.app.AppOpsManager
import android.app.NotificationManager
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.Build
import android.os.Process
import android.provider.Settings
import android.text.TextUtils
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Calendar

class MainActivity : FlutterActivity() {
    private val channelName = "com.reclaim.study/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Persistent local JSON state storage
                    "readState" -> {
                        try {
                            val file = File(filesDir, "reclaim_state.json")
                            if (file.exists()) {
                                result.success(file.readText(Charsets.UTF_8))
                            } else {
                                result.success(null)
                            }
                        } catch (e: Exception) {
                            result.success(null)
                        }
                    }

                    "writeState" -> {
                        try {
                            val payload = call.argument<String>("data") ?: ""
                            val file = File(filesDir, "reclaim_state.json")
                            file.writeText(payload, Charsets.UTF_8)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }

                    // Permissions status
                    "getPermissionsStatus" -> {
                        val prefs = getSharedPreferences(ReclaimBlockerService.PREFS_NAME, Context.MODE_PRIVATE)
                        result.success(
                            mapOf(
                                "usageAccess" to hasUsageStatsPermission(),
                                "accessibility" to isAccessibilityServiceEnabled(),
                                "dndPolicy" to isDndPolicyGranted(),
                                "notifications" to areNotificationsEnabled(),
                                "blockedCount" to prefs.getInt(ReclaimBlockerService.KEY_BLOCKED_COUNT, 0)
                            )
                        )
                    }

                    "openUsageSettings" -> {
                        openSettingsSafely(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                        result.success(true)
                    }

                    "openAccessibilitySettings" -> {
                        openSettingsSafely(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(true)
                    }

                    "openDndSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            openSettingsSafely(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS))
                        }
                        result.success(true)
                    }

                    "openNotificationSettings" -> {
                        val intent = Intent().apply {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                action = Settings.ACTION_APP_NOTIFICATION_SETTINGS
                                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            } else {
                                action = Settings.ACTION_APPLICATION_DETAILS_SETTINGS
                                data = android.net.Uri.parse("package:$packageName")
                            }
                        }
                        openSettingsSafely(intent)
                        result.success(true)
                    }

                    // Real Do Not Disturb toggle
                    "setDndEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        result.success(setDnd(enabled))
                    }

                    // Screen awake toggle
                    "setKeepScreenOn" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        runOnUiThread {
                            if (enabled) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            }
                        }
                        result.success(true)
                    }

                    // Update shield config for ReclaimBlockerService
                    "updateShieldConfig" -> {
                        val json = call.argument<String>("configJson") ?: "{}"
                        val prefs = getSharedPreferences(ReclaimBlockerService.PREFS_NAME, Context.MODE_PRIVATE)
                        prefs.edit().putString(ReclaimBlockerService.KEY_CONFIG, json).apply()
                        result.success(true)
                    }

                    // Foreground timer notification service
                    "updateTimerNotification" -> {
                        val active = call.argument<Boolean>("active") ?: false
                        if (active) {
                            val title = call.argument<String>("title") ?: "Focusing"
                            val subtitle = call.argument<String>("subtitle") ?: "Stay on task"
                            val strict = call.argument<Boolean>("strict") ?: false
                            FocusTimerService.startOrUpdate(this, title, subtitle, strict)
                        } else {
                            FocusTimerService.stop(this)
                        }
                        result.success(true)
                    }

                    // Real installed user apps list
                    "getInstalledApps" -> {
                        result.success(queryInstalledApps())
                    }

                    // Real UsageStatsManager screen time stats for today
                    "getTodayScreenTime" -> {
                        result.success(queryTodayUsageStats())
                    }

                    // Native procedural offline ambient audio mixer
                    "setAmbientMix" -> {
                        @Suppress("UNCHECKED_CAST")
                        val rawVols = call.argument<Map<String, Any>>("volumes") ?: emptyMap()
                        val vols = rawVols.mapValues { (it.value as? Number)?.toDouble() ?: 0.0 }
                        val master = (call.argument<Number>("master")?.toDouble()) ?: 0.7
                        val play = call.argument<Boolean>("play") ?: false
                        AmbientAudioEngine.setMix(vols, master, play)
                        result.success(true)
                    }

                    // Android native Share sheet for JSON backups or study squad invites
                    "shareText" -> {
                        val text = call.argument<String>("text") ?: ""
                        val title = call.argument<String>("title") ?: "Share"
                        try {
                            val share = Intent(Intent.ACTION_SEND).apply {
                                type = "text/plain"
                                putExtra(Intent.EXTRA_TEXT, text)
                            }
                            startActivity(Intent.createChooser(share, title))
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        AmbientAudioEngine.stop()
        super.onDestroy()
    }

    private fun openSettingsSafely(intent: Intent) {
        try {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
        } catch (_: Exception) {
            try {
                startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            } catch (_: Exception) {}
        }
    }

    private fun hasUsageStatsPermission(): Boolean {
        return try {
            val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    packageName
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    packageName
                )
            }
            mode == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            false
        }
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        return try {
            val expected = "$packageName/${ReclaimBlockerService::class.java.canonicalName}"
            val enabled = Settings.Secure.getString(
                contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
            ) ?: return false
            val splitter = TextUtils.SimpleStringSplitter(':')
            splitter.setString(enabled)
            while (splitter.hasNext()) {
                val component = splitter.next()
                if (component.equals(expected, ignoreCase = true) ||
                    component.equals("$packageName/.ReclaimBlockerService", ignoreCase = true)
                ) {
                    return true
                }
            }
            false
        } catch (_: Exception) {
            false
        }
    }

    private fun isDndPolicyGranted(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return nm.isNotificationPolicyAccessGranted
    }

    private fun areNotificationsEnabled(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.areNotificationsEnabled()
        } else {
            true
        }
    }

    private fun setDnd(enabled: Boolean): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        return try {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (!nm.isNotificationPolicyAccessGranted) return false
            nm.setInterruptionFilter(
                if (enabled) NotificationManager.INTERRUPTION_FILTER_PRIORITY
                else NotificationManager.INTERRUPTION_FILTER_ALL
            )
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun queryInstalledApps(): List<Map<String, Any>> {
        val pm = packageManager
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val activities = pm.queryIntentActivities(intent, PackageManager.MATCH_ALL)
        val seen = mutableSetOf<String>()
        val result = mutableListOf<Map<String, Any>>()

        for (ri in activities) {
            val pkg = ri.activityInfo?.packageName ?: continue
            if (pkg == packageName || !seen.add(pkg)) continue
            val appName = try {
                ri.loadLabel(pm).toString()
            } catch (_: Exception) {
                pkg
            }
            val isSystem = (ri.activityInfo.applicationInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0
            result.add(
                mapOf(
                    "packageName" to pkg,
                    "appName" to appName,
                    "isSystem" to isSystem
                )
            )
        }
        return result.sortedBy { (it["appName"] as String).lowercase() }
    }

    private fun queryTodayUsageStats(): Map<String, Any> {
        if (!hasUsageStatsPermission()) {
            return mapOf("granted" to false, "totalMinutes" to 0, "apps" to emptyList<Map<String, Any>>())
        }
        return try {
            val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val cal = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val start = cal.timeInMillis
            val end = System.currentTimeMillis()
            val stats = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, start, end)
            val pm = packageManager
            val perPkg = mutableMapOf<String, Long>()

            for (s in stats) {
                if (s.totalTimeInForeground >= 60_000L && s.packageName != packageName) {
                    perPkg[s.packageName] = (perPkg[s.packageName] ?: 0L) + s.totalTimeInForeground
                }
            }

            val items = perPkg.entries
                .sortedByDescending { it.value }
                .take(15)
                .map { (pkg, ms) ->
                    val label = try {
                        val info = pm.getApplicationInfo(pkg, 0)
                        pm.getApplicationLabel(info).toString()
                    } catch (_: Exception) {
                        pkg.substringAfterLast('.')
                    }
                    mapOf(
                        "packageName" to pkg,
                        "appName" to label,
                        "minutes" to (ms / 60_000L).toInt()
                    )
                }

            val total = items.sumOf { (it["minutes"] as Int) }
            mapOf("granted" to true, "totalMinutes" to total, "apps" to items)
        } catch (_: Exception) {
            mapOf("granted" to false, "totalMinutes" to 0, "apps" to emptyList<Map<String, Any>>())
        }
    }
}

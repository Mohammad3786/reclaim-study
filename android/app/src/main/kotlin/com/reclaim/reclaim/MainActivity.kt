package com.reclaim.reclaim

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.text.TextUtils
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "com.reclaim.study/native"

    companion object {
        private val POPULAR_SYSTEM_DISTRACTIONS = setOf(
            "com.google.android.youtube",
            "com.android.chrome",
            "com.google.android.apps.youtube.music",
            "com.sec.android.app.sbrowser",
            "com.android.vending"
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Atomic persistent local JSON state storage
                    "readState" -> {
                        try {
                            val file = File(filesDir, "reclaim_state.json")
                            if (file.exists()) {
                                result.success(file.readText(Charsets.UTF_8))
                            } else {
                                result.success(null)
                            }
                        } catch (_: Exception) {
                            result.success(null)
                        }
                    }

                    "writeState" -> {
                        try {
                            val payload = call.argument<String>("data") ?: ""
                            val tmp = File(filesDir, "reclaim_state.json.tmp")
                            val target = File(filesDir, "reclaim_state.json")
                            tmp.writeText(payload, Charsets.UTF_8)
                            if (!tmp.renameTo(target)) {
                                target.writeText(payload, Charsets.UTF_8)
                                tmp.delete()
                            }
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    // Full permissions + live blocker engine diagnostics
                    "getPermissionsStatus" -> {
                        val now = System.currentTimeMillis()
                        val hb = ShieldRuleEngine.lastHeartbeatMs
                        val hbAge = if (hb > 0L) ((now - hb) / 1000L).toInt() else -1
                        result.success(
                            mapOf(
                                "usageAccess" to UsageMonitor.hasUsagePermission(this),
                                "accessibility" to isAccessibilityServiceEnabled(),
                                "accessibilityConnected" to ShieldRuleEngine.serviceConnected,
                                "overlay" to OverlayShieldManager.hasOverlayPermission(this),
                                "batteryExempt" to isIgnoringBatteryOptimizations(),
                                "dndPolicy" to isDndPolicyGranted(),
                                "notifications" to areNotificationsEnabled(),
                                "watchdogRunning" to ShieldRuleEngine.watchdogRunning,
                                "heartbeatAgeSec" to hbAge,
                                "lastSeenPackage" to ShieldRuleEngine.lastSeenPackage,
                                "lastUrlDetected" to ShieldRuleEngine.lastUrlDetected,
                                "lastError" to ShieldRuleEngine.lastError,
                                "blockedCount" to ShieldRuleEngine.getTodayBlockedCount(this)
                            )
                        )
                    }

                    "openAppInfoSettings" -> {
                        openSettingsSafely(
                            Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.parse("package:$packageName")
                            )
                        )
                        result.success(true)
                    }

                    "openUsageSettings" -> {
                        openSettingsSafely(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                        result.success(true)
                    }

                    "openAccessibilitySettings" -> {
                        openSettingsSafely(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(true)
                    }

                    "openOverlaySettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            openSettingsSafely(
                                Intent(
                                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                    Uri.parse("package:$packageName")
                                )
                            )
                        }
                        result.success(true)
                    }

                    "requestIgnoreBatteryOptimizations" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            try {
                                val intent = Intent(
                                    Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                    Uri.parse("package:$packageName")
                                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(intent)
                            } catch (_: Exception) {
                                openSettingsSafely(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                            }
                        }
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
                                data = Uri.parse("package:$packageName")
                            }
                        }
                        openSettingsSafely(intent)
                        result.success(true)
                    }

                    // Test real native blocking overlay immediately
                    "testShieldOverlay" -> {
                        OverlayShieldManager.show(
                            context = this,
                            label = "Test Shield",
                            reason = "Overlay blocking is active on this device.",
                            isTest = true
                        )
                        result.success(true)
                    }

                    "getBlockedEventsLog" -> {
                        result.success(ShieldRuleEngine.getBlockedLog(this))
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

                    // Update shield config & ensure watchdog stays alive if protection rules exist
                    "updateShieldConfig" -> {
                        val json = call.argument<String>("configJson") ?: "{}"
                        ShieldRuleEngine.saveConfig(this, json)
                        if (ShieldRuleEngine.hasAnyActiveProtection(this)) {
                            FocusTimerService.startWatchdog(this)
                        }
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
                            if (ShieldRuleEngine.hasAnyActiveProtection(this)) {
                                FocusTimerService.startWatchdog(this)
                            } else {
                                FocusTimerService.stop(this)
                            }
                        }
                        result.success(true)
                    }

                    // Real installed apps sorted with user apps & common distractions first
                    "getInstalledApps" -> {
                        result.success(queryInstalledApps())
                    }

                    // Real UsageEvents screen time & launch counts since local midnight
                    "getTodayScreenTime" -> {
                        result.success(UsageMonitor.queryTodayApps(this))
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

                    // Android native Share sheet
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

    private fun isIgnoringBatteryOptimizations(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            pm.isIgnoringBatteryOptimizations(packageName)
        } else {
            true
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
            val flags = ri.activityInfo.applicationInfo.flags
            val isSystem = (flags and ApplicationInfo.FLAG_SYSTEM) != 0 &&
                (flags and ApplicationInfo.FLAG_UPDATED_SYSTEM_APP) == 0 &&
                !POPULAR_SYSTEM_DISTRACTIONS.contains(pkg)
            result.add(
                mapOf(
                    "packageName" to pkg,
                    "appName" to appName,
                    "isSystem" to isSystem
                )
            )
        }
        return result.sortedWith(
            compareBy<Map<String, Any>>(
                { it["isSystem"] as Boolean },
                { (it["appName"] as String).lowercase() }
            )
        )
    }
}

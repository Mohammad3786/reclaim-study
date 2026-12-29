package com.reclaim.reclaim

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper

/**
 * Dual-purpose foreground service:
 * 1. Displays live ticking countdown notification (computed directly from epoch time!).
 * 2. Runs a lightweight 1.2s UsageEvents foreground app watchdog so blocking & daily
 *    quotas keep enforcing even if Accessibility is sluggish or paused by OEM skins.
 */
class FocusTimerService : Service() {

    companion object {
        const val CHANNEL_ID = "reclaim_focus_timer"
        const val NOTIFICATION_ID = 4107
        const val ACTION_START_UPDATE = "com.reclaim.reclaim.TIMER_UPDATE"
        const val ACTION_WATCHDOG = "com.reclaim.reclaim.WATCHDOG"
        const val ACTION_STOP = "com.reclaim.reclaim.TIMER_STOP"
        const val EXTRA_TITLE = "title"
        const val EXTRA_SUBTITLE = "subtitle"
        const val EXTRA_STRICT = "strict"

        fun startOrUpdate(context: Context, title: String, subtitle: String, strict: Boolean) {
            val intent = Intent(context, FocusTimerService::class.java).apply {
                action = ACTION_START_UPDATE
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_SUBTITLE, subtitle)
                putExtra(EXTRA_STRICT, strict)
            }
            launchService(context, intent)
        }

        fun startWatchdog(context: Context) {
            val intent = Intent(context, FocusTimerService::class.java).apply {
                action = ACTION_WATCHDOG
            }
            launchService(context, intent)
        }

        private fun launchService(context: Context, intent: Intent) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (_: Exception) {}
        }

        fun stop(context: Context) {
            try {
                context.stopService(Intent(context, FocusTimerService::class.java))
            } catch (_: Exception) {}
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var lastTitle = "Reclaim Shield Active"
    private var lastSubtitle = "Monitoring focus rules & daily quotas locally"
    private var lastStrict = false
    private var lastWatchdogBlockMs = 0L
    private var lastNotifUpdateMs = 0L
    private var runningLoop = false

    private val watchdogRunnable = object : Runnable {
        override fun run() {
            if (!runningLoop) return
            try {
                val cfg = ShieldRuleEngine.getConfig(this@FocusTimerService)
                val now = System.currentTimeMillis()
                val focusActive = cfg != null && ShieldRuleEngine.isFocusSessionActive(cfg, now)
                val strict = cfg != null && ShieldRuleEngine.isStrictActive(cfg, now)
                val hasAny = ShieldRuleEngine.hasAnyActiveProtection(this@FocusTimerService)

                if (!hasAny) {
                    stopSelf()
                    return
                }

                // Poll current foreground app via UsageEvents (backup engine to AccessibilityService)
                if (UsageMonitor.hasUsagePermission(this@FocusTimerService)) {
                    val fgPkg = UsageMonitor.getCurrentForegroundPackage(this@FocusTimerService)
                    if (fgPkg != null && now - lastWatchdogBlockMs > 1800L) {
                        val decision = ShieldRuleEngine.evaluateApp(this@FocusTimerService, fgPkg)
                        if (decision.shouldBlock) {
                            lastWatchdogBlockMs = now
                            ShieldRuleEngine.recordBlockedEvent(
                                this@FocusTimerService,
                                decision.label,
                                decision.reason
                            )
                            OverlayShieldManager.show(
                                this@FocusTimerService,
                                decision.label,
                                decision.reason
                            )
                        }
                    }
                }

                // Keep foreground notification accurate even when Flutter UI is closed
                if (now - lastNotifUpdateMs >= 4000L && cfg != null) {
                    lastNotifUpdateMs = now
                    val quickActive = ShieldRuleEngine.isQuickBlockActive(cfg, now)
                    val notifTitle = when {
                        focusActive -> "Focusing • ${ShieldRuleEngine.remainingLabel(cfg, now)}"
                        quickActive -> ShieldRuleEngine.quickBlockRemainingLabel(cfg, now)
                        else -> {
                            val sched = ShieldRuleEngine.activeScheduleName(cfg)
                            if (sched != null) "Schedule • $sched" else "Reclaim Shield Active"
                        }
                    }
                    val notifSub = if (strict) {
                        "Strict Mode locked • Distractions shielded"
                    } else if (focusActive || quickActive) {
                        "${ShieldRuleEngine.getTodayBlockedCount(this@FocusTimerService)} blocked today • Shield armed"
                    } else {
                        "${ShieldRuleEngine.getTodayBlockedCount(this@FocusTimerService)} blocked today • Rules armed"
                    }
                    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    nm.notify(NOTIFICATION_ID, buildNotification(notifTitle, notifSub, strict))
                }
            } catch (e: Exception) {
                ShieldRuleEngine.lastError = e.message ?: e.javaClass.simpleName
            }
            handler.postDelayed(this, 1000L)
        }
    }

    override fun onCreate() {
        super.onCreate()
        createChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            runningLoop = false
            ShieldRuleEngine.watchdogRunning = false
            handler.removeCallbacks(watchdogRunnable)
            if (ShieldRuleEngine.hasAnyActiveProtection(this)) {
                startForeground(
                    NOTIFICATION_ID,
                    buildNotification(
                        "Reclaim Shield Active",
                        "Monitoring rules, schedules & quotas locally",
                        false
                    )
                )
                runningLoop = true
                ShieldRuleEngine.watchdogRunning = true
                handler.postDelayed(watchdogRunnable, 1200L)
                return START_STICKY
            }
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }

        intent?.getStringExtra(EXTRA_TITLE)?.let { lastTitle = it }
        intent?.getStringExtra(EXTRA_SUBTITLE)?.let { lastSubtitle = it }
        if (intent?.hasExtra(EXTRA_STRICT) == true) {
            lastStrict = intent.getBooleanExtra(EXTRA_STRICT, false)
        }

        try {
            startForeground(NOTIFICATION_ID, buildNotification(lastTitle, lastSubtitle, lastStrict))
        } catch (e: Exception) {
            ShieldRuleEngine.lastError = e.message ?: e.javaClass.simpleName
        }
        if (!runningLoop) {
            runningLoop = true
            ShieldRuleEngine.watchdogRunning = true
            handler.postDelayed(watchdogRunnable, 1000L)
        }
        return START_STICKY
    }

    override fun onDestroy() {
        runningLoop = false
        ShieldRuleEngine.watchdogRunning = false
        handler.removeCallbacks(watchdogRunnable)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Focus Timer & Shield",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Active focus countdown and background app shield watchdog"
                setShowBadge(false)
            }
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(title: String, subtitle: String, strict: Boolean): Notification {
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val pendingIntent = PendingIntent.getActivity(this, 0, launchIntent, piFlags)

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        return builder
            .setContentTitle(if (strict) "$title  •  Strict" else title)
            .setContentText(subtitle)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(pendingIntent)
            .setColor(0xFF34D399.toInt())
            .build()
    }
}

package com.reclaim.reclaim

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Automatically resumes Reclaim's shield watchdog after device reboot whenever
 * schedules, app quotas, always-blocked apps, or a Strict Mode session are active.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED || action == "android.intent.action.QUICKBOOT_POWERON") {
            if (ShieldRuleEngine.hasAnyActiveProtection(context)) {
                FocusTimerService.startWatchdog(context)
            }
        }
    }
}

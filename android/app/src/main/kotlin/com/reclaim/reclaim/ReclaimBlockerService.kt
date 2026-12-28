package com.reclaim.reclaim

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import org.json.JSONArray
import org.json.JSONObject

/**
 * Local-only AccessibilityService implementing Regain-style app blocking,
 * Instagram Reels / YouTube Shorts / Snapchat Spotlight / Facebook Reels blocking,
 * YouTube Study Mode filtering, and distracting website blocking.
 *
 * Zero data leaves the device. All rules are stored in SharedPreferences.
 */
class ReclaimBlockerService : AccessibilityService() {

    companion object {
        const val PREFS_NAME = "reclaim_shield_prefs"
        const val KEY_CONFIG = "shield_config_json"
        const val KEY_BLOCKED_COUNT = "blocked_distractions_count"

        private val BROWSER_PACKAGES = setOf(
            "com.android.chrome",
            "com.brave.browser",
            "org.mozilla.firefox",
            "com.opera.browser",
            "com.microsoft.emmx",
            "com.sec.android.app.sbrowser",
            "com.duckduckgo.mobile.android"
        )
    }

    private val handler = Handler(Looper.getMainLooper())
    private var lastActionMs = 0L

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        event ?: return
        val pkg = event.packageName?.toString() ?: return
        if (pkg == packageName || pkg == "com.android.systemui") return

        val now = System.currentTimeMillis()
        if (now - lastActionMs < 650) return

        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_CONFIG, null) ?: return
        val cfg = try {
            JSONObject(raw)
        } catch (_: Exception) {
            return
        }

        val sessionActive = cfg.optBoolean("sessionActive", false)
        val strictMode = cfg.optBoolean("strictMode", false)
        val remainingText = cfg.optString("remainingText", "Focus session running")
        val blockedPkgs = jsonArrayToSet(cfg.optJSONArray("blockedPackages"))
        val alwaysBlockedPkgs = jsonArrayToSet(cfg.optJSONArray("alwaysBlockedPackages"))
        val blockedSites = jsonArrayToSet(cfg.optJSONArray("blockedSites"))
        val blockReels = cfg.optBoolean("blockInstagramReels", true)
        val blockShorts = cfg.optBoolean("blockYoutubeShorts", true)
        val blockSnapchat = cfg.optBoolean("blockSnapchatSpotlight", true)
        val blockFbReels = cfg.optBoolean("blockFacebookReels", true)
        val ytStudyMode = cfg.optBoolean("youtubeStudyMode", false)
        val siteBlocking = cfg.optBoolean("siteBlockingEnabled", true)
        val scheduleActive = cfg.optBoolean("scheduleActive", false)

        // 1. Strict uninstall-prevention nudge (only when Strict Mode is active)
        if (sessionActive && strictMode && pkg == "com.android.settings") {
            val root = rootInActiveWindow
            if (root != null && containsAnyText(root, listOf("reclaim", "uninstall", "force stop", "accessibility"))) {
                val txt = collectVisibleText(root).lowercase()
                if (txt.contains("reclaim") && (txt.contains("uninstall") || txt.contains("force stop") || txt.contains("use reclaim"))) {
                    triggerBlockOverlay(
                        label = "Strict Mode Lock",
                        reason = "Cannot disable or uninstall during Strict Mode ($remainingText)",
                        prefs = prefs
                    )
                    return
                }
            }
        }

        // 2. Full app blocking during Focus Session, active schedule, or always-blocked list
        val shouldBlockApp = alwaysBlockedPkgs.contains(pkg) ||
            ((sessionActive || scheduleActive) && blockedPkgs.contains(pkg))

        if (shouldBlockApp) {
            val label = resolveAppName(pkg)
            val reason = when {
                sessionActive && strictMode -> "Strict Mode active • $remainingText left"
                sessionActive -> "Focus session active • $remainingText left"
                scheduleActive -> "Scheduled Study Block is active"
                else -> "Blocked by your Reclaim Shield rule"
            }
            triggerBlockOverlay(label, reason, prefs)
            return
        }

        // 3. Targeted Reels / Shorts / Spotlight blocking (keeps DMs & lectures usable!)
        val root = rootInActiveWindow ?: return

        if (blockReels && pkg == "com.instagram.android") {
            if (hasViewId(root, listOf(
                    "com.instagram.android:id/clips_viewer_view_pager",
                    "com.instagram.android:id/clips_video_container"
                ))) {
                bounceBack(prefs)
                return
            }
        }

        if (pkg == "com.google.android.youtube") {
            if (blockShorts || ytStudyMode) {
                if (hasViewId(root, listOf(
                        "com.google.android.youtube:id/reel_player_page_container",
                        "com.google.android.youtube:id/reel_watch_fragment_root"
                    ))) {
                    bounceBack(prefs)
                    return
                }
            }
            if (ytStudyMode && sessionActive) {
                val ytText = collectVisibleText(root).lowercase()
                val whitelist = jsonArrayToSet(cfg.optJSONArray("youtubeWhitelist"))
                if (whitelist.isNotEmpty() && ytText.contains("shorts")) {
                    // Only block obvious shorts feed markers during study mode
                    if (hasViewId(root, listOf("com.google.android.youtube:id/reel_recycler"))) {
                        bounceBack(prefs)
                        return
                    }
                }
            }
        }

        if (blockSnapchat && pkg == "com.snapchat.android") {
            if (hasViewId(root, listOf("com.snapchat.android:id/spotlight_fragment_container"))) {
                bounceBack(prefs)
                return
            }
        }

        if (blockFbReels && pkg == "com.facebook.katana") {
            if (containsAnyText(root, listOf("reels and short videos", "watch reels"))) {
                bounceBack(prefs)
                return
            }
        }

        // 4. Browser distracting website blocker
        if (siteBlocking && (sessionActive || scheduleActive) && BROWSER_PACKAGES.contains(pkg) && blockedSites.isNotEmpty()) {
            val urlText = findUrlBarText(root, pkg)?.lowercase() ?: return
            for (domain in blockedSites) {
                if (domain.isNotBlank() && urlText.contains(domain.lowercase())) {
                    triggerBlockOverlay(
                        label = domain,
                        reason = "Distracting site blocked • $remainingText",
                        prefs = prefs
                    )
                    return
                }
            }
        }
    }

    override fun onInterrupt() {}

    private fun triggerBlockOverlay(label: String, reason: String, prefs: android.content.SharedPreferences) {
        lastActionMs = System.currentTimeMillis()
        incrementBlockedCount(prefs)
        handler.post {
            try {
                val i = Intent(this, BlockOverlayActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                    putExtra("blocked_label", label)
                    putExtra("reason", reason)
                }
                startActivity(i)
            } catch (_: Exception) {}
        }
    }

    private fun bounceBack(prefs: android.content.SharedPreferences) {
        lastActionMs = System.currentTimeMillis()
        incrementBlockedCount(prefs)
        performGlobalAction(GLOBAL_ACTION_BACK)
    }

    private fun incrementBlockedCount(prefs: android.content.SharedPreferences) {
        val current = prefs.getInt(KEY_BLOCKED_COUNT, 0)
        prefs.edit().putInt(KEY_BLOCKED_COUNT, current + 1).apply()
    }

    private fun resolveAppName(pkg: String): String {
        return try {
            val info = packageManager.getApplicationInfo(pkg, 0)
            packageManager.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            pkg.substringAfterLast('.')
        }
    }

    private fun hasViewId(root: AccessibilityNodeInfo, ids: List<String>): Boolean {
        for (id in ids) {
            val matches = try {
                root.findAccessibilityNodeInfosByViewId(id)
            } catch (_: Exception) {
                null
            }
            if (!matches.isNullOrEmpty()) return true
        }
        return false
    }

    private fun findUrlBarText(root: AccessibilityNodeInfo, pkg: String): String? {
        val candidateIds = listOf(
            "$pkg:id/url_bar",
            "$pkg:id/mozac_browser_toolbar_url_view",
            "$pkg:id/location_bar_edit_text",
            "$pkg:id/search_box_text"
        )
        for (id in candidateIds) {
            val nodes = try {
                root.findAccessibilityNodeInfosByViewId(id)
            } catch (_: Exception) {
                null
            }
            if (!nodes.isNullOrEmpty()) {
                val txt = nodes[0].text?.toString()
                if (!txt.isNullOrBlank()) return txt
            }
        }
        return null
    }

    private fun containsAnyText(root: AccessibilityNodeInfo, terms: List<String>): Boolean {
        for (term in terms) {
            val matches = try {
                root.findAccessibilityNodeInfosByText(term)
            } catch (_: Exception) {
                null
            }
            if (!matches.isNullOrEmpty()) return true
        }
        return false
    }

    private fun collectVisibleText(node: AccessibilityNodeInfo?, depth: Int = 0): String {
        if (node == null || depth > 5) return ""
        val sb = StringBuilder()
        node.text?.let { sb.append(it).append(' ') }
        node.contentDescription?.let { sb.append(it).append(' ') }
        for (i in 0 until node.childCount.coerceAtMost(12)) {
            sb.append(collectVisibleText(node.getChild(i), depth + 1))
        }
        return sb.toString()
    }

    private fun jsonArrayToSet(arr: JSONArray?): Set<String> {
        if (arr == null) return emptySet()
        val out = mutableSetOf<String>()
        for (i in 0 until arr.length()) {
            val v = arr.optString(i)
            if (!v.isNullOrBlank()) out.add(v)
        }
        return out
    }
}

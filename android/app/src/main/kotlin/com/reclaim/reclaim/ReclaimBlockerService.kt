package com.reclaim.reclaim

import android.accessibilityservice.AccessibilityService
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Toast

/**
 * Dual-engine local-only AccessibilityService:
 * 1. Enforces always-blocked apps, active Focus/Strict Mode sessions (epoch clock),
 *    live schedules, and REAL daily app quotas via ShieldRuleEngine + OverlayShieldManager.
 * 2. Stops doomscrolling: Instagram Reels, YouTube Shorts, Snapchat Spotlight, Facebook Reels.
 * 3. Blocks distracting websites in Chrome, Brave, Firefox, Edge, Opera, Samsung Internet, DuckDuckGo, Kiwi, Vivaldi.
 * 4. Protects Reclaim from being uninstalled or disabled during active Strict Mode.
 */
class ReclaimBlockerService : AccessibilityService() {

    companion object {
        private val BROWSER_PACKAGES = setOf(
            "com.android.chrome",
            "com.chrome.beta",
            "com.brave.browser",
            "org.mozilla.firefox",
            "org.mozilla.focus",
            "com.opera.browser",
            "com.opera.mini.native",
            "com.microsoft.emmx",
            "com.sec.android.app.sbrowser",
            "com.duckduckgo.mobile.android",
            "com.kiwibrowser.browser",
            "com.vivaldi.browser"
        )
    }

    private val handler = Handler(Looper.getMainLooper())
    private var lastBlockMs = 0L
    private var lastBounceMs = 0L
    private var lastToastMs = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        // Ensure foreground watchdog is running if any schedule/quota/session is active
        if (ShieldRuleEngine.hasAnyActiveProtection(this)) {
            FocusTimerService.startWatchdog(this)
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        event ?: return
        val pkg = event.packageName?.toString() ?: return
        if (pkg == packageName || pkg == "com.android.systemui") return

        val now = System.currentTimeMillis()
        val cfg = ShieldRuleEngine.getConfig(this) ?: return
        val focusActive = ShieldRuleEngine.isFocusSessionActive(cfg, now)
        val strictMode = ShieldRuleEngine.isStrictActive(cfg, now)
        val schedName = ShieldRuleEngine.activeScheduleName(cfg)

        // 1. Strict Mode anti-uninstall / anti-disable guard
        if (strictMode && pkg == "com.android.settings" && now - lastBlockMs > 850L) {
            val root = rootInActiveWindow
            if (root != null) {
                val txt = collectVisibleText(root, maxDepth = 6).lowercase()
                if (txt.contains("reclaim") && (
                        txt.contains("uninstall") ||
                        txt.contains("force stop") ||
                        txt.contains("use reclaim") ||
                        txt.contains("reclaim focus")
                    )) {
                    lastBlockMs = now
                    val rem = ShieldRuleEngine.remainingLabel(cfg, now)
                    val reason = "Cannot disable or uninstall during Strict Mode • $rem"
                    ShieldRuleEngine.recordBlockedEvent(this, "Strict Mode Guard", reason)
                    performGlobalAction(GLOBAL_ACTION_HOME)
                    OverlayShieldManager.show(this, "Strict Mode Lock", reason)
                    return
                }
            }
        }

        // 2. Full app block (always-blocked, Focus/Strict session, live schedule, OR real daily quota!)
        val decision = ShieldRuleEngine.evaluateApp(this, pkg)
        if (decision.shouldBlock && now - lastBlockMs > 850L) {
            lastBlockMs = now
            ShieldRuleEngine.recordBlockedEvent(this, decision.label, decision.reason)
            performGlobalAction(GLOBAL_ACTION_HOME)
            OverlayShieldManager.show(this, decision.label, decision.reason)
            return
        }

        // 3. Targeted Doomscroll Blockers (keeps DMs & lectures usable!)
        if (now - lastBounceMs < 750L) return
        val root = rootInActiveWindow ?: return

        val blockReels = cfg.optBoolean("blockInstagramReels", true)
        val blockShorts = cfg.optBoolean("blockYoutubeShorts", true)
        val blockSnapchat = cfg.optBoolean("blockSnapchatSpotlight", true)
        val blockFbReels = cfg.optBoolean("blockFacebookReels", true)
        val ytStudyMode = cfg.optBoolean("youtubeStudyMode", false)
        val siteBlocking = cfg.optBoolean("siteBlockingEnabled", true)

        if (blockReels && (pkg == "com.instagram.android" || pkg == "com.instagram.lite")) {
            val inReels = hasViewId(root, listOf(
                "com.instagram.android:id/clips_viewer_view_pager",
                "com.instagram.android:id/clips_video_container",
                "com.instagram.android:id/clips_swipe_refresh_container",
                "com.instagram.android:id/clips_tab_bar_icon_overlay"
            )) || hasSelectedTabDescription(root, listOf("reels"))
            if (inReels) {
                bounceBack("Instagram Reels", "Reels blocked — stay intentional")
                return
            }
        }

        if (pkg == "com.google.android.youtube" || pkg == "app.revanced.android.youtube") {
            if (blockShorts || ytStudyMode) {
                val inShorts = hasViewId(root, listOf(
                    "com.google.android.youtube:id/reel_player_page_container",
                    "com.google.android.youtube:id/reel_watch_fragment_root",
                    "com.google.android.youtube:id/reel_recycler",
                    "com.google.android.youtube:id/reel_player_underlay"
                )) || hasSelectedTabDescription(root, listOf("shorts"))
                if (inShorts) {
                    bounceBack("YouTube Shorts", "Shorts blocked — keep learning")
                    return
                }
            }
            if (ytStudyMode && focusActive) {
                val whitelist = ShieldRuleEngine.jsonArrayToSet(cfg.optJSONArray("youtubeWhitelist"))
                if (whitelist.isNotEmpty()) {
                    val isVideoWatch = hasViewId(root, listOf(
                        "com.google.android.youtube:id/watch_player",
                        "com.google.android.youtube:id/player_view"
                    ))
                    if (isVideoWatch) {
                        val txt = collectVisibleText(root, maxDepth = 5).lowercase()
                        val allowed = whitelist.any { txt.contains(it.lowercase()) }
                        val isSearch = txt.contains("search youtube") || txt.contains("clear search")
                        if (!allowed && !isSearch && txt.length > 40) {
                            bounceBack("YouTube Study Mode", "Only whitelisted study channels allowed during focus")
                            return
                        }
                    }
                }
            }
        }

        if (blockSnapchat && pkg == "com.snapchat.android") {
            val inSpotlight = hasViewId(root, listOf(
                "com.snapchat.android:id/spotlight_fragment_container",
                "com.snapchat.android:id/opera_viewer_root"
            )) || hasSelectedTabDescription(root, listOf("spotlight"))
            if (inSpotlight) {
                bounceBack("Snapchat Spotlight", "Spotlight blocked — stay focused")
                return
            }
        }

        if (blockFbReels && (pkg == "com.facebook.katana" || pkg == "com.facebook.lite")) {
            val inFbReels = hasViewId(root, listOf(
                "com.facebook.katana:id/fb_reels_viewer_root"
            )) || hasSelectedTabDescription(root, listOf("reels"))
            if (inFbReels) {
                bounceBack("Facebook Reels", "Reels blocked — stay focused")
                return
            }
        }

        // 4. Browser distracting website blocker (active during focus, schedule, or always when enabled)
        val enforceSites = siteBlocking && (focusActive || schedName != null)
        if (enforceSites && BROWSER_PACKAGES.contains(pkg)) {
            val blockedSites = ShieldRuleEngine.jsonArrayToSet(cfg.optJSONArray("blockedSites"))
            if (blockedSites.isNotEmpty()) {
                val url = findUrlBarText(root, pkg)?.lowercase() ?: return
                for (domain in blockedSites) {
                    val clean = domain.trim().lowercase()
                    if (clean.isNotEmpty() && url.contains(clean)) {
                        lastBlockMs = now
                        val rem = if (focusActive) ShieldRuleEngine.remainingLabel(cfg, now) else (schedName ?: "Schedule active")
                        val reason = "Blocked website • $rem"
                        ShieldRuleEngine.recordBlockedEvent(this, clean, reason)
                        performGlobalAction(GLOBAL_ACTION_BACK)
                        OverlayShieldManager.show(this, clean, reason)
                        return
                    }
                }
            }
        }
    }

    override fun onInterrupt() {}

    private fun bounceBack(label: String, reason: String) {
        val now = System.currentTimeMillis()
        lastBounceMs = now
        ShieldRuleEngine.recordBlockedEvent(this, label, reason)
        performGlobalAction(GLOBAL_ACTION_BACK)
        if (now - lastToastMs > 2200L) {
            lastToastMs = now
            handler.post {
                try {
                    Toast.makeText(applicationContext, "Reclaim: $reason", Toast.LENGTH_SHORT).show()
                } catch (_: Exception) {}
            }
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

    private fun hasSelectedTabDescription(node: AccessibilityNodeInfo?, terms: List<String>, depth: Int = 0): Boolean {
        if (node == null || depth > 5) return false
        if (node.isSelected) {
            val desc = node.contentDescription?.toString()?.lowercase() ?: ""
            val txt = node.text?.toString()?.lowercase() ?: ""
            if (terms.any { desc.contains(it) || txt == it }) return true
        }
        for (i in 0 until node.childCount.coerceAtMost(14)) {
            if (hasSelectedTabDescription(node.getChild(i), terms, depth + 1)) return true
        }
        return false
    }

    private fun findUrlBarText(root: AccessibilityNodeInfo, pkg: String): String? {
        val candidateIds = listOf(
            "$pkg:id/url_bar",
            "$pkg:id/mozac_browser_toolbar_url_view",
            "$pkg:id/location_bar_edit_text",
            "$pkg:id/search_box_text",
            "$pkg:id/omnibox_text_field",
            "com.android.chrome:id/url_bar",
            "com.brave.browser:id/url_bar",
            "com.microsoft.emmx:id/url_bar",
            "com.sec.android.app.sbrowser:id/location_bar_edit_text",
            "com.duckduckgo.mobile.android:id/omnibarTextInput"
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

    private fun collectVisibleText(node: AccessibilityNodeInfo?, maxDepth: Int, depth: Int = 0): String {
        if (node == null || depth > maxDepth) return ""
        val sb = StringBuilder()
        node.text?.let { sb.append(it).append(' ') }
        node.contentDescription?.let { sb.append(it).append(' ') }
        for (i in 0 until node.childCount.coerceAtMost(14)) {
            sb.append(collectVisibleText(node.getChild(i), maxDepth, depth + 1))
        }
        return sb.toString()
    }
}

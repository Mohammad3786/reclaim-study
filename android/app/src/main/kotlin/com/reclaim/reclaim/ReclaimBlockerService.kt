package com.reclaim.reclaim

import android.accessibilityservice.AccessibilityService
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Toast

/**
 * Hardened AccessibilityService for Android 7–16:
 * - Tracks live serviceConnected + lastHeartbeatMs diagnostics so users can verify it's running
 * - Enforces Always-Block, Quick Lock, Focus/Strict sessions, Schedules, and Daily Quotas
 * - Scans ALL interactive windows (not just rootInActiveWindow!) for browser URL bars
 * - Blocks distracting domains & Reels/Shorts paths even outside a timer when Always-Block is ON
 * - Protects Reclaim from uninstall/disable during active Strict Mode
 */
class ReclaimBlockerService : AccessibilityService() {

    companion object {
        private val BROWSER_PACKAGES = setOf(
            "com.android.chrome",
            "com.chrome.beta",
            "com.chrome.dev",
            "com.chrome.canary",
            "com.brave.browser",
            "com.brave.browser_beta",
            "org.mozilla.firefox",
            "org.mozilla.fenix",
            "org.mozilla.focus",
            "com.opera.browser",
            "com.opera.mini.native",
            "com.microsoft.emmx",
            "com.sec.android.app.sbrowser",
            "com.duckduckgo.mobile.android",
            "com.kiwibrowser.browser",
            "com.vivaldi.browser",
            "com.yandex.browser",
            "com.UCMobile.intl",
            "com.heytap.browser",
            "com.mi.globalbrowser"
        )

        private val URL_BAR_IDS = listOf(
            "url_bar",
            "mozac_browser_toolbar_url_view",
            "location_bar_edit_text",
            "search_box_text",
            "omnibox_text_field",
            "omnibarTextInput",
            "url_field",
            "address_bar",
            "url_edit",
            "addressbar_url",
            "title"
        )
    }

    private val handler = Handler(Looper.getMainLooper())
    private var lastBlockMs = 0L
    private var lastBounceMs = 0L
    private var lastToastMs = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        ShieldRuleEngine.serviceConnected = true
        ShieldRuleEngine.lastHeartbeatMs = System.currentTimeMillis()
        if (ShieldRuleEngine.hasAnyActiveProtection(this)) {
            FocusTimerService.startWatchdog(this)
        }
    }

    override fun onUnbind(intent: android.content.Intent?): Boolean {
        ShieldRuleEngine.serviceConnected = false
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        ShieldRuleEngine.serviceConnected = false
        super.onDestroy()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        event ?: return
        val now = System.currentTimeMillis()
        ShieldRuleEngine.serviceConnected = true
        ShieldRuleEngine.lastHeartbeatMs = now

        val pkg = event.packageName?.toString() ?: return
        if (pkg == packageName || pkg == "com.android.systemui") return
        ShieldRuleEngine.lastSeenPackage = pkg

        val cfg = ShieldRuleEngine.getConfig(this) ?: return
        val focusActive = ShieldRuleEngine.isFocusSessionActive(cfg, now)
        val strictMode = ShieldRuleEngine.isStrictActive(cfg, now)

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

        // 2. Full app block (Always-Block, Quick Lock, Focus/Strict, Live Schedule, OR Daily Quota)
        val decision = ShieldRuleEngine.evaluateApp(this, pkg)
        if (decision.shouldBlock && now - lastBlockMs > 850L) {
            lastBlockMs = now
            ShieldRuleEngine.recordBlockedEvent(this, decision.label, decision.reason)
            performGlobalAction(GLOBAL_ACTION_HOME)
            OverlayShieldManager.show(this, decision.label, decision.reason)
            return
        }

        // 3. Browser Website Blocking — works ALWAYS when Always-Block is ON!
        if (BROWSER_PACKAGES.contains(pkg) && ShieldRuleEngine.shouldEnforceWebsites(cfg, now)) {
            if (now - lastBlockMs > 950L) {
                val urlCandidate = findBrowserUrl(pkg)
                if (urlCandidate != null) {
                    ShieldRuleEngine.lastUrlDetected = urlCandidate
                    val matched = ShieldRuleEngine.matchBlockedUrl(urlCandidate, cfg)
                    if (matched != null) {
                        lastBlockMs = now
                        val rem = ShieldRuleEngine.remainingLabel(cfg, now)
                        val reason = "Website blocked • $rem"
                        ShieldRuleEngine.recordBlockedEvent(this, matched, reason)
                        performGlobalAction(GLOBAL_ACTION_BACK)
                        OverlayShieldManager.show(this, matched, reason)
                        return
                    }
                }
            }
        }

        // 4. Native App Reels / Shorts / Spotlight Blockers
        if (now - lastBounceMs < 750L) return
        val root = rootInActiveWindow ?: return

        val blockReels = cfg.optBoolean("blockInstagramReels", true)
        val blockShorts = cfg.optBoolean("blockYoutubeShorts", true)
        val blockSnapchat = cfg.optBoolean("blockSnapchatSpotlight", true)
        val blockFbReels = cfg.optBoolean("blockFacebookReels", true)
        val ytStudyMode = cfg.optBoolean("youtubeStudyMode", false)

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
            if (ytStudyMode && (focusActive || ShieldRuleEngine.isQuickBlockActive(cfg, now))) {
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
                            bounceBack("YouTube Study Mode", "Only whitelisted study channels allowed right now")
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
    }

    override fun onInterrupt() {}

    /**
     * Scans ALL interactive windows plus rootInActiveWindow to reliably find
     * the browser's current URL even when Chrome uses popups, incognito, or split-screen.
     */
    private fun findBrowserUrl(pkg: String): String? {
        val roots = mutableListOf<AccessibilityNodeInfo>()
        try {
            rootInActiveWindow?.let { roots.add(it) }
        } catch (_: Exception) {}
        try {
            windows?.forEach { w ->
                val r = w.root
                if (r != null && (r.packageName?.toString() == pkg)) {
                    roots.add(r)
                }
            }
        } catch (_: Exception) {}

        // Pass 1: Known browser URL bar resource IDs
        for (root in roots) {
            for (suffix in URL_BAR_IDS) {
                val id = "$pkg:id/$suffix"
                val nodes = try {
                    root.findAccessibilityNodeInfosByViewId(id)
                } catch (_: Exception) {
                    null
                }
                if (!nodes.isNullOrEmpty()) {
                    for (node in nodes) {
                        if (node.isFocused) continue // user is mid-typing!
                        val t = node.text?.toString()?.trim()
                        if (!t.isNullOrBlank() && t.contains('.') && !t.contains(' ')) {
                            return t
                        }
                    }
                }
            }
        }

        // Pass 2: Smart fallback — scan non-focused EditText nodes (works on OEM browsers!)
        for (root in roots) {
            val found = scanEditTextForDomain(root, depth = 0)
            if (found != null) return found
        }
        return null
    }

    private fun scanEditTextForDomain(node: AccessibilityNodeInfo?, depth: Int): String? {
        if (node == null || depth > 7) return null
        val cls = node.className?.toString() ?: ""
        if ((cls.contains("EditText") || cls.contains("AutoComplete")) && !node.isFocused) {
            val txt = node.text?.toString()?.trim()
            if (!txt.isNullOrBlank() && txt.contains('.') && !txt.contains(' ') && txt.length < 180) {
                return txt
            }
        }
        for (i in 0 until node.childCount.coerceAtMost(12)) {
            val res = scanEditTextForDomain(node.getChild(i), depth + 1)
            if (res != null) return res
        }
        return null
    }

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

package com.reclaim.reclaim

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Full-screen WindowManager TYPE_APPLICATION_OVERLAY shield that reliably covers
 * blocked apps on Android 10-16 even when Background Activity Launches are restricted.
 * Falls back cleanly to GLOBAL_ACTION_HOME + BlockOverlayActivity if overlay permission isn't granted.
 */
object OverlayShieldManager {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var activeOverlay: View? = null
    private var activeWm: WindowManager? = null
    private var lastShownMs = 0L

    private val quotes = listOf(
        "The phone can wait. Your future self is watching.",
        "Deep focus is your quiet superpower.",
        "One distracted minute steals twenty minutes of flow.",
        "You committed to studying. Return to the peak.",
        "Discipline beats motivation every single day."
    )

    fun hasOverlayPermission(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(context)
        } else {
            true
        }
    }

    fun show(context: Context, label: String, reason: String, isTest: Boolean = false) {
        val now = System.currentTimeMillis()
        if (!isTest && now - lastShownMs < 900L && activeOverlay != null) return
        lastShownMs = now

        val appCtx = context.applicationContext
        mainHandler.post {
            if (hasOverlayPermission(appCtx)) {
                showWindowOverlay(appCtx, label, reason, isTest)
            } else {
                showActivityFallback(appCtx, label, reason)
            }
        }
    }

    fun dismiss(context: Context) {
        mainHandler.post {
            try {
                if (activeOverlay != null && activeWm != null) {
                    activeWm?.removeView(activeOverlay)
                }
            } catch (_: Exception) {}
            activeOverlay = null
            activeWm = null
        }
    }

    private fun showWindowOverlay(context: Context, label: String, reason: String, isTest: Boolean) {
        try {
            if (activeOverlay != null && activeWm != null) {
                activeWm?.removeView(activeOverlay)
                activeOverlay = null
            }

            val wm = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
            val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            }

            val lp = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.MATCH_PARENT,
                type,
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
                PixelFormat.TRANSLUCENT
            ).apply {
                gravity = Gravity.CENTER
            }

            val root = LinearLayout(context).apply {
                orientation = LinearLayout.VERTICAL
                gravity = Gravity.CENTER
                isFocusableInTouchMode = true
                setBackgroundColor(Color.parseColor("#FA0B1014"))
                setPadding(dp(context, 28), dp(context, 56), dp(context, 28), dp(context, 48))
                setOnKeyListener { _, keyCode, _ ->
                    keyCode == android.view.KeyEvent.KEYCODE_BACK
                }
            }

            val badge = TextView(context).apply {
                text = if (isTest) "SHIELD TEST PASSED" else "RECLAIM SHIELD"
                setTextColor(Color.parseColor("#34D399"))
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
                typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
                letterSpacing = 0.14f
                setPadding(dp(context, 14), dp(context, 7), dp(context, 14), dp(context, 7))
                background = GradientDrawable().apply {
                    setColor(Color.parseColor("#132C26"))
                    cornerRadius = dp(context, 99).toFloat()
                    setStroke(dp(context, 1), Color.parseColor("#2A5C4D"))
                }
            }

            val title = TextView(context).apply {
                text = if (isTest) "Real blocker overlay works!" else "$label is paused"
                setTextColor(Color.parseColor("#F3F6F9"))
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 27f)
                typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
                gravity = Gravity.CENTER
                setPadding(0, dp(context, 26), 0, dp(context, 10))
            }

            val sub = TextView(context).apply {
                text = reason
                setTextColor(Color.parseColor("#F5A623"))
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
                gravity = Gravity.CENTER
            }

            val countToday = ShieldRuleEngine.getTodayBlockedCount(context)
            val statPill = TextView(context).apply {
                text = if (countToday > 0) "$countToday distraction(s) blocked today" else "100% local on-device blocking"
                setTextColor(Color.parseColor("#A2B2C0"))
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
                setPadding(dp(context, 12), dp(context, 5), dp(context, 12), dp(context, 5))
                background = GradientDrawable().apply {
                    setColor(Color.parseColor("#1C2733"))
                    cornerRadius = dp(context, 99).toFloat()
                }
            }

            val quote = TextView(context).apply {
                text = "“${quotes.random()}”"
                setTextColor(Color.parseColor("#9BAAB7"))
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 15.5f)
                gravity = Gravity.CENTER
                setLineSpacing(dp(context, 4).toFloat(), 1.15f)
                setPadding(dp(context, 8), dp(context, 28), dp(context, 8), dp(context, 32))
            }

            val returnBtn = Button(context).apply {
                text = if (isTest) "Close Test Shield" else "Return to Reclaim"
                isAllCaps = false
                setTextColor(Color.parseColor("#07110E"))
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 15.5f)
                typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
                setPadding(dp(context, 24), dp(context, 14), dp(context, 24), dp(context, 14))
                background = GradientDrawable().apply {
                    setColor(Color.parseColor("#34D399"))
                    cornerRadius = dp(context, 16).toFloat()
                }
                setOnClickListener {
                    dismiss(context)
                    if (!isTest) {
                        val i = Intent(context, MainActivity::class.java).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                        }
                        try { context.startActivity(i) } catch (_: Exception) {}
                    }
                }
            }

            val homeBtn = TextView(context).apply {
                text = "Go to Home Screen"
                setTextColor(Color.parseColor("#8A9AA8"))
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
                setPadding(dp(context, 16), dp(context, 18), dp(context, 16), dp(context, 10))
                setOnClickListener {
                    dismiss(context)
                    val home = Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_HOME)
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    try { context.startActivity(home) } catch (_: Exception) {}
                }
            }

            val wrap = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                topMargin = dp(context, 14)
            }
            val full = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )

            root.addView(badge, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
            root.addView(title, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
            root.addView(sub, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
            root.addView(statPill, wrap)
            root.addView(quote, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
            root.addView(returnBtn, full)
            if (!isTest) root.addView(homeBtn, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))

            wm.addView(root, lp)
            activeWm = wm
            activeOverlay = root
        } catch (_: Exception) {
            showActivityFallback(context, label, reason)
        }
    }

    private fun showActivityFallback(context: Context, label: String, reason: String) {
        try {
            val i = Intent(context, BlockOverlayActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra("blocked_label", label)
                putExtra("reason", reason)
            }
            context.startActivity(i)
        } catch (_: Exception) {}
    }

    private fun dp(context: Context, value: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            context.resources.displayMetrics
        ).toInt()
    }
}

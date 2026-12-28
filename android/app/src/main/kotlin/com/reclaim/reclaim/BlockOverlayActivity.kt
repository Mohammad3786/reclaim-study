package com.reclaim.reclaim

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Full-screen dark obsidian shield displayed when the user tries to open a
 * blocked app or distracting site during an active focus session or schedule.
 */
class BlockOverlayActivity : Activity() {

    private val quotes = listOf(
        "The phone can wait. Your future self is watching.",
        "Deep focus is your quiet superpower.",
        "One distracted minute steals twenty minutes of flow.",
        "Stay the course — future you will be grateful.",
        "You came here to study. Return to the peak."
    )

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val appName = intent.getStringExtra("blocked_label") ?: "This app"
        val reason = intent.getStringExtra("reason") ?: "Focus Shield is active"
        val quote = quotes.random()

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#0B1014"))
            setPadding(dp(28), dp(48), dp(28), dp(48))
        }

        val badge = TextView(this).apply {
            text = "RECLAIM SHIELD"
            setTextColor(Color.parseColor("#34D399"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            letterSpacing = 0.14f
            setPadding(dp(14), dp(7), dp(14), dp(7))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#162825"))
                cornerRadius = dp(99).toFloat()
                setStroke(dp(1), Color.parseColor("#2A4E44"))
            }
        }

        val title = TextView(this).apply {
            text = "$appName is paused"
            setTextColor(Color.parseColor("#F3F6F9"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 28f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(0, dp(28), 0, dp(10))
        }

        val subtitle = TextView(this).apply {
            text = reason
            setTextColor(Color.parseColor("#F5A623"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.NORMAL)
            gravity = Gravity.CENTER
        }

        val quoteView = TextView(this).apply {
            text = "“$quote”"
            setTextColor(Color.parseColor("#9BAAB7"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            gravity = Gravity.CENTER
            setLineSpacing(dp(4).toFloat(), 1.15f)
            setPadding(dp(8), dp(30), dp(8), dp(36))
        }

        val returnBtn = Button(this).apply {
            text = "Return to Focus"
            isAllCaps = false
            setTextColor(Color.parseColor("#0B1014"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            setPadding(dp(28), dp(15), dp(28), dp(15))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#34D399"))
                cornerRadius = dp(16).toFloat()
            }
            setOnClickListener {
                val i = Intent(this@BlockOverlayActivity, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                }
                startActivity(i)
                finish()
            }
        }

        val homeBtn = TextView(this).apply {
            text = "Go to Home Screen"
            setTextColor(Color.parseColor("#8A9AA8"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            setPadding(dp(16), dp(20), dp(16), dp(12))
            setOnClickListener {
                val home = Intent(Intent.ACTION_MAIN).apply {
                    addCategory(Intent.CATEGORY_HOME)
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                startActivity(home)
                finish()
            }
        }

        val lp = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        )
        val btnLp = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        )

        root.addView(badge, lp)
        root.addView(title, lp)
        root.addView(subtitle, lp)
        root.addView(quoteView, lp)
        root.addView(returnBtn, btnLp)
        root.addView(homeBtn, lp)

        setContentView(root)
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        val home = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        startActivity(home)
        finish()
    }

    private fun dp(value: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics
        ).toInt()
    }
}

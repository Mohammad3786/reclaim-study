# Reclaim — Free Focus Timer, Dual-Engine App & Reels Blocker & Study Companion

A premium, **100% free, zero-ads, zero-demo-data, offline-first** Android study and focus app inspired by Regain — built with Flutter and native Android Kotlin services.

> **Direct APK Download (`v2.0.0`):** Tap here to download **[Reclaim-v2.0.0.apk](https://github.com/Mohammad3786/reclaim-study/raw/main/releases/Reclaim-v2.0.0.apk)** (`51 MB`, Android 7.0+ / API 24–36, SHA-256 `59ffeb0cf95d73af820bc74e8a4434bcc53d3785c87212c563e02f8d5f5f4b62`).

## What's New in v2.0.0

- **Zero Demo Data**: Starts completely clean — zero fake focus sessions, tasks, exams, notes, habits, blocked apps, schedules, screen-time bars, or fake leaderboard bots.
- **Dual-Engine Real Android Blocker**:
  - **WindowManager Full-Screen Overlay Shield (`SYSTEM_ALERT_WINDOW`)** — blocks apps reliably even on Android 10–16 devices that restrict Background Activity Launches.
  - **Background Foreground Watchdog (`FocusTimerService` + `UsageMonitor`)** — polls active foreground apps every ~1.2s using `UsageEvents` as a backup engine to `AccessibilityService`.
  - **Real Daily App Quotas** — enforces `dailyLimitMinutes` using actual midnight-to-now foreground usage from `UsageEvents`.
  - **Epoch-Based Strict Mode & Live Native Schedules** (`ShieldRuleEngine`) — keeps blocking even if the UI process is closed or the phone reboots (`BootReceiver`).
  - **Test Shield Overlay Now** button & **Recently Blocked Events Log** right inside the Shield tab.
  - **Battery Optimization Exemption** shortcut so Xiaomi/Redmi/POCO, Realme, OnePlus, Samsung, and Vivo don't kill the shield.
- **Real Offline Study Squads**: Exchange `RCLM:...` sync codes with friends over WhatsApp/Telegram to compare real study minutes & streaks with zero servers and zero bots.
- **Atomic Persistence & Scalable Lists**: Temp-file rename JSON saves (`reclaim_state.json.tmp` → `reclaim_state.json`) and searchable `ListView.builder` installed-app picker.

## Features (All Unlocked Free Forever)

- **Focus Timer**: Pomodoro, Deep Work, Stopwatch, Custom (5–180m), Strict Mode lock (`+25 XP`), Zen Fullscreen Clock, and 6 offline synthesized ambient sound layers (`AudioTrack`).
- **Shield**: App blocker, Instagram Reels / YouTube Shorts / Snapchat Spotlight / FB Reels kill-switches, YouTube Study Mode whitelist, website blocker (Chrome, Brave, Firefox, Edge, Opera, DuckDuckGo, Samsung Internet), daily quotas, repeating schedules, DND toggle, and live `UsageEvents` screen time + app launch counts.
- **Study Hub**: Tasks, Exam Countdowns, SM-2 spaced repetition Flashcards (3D flip player), searchable Notes, and 7-day Habit Tracker.
- **Insights & Squad**: Real 7-day bar chart, 90-day heatmap, subject donut, peak hours, session log, `RCLM:...` friend sync codes, and 8 achievement badges.
- **Profile & 5 Free Themes**: *Alpine Night*, *Forest Moss*, *Midnight Ocean*, *Warm Espresso*, *Morning Paper*, XP leveling, and JSON Backup Export/Import.

## Privacy

Reclaim **does not declare the `INTERNET` permission** in its release APK. All study history, notes, flashcards, app blocking rules, and screen-time statistics stay strictly on your device.

## Required Setup on Android (for Real Blocking)

1. Install **[Reclaim-v2.0.0.apk](https://github.com/Mohammad3786/reclaim-study/raw/main/releases/Reclaim-v2.0.0.apk)** on your phone. *(If updating from v1.0.0, it upgrades smoothly with the same package ID `com.reclaim.reclaim` — or uninstall v1.0.0 first if you want to clear old demo data.)*
2. Open **Reclaim → Shield** and enable the **3 required permissions**:
   - **Accessibility\*** (*Reclaim Focus & Reels Blocker*)
   - **Overlay Shield\*** (*Display over other apps*)
   - **Usage Access\*** (for real screen time, daily quotas & backup watchdog)
3. Tap **No Battery Kill** (*Allow unrestricted background usage*) on Xiaomi/Realme/OnePlus/Samsung/Vivo phones.
4. Tap **Test Shield Overlay Now** to confirm the real blocking shield works on your phone immediately.

## Build From Source

```bash
flutter pub get
flutter test
flutter build apk --release
```

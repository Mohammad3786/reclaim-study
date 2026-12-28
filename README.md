# Reclaim — Free Focus Timer, App & Reels Blocker & Study Companion

A premium, **100% free, zero-ads, offline-first** Android study and focus app inspired by Regain — built with Flutter and native Android Kotlin services.

> **Direct APK Download:** Tap here to download **[Reclaim-v1.0.0.apk](https://github.com/Mohammad3786/reclaim-study/raw/main/releases/Reclaim-v1.0.0.apk)** (`50 MB`, Android 7.0+ / API 24–36, SHA-256 `6e97429f5e2de27b53eb903bde64a4a2f7e010c5de6285d40b48060207fe8c08`).

## Features (All Unlocked Free Forever)

- **Focus Timer**
  - Modes: **Pomodoro**, **Deep Work**, **Stopwatch**, and **Custom** (5–180 min)
  - Custom-painted alpine twilight backdrop, glowing progress ring, tabular numerals, and **Nori** focus companion nudges
  - **Strict Mode Lock** — prevents early pause/quit (`+25 XP` bonus)
  - **Zen Fullscreen Clock** for desk studying
  - **Offline Ambient Sound Mixer** — real-time synthesized **Soft Rain**, **Brown Noise**, **Forest Wind**, **Lo-Fi Pad**, **Fireplace**, and **40Hz Focus** using Android `AudioTrack` (zero network downloads)

- **Shield (Native Android Blocker)**
  - Real `AccessibilityService` app blocking with full-screen obsidian shield overlay
  - **Doomscroll Kill-Switches**: Instagram Reels, YouTube Shorts, Snapchat Spotlight, and Facebook Reels
  - **YouTube Study Mode** with editable study-channel whitelist
  - **Website Blocker** for Chrome, Brave, Firefox, Edge, DuckDuckGo, Opera, and Samsung Internet
  - **App Quotas & Scheduled Focus Blocks** (including overnight schedules)
  - **Live Screen Time** (`UsageStatsManager`), **Do Not Disturb** toggle, and persistent foreground timer notification

- **Study Hub**
  - **Tasks & Exam Countdowns** with subject/priority tags, rounds tracking, and one-tap **Focus on this task**
  - **Flashcards (SM-2 Spaced Repetition)** with 3D flip study player (`Again / Hard / Good / Easy`)
  - **Quick Notes & Formula Sheet** with pin, search, and copy-to-clipboard
  - **Habit Tracker** with 7-day dot matrix and streaks

- **Insights & Study Rooms**
  - 7-day focus bar chart, 90-day consistency heatmap, subject donut chart, peak focus hours, and session log
  - Offline/local **Study Rooms** leaderboard & shareable squad invite codes
  - 8 unlockable achievement badges

- **Profile & 5 Free Themes**
  - *Alpine Night*, *Forest Moss*, *Midnight Ocean*, *Warm Espresso*, and *Morning Paper* (light)
  - Leveling & XP profile, full timer preferences, and **JSON Backup Export/Import**

## Privacy

Reclaim **does not declare the `INTERNET` permission** in its release APK. All study history, notes, flashcards, app blocking rules, and screen-time statistics stay strictly on your device.

## Quick Install on Android

1. Download **[Reclaim-v1.0.0.apk](https://github.com/Mohammad3786/reclaim-study/raw/main/releases/Reclaim-v1.0.0.apk)** (`50 MB`).
2. Open the downloaded file on your Android phone (allow *Install unknown apps* if prompted).
3. Inside the **Shield** tab, optionally grant:
   - *App & Reels Blocker* (Accessibility)
   - *Usage Access* (for live screen-time stats)
   - *Do Not Disturb* & *Notifications*

## Build From Source

```bash
flutter pub get
flutter test
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

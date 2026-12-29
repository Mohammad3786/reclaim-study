# Reclaim — Free Focus Timer, Working App & Web Blocker & All-in-One Student App

A premium, **100% free, zero-ads, zero-demo-data, offline-first** Android study and focus app inspired by Regain — built with Flutter and native Android Kotlin services.

> **Direct APK Download (`v3.0.0`):** **[Download Reclaim-v3.0.0.apk](https://github.com/Mohammad3786/reclaim-study/raw/main/releases/Reclaim-v3.0.0.apk)** (`51 MB`, Android 7.0+ / API 24–36, SHA-256 `f467379457bc7e0e269cfd00c7cae8d951e17ca7b24bcac4ffddac92ccc38892`).

## What's New in v3.0.0

### Real App & Website Blocking Fixes
- **Website Blocker Now Works Immediately (`Always Block` ON by default)**: No longer waits for a focus timer to be running! Scans **all interactive browser windows** (`service.windows` + `rootInActiveWindow` + fallback `EditText` scan) across Chrome, Brave, Firefox, Edge, Opera, Samsung Internet, DuckDuckGo, Kiwi, Vivaldi, Mi Browser, and HeyTap Browser.
- **Quick Lock (Block Now)**: One-tap **`30m` / `1h` / `2h` / `Until Off`** master switch at the top of **Shield** to lock all selected apps immediately.
- **Inline `Always` / `Focus` Toggle** right on every blocked app row.
- **Android 13–16 "Restricted Settings" One-Tap Fix**: Direct **Open App Info** shortcut with clear steps right inside Shield when Accessibility is greyed out after sideloading.
- **Live Blocker Diagnostic Strip**: Shows real `Engine live (Xs ago)` heartbeat, `Watchdog ON/idle`, `Last URL read`, and `Last error` so you can confirm blocking is actually running.
- **Hardened Overlay & Service**: Clean `specialUse` foreground service (Android 14–16 safe), `KEYCODE_BACK` locked inside the full-screen overlay shield, and browser `/shorts` + `/reels` path blocking.

### New Working Student Features (Study Hub)
- **Weekly Class Timetable** with live *"Ongoing Now"* indicator and **Auto-Block apps during class** toggle (syncs straight into native Android schedules!).
- **Attendance Tracker (75% Rule Calculator)** — 1-tap **Present / Absent** buttons, configurable target % (60–90%), exact *"Safe: you can skip X more"* or *"Short: attend next Y in a row"* live math!
- **SGPA & Cumulative CGPA Calculator** — **10-point (India)** & **4-point** scale toggle, semester grouping, quick grade-point chips, live credit-weighted GPA.
- **Guided Breathing Exercise** — animated **4-7-8 Calm** and **Box 4-4-4-4** reset timer for exam stress & study breaks.

*(Plus existing Focus Timer, Strict Mode, 6 offline synthesized ambient sounds, Tasks, Exam Countdowns, SM-2 Flashcards, Notes, Habits, Analytics, 90-day Heatmap, `RCLM:...` offline Study Squad sync codes, and 5 free themes!)*

## Required Setup on Android (30 Seconds)

1. Install **[Reclaim-v3.0.0.apk](https://github.com/Mohammad3786/reclaim-study/raw/main/releases/Reclaim-v3.0.0.apk)**.
2. Open **Reclaim → Shield** and grant the 3 starred permissions:
   - **Accessibility\*** (*If greyed out on Android 13–16: tap **Open App Info → ⋮ → Allow restricted settings** first!*)
   - **Overlay Shield\*** (*Display over other apps*)
   - **Usage Access\*** (*Screen time, daily quotas & backup watchdog*)
3. Tap **No Battery Kill** so Xiaomi/Redmi/POCO, Realme, OnePlus, Samsung, and Vivo don't pause the shield.
4. Tap **Test Shield Overlay Now** to confirm the real overlay appears immediately.

## Build From Source

```bash
flutter pub get
flutter test
flutter build apk --release
```

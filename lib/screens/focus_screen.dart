import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class FocusScreen extends StatefulWidget {
  final AppStore store;
  final VoidCallback onOpenShield;

  const FocusScreen({
    super.key,
    required this.store,
    required this.onOpenShield,
  });

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  bool _zenMode = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final p = s.palette;
    final isBreak = s.timerPhase != TimerPhase.focus;
    final activeColor = isBreak ? p.secondary : p.accent;
    final displaySecs = s.timerMode == TimerMode.stopwatch
        ? s.stopwatchElapsedSeconds
        : s.remainingSeconds;
    final progress = s.timerMode == TimerMode.stopwatch
        ? ((s.stopwatchElapsedSeconds % 3600) / 3600.0)
        : (s.totalDurationSeconds == 0
            ? 0.0
            : (1.0 - s.remainingSeconds / s.totalDurationSeconds).clamp(0.0, 1.0));
    final dailyPct = (s.todayFocusMinutes / s.settings.dailyGoalMinutes).clamp(0.0, 1.0);

    // Show celebration modal automatically when a session completes
    if (s.lastSummary != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || s.lastSummary == null) return;
        final sum = s.lastSummary!;
        s.clearLastSummary();
        _showSessionCompleteSheet(context, sum);
      });
    }

    if (_zenMode) {
      return _buildZenFullscreen(p, activeColor, displaySecs, progress, isBreak);
    }

    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: AlpineBackdropPainter(
              palette: p,
              isBreak: isBreak,
              isRunning: s.isRunning,
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
            child: Column(
              children: [
                // Top Status Header
                Row(
                  children: [
                    // Daily goal pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: p.surface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              value: dailyPct,
                              strokeWidth: 2.4,
                              backgroundColor: p.surfaceAlt,
                              color: p.accent,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${formatMinutes(s.todayFocusMinutes)} / ${formatMinutes(s.settings.dailyGoalMinutes)}',
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              fontFeatures: TabularText.features,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // Streak pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        color: p.secondarySoft,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: p.secondary.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.local_fire_department_rounded, color: p.secondary, size: 15),
                          const SizedBox(width: 4),
                          Text(
                            '${s.currentStreak}d',
                            style: TextStyle(
                              color: p.secondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              fontFeatures: TabularText.features,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Zen fullscreen clock button
                    _IconPillButton(
                      palette: p,
                      icon: Icons.fullscreen_rounded,
                      tooltip: 'Zen Clock',
                      onTap: () => setState(() => _zenMode = true),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Nori Buddy concise motivational card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.border.withValues(alpha: 0.8)),
                  ),
                  child: Row(
                    children: [
                      NoriBuddy(palette: p, size: 32, focusing: s.isRunning && !isBreak),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          s.dailyNudge,
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Mode Switcher
                if (!s.isRunning)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: p.surface.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: [
                        _ModeTab(
                          label: 'Pomodoro',
                          selected: s.timerMode == TimerMode.pomodoro,
                          palette: p,
                          onTap: () => s.setTimerMode(TimerMode.pomodoro),
                        ),
                        _ModeTab(
                          label: 'Deep Work',
                          selected: s.timerMode == TimerMode.deepWork,
                          palette: p,
                          onTap: () => s.setTimerMode(TimerMode.deepWork),
                        ),
                        _ModeTab(
                          label: 'Stopwatch',
                          selected: s.timerMode == TimerMode.stopwatch,
                          palette: p,
                          onTap: () => s.setTimerMode(TimerMode.stopwatch),
                        ),
                        _ModeTab(
                          label: 'Custom',
                          selected: s.timerMode == TimerMode.custom,
                          palette: p,
                          onTap: () => s.setTimerMode(TimerMode.custom),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 22),

                // Subject Selector Pill
                GestureDetector(
                  onTap: () => _showSubjectPicker(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: p.surface.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: s.selectedSubject.color.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: s.selectedSubject.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isBreak
                              ? (s.timerPhase == TimerPhase.longBreak ? 'Long Break' : 'Short Break')
                              : s.selectedSubject.name,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (!isBreak) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.keyboard_arrow_down_rounded, color: p.textMuted, size: 18),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Hero Circular Timer Ring
                SizedBox(
                  width: 266,
                  height: 266,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size.square(266),
                        painter: FocusRingPainter(
                          progress: progress,
                          trackColor: p.surfaceAlt,
                          activeColor: activeColor,
                          tipGlowColor: isBreak ? p.secondary : p.accent,
                          isRunning: s.isRunning && !s.isPaused,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (s.strictMode && s.isRunning)
                            Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: p.secondarySoft,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.lock_rounded, color: p.secondary, size: 11),
                                  const SizedBox(width: 4),
                                  Text(
                                    'STRICT LOCKED',
                                    style: TextStyle(
                                      color: p.secondary,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Text(
                            formatClock(displaySecs),
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: displaySecs >= 3600 ? 44 : 54,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1.8,
                              fontFeatures: TabularText.features,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.isRunning
                                ? (s.isPaused
                                    ? 'Paused'
                                    : (isBreak ? 'Recharge smoothly' : 'Deep focus active'))
                                : (isBreak ? 'Tap start for break' : 'Ready to climb'),
                            style: TextStyle(
                              color: p.textMuted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (s.timerMode == TimerMode.pomodoro) ...[
                            const SizedBox(height: 12),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(s.settings.cyclesBeforeLongBreak, (i) {
                                final filled = i < (s.completedPomodorosInCycle % s.settings.cyclesBeforeLongBreak);
                                return Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 3),
                                  width: filled ? 18 : 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: filled ? activeColor : p.surfaceAlt,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                );
                              }),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Quick duration presets (when idle & not stopwatch)
                if (!s.isRunning && !isBreak && s.timerMode != TimerMode.stopwatch) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [25, 45, 60, 90].map((mins) {
                      final active = (s.timerMode == TimerMode.pomodoro
                              ? s.settings.pomodoroMinutes
                              : s.customFocusMinutes) ==
                          mins;
                      return GestureDetector(
                        onTap: () => s.setCustomFocusMinutes(mins),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                          decoration: BoxDecoration(
                            color: active ? p.accentSoft : p.surface.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: active ? p.accent : p.border),
                          ),
                          child: Text(
                            '${mins}m',
                            style: TextStyle(
                              color: active ? p.accent : p.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              fontFeatures: TabularText.features,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],

                if (isBreak && !s.isRunning) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: s.skipToFocus,
                    child: Text(
                      'Skip break & start focusing',
                      style: TextStyle(color: p.textSecondary, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // Primary Action Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Ambient sound button
                    _ActionCircle(
                      palette: p,
                      icon: s.ambientPlaying ? Icons.volume_up_rounded : Icons.headphones_rounded,
                      active: s.ambientPlaying,
                      tooltip: 'Focus Sounds',
                      onTap: () => _showAmbientMixerSheet(context),
                    ),
                    const SizedBox(width: 14),
                    // Main Play / Pause button
                    Flexible(
                      child: GestureDetector(
                        onTap: () {
                          if (!s.isRunning || s.isPaused) {
                            s.startOrResumeTimer();
                          } else if (!s.strictMode) {
                            s.pauseTimer();
                          } else {
                            _showStrictWarning(context);
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          constraints: const BoxConstraints(minWidth: 148, minHeight: 58),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        decoration: BoxDecoration(
                          color: (s.isRunning && !s.isPaused && s.strictMode)
                              ? p.secondarySoft
                              : activeColor,
                          borderRadius: BorderRadius.circular(20),
                          border: (s.isRunning && !s.isPaused && s.strictMode)
                              ? Border.all(color: p.secondary, width: 1.5)
                              : null,
                          boxShadow: [
                            BoxShadow(
                              color: activeColor.withValues(alpha: 0.28),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              !s.isRunning
                                  ? Icons.play_arrow_rounded
                                  : s.isPaused
                                      ? Icons.play_arrow_rounded
                                      : s.strictMode
                                          ? Icons.lock_rounded
                                          : Icons.pause_rounded,
                              color: (s.isRunning && !s.isPaused && s.strictMode)
                                  ? p.secondary
                                  : (p.isDark ? const Color(0xFF07110E) : Colors.white),
                              size: 26,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                !s.isRunning
                                    ? (isBreak ? 'Start Break' : 'Start Focus')
                                    : s.isPaused
                                        ? 'Resume'
                                        : s.strictMode
                                            ? 'Locked'
                                            : 'Pause',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: (s.isRunning && !s.isPaused && s.strictMode)
                                      ? p.secondary
                                      : (p.isDark ? const Color(0xFF07110E) : Colors.white),
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ),
                    const SizedBox(width: 14),
                    // Stop / Task button
                    _ActionCircle(
                      palette: p,
                      icon: s.isRunning ? Icons.stop_rounded : Icons.task_alt_rounded,
                      active: false,
                      danger: s.isRunning && !s.strictMode,
                      tooltip: s.isRunning ? 'End Session' : 'Link Task',
                      onTap: () {
                        if (s.isRunning) {
                          if (s.strictMode) {
                            _showStrictWarning(context);
                          } else {
                            s.stopTimer();
                          }
                        } else {
                          _showTaskPicker(context);
                        }
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // Strict Mode + Shield Status Card
                SurfaceCard(
                  palette: p,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  color: p.surface.withValues(alpha: 0.9),
                  borderColor: s.strictMode ? p.secondary.withValues(alpha: 0.5) : p.border,
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: s.strictMode ? p.secondarySoft : p.surfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          s.strictMode ? Icons.lock_rounded : Icons.lock_open_rounded,
                          color: s.strictMode ? p.secondary : p.textSecondary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Strict Mode',
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              s.strictMode
                                  ? 'No early exit • Extra +25 XP bonus'
                                  : 'Block early quitting & shield apps',
                              style: TextStyle(color: p.textMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: s.strictMode,
                        onChanged: (v) {
                          if (s.isRunning && s.strictMode && !v) {
                            _showStrictWarning(context);
                            return;
                          }
                          s.toggleStrictMode(v);
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Linked task quick card + Shield quick link
                Row(
                  children: [
                    Expanded(
                      child: SurfaceCard(
                        palette: p,
                        padding: const EdgeInsets.all(13),
                        color: p.surface.withValues(alpha: 0.88),
                        onTap: () => _showTaskPicker(context),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.checklist_rounded, color: p.accent, size: 16),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Linked Task',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.textMuted,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              s.linkedTask?.title ?? 'Tap to choose task',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SurfaceCard(
                        palette: p,
                        padding: const EdgeInsets.all(13),
                        color: p.surface.withValues(alpha: 0.88),
                        onTap: widget.onOpenShield,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.shield_rounded, color: p.secondary, size: 16),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'App Shield',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.textMuted,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${s.blockedApps.length} apps • Reels ${s.shield.blockInstagramReels ? 'ON' : 'OFF'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildZenFullscreen(
    ReclaimPalette p,
    Color activeColor,
    int displaySecs,
    double progress,
    bool isBreak,
  ) {
    final s = widget.store;
    return GestureDetector(
      onTap: () => setState(() => _zenMode = false),
      child: Container(
        color: p.bg,
        width: double.infinity,
        height: double.infinity,
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                isBreak ? 'REST & BREATHE' : s.selectedSubject.name.toUpperCase(),
                style: TextStyle(
                  color: activeColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.2,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                formatClock(displaySecs),
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: displaySecs >= 3600 ? 64 : 84,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -3,
                  fontFeatures: TabularText.features,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: 180,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: p.surfaceAlt,
                    color: activeColor,
                  ),
                ),
              ),
              const SizedBox(height: 36),
              Text(
                'Tap anywhere to exit Zen Clock',
                style: TextStyle(color: p.textMuted, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStrictWarning(BuildContext context) {
    final p = widget.store.palette;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.lock_rounded, color: p.secondary),
            const SizedBox(width: 8),
            const Text('Strict Mode Active'),
          ],
        ),
        content: const Text(
          'You committed to finishing this session without quitting early. Stay on your subject until the timer reaches zero!',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: Text('Keep Focusing', style: TextStyle(color: p.accent, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showSubjectPicker(BuildContext context) {
    final s = widget.store;
    final p = s.palette;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose Subject', style: TextStyle(color: p.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: s.subjects.map((sub) {
                final sel = sub.id == s.selectedSubject.id;
                return GestureDetector(
                  onTap: () {
                    s.selectSubject(sub.id);
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: sel ? sub.color.withValues(alpha: 0.16) : p.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: sel ? sub.color : p.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(color: sub.color, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          sub.name,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.accent,
                  side: BorderSide(color: p.border),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _showAddSubjectDialog(context);
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Custom Subject'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddSubjectDialog(BuildContext context) {
    final s = widget.store;
    final p = s.palette;
    final ctrl = TextEditingController();
    int pickedColor = 0xFF34D399;
    final paletteOptions = [0xFF34D399, 0xFF38BDF8, 0xFFF5A623, 0xFFFB923C, 0xFFA78BFA, 0xFFF472B6];
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('New Subject'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'e.g., Economics, History, DSA',
                  filled: true,
                  fillColor: p.surfaceAlt,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: paletteOptions.map((c) {
                  final sel = pickedColor == c;
                  return GestureDetector(
                    onTap: () => setD(() => pickedColor = c),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: sel ? Border.all(color: p.textPrimary, width: 2.5) : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (ctrl.text.trim().isNotEmpty) {
                  s.addSubject(ctrl.text, pickedColor);
                }
                Navigator.pop(ctx);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showTaskPicker(BuildContext context) {
    final s = widget.store;
    final p = s.palette;
    final pending = s.tasks.where((t) => !t.done).toList();
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Link a Task', style: TextStyle(color: p.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                const Spacer(),
                if (s.linkedTaskId != null)
                  TextButton(
                    onPressed: () {
                      s.linkTask(null);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Clear'),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (pending.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text('No pending tasks yet. Add one in the Study tab!', style: TextStyle(color: p.textMuted)),
              )
            else
              ...pending.take(5).map((task) {
                final sub = s.subjectById(task.subjectId);
                final sel = task.id == s.linkedTaskId;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: sub.color, shape: BoxShape.circle),
                  ),
                  title: Text(task.title, style: TextStyle(color: p.textPrimary, fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
                  subtitle: Text('${sub.name} • ${task.completedPomodoros}/${task.estimatedPomodoros} rounds', style: TextStyle(color: p.textMuted, fontSize: 12)),
                  trailing: sel ? Icon(Icons.check_circle_rounded, color: p.accent) : null,
                  onTap: () {
                    s.linkTask(task);
                    Navigator.pop(ctx);
                  },
                );
              }),
          ],
        ),
      ),
    );
  }

  void _showAmbientMixerSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AnimatedBuilder(
        animation: widget.store,
        builder: (ctx, _) {
          final s = widget.store;
          final p = s.palette;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Focus Sound Mixer', style: TextStyle(color: p.textPrimary, fontSize: 19, fontWeight: FontWeight.w700)),
                              Text('100% offline synthesized audio • Free forever', style: TextStyle(color: p.textMuted, fontSize: 12)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: s.ambientPlaying ? p.accent : p.surfaceAlt,
                            foregroundColor: s.ambientPlaying
                                ? (p.isDark ? const Color(0xFF07110E) : Colors.white)
                                : p.textPrimary,
                          ),
                          onPressed: s.toggleAmbientPlaying,
                          icon: Icon(s.ambientPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Quick mood presets
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _PresetChip(label: 'Rainy Cafe', palette: p, onTap: () => s.applyAmbientPreset('rainy_cafe')),
                        _PresetChip(label: 'Deep 40Hz', palette: p, onTap: () => s.applyAmbientPreset('deep_focus')),
                        _PresetChip(label: 'Alpine Night', palette: p, onTap: () => s.applyAmbientPreset('alpine_night')),
                        _PresetChip(label: 'Mute All', palette: p, onTap: () => s.applyAmbientPreset('mute')),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(Icons.volume_up_rounded, color: p.textSecondary, size: 18),
                        const SizedBox(width: 8),
                        Text('Master', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600, fontSize: 13)),
                        Expanded(
                          child: Slider(
                            value: s.ambientMaster,
                            onChanged: s.setAmbientMaster,
                          ),
                        ),
                        SizedBox(
                          width: 36,
                          child: Text(
                            '${(s.ambientMaster * 100).round()}%',
                            textAlign: TextAlign.right,
                            style: TextStyle(color: p.textMuted, fontSize: 11, fontFeatures: TabularText.features),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    ...kAmbientTracks.map((track) {
                      final vol = s.ambientVolumes[track.key] ?? 0.0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: vol > 0.02 ? p.accentSoft : p.surfaceAlt,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(track.icon, color: vol > 0.02 ? p.accent : p.textMuted, size: 18),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 88,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(track.label, style: TextStyle(color: p.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w600)),
                                  Text(
                                    '${(vol * 100).round()}%',
                                    style: TextStyle(color: p.textMuted, fontSize: 10.5, fontFeatures: TabularText.features),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Slider(
                                value: vol,
                                onChanged: (v) => s.setAmbientVolume(track.key, v),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showSessionCompleteSheet(BuildContext context, SessionSummary sum) {
    final p = widget.store.palette;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 6, 24, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NoriBuddy(palette: p, size: 58, focusing: false),
            const SizedBox(height: 14),
            Text(
              'Summit Reached!',
              style: TextStyle(color: p.textPrimary, fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'You focused on ${sum.subjectName} for ${sum.minutes} minutes.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: p.accentSoft, borderRadius: BorderRadius.circular(99)),
                  child: Text('+${sum.xpEarned} XP', style: TextStyle(color: p.accent, fontWeight: FontWeight.w700)),
                ),
                if (sum.strictMode) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(color: p.secondarySoft, borderRadius: BorderRadius.circular(99)),
                    child: Text('Strict Bonus', style: TextStyle(color: p.secondary, fontWeight: FontWeight.w700)),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.isDark ? const Color(0xFF07110E) : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Awesome, continue', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final ReclaimPalette palette;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? palette.surfaceAlt : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? palette.textPrimary : palette.textMuted,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _IconPillButton extends StatelessWidget {
  final ReclaimPalette palette;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _IconPillButton({
    required this.palette,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: palette.surface.withValues(alpha: 0.85),
            shape: BoxShape.circle,
            border: Border.all(color: palette.border),
          ),
          child: Icon(icon, color: palette.textSecondary, size: 18),
        ),
      ),
    );
  }
}

class _ActionCircle extends StatelessWidget {
  final ReclaimPalette palette;
  final IconData icon;
  final bool active;
  final bool danger;
  final String tooltip;
  final VoidCallback onTap;

  const _ActionCircle({
    required this.palette,
    required this.icon,
    required this.active,
    this.danger = false,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger ? palette.danger : (active ? palette.accent : palette.textPrimary);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: active ? palette.accentSoft : palette.surface.withValues(alpha: 0.92),
            shape: BoxShape.circle,
            border: Border.all(
              color: danger ? palette.danger.withValues(alpha: 0.5) : (active ? palette.accent : palette.border),
            ),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final ReclaimPalette palette;
  final VoidCallback onTap;

  const _PresetChip({
    required this.label,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: palette.surfaceAlt,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: palette.border),
        ),
        child: Text(label, style: TextStyle(color: palette.textPrimary, fontSize: 12, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

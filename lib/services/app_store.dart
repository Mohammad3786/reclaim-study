import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'native_bridge.dart';

class SessionSummary {
  final String subjectName;
  final int minutes;
  final int xpEarned;
  final bool strictMode;
  final String? taskTitle;

  const SessionSummary({
    required this.subjectName,
    required this.minutes,
    required this.xpEarned,
    required this.strictMode,
    this.taskTitle,
  });
}

class AppStore extends ChangeNotifier {
  // Core persisted data (100% real user data — ZERO demo/fake entries!)
  AppSettings settings = const AppSettings();
  ShieldConfig shield = const ShieldConfig();
  List<SubjectTag> subjects = [];
  List<FocusSession> sessions = [];
  List<StudyTask> tasks = [];
  List<ExamCountdown> exams = [];
  List<FlashcardDeck> decks = [];
  List<StudyNote> notes = [];
  List<StudyHabit> habits = [];
  List<BlockedAppRule> blockedApps = [];
  List<BlockSchedule> schedules = [];
  List<SquadMember> squadMembers = [];
  List<ClassPeriod> classPeriods = [];
  List<AttendanceSubject> attendanceSubjects = [];
  List<CourseGrade> courseGrades = [];
  int gpaScale = 10; // 10-point Indian CGPA or 4-point GPA
  int quickBlockUntilEpochMs = 0; // 0 off, -1 until turned off, >nowMs timed lock
  int totalXp = 0;

  // Ambient sound mixer state
  Map<String, double> ambientVolumes = {
    'rain': 0.5,
    'brown': 0.0,
    'wind': 0.0,
    'lofi': 0.3,
    'fire': 0.0,
    'gamma': 0.0,
  };
  double ambientMaster = 0.65;
  bool ambientPlaying = false;

  // Live timer engine state
  TimerMode timerMode = TimerMode.pomodoro;
  TimerPhase timerPhase = TimerPhase.focus;
  int customFocusMinutes = 45;
  String? selectedSubjectId;
  String? linkedTaskId;
  bool strictMode = false;
  bool isRunning = false;
  bool isPaused = false;
  int completedPomodorosInCycle = 0;
  int remainingSeconds = 25 * 60;
  int totalDurationSeconds = 25 * 60;
  int stopwatchElapsedSeconds = 0;
  DateTime? _sessionTargetEnd;
  DateTime? _stopwatchStart;
  int _stopwatchAccumulated = 0;
  Timer? _tickTimer;
  Timer? _saveTimer;
  SessionSummary? lastSummary;

  // Native Android info
  PermissionsStatus permissions = const PermissionsStatus();
  List<UsageStatItem> usageApps = [];
  int usageTotalMinutes = 0;
  int usageTotalLaunches = 0;
  bool usageGranted = false;
  List<BlockedEventItem> blockedLog = [];
  List<NativeAppInfo> installedApps = [];
  bool isLoaded = false;

  ReclaimPalette get palette => ReclaimThemes.byId(settings.themeId);

  SubjectTag get selectedSubject {
    if (subjects.isEmpty) {
      return const SubjectTag(id: 'general', name: 'General Study', colorValue: 0xFF34D399);
    }
    return subjects.firstWhere(
      (s) => s.id == selectedSubjectId,
      orElse: () => subjects.first,
    );
  }

  StudyTask? get linkedTask {
    if (linkedTaskId == null) return null;
    try {
      return tasks.firstWhere((t) => t.id == linkedTaskId);
    } catch (_) {
      return null;
    }
  }

  SubjectTag subjectById(String id) {
    if (subjects.isEmpty) {
      return const SubjectTag(id: 'general', name: 'General', colorValue: 0xFF34D399);
    }
    return subjects.firstWhere((s) => s.id == id, orElse: () => subjects.first);
  }

  // ---- Initialization & Persistence ----

  Future<void> init() async {
    final raw = await NativeBridge.readState();
    if (raw != null && raw.isNotEmpty) {
      try {
        _loadFromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        _initCleanState();
      }
    } else {
      _initCleanState();
    }

    selectedSubjectId ??= subjects.isNotEmpty ? subjects.first.id : null;
    _resetDurationForMode();
    isLoaded = true;
    notifyListeners();

    await refreshNativeStatus();
    await _syncShieldToNative();
    await NativeBridge.setKeepScreenOn(settings.keepScreenOn);
  }

  Future<void> refreshNativeStatus() async {
    permissions = await NativeBridge.getPermissionsStatus();
    final usage = await NativeBridge.getTodayScreenTime();
    usageGranted = usage.granted;
    usageTotalMinutes = usage.totalMinutes;
    usageTotalLaunches = usage.totalLaunches;
    usageApps = usage.apps;
    blockedLog = await NativeBridge.getBlockedEventsLog();
    notifyListeners();
  }

  Future<void> loadInstalledApps() async {
    installedApps = await NativeBridge.getInstalledApps();
    notifyListeners();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), () {
      NativeBridge.writeState(exportJson());
    });
  }

  String exportJson() {
    return jsonEncode({
      'version': 2,
      'settings': settings.toJson(),
      'shield': shield.toJson(),
      'subjects': subjects.map((e) => e.toJson()).toList(),
      'sessions': sessions.map((e) => e.toJson()).toList(),
      'tasks': tasks.map((e) => e.toJson()).toList(),
      'exams': exams.map((e) => e.toJson()).toList(),
      'decks': decks.map((e) => e.toJson()).toList(),
      'notes': notes.map((e) => e.toJson()).toList(),
      'habits': habits.map((e) => e.toJson()).toList(),
      'blockedApps': blockedApps.map((e) => e.toJson()).toList(),
      'schedules': schedules.map((e) => e.toJson()).toList(),
      'squadMembers': squadMembers.map((e) => e.toJson()).toList(),
      'classPeriods': classPeriods.map((e) => e.toJson()).toList(),
      'attendanceSubjects': attendanceSubjects.map((e) => e.toJson()).toList(),
      'courseGrades': courseGrades.map((e) => e.toJson()).toList(),
      'gpaScale': gpaScale,
      'quickBlockUntilEpochMs': quickBlockUntilEpochMs,
      'totalXp': totalXp,
      'ambientVolumes': ambientVolumes,
      'ambientMaster': ambientMaster,
    });
  }

  bool importJson(String raw) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _loadFromJson(map);
      _scheduleSave();
      _syncShieldToNative();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _loadFromJson(Map<String, dynamic> j) {
    if (j['settings'] != null) {
      settings = AppSettings.fromJson(Map<String, dynamic>.from(j['settings'] as Map));
    }
    if (j['shield'] != null) {
      shield = ShieldConfig.fromJson(Map<String, dynamic>.from(j['shield'] as Map));
    }
    subjects = ((j['subjects'] as List<dynamic>?) ?? [])
        .map((e) => SubjectTag.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    sessions = ((j['sessions'] as List<dynamic>?) ?? [])
        .map((e) => FocusSession.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    tasks = ((j['tasks'] as List<dynamic>?) ?? [])
        .map((e) => StudyTask.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    exams = ((j['exams'] as List<dynamic>?) ?? [])
        .map((e) => ExamCountdown.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    decks = ((j['decks'] as List<dynamic>?) ?? [])
        .map((e) => FlashcardDeck.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    notes = ((j['notes'] as List<dynamic>?) ?? [])
        .map((e) => StudyNote.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    habits = ((j['habits'] as List<dynamic>?) ?? [])
        .map((e) => StudyHabit.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    blockedApps = ((j['blockedApps'] as List<dynamic>?) ?? [])
        .map((e) => BlockedAppRule.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    schedules = ((j['schedules'] as List<dynamic>?) ?? [])
        .map((e) => BlockSchedule.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    squadMembers = ((j['squadMembers'] as List<dynamic>?) ?? [])
        .map((e) => SquadMember.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    classPeriods = ((j['classPeriods'] as List<dynamic>?) ?? [])
        .map((e) => ClassPeriod.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    attendanceSubjects = ((j['attendanceSubjects'] as List<dynamic>?) ?? [])
        .map((e) => AttendanceSubject.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    courseGrades = ((j['courseGrades'] as List<dynamic>?) ?? [])
        .map((e) => CourseGrade.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    gpaScale = (j['gpaScale'] as int?) ?? 10;
    quickBlockUntilEpochMs = (j['quickBlockUntilEpochMs'] as int?) ?? 0;
    totalXp = (j['totalXp'] as int?) ?? 0;
    if (j['ambientVolumes'] is Map) {
      final rawAmb = Map<String, dynamic>.from(j['ambientVolumes'] as Map);
      ambientVolumes = rawAmb.map((k, v) => MapEntry(k, (v as num).toDouble()));
    }
    ambientMaster = (j['ambientMaster'] as num?)?.toDouble() ?? 0.65;
    if (subjects.isEmpty) _defaultSubjects();
  }

  void resetAllData() {
    stopTimer(force: true);
    _initCleanState();
    _resetDurationForMode();
    _scheduleSave();
    _syncShieldToNative();
    notifyListeners();
  }

  void _defaultSubjects() {
    subjects = const [
      SubjectTag(id: 'math', name: 'Mathematics', colorValue: 0xFF34D399, iconKey: 'functions'),
      SubjectTag(id: 'phys', name: 'Physics', colorValue: 0xFF38BDF8, iconKey: 'bolt'),
      SubjectTag(id: 'chem', name: 'Chemistry', colorValue: 0xFFF5A623, iconKey: 'science'),
      SubjectTag(id: 'code', name: 'Coding', colorValue: 0xFFA78BFA, iconKey: 'code'),
      SubjectTag(id: 'bio', name: 'Biology', colorValue: 0xFF4ADE80, iconKey: 'eco'),
      SubjectTag(id: 'eng', name: 'English', colorValue: 0xFFFB923C, iconKey: 'book'),
    ];
  }

  /// Starts completely empty — zero fabricated sessions, tasks, exams, notes,
  /// habits, apps, schedules, or fake peers.
  void _initCleanState() {
    settings = const AppSettings();
    shield = const ShieldConfig();
    _defaultSubjects();
    sessions = [];
    tasks = [];
    exams = [];
    decks = [];
    notes = [];
    habits = [];
    blockedApps = [];
    schedules = [];
    squadMembers = [];
    classPeriods = [];
    attendanceSubjects = [];
    courseGrades = [];
    gpaScale = 10;
    quickBlockUntilEpochMs = 0;
    totalXp = 0;
    selectedSubjectId = subjects.first.id;
    linkedTaskId = null;
  }

  // ---- Computed Real Analytics ----

  int get todayFocusMinutes => focusMinutesOnDate(DateTime.now());

  int focusMinutesOnDate(DateTime dt) {
    final k = dateKey(dt);
    return sessions
        .where((s) => dateKey(s.completedAt) == k)
        .fold(0, (a, b) => a + b.durationMinutes);
  }

  int get weeklyFocusMinutes {
    final now = DateTime.now();
    int sum = 0;
    for (int i = 0; i < 7; i++) {
      sum += focusMinutesOnDate(now.subtract(Duration(days: i)));
    }
    return sum;
  }

  int get totalFocusMinutes => sessions.fold(0, (a, b) => a + b.durationMinutes);

  int get currentStreak {
    if (sessions.isEmpty) return 0;
    final now = DateTime.now();
    int streak = 0;
    for (int i = 0; i < 365; i++) {
      final mins = focusMinutesOnDate(now.subtract(Duration(days: i)));
      if (mins > 0) {
        streak++;
      } else if (i == 0) {
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  int get longestStreak {
    if (sessions.isEmpty) return 0;
    final daySet = sessions.map((s) => dateKey(s.completedAt)).toSet();
    final now = DateTime.now();
    int best = 0;
    int run = 0;
    for (int i = 365; i >= 0; i--) {
      if (daySet.contains(dateKey(now.subtract(Duration(days: i))))) {
        run++;
        if (run > best) best = run;
      } else {
        run = 0;
      }
    }
    return best;
  }

  int get level => (totalXp ~/ 400) + 1;
  int get xpIntoLevel => totalXp % 400;
  double get levelProgress => (xpIntoLevel / 400.0).clamp(0.0, 1.0);

  String get levelTitle {
    if (level >= 15) return 'Grandmaster';
    if (level >= 10) return 'Flow Architect';
    if (level >= 7) return 'Deep Scholar';
    if (level >= 4) return 'Focus Climber';
    if (level >= 2) return 'Momentum Builder';
    return 'Starter Peak';
  }

  /// Real Focus Score computed ONLY when Usage Access is granted (no fake baseline!).
  int? get focusScorePercent {
    if (!usageGranted) return null;
    final study = todayFocusMinutes;
    final screen = usageTotalMinutes;
    if (study + screen == 0) return null;
    return ((study / (study + screen)) * 100).round().clamp(0, 100);
  }

  int get dailyGoalPercent =>
      settings.dailyGoalMinutes == 0 ? 0 : ((todayFocusMinutes / settings.dailyGoalMinutes) * 100).round().clamp(0, 999);

  int get totalDueFlashcards => decks.fold(0, (a, d) => a + d.dueCount);

  List<MapEntry<SubjectTag, int>> get subjectDistribution {
    final map = <String, int>{};
    for (final s in sessions) {
      map[s.subjectId] = (map[s.subjectId] ?? 0) + s.durationMinutes;
    }
    final entries = map.entries
        .map((e) => MapEntry(subjectById(e.key), e.value))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }

  List<int> get peakHourBuckets {
    final buckets = List<int>.filled(6, 0);
    for (final s in sessions) {
      final h = s.completedAt.hour;
      if (h < 8) {
        buckets[0] += s.durationMinutes;
      } else if (h < 11) {
        buckets[1] += s.durationMinutes;
      } else if (h < 14) {
        buckets[2] += s.durationMinutes;
      } else if (h < 17) {
        buckets[3] += s.durationMinutes;
      } else if (h < 20) {
        buckets[4] += s.durationMinutes;
      } else {
        buckets[5] += s.durationMinutes;
      }
    }
    return buckets;
  }

  List<AchievementBadge> get achievements {
    final strictCount = sessions.where((s) => s.strictMode).length;
    final totalHours = totalFocusMinutes / 60.0;
    final doneTasks = tasks.where((t) => t.done).length;
    final masteredCards = decks.fold(0, (a, d) => a + d.masteredCount);
    final nightSessions = sessions.where((s) => s.completedAt.hour >= 21 || s.completedAt.hour < 5).length;

    return [
      AchievementBadge(
        id: 'a1',
        title: 'First Summit',
        desc: 'Complete 1 focus session',
        icon: Icons.flag_rounded,
        unlocked: sessions.isNotEmpty,
        progress: (sessions.length / 1).clamp(0.0, 1.0),
      ),
      AchievementBadge(
        id: 'a2',
        title: 'Strict Scholar',
        desc: 'Finish 5 Strict Mode sessions',
        icon: Icons.lock_rounded,
        unlocked: strictCount >= 5,
        progress: (strictCount / 5).clamp(0.0, 1.0),
      ),
      AchievementBadge(
        id: 'a3',
        title: '7-Day Flame',
        desc: 'Maintain a 7-day study streak',
        icon: Icons.local_fire_department_rounded,
        unlocked: longestStreak >= 7,
        progress: (longestStreak / 7).clamp(0.0, 1.0),
      ),
      AchievementBadge(
        id: 'a4',
        title: '10-Hour Club',
        desc: 'Log 10 total focus hours',
        icon: Icons.timer_rounded,
        unlocked: totalHours >= 10,
        progress: (totalHours / 10).clamp(0.0, 1.0),
      ),
      AchievementBadge(
        id: 'a5',
        title: 'Reels Slayer',
        desc: 'Enable Accessibility + Reels & Shorts shield',
        icon: Icons.shield_rounded,
        unlocked: permissions.accessibility && shield.blockInstagramReels && shield.blockYoutubeShorts,
        progress: ((permissions.accessibility ? 1 : 0) +
                (shield.blockInstagramReels ? 1 : 0) +
                (shield.blockYoutubeShorts ? 1 : 0)) /
            3,
      ),
      AchievementBadge(
        id: 'a6',
        title: 'Memory Keeper',
        desc: 'Master 5 spaced-repetition cards',
        icon: Icons.style_rounded,
        unlocked: masteredCards >= 5,
        progress: (masteredCards / 5).clamp(0.0, 1.0),
      ),
      AchievementBadge(
        id: 'a7',
        title: 'Task Crusher',
        desc: 'Complete 10 study tasks',
        icon: Icons.task_alt_rounded,
        unlocked: doneTasks >= 10,
        progress: (doneTasks / 10).clamp(0.0, 1.0),
      ),
      AchievementBadge(
        id: 'a8',
        title: 'Night Owl',
        desc: 'Complete 5 late-night sessions',
        icon: Icons.nights_stay_rounded,
        unlocked: nightSessions >= 5,
        progress: (nightSessions / 5).clamp(0.0, 1.0),
      ),
    ];
  }

  // ---- Real Local Study Squad Sync Codes (Zero fake peers!) ----

  SquadMember get mySquadCard => SquadMember(
        id: 'me_${settings.userName.toLowerCase().replaceAll(RegExp(r'\s+'), '_')}',
        name: settings.userName,
        todayMinutes: todayFocusMinutes,
        totalMinutes: totalFocusMinutes,
        streak: currentStreak,
        xp: totalXp,
        updatedAt: DateTime.now(),
      );

  String generateMySyncCode() => mySquadCard.encodeSyncCode();

  bool importFriendSyncCode(String raw) {
    final member = SquadMember.decodeSyncCode(raw);
    if (member == null) return false;
    final idx = squadMembers.indexWhere((m) => m.id == member.id || m.name.toLowerCase() == member.name.toLowerCase());
    if (idx >= 0) {
      squadMembers[idx] = member;
    } else {
      squadMembers.add(member);
    }
    _scheduleSave();
    notifyListeners();
    return true;
  }

  void removeSquadMember(String id) {
    squadMembers.removeWhere((m) => m.id == id);
    _scheduleSave();
    notifyListeners();
  }

  List<SquadMember> get rankedSquad {
    final list = [mySquadCard, ...squadMembers]
      ..sort((a, b) => b.todayMinutes.compareTo(a.todayMinutes));
    return list;
  }

  String get dailyNudge {
    if (isRunning && strictMode) return 'Strict Mode locked — distractions blocked until timer hits zero.';
    if (isRunning && timerPhase == TimerPhase.focus) return 'Deep focus running. Keep the phone face-down.';
    if (isRunning) return 'Rest your eyes, sip water, avoid short videos.';
    if (sessions.isEmpty) return 'Fresh start — complete your first real focus session today.';
    final rem = settings.dailyGoalMinutes - todayFocusMinutes;
    if (rem <= 0) return 'Daily goal crushed! Every extra minute is pure mastery.';
    return '${formatMinutes(rem)} left to hit today’s goal. Keep the streak alive.';
  }

  // ---- Timer Engine ----

  void setTimerMode(TimerMode mode) {
    if (isRunning) return;
    timerMode = mode;
    timerPhase = TimerPhase.focus;
    _resetDurationForMode();
    _haptic();
    notifyListeners();
  }

  void setCustomFocusMinutes(int mins) {
    if (isRunning) return;
    customFocusMinutes = mins.clamp(5, 180);
    if (timerMode == TimerMode.custom || timerMode == TimerMode.deepWork) {
      totalDurationSeconds = customFocusMinutes * 60;
      remainingSeconds = totalDurationSeconds;
    } else if (timerMode == TimerMode.pomodoro) {
      settings = settings.copyWith(pomodoroMinutes: mins.clamp(5, 120));
      totalDurationSeconds = settings.pomodoroMinutes * 60;
      remainingSeconds = totalDurationSeconds;
      _scheduleSave();
    }
    notifyListeners();
  }

  void _resetDurationForMode() {
    switch (timerMode) {
      case TimerMode.pomodoro:
        if (timerPhase == TimerPhase.focus) {
          totalDurationSeconds = settings.pomodoroMinutes * 60;
        } else if (timerPhase == TimerPhase.shortBreak) {
          totalDurationSeconds = settings.shortBreakMinutes * 60;
        } else {
          totalDurationSeconds = settings.longBreakMinutes * 60;
        }
        remainingSeconds = totalDurationSeconds;
        break;
      case TimerMode.deepWork:
        totalDurationSeconds = (customFocusMinutes < 45 ? 60 : customFocusMinutes) * 60;
        remainingSeconds = totalDurationSeconds;
        break;
      case TimerMode.custom:
        totalDurationSeconds = customFocusMinutes * 60;
        remainingSeconds = totalDurationSeconds;
        break;
      case TimerMode.stopwatch:
        stopwatchElapsedSeconds = 0;
        _stopwatchAccumulated = 0;
        totalDurationSeconds = settings.pomodoroMinutes * 60;
        remainingSeconds = 0;
        break;
    }
  }

  void selectSubject(String id) {
    selectedSubjectId = id;
    _haptic();
    notifyListeners();
  }

  void linkTask(StudyTask? task) {
    linkedTaskId = task?.id;
    if (task != null) selectedSubjectId = task.subjectId;
    _haptic();
    notifyListeners();
  }

  void toggleStrictMode(bool value) {
    if (isRunning && strictMode && !value) return;
    strictMode = value;
    _haptic();
    _syncShieldToNative();
    notifyListeners();
  }

  void startOrResumeTimer() {
    _haptic();
    lastSummary = null;
    if (isRunning && !isPaused) return;

    if (timerMode == TimerMode.stopwatch) {
      _stopwatchStart = DateTime.now();
    } else {
      if (!isPaused && remainingSeconds <= 0) _resetDurationForMode();
      _sessionTargetEnd = DateTime.now().add(Duration(seconds: remainingSeconds));
    }

    isRunning = true;
    isPaused = false;

    if (settings.autoDnd && timerPhase == TimerPhase.focus) {
      NativeBridge.setDndEnabled(true);
    }
    if (settings.autoPlayAmbient && timerPhase == TimerPhase.focus) {
      if (ambientVolumes.values.any((v) => v > 0.01)) {
        ambientPlaying = true;
        _pushAmbientToNative();
      }
    }

    _syncShieldToNative();
    _updateNotification();

    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    notifyListeners();
  }

  void pauseTimer() {
    if (!isRunning || isPaused || strictMode) return;
    _haptic();
    isPaused = true;
    _tickTimer?.cancel();
    if (timerMode == TimerMode.stopwatch && _stopwatchStart != null) {
      _stopwatchAccumulated += DateTime.now().difference(_stopwatchStart!).inSeconds;
      _stopwatchStart = null;
    }
    _sessionTargetEnd = null;
    if (ambientPlaying) {
      ambientPlaying = false;
      _pushAmbientToNative();
    }
    _syncShieldToNative();
    _updateNotification();
    notifyListeners();
  }

  void stopTimer({bool force = false}) {
    if (isRunning && strictMode && !force) return;
    _haptic();
    final elapsedMins = _currentElapsedMinutes();
    if (timerMode == TimerMode.stopwatch && elapsedMins >= 1 && !force) {
      _completeFocusSession(elapsedMins);
      return;
    }
    _clearTimerState();
    notifyListeners();
  }

  void _onTick() {
    if (timerMode == TimerMode.stopwatch) {
      final extra = _stopwatchStart != null
          ? DateTime.now().difference(_stopwatchStart!).inSeconds
          : 0;
      stopwatchElapsedSeconds = _stopwatchAccumulated + extra;
      if (stopwatchElapsedSeconds % 10 == 0) _updateNotification();
      notifyListeners();
      return;
    }

    if (_sessionTargetEnd == null) return;
    final left = _sessionTargetEnd!.difference(DateTime.now()).inSeconds;
    if (left <= 0) {
      remainingSeconds = 0;
      if (timerPhase == TimerPhase.focus) {
        final mins = max(1, (totalDurationSeconds / 60).round());
        _completeFocusSession(mins);
      } else {
        _clearTimerState();
        timerPhase = TimerPhase.focus;
        _resetDurationForMode();
        _haptic(strong: true);
        notifyListeners();
      }
      return;
    }

    remainingSeconds = left;
    if (remainingSeconds % 5 == 0) _updateNotification();
    notifyListeners();
  }

  int _currentElapsedMinutes() {
    if (timerMode == TimerMode.stopwatch) {
      return stopwatchElapsedSeconds ~/ 60;
    }
    return ((totalDurationSeconds - remainingSeconds).clamp(0, totalDurationSeconds)) ~/ 60;
  }

  void _completeFocusSession(int minutes) {
    final subject = selectedSubject;
    final xp = minutes * 2 + (strictMode ? 25 : 10);
    final taskRef = linkedTask;
    final session = FocusSession(
      id: 's_${DateTime.now().millisecondsSinceEpoch}',
      subjectId: subject.id,
      taskId: taskRef?.id,
      mode: timerMode.name,
      durationMinutes: minutes,
      strictMode: strictMode,
      xpEarned: xp,
      completedAt: DateTime.now(),
    );

    sessions.add(session);
    totalXp += xp;

    if (taskRef != null) {
      final idx = tasks.indexWhere((t) => t.id == taskRef.id);
      if (idx != -1) {
        tasks[idx] = tasks[idx].copyWith(
          completedPomodoros: tasks[idx].completedPomodoros + 1,
        );
      }
    }

    lastSummary = SessionSummary(
      subjectName: subject.name,
      minutes: minutes,
      xpEarned: xp,
      strictMode: strictMode,
      taskTitle: taskRef?.title,
    );

    _clearTimerState();
    _haptic(strong: true);

    if (timerMode == TimerMode.pomodoro) {
      completedPomodorosInCycle++;
      timerPhase = (completedPomodorosInCycle % settings.cyclesBeforeLongBreak == 0)
          ? TimerPhase.longBreak
          : TimerPhase.shortBreak;
    } else {
      timerPhase = TimerPhase.focus;
    }
    _resetDurationForMode();
    _scheduleSave();

    if (settings.autoStartBreak && timerPhase != TimerPhase.focus) {
      startOrResumeTimer();
    } else {
      notifyListeners();
    }
  }

  void _clearTimerState() {
    _tickTimer?.cancel();
    isRunning = false;
    isPaused = false;
    strictMode = false;
    _sessionTargetEnd = null;
    _stopwatchStart = null;
    _stopwatchAccumulated = 0;
    stopwatchElapsedSeconds = 0;

    if (settings.autoDnd) NativeBridge.setDndEnabled(false);
    if (ambientPlaying) {
      ambientPlaying = false;
      _pushAmbientToNative();
    }
    NativeBridge.updateTimerNotification(active: false);
    _syncShieldToNative();
  }

  void clearLastSummary() {
    lastSummary = null;
    notifyListeners();
  }

  void skipToFocus() {
    if (isRunning) return;
    timerPhase = TimerPhase.focus;
    _resetDurationForMode();
    notifyListeners();
  }

  void _updateNotification() {
    if (!isRunning) return;
    final clock = timerMode == TimerMode.stopwatch
        ? formatClock(stopwatchElapsedSeconds)
        : formatClock(remainingSeconds);
    final label = timerPhase == TimerPhase.focus ? selectedSubject.name : 'Break Time';
    NativeBridge.updateTimerNotification(
      active: true,
      title: '$clock  •  $label',
      subtitle: isPaused ? 'Paused' : (strictMode ? 'Distractions strictly shielded' : 'Stay focused'),
      strict: strictMode,
    );
  }

  // ---- Ambient Audio Controls ----

  void setAmbientVolume(String key, double volume) {
    ambientVolumes[key] = volume.clamp(0.0, 1.0);
    if (volume > 0.01 && !ambientPlaying) ambientPlaying = true;
    _pushAmbientToNative();
    _scheduleSave();
    notifyListeners();
  }

  void setAmbientMaster(double value) {
    ambientMaster = value.clamp(0.0, 1.0);
    _pushAmbientToNative();
    _scheduleSave();
    notifyListeners();
  }

  void toggleAmbientPlaying() {
    ambientPlaying = !ambientPlaying;
    _haptic();
    _pushAmbientToNative();
    notifyListeners();
  }

  void applyAmbientPreset(String preset) {
    if (preset == 'rainy_cafe') {
      ambientVolumes = {'rain': 0.7, 'brown': 0.15, 'wind': 0.0, 'lofi': 0.45, 'fire': 0.25, 'gamma': 0.0};
    } else if (preset == 'deep_focus') {
      ambientVolumes = {'rain': 0.0, 'brown': 0.65, 'wind': 0.0, 'lofi': 0.0, 'fire': 0.0, 'gamma': 0.35};
    } else if (preset == 'alpine_night') {
      ambientVolumes = {'rain': 0.2, 'brown': 0.0, 'wind': 0.6, 'lofi': 0.0, 'fire': 0.5, 'gamma': 0.0};
    } else {
      ambientVolumes = {'rain': 0.0, 'brown': 0.0, 'wind': 0.0, 'lofi': 0.0, 'fire': 0.0, 'gamma': 0.0};
    }
    ambientPlaying = ambientVolumes.values.any((v) => v > 0.01);
    _haptic();
    _pushAmbientToNative();
    _scheduleSave();
    notifyListeners();
  }

  void _pushAmbientToNative() {
    NativeBridge.setAmbientMix(
      volumes: ambientVolumes,
      master: ambientMaster,
      play: ambientPlaying,
    );
  }

  // ---- Shield & Blocker Sync (Native Kotlin RuleEngine) ----

  bool get isQuickBlockActive {
    if (quickBlockUntilEpochMs == -1) return true;
    return quickBlockUntilEpochMs > DateTime.now().millisecondsSinceEpoch;
  }

  String get quickBlockLabel {
    if (quickBlockUntilEpochMs == -1) return 'Active until you turn it off';
    final leftSec = ((quickBlockUntilEpochMs - DateTime.now().millisecondsSinceEpoch) / 1000).floor();
    if (leftSec <= 0) return 'Off';
    return '${formatClock(leftSec)} left';
  }

  void startQuickBlock(int? minutes) {
    quickBlockUntilEpochMs = minutes == null
        ? -1
        : DateTime.now().add(Duration(minutes: minutes)).millisecondsSinceEpoch;
    _haptic(strong: true);
    _syncShieldToNative();
    _scheduleSave();
    notifyListeners();
  }

  void stopQuickBlock() {
    quickBlockUntilEpochMs = 0;
    _haptic();
    _syncShieldToNative();
    _scheduleSave();
    notifyListeners();
  }

  Future<void> _syncShieldToNative() async {
    final focusActive = isRunning && !isPaused && timerPhase == TimerPhase.focus;
    final blockedPkgs = blockedApps
        .where((a) => a.blockDuringFocus || a.alwaysBlocked)
        .map((a) => a.packageName)
        .toList();
    final alwaysPkgs = blockedApps
        .where((a) => a.alwaysBlocked)
        .map((a) => a.packageName)
        .toList();
    final quotas = blockedApps
        .where((a) => a.dailyLimitMinutes > 0)
        .map((a) => {'packageName': a.packageName, 'dailyLimitMinutes': a.dailyLimitMinutes})
        .toList();

    // Merge user schedules + auto-block class periods so classes automatically silence distractions!
    final mergedSchedules = [
      ...schedules.map((s) => s.toJson()),
      ...classPeriods.where((c) => c.autoBlock).map((c) => {
            'id': 'cls_${c.id}',
            'name': 'Class: ${c.subject}',
            'startMinutes': c.startMinutes,
            'endMinutes': c.endMinutes,
            'weekdays': [c.weekday],
            'enabled': true,
          }),
    ];

    await NativeBridge.updateShieldConfig({
      'sessionActive': focusActive,
      'isStopwatch': timerMode == TimerMode.stopwatch,
      'sessionEndEpochMs': _sessionTargetEnd?.millisecondsSinceEpoch ?? 0,
      'quickBlockUntilEpochMs': quickBlockUntilEpochMs,
      'strictMode': strictMode && focusActive,
      'blockedPackages': blockedPkgs,
      'alwaysBlockedPackages': alwaysPkgs,
      'appQuotas': quotas,
      'schedules': mergedSchedules,
      'blockedSites': shield.blockedSites,
      'blockInstagramReels': shield.blockInstagramReels,
      'blockYoutubeShorts': shield.blockYoutubeShorts,
      'blockSnapchatSpotlight': shield.blockSnapchatSpotlight,
      'blockFacebookReels': shield.blockFacebookReels,
      'youtubeStudyMode': shield.youtubeStudyMode,
      'youtubeWhitelist': shield.youtubeWhitelist,
      'siteBlockingEnabled': shield.siteBlockingEnabled,
      'siteBlockingAlways': shield.siteBlockingAlways,
    });
  }

  void updateShield(ShieldConfig updated) {
    shield = updated;
    _haptic();
    _syncShieldToNative();
    _scheduleSave();
    notifyListeners();
  }

  void addBlockedSite(String site) {
    final clean = site.trim().toLowerCase().replaceAll('https://', '').replaceAll('http://', '').split('/').first;
    if (clean.isEmpty || shield.blockedSites.contains(clean)) return;
    updateShield(shield.copyWith(blockedSites: [...shield.blockedSites, clean]));
  }

  void removeBlockedSite(String site) {
    updateShield(shield.copyWith(
      blockedSites: shield.blockedSites.where((s) => s != site).toList(),
    ));
  }

  void addYoutubeChannel(String channel) {
    final clean = channel.trim();
    if (clean.isEmpty || shield.youtubeWhitelist.contains(clean)) return;
    updateShield(shield.copyWith(youtubeWhitelist: [...shield.youtubeWhitelist, clean]));
  }

  void removeYoutubeChannel(String channel) {
    updateShield(shield.copyWith(
      youtubeWhitelist: shield.youtubeWhitelist.where((c) => c != channel).toList(),
    ));
  }

  void toggleBlockedApp(String packageName, String appName) {
    final idx = blockedApps.indexWhere((a) => a.packageName == packageName);
    if (idx >= 0) {
      blockedApps.removeAt(idx);
    } else {
      blockedApps.add(BlockedAppRule(packageName: packageName, appName: appName));
    }
    _haptic();
    _syncShieldToNative();
    _scheduleSave();
    notifyListeners();
  }

  void updateBlockedAppRule(BlockedAppRule rule) {
    final idx = blockedApps.indexWhere((a) => a.packageName == rule.packageName);
    if (idx >= 0) {
      blockedApps[idx] = rule;
      _syncShieldToNative();
      _scheduleSave();
      notifyListeners();
    }
  }

  void addSchedule(BlockSchedule schedule) {
    schedules.add(schedule);
    _syncShieldToNative();
    _scheduleSave();
    notifyListeners();
  }

  void toggleSchedule(String id) {
    final idx = schedules.indexWhere((s) => s.id == id);
    if (idx >= 0) {
      schedules[idx] = schedules[idx].copyWith(enabled: !schedules[idx].enabled);
      _syncShieldToNative();
      _scheduleSave();
      notifyListeners();
    }
  }

  void deleteSchedule(String id) {
    schedules.removeWhere((s) => s.id == id);
    _syncShieldToNative();
    _scheduleSave();
    notifyListeners();
  }

  // ---- Study CRUD ----

  void addTask(StudyTask task) {
    tasks.insert(0, task);
    _haptic();
    _scheduleSave();
    notifyListeners();
  }

  void toggleTaskDone(String id) {
    final idx = tasks.indexWhere((t) => t.id == id);
    if (idx >= 0) {
      final nowDone = !tasks[idx].done;
      tasks[idx] = tasks[idx].copyWith(done: nowDone);
      if (nowDone) totalXp += 15;
      _haptic();
      _scheduleSave();
      notifyListeners();
    }
  }

  void deleteTask(String id) {
    tasks.removeWhere((t) => t.id == id);
    if (linkedTaskId == id) linkedTaskId = null;
    _scheduleSave();
    notifyListeners();
  }

  void addExam(ExamCountdown exam) {
    exams.add(exam);
    exams.sort((a, b) => a.examDate.compareTo(b.examDate));
    _scheduleSave();
    notifyListeners();
  }

  void updateExamProgress(String id, double progress) {
    final idx = exams.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      exams[idx] = exams[idx].copyWith(progress: progress.clamp(0.0, 1.0));
      _scheduleSave();
      notifyListeners();
    }
  }

  void deleteExam(String id) {
    exams.removeWhere((e) => e.id == id);
    _scheduleSave();
    notifyListeners();
  }

  void addDeck(String title, String subjectId) {
    decks.add(FlashcardDeck(
      id: 'd_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      subjectId: subjectId,
      cards: [],
    ));
    _scheduleSave();
    notifyListeners();
  }

  void deleteDeck(String deckId) {
    decks.removeWhere((d) => d.id == deckId);
    _scheduleSave();
    notifyListeners();
  }

  void addCardToDeck(String deckId, String front, String back) {
    final idx = decks.indexWhere((d) => d.id == deckId);
    if (idx >= 0) {
      final card = Flashcard(
        id: 'fc_${DateTime.now().millisecondsSinceEpoch}',
        front: front.trim(),
        back: back.trim(),
        nextReview: DateTime.now(),
      );
      decks[idx] = decks[idx].copyWith(cards: [...decks[idx].cards, card]);
      _scheduleSave();
      notifyListeners();
    }
  }

  void reviewCard(String deckId, String cardId, int quality) {
    final dIdx = decks.indexWhere((d) => d.id == deckId);
    if (dIdx < 0) return;
    final cards = List<Flashcard>.from(decks[dIdx].cards);
    final cIdx = cards.indexWhere((c) => c.id == cardId);
    if (cIdx < 0) return;
    cards[cIdx] = cards[cIdx].applyReview(quality);
    decks[dIdx] = decks[dIdx].copyWith(cards: cards);
    totalXp += quality == 0 ? 2 : 8;
    _haptic();
    _scheduleSave();
    notifyListeners();
  }

  void upsertNote(StudyNote note) {
    final idx = notes.indexWhere((n) => n.id == note.id);
    if (idx >= 0) {
      notes[idx] = note;
    } else {
      notes.insert(0, note);
    }
    _scheduleSave();
    notifyListeners();
  }

  void togglePinNote(String id) {
    final idx = notes.indexWhere((n) => n.id == id);
    if (idx >= 0) {
      notes[idx] = notes[idx].copyWith(pinned: !notes[idx].pinned);
      _scheduleSave();
      notifyListeners();
    }
  }

  void deleteNote(String id) {
    notes.removeWhere((n) => n.id == id);
    _scheduleSave();
    notifyListeners();
  }

  void addHabit(String title, String targetLabel) {
    habits.add(StudyHabit(
      id: 'h_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      targetLabel: targetLabel.trim().isEmpty ? 'Daily' : targetLabel.trim(),
      completedDates: [],
    ));
    _scheduleSave();
    notifyListeners();
  }

  void toggleHabitDate(String id, DateTime date) {
    final idx = habits.indexWhere((h) => h.id == id);
    if (idx >= 0) {
      habits[idx] = habits[idx].toggleDate(date);
      if (habits[idx].isCompletedOn(date)) totalXp += 10;
      _haptic();
      _scheduleSave();
      notifyListeners();
    }
  }

  void deleteHabit(String id) {
    habits.removeWhere((h) => h.id == id);
    _scheduleSave();
    notifyListeners();
  }

  void addSubject(String name, int colorValue) {
    subjects.add(SubjectTag(
      id: 'sub_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      colorValue: colorValue,
    ));
    _scheduleSave();
    notifyListeners();
  }

  void deleteSubject(String id) {
    if (subjects.length <= 1) return;
    subjects.removeWhere((s) => s.id == id);
    if (selectedSubjectId == id) selectedSubjectId = subjects.first.id;
    _scheduleSave();
    notifyListeners();
  }

  // ---- Settings ----

  void updateSettings(AppSettings updated) {
    final prevGoal = settings.pomodoroMinutes;
    final prevKeep = settings.keepScreenOn;
    settings = updated;
    if (!isRunning && timerMode == TimerMode.pomodoro && timerPhase == TimerPhase.focus && prevGoal != updated.pomodoroMinutes) {
      _resetDurationForMode();
    }
    if (prevKeep != updated.keepScreenOn) {
      NativeBridge.setKeepScreenOn(updated.keepScreenOn);
    }
    _scheduleSave();
    notifyListeners();
  }

  // ---- Student Toolkit: Timetable, Attendance (75% Rule), CGPA ----

  void addClassPeriod(ClassPeriod period) {
    classPeriods.add(period);
    classPeriods.sort((a, b) {
      final d = a.weekday.compareTo(b.weekday);
      return d != 0 ? d : a.startMinutes.compareTo(b.startMinutes);
    });
    _haptic();
    _syncShieldToNative();
    _scheduleSave();
    notifyListeners();
  }

  void deleteClassPeriod(String id) {
    classPeriods.removeWhere((c) => c.id == id);
    _syncShieldToNative();
    _scheduleSave();
    notifyListeners();
  }

  ClassPeriod? get liveClassNow {
    final now = DateTime.now();
    for (final c in classPeriods) {
      if (c.isLiveNow(now)) return c;
    }
    return null;
  }

  void addAttendanceSubject(String name, {int attended = 0, int total = 0, int targetPercent = 75}) {
    attendanceSubjects.add(
      AttendanceSubject(
        id: 'att_${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        attended: attended.clamp(0, total),
        total: total.clamp(0, 9999),
        targetPercent: targetPercent.clamp(50, 95),
      ),
    );
    _haptic();
    _scheduleSave();
    notifyListeners();
  }

  void markAttendance(String id, {required bool present}) {
    final idx = attendanceSubjects.indexWhere((a) => a.id == id);
    if (idx < 0) return;
    final cur = attendanceSubjects[idx];
    attendanceSubjects[idx] = cur.copyWith(
      attended: cur.attended + (present ? 1 : 0),
      total: cur.total + 1,
    );
    _haptic();
    _scheduleSave();
    notifyListeners();
  }

  void undoAttendance(String id, {required bool wasPresent}) {
    final idx = attendanceSubjects.indexWhere((a) => a.id == id);
    if (idx < 0) return;
    final cur = attendanceSubjects[idx];
    if (cur.total == 0) return;
    final newTotal = cur.total - 1;
    final newAtt = (cur.attended - (wasPresent ? 1 : 0)).clamp(0, newTotal);
    attendanceSubjects[idx] = cur.copyWith(attended: newAtt, total: newTotal);
    _scheduleSave();
    notifyListeners();
  }

  void deleteAttendanceSubject(String id) {
    attendanceSubjects.removeWhere((a) => a.id == id);
    _scheduleSave();
    notifyListeners();
  }

  double calculateCgpa({String? semester}) {
    final list = semester == null
        ? courseGrades
        : courseGrades.where((c) => c.semester == semester).toList();
    if (list.isEmpty) return 0.0;
    double weighted = 0.0;
    double credits = 0.0;
    for (final c in list) {
      weighted += c.credits * c.gradePoint;
      credits += c.credits;
    }
    return credits <= 0 ? 0.0 : weighted / credits;
  }

  double get totalCreditsEarned =>
      courseGrades.fold(0.0, (sum, c) => sum + c.credits);

  List<String> get semestersList {
    final s = courseGrades.map((c) => c.semester).toSet().toList()..sort();
    return s;
  }

  void setGpaScale(int scale) {
    gpaScale = scale == 4 ? 4 : 10;
    _haptic();
    _scheduleSave();
    notifyListeners();
  }

  void addCourseGrade(CourseGrade grade) {
    courseGrades.add(grade);
    _haptic();
    _scheduleSave();
    notifyListeners();
  }

  void deleteCourseGrade(String id) {
    courseGrades.removeWhere((c) => c.id == id);
    _scheduleSave();
    notifyListeners();
  }

  void _haptic({bool strong = false}) {
    if (!settings.hapticsEnabled) return;
    if (strong) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _saveTimer?.cancel();
    super.dispose();
  }
}

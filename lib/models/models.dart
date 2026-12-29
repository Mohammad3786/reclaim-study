import 'dart:convert';
import 'package:flutter/material.dart';

enum TimerMode { pomodoro, deepWork, stopwatch, custom }

enum TimerPhase { focus, shortBreak, longBreak }

class SubjectTag {
  final String id;
  final String name;
  final int colorValue;
  final String iconKey;

  const SubjectTag({
    required this.id,
    required this.name,
    required this.colorValue,
    this.iconKey = 'book',
  });

  Color get color => Color(colorValue);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colorValue': colorValue,
        'iconKey': iconKey,
      };

  factory SubjectTag.fromJson(Map<String, dynamic> j) => SubjectTag(
        id: j['id'] as String,
        name: j['name'] as String,
        colorValue: j['colorValue'] as int,
        iconKey: (j['iconKey'] as String?) ?? 'book',
      );
}

class FocusSession {
  final String id;
  final String subjectId;
  final String? taskId;
  final String mode;
  final int durationMinutes;
  final bool strictMode;
  final int xpEarned;
  final DateTime completedAt;

  const FocusSession({
    required this.id,
    required this.subjectId,
    this.taskId,
    required this.mode,
    required this.durationMinutes,
    required this.strictMode,
    required this.xpEarned,
    required this.completedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'subjectId': subjectId,
        'taskId': taskId,
        'mode': mode,
        'durationMinutes': durationMinutes,
        'strictMode': strictMode,
        'xpEarned': xpEarned,
        'completedAt': completedAt.toIso8601String(),
      };

  factory FocusSession.fromJson(Map<String, dynamic> j) => FocusSession(
        id: j['id'] as String,
        subjectId: j['subjectId'] as String,
        taskId: j['taskId'] as String?,
        mode: (j['mode'] as String?) ?? 'pomodoro',
        durationMinutes: j['durationMinutes'] as int,
        strictMode: (j['strictMode'] as bool?) ?? false,
        xpEarned: (j['xpEarned'] as int?) ?? 0,
        completedAt: DateTime.parse(j['completedAt'] as String),
      );
}

class StudyTask {
  final String id;
  final String title;
  final String subjectId;
  final int priority; // 0 low, 1 med, 2 high
  final int estimatedPomodoros;
  final int completedPomodoros;
  final DateTime dueDate;
  final bool done;

  const StudyTask({
    required this.id,
    required this.title,
    required this.subjectId,
    this.priority = 1,
    this.estimatedPomodoros = 2,
    this.completedPomodoros = 0,
    required this.dueDate,
    this.done = false,
  });

  StudyTask copyWith({
    String? title,
    String? subjectId,
    int? priority,
    int? estimatedPomodoros,
    int? completedPomodoros,
    DateTime? dueDate,
    bool? done,
  }) =>
      StudyTask(
        id: id,
        title: title ?? this.title,
        subjectId: subjectId ?? this.subjectId,
        priority: priority ?? this.priority,
        estimatedPomodoros: estimatedPomodoros ?? this.estimatedPomodoros,
        completedPomodoros: completedPomodoros ?? this.completedPomodoros,
        dueDate: dueDate ?? this.dueDate,
        done: done ?? this.done,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subjectId': subjectId,
        'priority': priority,
        'estimatedPomodoros': estimatedPomodoros,
        'completedPomodoros': completedPomodoros,
        'dueDate': dueDate.toIso8601String(),
        'done': done,
      };

  factory StudyTask.fromJson(Map<String, dynamic> j) => StudyTask(
        id: j['id'] as String,
        title: j['title'] as String,
        subjectId: j['subjectId'] as String,
        priority: (j['priority'] as int?) ?? 1,
        estimatedPomodoros: (j['estimatedPomodoros'] as int?) ?? 2,
        completedPomodoros: (j['completedPomodoros'] as int?) ?? 0,
        dueDate: DateTime.parse(j['dueDate'] as String),
        done: (j['done'] as bool?) ?? false,
      );
}

class ExamCountdown {
  final String id;
  final String title;
  final DateTime examDate;
  final double progress; // 0..1
  final int colorValue;

  const ExamCountdown({
    required this.id,
    required this.title,
    required this.examDate,
    this.progress = 0.0,
    required this.colorValue,
  });

  Color get color => Color(colorValue);

  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(examDate.year, examDate.month, examDate.day);
    return target.difference(today).inDays;
  }

  ExamCountdown copyWith({
    String? title,
    DateTime? examDate,
    double? progress,
    int? colorValue,
  }) =>
      ExamCountdown(
        id: id,
        title: title ?? this.title,
        examDate: examDate ?? this.examDate,
        progress: progress ?? this.progress,
        colorValue: colorValue ?? this.colorValue,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'examDate': examDate.toIso8601String(),
        'progress': progress,
        'colorValue': colorValue,
      };

  factory ExamCountdown.fromJson(Map<String, dynamic> j) => ExamCountdown(
        id: j['id'] as String,
        title: j['title'] as String,
        examDate: DateTime.parse(j['examDate'] as String),
        progress: (j['progress'] as num?)?.toDouble() ?? 0.0,
        colorValue: (j['colorValue'] as int?) ?? 0xFF34D399,
      );
}

class Flashcard {
  final String id;
  final String front;
  final String back;
  final int reps;
  final int intervalDays;
  final double ease;
  final DateTime nextReview;

  const Flashcard({
    required this.id,
    required this.front,
    required this.back,
    this.reps = 0,
    this.intervalDays = 0,
    this.ease = 2.5,
    required this.nextReview,
  });

  bool get isDue => !nextReview.isAfter(DateTime.now());
  bool get isMastered => reps >= 3 && intervalDays >= 6;

  /// True SM-2 spaced repetition scheduling.
  /// quality: 0 Again, 1 Hard, 2 Good, 3 Easy
  Flashcard applyReview(int quality) {
    final now = DateTime.now();
    if (quality == 0) {
      return Flashcard(
        id: id,
        front: front,
        back: back,
        reps: 0,
        intervalDays: 0,
        ease: (ease - 0.2).clamp(1.3, 3.0),
        nextReview: now.add(const Duration(minutes: 1)),
      );
    }
    if (quality == 1) {
      final days = intervalDays == 0 ? 0 : (intervalDays * 1.2).ceil();
      return Flashcard(
        id: id,
        front: front,
        back: back,
        reps: reps + 1,
        intervalDays: days,
        ease: (ease - 0.14).clamp(1.3, 3.0),
        nextReview: days == 0
            ? now.add(const Duration(minutes: 10))
            : now.add(Duration(days: days)),
      );
    }
    if (quality == 2) {
      final nextDays = reps == 0
          ? 1
          : reps == 1
              ? 4
              : (intervalDays * ease).round().clamp(1, 365);
      return Flashcard(
        id: id,
        front: front,
        back: back,
        reps: reps + 1,
        intervalDays: nextDays,
        ease: ease,
        nextReview: now.add(Duration(days: nextDays)),
      );
    }
    final easyDays = reps == 0
        ? 4
        : (intervalDays * ease * 1.3).round().clamp(4, 365);
    return Flashcard(
      id: id,
      front: front,
      back: back,
      reps: reps + 1,
      intervalDays: easyDays,
      ease: (ease + 0.15).clamp(1.3, 3.2),
      nextReview: now.add(Duration(days: easyDays)),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'front': front,
        'back': back,
        'reps': reps,
        'intervalDays': intervalDays,
        'ease': ease,
        'nextReview': nextReview.toIso8601String(),
      };

  factory Flashcard.fromJson(Map<String, dynamic> j) => Flashcard(
        id: j['id'] as String,
        front: j['front'] as String,
        back: j['back'] as String,
        reps: (j['reps'] as int?) ?? 0,
        intervalDays: (j['intervalDays'] as int?) ?? 0,
        ease: (j['ease'] as num?)?.toDouble() ?? 2.5,
        nextReview: DateTime.parse(j['nextReview'] as String),
      );
}

class FlashcardDeck {
  final String id;
  final String title;
  final String subjectId;
  final List<Flashcard> cards;

  const FlashcardDeck({
    required this.id,
    required this.title,
    required this.subjectId,
    required this.cards,
  });

  int get dueCount => cards.where((c) => c.isDue).length;
  int get masteredCount => cards.where((c) => c.isMastered).length;

  FlashcardDeck copyWith({String? title, String? subjectId, List<Flashcard>? cards}) =>
      FlashcardDeck(
        id: id,
        title: title ?? this.title,
        subjectId: subjectId ?? this.subjectId,
        cards: cards ?? this.cards,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subjectId': subjectId,
        'cards': cards.map((c) => c.toJson()).toList(),
      };

  factory FlashcardDeck.fromJson(Map<String, dynamic> j) => FlashcardDeck(
        id: j['id'] as String,
        title: j['title'] as String,
        subjectId: j['subjectId'] as String,
        cards: (j['cards'] as List<dynamic>)
            .map((e) => Flashcard.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class StudyNote {
  final String id;
  final String title;
  final String content;
  final String subjectId;
  final bool pinned;
  final DateTime updatedAt;

  const StudyNote({
    required this.id,
    required this.title,
    required this.content,
    required this.subjectId,
    this.pinned = false,
    required this.updatedAt,
  });

  StudyNote copyWith({
    String? title,
    String? content,
    String? subjectId,
    bool? pinned,
    DateTime? updatedAt,
  }) =>
      StudyNote(
        id: id,
        title: title ?? this.title,
        content: content ?? this.content,
        subjectId: subjectId ?? this.subjectId,
        pinned: pinned ?? this.pinned,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'subjectId': subjectId,
        'pinned': pinned,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory StudyNote.fromJson(Map<String, dynamic> j) => StudyNote(
        id: j['id'] as String,
        title: j['title'] as String,
        content: j['content'] as String,
        subjectId: j['subjectId'] as String,
        pinned: (j['pinned'] as bool?) ?? false,
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );
}

class StudyHabit {
  final String id;
  final String title;
  final String targetLabel;
  final List<String> completedDates; // YYYY-MM-DD

  const StudyHabit({
    required this.id,
    required this.title,
    required this.targetLabel,
    required this.completedDates,
  });

  bool isCompletedOn(DateTime date) => completedDates.contains(dateKey(date));

  int get currentStreak {
    int streak = 0;
    final now = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final d = now.subtract(Duration(days: i));
      if (completedDates.contains(dateKey(d))) {
        streak++;
      } else if (i == 0) {
        continue; // allow today to still be pending
      } else {
        break;
      }
    }
    return streak;
  }

  StudyHabit toggleDate(DateTime date) {
    final k = dateKey(date);
    final updated = List<String>.from(completedDates);
    if (updated.contains(k)) {
      updated.remove(k);
    } else {
      updated.add(k);
    }
    return StudyHabit(
      id: id,
      title: title,
      targetLabel: targetLabel,
      completedDates: updated,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'targetLabel': targetLabel,
        'completedDates': completedDates,
      };

  factory StudyHabit.fromJson(Map<String, dynamic> j) => StudyHabit(
        id: j['id'] as String,
        title: j['title'] as String,
        targetLabel: (j['targetLabel'] as String?) ?? 'Daily',
        completedDates: ((j['completedDates'] as List<dynamic>?) ?? [])
            .map((e) => e.toString())
            .toList(),
      );
}

class BlockedAppRule {
  final String packageName;
  final String appName;
  final int dailyLimitMinutes;
  final bool blockDuringFocus;
  final bool alwaysBlocked;

  const BlockedAppRule({
    required this.packageName,
    required this.appName,
    this.dailyLimitMinutes = 30,
    this.blockDuringFocus = true,
    this.alwaysBlocked = false,
  });

  BlockedAppRule copyWith({
    int? dailyLimitMinutes,
    bool? blockDuringFocus,
    bool? alwaysBlocked,
  }) =>
      BlockedAppRule(
        packageName: packageName,
        appName: appName,
        dailyLimitMinutes: dailyLimitMinutes ?? this.dailyLimitMinutes,
        blockDuringFocus: blockDuringFocus ?? this.blockDuringFocus,
        alwaysBlocked: alwaysBlocked ?? this.alwaysBlocked,
      );

  Map<String, dynamic> toJson() => {
        'packageName': packageName,
        'appName': appName,
        'dailyLimitMinutes': dailyLimitMinutes,
        'blockDuringFocus': blockDuringFocus,
        'alwaysBlocked': alwaysBlocked,
      };

  factory BlockedAppRule.fromJson(Map<String, dynamic> j) => BlockedAppRule(
        packageName: j['packageName'] as String,
        appName: j['appName'] as String,
        dailyLimitMinutes: (j['dailyLimitMinutes'] as int?) ?? 30,
        blockDuringFocus: (j['blockDuringFocus'] as bool?) ?? true,
        alwaysBlocked: (j['alwaysBlocked'] as bool?) ?? false,
      );
}

class BlockSchedule {
  final String id;
  final String name;
  final int startMinutes; // 0..1439
  final int endMinutes;
  final List<int> weekdays; // 1=Mon..7=Sun
  final bool enabled;

  const BlockSchedule({
    required this.id,
    required this.name,
    required this.startMinutes,
    required this.endMinutes,
    required this.weekdays,
    this.enabled = true,
  });

  bool isActiveNow(DateTime now) {
    if (!enabled) return false;
    if (!weekdays.contains(now.weekday)) return false;
    final mins = now.hour * 60 + now.minute;
    if (startMinutes <= endMinutes) {
      return mins >= startMinutes && mins < endMinutes;
    }
    return mins >= startMinutes || mins < endMinutes; // overnight schedule
  }

  String get timeRangeLabel {
    String fmt(int m) {
      final h = (m ~/ 60) % 24;
      final min = m % 60;
      return '${h.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
    }

    return '${fmt(startMinutes)} – ${fmt(endMinutes)}';
  }

  BlockSchedule copyWith({
    String? name,
    int? startMinutes,
    int? endMinutes,
    List<int>? weekdays,
    bool? enabled,
  }) =>
      BlockSchedule(
        id: id,
        name: name ?? this.name,
        startMinutes: startMinutes ?? this.startMinutes,
        endMinutes: endMinutes ?? this.endMinutes,
        weekdays: weekdays ?? this.weekdays,
        enabled: enabled ?? this.enabled,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'startMinutes': startMinutes,
        'endMinutes': endMinutes,
        'weekdays': weekdays,
        'enabled': enabled,
      };

  factory BlockSchedule.fromJson(Map<String, dynamic> j) => BlockSchedule(
        id: j['id'] as String,
        name: j['name'] as String,
        startMinutes: j['startMinutes'] as int,
        endMinutes: j['endMinutes'] as int,
        weekdays: (j['weekdays'] as List<dynamic>).map((e) => e as int).toList(),
        enabled: (j['enabled'] as bool?) ?? true,
      );
}

class ShieldConfig {
  final bool blockInstagramReels;
  final bool blockYoutubeShorts;
  final bool blockSnapchatSpotlight;
  final bool blockFacebookReels;
  final bool youtubeStudyMode;
  final bool siteBlockingEnabled;
  final bool siteBlockingAlways;
  final List<String> youtubeWhitelist;
  final List<String> blockedSites;

  const ShieldConfig({
    this.blockInstagramReels = true,
    this.blockYoutubeShorts = true,
    this.blockSnapchatSpotlight = true,
    this.blockFacebookReels = true,
    this.youtubeStudyMode = false,
    this.siteBlockingEnabled = true,
    this.siteBlockingAlways = true,
    this.youtubeWhitelist = const [
      'Physics Wallah',
      '3Blue1Brown',
      'Khan Academy',
      'MIT OpenCourseWare',
      'Neso Academy',
      'Gate Smashers',
    ],
    this.blockedSites = const [
      'instagram.com',
      'reddit.com',
      'x.com',
      'twitter.com',
      'facebook.com',
      'tiktok.com',
      'netflix.com',
    ],
  });

  ShieldConfig copyWith({
    bool? blockInstagramReels,
    bool? blockYoutubeShorts,
    bool? blockSnapchatSpotlight,
    bool? blockFacebookReels,
    bool? youtubeStudyMode,
    bool? siteBlockingEnabled,
    bool? siteBlockingAlways,
    List<String>? youtubeWhitelist,
    List<String>? blockedSites,
  }) =>
      ShieldConfig(
        blockInstagramReels: blockInstagramReels ?? this.blockInstagramReels,
        blockYoutubeShorts: blockYoutubeShorts ?? this.blockYoutubeShorts,
        blockSnapchatSpotlight:
            blockSnapchatSpotlight ?? this.blockSnapchatSpotlight,
        blockFacebookReels: blockFacebookReels ?? this.blockFacebookReels,
        youtubeStudyMode: youtubeStudyMode ?? this.youtubeStudyMode,
        siteBlockingEnabled: siteBlockingEnabled ?? this.siteBlockingEnabled,
        siteBlockingAlways: siteBlockingAlways ?? this.siteBlockingAlways,
        youtubeWhitelist: youtubeWhitelist ?? this.youtubeWhitelist,
        blockedSites: blockedSites ?? this.blockedSites,
      );

  Map<String, dynamic> toJson() => {
        'blockInstagramReels': blockInstagramReels,
        'blockYoutubeShorts': blockYoutubeShorts,
        'blockSnapchatSpotlight': blockSnapchatSpotlight,
        'blockFacebookReels': blockFacebookReels,
        'youtubeStudyMode': youtubeStudyMode,
        'siteBlockingEnabled': siteBlockingEnabled,
        'siteBlockingAlways': siteBlockingAlways,
        'youtubeWhitelist': youtubeWhitelist,
        'blockedSites': blockedSites,
      };

  factory ShieldConfig.fromJson(Map<String, dynamic> j) => ShieldConfig(
        blockInstagramReels: (j['blockInstagramReels'] as bool?) ?? true,
        blockYoutubeShorts: (j['blockYoutubeShorts'] as bool?) ?? true,
        blockSnapchatSpotlight: (j['blockSnapchatSpotlight'] as bool?) ?? true,
        blockFacebookReels: (j['blockFacebookReels'] as bool?) ?? true,
        youtubeStudyMode: (j['youtubeStudyMode'] as bool?) ?? false,
        siteBlockingEnabled: (j['siteBlockingEnabled'] as bool?) ?? true,
        siteBlockingAlways: (j['siteBlockingAlways'] as bool?) ?? true,
        youtubeWhitelist: ((j['youtubeWhitelist'] as List<dynamic>?) ?? [])
            .map((e) => e.toString())
            .toList(),
        blockedSites: ((j['blockedSites'] as List<dynamic>?) ?? [])
            .map((e) => e.toString())
            .toList(),
      );
}

class AppSettings {
  final String userName;
  final String targetGoalTitle;
  final String themeId;
  final int dailyGoalMinutes;
  final int pomodoroMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int cyclesBeforeLongBreak;
  final bool autoStartBreak;
  final bool autoDnd;
  final bool keepScreenOn;
  final bool hapticsEnabled;
  final bool autoPlayAmbient;
  final String activeRoomId;
  final List<String> joinedRoomIds;

  const AppSettings({
    this.userName = 'Scholar',
    this.targetGoalTitle = 'Semester Exams & Mastery',
    this.themeId = 'alpine_night',
    this.dailyGoalMinutes = 240,
    this.pomodoroMinutes = 25,
    this.shortBreakMinutes = 5,
    this.longBreakMinutes = 15,
    this.cyclesBeforeLongBreak = 4,
    this.autoStartBreak = false,
    this.autoDnd = false,
    this.keepScreenOn = true,
    this.hapticsEnabled = true,
    this.autoPlayAmbient = true,
    this.activeRoomId = 'jee_warriors',
    this.joinedRoomIds = const ['jee_warriors', 'cs_coding'],
  });

  AppSettings copyWith({
    String? userName,
    String? targetGoalTitle,
    String? themeId,
    int? dailyGoalMinutes,
    int? pomodoroMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? cyclesBeforeLongBreak,
    bool? autoStartBreak,
    bool? autoDnd,
    bool? keepScreenOn,
    bool? hapticsEnabled,
    bool? autoPlayAmbient,
    String? activeRoomId,
    List<String>? joinedRoomIds,
  }) =>
      AppSettings(
        userName: userName ?? this.userName,
        targetGoalTitle: targetGoalTitle ?? this.targetGoalTitle,
        themeId: themeId ?? this.themeId,
        dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
        pomodoroMinutes: pomodoroMinutes ?? this.pomodoroMinutes,
        shortBreakMinutes: shortBreakMinutes ?? this.shortBreakMinutes,
        longBreakMinutes: longBreakMinutes ?? this.longBreakMinutes,
        cyclesBeforeLongBreak:
            cyclesBeforeLongBreak ?? this.cyclesBeforeLongBreak,
        autoStartBreak: autoStartBreak ?? this.autoStartBreak,
        autoDnd: autoDnd ?? this.autoDnd,
        keepScreenOn: keepScreenOn ?? this.keepScreenOn,
        hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
        autoPlayAmbient: autoPlayAmbient ?? this.autoPlayAmbient,
        activeRoomId: activeRoomId ?? this.activeRoomId,
        joinedRoomIds: joinedRoomIds ?? this.joinedRoomIds,
      );

  Map<String, dynamic> toJson() => {
        'userName': userName,
        'targetGoalTitle': targetGoalTitle,
        'themeId': themeId,
        'dailyGoalMinutes': dailyGoalMinutes,
        'pomodoroMinutes': pomodoroMinutes,
        'shortBreakMinutes': shortBreakMinutes,
        'longBreakMinutes': longBreakMinutes,
        'cyclesBeforeLongBreak': cyclesBeforeLongBreak,
        'autoStartBreak': autoStartBreak,
        'autoDnd': autoDnd,
        'keepScreenOn': keepScreenOn,
        'hapticsEnabled': hapticsEnabled,
        'autoPlayAmbient': autoPlayAmbient,
        'activeRoomId': activeRoomId,
        'joinedRoomIds': joinedRoomIds,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        userName: (j['userName'] as String?) ?? 'Scholar',
        targetGoalTitle:
            (j['targetGoalTitle'] as String?) ?? 'Semester Exams & Mastery',
        themeId: (j['themeId'] as String?) ?? 'alpine_night',
        dailyGoalMinutes: (j['dailyGoalMinutes'] as int?) ?? 240,
        pomodoroMinutes: (j['pomodoroMinutes'] as int?) ?? 25,
        shortBreakMinutes: (j['shortBreakMinutes'] as int?) ?? 5,
        longBreakMinutes: (j['longBreakMinutes'] as int?) ?? 15,
        cyclesBeforeLongBreak: (j['cyclesBeforeLongBreak'] as int?) ?? 4,
        autoStartBreak: (j['autoStartBreak'] as bool?) ?? false,
        autoDnd: (j['autoDnd'] as bool?) ?? false,
        keepScreenOn: (j['keepScreenOn'] as bool?) ?? true,
        hapticsEnabled: (j['hapticsEnabled'] as bool?) ?? true,
        autoPlayAmbient: (j['autoPlayAmbient'] as bool?) ?? true,
        activeRoomId: (j['activeRoomId'] as String?) ?? 'jee_warriors',
        joinedRoomIds: ((j['joinedRoomIds'] as List<dynamic>?) ?? ['jee_warriors'])
            .map((e) => e.toString())
            .toList(),
      );
}

class SquadMember {
  final String id;
  final String name;
  final int todayMinutes;
  final int totalMinutes;
  final int streak;
  final int xp;
  final DateTime updatedAt;

  const SquadMember({
    required this.id,
    required this.name,
    required this.todayMinutes,
    required this.totalMinutes,
    required this.streak,
    required this.xp,
    required this.updatedAt,
  });

  String encodeSyncCode() {
    final json = jsonEncode(toJson());
    return 'RCLM:${base64UrlEncode(utf8.encode(json))}';
  }

  static SquadMember? decodeSyncCode(String raw) {
    try {
      final clean = raw.trim();
      final payload = clean.startsWith('RCLM:') ? clean.substring(5) : clean;
      final normalized = base64Url.normalize(payload);
      final json = utf8.decode(base64Url.decode(normalized));
      final map = jsonDecode(json) as Map<String, dynamic>;
      return SquadMember.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'todayMinutes': todayMinutes,
        'totalMinutes': totalMinutes,
        'streak': streak,
        'xp': xp,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory SquadMember.fromJson(Map<String, dynamic> j) => SquadMember(
        id: (j['id'] as String?) ?? 'm_${DateTime.now().millisecondsSinceEpoch}',
        name: (j['name'] as String?) ?? 'Friend',
        todayMinutes: (j['todayMinutes'] as int?) ?? 0,
        totalMinutes: (j['totalMinutes'] as int?) ?? 0,
        streak: (j['streak'] as int?) ?? 0,
        xp: (j['xp'] as int?) ?? 0,
        updatedAt: j['updatedAt'] != null
            ? DateTime.parse(j['updatedAt'] as String)
            : DateTime.now(),
      );
}

class BlockedEventItem {
  final String label;
  final String reason;
  final DateTime timestamp;

  const BlockedEventItem({
    required this.label,
    required this.reason,
    required this.timestamp,
  });
}

class AchievementBadge {
  final String id;
  final String title;
  final String desc;
  final IconData icon;
  final bool unlocked;
  final double progress; // 0..1

  const AchievementBadge({
    required this.id,
    required this.title,
    required this.desc,
    required this.icon,
    required this.unlocked,
    required this.progress,
  });
}

class NativeAppInfo {
  final String packageName;
  final String appName;
  final bool isSystem;

  const NativeAppInfo({
    required this.packageName,
    required this.appName,
    required this.isSystem,
  });
}

class UsageStatItem {
  final String packageName;
  final String appName;
  final int minutes;
  final int launches;

  const UsageStatItem({
    required this.packageName,
    required this.appName,
    required this.minutes,
    this.launches = 0,
  });
}

class PermissionsStatus {
  final bool usageAccess;
  final bool accessibility;
  final bool accessibilityConnected;
  final bool overlay;
  final bool batteryExempt;
  final bool dndPolicy;
  final bool notifications;
  final bool watchdogRunning;
  final int heartbeatAgeSec;
  final String lastSeenPackage;
  final String lastUrlDetected;
  final String lastError;
  final int blockedCount;

  const PermissionsStatus({
    this.usageAccess = false,
    this.accessibility = false,
    this.accessibilityConnected = false,
    this.overlay = false,
    this.batteryExempt = false,
    this.dndPolicy = false,
    this.notifications = false,
    this.watchdogRunning = false,
    this.heartbeatAgeSec = -1,
    this.lastSeenPackage = '',
    this.lastUrlDetected = '',
    this.lastError = '',
    this.blockedCount = 0,
  });
}

class ClassPeriod {
  final String id;
  final String subject;
  final String room;
  final int weekday; // 1=Mon..7=Sun
  final int startMinutes;
  final int endMinutes;
  final int colorValue;
  final bool autoBlock;

  const ClassPeriod({
    required this.id,
    required this.subject,
    this.room = '',
    required this.weekday,
    required this.startMinutes,
    required this.endMinutes,
    this.colorValue = 0xFF34D399,
    this.autoBlock = true,
  });

  Color get color => Color(colorValue);

  String get timeRangeLabel {
    String fmt(int m) => '${((m ~/ 60) % 24).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
    return '${fmt(startMinutes)} – ${fmt(endMinutes)}';
  }

  bool isLiveNow(DateTime now) {
    if (now.weekday != weekday) return false;
    final mins = now.hour * 60 + now.minute;
    return mins >= startMinutes && mins < endMinutes;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'subject': subject,
        'room': room,
        'weekday': weekday,
        'startMinutes': startMinutes,
        'endMinutes': endMinutes,
        'colorValue': colorValue,
        'autoBlock': autoBlock,
      };

  factory ClassPeriod.fromJson(Map<String, dynamic> j) => ClassPeriod(
        id: j['id'] as String,
        subject: j['subject'] as String,
        room: (j['room'] as String?) ?? '',
        weekday: (j['weekday'] as int?) ?? 1,
        startMinutes: (j['startMinutes'] as int?) ?? 540,
        endMinutes: (j['endMinutes'] as int?) ?? 600,
        colorValue: (j['colorValue'] as int?) ?? 0xFF34D399,
        autoBlock: (j['autoBlock'] as bool?) ?? true,
      );
}

class AttendanceSubject {
  final String id;
  final String name;
  final int attended;
  final int total;
  final int targetPercent;

  const AttendanceSubject({
    required this.id,
    required this.name,
    this.attended = 0,
    this.total = 0,
    this.targetPercent = 75,
  });

  double get percent => total == 0 ? 100.0 : (attended / total) * 100.0;

  /// How many upcoming classes you can safely skip while staying >= targetPercent.
  int get safeBunks {
    if (total == 0) return 0;
    final t = targetPercent / 100.0;
    if (t <= 0 || attended / total < t) return 0;
    return ((attended - t * total) / t).floor().clamp(0, 999);
  }

  /// How many consecutive classes you must attend to reach >= targetPercent.
  int get classesNeeded {
    if (total == 0) return 0;
    final t = targetPercent / 100.0;
    if (t >= 1.0) return attended < total ? 999 : 0;
    if (attended / total >= t) return 0;
    return ((t * total - attended) / (1.0 - t)).ceil().clamp(0, 999);
  }

  AttendanceSubject copyWith({int? attended, int? total, int? targetPercent}) =>
      AttendanceSubject(
        id: id,
        name: name,
        attended: attended ?? this.attended,
        total: total ?? this.total,
        targetPercent: targetPercent ?? this.targetPercent,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'attended': attended,
        'total': total,
        'targetPercent': targetPercent,
      };

  factory AttendanceSubject.fromJson(Map<String, dynamic> j) => AttendanceSubject(
        id: j['id'] as String,
        name: j['name'] as String,
        attended: (j['attended'] as int?) ?? 0,
        total: (j['total'] as int?) ?? 0,
        targetPercent: (j['targetPercent'] as int?) ?? 75,
      );
}

class CourseGrade {
  final String id;
  final String courseName;
  final double credits;
  final double gradePoint;
  final String semester;

  const CourseGrade({
    required this.id,
    required this.courseName,
    required this.credits,
    required this.gradePoint,
    this.semester = 'Sem 1',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseName': courseName,
        'credits': credits,
        'gradePoint': gradePoint,
        'semester': semester,
      };

  factory CourseGrade.fromJson(Map<String, dynamic> j) => CourseGrade(
        id: j['id'] as String,
        courseName: j['courseName'] as String,
        credits: (j['credits'] as num?)?.toDouble() ?? 3.0,
        gradePoint: (j['gradePoint'] as num?)?.toDouble() ?? 0.0,
        semester: (j['semester'] as String?) ?? 'Sem 1',
      );
}

class AmbientTrack {
  final String key;
  final String label;
  final String hint;
  final IconData icon;

  const AmbientTrack({
    required this.key,
    required this.label,
    required this.hint,
    required this.icon,
  });
}

const List<AmbientTrack> kAmbientTracks = [
  AmbientTrack(key: 'rain', label: 'Soft Rain', hint: 'Filtered pink raindrop shimmer', icon: Icons.water_drop_rounded),
  AmbientTrack(key: 'brown', label: 'Brown Noise', hint: 'Deep masking waterfall calm', icon: Icons.graphic_eq_rounded),
  AmbientTrack(key: 'wind', label: 'Forest Wind', hint: 'Slow alpine breeze waves', icon: Icons.air_rounded),
  AmbientTrack(key: 'lofi', label: 'Lo-Fi Pad', hint: 'Warm breathing harmonic chords', icon: Icons.music_note_rounded),
  AmbientTrack(key: 'fire', label: 'Fireplace', hint: 'Cozy hearth & soft crackle', icon: Icons.local_fire_department_rounded),
  AmbientTrack(key: 'gamma', label: '40Hz Focus', hint: 'Subtle gamma focus pulse', icon: Icons.waves_rounded),
];

String dateKey(DateTime dt) =>
    '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

String formatMinutes(int minutes) {
  if (minutes < 60) return '${minutes}m';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (m == 0) return '${h}h';
  return '${h}h ${m}m';
}

String formatClock(int totalSeconds) {
  final clamped = totalSeconds < 0 ? 0 : totalSeconds;
  final h = clamped ~/ 3600;
  final m = (clamped % 3600) ~/ 60;
  final s = clamped % 60;
  if (h > 0) {
    return '${h.toString()}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

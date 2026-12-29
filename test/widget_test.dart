import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reclaim/main.dart';
import 'package:reclaim/models/models.dart';
import 'package:reclaim/services/app_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.reclaim.study/native');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'readState':
          return null;
        case 'writeState':
        case 'updateShieldConfig':
        case 'updateTimerNotification':
        case 'setAmbientMix':
        case 'setKeepScreenOn':
        case 'setDndEnabled':
        case 'testShieldOverlay':
          return true;
        case 'getPermissionsStatus':
          return <String, dynamic>{
            'usageAccess': false,
            'accessibility': false,
            'accessibilityConnected': false,
            'overlay': false,
            'batteryExempt': false,
            'dndPolicy': false,
            'notifications': true,
            'watchdogRunning': false,
            'heartbeatAgeSec': -1,
            'lastSeenPackage': '',
            'lastUrlDetected': '',
            'lastError': '',
            'blockedCount': 0,
          };
        case 'getTodayScreenTime':
          return <String, dynamic>{
            'granted': false,
            'totalMinutes': 0,
            'totalLaunches': 0,
            'apps': <dynamic>[],
          };
        case 'getBlockedEventsLog':
          return <dynamic>[];
        case 'getInstalledApps':
          return <dynamic>[];
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('Fresh launch starts completely clean with zero demo data & Always-Block websites ON', () async {
    final store = AppStore();
    await store.init();
    expect(store.sessions, isEmpty);
    expect(store.tasks, isEmpty);
    expect(store.classPeriods, isEmpty);
    expect(store.attendanceSubjects, isEmpty);
    expect(store.courseGrades, isEmpty);
    expect(store.totalXp, 0);
    expect(store.focusScorePercent, isNull);
    expect(store.shield.siteBlockingAlways, isTrue);
    expect(store.shield.siteBlockingEnabled, isTrue);
    store.dispose();
  });

  test('Quick Lock toggles cleanly', () async {
    final store = AppStore();
    await store.init();
    expect(store.isQuickBlockActive, isFalse);
    store.startQuickBlock(60);
    expect(store.isQuickBlockActive, isTrue);
    store.stopQuickBlock();
    expect(store.isQuickBlockActive, isFalse);
    store.startQuickBlock(null);
    expect(store.isQuickBlockActive, isTrue);
    store.dispose();
  });

  test('Attendance 75% rule calculator returns exact safe bunks & classes needed', () {
    const safe = AttendanceSubject(id: 'a1', name: 'DBMS', attended: 20, total: 24, targetPercent: 75);
    expect(safe.percent, closeTo(83.33, 0.1));
    expect(safe.safeBunks, 2); // 20 / 26 = 76.9%, 20 / 27 = 74.0%
    expect(safe.classesNeeded, 0);

    const short = AttendanceSubject(id: 'a2', name: 'OS', attended: 10, total: 20, targetPercent: 75);
    expect(short.percent, 50.0);
    expect(short.safeBunks, 0);
    expect(short.classesNeeded, 20); // 30 / 40 = 75%
  });

  test('CGPA weighted calculation works accurately', () async {
    final store = AppStore();
    await store.init();
    store.addCourseGrade(const CourseGrade(id: '1', courseName: 'Math', credits: 4, gradePoint: 10, semester: 'Sem 1'));
    store.addCourseGrade(const CourseGrade(id: '2', courseName: 'Physics', credits: 4, gradePoint: 8, semester: 'Sem 1'));
    store.addCourseGrade(const CourseGrade(id: '3', courseName: 'DSA', credits: 2, gradePoint: 9, semester: 'Sem 2'));
    expect(store.calculateCgpa(semester: 'Sem 1'), 9.0);
    expect(store.calculateCgpa(semester: 'Sem 2'), 9.0);
    expect(store.calculateCgpa(), 9.0);
    store.dispose();
  });

  test('SM-2 flashcard review & offline squad sync code round-trip', () {
    final card = Flashcard(id: 'c1', front: 'Q', back: 'A', nextReview: DateTime.now());
    expect(card.applyReview(2).intervalDays, 1);
    expect(card.applyReview(2).applyReview(2).intervalDays, 4);

    final m = SquadMember(id: 'u1', name: 'Zara', todayMinutes: 95, totalMinutes: 420, streak: 6, xp: 980, updatedAt: DateTime(2026, 12, 28));
    expect(SquadMember.decodeSyncCode(m.encodeSyncCode())?.name, 'Zara');
  });

  testWidgets('Reclaim v3 renders all tabs and Quick Lock cleanly at 360dp and 412dp', (tester) async {
    for (final size in [const Size(360, 780), const Size(412, 915)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(ReclaimApp(key: ValueKey(size)));
      await tester.pumpAndSettle();

      expect(find.text('Start Focus'), findsOneWidget);

      await tester.tap(find.text('Shield'));
      await tester.pumpAndSettle();
      expect(find.text('Quick Lock (Block Now)'), findsOneWidget);

      await tester.tap(find.text('Study'));
      await tester.pumpAndSettle();
      expect(find.text('Timetable'), findsOneWidget);

      await tester.tap(find.text('Timetable'));
      await tester.pumpAndSettle();
      await tester.drag(find.text('Timetable'), const Offset(-260, 0));
      await tester.pumpAndSettle();
      expect(find.text('Attendance'), findsOneWidget);
      await tester.tap(find.text('Attendance'));
      await tester.pumpAndSettle();
      expect(find.text('Attendance & 75% Calculator'), findsOneWidget);
      expect(find.text('CGPA'), findsOneWidget);
      await tester.tap(find.text('CGPA'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Stats'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

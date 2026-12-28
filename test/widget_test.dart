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
            'overlay': false,
            'batteryExempt': false,
            'dndPolicy': false,
            'notifications': true,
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

  test('Fresh launch starts completely clean with zero demo data', () async {
    final store = AppStore();
    await store.init();
    expect(store.sessions, isEmpty);
    expect(store.tasks, isEmpty);
    expect(store.exams, isEmpty);
    expect(store.decks, isEmpty);
    expect(store.notes, isEmpty);
    expect(store.habits, isEmpty);
    expect(store.blockedApps, isEmpty);
    expect(store.schedules, isEmpty);
    expect(store.squadMembers, isEmpty);
    expect(store.totalXp, 0);
    expect(store.focusScorePercent, isNull);
    store.dispose();
  });

  test('SM-2 flashcard review schedules intervals properly', () {
    final card = Flashcard(
      id: 'c1',
      front: 'Q',
      back: 'A',
      nextReview: DateTime.now(),
    );
    final good1 = card.applyReview(2);
    expect(good1.reps, 1);
    expect(good1.intervalDays, 1);

    final good2 = good1.applyReview(2);
    expect(good2.reps, 2);
    expect(good2.intervalDays, 4);

    final again = good2.applyReview(0);
    expect(again.reps, 0);
    expect(again.intervalDays, 0);
  });

  test('Offline squad sync code round-trips real progress cleanly', () {
    final member = SquadMember(
      id: 'u1',
      name: 'Zara',
      todayMinutes: 95,
      totalMinutes: 420,
      streak: 6,
      xp: 980,
      updatedAt: DateTime(2026, 12, 28, 10, 0),
    );
    final code = member.encodeSyncCode();
    expect(code.startsWith('RCLM:'), isTrue);
    final decoded = SquadMember.decodeSyncCode(code);
    expect(decoded, isNotNull);
    expect(decoded!.name, 'Zara');
    expect(decoded.todayMinutes, 95);
    expect(decoded.streak, 6);
  });

  test('AppStore strict mode prevents early pause or stop', () async {
    final store = AppStore();
    await store.init();
    store.toggleStrictMode(true);
    store.startOrResumeTimer();
    expect(store.isRunning, isTrue);

    store.pauseTimer();
    expect(store.isPaused, isFalse);

    store.stopTimer();
    expect(store.isRunning, isTrue);

    store.stopTimer(force: true);
    expect(store.isRunning, isFalse);
    store.dispose();
  });

  testWidgets('Reclaim v2 renders all 5 tabs cleanly at 360dp and 412dp widths', (tester) async {
    for (final size in [const Size(360, 780), const Size(412, 915)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(ReclaimApp(key: ValueKey(size)));
      await tester.pumpAndSettle();

      expect(find.text('Start Focus'), findsOneWidget);

      for (final tab in ['Shield', 'Study', 'Stats', 'Profile', 'Focus']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
      }

      // Confirm real Test Shield button & Usage Access empty state (no fake data)
      await tester.tap(find.text('Shield'));
      await tester.pumpAndSettle();
      expect(find.text('Test Shield Overlay Now'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Usage Access Required'),
        300,
        scrollable: find.descendant(
          of: find.byType(ListView).first,
          matching: find.byType(Scrollable),
        ).first,
      );
      expect(find.text('Usage Access Required'), findsOneWidget);
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

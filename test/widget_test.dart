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
          return true;
        case 'getPermissionsStatus':
          return <String, dynamic>{
            'usageAccess': false,
            'accessibility': false,
            'dndPolicy': false,
            'notifications': true,
            'blockedCount': 4,
          };
        case 'getTodayScreenTime':
          return <String, dynamic>{
            'granted': false,
            'totalMinutes': 0,
            'apps': <dynamic>[],
          };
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

  testWidgets('Reclaim renders all 5 tabs cleanly at 360dp and 412dp widths', (tester) async {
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

      // Open ambient sound mixer sheet
      await tester.tap(find.byTooltip('Focus Sounds'));
      await tester.pumpAndSettle();
      expect(find.text('Focus Sound Mixer'), findsOneWidget);
      await tester.tapAt(const Offset(20, 40));
      await tester.pumpAndSettle();

      // Switch to Forest Moss theme on Profile
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Forest Moss'), findsOneWidget);
      await tester.tap(find.text('Forest Moss'));
      await tester.pumpAndSettle();
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/focus_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/shield_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/study_screen.dart';
import 'services/app_store.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const ReclaimApp());
}

class ReclaimApp extends StatefulWidget {
  const ReclaimApp({super.key});

  @override
  State<ReclaimApp> createState() => _ReclaimAppState();
}

class _ReclaimAppState extends State<ReclaimApp> {
  final AppStore _store = AppStore();
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _store.init();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        final p = _store.palette;
        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: p.isDark ? Brightness.light : Brightness.dark,
            systemNavigationBarColor: p.bg,
            systemNavigationBarIconBrightness: p.isDark ? Brightness.light : Brightness.dark,
          ),
        );

        return MaterialApp(
          title: 'Reclaim',
          debugShowCheckedModeBanner: false,
          theme: p.toThemeData(),
          home: Scaffold(
            backgroundColor: p.bg,
            extendBody: true,
            body: !_store.isLoaded
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset('assets/images/reclaim_icon.png', width: 68, height: 68),
                        ),
                        const SizedBox(height: 16),
                        Text('Reclaim', style: TextStyle(color: p.textPrimary, fontSize: 22, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  )
                : IndexedStack(
                    index: _tabIndex,
                    children: [
                      FocusScreen(
                        store: _store,
                        onOpenShield: () => setState(() => _tabIndex = 1),
                      ),
                      ShieldScreen(store: _store),
                      StudyScreen(
                        store: _store,
                        onJumpToFocus: () => setState(() => _tabIndex = 0),
                      ),
                      StatsScreen(store: _store),
                      ProfileScreen(store: _store),
                    ],
                  ),
            bottomNavigationBar: _BottomNavBar(
              currentIndex: _tabIndex,
              palette: p,
              onSelect: (i) {
                HapticFeedback.selectionClick();
                setState(() => _tabIndex = i);
              },
            ),
          ),
        );
      },
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ReclaimPalette palette;
  final ValueChanged<int> onSelect;

  const _BottomNavBar({
    required this.currentIndex,
    required this.palette,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final items = const [
      (Icons.center_focus_strong_rounded, 'Focus'),
      (Icons.shield_rounded, 'Shield'),
      (Icons.menu_book_rounded, 'Study'),
      (Icons.insights_rounded, 'Stats'),
      (Icons.person_rounded, 'Profile'),
    ];

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: palette.bgElevated.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: palette.border.withValues(alpha: 0.9)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: palette.isDark ? 0.42 : 0.10),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(items.length, (i) {
            final sel = i == currentIndex;
            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: sel ? palette.accentSoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        items[i].$1,
                        size: 22,
                        color: sel ? palette.accent : palette.textMuted,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[i].$2,
                        style: TextStyle(
                          color: sel ? palette.accent : palette.textMuted,
                          fontSize: 10.5,
                          fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

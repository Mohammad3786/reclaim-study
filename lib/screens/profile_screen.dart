import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import '../services/native_bridge.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends StatelessWidget {
  final AppStore store;
  const ProfileScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final s = store;
    final p = s.palette;
    final initial = s.settings.userName.trim().isNotEmpty
        ? s.settings.userName.trim()[0].toUpperCase()
        : 'R';

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
        children: [
          Text('Profile & Themes', style: TextStyle(color: p.textPrimary, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
          Text('100% free forever • Every theme & strict feature unlocked', style: TextStyle(color: p.textMuted, fontSize: 12.5)),
          const SizedBox(height: 16),

          // Profile Level Card
          SurfaceCard(
            palette: p,
            borderColor: p.accent.withValues(alpha: 0.35),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: p.accentSoft,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.accent, width: 1.8),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: TextStyle(color: p.accent, fontSize: 24, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.settings.userName, style: TextStyle(color: p.textPrimary, fontSize: 18, fontWeight: FontWeight.w800)),
                          Text(s.settings.targetGoalTitle, style: TextStyle(color: p.textMuted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.edit_rounded, color: p.textSecondary, size: 20),
                      onPressed: () => _editProfile(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Level ${s.level} • ${s.levelTitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.accent, fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${s.xpIntoLevel} / 400 XP',
                      style: TextStyle(color: p.textMuted, fontSize: 11.5, fontFeatures: TabularText.features),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: s.levelProgress,
                    minHeight: 7,
                    backgroundColor: p.surfaceAlt,
                    color: p.accent,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _MiniMetric(label: 'Total Focus', value: formatMinutes(s.totalFocusMinutes), p: p)),
                    Expanded(child: _MiniMetric(label: 'Sessions', value: '${s.sessions.length}', p: p)),
                    Expanded(child: _MiniMetric(label: 'Total XP', value: '${s.totalXp}', p: p)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          SectionHeader(title: 'Free Themes (All Unlocked)', palette: p),
          const SizedBox(height: 10),
          SizedBox(
            height: 114,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: ReclaimThemes.all.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final theme = ReclaimThemes.all[i];
                final sel = theme.id == s.settings.themeId;
                return GestureDetector(
                  onTap: () => s.updateSettings(s.settings.copyWith(themeId: theme.id)),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 138,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: sel ? theme.accent : theme.border, width: sel ? 2 : 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(width: 14, height: 14, decoration: BoxDecoration(color: theme.accent, shape: BoxShape.circle)),
                            const SizedBox(width: 5),
                            Container(width: 14, height: 14, decoration: BoxDecoration(color: theme.secondary, shape: BoxShape.circle)),
                            const Spacer(),
                            if (sel) Icon(Icons.check_circle_rounded, color: theme.accent, size: 17),
                          ],
                        ),
                        const Spacer(),
                        Text(theme.name, style: TextStyle(color: theme.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                        Text(theme.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: theme.textMuted, fontSize: 10)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 22),
          SectionHeader(title: 'Timer & Focus Preferences', palette: p),
          const SizedBox(height: 10),
          SurfaceCard(
            palette: p,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _SliderRow(
                  label: 'Daily Focus Goal',
                  valueLabel: formatMinutes(s.settings.dailyGoalMinutes),
                  value: s.settings.dailyGoalMinutes.toDouble(),
                  min: 60,
                  max: 720,
                  divisions: 22,
                  p: p,
                  onChanged: (v) => s.updateSettings(s.settings.copyWith(dailyGoalMinutes: v.round())),
                ),
                const SizedBox(height: 8),
                _SliderRow(
                  label: 'Pomodoro Focus',
                  valueLabel: '${s.settings.pomodoroMinutes}m',
                  value: s.settings.pomodoroMinutes.toDouble(),
                  min: 10,
                  max: 90,
                  divisions: 16,
                  p: p,
                  onChanged: (v) => s.updateSettings(s.settings.copyWith(pomodoroMinutes: v.round())),
                ),
                const SizedBox(height: 8),
                _SliderRow(
                  label: 'Short Break',
                  valueLabel: '${s.settings.shortBreakMinutes}m',
                  value: s.settings.shortBreakMinutes.toDouble(),
                  min: 2,
                  max: 20,
                  divisions: 18,
                  p: p,
                  onChanged: (v) => s.updateSettings(s.settings.copyWith(shortBreakMinutes: v.round())),
                ),
                const SizedBox(height: 8),
                _SliderRow(
                  label: 'Long Break',
                  valueLabel: '${s.settings.longBreakMinutes}m',
                  value: s.settings.longBreakMinutes.toDouble(),
                  min: 10,
                  max: 45,
                  divisions: 7,
                  p: p,
                  onChanged: (v) => s.updateSettings(s.settings.copyWith(longBreakMinutes: v.round())),
                ),
                Divider(height: 20, color: p.border),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Auto-start Breaks', style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: Text('Transition smoothly when round finishes', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                  value: s.settings.autoStartBreak,
                  onChanged: (v) => s.updateSettings(s.settings.copyWith(autoStartBreak: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Auto Do Not Disturb', style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: Text('Mute notifications during focus sessions', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                  value: s.settings.autoDnd,
                  onChanged: (v) => s.updateSettings(s.settings.copyWith(autoDnd: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Auto-play Ambient Sounds', style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: Text('Start your saved mix on session start', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                  value: s.settings.autoPlayAmbient,
                  onChanged: (v) => s.updateSettings(s.settings.copyWith(autoPlayAmbient: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Keep Screen Awake', style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: Text('Use desk clock mode without screen dim', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                  value: s.settings.keepScreenOn,
                  onChanged: (v) => s.updateSettings(s.settings.copyWith(keepScreenOn: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Haptic Feedback', style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w600)),
                  value: s.settings.hapticsEnabled,
                  onChanged: (v) => s.updateSettings(s.settings.copyWith(hapticsEnabled: v)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          SectionHeader(title: 'Data & Privacy', palette: p),
          const SizedBox(height: 10),
          SurfaceCard(
            palette: p,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.upload_rounded, color: p.accent),
                  title: Text('Export Backup (JSON)', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text('Save or share all your study history offline', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                  onTap: () {
                    final json = s.exportJson();
                    Clipboard.setData(ClipboardData(text: json));
                    NativeBridge.shareText(json, title: 'Reclaim Backup JSON');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Backup JSON copied & ready to share')),
                    );
                  },
                ),
                Divider(height: 1, color: p.border),
                ListTile(
                  leading: Icon(Icons.download_rounded, color: p.secondary),
                  title: Text('Import Backup (JSON)', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text('Paste previously exported backup data', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                  onTap: () => _showImportDialog(context),
                ),
                Divider(height: 1, color: p.border),
                ListTile(
                  leading: Icon(Icons.restart_alt_rounded, color: p.danger),
                  title: Text('Erase All Local Data', style: TextStyle(color: p.danger, fontWeight: FontWeight.w600, fontSize: 14)),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Erase All Data?'),
                        content: const Text('This permanently clears your local sessions, tasks, decks, notes, habits, and shield rules.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: p.danger),
                            onPressed: () {
                              s.resetAllData();
                              Navigator.pop(ctx);
                            },
                            child: const Text('Erase'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          SurfaceCard(
            palette: p,
            color: p.surfaceAlt.withValues(alpha: 0.5),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset('assets/images/reclaim_icon.png', width: 44, height: 44),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Reclaim v2.0.0', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800, fontSize: 14)),
                      Text(
                        'Zero subscriptions. Zero ads. Zero demo data. 100% local on-device privacy.',
                        style: TextStyle(color: p.textMuted, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _editProfile(BuildContext context) {
    final s = store;
    final nameCtrl = TextEditingController(text: s.settings.userName);
    final goalCtrl = TextEditingController(text: s.settings.targetGoalTitle);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 10),
            TextField(controller: goalCtrl, decoration: const InputDecoration(labelText: 'Target Exam / Goal')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              s.updateSettings(s.settings.copyWith(
                userName: nameCtrl.text.trim().isEmpty ? 'Scholar' : nameCtrl.text.trim(),
                targetGoalTitle: goalCtrl.text.trim().isEmpty ? 'Focus Mastery' : goalCtrl.text.trim(),
              ));
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showImportDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import Backup JSON'),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'Paste JSON backup here...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final ok = store.importJson(ctrl.text.trim());
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(ok ? 'Backup restored!' : 'Invalid JSON backup')),
              );
            },
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final ReclaimPalette p;
  const _MiniMetric({required this.label, required this.value, required this.p});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(color: p.textPrimary, fontSize: 16, fontWeight: FontWeight.w800, fontFeatures: TabularText.features)),
        Text(label, style: TextStyle(color: p.textMuted, fontSize: 11)),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ReclaimPalette p;
  final ValueChanged<double> onChanged;

  const _SliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.p,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Text(label, style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w600)),
            const Spacer(),
            Text(valueLabel, style: TextStyle(color: p.accent, fontSize: 13, fontWeight: FontWeight.w700, fontFeatures: TabularText.features)),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

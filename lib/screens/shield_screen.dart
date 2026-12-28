import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import '../services/native_bridge.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ShieldScreen extends StatefulWidget {
  final AppStore store;
  const ShieldScreen({super.key, required this.store});

  @override
  State<ShieldScreen> createState() => _ShieldScreenState();
}

class _ShieldScreenState extends State<ShieldScreen> {
  @override
  void initState() {
    super.initState();
    widget.store.refreshNativeStatus();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final p = s.palette;
    final perm = s.permissions;
    final readyCount = (perm.accessibility ? 1 : 0) +
        (perm.usageAccess ? 1 : 0) +
        (perm.dndPolicy ? 1 : 0) +
        (perm.notifications ? 1 : 0);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Shield', style: TextStyle(color: p.textPrimary, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
                    Text('Block Reels, Shorts, apps & distracting sites', style: TextStyle(color: p.textMuted, fontSize: 12.5)),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => s.refreshNativeStatus(),
                icon: Icon(Icons.refresh_rounded, color: p.textSecondary),
                tooltip: 'Refresh permissions & usage',
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Shield Readiness Banner (shows real Android permission status)
          SurfaceCard(
            palette: p,
            borderColor: readyCount >= 2 ? p.accent.withValues(alpha: 0.45) : p.secondary.withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: readyCount >= 2 ? p.accentSoft : p.secondarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        readyCount >= 2 ? Icons.verified_user_rounded : Icons.security_rounded,
                        color: readyCount >= 2 ? p.accent : p.secondary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            readyCount == 4 ? 'Full Native Shield Ready' : 'Enable Android Shield ($readyCount/4)',
                            style: TextStyle(color: p.textPrimary, fontSize: 14.5, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            perm.blockedCount > 0
                                ? '${perm.blockedCount} distractions stopped locally'
                                : 'All rules run 100% locally — zero data leaves device',
                            style: TextStyle(color: p.textMuted, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _PermChip(
                      label: 'App & Reels Blocker',
                      granted: perm.accessibility,
                      palette: p,
                      onTap: () async {
                        await NativeBridge.openAccessibilitySettings();
                        Future.delayed(const Duration(seconds: 1), s.refreshNativeStatus);
                      },
                    ),
                    _PermChip(
                      label: 'Usage Access',
                      granted: perm.usageAccess,
                      palette: p,
                      onTap: () async {
                        await NativeBridge.openUsageSettings();
                        Future.delayed(const Duration(seconds: 1), s.refreshNativeStatus);
                      },
                    ),
                    _PermChip(
                      label: 'Do Not Disturb',
                      granted: perm.dndPolicy,
                      palette: p,
                      onTap: () async {
                        await NativeBridge.openDndSettings();
                        Future.delayed(const Duration(seconds: 1), s.refreshNativeStatus);
                      },
                    ),
                    _PermChip(
                      label: 'Notifications',
                      granted: perm.notifications,
                      palette: p,
                      onTap: () async {
                        await NativeBridge.openNotificationSettings();
                        Future.delayed(const Duration(seconds: 1), s.refreshNativeStatus);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          SectionHeader(title: 'Doomscroll Blockers', palette: p),
          const SizedBox(height: 10),

          SurfaceCard(
            palette: p,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                _ToggleRow(
                  palette: p,
                  icon: Icons.ondemand_video_rounded,
                  title: 'Instagram Reels Blocker',
                  subtitle: 'Keep DMs & search usable, block infinite Reels',
                  value: s.shield.blockInstagramReels,
                  onChanged: (v) => s.updateShield(s.shield.copyWith(blockInstagramReels: v)),
                ),
                Divider(height: 1, color: p.border),
                _ToggleRow(
                  palette: p,
                  icon: Icons.play_circle_fill_rounded,
                  title: 'YouTube Shorts Blocker',
                  subtitle: 'Watch lectures without falling into Shorts',
                  value: s.shield.blockYoutubeShorts,
                  onChanged: (v) => s.updateShield(s.shield.copyWith(blockYoutubeShorts: v)),
                ),
                Divider(height: 1, color: p.border),
                _ToggleRow(
                  palette: p,
                  icon: Icons.school_rounded,
                  title: 'YouTube Study Mode',
                  subtitle: '${s.shield.youtubeWhitelist.length} study channels whitelisted',
                  value: s.shield.youtubeStudyMode,
                  onChanged: (v) => s.updateShield(s.shield.copyWith(youtubeStudyMode: v)),
                ),
                Divider(height: 1, color: p.border),
                _ToggleRow(
                  palette: p,
                  icon: Icons.flash_on_rounded,
                  title: 'Snapchat Spotlight & FB Reels',
                  subtitle: 'Auto-bounce back from short-video feeds',
                  value: s.shield.blockSnapchatSpotlight && s.shield.blockFacebookReels,
                  onChanged: (v) => s.updateShield(
                    s.shield.copyWith(blockSnapchatSpotlight: v, blockFacebookReels: v),
                  ),
                ),
              ],
            ),
          ),

          if (s.shield.youtubeStudyMode) ...[
            const SizedBox(height: 10),
            SurfaceCard(
              palette: p,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Study Channel Whitelist', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => _showAddChannelDialog(context),
                        child: Text('+ Add', style: TextStyle(color: p.accent, fontWeight: FontWeight.w700, fontSize: 12.5)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: s.shield.youtubeWhitelist.map((ch) => Chip(
                          label: Text(ch, style: TextStyle(color: p.textPrimary, fontSize: 12)),
                          backgroundColor: p.surfaceAlt,
                          side: BorderSide(color: p.border),
                          deleteIconColor: p.textMuted,
                          onDeleted: () => s.removeYoutubeChannel(ch),
                        )).toList(),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),
          SectionHeader(
            title: 'Blocked Apps & Quotas',
            actionLabel: '+ Add App',
            palette: p,
            onAction: () => _showAppPickerSheet(context),
          ),
          const SizedBox(height: 10),

          SurfaceCard(
            palette: p,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: s.blockedApps.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text('No apps blocked yet. Tap + Add App to pick distracting apps.', style: TextStyle(color: p.textMuted)),
                  )
                : Column(
                    children: List.generate(s.blockedApps.length, (i) {
                      final rule = s.blockedApps[i];
                      return Column(
                        children: [
                          if (i > 0) Divider(height: 1, color: p.border),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: p.surfaceAlt,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    rule.appName.isNotEmpty ? rule.appName[0].toUpperCase() : 'A',
                                    style: TextStyle(color: p.accent, fontWeight: FontWeight.w800, fontSize: 15),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(rule.appName, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
                                      Text(
                                        'Limit ${rule.dailyLimitMinutes}m/day • ${rule.alwaysBlocked ? 'Always blocked' : 'Blocked in focus'}',
                                        style: TextStyle(color: p.textMuted, fontSize: 11.5),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.tune_rounded, color: p.textSecondary, size: 20),
                                  onPressed: () => _showEditAppRule(context, rule),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
          ),

          const SizedBox(height: 20),
          SectionHeader(
            title: 'Scheduled Focus Blocks',
            actionLabel: '+ New',
            palette: p,
            onAction: () => _showAddScheduleDialog(context),
          ),
          const SizedBox(height: 10),

          ...s.schedules.map((sc) => SurfaceCard(
                palette: p,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sc.name, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 14)),
                          const SizedBox(height: 3),
                          Text(
                            '${sc.timeRangeLabel} • ${_daysLabel(sc.weekdays)}',
                            style: TextStyle(color: p.textMuted, fontSize: 12, fontFeatures: TabularText.features),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => s.deleteSchedule(sc.id),
                      icon: Icon(Icons.delete_outline_rounded, color: p.textMuted, size: 19),
                    ),
                    Switch(
                      value: sc.enabled,
                      onChanged: (_) => s.toggleSchedule(sc.id),
                    ),
                  ],
                ),
              )),

          const SizedBox(height: 12),
          SectionHeader(
            title: 'Distracting Websites',
            actionLabel: '+ Add Site',
            palette: p,
            onAction: () => _showAddSiteDialog(context),
          ),
          const SizedBox(height: 10),
          SurfaceCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Block sites in Chrome, Brave, Firefox & Edge during focus',
                        style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                      ),
                    ),
                    Switch(
                      value: s.shield.siteBlockingEnabled,
                      onChanged: (v) => s.updateShield(s.shield.copyWith(siteBlockingEnabled: v)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: s.shield.blockedSites.map((site) => Chip(
                        label: Text(site, style: TextStyle(color: p.textPrimary, fontSize: 12)),
                        backgroundColor: p.surfaceAlt,
                        side: BorderSide(color: p.border),
                        deleteIconColor: p.textMuted,
                        onDeleted: () => s.removeBlockedSite(site),
                      )).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          SectionHeader(
            title: "Today's Screen Time",
            palette: p,
            actionLabel: s.usageGranted ? 'Live Data' : 'Grant Access',
            onAction: s.usageGranted
                ? null
                : () async {
                    await NativeBridge.openUsageSettings();
                    Future.delayed(const Duration(seconds: 1), s.refreshNativeStatus);
                  },
          ),
          const SizedBox(height: 10),
          _buildScreenTimeCard(p, s),
        ],
      ),
    );
  }

  Widget _buildScreenTimeCard(ReclaimPalette p, AppStore s) {
    final items = s.usageGranted && s.usageApps.isNotEmpty
        ? s.usageApps.take(5).toList()
        : const [
            UsageStatItem(packageName: 'com.instagram.android', appName: 'Instagram', minutes: 34),
            UsageStatItem(packageName: 'com.google.android.youtube', appName: 'YouTube', minutes: 48),
            UsageStatItem(packageName: 'com.whatsapp', appName: 'WhatsApp', minutes: 21),
            UsageStatItem(packageName: 'com.android.chrome', appName: 'Chrome', minutes: 19),
          ];
    final maxM = items.map((e) => e.minutes).fold(1, (a, b) => a > b ? a : b);
    final total = s.usageGranted ? s.usageTotalMinutes : items.fold(0, (a, b) => a + b.minutes);

    return SurfaceCard(
      palette: p,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                formatMinutes(total),
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  fontFeatures: TabularText.features,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: s.usageGranted ? p.accentSoft : p.secondarySoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  s.usageGranted ? 'LIVE ANDROID' : 'PREVIEW DATA',
                  style: TextStyle(
                    color: s.usageGranted ? p.accent : p.secondary,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (!s.usageGranted) ...[
            const SizedBox(height: 4),
            Text('Enable Usage Access above to track real phone screen time.', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
          ],
          const SizedBox(height: 14),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(item.appName, style: TextStyle(color: p.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                        const Spacer(),
                        Text(formatMinutes(item.minutes), style: TextStyle(color: p.textSecondary, fontSize: 12, fontFeatures: TabularText.features)),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: (item.minutes / maxM).clamp(0.05, 1.0),
                        minHeight: 6,
                        backgroundColor: p.surfaceAlt,
                        color: p.secondary,
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  String _daysLabel(List<int> days) {
    if (days.length == 7) return 'Every day';
    if (days.length == 5 && !days.contains(6) && !days.contains(7)) return 'Weekdays';
    const map = {1: 'Mon', 2: 'Tue', 3: 'Wed', 4: 'Thu', 5: 'Fri', 6: 'Sat', 7: 'Sun'};
    return days.map((d) => map[d] ?? '').join(', ');
  }

  void _showAppPickerSheet(BuildContext context) async {
    final s = widget.store;
    await s.loadInstalledApps();
    if (!context.mounted) return;
    final p = s.palette;
    final fallback = const [
      NativeAppInfo(packageName: 'com.instagram.android', appName: 'Instagram', isSystem: false),
      NativeAppInfo(packageName: 'com.google.android.youtube', appName: 'YouTube', isSystem: false),
      NativeAppInfo(packageName: 'com.snapchat.android', appName: 'Snapchat', isSystem: false),
      NativeAppInfo(packageName: 'com.facebook.katana', appName: 'Facebook', isSystem: false),
      NativeAppInfo(packageName: 'com.twitter.android', appName: 'X (Twitter)', isSystem: false),
      NativeAppInfo(packageName: 'com.reddit.frontpage', appName: 'Reddit', isSystem: false),
      NativeAppInfo(packageName: 'com.netflix.mediaclient', appName: 'Netflix', isSystem: false),
      NativeAppInfo(packageName: 'com.discord', appName: 'Discord', isSystem: false),
    ];
    final apps = s.installedApps.isNotEmpty ? s.installedApps : fallback;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        builder: (ctx, scrollCtrl) => AnimatedBuilder(
          animation: s,
          builder: (ctx, _) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(
                  children: [
                    Text('Select Apps to Block', style: TextStyle(color: p.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text('${s.blockedApps.length} selected', style: TextStyle(color: p.accent, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollCtrl,
                  itemCount: apps.length,
                  itemBuilder: (_, i) {
                    final app = apps[i];
                    final isBlocked = s.blockedApps.any((b) => b.packageName == app.packageName);
                    return CheckboxListTile(
                      value: isBlocked,
                      activeColor: p.accent,
                      title: Text(app.appName, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600)),
                      subtitle: Text(app.packageName, style: TextStyle(color: p.textMuted, fontSize: 11)),
                      onChanged: (_) => s.toggleBlockedApp(app.packageName, app.appName),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditAppRule(BuildContext context, BlockedAppRule rule) {
    final s = widget.store;
    final p = s.palette;
    int limit = rule.dailyLimitMinutes;
    bool focusBlock = rule.blockDuringFocus;
    bool always = rule.alwaysBlocked;

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(rule.appName, style: TextStyle(color: p.textPrimary, fontSize: 19, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('Daily Limit', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Text('${limit}m / day', style: TextStyle(color: p.accent, fontWeight: FontWeight.w700, fontFeatures: TabularText.features)),
                ],
              ),
              Slider(
                value: limit.toDouble(),
                min: 5,
                max: 180,
                divisions: 35,
                onChanged: (v) => setD(() => limit = v.round()),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Block during Focus Sessions'),
                value: focusBlock,
                onChanged: (v) => setD(() => focusBlock = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Always Block (Strict Lock)'),
                value: always,
                onChanged: (v) => setD(() => always = v),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: p.danger, side: BorderSide(color: p.danger.withValues(alpha: 0.4))),
                    onPressed: () {
                      s.toggleBlockedApp(rule.packageName, rule.appName);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Remove'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.isDark ? const Color(0xFF07110E) : Colors.white,
                      ),
                      onPressed: () {
                        s.updateBlockedAppRule(rule.copyWith(
                          dailyLimitMinutes: limit,
                          blockDuringFocus: focusBlock,
                          alwaysBlocked: always,
                        ));
                        Navigator.pop(ctx);
                      },
                      child: const Text('Save Rule'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddScheduleDialog(BuildContext context) {
    final s = widget.store;
    final p = s.palette;
    final nameCtrl = TextEditingController();
    TimeOfDay start = const TimeOfDay(hour: 16, minute: 0);
    TimeOfDay end = const TimeOfDay(hour: 19, minute: 0);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('New Focus Schedule'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  hintText: 'e.g., Afternoon Problem Solving',
                  filled: true,
                  fillColor: p.surfaceAlt,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showTimePicker(context: ctx, initialTime: start);
                        if (picked != null) setD(() => start = picked);
                      },
                      child: Text('From ${start.format(ctx)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showTimePicker(context: ctx, initialTime: end);
                        if (picked != null) setD(() => end = picked);
                      },
                      child: Text('To ${end.format(ctx)}'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                s.addSchedule(BlockSchedule(
                  id: 'sc_${DateTime.now().millisecondsSinceEpoch}',
                  name: nameCtrl.text.trim().isEmpty ? 'Study Block' : nameCtrl.text.trim(),
                  startMinutes: start.hour * 60 + start.minute,
                  endMinutes: end.hour * 60 + end.minute,
                  weekdays: const [1, 2, 3, 4, 5, 6, 7],
                ));
                Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddSiteDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Block Website'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g., twitter.com, twitch.tv'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              widget.store.addBlockedSite(ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Block'),
          ),
        ],
      ),
    );
  }

  void _showAddChannelDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Whitelist YouTube Channel'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g., 3Blue1Brown, Unacademy'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              widget.store.addYoutubeChannel(ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Allow'),
          ),
        ],
      ),
    );
  }
}

class _PermChip extends StatelessWidget {
  final String label;
  final bool granted;
  final ReclaimPalette palette;
  final VoidCallback onTap;

  const _PermChip({
    required this.label,
    required this.granted,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: granted ? palette.accentSoft : palette.surfaceAlt,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: granted ? palette.accent : palette.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              granted ? Icons.check_circle_rounded : Icons.settings_rounded,
              size: 13,
              color: granted ? palette.accent : palette.secondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: granted ? palette.accent : palette.textPrimary,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final ReclaimPalette palette;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.palette,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: value ? palette.accentSoft : palette.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: value ? palette.accent : palette.textMuted, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: palette.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w600)),
                Text(subtitle, style: TextStyle(color: palette.textMuted, fontSize: 11.5)),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

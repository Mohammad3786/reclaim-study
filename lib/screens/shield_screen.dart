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

class _ShieldScreenState extends State<ShieldScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.store.refreshNativeStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.store.refreshNativeStatus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final p = s.palette;
    final perm = s.permissions;
    final coreReady = perm.accessibility && perm.overlay && perm.usageAccess;
    final quickActive = s.isQuickBlockActive;
    final readyCount = (perm.accessibility ? 1 : 0) +
        (perm.overlay ? 1 : 0) +
        (perm.usageAccess ? 1 : 0) +
        (perm.batteryExempt ? 1 : 0) +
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
                    Text('Real-time app, Reels & website blocker', style: TextStyle(color: p.textMuted, fontSize: 12.5)),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => s.refreshNativeStatus(),
                icon: Icon(Icons.refresh_rounded, color: p.textSecondary),
                tooltip: 'Refresh diagnostics & usage',
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Instant Quick Lock Control (blocks all selected apps & sites IMMEDIATELY!)
          SurfaceCard(
            palette: p,
            color: quickActive ? p.accentSoft : p.surface,
            borderColor: quickActive ? p.accent : p.border,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: quickActive ? p.accent : p.surfaceAlt,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        quickActive ? Icons.lock_rounded : Icons.lock_open_rounded,
                        color: quickActive ? (p.isDark ? const Color(0xFF07110E) : Colors.white) : p.textSecondary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            quickActive ? 'Quick Lock ACTIVE' : 'Quick Lock (Block Now)',
                            style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            quickActive
                                ? s.quickBlockLabel
                                : 'Block all selected apps immediately without starting a timer',
                            style: TextStyle(color: quickActive ? p.accent : p.textMuted, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (quickActive)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: p.danger,
                        side: BorderSide(color: p.danger.withValues(alpha: 0.45)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: s.stopQuickBlock,
                      icon: const Icon(Icons.lock_open_rounded, size: 17),
                      label: const Text('Unlock Quick Block', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _QuickLockPill(label: '30m', palette: p, onTap: () => s.startQuickBlock(30)),
                      _QuickLockPill(label: '1h', palette: p, onTap: () => s.startQuickBlock(60)),
                      _QuickLockPill(label: '2h', palette: p, onTap: () => s.startQuickBlock(120)),
                      _QuickLockPill(label: 'Until Off', palette: p, onTap: () => s.startQuickBlock(null)),
                    ],
                  ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Shield Permissions + Android 13-16 Restricted Settings helper
          SurfaceCard(
            palette: p,
            borderColor: coreReady ? p.accent.withValues(alpha: 0.45) : p.secondary.withValues(alpha: 0.55),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      coreReady ? Icons.verified_user_rounded : Icons.warning_amber_rounded,
                      color: coreReady ? p.accent : p.secondary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            coreReady ? 'Blocking Engine Ready ($readyCount/6)' : 'Setup Required ($readyCount/6)',
                            style: TextStyle(color: p.textPrimary, fontSize: 14.5, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            coreReady
                                ? '${perm.blockedCount} distraction(s) blocked today'
                                : 'Tap the 3 starred permissions below so blocking activates',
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
                      label: 'Accessibility*',
                      granted: perm.accessibility,
                      palette: p,
                      onTap: () => NativeBridge.openAccessibilitySettings(),
                    ),
                    _PermChip(
                      label: 'Overlay Shield*',
                      granted: perm.overlay,
                      palette: p,
                      onTap: () => NativeBridge.openOverlaySettings(),
                    ),
                    _PermChip(
                      label: 'Usage Access*',
                      granted: perm.usageAccess,
                      palette: p,
                      onTap: () => NativeBridge.openUsageSettings(),
                    ),
                    _PermChip(
                      label: 'No Battery Kill',
                      granted: perm.batteryExempt,
                      palette: p,
                      onTap: () => NativeBridge.requestIgnoreBatteryOptimizations(),
                    ),
                    _PermChip(
                      label: 'Do Not Disturb',
                      granted: perm.dndPolicy,
                      palette: p,
                      onTap: () => NativeBridge.openDndSettings(),
                    ),
                    _PermChip(
                      label: 'Notifications',
                      granted: perm.notifications,
                      palette: p,
                      onTap: () => NativeBridge.openNotificationSettings(),
                    ),
                  ],
                ),
                if (!perm.accessibility) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: p.secondarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Android 13–16: "Restricted setting" greyed out?',
                          style: TextStyle(color: p.secondary, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Tap App Info below → tap ⋮ (top right) → "Allow restricted settings" → return and enable Reclaim in Accessibility.',
                          style: TextStyle(color: p.textSecondary, fontSize: 11.5, height: 1.35),
                        ),
                        const SizedBox(height: 6),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: p.secondary,
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => NativeBridge.openAppInfoSettings(),
                          icon: const Icon(Icons.info_outline_rounded, size: 15),
                          label: const Text('Open App Info', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                // Live Diagnostic Strip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                  decoration: BoxDecoration(
                    color: p.surfaceAlt.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: perm.accessibilityConnected ? p.accent : p.secondary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              perm.accessibilityConnected
                                  ? 'Engine live${perm.heartbeatAgeSec >= 0 ? ' (${perm.heartbeatAgeSec}s ago)' : ''} • Watchdog ${perm.watchdogRunning ? 'ON' : 'idle'}'
                                  : 'Engine waiting • Enable Accessibility above',
                              style: TextStyle(color: p.textPrimary, fontSize: 11.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      if (perm.lastUrlDetected.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Last URL read: ${perm.lastUrlDetected}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.textMuted, fontSize: 10.5),
                        ),
                      ],
                      if (perm.lastError.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Error: ${perm.lastError}',
                          style: TextStyle(color: p.danger, fontSize: 10.5),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.accent,
                      side: BorderSide(color: p.accent.withValues(alpha: 0.45)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      await NativeBridge.testShieldOverlay();
                      if (!perm.overlay && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Enable Overlay Shield above so blocking pops cleanly over any app.'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Test Shield Overlay Now', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          SectionHeader(
            title: 'Website Blocker',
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
                _ToggleRow(
                  palette: p,
                  icon: Icons.public_off_rounded,
                  title: 'Block Distracting Websites',
                  subtitle: 'Chrome, Brave, Firefox, Edge, Opera, Samsung, DuckDuckGo & more',
                  value: s.shield.siteBlockingEnabled,
                  onChanged: (v) => s.updateShield(s.shield.copyWith(siteBlockingEnabled: v)),
                ),
                if (s.shield.siteBlockingEnabled) ...[
                  Divider(height: 12, color: p.border),
                  _ToggleRow(
                    palette: p,
                    icon: Icons.all_inclusive_rounded,
                    title: 'Block Always (Even Without Timer)',
                    subtitle: s.shield.siteBlockingAlways
                        ? 'Blocks listed sites immediately anytime'
                        : 'Only blocks during Focus, Quick Lock, Schedules & Classes',
                    value: s.shield.siteBlockingAlways,
                    onChanged: (v) => s.updateShield(s.shield.copyWith(siteBlockingAlways: v)),
                  ),
                ],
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
            title: 'Blocked Apps & Quotas',
            actionLabel: '+ Add App',
            palette: p,
            onAction: () => _showAppPickerSheet(context),
          ),
          const SizedBox(height: 10),
          SurfaceCard(
            palette: p,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: s.blockedApps.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Column(
                      children: [
                        Icon(Icons.apps_rounded, color: p.textMuted, size: 28),
                        const SizedBox(height: 8),
                        Text('No apps selected yet', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 14)),
                        const SizedBox(height: 4),
                        Text(
                          'Tap + Add App to pick distracting apps from your phone. Use the Always chip or Quick Lock to block them immediately.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: List.generate(s.blockedApps.length, (i) {
                      final rule = s.blockedApps[i];
                      final liveStat = s.usageApps.where((u) => u.packageName == rule.packageName).firstOrNull;
                      return Column(
                        children: [
                          if (i > 0) Divider(height: 1, color: p.border),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: rule.alwaysBlocked ? p.secondarySoft : p.surfaceAlt,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    rule.appName.isNotEmpty ? rule.appName[0].toUpperCase() : 'A',
                                    style: TextStyle(
                                      color: rule.alwaysBlocked ? p.secondary : p.accent,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(rule.appName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600, fontSize: 13.5)),
                                      Text(
                                        '${liveStat != null ? 'Used ${liveStat.minutes}m / ' : 'Quota '}${rule.dailyLimitMinutes}m',
                                        style: TextStyle(color: p.textMuted, fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                                // Inline 1-tap Always Block toggle!
                                GestureDetector(
                                  onTap: () => s.updateBlockedAppRule(
                                    rule.copyWith(alwaysBlocked: !rule.alwaysBlocked),
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: rule.alwaysBlocked ? p.secondarySoft : p.surfaceAlt,
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(
                                        color: rule.alwaysBlocked ? p.secondary : p.border,
                                      ),
                                    ),
                                    child: Text(
                                      rule.alwaysBlocked ? 'Always' : 'Focus',
                                      style: TextStyle(
                                        color: rule.alwaysBlocked ? p.secondary : p.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(Icons.tune_rounded, color: p.textSecondary, size: 19),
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
                  title: 'Instagram Reels (App & Browser)',
                  subtitle: 'Keep DMs usable, block infinite Reels',
                  value: s.shield.blockInstagramReels,
                  onChanged: (v) => s.updateShield(s.shield.copyWith(blockInstagramReels: v)),
                ),
                Divider(height: 1, color: p.border),
                _ToggleRow(
                  palette: p,
                  icon: Icons.play_circle_fill_rounded,
                  title: 'YouTube Shorts (App & Browser)',
                  subtitle: 'Watch lectures without Shorts scrolling',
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
                  subtitle: 'Auto-bounce from short-video feeds',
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
            title: 'Scheduled Focus Blocks',
            actionLabel: '+ New',
            palette: p,
            onAction: () => _showAddScheduleDialog(context),
          ),
          const SizedBox(height: 10),
          if (s.schedules.isEmpty)
            SurfaceCard(
              palette: p,
              child: Text(
                'No custom schedules yet. Classes marked "Auto-block" in Study → Timetable also block distractions automatically!',
                style: TextStyle(color: p.textMuted, fontSize: 12.5),
              ),
            )
          else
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

          const SizedBox(height: 20),
          SectionHeader(
            title: "Today's Screen Time",
            palette: p,
            actionLabel: s.usageGranted ? 'Live Usage' : 'Enable',
            onAction: s.usageGranted ? null : () => NativeBridge.openUsageSettings(),
          ),
          const SizedBox(height: 10),
          _buildRealScreenTimeCard(p, s),

          if (s.blockedLog.isNotEmpty) ...[
            const SizedBox(height: 20),
            SectionHeader(title: 'Recently Blocked', palette: p),
            const SizedBox(height: 10),
            SurfaceCard(
              palette: p,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                children: s.blockedLog.take(8).map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          Icon(Icons.block_rounded, color: p.secondary, size: 16),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.label, style: TextStyle(color: p.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                                Text(item.reason, style: TextStyle(color: p.textMuted, fontSize: 11)),
                              ],
                            ),
                          ),
                          Text(
                            '${item.timestamp.hour.toString().padLeft(2, '0')}:${item.timestamp.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(color: p.textMuted, fontSize: 11, fontFeatures: TabularText.features),
                          ),
                        ],
                      ),
                    )).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRealScreenTimeCard(ReclaimPalette p, AppStore s) {
    if (!s.usageGranted) {
      return SurfaceCard(
        palette: p,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bar_chart_rounded, color: p.secondary, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Usage Access Required', style: TextStyle(color: p.textPrimary, fontSize: 14.5, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Grant Usage Access to see real phone screen time, app open counts, and enforce daily app quotas.',
              style: TextStyle(color: p.textMuted, fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.isDark ? const Color(0xFF07110E) : Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                ),
                onPressed: () => NativeBridge.openUsageSettings(),
                child: const Text('Grant Usage Access', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      );
    }

    if (s.usageApps.isEmpty) {
      return SurfaceCard(
        palette: p,
        child: Text('Usage Access is active! No foreground app usage recorded yet today.', style: TextStyle(color: p.textMuted, fontSize: 12.5)),
      );
    }

    final maxM = s.usageApps.map((e) => e.minutes).fold(1, (a, b) => a > b ? a : b);
    return SurfaceCard(
      palette: p,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(formatMinutes(s.usageTotalMinutes), style: TextStyle(color: p.textPrimary, fontSize: 24, fontWeight: FontWeight.w800, fontFeatures: TabularText.features)),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: p.accentSoft, borderRadius: BorderRadius.circular(99)),
                child: Text('${s.usageTotalLaunches} opens', style: TextStyle(color: p.accent, fontSize: 10.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...s.usageApps.take(8).map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(item.appName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                        ),
                        Text('${formatMinutes(item.minutes)} • ${item.launches}x', style: TextStyle(color: p.textSecondary, fontSize: 11.5, fontFeatures: TabularText.features)),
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
    String search = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          builder: (ctx, scrollCtrl) => AnimatedBuilder(
            animation: s,
            builder: (ctx, _) {
              final allApps = s.installedApps;
              final filtered = allApps.where((a) {
                if (search.trim().isEmpty) return true;
                final q = search.toLowerCase();
                return a.appName.toLowerCase().contains(q) || a.packageName.toLowerCase().contains(q);
              }).toList();

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: Row(
                      children: [
                        Text('Select Installed Apps', style: TextStyle(color: p.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                        const Spacer(),
                        Text('${s.blockedApps.length} blocked', style: TextStyle(color: p.accent, fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: TextField(
                      onChanged: (v) => setSheet(() => search = v),
                      decoration: InputDecoration(
                        hintText: 'Search installed apps...',
                        prefixIcon: Icon(Icons.search_rounded, color: p.textMuted, size: 20),
                        filled: true,
                        fillColor: p.surfaceAlt,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  Expanded(
                    child: allApps.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text('No installed launcher apps detected on this device.', textAlign: TextAlign.center, style: TextStyle(color: p.textMuted)),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollCtrl,
                            itemCount: filtered.length,
                            itemBuilder: (_, i) {
                              final app = filtered[i];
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
              );
            },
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
                  Text('Daily Quota', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Text(limit == 0 ? 'Off' : '${limit}m / day', style: TextStyle(color: p.accent, fontWeight: FontWeight.w700, fontFeatures: TabularText.features)),
                ],
              ),
              Slider(value: limit.toDouble(), min: 0, max: 180, divisions: 36, onChanged: (v) => setD(() => limit = v.round())),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Block in Focus, Quick Lock & Schedules'),
                value: focusBlock,
                onChanged: (v) => setD(() => focusBlock = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Always Block (Immediate)'),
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
                      style: FilledButton.styleFrom(backgroundColor: p.accent, foregroundColor: p.isDark ? const Color(0xFF07110E) : Colors.white),
                      onPressed: () {
                        s.updateBlockedAppRule(rule.copyWith(dailyLimitMinutes: limit, blockDuringFocus: focusBlock, alwaysBlocked: always));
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
    final selectedDays = <int>{1, 2, 3, 4, 5, 6, 7};
    const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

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
                  hintText: 'e.g., Evening Study Block',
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
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (i) {
                  final d = i + 1;
                  final on = selectedDays.contains(d);
                  return GestureDetector(
                    onTap: () => setD(() {
                      if (on && selectedDays.length > 1) {
                        selectedDays.remove(d);
                      } else {
                        selectedDays.add(d);
                      }
                    }),
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: on ? p.accent : p.surfaceAlt, borderRadius: BorderRadius.circular(8)),
                      child: Text(dayLetters[i], style: TextStyle(color: on ? (p.isDark ? const Color(0xFF07110E) : Colors.white) : p.textMuted, fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  );
                }),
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
                  weekdays: selectedDays.toList()..sort(),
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
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(hintText: 'e.g., twitter.com, twitch.tv, reddit.com')),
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
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(hintText: 'e.g., 3Blue1Brown, Physics Wallah')),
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

class _QuickLockPill extends StatelessWidget {
  final String label;
  final ReclaimPalette palette;
  final VoidCallback onTap;

  const _QuickLockPill({required this.label, required this.palette, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: palette.accentSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.accent.withValues(alpha: 0.45)),
        ),
        child: Text(label, style: TextStyle(color: palette.accent, fontSize: 12.5, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _PermChip extends StatelessWidget {
  final String label;
  final bool granted;
  final ReclaimPalette palette;
  final VoidCallback onTap;

  const _PermChip({required this.label, required this.granted, required this.palette, required this.onTap});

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
            Icon(granted ? Icons.check_circle_rounded : Icons.settings_rounded, size: 13, color: granted ? palette.accent : palette.secondary),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(color: granted ? palette.accent : palette.textPrimary, fontSize: 11.5, fontWeight: FontWeight.w600)),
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

  const _ToggleRow({required this.palette, required this.icon, required this.title, required this.subtitle, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: value ? palette.accentSoft : palette.surfaceAlt, borderRadius: BorderRadius.circular(10)),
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

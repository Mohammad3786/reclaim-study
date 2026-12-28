import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import '../services/native_bridge.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class StatsScreen extends StatefulWidget {
  final AppStore store;
  const StatsScreen({super.key, required this.store});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int _tab = 0; // 0 Analytics, 1 Squad & Badges
  int _selectedDay = 6; // Today

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final p = s.palette;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Insights', style: TextStyle(color: p.textPrimary, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
                Text('100% real study stats & friend sync codes', style: TextStyle(color: p.textMuted, fontSize: 12.5)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: p.border),
              ),
              child: Row(
                children: [
                  _segTab('Analytics', 0, p),
                  _segTab('Squad & Badges', 1, p),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _tab == 0 ? _buildAnalytics(p, s) : _buildSquadAndBadges(p, s),
          ),
        ],
      ),
    );
  }

  Widget _segTab(String label, int index, ReclaimPalette p) {
    final sel = _tab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: sel ? p.surfaceAlt : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: sel ? p.textPrimary : p.textMuted,
              fontSize: 12.5,
              fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnalytics(ReclaimPalette p, AppStore s) {
    final now = DateTime.now();
    const wk = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final days = List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));
    final mins = days.map(s.focusMinutesOnDate).toList();
    final labels = days.map((d) => wk[d.weekday - 1]).toList();
    final dist = s.subjectDistribution;
    final totalDist = dist.fold(0, (a, e) => a + e.value);
    final peakBuckets = s.peakHourBuckets;
    const peakLabels = ['5-8a', '8-11a', '11-2p', '2-5p', '5-8p', '8p+'];
    final maxBucket = peakBuckets.fold(1, max);
    final focusScore = s.focusScorePercent;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
      children: [
        // 4 Hero Metrics (all strictly real!)
        Row(
          children: [
            Expanded(
              child: _StatCard(
                palette: p,
                label: 'Today',
                value: formatMinutes(s.todayFocusMinutes),
                sub: 'Goal ${formatMinutes(s.settings.dailyGoalMinutes)}',
                accent: p.accent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                palette: p,
                label: 'This Week',
                value: formatMinutes(s.weeklyFocusMinutes),
                sub: 'Avg ${formatMinutes((s.weeklyFocusMinutes / 7).round())}/d',
                accent: const Color(0xFF38BDF8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                palette: p,
                label: focusScore != null ? 'Focus Score' : 'Daily Goal',
                value: focusScore != null ? '$focusScore%' : '${s.dailyGoalPercent}%',
                sub: focusScore != null ? 'Study vs real screen' : 'Grant Usage for score',
                accent: p.secondary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                palette: p,
                label: 'Best Streak',
                value: '${s.longestStreak} days',
                sub: 'Current ${s.currentStreak}d',
                accent: p.accent,
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),
        SectionHeader(
          title: '7-Day Focus Trend',
          palette: p,
          actionLabel: formatMinutes(mins[_selectedDay]),
          onAction: () {},
        ),
        const SizedBox(height: 10),
        SurfaceCard(
          palette: p,
          child: WeeklyBarChart(
            minutes: mins,
            labels: labels,
            goalMinutes: s.settings.dailyGoalMinutes,
            palette: p,
            selectedIndex: _selectedDay,
            onSelect: (i) => setState(() => _selectedDay = i),
          ),
        ),

        const SizedBox(height: 18),
        SectionHeader(title: '90-Day Consistency Heatmap', palette: p),
        const SizedBox(height: 10),
        SurfaceCard(
          palette: p,
          child: Column(
            children: [
              HeatmapGrid(getMinutes: s.focusMinutesOnDate, palette: p, weeks: 13),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('Less ', style: TextStyle(color: p.textMuted, fontSize: 10.5)),
                  for (final a in [0.0, 0.28, 0.52, 0.78, 1.0])
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: a == 0 ? p.surfaceAlt : p.accent.withValues(alpha: a),
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                  Text(' More', style: TextStyle(color: p.textMuted, fontSize: 10.5)),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),
        SectionHeader(title: 'Subject Breakdown', palette: p),
        const SizedBox(height: 10),
        SurfaceCard(
          palette: p,
          child: dist.isEmpty
              ? Text(
                  'Complete a focus session to see your real subject distribution here.',
                  style: TextStyle(color: p.textMuted, fontSize: 12.5),
                )
              : Row(
                  children: [
                    SizedBox(
                      width: 112,
                      height: 112,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size.square(112),
                            painter: SubjectDonutPainter(data: dist, emptyColor: p.surfaceAlt),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                formatMinutes(totalDist),
                                style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800, fontSize: 14, fontFeatures: TabularText.features),
                              ),
                              Text('Total', style: TextStyle(color: p.textMuted, fontSize: 10)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        children: dist.take(5).map((e) {
                          final pct = totalDist == 0 ? 0 : ((e.value / totalDist) * 100).round();
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Container(width: 8, height: 8, decoration: BoxDecoration(color: e.key.color, shape: BoxShape.circle)),
                                const SizedBox(width: 8),
                                Expanded(child: Text(e.key.name, style: TextStyle(color: p.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w600))),
                                Text('$pct%', style: TextStyle(color: p.textMuted, fontSize: 12, fontFeatures: TabularText.features)),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
        ),

        const SizedBox(height: 18),
        SectionHeader(title: 'Peak Focus Hours', palette: p),
        const SizedBox(height: 10),
        SurfaceCard(
          palette: p,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(6, (i) {
              final hasData = peakBuckets.any((v) => v > 0);
              final ratio = hasData ? (peakBuckets[i] / maxBucket).clamp(0.08, 1.0) : 0.08;
              return Expanded(
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      height: 82 * ratio,
                      decoration: BoxDecoration(
                        color: hasData && peakBuckets[i] == maxBucket ? p.secondary : p.surfaceAlt,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(peakLabels[i], style: TextStyle(color: p.textMuted, fontSize: 10.5)),
                  ],
                ),
              );
            }),
          ),
        ),

        const SizedBox(height: 18),
        SectionHeader(title: 'Recent Sessions', palette: p),
        const SizedBox(height: 10),
        if (s.sessions.isEmpty)
          SurfaceCard(
            palette: p,
            child: Text(
              'No focus sessions recorded yet. Start your first session from the Focus tab!',
              style: TextStyle(color: p.textMuted, fontSize: 12.5),
            ),
          )
        else
          ...s.sessions.reversed.take(10).map((sess) {
            final sub = s.subjectById(sess.subjectId);
            return SurfaceCard(
              palette: p,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  Container(width: 9, height: 9, decoration: BoxDecoration(color: sub.color, shape: BoxShape.circle)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(sub.name, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600, fontSize: 13.5)),
                        Text(
                          '${sess.completedAt.day}/${sess.completedAt.month} • ${sess.mode}${sess.strictMode ? ' • Strict' : ''}',
                          style: TextStyle(color: p.textMuted, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    formatMinutes(sess.durationMinutes),
                    style: TextStyle(color: p.accent, fontWeight: FontWeight.w700, fontSize: 13.5, fontFeatures: TabularText.features),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildSquadAndBadges(ReclaimPalette p, AppStore s) {
    final squad = s.rankedSquad;
    final badges = s.achievements;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
      children: [
        // Real offline-sync friend leaderboard (ZERO fake bots!)
        SurfaceCard(
          palette: p,
          borderColor: p.accent.withValues(alpha: 0.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Real Study Squad', style: TextStyle(color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(
                'Zero bots or fake peers. Share your offline Sync Code with friends and paste theirs to compare real study minutes & streaks.',
                style: TextStyle(color: p.textMuted, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: p.accent,
                        side: BorderSide(color: p.accent.withValues(alpha: 0.45)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        final code = s.generateMySyncCode();
                        Clipboard.setData(ClipboardData(text: code));
                        NativeBridge.shareText(
                          'My Reclaim study progress code (paste in Stats → Squad):\n$code',
                          title: 'Share Reclaim Sync Code',
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Sync code copied & ready to share')),
                        );
                      },
                      icon: const Icon(Icons.share_rounded, size: 16),
                      label: const Text('Share Code', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.isDark ? const Color(0xFF07110E) : Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => _showAddFriendCodeDialog(context),
                      icon: const Icon(Icons.person_add_rounded, size: 16),
                      label: const Text('Add Friend', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ...List.generate(squad.length, (i) {
                final m = squad[i];
                final isYou = m.id == s.mySquadCard.id;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: isYou ? p.accentSoft : p.surfaceAlt.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(14),
                    border: isYou ? Border.all(color: p.accent.withValues(alpha: 0.45)) : null,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 24,
                        child: Text(
                          '#${i + 1}',
                          style: TextStyle(
                            color: i == 0 ? p.secondary : p.textMuted,
                            fontWeight: FontWeight.w800,
                            fontFeatures: TabularText.features,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          isYou ? '${m.name} (You)' : m.name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: isYou ? FontWeight.w700 : FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      Text('${m.streak}d 🔥', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                      const SizedBox(width: 8),
                      Text(
                        formatMinutes(m.todayMinutes),
                        style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontFeatures: TabularText.features),
                      ),
                      if (!isYou) ...[
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => s.removeSquadMember(m.id),
                          child: Icon(Icons.close_rounded, color: p.textMuted, size: 16),
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ],
          ),
        ),

        const SizedBox(height: 20),
        SectionHeader(
          title: 'Achievements (${badges.where((b) => b.unlocked).length}/${badges.length})',
          palette: p,
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.25,
          ),
          itemCount: badges.length,
          itemBuilder: (_, i) {
            final b = badges[i];
            return SurfaceCard(
              palette: p,
              padding: const EdgeInsets.all(13),
              borderColor: b.unlocked ? p.accent.withValues(alpha: 0.45) : p.border,
              color: b.unlocked ? p.accentSoft.withValues(alpha: 0.65) : p.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(b.icon, color: b.unlocked ? p.accent : p.textMuted, size: 22),
                      const Spacer(),
                      if (b.unlocked) Icon(Icons.check_circle_rounded, color: p.accent, size: 16),
                    ],
                  ),
                  const Spacer(),
                  Text(b.title, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 13.5)),
                  const SizedBox(height: 2),
                  Text(b.desc, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textMuted, fontSize: 10.5)),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: b.progress,
                      minHeight: 4,
                      backgroundColor: p.surfaceAlt,
                      color: b.unlocked ? p.accent : p.secondary,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  void _showAddFriendCodeDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Friend Sync Code'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Paste RCLM:... code from your friend'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final ok = widget.store.importFriendSyncCode(ctrl.text);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(ok ? 'Friend progress added!' : 'Invalid Reclaim sync code')),
              );
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final ReclaimPalette palette;
  final String label;
  final String value;
  final String sub;
  final Color accent;

  const _StatCard({
    required this.palette,
    required this.label,
    required this.value,
    required this.sub,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      palette: palette,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: palette.textMuted, fontSize: 11.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              fontFeatures: TabularText.features,
            ),
          ),
          const SizedBox(height: 3),
          Text(sub, style: TextStyle(color: accent, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

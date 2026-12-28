import 'dart:math';
import 'package:flutter/material.dart';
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
  int _tab = 0; // 0 Analytics, 1 Rooms & Badges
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
                Text('Track consistency, peak hours & study squads', style: TextStyle(color: p.textMuted, fontSize: 12.5)),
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
                  _segTab('Study Rooms & Badges', 1, p),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _tab == 0 ? _buildAnalytics(p, s) : _buildRoomsAndBadges(p, s),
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
      children: [
        // 4 Hero Metrics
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
                label: 'Focus Score',
                value: '${s.focusScorePercent}%',
                sub: 'Study vs screen',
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
          child: Row(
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
              final ratio = (peakBuckets[i] / maxBucket).clamp(0.08, 1.0);
              return Expanded(
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      height: 82 * ratio,
                      decoration: BoxDecoration(
                        color: peakBuckets[i] == maxBucket ? p.secondary : p.surfaceAlt,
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
        ...s.sessions.reversed.take(8).map((sess) {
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

  Widget _buildRoomsAndBadges(ReclaimPalette p, AppStore s) {
    final rooms = s.studyRooms;
    final activeRoom = rooms.firstWhere((r) => r.id == s.settings.activeRoomId, orElse: () => rooms.first);
    final badges = s.achievements;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
      children: [
        // Room selector chips
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: rooms.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final r = rooms[i];
              final sel = r.id == activeRoom.id;
              return GestureDetector(
                onTap: () => s.selectRoom(r.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: sel ? Color(r.colorValue).withValues(alpha: 0.16) : p.surface,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: sel ? Color(r.colorValue) : p.border),
                  ),
                  child: Text(
                    r.name,
                    style: TextStyle(
                      color: sel ? Color(r.colorValue) : p.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 14),
        SurfaceCard(
          palette: p,
          borderColor: Color(activeRoom.colorValue).withValues(alpha: 0.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(activeRoom.name, style: TextStyle(color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w800)),
                        Text(activeRoom.description, style: TextStyle(color: p.textMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Share squad invite',
                    onPressed: () => NativeBridge.shareText(
                      'Join my Reclaim study squad "${activeRoom.name}" (Code: ${activeRoom.code})! Zero ads, 100% free focus timer.',
                      title: 'Invite Study Buddies',
                    ),
                    icon: Icon(Icons.share_rounded, color: p.accent, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(99)),
                child: Text(
                  'Squad code: ${activeRoom.code} • Offline demo peers',
                  style: TextStyle(color: p.textMuted, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 14),
              ...List.generate(activeRoom.peers.length, (i) {
                final m = activeRoom.peers[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: m.isYou ? p.accentSoft : p.surfaceAlt.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(14),
                    border: m.isYou ? Border.all(color: p.accent.withValues(alpha: 0.45)) : null,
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
                      const SizedBox(width: 6),
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                m.name,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontWeight: m.isYou ? FontWeight.w700 : FontWeight.w600,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            if (m.studyingNow) ...[
                              const SizedBox(width: 6),
                              Container(width: 7, height: 7, decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle)),
                            ],
                          ],
                        ),
                      ),
                      Text(
                        '${m.streak}d 🔥',
                        style: TextStyle(color: p.textMuted, fontSize: 11.5),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        formatMinutes(m.todayMinutes),
                        style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontFeatures: TabularText.features),
                      ),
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
                      if (b.unlocked)
                        Icon(Icons.check_circle_rounded, color: p.accent, size: 16),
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

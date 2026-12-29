import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';

// ---- 1. Weekly Class Timetable (auto-blocks distractions during lectures!) ----
class TimetableView extends StatefulWidget {
  final AppStore store;
  const TimetableView({super.key, required this.store});

  @override
  State<TimetableView> createState() => _TimetableViewState();
}

class _TimetableViewState extends State<TimetableView> {
  int _day = DateTime.now().weekday;

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final p = s.palette;
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final periods = s.classPeriods.where((c) => c.weekday == _day).toList();
    final live = s.liveClassNow;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
      children: [
        if (live != null)
          SurfaceCard(
            palette: p,
            margin: const EdgeInsets.only(bottom: 12),
            color: p.accentSoft,
            borderColor: p.accent.withValues(alpha: 0.45),
            child: Row(
              children: [
                Icon(Icons.class_rounded, color: p.accent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ongoing Now: ${live.subject}', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 13.5)),
                      Text(
                        '${live.timeRangeLabel}${live.room.isNotEmpty ? ' • ${live.room}' : ''}${live.autoBlock ? ' • Shield ON' : ''}',
                        style: TextStyle(color: p.accent, fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 7,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final d = i + 1;
              final sel = _day == d;
              return GestureDetector(
                onTap: () => setState(() => _day = d),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: sel ? p.accentSoft : p.surface,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: sel ? p.accent : p.border),
                  ),
                  child: Text(days[i], style: TextStyle(color: sel ? p.accent : p.textSecondary, fontWeight: FontWeight.w700, fontSize: 12)),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        if (periods.isEmpty)
          SurfaceCard(
            palette: p,
            child: Column(
              children: [
                Icon(Icons.calendar_today_rounded, color: p.textMuted, size: 28),
                const SizedBox(height: 8),
                Text('No classes on ${days[_day - 1]}', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 4),
                Text('Tap + above to add lectures. Enable "Auto-block" to silence distracting apps during class.', textAlign: TextAlign.center, style: TextStyle(color: p.textMuted, fontSize: 12)),
              ],
            ),
          )
        else
          ...periods.map((c) => SurfaceCard(
                palette: p,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(width: 5, height: 42, decoration: BoxDecoration(color: c.color, borderRadius: BorderRadius.circular(99))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.subject, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 14.5)),
                          const SizedBox(height: 3),
                          Text(
                            '${c.timeRangeLabel}${c.room.isNotEmpty ? ' • ${c.room}' : ''}${c.autoBlock ? ' • Auto-Shield' : ''}',
                            style: TextStyle(color: p.textMuted, fontSize: 11.5, fontFeatures: TabularText.features),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline_rounded, color: p.textMuted, size: 19),
                      onPressed: () => s.deleteClassPeriod(c.id),
                    ),
                  ],
                ),
              )),
      ],
    );
  }
}

void showAddClassDialog(BuildContext context, AppStore s) {
  final p = s.palette;
  final subCtrl = TextEditingController();
  final roomCtrl = TextEditingController();
  int day = DateTime.now().weekday;
  TimeOfDay start = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay end = const TimeOfDay(hour: 10, minute: 0);
  bool autoBlock = true;
  const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: const Text('Add Class / Lecture'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: subCtrl, autofocus: true, decoration: const InputDecoration(hintText: 'Subject (e.g., Data Structures)')),
              const SizedBox(height: 8),
              TextField(controller: roomCtrl, decoration: const InputDecoration(hintText: 'Room / Teacher (optional)')),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (i) {
                  final d = i + 1;
                  final sel = day == d;
                  return GestureDetector(
                    onTap: () => setD(() => day = d),
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: sel ? p.accent : p.surfaceAlt, borderRadius: BorderRadius.circular(8)),
                      child: Text(days[i], style: TextStyle(color: sel ? (p.isDark ? const Color(0xFF07110E) : Colors.white) : p.textMuted, fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  );
                }),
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
                      child: Text(start.format(ctx)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showTimePicker(context: ctx, initialTime: end);
                        if (picked != null) setD(() => end = picked);
                      },
                      child: Text(end.format(ctx)),
                    ),
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Auto-block apps during class', style: TextStyle(fontSize: 13)),
                value: autoBlock,
                onChanged: (v) => setD(() => autoBlock = v),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (subCtrl.text.trim().isNotEmpty) {
                s.addClassPeriod(ClassPeriod(
                  id: 'cp_${DateTime.now().millisecondsSinceEpoch}',
                  subject: subCtrl.text.trim(),
                  room: roomCtrl.text.trim(),
                  weekday: day,
                  startMinutes: start.hour * 60 + start.minute,
                  endMinutes: end.hour * 60 + end.minute,
                  autoBlock: autoBlock,
                ));
              }
              Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    ),
  );
}

// ---- 2. Attendance Tracker (75% Rule Calculator) ----
class AttendanceView extends StatelessWidget {
  final AppStore store;
  const AttendanceView({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final s = store;
    final p = s.palette;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
      children: [
        if (s.attendanceSubjects.isEmpty)
          SurfaceCard(
            palette: p,
            child: Column(
              children: [
                Icon(Icons.fact_check_rounded, color: p.textMuted, size: 28),
                const SizedBox(height: 8),
                Text('Attendance & 75% Calculator', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 4),
                Text('Tap + above to track each subject and see exactly how many classes you can miss or must attend.', textAlign: TextAlign.center, style: TextStyle(color: p.textMuted, fontSize: 12)),
              ],
            ),
          )
        else
          ...s.attendanceSubjects.map((a) {
            final pct = a.percent;
            final ok = pct >= a.targetPercent;
            final accent = ok ? p.accent : p.danger;
            final tip = a.total == 0
                ? 'Tap Present or Absent to start tracking'
                : ok
                    ? 'Safe: you can skip ${a.safeBunks} more class(es)'
                    : 'Short: attend next ${a.classesNeeded} class(es) in a row';

            return SurfaceCard(
              palette: p,
              margin: const EdgeInsets.only(bottom: 12),
              borderColor: ok ? p.border : p.danger.withValues(alpha: 0.45),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.name, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 15)),
                            Text('${a.attended} / ${a.total} attended • Target ${a.targetPercent}%', style: TextStyle(color: p.textMuted, fontSize: 11.5, fontFeatures: TabularText.features)),
                          ],
                        ),
                      ),
                      Text(
                        '${pct.toStringAsFixed(1)}%',
                        style: TextStyle(color: accent, fontSize: 20, fontWeight: FontWeight.w800, fontFeatures: TabularText.features),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.delete_outline_rounded, color: p.textMuted, size: 18),
                        onPressed: () => s.deleteAttendanceSubject(a.id),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: (pct / 100).clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: p.surfaceAlt,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(tip, style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(foregroundColor: p.accent, side: BorderSide(color: p.accent.withValues(alpha: 0.45))),
                          onPressed: () => s.markAttendance(a.id, present: true),
                          icon: const Icon(Icons.check_rounded, size: 16),
                          label: const Text('Present'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(foregroundColor: p.danger, side: BorderSide(color: p.danger.withValues(alpha: 0.45))),
                          onPressed: () => s.markAttendance(a.id, present: false),
                          icon: const Icon(Icons.close_rounded, size: 16),
                          label: const Text('Absent'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

void showAddAttendanceDialog(BuildContext context, AppStore s) {
  final nameCtrl = TextEditingController();
  final attCtrl = TextEditingController(text: '0');
  final totCtrl = TextEditingController(text: '0');
  int target = 75;
  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: const Text('Add Attendance Subject'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, autofocus: true, decoration: const InputDecoration(hintText: 'Subject name (e.g., Operating Systems)')),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: TextField(controller: attCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Attended'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: totCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total'))),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('Target %:'),
                Expanded(
                  child: Slider(value: target.toDouble(), min: 60, max: 90, divisions: 6, onChanged: (v) => setD(() => target = v.round())),
                ),
                Text('$target%', style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) {
                final att = int.tryParse(attCtrl.text.trim()) ?? 0;
                final tot = int.tryParse(totCtrl.text.trim()) ?? 0;
                s.addAttendanceSubject(nameCtrl.text, attended: att, total: tot < att ? att : tot, targetPercent: target);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    ),
  );
}

// ---- 3. Real SGPA / CGPA Calculator (10-pt India & 4-pt toggle) ----
class CgpaView extends StatelessWidget {
  final AppStore store;
  const CgpaView({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final s = store;
    final p = s.palette;
    final cgpa = s.calculateCgpa();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
      children: [
        SurfaceCard(
          palette: p,
          borderColor: p.accent.withValues(alpha: 0.45),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Cumulative ${s.gpaScale == 10 ? 'CGPA' : 'GPA'}', style: TextStyle(color: p.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(
                      '${cgpa.toStringAsFixed(2)} / ${s.gpaScale}.0',
                      style: TextStyle(color: p.textPrimary, fontSize: 28, fontWeight: FontWeight.w800, fontFeatures: TabularText.features),
                    ),
                    Text('${s.totalCreditsEarned.toStringAsFixed(1)} credits across ${s.courseGrades.length} course(s)', style: TextStyle(color: p.accent, fontSize: 11.5, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              Column(
                children: [
                  ChoiceChip(label: const Text('10 pt'), selected: s.gpaScale == 10, onSelected: (_) => s.setGpaScale(10)),
                  ChoiceChip(label: const Text('4 pt'), selected: s.gpaScale == 4, onSelected: (_) => s.setGpaScale(4)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (s.courseGrades.isEmpty)
          SurfaceCard(
            palette: p,
            child: Text('Tap + above to add courses, credits & grades to compute live SGPA and CGPA.', style: TextStyle(color: p.textMuted, fontSize: 12.5)),
          )
        else
          ...s.semestersList.map((sem) {
            final sgpa = s.calculateCgpa(semester: sem);
            final courses = s.courseGrades.where((c) => c.semester == sem).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(title: '$sem • SGPA ${sgpa.toStringAsFixed(2)}', palette: p),
                const SizedBox(height: 8),
                ...courses.map((c) => SurfaceCard(
                      palette: p,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.courseName, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600, fontSize: 13.5)),
                                Text('${c.credits} credits', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                              ],
                            ),
                          ),
                          Text('${c.gradePoint}', style: TextStyle(color: p.accent, fontWeight: FontWeight.w800, fontSize: 15, fontFeatures: TabularText.features)),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(Icons.delete_outline_rounded, color: p.textMuted, size: 18),
                            onPressed: () => s.deleteCourseGrade(c.id),
                          ),
                        ],
                      ),
                    )),
                const SizedBox(height: 8),
              ],
            );
          }),
      ],
    );
  }
}

void showAddCourseDialog(BuildContext context, AppStore s) {
  final nameCtrl = TextEditingController();
  final semCtrl = TextEditingController(text: s.semestersList.isNotEmpty ? s.semestersList.last : 'Sem 1');
  final credCtrl = TextEditingController(text: '4');
  final gpCtrl = TextEditingController(text: s.gpaScale == 10 ? '9' : '3.7');
  final presets = s.gpaScale == 10 ? [10.0, 9.0, 8.0, 7.0, 6.0, 5.0, 4.0, 0.0] : [4.0, 3.7, 3.3, 3.0, 2.7, 2.0, 0.0];

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: const Text('Add Course Grade'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, autofocus: true, decoration: const InputDecoration(hintText: 'Course name (e.g., Linear Algebra)')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: TextField(controller: semCtrl, decoration: const InputDecoration(labelText: 'Semester'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: credCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Credits'))),
                ],
              ),
              const SizedBox(height: 8),
              TextField(controller: gpCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'Grade Points (0–${s.gpaScale})')),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: presets.map((pt) => ActionChip(
                      label: Text(pt % 1 == 0 ? pt.toInt().toString() : pt.toString()),
                      onPressed: () => setD(() => gpCtrl.text = pt.toString()),
                    )).toList(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final credits = double.tryParse(credCtrl.text.trim()) ?? 0;
              final gp = (double.tryParse(gpCtrl.text.trim()) ?? 0).clamp(0.0, s.gpaScale.toDouble());
              if (nameCtrl.text.trim().isNotEmpty && credits > 0) {
                s.addCourseGrade(CourseGrade(
                  id: 'cg_${DateTime.now().millisecondsSinceEpoch}',
                  courseName: nameCtrl.text.trim(),
                  semester: semCtrl.text.trim().isEmpty ? 'Sem 1' : semCtrl.text.trim(),
                  credits: credits,
                  gradePoint: gp,
                ));
              }
              Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    ),
  );
}

// ---- 4. Guided Breathing Exercise (Box 4-4-4-4 & Calm 4-7-8) ----
class BreatheView extends StatefulWidget {
  final ReclaimPalette palette;
  const BreatheView({super.key, required this.palette});

  @override
  State<BreatheView> createState() => _BreatheViewState();
}

class _BreatheViewState extends State<BreatheView> {
  bool _running = false;
  bool _is478 = true;
  int _phaseIdx = 0; // 0 Inhale, 1 Hold, 2 Exhale, 3 Rest
  int _secs = 4;
  Timer? _timer;

  List<(String, int)> get _phases => _is478
      ? const [('Inhale slowly', 4), ('Hold', 7), ('Exhale fully', 8)]
      : const [('Inhale', 4), ('Hold', 4), ('Exhale', 4), ('Hold', 4)];

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() {
      _running = true;
      _phaseIdx = 0;
      _secs = _phases[0].$2;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _secs--;
        if (_secs <= 0) {
          _phaseIdx = (_phaseIdx + 1) % _phases.length;
          _secs = _phases[_phaseIdx].$2;
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final current = _phases[_phaseIdx];
    final targetSize = !_running ? 140.0 : (_phaseIdx == 0 ? 190.0 : (_phaseIdx == 1 ? 190.0 : 120.0));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
      children: [
        SurfaceCard(
          palette: p,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('4-7-8 Calm'),
                    selected: _is478,
                    onSelected: (_) {
                      _timer?.cancel();
                      setState(() {
                        _running = false;
                        _is478 = true;
                        _phaseIdx = 0;
                        _secs = 4;
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Box 4-4-4-4'),
                    selected: !_is478,
                    onSelected: (_) {
                      _timer?.cancel();
                      setState(() {
                        _running = false;
                        _is478 = false;
                        _phaseIdx = 0;
                        _secs = 4;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 200,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeInOut,
                    width: targetSize,
                    height: targetSize,
                    decoration: BoxDecoration(
                      color: p.accentSoft,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.accent, width: 2.5),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _running ? '$_secs' : 'Ready',
                          style: TextStyle(color: p.textPrimary, fontSize: _running ? 36 : 22, fontWeight: FontWeight.w800, fontFeatures: TabularText.features),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _running ? current.$1 : 'Reset your focus',
                          style: TextStyle(color: p.accent, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _running ? p.surfaceAlt : p.accent,
                    foregroundColor: _running ? p.textPrimary : (p.isDark ? const Color(0xFF07110E) : Colors.white),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _toggle,
                  child: Text(_running ? 'Stop Breathing' : 'Start Breathing Exercise', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

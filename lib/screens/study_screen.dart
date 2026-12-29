import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/student_tools_views.dart';

class StudyScreen extends StatefulWidget {
  final AppStore store;
  final VoidCallback onJumpToFocus;

  const StudyScreen({
    super.key,
    required this.store,
    required this.onJumpToFocus,
  });

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  int _tab = 0; // 0 Tasks, 1 Cards, 2 Timetable, 3 Attendance, 4 CGPA, 5 Notes, 6 Habits, 7 Breathe
  String _noteSearch = '';
  int _taskFilter = 0; // 0 All, 1 Pending, 2 Done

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
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Study Hub', style: TextStyle(color: p.textPrimary, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
                      Text('Tasks, cards, timetable, attendance, CGPA & more', style: TextStyle(color: p.textMuted, fontSize: 12.5)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (_tab != 7)
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.isDark ? const Color(0xFF07110E) : Colors.white,
                    ),
                    onPressed: () {
                      if (_tab == 0) _showAddTaskSheet(context);
                      if (_tab == 1) _showAddDeckDialog(context);
                      if (_tab == 2) showAddClassDialog(context, s);
                      if (_tab == 3) showAddAttendanceDialog(context, s);
                      if (_tab == 4) showAddCourseDialog(context, s);
                      if (_tab == 5) _showNoteEditor(context, null);
                      if (_tab == 6) _showAddHabitDialog(context);
                    },
                    icon: const Icon(Icons.add_rounded),
                  ),
              ],
            ),
          ),

          // Scrollable segmented strip so all 8 student tools fit cleanly even on 360dp phones
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _segItem('Tasks', 0, p),
                _segItem('Cards (${s.totalDueFlashcards})', 1, p),
                _segItem('Timetable', 2, p),
                _segItem('Attendance', 3, p),
                _segItem('CGPA', 4, p),
                _segItem('Notes', 5, p),
                _segItem('Habits', 6, p),
                _segItem('Breathe', 7, p),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Expanded(
            child: switch (_tab) {
              0 => _buildTasksTab(p, s),
              1 => _buildFlashcardsTab(p, s),
              2 => TimetableView(store: s),
              3 => AttendanceView(store: s),
              4 => CgpaView(store: s),
              5 => _buildNotesTab(p, s),
              6 => _buildHabitsTab(p, s),
              _ => BreatheView(palette: p),
            },
          ),
        ],
      ),
    );
  }

  Widget _segItem(String label, int index, ReclaimPalette p) {
    final sel = _tab == index;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _tab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: sel ? p.accentSoft : p.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: sel ? p.accent : p.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              color: sel ? p.accent : p.textSecondary,
              fontSize: 12,
              fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  // ---- TAB 0: Tasks & Exam Countdowns ----
  Widget _buildTasksTab(ReclaimPalette p, AppStore s) {
    final filtered = s.tasks.where((t) {
      if (_taskFilter == 1) return !t.done;
      if (_taskFilter == 2) return t.done;
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
      children: [
        SectionHeader(
          title: 'Exam Countdowns',
          actionLabel: '+ Add Exam',
          palette: p,
          onAction: () => _showAddExamDialog(context),
        ),
        const SizedBox(height: 10),
        if (s.exams.isEmpty)
          SurfaceCard(
            palette: p,
            child: Text('Track upcoming exams with live days-left countdowns.', style: TextStyle(color: p.textMuted)),
          )
        else
          SizedBox(
            height: 126,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: s.exams.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final ex = s.exams[i];
                final days = ex.daysRemaining;
                return SizedBox(
                  width: 224,
                  child: SurfaceCard(
                    palette: p,
                    padding: const EdgeInsets.all(14),
                    onTap: () => _showEditExamProgress(context, ex),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                ex.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 13.5),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => s.deleteExam(ex.id),
                              child: Icon(Icons.close_rounded, color: p.textMuted, size: 16),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              days >= 0 ? '$days' : '0',
                              style: TextStyle(color: ex.color, fontSize: 28, fontWeight: FontWeight.w800, fontFeatures: TabularText.features),
                            ),
                            const SizedBox(width: 6),
                            Text('days left', style: TextStyle(color: p.textMuted, fontSize: 12)),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: ex.progress,
                                  minHeight: 5,
                                  backgroundColor: p.surfaceAlt,
                                  color: ex.color,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text('${(ex.progress * 100).round()}%', style: TextStyle(color: p.textSecondary, fontSize: 11, fontFeatures: TabularText.features)),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                'Study Tasks',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.textPrimary, fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            for (final entry in [(0, 'All'), (1, 'Open'), (2, 'Done')])
              Padding(
                padding: const EdgeInsets.only(left: 5),
                child: GestureDetector(
                  onTap: () => setState(() => _taskFilter = entry.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: _taskFilter == entry.$1 ? p.accentSoft : p.surface,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: _taskFilter == entry.$1 ? p.accent : p.border),
                    ),
                    child: Text(
                      entry.$2,
                      style: TextStyle(
                        color: _taskFilter == entry.$1 ? p.accent : p.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          SurfaceCard(
            palette: p,
            child: Text('No tasks here. Tap + to plan your next study sprint!', style: TextStyle(color: p.textMuted)),
          )
        else
          ...filtered.map((task) {
            final sub = s.subjectById(task.subjectId);
            final priColor = task.priority == 2 ? p.danger : (task.priority == 1 ? p.secondary : p.textMuted);
            return SurfaceCard(
              palette: p,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => s.toggleTaskDone(task.id),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: task.done ? p.accent : Colors.transparent,
                        shape: BoxShape.circle,
                        border: Border.all(color: task.done ? p.accent : p.textMuted, width: 1.8),
                      ),
                      child: task.done
                          ? Icon(Icons.check_rounded, size: 15, color: p.isDark ? const Color(0xFF07110E) : Colors.white)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: TextStyle(
                            color: task.done ? p.textMuted : p.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            decoration: task.done ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(width: 7, height: 7, decoration: BoxDecoration(color: sub.color, shape: BoxShape.circle)),
                                const SizedBox(width: 5),
                                Text(sub.name, style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                              ],
                            ),
                            Text(
                              '${task.completedPomodoros}/${task.estimatedPomodoros} rounds',
                              style: TextStyle(color: p.textMuted, fontSize: 11.5, fontFeatures: TabularText.features),
                            ),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(color: priColor, shape: BoxShape.circle),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!task.done)
                    IconButton(
                      tooltip: 'Focus on this task',
                      icon: Icon(Icons.play_circle_outline_rounded, color: p.accent, size: 22),
                      onPressed: () {
                        s.linkTask(task);
                        widget.onJumpToFocus();
                      },
                    ),
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: p.textMuted, size: 18),
                    onPressed: () => s.deleteTask(task.id),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ---- TAB 1: SM-2 Flashcards ----
  Widget _buildFlashcardsTab(ReclaimPalette p, AppStore s) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
      children: [
        SurfaceCard(
          palette: p,
          color: p.accentSoft,
          borderColor: p.accent.withValues(alpha: 0.35),
          child: Row(
            children: [
              Icon(Icons.psychology_rounded, color: p.accent, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SM-2 Spaced Repetition', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 14.5)),
                    Text(
                      '${s.totalDueFlashcards} cards due today • Algorithm schedules optimal review intervals.',
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (s.decks.isEmpty)
          SurfaceCard(
            palette: p,
            child: Column(
              children: [
                Icon(Icons.style_rounded, color: p.textMuted, size: 28),
                const SizedBox(height: 8),
                Text('No flashcard decks yet', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 4),
                Text('Tap + above to create your first SM-2 spaced repetition deck.', textAlign: TextAlign.center, style: TextStyle(color: p.textMuted, fontSize: 12)),
              ],
            ),
          )
        else
          ...s.decks.map((deck) {
            final sub = s.subjectById(deck.subjectId);
            return SurfaceCard(
              palette: p,
              margin: const EdgeInsets.only(bottom: 12),
              onTap: () => _openDeckStudyPlayer(context, deck),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: sub.color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(deck.title, style: TextStyle(color: p.textPrimary, fontSize: 15.5, fontWeight: FontWeight.w700)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: deck.dueCount > 0 ? p.secondarySoft : p.accentSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          deck.dueCount > 0 ? '${deck.dueCount} due' : 'Caught up',
                          style: TextStyle(
                            color: deck.dueCount > 0 ? p.secondary : p.accent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text('${deck.cards.length} cards • ${deck.masteredCount} mastered', style: TextStyle(color: p.textMuted, fontSize: 12)),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => _showAddCardDialog(context, deck.id),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('Card'),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline_rounded, color: p.textMuted, size: 18),
                        onPressed: () => s.deleteDeck(deck.id),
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

  // ---- TAB 2: Notes & Formula Sheet ----
  Widget _buildNotesTab(ReclaimPalette p, AppStore s) {
    final sorted = [...s.notes]..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
    final filtered = sorted.where((n) {
      if (_noteSearch.trim().isEmpty) return true;
      final q = _noteSearch.toLowerCase();
      return n.title.toLowerCase().contains(q) || n.content.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
      children: [
        TextField(
          onChanged: (v) => setState(() => _noteSearch = v),
          decoration: InputDecoration(
            hintText: 'Search formulas & notes...',
            prefixIcon: Icon(Icons.search_rounded, color: p.textMuted, size: 20),
            filled: true,
            fillColor: p.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
          ),
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          SurfaceCard(
            palette: p,
            child: Column(
              children: [
                Icon(Icons.note_alt_outlined, color: p.textMuted, size: 28),
                const SizedBox(height: 8),
                Text('No notes yet', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 4),
                Text('Tap + above to save formulas, summaries, or quick revision sheets.', textAlign: TextAlign.center, style: TextStyle(color: p.textMuted, fontSize: 12)),
              ],
            ),
          )
        else
          ...filtered.map((note) {
            final sub = s.subjectById(note.subjectId);
            return SurfaceCard(
              palette: p,
              margin: const EdgeInsets.only(bottom: 12),
              onTap: () => _showNoteEditor(context, note),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(color: sub.color, shape: BoxShape.circle)),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(note.title, style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                      GestureDetector(
                        onTap: () => s.togglePinNote(note.id),
                        child: Icon(
                          note.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                          size: 18,
                          color: note.pinned ? p.secondary : p.textMuted,
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: '${note.title}\n\n${note.content}'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Note copied to clipboard')),
                          );
                        },
                        child: Icon(Icons.copy_rounded, size: 17, color: p.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    note.content,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.textSecondary, fontSize: 12.5, height: 1.45),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ---- TAB 3: Daily Habits Matrix ----
  Widget _buildHabitsTab(ReclaimPalette p, AppStore s) {
    final now = DateTime.now();
    final last7 = List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));
    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    if (s.habits.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
        children: [
          SurfaceCard(
            palette: p,
            child: Column(
              children: [
                Icon(Icons.track_changes_rounded, color: p.textMuted, size: 28),
                const SizedBox(height: 8),
                Text('No habits tracked yet', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 4),
                Text('Tap + above to track daily study routines & build streaks.', textAlign: TextAlign.center, style: TextStyle(color: p.textMuted, fontSize: 12)),
              ],
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
      children: s.habits.map((h) {
        return SurfaceCard(
          palette: p,
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(h.title, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 14)),
                        Text('${h.targetLabel} • ${h.currentStreak}d streak', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: p.textMuted, size: 18),
                    onPressed: () => s.deleteHabit(h.id),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: last7.map((dt) {
                  final done = h.isCompletedOn(dt);
                  final isToday = dateKey(dt) == dateKey(now);
                  return GestureDetector(
                    onTap: () => s.toggleHabitDate(h.id, dt),
                    child: Column(
                      children: [
                        Text(
                          dayLabels[dt.weekday - 1],
                          style: TextStyle(
                            color: isToday ? p.accent : p.textMuted,
                            fontSize: 10.5,
                            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 5),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: done ? p.accent : p.surfaceAlt,
                            borderRadius: BorderRadius.circular(10),
                            border: isToday && !done ? Border.all(color: p.accent, width: 1.4) : null,
                          ),
                          child: done
                              ? Icon(Icons.check_rounded, size: 18, color: p.isDark ? const Color(0xFF07110E) : Colors.white)
                              : null,
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ---- Modals & Players ----

  void _openDeckStudyPlayer(BuildContext context, FlashcardDeck deck) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _FlashcardStudyPlayer(store: widget.store, deckId: deck.id),
      ),
    );
  }

  void _showAddTaskSheet(BuildContext context) {
    final s = widget.store;
    final p = s.palette;
    final ctrl = TextEditingController();
    String subjectId = s.selectedSubject.id;
    int priority = 1;
    int est = 2;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('New Study Task', style: TextStyle(color: p.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'e.g., Complete Chapter 4 exercises',
                  filled: true,
                  fillColor: p.surfaceAlt,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: s.subjects.map((sub) => ChoiceChip(
                      label: Text(sub.name),
                      selected: subjectId == sub.id,
                      onSelected: (_) => setD(() => subjectId = sub.id),
                    )).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('Rounds: $est', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600)),
                  Expanded(
                    child: Slider(
                      value: est.toDouble(),
                      min: 1,
                      max: 8,
                      divisions: 7,
                      onChanged: (v) => setD(() => est = v.round()),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  for (final entry in [(0, 'Low'), (1, 'Medium'), (2, 'High')])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(entry.$2),
                        selected: priority == entry.$1,
                        onSelected: (_) => setD(() => priority = entry.$1),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.isDark ? const Color(0xFF07110E) : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    if (ctrl.text.trim().isNotEmpty) {
                      s.addTask(StudyTask(
                        id: 't_${DateTime.now().millisecondsSinceEpoch}',
                        title: ctrl.text.trim(),
                        subjectId: subjectId,
                        priority: priority,
                        estimatedPomodoros: est,
                        dueDate: DateTime.now(),
                      ));
                    }
                    Navigator.pop(ctx);
                  },
                  child: const Text('Add Task', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddExamDialog(BuildContext context) {
    final s = widget.store;
    final ctrl = TextEditingController();
    DateTime picked = DateTime.now().add(const Duration(days: 30));
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Add Exam Countdown'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(hintText: 'e.g., NEET 2027, Finals')),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: picked,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 1095)),
                  );
                  if (d != null) setD(() => picked = d);
                },
                icon: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text('${picked.day}/${picked.month}/${picked.year}'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (ctrl.text.trim().isNotEmpty) {
                  s.addExam(ExamCountdown(
                    id: 'ex_${DateTime.now().millisecondsSinceEpoch}',
                    title: ctrl.text.trim(),
                    examDate: picked,
                    colorValue: 0xFF34D399,
                  ));
                }
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditExamProgress(BuildContext context, ExamCountdown ex) {
    double val = ex.progress;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(ex.title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Syllabus completed: ${(val * 100).round()}%'),
              Slider(value: val, onChanged: (v) => setD(() => val = v)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                widget.store.updateExamProgress(ex.id, val);
                Navigator.pop(ctx);
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddDeckDialog(BuildContext context) {
    final s = widget.store;
    final ctrl = TextEditingController();
    String subjectId = s.selectedSubject.id;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Flashcard Deck'),
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(hintText: 'e.g., Organic Reactions')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) s.addDeck(ctrl.text, subjectId);
              Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showAddCardDialog(BuildContext context, String deckId) {
    final front = TextEditingController();
    final back = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Flashcard'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: front, autofocus: true, decoration: const InputDecoration(hintText: 'Question / Prompt')),
            const SizedBox(height: 10),
            TextField(controller: back, maxLines: 3, decoration: const InputDecoration(hintText: 'Answer / Formula')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (front.text.trim().isNotEmpty && back.text.trim().isNotEmpty) {
                widget.store.addCardToDeck(deckId, front.text, back.text);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Add Card'),
          ),
        ],
      ),
    );
  }

  void _showNoteEditor(BuildContext context, StudyNote? existing) {
    final s = widget.store;
    final p = s.palette;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final bodyCtrl = TextEditingController(text: existing?.content ?? '');
    String subjectId = existing?.subjectId ?? s.selectedSubject.id;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(existing == null ? 'New Note' : 'Edit Note', style: TextStyle(color: p.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  if (existing != null)
                    IconButton(
                      icon: Icon(Icons.delete_outline_rounded, color: p.danger),
                      onPressed: () {
                        s.deleteNote(existing.id);
                        Navigator.pop(ctx);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  hintText: 'Title',
                  filled: true,
                  fillColor: p.surfaceAlt,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bodyCtrl,
                maxLines: 6,
                decoration: InputDecoration(
                  hintText: 'Write key formulas, summaries, or active recall prompts...',
                  filled: true,
                  fillColor: p.surfaceAlt,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.isDark ? const Color(0xFF07110E) : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    if (titleCtrl.text.trim().isNotEmpty || bodyCtrl.text.trim().isNotEmpty) {
                      s.upsertNote(StudyNote(
                        id: existing?.id ?? 'n_${DateTime.now().millisecondsSinceEpoch}',
                        title: titleCtrl.text.trim().isEmpty ? 'Untitled Note' : titleCtrl.text.trim(),
                        content: bodyCtrl.text.trim(),
                        subjectId: subjectId,
                        pinned: existing?.pinned ?? false,
                        updatedAt: DateTime.now(),
                      ));
                    }
                    Navigator.pop(ctx);
                  },
                  child: const Text('Save Note', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddHabitDialog(BuildContext context) {
    final title = TextEditingController();
    final target = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Study Habit'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: title, autofocus: true, decoration: const InputDecoration(hintText: 'e.g., Revise formulas before bed')),
            const SizedBox(height: 10),
            TextField(controller: target, decoration: const InputDecoration(hintText: 'Target (e.g., 15 min daily)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (title.text.trim().isNotEmpty) widget.store.addHabit(title.text, target.text);
              Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _FlashcardStudyPlayer extends StatefulWidget {
  final AppStore store;
  final String deckId;
  const _FlashcardStudyPlayer({required this.store, required this.deckId});

  @override
  State<_FlashcardStudyPlayer> createState() => _FlashcardStudyPlayerState();
}

class _FlashcardStudyPlayerState extends State<_FlashcardStudyPlayer> with SingleTickerProviderStateMixin {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (ctx, _) {
        final s = widget.store;
        final p = s.palette;
        final deck = s.decks.firstWhere(
          (d) => d.id == widget.deckId,
          orElse: () => const FlashcardDeck(id: '', title: 'Deck', subjectId: 'math', cards: []),
        );
        final due = deck.cards.where((c) => c.isDue).toList();
        final current = due.isNotEmpty ? due.first : (deck.cards.isNotEmpty ? deck.cards.first : null);

        return Scaffold(
          backgroundColor: p.bg,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text(deck.title, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 17)),
            iconTheme: IconThemeData(color: p.textPrimary),
          ),
          body: Padding(
            padding: const EdgeInsets.all(22),
            child: current == null
                ? Center(child: Text('No cards in this deck yet.', style: TextStyle(color: p.textMuted)))
                : Column(
                    children: [
                      Text(
                        due.isNotEmpty ? '${due.length} card(s) due for review' : 'All caught up! Practice mode',
                        style: TextStyle(color: p.textMuted, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 18),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _revealed = !_revealed),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (child, anim) {
                              final rot = Tween(begin: pi / 2, end: 0.0).animate(anim);
                              return AnimatedBuilder(
                                animation: rot,
                                child: child,
                                builder: (_, c) => Transform(
                                  transform: Matrix4.rotationY(rot.value),
                                  alignment: Alignment.center,
                                  child: c,
                                ),
                              );
                            },
                            child: Container(
                              key: ValueKey('${current.id}_$_revealed'),
                              width: double.infinity,
                              padding: const EdgeInsets.all(28),
                              decoration: BoxDecoration(
                                color: _revealed ? p.accentSoft : p.surface,
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: _revealed ? p.accent.withValues(alpha: 0.5) : p.border,
                                  width: 1.4,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _revealed ? 'ANSWER' : 'PROMPT',
                                    style: TextStyle(
                                      color: _revealed ? p.accent : p.textMuted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.8,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    _revealed ? current.back : current.front,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: _revealed ? 19 : 23,
                                      fontWeight: FontWeight.w700,
                                      height: 1.38,
                                    ),
                                  ),
                                  const SizedBox(height: 28),
                                  Text(
                                    _revealed ? 'Rate your recall below' : 'Tap card to reveal answer',
                                    style: TextStyle(color: p.textMuted, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (!_revealed)
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: p.accent,
                              foregroundColor: p.isDark ? const Color(0xFF07110E) : Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            onPressed: () => setState(() => _revealed = true),
                            child: const Text('Show Answer', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        )
                      else
                        Row(
                          children: [
                            _RateBtn(label: 'Again', sub: '1m', color: p.danger, onTap: () => _rate(deck.id, current.id, 0)),
                            const SizedBox(width: 8),
                            _RateBtn(label: 'Hard', sub: '10m', color: p.secondary, onTap: () => _rate(deck.id, current.id, 1)),
                            const SizedBox(width: 8),
                            _RateBtn(label: 'Good', sub: '1d+', color: p.accent, onTap: () => _rate(deck.id, current.id, 2)),
                            const SizedBox(width: 8),
                            _RateBtn(label: 'Easy', sub: '4d+', color: const Color(0xFF38BDF8), onTap: () => _rate(deck.id, current.id, 3)),
                          ],
                        ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  void _rate(String deckId, String cardId, int q) {
    widget.store.reviewCard(deckId, cardId, q);
    setState(() => _revealed = false);
  }
}

class _RateBtn extends StatelessWidget {
  final String label;
  final String sub;
  final Color color;
  final VoidCallback onTap;

  const _RateBtn({
    required this.label,
    required this.sub,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13)),
              Text(sub, style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 10.5)),
            ],
          ),
        ),
      ),
    );
  }
}

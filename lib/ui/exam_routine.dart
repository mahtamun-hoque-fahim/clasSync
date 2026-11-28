import 'package:flutter/material.dart';

import '../model/now_state.dart';
import '../model/routine.dart';
import '../theme.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "Today", "Tomorrow", "In 5 days" or "Done", counted in calendar days.
String examCountdown(DateTime start, DateTime now) {
  final days = DateTime(
    start.year,
    start.month,
    start.day,
  ).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (days < 0) return 'Done';
  if (days == 0) return start.isAfter(now) ? 'Today' : 'Done';
  if (days == 1) return 'Tomorrow';
  return 'In $days days';
}

/// The exam routine shown in exam mode instead of the class timetable: one
/// card per exam in date order, the next one filled with the accent
/// gradient, finished ones dimmed.
class ExamRoutine extends StatelessWidget {
  final Routine routine;
  final DateTime now;

  const ExamRoutine({super.key, required this.routine, required this.now});

  @override
  Widget build(BuildContext context) {
    final r = routine;
    final exams = [for (final e in r.exams) (e, examStart(r, e, now))]
      ..sort((a, b) => a.$2.compareTo(b.$2));
    if (exams.isEmpty) {
      return const Card(
        child: ListTile(
          leading: Icon(Icons.event_note_outlined),
          title: Text('No exams yet'),
          subtitle: Text('Add them in Settings, under Mode.'),
        ),
      );
    }
    final next = exams.indexWhere((x) => x.$2.isAfter(now));
    return LayoutBuilder(
      builder: (context, box) {
        // As many 220px+ columns as fit; one full-width column on phones.
        final columns = (box.maxWidth / 220).floor().clamp(1, 6);
        const gap = 8.0;
        final width = (box.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < exams.length; i++)
              SizedBox(
                width: width,
                child: _ExamCard(
                  start: exams[i].$2,
                  course: exams[i].$1.course,
                  label: examCountdown(exams[i].$2, now),
                  next: i == next,
                  done: !exams[i].$2.isAfter(now),
                  accent: r.accent,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ExamCard extends StatelessWidget {
  final DateTime start;
  final String course, label, accent;
  final bool next, done;

  const _ExamCard({
    required this.start,
    required this.course,
    required this.label,
    required this.next,
    required this.done,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final ink = next ? inkOnAccent(accentFill(accent)) : null;
    String two(int v) => v.toString().padLeft(2, '0');
    final date =
        '${_weekdays[start.weekday - 1]}, ${start.day} ${_months[start.month - 1]}';
    final time = '${two(start.hour)}:${two(start.minute)}';
    return Opacity(
      opacity: done ? 0.5 : 1,
      child: Card(
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: next
              ? BoxDecoration(
                  gradient: liveGradient(accent, scheme.surfaceContainerLow),
                )
              : null,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: text.labelLarge?.copyWith(color: ink)),
                const SizedBox(height: 4),
                Text(
                  course,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$date · $time',
                  style: text.bodyMedium?.copyWith(color: ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../data/routine_repo.dart';
import '../model/routine.dart';
import '../model/today.dart';
import '../theme.dart';
import 'cell_editor.dart';
import 'sync_error.dart';

class GridPage extends StatefulWidget {
  final RoutineRepo repo;

  const GridPage({super.key, required this.repo});

  @override
  State<GridPage> createState() => _GridPageState();
}

class _GridPageState extends State<GridPage> {
  late final Stream<Routine> _routine = widget.repo.watch();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Week')),
      body: StreamBuilder<Routine>(
        stream: _routine,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: SyncError());
          final r = snapshot.data;
          if (r == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: WeekGrid(routine: r, repo: widget.repo),
          );
        },
      ),
    );
  }
}

/// The week as a day x period grid; tapping a cell edits it. Narrow screens
/// scroll it sideways at a fixed cell width, wide screens stretch the cells
/// to fill the available width.
class WeekGrid extends StatelessWidget {
  final Routine routine;
  final RoutineRepo repo;

  const WeekGrid({super.key, required this.routine, required this.repo});

  static const double _dayColumn = 56, _minCell = 112;

  Future<void> _edit(BuildContext context, String day, int period) async {
    final r = routine;
    final edit = await showCellEditor(
      context,
      initial: r.row(day)[period],
      teachers: r.teachers,
    );
    if (edit != null) await repo.save(r.withCell(day, period, edit.cell));
  }

  @override
  Widget build(BuildContext context) {
    final r = routine;
    if (r.days.isEmpty || r.periods.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'No routine yet. Add days and periods in Settings, or import a JSON file.',
          textAlign: TextAlign.center,
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final fits =
            box.maxWidth >= _dayColumn + _minCell * r.periods.length;
        if (fits) return _grid(context, r, wide: true);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: _grid(context, r, wide: false),
        );
      },
    );
  }

  Widget _grid(BuildContext context, Routine r, {required bool wide}) {
    final text = Theme.of(context).textTheme;
    final today = dayName(DateTime.now());
    return Table(
      defaultColumnWidth: wide
          ? const FlexColumnWidth()
          : const FixedColumnWidth(_minCell),
      columnWidths: const {0: FixedColumnWidth(_dayColumn)},
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(children: [
          const SizedBox.shrink(),
          for (final p in r.periods)
            Padding(
              padding: const EdgeInsets.all(4),
              child: Text(
                '${p.start}–${p.end}',
                style: text.labelSmall,
                textAlign: TextAlign.center,
              ),
            ),
        ]),
        for (final day in r.days)
          TableRow(children: [
            Text(
              day,
              style: text.titleSmall?.copyWith(
                fontWeight: day == today ? FontWeight.w700 : null,
                color: day == today ? Theme.of(context).colorScheme.primary : null,
              ),
            ),
            for (var i = 0; i < r.periods.length; i++)
              _cell(context, r.accent, r.row(day)[i], wide,
                  () => _edit(context, day, i)),
          ]),
      ],
    );
  }

  Widget _cell(
    BuildContext context,
    String accent,
    ClassCell? cell,
    bool wide,
    VoidCallback onTap,
  ) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    // The accent cell is the raw swatch, never a pale container. Tough keeps
    // its amber. Ink follows the fill so text stays readable on any swatch.
    final fill =
        cell == null ? null : (cell.tough ? toughColor : accentFill(accent));
    final ink = fill == null ? null : inkOnAccent(fill);
    return Card(
      margin: const EdgeInsets.all(3),
      clipBehavior: Clip.antiAlias,
      color: fill ?? scheme.surfaceContainerLow,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: wide ? 84 : 72,
          child: Center(
            child: cell == null
                ? const Text('—')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        cell.course,
                        style: (wide ? text.titleMedium : text.titleSmall)
                            ?.copyWith(color: ink),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        [
                          if (cell.teacher.isNotEmpty) cell.teacher,
                          cell.room,
                        ].join(' · '),
                        style: text.bodySmall?.copyWith(color: ink),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

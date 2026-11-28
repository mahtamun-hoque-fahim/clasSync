import 'package:classync/alerts/scheduler.dart';
import 'package:classync/data/ct_repo.dart';
import 'package:classync/data/routine_repo.dart';
import 'package:classync/model/ct.dart';
import 'package:classync/model/routine.dart';
import 'package:classync/model/today.dart';
import 'package:classync/theme.dart';
import 'package:classync/ui/exam_routine.dart';
import 'package:classync/ui/grid_page.dart';
import 'package:classync/ui/home_page.dart';
import 'package:classync/ui/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_repo.dart';

class FakeCtRepo implements CtRepo {
  @override
  final String uid = 'test';

  @override
  Stream<List<Ct>> watch() => Stream.value(const []);

  @override
  Future<void> save(Ct ct) async {}

  @override
  Future<void> delete(String id) async {}
}

class FakeScheduler extends Fake implements AlertScheduler {
  final bool unlocked;

  FakeScheduler({required this.unlocked});

  @override
  Future<bool> unlock() async => unlocked;

  @override
  Future<bool> needsPermissions() async => false;
}

class BrokenRepo extends FakeRepo {
  BrokenRepo() : super(Routine.empty());

  @override
  Stream<Routine> watch() => Stream.error(const InvalidRoutine(['bad doc']));
}

void main() {
  Future<void> pump(
    WidgetTester tester,
    RoutineRepo repo, {
    required bool unlocked,
  }) async {
    await tester.pumpWidget(MaterialApp(
      home: HomePage(
        repo: repo,
        ctRepo: FakeCtRepo(),
        scheduler: FakeScheduler(unlocked: unlocked),
      ),
    ));
    await tester.pump();
  }

  // Removes HomePage so its one-minute clock timer is cancelled.
  Future<void> finish(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox());

  testWidgets('a locked phone cannot open settings', (tester) async {
    await pump(tester, FakeRepo(Routine.empty()), unlocked: false);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SettingsPage), findsNothing);
    await finish(tester);
  });

  testWidgets('a locked phone cannot open the week grid', (tester) async {
    await pump(tester, FakeRepo(Routine.empty()), unlocked: false);
    await tester.tap(find.byTooltip('Week'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GridPage), findsNothing);
    await finish(tester);
  });

  testWidgets('a locked phone cannot add a CT', (tester) async {
    await pump(tester, FakeRepo(Routine.empty()), unlocked: false);
    await tester.tap(find.text('Add CT'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AlertDialog), findsNothing);
    await finish(tester);
  });

  testWidgets('an unlocked phone opens settings', (tester) async {
    await pump(tester, FakeRepo(Routine.empty()), unlocked: true);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SettingsPage), findsOneWidget);
    await finish(tester);
  });

  testWidgets('unreadable data shows a message instead of spinning',
      (tester) async {
    await pump(tester, BrokenRepo(), unlocked: true);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('could not be read'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the class running right now is filled with the accent',
      (tester) async {
    final now = DateTime.now();
    String hm(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}';
    // Wide enough to contain the current minute, clamped to the day so the
    // period always starts before it ends.
    final start = now.hour == 0 && now.minute < 30
        ? DateTime(now.year, now.month, now.day)
        : now.subtract(const Duration(minutes: 30));
    final end = now.hour == 23 && now.minute > 30
        ? DateTime(now.year, now.month, now.day, 23, 59)
        : now.add(const Duration(minutes: 30));
    final day = dayName(now);
    final r = Routine(
      accent: 'blue',
      days: [day],
      periods: [Period(hm(start), hm(end)), const Period('00:00', '00:01')],
      teachers: const {},
      cells: {
        day: const [
          ClassCell(course: 'LIVE', teacher: '', room: '101'),
          null,
        ],
      },
    );

    await tester.pumpWidget(MaterialApp(
      theme: buildTheme('blue'),
      home: HomePage(
        repo: FakeRepo(r),
        ctRepo: FakeCtRepo(),
        scheduler: FakeScheduler(unlocked: true),
      ),
    ));
    await tester.pump();

    // Collects the gradient (if any) on each Ink around the matching text.

    // The state card's title equals the course name too, so collect every
    // Ink around each matching text and assert on the set.
    List<Gradient?> gradientsOf(String text) {
      final inks = find.ancestor(of: find.text(text), matching: find.byType(Ink));
      return [
        for (final ink in tester.widgetList<Ink>(inks))
          if (ink.decoration is BoxDecoration)
            (ink.decoration as BoxDecoration).gradient,
      ];
    }

    // The live row is filled with the accent gradient, not a flat pale fill.
    final scheme = buildTheme('blue').colorScheme;
    final live = liveGradient('blue', scheme.surface);
    expect(gradientsOf('LIVE'), contains(live));
    expect(gradientsOf('Gap'), everyElement(isNull));

    // The Now card carries the state gradient over the card surface.
    expect(
      gradientsOf('Now'),
      everyElement(liveGradient('blue', scheme.surfaceContainerLow)),
    );
    // The Next card stays plain.
    expect(gradientsOf('Next'), everyElement(isNull));
    await finish(tester);
  });

  testWidgets('a wide screen centers the column, routine below the cards',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester, FakeRepo(Routine.empty()), unlocked: true);
    await tester.pump();
    final week = tester.getTopLeft(find.text('This week'));
    final next = tester.getTopLeft(find.text('Next'));
    expect(week.dy, greaterThan(next.dy));
    // 1000px column centered in 1280: about 140px each side.
    expect(next.dx, greaterThan(120));
    await finish(tester);
  });

  testWidgets('exam mode shows the exam routine instead of classes',
      (tester) async {
    final soon = DateTime.now().add(const Duration(days: 3));
    String two(int v) => v.toString().padLeft(2, '0');
    final r = Routine(
      accent: 'blue',
      days: const ['Sun'],
      periods: const [Period('09:30', '10:20')],
      teachers: const {},
      cells: const {
        'Sun': [ClassCell(course: 'DLD', teacher: '', room: '1')],
      },
      mode: 'exam',
      exams: [
        Exam(
          course: 'STAT',
          date: '${soon.year}-${two(soon.month)}-${two(soon.day)}',
        ),
      ],
    );
    await pump(tester, FakeRepo(r), unlocked: true);
    await tester.pump();
    expect(find.text('Exam routine'), findsOneWidget);
    expect(find.text('In 3 days'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    await finish(tester);
  });

  test('exam countdown counts calendar days', () {
    final now = DateTime(2026, 12, 10, 20);
    expect(examCountdown(DateTime(2026, 12, 10, 21), now), 'Today');
    expect(examCountdown(DateTime(2026, 12, 10, 9), now), 'Done');
    expect(examCountdown(DateTime(2026, 12, 11, 9), now), 'Tomorrow');
    expect(examCountdown(DateTime(2026, 12, 17, 9), now), 'In 7 days');
  });
}

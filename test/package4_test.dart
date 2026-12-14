import 'package:campus_life/data/campus.dart';
import 'package:campus_life/data/term_stats.dart';
import 'package:campus_life/ui/activities.dart';
import 'package:campus_life/ui/activity_timeline.dart';
import 'package:campus_life/ui/dashboard.dart';
import 'package:campus_life/ui/profile.dart';
import 'package:campus_life/ui/solar_picker.dart';
import 'package:campus_life/ui/undo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Campus db;
  final now = DateTime(2026, 12, 14, 12);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = Campus(await SharedPreferences.getInstance())..language = 'en';
  });

  test('Week order rotates without changing stored weekdays; old records load', () async {
    db.sessions.add(Session('c', 2, 480, 540, 'A'));
    db.items.add(Activity(Kind.event, '', 'Talk', now, poster: '/example.img'));
    for (int i = 0; i < 7; i++) {
      db.weekStart = i;
      expect(db.orderedDays[db.columnOf(now)], 2);
      expect(weekLabels(true, i)[db.columnOf(now)], 'Mo');
    }
    await db.save();
    final copy = Campus(db.prefs)..load();
    expect(copy.weekStart, 6);
    expect(copy.schedule(2).single.room, 'A');
    expect(copy.items.single.poster, '/example.img');
    final old = copy.snapshot()..remove('weekStart');
    ((old['items'] as List).single as Map).remove('poster');
    copy.restore(old);
    expect(copy.weekStart, 0);
    expect(copy.items.single.poster, isEmpty);
  });

  test('Stats use extended deadlines, exclude events and weight phases equally', () {
    expect(TermStats(db, now).completion, 0);
    final yesterday = now.subtract(const Duration(days: 1));
    db.sessions = [Session('c', 1, 480, 555, 'A'), Session('c', 2, 480, 540, 'A')];
    db.items = [
      Activity(Kind.event, '', 'Event', yesterday),
      Activity(Kind.assignment, 'c', 'HW', yesterday, extension: now.add(const Duration(days:1))),
      Activity(Kind.project, 'c', 'A', yesterday, projectId:'p', done:true),
      Activity(Kind.project, 'c', 'B', yesterday, projectId:'p', steps:['a','b'], checked:{0}),
    ];
    final stats = TermStats(db, now);
    expect(stats.total, 3);
    expect(stats.remaining, 2);
    expect(stats.overdue, 1);
    expect(stats.completion, 1/3);
    expect(stats.assignments['c'], 1);
    expect(stats.weeklyMinutes, 135);
    expect(TermStats.progress(stats.projects.values.single), .75);
  });

  testWidgets('Home shows term and opens an event form without courses', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Dashboard(db,now:now,timeline:ActivityTimeline(db.items,now),openSchedule:(){},openActivities:(){}))));
    expect(find.text(db.term), findsOneWidget);
    final add = find.text('Add new activity');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.byType(ActivityForm), findsOneWidget);
    expect(find.text('Add poster'), findsOneWidget);
  });

  testWidgets('Profile saves Monday as the first day', (tester) async {
    await tester.pumpWidget(MaterialApp(home: ProfilePage(db)));
    final choice = find.text('Week starts on: Saturday');
    await tester.scrollUntilVisible(
      choice,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(choice);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monday'));
    await tester.pumpAndSettle();
    expect(find.text('Week starts on: Monday'), findsOneWidget);
    expect((Campus(db.prefs)..load()).weekStart, 2);
  });

  testWidgets('Undo persists activity details and original position', (tester) async {
    final item=Activity(Kind.project,'c','Phase',now,steps:['a'],checked:{0},extension:now.add(const Duration(days:1)));
    db.items=[item,Activity(Kind.event,'','Other',now)];
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()=>deleteWithUndo(context,db,db.items,item,'Deleted'),child:const Text('Delete'))))));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(db.items,hasLength(1));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((Campus(db.prefs)..load()).items.first.json(),item.json());
  });
}

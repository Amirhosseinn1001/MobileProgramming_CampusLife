import 'package:campus_life/data/campus.dart';
import 'package:campus_life/ui/activity_timeline.dart';
import 'package:campus_life/ui/dashboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime(2026, 5, 6, 12);
  Activity task(String title, int day, int hour, [int minute = 0]) =>
      Activity(Kind.assignment, '', title, DateTime(2026, 5, day, hour, minute));

  test('Sort by effective deadline and separate completed work', () {
    final extended = task('Extended', 4, 8)..extendTo(DateTime(2026, 5, 7));
    final done = task('Finished', 2, 10)..done = true;
    final items = [task('Later', 8, 10), task('Lunch', 6, 12, 30), done,
      task('Morning', 6, 11, 59), extended, task('Noon', 6, 12), task('Old', 5, 15)];
    final timeline = ActivityTimeline(items, now);
    expect(timeline.overdue.map((a) => a.title), ['Old', 'Morning']);
    expect(timeline.today.map((a) => a.title), ['Noon', 'Lunch']);
    expect(timeline.upcoming.map((a) => a.title), ['Extended', 'Later']);
    expect(timeline.completed, [done]);
    expect(items.first.title, 'Later');
    final tomorrow = ActivityTimeline(items, DateTime(2026, 5, 7));
    expect(tomorrow.today, [extended]);
  });

  testWidgets('Home filters expired items before counting and limiting', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = Campus(await SharedPreferences.getInstance())..load();
    db.language = 'en';
    db.sessions = [Session(db.courses.first.id, weekIndex(now), 660, 720, 'Old room')];
    db.items = [task('Expired', 6, 11), task('Done', 7, 12)..done = true,
      task('Fourth', 9, 10), task('Third', 8, 10), task('Second', 7, 10), task('First', 6, 14)];
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Dashboard(db,
      now: now, timeline: ActivityTimeline(db.items, now),
      openActivities: () {}, openSchedule: () {},
    ))));
    expect(find.text('Open assignments: 4'), findsOneWidget);
    expect(find.text('No classes remaining today.'), findsOneWidget);
    for (final title in ['First', 'Second', 'Third']) {
      expect(find.text(title), findsOneWidget);
    }
    for (final title in ['Expired', 'Done', 'Fourth']) {
      expect(find.text(title), findsNothing);
    }
  });
}

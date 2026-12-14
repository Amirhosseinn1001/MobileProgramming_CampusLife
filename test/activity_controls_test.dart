import 'package:campus_life/data/campus.dart';
import 'package:campus_life/ui/activities.dart';
import 'package:campus_life/ui/activity_timeline.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('New deadlines cross midnight and respect a different calendar day', () {
    final late = DateTime(2026, 12, 31, 23, 35);
    expect(defaultActivityDue(late), DateTime(2027, 1, 1, 0, 35));
    expect(defaultActivityDue(late, selectedDay: DateTime(2026, 12, 31)),
        DateTime(2027, 1, 1, 0, 35));
    expect(defaultActivityDue(late, selectedDay: DateTime(2027, 1, 5)),
        DateTime(2027, 1, 5, 0, 35));
  });

  testWidgets('Small screen: groups reorder, collapse independently and search locally', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 860);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final db = Campus(await SharedPreferences.getInstance())..load();
    db.language = 'en';
    final now = DateTime(2026, 3, 4, 10);
    db.items = [
      Activity(Kind.event, '', 'Old', DateTime(2026, 3, 3)),
      Activity(Kind.event, '', 'Next', DateTime(2026, 3, 5)),
      Activity(Kind.event, '', 'تمرین یک ۲', DateTime(2026, 3, 4, 12)),
      Activity(Kind.event, '', 'Finished', now, done: true),
    ];
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: ActivityList(db, ActivityTimeline(db.items, now)),
    )));
    final positions = [for (final name in ['Today', 'Upcoming', 'Overdue', 'Completed'])
      tester.getTopLeft(find.text('$name (1)')).dy];
    expect(positions, orderedEquals(positions.toList()..sort()));
    await tester.tap(find.text('Upcoming (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsNothing);
    expect(find.text('Old'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'يك 2');
    await tester.pumpAndSettle();
    expect(find.text('تمرین یک ۲'), findsOneWidget);
    expect(find.text('Old'), findsNothing);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsNothing);
    await tester.tap(find.text('Upcoming (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

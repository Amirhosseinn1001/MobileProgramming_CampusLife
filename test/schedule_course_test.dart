import 'package:campus_life/data/campus.dart';
import 'package:campus_life/main.dart' show CampusApp;
import 'package:campus_life/ui/academic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Campus> example() async {
  SharedPreferences.setMockInitialValues({});
  final db = Campus(await SharedPreferences.getInstance())..load();
  db.language = 'en';
  db.sessions = [Session(db.courses.first.id, 1, 540, 600, 'Room A')];
  return db;
}

void main() {
  testWidgets('Sunday preselection, editing in place and confirmed session removal', (tester) async {
    final db = await example();
    final courseCount = db.courses.length;
    final activityCount = db.items.length;
    await tester.pumpWidget(CampusApp(db));
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.byType(NavigationDestination).at(1));
    await tap(find.widgetWithText(ChoiceChip, 'Sunday'));
    await tap(find.byType(FloatingActionButton));
    final day = tester.widget<DropdownButtonFormField<int>>(find.byType(DropdownButtonFormField<int>));
    expect(day.initialValue, 1);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tap(find.byTooltip('Class options'));
    await tap(find.text('Edit class'));
    expect(find.text('Room A'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Room B');
    await tap(find.widgetWithText(FilledButton, 'Save'));
    expect(db.sessions.single.room, 'Room B');
    expect(db.sessions.single.start, 540);
    await tap(find.byTooltip('Class options'));
    await tap(find.text('Delete class'));
    expect(db.sessions, hasLength(1));
    await tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
    final loaded = Campus(await SharedPreferences.getInstance())..load();
    expect(loaded.sessions, isEmpty);
    expect(loaded.courses, hasLength(courseCount));
    expect(loaded.items, hasLength(activityCount));
  });

  testWidgets('course tabs restrict activity kinds without restricting overview', (tester) async {
    final db = await example();
    await tester.pumpWidget(MaterialApp(home: CourseDetails(db, db.courses.first)));
    for (final entry in {
      'Assignments': [Kind.assignment],
      'Projects': [Kind.project],
      'Tests': [Kind.exam, Kind.quiz],
      'Overview': Kind.values,
    }.entries) {
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      final picker = find.byType(DropdownButtonFormField<Kind>);
      if (entry.value.length == 1) {
        expect(picker, findsNothing);
        expect(find.text(entry.key == 'Projects' ? 'Project phase' : 'Assignment'), findsOneWidget);
      } else {
        final items = tester.widgetList<DropdownMenuItem<Kind>>(find.descendant(
          of: picker, matching: find.byType(DropdownMenuItem<Kind>, skipOffstage: false), skipOffstage: false,
        ));
        expect(items.map((item) => item.value).toSet(), entry.value.toSet());
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });
}

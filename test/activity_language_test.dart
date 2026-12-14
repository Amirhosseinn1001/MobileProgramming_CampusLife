import 'package:campus_life/data/campus.dart';
import 'package:campus_life/ui/activities.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('activity card localizes status and keeps the original title and solar deadline', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = Campus(await SharedPreferences.getInstance())..load();
    final item = Activity(Kind.event, '', 'جلسهٔ انجمن', DateTime(2024, 3, 20, 9, 15), done: true);
    for (final en in [true, false]) {
      db.language = en ? 'en' : 'fa';
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: ActivityCard(db, item))));
      expect(find.text(item.title), findsOneWidget);
      expect(find.text(en ? 'Completed' : 'تکمیل‌شده'), findsOneWidget);
      expect(find.textContaining(en ? '1 Farvardin 1403 • 09:15' : 'فروردین'), findsOneWidget);
    }
  });
}

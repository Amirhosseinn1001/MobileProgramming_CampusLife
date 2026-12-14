import 'package:campus_life/data/campus.dart';
import 'package:campus_life/main.dart';
import 'package:campus_life/ui/solar_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('CampusLife opens with its Persian calendar tab', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = Campus(await SharedPreferences.getInstance())..load();
    await tester.pumpWidget(CampusApp(db));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('تقویم')).first);
    await tester.pumpAndSettle();
    expect(find.text('ماهانه'), findsOneWidget);
  });

  testWidgets('selecting 2 Farvardin 1403 returns local March 21', (tester) async {
    DateTime? result;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (c) => TextButton(
      onPressed: () async {result = await pickSolarDate(c, DateTime(2024,3,20));}, child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Farvardin'), findsOneWidget);
    await tester.tap(find.text('2'));
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    expect(result, DateTime(2024,3,21));
  });
}

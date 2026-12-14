import 'package:campus_life/data/campus.dart';
import 'package:campus_life/reminders.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('plans only future reminders for unfinished active-term work', () async {
    SharedPreferences.setMockInitialValues({});
    final db = Campus(await SharedPreferences.getInstance());
    final now = DateTime(2027, 1, 1, 10);
    final a = Activity(Kind.assignment, '', 'تمرین', now.add(const Duration(hours: 1)));
    db.items = [a];
    expect(reminderPlan(db, now), isEmpty);
    db.reminderMinutes = 15;
    expect(reminderPlan(db, now)[1]!.at, now.add(const Duration(minutes: 45)));
    a.extension = now.add(const Duration(hours: 2));
    expect(reminderPlan(db, now)[1]!.at, now.add(const Duration(minutes: 105)));
    expect(reminderPlan(db, a.due), isEmpty);
    a.done = true;
    expect(reminderPlan(db, now), isEmpty);
    a.done = false;
    await db.nextTerm('ترم بعد');
    expect(db.reminderMinutes, 15);
    expect(reminderPlan(db, now), isEmpty);
  });
}

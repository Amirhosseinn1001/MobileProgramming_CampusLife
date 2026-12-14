import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_life/data/campus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('stage 3 data survives adding and saving profile fields', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = Campus(prefs)..load();
    final old = db.snapshot()..remove('major')..remove('faculty');
    db.restore(old);
    expect(db.major, isEmpty);
    db.major = 'مهندسی کامپیوتر';
    db.faculty = 'مهندسی';
    db.theme = 'dark';
    await db.save();
    final reopened = Campus(prefs)..load();
    expect(reopened.major, db.major);
    expect(reopened.faculty, db.faculty);
    expect(reopened.theme, 'dark');
    expect(reopened.snapshot()['items'], old['items']);
    expect(reopened.snapshot()['courses'], old['courses']);
  });
}

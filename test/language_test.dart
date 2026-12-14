import 'package:campus_life/data/campus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('language defaults to Persian for older data and survives rollover', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = Campus(prefs)..load();
    final old = db.snapshot()..remove('language');
    db.restore(old);
    expect(db.language, 'fa');
    db.language = 'en';
    await db.save();
    await db.nextTerm('Next');
    expect((Campus(prefs)..load()).language, 'en');
  });
}

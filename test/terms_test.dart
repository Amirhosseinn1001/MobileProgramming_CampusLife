import 'package:campus_life/data/campus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('rollover preserves all term records and profile after reload', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = Campus(prefs)..load();
    db.major = 'مهندسی';
    final initial = db.snapshot();
    await db.nextTerm('  تابستان  ');
    final loaded = Campus(prefs)..load();
    expect(loaded.term, 'تابستان');
    expect(loaded.major, 'مهندسی');
    expect(loaded.items, isEmpty);
    expect(loaded.sessions, isEmpty);
    expect(loaded.courses, isEmpty);
    for (final key in ['term', 'courses', 'sessions', 'items']) {
      expect(loaded.archive.single[key], initial[key]);
    }
    for (final invalid in [' ', loaded.term, initial['term'] as String]) {
      await expectLater(loaded.nextTerm(invalid), throwsFormatException);
    }
    await loaded.nextTerm('پاییز');
    expect(loaded.archive.map((r) => r['term']), ['تابستان', initial['term']]);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:campus_life/data/campus.dart';

void main() {
  test('migrates a legacy deadline and preserves successive extensions', () {
    final first = DateTime(2027, 3, 1), second = DateTime(2027, 3, 3);
    final old = Activity(Kind.assignment, 'ds', 'تمرین', first, extension: second).json()
      ..remove('extensions')..remove('projectId')..remove('projectTitle');
    final item = Activity.read(old);
    expect(item.extensions, [second]);
    expect(() => item.extendTo(second), throwsArgumentError);
    final third = DateTime(2027, 3, 7);
    item.extendTo(third);
    final restored = Activity.read(item.json());
    expect(restored.extensions, [second, third]);
    expect(restored.due, third);
  });
  test('phases keep their project identity but have independent state', () {
    final a = Activity(Kind.project, 'ds', 'طراحی', DateTime(2027), projectTitle: 'مسیریاب');
    final b = Activity(Kind.project, a.course, 'پیاده‌سازی', DateTime(2027, 2), projectId: a.projectId, projectTitle: a.groupTitle);
    a.done = true;
    final restored = Activity.read(b.json());
    expect(restored.projectId, a.projectId);
    expect(restored.groupTitle, a.groupTitle);
    expect(restored.done, false);
    expect(restored.due, isNot(a.due));
  });
}

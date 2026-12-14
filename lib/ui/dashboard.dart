import 'package:flutter/material.dart';
import '../data/campus.dart';
import 'academic.dart';
import 'activities.dart';
import 'shared.dart';

class Dashboard extends StatelessWidget {
  const Dashboard(this.db, {super.key, required this.openSchedule, required this.openActivities});
  final Campus db;
  final VoidCallback openSchedule, openActivities;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = db.schedule(weekIndex(now));
    final deadlines = db.upcoming.where((a) => a.kind != Kind.event).take(3);
    final units = db.courses.fold<int>(0, (sum, c) => sum + c.credits);
    final active = db.items.where((a) => a.kind == Kind.assignment && !a.done).length;
    return Feed([
      Panel(child: Wrap(spacing: 20, runSpacing: 8, children: [
        Text('واحدهای جاری: ${fa(units)}'), Text('تمرین‌های فعال: ${fa(active)}'),
      ])),
      Section('کلاس‌های امروز', action: 'مشاهده برنامه', run: openSchedule),
      if (today.isEmpty) const Blank('امروز کلاسی در برنامه ثبت نشده است.'),
      for (final session in today) SessionCard(db, session),
      Section('مهلت‌ها و تکالیف', action: 'همهٔ فعالیت‌ها', run: openActivities),
      if (deadlines.isEmpty) const Blank('فعالیت درسی بازی ندارید.'),
      for (final item in deadlines) ActivityCard(db, item),
    ]);
  }
}

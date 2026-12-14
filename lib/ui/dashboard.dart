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
    String tr(String persian, String english) => db.english ? english : persian;
    final now = DateTime.now();
    final today = db.schedule(weekIndex(now));
    final deadlines = db.upcoming.where((a) => a.kind != Kind.event).take(3);
    final units = db.courses.fold<int>(0, (sum, c) => sum + c.credits);
    final active = db.items.where((a) => a.kind == Kind.assignment && !a.done).length;
    return Feed([
      Panel(child: Wrap(spacing: 20, runSpacing: 8, children: [
        Text(tr('واحدهای جاری: ${fa(units)}', 'Current credits: $units')), Text(tr('تمرین‌های فعال: ${fa(active)}', 'Open assignments: $active')),
      ])),
      Section(tr('کلاس‌های امروز', 'Today’s classes'), action: tr('مشاهده برنامه','View schedule'), run: openSchedule),
      if (today.isEmpty) Blank(tr('امروز کلاسی در برنامه ثبت نشده است.', 'No classes scheduled today.')),
      for (final session in today) SessionCard(db, session),
      Section(tr('مهلت‌ها و تکالیف', 'Upcoming deadlines'), action: tr('همهٔ فعالیت‌ها', 'All activities'), run: openActivities),
      if (deadlines.isEmpty) Blank(tr('فعالیت درسی بازی ندارید.', 'No open academic activities.')),
      for (final item in deadlines) ActivityCard(db, item),
    ]);
  }
}

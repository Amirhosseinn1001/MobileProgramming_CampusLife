import 'package:flutter/material.dart';
import '../data/campus.dart';
import 'academic.dart';
import 'activities.dart';
import 'activity_timeline.dart';
import 'shared.dart';

class Dashboard extends StatelessWidget {
  const Dashboard(this.db, {super.key, required this.now, required this.timeline, required this.openSchedule, required this.openActivities});
  final DateTime now;
  final ActivityTimeline timeline;
  final Campus db;
  final VoidCallback openSchedule, openActivities;

  @override
  Widget build(BuildContext context) {
    String tr(String persian, String english) => db.english ? english : persian;
    final minutes = now.hour * 60 + now.minute;
    final today = db.schedule(weekIndex(now)).where((s) => s.end > minutes);
    final deadlines = timeline.open.where((a) => a.kind != Kind.event).take(3);
    final units = db.courses.fold<int>(0, (sum, c) => sum + c.credits);
    final active = timeline.open.where((a) => a.kind == Kind.assignment).length;
    return Feed([
      Section(db.term),
      Panel(child: Wrap(spacing: 20, runSpacing: 8, children: [
        Text(tr('واحدهای جاری: ${fa(units)}', 'Current credits: $units')), Text(tr('تمرین‌های فعال: ${fa(active)}', 'Open assignments: $active')),
      ])),
      Section(tr('کلاس‌های امروز', 'Today’s classes'), action: tr('مشاهده برنامه','View schedule'), run: openSchedule),
      if (today.isEmpty) Blank(tr('برای امروز کلاسی باقی نمانده است.', 'No classes remaining today.')),
      for (final session in today) SessionCard(db, session),
      Section(tr('مهلت‌ها و تکالیف', 'Upcoming deadlines'), action: tr('همهٔ فعالیت‌ها', 'All activities'), run: openActivities),
      if (deadlines.isEmpty) Panel(child: Column(children: [
        Text(tr('مهلت درسی پیش رو ندارید.', 'No upcoming academic deadlines.')),
        if (db.courses.isEmpty) Text(tr('می‌توانید رویداد ثبت کنید. برای تمرین، ابتدا در بخش دروس یک درس بسازید.', 'Add an event now, or create a course in Courses before adding an assignment.')),
        FilledButton.tonalIcon(icon: const Icon(Icons.add), label: Text(tr('ثبت فعالیت جدید','Add new activity')),onPressed:()=>page(context,ActivityForm(db))),
      ])),
      for (final item in deadlines) ActivityCard(db, item),
      if (timeline.open.any((a)=>a.kind==Kind.event)) ...[
        Section(tr('رویدادهای پیش رو','Upcoming events')),
        for(final a in timeline.open.where((a)=>a.kind==Kind.event).take(3)) ActivityCard(db,a),
      ],
    ]);
  }
}

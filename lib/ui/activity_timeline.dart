import 'package:flutter/material.dart';
import '../data/campus.dart';
import 'activities.dart';
import 'shared.dart';

class ActivityTimeline {
  ActivityTimeline(Iterable<Activity> items, DateTime now) {
    final sorted = items.toList()..sort((a, b) => a.due.compareTo(b.due));
    for (final item in sorted) {
      if (item.done) {
        completed.add(item);
      } else if (item.due.isBefore(now)) {
        overdue.add(item);
      } else if (DateUtils.isSameDay(item.due.toLocal(), now.toLocal())) {
        today.add(item);
      } else {
        upcoming.add(item);
      }
    }
  }

  final overdue = <Activity>[];
  final today = <Activity>[];
  final upcoming = <Activity>[];
  final completed = <Activity>[];
  Iterable<Activity> get open => today.followedBy(upcoming);
}

class ActivityList extends StatelessWidget {
  const ActivityList(this.db, this.timeline, {super.key});
  final Campus db;
  final ActivityTimeline timeline;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    List<Widget> group(List<Activity> items, String faTitle, String enTitle,
        IconData icon, Color color) {
      if (items.isEmpty) return const [];
      final title = db.english ? enTitle : faTitle;
      final count = db.english ? '${items.length}' : fa(items.length);
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Semantics(header: true, child: Row(children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(width: 8),
            Expanded(child: Text('$title ($count)', style: TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold, color: color))),
          ])),
        ),
        for (final item in items) ActivityCard(db, item),
      ];
    }

    return Feed([
      if (db.items.isEmpty) Blank(db.english ? 'No activities yet.' : 'هنوز فعالیتی ثبت نشده است.'),
      ...group(timeline.overdue, 'موعد گذشته', 'Overdue', Icons.history, colors.error),
      ...group(timeline.today, 'امروز', 'Today', Icons.today, colors.primary),
      ...group(timeline.upcoming, 'پیش رو', 'Upcoming', Icons.event_outlined, colors.tertiary),
      ...group(timeline.completed, 'تکمیل‌شده', 'Completed', Icons.check_circle_outline, colors.onSurfaceVariant),
    ]);
  }
}

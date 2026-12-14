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

String _normalize(String input) => input.toLowerCase()
    .replaceAll('ي', 'ی').replaceAll('ك', 'ک')
    .replaceAll(RegExp(r'[\s\u200c]+'), '')
    .replaceAllMapped(RegExp('[۰-۹٠-٩]'), (match) {
      final digit = match[0]!.codeUnitAt(0);
      return '${digit - (digit >= 0x6f0 ? 0x6f0 : 0x660)}';
    });

enum _Group { today, upcoming, overdue, completed }

class ActivityList extends StatefulWidget {
  const ActivityList(this.db, this.timeline, {super.key});
  final Campus db;
  final ActivityTimeline timeline;

  @override
  State<ActivityList> createState() => _ActivityListState();
}

class _ActivityListState extends State<ActivityList> {
  final _collapsed = <_Group>{};
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = widget.db;
    final timeline = widget.timeline;
    final colors = Theme.of(context).colorScheme;
    final query = _normalize(_search.text);
    final courses = {for (final c in db.courses) c.id: c.title};
    bool matches(Activity a) => query.isEmpty || [
      a.title, a.note, a.location, a.projectTitle, courses[a.course] ?? '',
    ].any((field) => _normalize(field).contains(query));

    final sections = <Widget>[];
    void group(_Group id, List<Activity> source, String persian,
        String english, IconData icon, Color color) {
      final items = source.where(matches).toList();
      if (items.isEmpty) return;
      final title = db.english ? english : persian;
      final count = db.english ? '${items.length}' : fa(items.length);
      final expanded = !_collapsed.contains(id);
      sections.add(Semantics(
        header: true, expanded: expanded,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() {
            if (expanded) {
              _collapsed.add(id);
            } else {
              _collapsed.remove(id);
            }
          }),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(children: [
              Icon(icon, color: color, size: 21),
              const SizedBox(width: 8),
              Expanded(child: Text('$title ($count)', style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: color))),
              AnimatedRotation(
                turns: expanded ? 0.5 : 0,
                duration: const Duration(milliseconds: 180),
                child: Icon(Icons.expand_more, color: color),
              ),
            ]),
          ),
        ),
      ));
      if (expanded) {
        sections.addAll(items.map((item) => ActivityCard(db, item)));
      }
    }

    group(_Group.today, timeline.today, 'امروز', 'Today', Icons.today, colors.primary);
    group(_Group.upcoming, timeline.upcoming, 'پیش رو', 'Upcoming', Icons.event_outlined, colors.tertiary);
    group(_Group.overdue, timeline.overdue, 'موعد گذشته', 'Overdue', Icons.history, colors.error);
    group(_Group.completed, timeline.completed, 'تکمیل‌شده', 'Completed', Icons.check_circle_outline, colors.onSurfaceVariant);

    return Feed([
      if (db.items.isEmpty)
        Blank(db.english ? 'No activities yet.' : 'هنوز فعالیتی ثبت نشده است.')
      else ...[
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            isDense: true,
            hintText: db.english ? 'Search activities or courses' : 'جست‌وجوی فعالیت یا درس',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _search.text.isEmpty ? null : IconButton(
              tooltip: db.english ? 'Clear search' : 'پاک کردن جست‌وجو',
              icon: const Icon(Icons.close),
              onPressed: () => setState(_search.clear),
            ),
          ),
        ),
        if (sections.isEmpty)
          Blank(db.english ? 'No matching activities.' : 'فعالیتی پیدا نشد.'),
        ...sections,
      ],
    ]);
  }
}

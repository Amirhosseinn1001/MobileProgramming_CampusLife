import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../data/campus.dart';
import 'activities.dart';
import 'shared.dart';

class CampusCalendar extends StatefulWidget {
  const CampusCalendar(this.db, {super.key});
  final Campus db;
  @override
  State<CampusCalendar> createState() => _CalendarState();
}

class _CalendarState extends State<CampusCalendar> {
  DateTime selected = DateUtils.dateOnly(DateTime.now());
  bool weekly = false;
  Kind? kind;
  String course = '*';
  static const colors = [Colors.blue, Colors.deepPurple, Colors.red, Colors.orange, Colors.teal];

  DateTime shift(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
  void move(int n) {
    final j = Jalali.fromDateTime(selected);
    final start = Jalali(j.year, j.month, 1);
    setState(() => selected = weekly ? shift(selected, n * 7) :
      (n > 0 ? shift(start.toDateTime(), start.monthLength) :
        Jalali.fromDateTime(shift(start.toDateTime(), -1)).copy(day: 1).toDateTime()));
  }

  @override
  Widget build(BuildContext context) {
    final db = widget.db, j = Jalali.fromDateTime(selected);
    final first = Jalali(j.year, j.month, 1).toDateTime();
    final lead = weekly ? 0 : weekIndex(first);
    final start = weekly ? shift(selected, -weekIndex(selected)) : first;
    final entries = <DateTime, List<Activity>>{};
    for (final a in db.items) {
      if ((kind == null || a.kind == kind) && (course == '*' || a.course == course)) {
        entries.putIfAbsent(DateUtils.dateOnly(a.due), () => []).add(a);
      }
    }
    final daily = [...?entries[DateUtils.dateOnly(selected)]]..sort((a,b) => a.due.compareTo(b.due));
    final scheme = Theme.of(context).colorScheme;
    return Feed([
      Wrap(spacing: 8, children: [
        for (final mode in [false,true]) ChoiceChip(label: Text(mode ? 'هفتگی' : 'ماهانه'), selected: mode == weekly, onSelected: (_) => setState(() => weekly = mode)),
        TextButton(child: const Text('امروز'), onPressed: () => setState(() => selected = DateUtils.dateOnly(DateTime.now()))),
      ]),
      Row(children: [IconButton(tooltip: 'قبلی', icon: const Icon(Icons.chevron_left), onPressed: () => move(-1)),
        Expanded(child: Text(fa('${j.formatter.mN} ${j.year}'), textAlign: TextAlign.center)),
        IconButton(tooltip: 'بعدی', icon: const Icon(Icons.chevron_right), onPressed: () => move(1))]),
      Row(children: [for (final day in ['ش','ی','د','س','چ','پ','ج']) Expanded(child: Center(child: Text(day)))]),
      GridView.builder(shrinkWrap: true, primary: false, physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisExtent: 46),
        itemCount: weekly ? 7 : lead + j.monthLength, itemBuilder: (context,i) {
          if (i < lead) return const SizedBox.shrink();
          final day = shift(start,i-lead), types = (entries[day] ?? <Activity>[]).map((a) => a.kind).toSet();
          return InkWell(onTap: () => setState(() => selected = day), child: Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8),
              color: DateUtils.isSameDay(day,selected) ? scheme.primaryContainer : null,
              border: DateUtils.isSameDay(day,DateTime.now()) ? Border.all(color: scheme.primary) : null),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(fa(Jalali.fromDateTime(day).day)),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final type in types) Icon(Icons.circle, size: 6, color: colors[type.index])])])));
        }),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 4, children: [
        _CalendarFilter(label: 'نوع فعالیت', value: kind?.name ?? '*',
          choices: {'*': 'همه', for (final k in Kind.values) k.name: k.label},
          onChanged: (v) => setState(() => kind = v == '*' ? null : Kind.values.byName(v))),
        _CalendarFilter(label: 'درس', value: course,
          choices: {'*': 'همه', '': 'رویدادهای مستقل', for (final c in db.courses) c.id: c.title},
          onChanged: (v) => setState(() => course = v)),
      ]),
      if (course == '') const Text('فقط رویدادهایی مثل نشست انجمن که به درس خاصی وصل نیستند.'),
      Section(dateLabel(selected), action: 'ثبت فعالیت', run: () => page(context, ActivityForm(db,date:selected,kind:kind ?? Kind.event))),
      if (daily.isEmpty) const Blank('برای این روز با فیلترهای فعلی فعالیتی نیست.'),
      for (final a in daily) ActivityCard(db,a),
    ]);
  }
}

class _CalendarFilter extends StatelessWidget {
  const _CalendarFilter({required this.label, required this.value, required this.choices, required this.onChanged});
  final String label, value;
  final Map<String, String> choices;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: 'فیلتر $label', position: PopupMenuPosition.under,
    constraints: const BoxConstraints(minWidth: 136, maxWidth: 208, maxHeight: 188),
    onSelected: onChanged,
    itemBuilder: (_) => [for (final e in choices.entries) PopupMenuItem(
      value: e.key, height: 42, child: Row(children: [Expanded(child: Text(e.value)),
        if (value == e.key) const Icon(Icons.check, size: 16)]))],
    child: Chip(label: Text('$label: ${choices[value]}', maxLines: 1, overflow: TextOverflow.ellipsis),
      avatar: const Icon(Icons.expand_more, size: 16)),
  );
}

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
      DropdownButtonFormField<String>(value: kind?.name ?? '*', decoration: const InputDecoration(labelText: 'نوع فعالیت'),
        items: [const DropdownMenuItem(value: '*',child: Text('همهٔ انواع')), for (final k in Kind.values) DropdownMenuItem(value: k.name,child: Row(children:[Icon(Icons.circle,size:10,color:colors[k.index]),const SizedBox(width:8),Text(k.label)]))],
        onChanged: (v) => setState(() => kind = v == '*' ? null : Kind.values.byName(v!))),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(value: course, decoration: const InputDecoration(labelText: 'درس'),
        items: [const DropdownMenuItem(value:'*',child:Text('همهٔ درس‌ها و رویدادها')),const DropdownMenuItem(value:'',child:Text('بدون درس')),for(final c in db.courses) DropdownMenuItem(value:c.id,child:Text(c.title))],
        onChanged: (v) => setState(() => course = v!)),
      Section(dateLabel(selected), action: 'ثبت فعالیت', run: () => page(context, ActivityForm(db,date:selected,kind:kind ?? Kind.event))),
      if (daily.isEmpty) const Blank('برای این روز با فیلترهای فعلی فعالیتی نیست.'),
      for (final a in daily) ActivityCard(db,a),
    ]);
  }
}

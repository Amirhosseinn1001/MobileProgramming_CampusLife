import 'package:flutter/material.dart';
import '../data/campus.dart';
import 'shared.dart';

class TermsPage extends StatefulWidget {
  const TermsPage(this.db, {super.key});
  final Campus db;
  @override
  State<TermsPage> createState() => _TermsPageState();
}

class _TermsPageState extends State<TermsPage> {
  bool busy = false;
  Future<void> startTerm() async {
    final db = widget.db;
    final title = await ask(context, 'نام ترم جدید');
    if (!mounted || title == null) return;
    final ok = await confirm(context, '«${db.term}» در آرشیو فقط‌خواندنی بماند و «$title» بدون درس و فعالیت شروع شود؟');
    if (!ok || !mounted) return;
    setState(() => busy = true);
    try {
      await db.nextTerm(title);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error is FormatException ? error.message : 'ذخیره نشد؛ ترم فعلی تغییر نکرد.')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = widget.db;
    return Scaffold(appBar: Header('مدیریت ترم‌ها', 'ترم جاری: ${db.term}'), body: Feed([
      Panel(child: Column(children: [Section(db.term), const Text('با شروع ترم جدید، درس‌ها، کلاس‌ها و همهٔ فعالیت‌های این ترم در آرشیو می‌مانند.'), FilledButton(onPressed: busy ? null : startTerm, child: const Text('شروع ترم جدید'))])),
      const Section('آرشیو ترم‌ها'),
      if (db.archive.isEmpty) const Blank('هنوز ترمی بایگانی نشده است.'),
      for (final record in db.archive) Panel(child: ListTile(title: Text(record['term']), subtitle: const Text('مشاهدهٔ سوابق'), onTap: () => page(context, ArchivedTerm(record)))),
    ]));
  }
}

class ArchivedTerm extends StatelessWidget {
  const ArchivedTerm(this.record, {super.key});
  final RowData record;
  @override
  Widget build(BuildContext context) {
    final courses = (record['courses'] as List).cast<RowData>().map(Course.read).toList();
    final names = {for (final c in courses) c.id: c.title};
    final sessions = (record['sessions'] as List).cast<RowData>().map(Session.read).toList()
      ..sort((a,b) => a.day != b.day ? a.day.compareTo(b.day) : a.start.compareTo(b.start));
    final items = (record['items'] as List).cast<RowData>().map(Activity.read).toList();
    return Scaffold(appBar: Header(record['term'], 'آرشیو • فقط‌خواندنی'), body: Feed([
      const Section('دروس'),
      if (courses.isEmpty) const Blank('درسی ثبت نشده است.'),
      for (final c in courses) ListTile(title: Text(c.title), subtitle: Text('${c.teacher} • ${fa(c.credits)} واحد • ${c.code}')),
      const Section('کلاس‌های هفتگی'),
      if (sessions.isEmpty) const Blank('کلاسی ثبت نشده است.'),
      for (final s in sessions) ListTile(title: Text(names[s.course] ?? 'درس'), subtitle: Text('${weekdays[s.day]}، ${clock(s.start)} تا ${clock(s.end)} • ${s.room}')),
      const Section('فعالیت‌ها'),
      if (items.isEmpty) const Blank('فعالیتی ثبت نشده است.'),
      for (final a in items) ExpansionTile(title: Text(a.title), subtitle: Text('${a.kind.label} • ${names[a.course] ?? 'مستقل'} • ${a.done ? 'تکمیل‌شده' : 'ناتمام'}'), children: [
        ListTile(title: Text('موعد: ${dateLabel(a.date)} • ${at(a.date)}')),
        if (a.kind == Kind.project) ListTile(title: Text('پروژه: ${a.groupTitle}')),
        for (final (i, d) in a.extensions.indexed) ListTile(title: Text('تمدید ${fa(i+1)}: ${dateLabel(d)} • ${at(d)}')),
        if (a.location.isNotEmpty) ListTile(title: Text(a.location)),
        if (a.note.isNotEmpty) ListTile(title: Text(a.note)),
        ListTile(title: Text('پیشرفت: ${fa((a.fraction * 100).round())}٪')),
        for (final (i, step) in a.steps.indexed) ListTile(leading: Icon(a.checked.contains(i) ? Icons.check_circle_outline : Icons.circle_outlined), title: Text(step)),
      ]),
    ]));
  }
}

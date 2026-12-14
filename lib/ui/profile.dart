import 'package:flutter/material.dart';
import '../data/campus.dart';
import 'shared.dart';
import '../reminders.dart';
import 'terms.dart';
import 'compact_choice.dart';
import 'stats.dart';
import 'ui_text.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage(this.db, {super.key});
  final Campus db;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: db,
    builder: (context, _) {
      String tr(String fa, String en) => db.english ? en : fa;
      final reminderLabels = {0: tr('خاموش', 'Off'), 15: tr('۱۵ دقیقه قبل', '15 minutes before'), 60: tr('یک ساعت قبل', 'One hour before'), 1440: tr('یک روز قبل', 'One day before')};
      Widget editable(String label, String value, ValueChanged<String> update) => ListTile(
        title: Text(label), subtitle: Text(value.isEmpty ? tr('ثبت نشده', 'Not set') : value),
        trailing: const Icon(Icons.edit_outlined), onTap: () async {
          final text = await ask(context, label, value: value);
          if (text == null) return;
          update(text);
          await db.save();
        },
      );
      return Scaffold(appBar: Header(tr('پروفایل و تنظیمات', 'Profile and settings'), db.term), body: Feed([
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Section(tr('زبان برنامه', 'App language')),
          Wrap(spacing: 8, children: [for (final entry in const {'fa':'فارسی','en':'English'}.entries)
            ChoiceChip(label: Text(entry.value), selected: db.language == entry.key, onSelected: (_) async {
              db.language = entry.key;
              await db.save();
            }),
          ]),
        ])),
        Panel(child: Column(children: [
          ListTile(leading: const Icon(Icons.badge_outlined), title: Text(tr('شمارهٔ دانشجویی', 'Student ID')), subtitle: const Text(student)),
          editable(tr('نام دانشجو', 'Student name'), db.name, (v) => db.name = v),
          editable(tr('رشته', 'Major'), db.major, (v) => db.major = v),
          editable(tr('دانشکده', 'Faculty'), db.faculty, (v) => db.faculty = v),
        ])),
        Panel(child: ListTile(leading: const Icon(Icons.bar_chart), title: Text(tr('آمار عملکرد تحصیلی','Academic progress')), subtitle: Text(db.term), onTap: () => page(context, StatsPage(db)))),
        Panel(child: Align(alignment: AlignmentDirectional.centerStart, child: CompactChoice<int>(
          label: tr('آغاز هفته','Week starts on'), value: db.weekStart,
          choices: {for (var day=0; day<7; day++) day: UiText(context).day(day)},
          onChanged: (day) async {db.weekStart=day; await db.save();},
        ))),
        Panel(child: ListTile(leading: const Icon(Icons.school_outlined), title: Text(tr('مدیریت ترم‌ها', 'Manage terms')), subtitle: Text(db.term), onTap: () => page(context, TermsPage(db)))),
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Section(tr('یادآوری فعالیت‌ها', 'Activity reminders')),
          PopupMenuButton<int>(position: PopupMenuPosition.under,
            tooltip: tr('زمان یادآوری', 'Reminder time'),
            constraints: const BoxConstraints(minWidth: 136, maxWidth: 208, maxHeight: 188),
            itemBuilder: (_) => [for (final e in reminderLabels.entries) PopupMenuItem(value: e.key, height: 42, child: Row(children: [Expanded(child: Text(e.value)), if(e.key == db.reminderMinutes) const Icon(Icons.check, size: 16)]))],
            child: Chip(avatar: const Icon(Icons.expand_more, size: 16), label: Text(reminderLabels[db.reminderMinutes] ?? '—')),
            onSelected: (v) async {
              if (v != 0 && !await reminders.permission()) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('اعلان فعال نشد. مجوز اعلان CampusLife را در تنظیمات گوشی بررسی کنید.', 'Allow CampusLife notifications in Android settings.'))));
                return;
              }
              db.reminderMinutes = v;
              await db.save();
            }),
          ValueListenableBuilder<String>(valueListenable: reminders.status, builder: (_, text, __) => Text(text)),
        ])),
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Section(tr('ظاهر برنامه', 'Appearance')),
          Wrap(spacing: 8, children: [
            for (final mode in const {'system':'مطابق گوشی', 'light':'روشن', 'dark':'تاریک'}.entries)
              ChoiceChip(label: Text(db.english ? const {'system':'System', 'light':'Light', 'dark':'Dark'}[mode.key]! : mode.value), selected: db.theme == mode.key, onSelected: (_) {
                db.theme = mode.key;
                db.save();
              }),
          ]),
        ])),
      ]));
    },
  );
}

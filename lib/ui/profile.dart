import 'package:flutter/material.dart';
import '../data/campus.dart';
import 'shared.dart';
import '../reminders.dart';
import 'terms.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage(this.db, {super.key});
  final Campus db;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: db,
    builder: (context, _) {
      Widget editable(String label, String value, ValueChanged<String> update) => ListTile(
        title: Text(label), subtitle: Text(value.isEmpty ? 'ثبت نشده' : value),
        trailing: const Icon(Icons.edit_outlined), onTap: () async {
          final text = await ask(context, label, value: value);
          if (text == null) return;
          update(text);
          await db.save();
        },
      );
      return Scaffold(appBar: Header('پروفایل و تنظیمات', db.term), body: Feed([
        Panel(child: Column(children: [
          const ListTile(leading: Icon(Icons.badge_outlined), title: Text('شمارهٔ دانشجویی'), subtitle: Text(student)),
          editable('نام دانشجو', db.name, (v) => db.name = v),
          editable('رشته', db.major, (v) => db.major = v),
          editable('دانشکده', db.faculty, (v) => db.faculty = v),
        ])),
        Panel(child: ListTile(leading: const Icon(Icons.school_outlined), title: const Text('مدیریت ترم‌ها'), subtitle: Text(db.term), onTap: () => page(context, TermsPage(db)))),
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Section('یادآوری فعالیت‌ها'),
          DropdownButton<int>(value: db.reminderMinutes, isExpanded: true,
            items: const [DropdownMenuItem(value: 0, child: Text('خاموش')), DropdownMenuItem(value: 15, child: Text('۱۵ دقیقه قبل')), DropdownMenuItem(value: 60, child: Text('یک ساعت قبل')), DropdownMenuItem(value: 1440, child: Text('یک روز قبل'))],
            onChanged: (v) async {
              if (v == null) return;
              if (v != 0 && !await reminders.permission()) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اعلان فعال نشد. مجوز اعلان CampusLife را در تنظیمات گوشی بررسی کنید.')));
                return;
              }
              db.reminderMinutes = v;
              await db.save();
            }),
          ValueListenableBuilder<String>(valueListenable: reminders.status, builder: (_, text, __) => Text(text)),
        ])),
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Section('ظاهر برنامه'),
          Wrap(spacing: 8, children: [
            for (final mode in const {'system':'مطابق گوشی', 'light':'روشن', 'dark':'تاریک'}.entries)
              ChoiceChip(label: Text(mode.value), selected: db.theme == mode.key, onSelected: (_) {
                db.theme = mode.key;
                db.save();
              }),
          ]),
        ])),
      ]));
    },
  );
}

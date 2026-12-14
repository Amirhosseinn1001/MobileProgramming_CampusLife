import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/campus.dart';
import 'ui/academic.dart';
import 'ui/activities.dart';
import 'ui/dashboard.dart';
import 'ui/calendar.dart';
import 'reminders.dart';
import 'ui/profile.dart';
import 'ui/shared.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = Campus(await SharedPreferences.getInstance())..load();
  reminders.attach(db);
  runApp(CampusApp(db));
}

class CampusApp extends StatelessWidget {
  const CampusApp(this.db, {super.key});
  final Campus db;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (_, __) => MaterialApp(
        title: student,
        debugShowCheckedModeBanner: false,
        locale: Locale(db.language),
        supportedLocales: const [Locale('fa'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: campusTheme(false),
        darkTheme: campusTheme(true),
        themeMode: ThemeMode.values.byName(db.theme),
        home: AcademicPreview(db),
      ));
}

// Teaching build: dashboard and academic sections.
class AcademicPreview extends StatefulWidget {
  const AcademicPreview(this.db, {super.key});
  final Campus db;

  @override
  State<AcademicPreview> createState() => _AcademicPreviewState();
}

class _AcademicPreviewState extends State<AcademicPreview> {
  int tab = 0;
  int scheduleDay = weekIndex(DateTime.now());
  static const faTabs = ['خانه', 'برنامهٔ هفتگی', 'دروس', 'فعالیت‌ها', 'تقویم'];

  @override
  Widget build(BuildContext context) {
    final db = widget.db;
    return ListenableBuilder(
      listenable: db,
      builder: (context, _) {
        final titles = db.english ? const ['Home', 'Schedule', 'Courses', 'Activities', 'Calendar'] : faTabs;
        return Scaffold(
        appBar: Header(tab == 0 ? (db.english ? 'Hello, ${db.name}' : 'سلام، ${db.name}') : titles[tab], tab == 0 ? (db.english ? MaterialLocalizations.of(context).formatFullDate(DateTime.now()) : dateLabel(DateTime.now())) : db.term,
          actions: [IconButton(tooltip: db.english ? 'Profile and settings' : 'پروفایل و تنظیمات', icon: const Icon(Icons.person_outline), onPressed: () => page(context, ProfilePage(db)))]),
        body: IndexedStack(key: ValueKey(db.term), index: tab, children: [
          Dashboard(db, openSchedule: () => setState(() => tab = 1),
            openActivities: () => setState(() => tab = 3)),
          Timetable(db, day: scheduleDay, onDayChanged: (day) => setState(() => scheduleDay = day)),
          Courses(db),
          Feed([
            if (db.items.isEmpty) Blank(db.english ? 'No activities yet.' : 'هنوز فعالیتی ثبت نشده است.'),
            for (final item in db.items) ActivityCard(db, item),
          ]),
          CampusCalendar(db),
        ]),
        floatingActionButton: tab == 0 || tab == 4 ? null : FloatingActionButton(
          tooltip: (db.english ? ['', 'Add session', 'Add course', 'Add activity'] : ['', 'ثبت جلسه', 'ثبت درس', 'ثبت فعالیت'])[tab],
          onPressed: () => page(context, tab == 3
              ? ActivityForm(db)
              : AcademicForm(db, session: tab == 1, initialDay: scheduleDay)),
          child: const Icon(Icons.add),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: [
            for (var i = 0; i < titles.length; i++)
              NavigationDestination(icon: Icon(const [Icons.home_outlined, Icons.schedule, Icons.school_outlined, Icons.task_alt, Icons.calendar_month][i]), label: titles[i]),
          ],
        ),
      ); },
    );
  }
}

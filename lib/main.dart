import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/campus.dart';
import 'ui/academic.dart';
import 'ui/activities.dart';
import 'ui/shared.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = Campus(await SharedPreferences.getInstance())..load();
  runApp(CampusApp(db));
}

class CampusApp extends StatelessWidget {
  const CampusApp(this.db, {super.key});
  final Campus db;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: student,
        debugShowCheckedModeBanner: false,
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: campusTheme(false),
        darkTheme: campusTheme(true),
        home: AcademicPreview(db),
      );
}

// First teaching build: only the academic sections are connected.
class AcademicPreview extends StatefulWidget {
  const AcademicPreview(this.db, {super.key});
  final Campus db;

  @override
  State<AcademicPreview> createState() => _AcademicPreviewState();
}

class _AcademicPreviewState extends State<AcademicPreview> {
  int tab = 0;
  static const titles = ['دروس', 'برنامهٔ هفتگی', 'فعالیت‌ها'];

  @override
  Widget build(BuildContext context) {
    final db = widget.db;
    return ListenableBuilder(
      listenable: db,
      builder: (context, _) => Scaffold(
        appBar: Header(titles[tab], db.term),
        body: IndexedStack(index: tab, children: [
          Courses(db),
          Timetable(db),
          Feed([
            if (db.items.isEmpty) const Blank('هنوز فعالیتی ثبت نشده است.'),
            for (final item in db.items) ActivityCard(db, item),
          ]),
        ]),
        floatingActionButton: FloatingActionButton(
          tooltip: ['ثبت درس', 'ثبت جلسه', 'ثبت فعالیت'][tab],
          onPressed: () => page(context, tab == 2
              ? ActivityForm(db)
              : AcademicForm(db, session: tab == 1)),
          child: const Icon(Icons.add),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.school_outlined), label: 'دروس'),
            NavigationDestination(icon: Icon(Icons.schedule), label: 'برنامهٔ هفتگی'),
            NavigationDestination(icon: Icon(Icons.task_alt), label: 'فعالیت‌ها'),
          ],
        ),
      ),
    );
  }
}

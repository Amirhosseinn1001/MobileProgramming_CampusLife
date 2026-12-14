import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const student = '403106721';
const weekdays = ['شنبه','یکشنبه','دوشنبه','سه‌شنبه','چهارشنبه','پنجشنبه','جمعه'];
int weekIndex(DateTime day) => (day.weekday + 1) % 7;
String uid() => DateTime.now().microsecondsSinceEpoch.toString();
enum Kind { assignment('تمرین'), project('فاز پروژه'), exam('آزمون'), quiz('کوییز'), event('رویداد'); const Kind(this.label); final String label; }
typedef RowData = Map<String, dynamic>;
class Course {
  Course(this.id,this.title,this.teacher,this.code,this.credits,this.color);
  final String id,title,teacher,code; final int credits,color;
  RowData json()=>{'id':id,'title':title,'teacher':teacher,'code':code,'credits':credits,'color':color};
  factory Course.read(RowData j)=>Course(j['id'],j['title'],j['teacher'],j['code'],j['credits'],j['color']);
}
class Session {
  Session(this.course,this.day,this.start,this.end,this.room);
  final String course,room; final int day,start,end;
  RowData json()=>{'course':course,'day':day,'start':start,'end':end,'room':room};
  factory Session.read(RowData j)=>Session(j['course'],j['day'],j['start'],j['end'],j['room']);
}
class Activity {
  Activity(this.kind,this.course,this.title,this.date,{this.poster='',this.note='',this.location='',this.steps=const [],Set<int>? checked,this.done=false,this.progress=0,DateTime? extension, List<DateTime>? history, String? projectId, this.projectTitle=''}) : checked=checked??{}, extensions=history??[if(extension!=null) extension], projectId=kind==Kind.project ? (projectId??uid()) : '';
  final String projectId, projectTitle;
  String get groupTitle => projectTitle.isEmpty ? title : projectTitle;
  final List<DateTime> extensions;
  DateTime? get extension => extensions.lastOrNull;
  void extendTo(DateTime next) {
    if (!next.isAfter(due)) throw ArgumentError('موعد جدید باید بعد از موعد فعلی باشد.');
    extensions.add(next);
  }
  final Kind kind; final String course; String title,note,location,poster; DateTime date;
  final List<String> steps; final Set<int> checked; bool done; int progress;
  DateTime get due=>extension??date;
  double get fraction=>done?1:steps.isEmpty?progress/100:checked.length/steps.length;
  String status(DateTime now)=>done?'تکمیل‌شده':now.isAfter(due)?'موعد گذشته':extension!=null?'تمدیدشده':fraction>0?'در حال انجام':'شروع‌نشده';
  RowData json()=>{'kind':kind.name,if(poster.isNotEmpty)'poster':poster,'course':course,'title':title,'date':date.toIso8601String(),'note':note,'location':location,'steps':steps,'checked':checked.toList(),'done':done,'progress':progress,'projectId':projectId,'projectTitle':projectTitle,'extensions':extensions.map((d)=>d.toIso8601String()).toList(),'extension':extension?.toIso8601String()};
  factory Activity.read(RowData j)=>Activity(Kind.values.byName(j['kind']),j['course'],j['title'],DateTime.parse(j['date']),poster:j['poster']??'',note:j['note'],location:j['location'],steps:List<String>.from(j['steps']),checked:Set<int>.from(j['checked']),done:j['done'],progress:j['progress'],projectId:j['projectId'],projectTitle:j['projectTitle']??'',history:(j['extensions'] as List?)?.cast<String>().map(DateTime.parse).toList(),extension:DateTime.tryParse(j['extension']??''));
}
class Campus extends ChangeNotifier {
  final SharedPreferences prefs; Campus(this.prefs);
  String name='حسین احمدی', term='نیم‌سال اول ۱۴۰۵', theme='system'; bool welcome=true;
  int weekStart = 0;
  List<int> get orderedDays => List.generate(7, (i) => (weekStart+i)%7);
  int columnOf(DateTime d) => (weekIndex(d)-weekStart)%7;
  String language = 'fa';
  bool get english => language == 'en';
  int reminderMinutes = 0; // Zero keeps reminders opt-in for older installs.
  String major = '', faculty = '';
  List<Course> courses=[]; List<Activity> items=[]; List<Session> sessions=[]; List<RowData> archive=[];
  String courseName(String id)=>courses.where((c)=>c.id==id).firstOrNull?.title??'شخصی / دانشگاهی';
  List<Activity> get upcoming=>items.where((a)=>!a.done).toList()..sort((a,b)=>a.due.compareTo(b.due));
  List<Session> schedule(int day)=>sessions.where((s)=>s.day==day).toList()..sort((a,b)=>a.start.compareTo(b.start));
  RowData snapshot()=>{'version':1,'weekStart':weekStart,'language':language,'reminderMinutes':reminderMinutes,'name':name,'major':major,'faculty':faculty,'term':term,'theme':theme,'welcome':welcome,'courses':courses.map((e)=>e.json()).toList(),'items':items.map((e)=>e.json()).toList(),'sessions':sessions.map((e)=>e.json()).toList(),'archive':archive};
  void restore(RowData j){
    if(j['version']!=1) throw const FormatException('نسخه نامعتبر');
    final c=(j['courses'] as List).map((x)=>Course.read(x)).toList(); final a=(j['items'] as List).map((x)=>Activity.read(x)).toList(); final s=(j['sessions'] as List).map((x)=>Session.read(x)).toList();
    final history=List<RowData>.from(j['archive']); final String t=j['term'],n=j['name'],m=j['theme']; final bool w=j['welcome'];
    if(!['system','dark','light'].contains(m)||s.any((v)=>v.day<0||v.day>6||v.start<0||v.end>1440||v.start>=v.end)||a.any((v)=>v.progress<0||v.progress>100||v.checked.any((i)=>i<0||i>=v.steps.length))) throw const FormatException('داده نامعتبر');
    final start = j['weekStart'];
    weekStart = start is int && start >= 0 && start < 7 ? start : 0;
    language = j['language'] == 'en' ? 'en' : 'fa';
    reminderMinutes = j['reminderMinutes'] as int? ?? 0;
    major=j['major'] as String? ?? ''; faculty=j['faculty'] as String? ?? '';
    courses=c;items=a;sessions=s;archive=history;term=t;name=n;theme=m;welcome=w;
  }
  Future<void> save() async { final data=jsonEncode(snapshot());notifyListeners();if(!await prefs.setString('campus.v1',data))throw StateError('ذخیره ناموفق'); }
  Future<void> nextTerm(String title) async {
    final next = title.trim();
    if (next.isEmpty || next == term || archive.any((t) => t['term'] == next)) {
      throw const FormatException('نام ترم باید غیرخالی و غیرتکراری باشد.');
    }
    final current = snapshot();
    final previous = {for (final key in ['term', 'courses', 'sessions', 'items']) key: current[key]};
    final updated = {...current, 'term': next, 'courses': [], 'sessions': [], 'items': [], 'archive': [previous, ...archive]};
    if (!await prefs.setString('campus.v1', jsonEncode(updated))) throw StateError('ذخیره ناموفق');
    restore(updated);
    notifyListeners();
  }
  void load(){final raw=prefs.getString('campus.v1');if(raw!=null){restore(jsonDecode(raw));return;}
    courses=[Course('ds','ساختمان داده‌ها','دکتر محمدی','CE204',3,0xff2563eb),Course('os','سیستم‌های عامل','دکتر حسینی','CE302',3,0xff7c3aed),Course('db','پایگاه داده‌ها','دکتر کریمی','CE304',3,0xff059669),Course('net','شبکه‌های کامپیوتری','مهندس اکبری','CE401',3,0xffea580c)];
    sessions=[for(final d in [0,2])Session('ds',d,480,600,'کلاس ۱۰۲'),for(final d in [2,4])Session('os',d,810,930,'کلاس ۲۰۴'),for(final d in [1,3])Session('db',d,600,720,'کلاس ۱۰۱'),Session('net',3,840,960,'کلاس ۳۰۳')];
    final now=DateTime.now();DateTime after(int d,int h)=>DateTime(now.year,now.month,now.day+d,h, h==23?59:0);
    items=[Activity(Kind.assignment,'ds','تمرین ۳: درخت جستجو و AVL',after(1,23),extension:after(3,23),steps:['درج و حذف در BST','پیمایش درخت','چرخش‌های AVL'],checked:{0,1}),Activity(Kind.exam,'os','میان‌ترم سیستم‌های عامل',after(5,9),location:'تالار ۲',note:'فصل‌های ۱ تا ۴',progress:40),Activity(Kind.project,'ds','ساختار جستجو • فاز اول',after(7,23),steps:['طراحی ساختار','پیاده‌سازی','آزمایش']),Activity(Kind.event,'','نشست انجمن علمی',after(0,16),location:'دانشکده کامپیوتر')];
  }
}

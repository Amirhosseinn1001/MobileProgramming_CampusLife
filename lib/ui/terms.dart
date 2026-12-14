import 'package:flutter/material.dart';
import '../data/campus.dart';
import 'shared.dart';
import 'ui_text.dart';

class TermsPage extends StatefulWidget {
  const TermsPage(this.db,{super.key}); final Campus db;
  @override State<TermsPage> createState()=>_TermsPageState();
}
class _TermsPageState extends State<TermsPage> {
  bool busy=false;
  Future<void> startTerm() async {
    final db=widget.db,t=UiText(context);
    final title=await ask(context,t('نام ترم جدید','New term name'));
    if(!mounted||title==null)return;
    final ok=await confirm(context,t('«${db.term}» بایگانی شود و «$title» بدون درس و فعالیت شروع شود؟','Archive ${db.term} as read-only and start $title with no courses or activities?'));
    if(!mounted||!ok)return;
    setState(()=>busy=true);
    try {await db.nextTerm(title);} catch(e){if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e is FormatException?t('نام ترم باید غیرخالی و غیرتکراری باشد.','Enter a unique, non-empty term name.'):t('ذخیره نشد؛ ترم فعلی تغییر نکرد.','Save failed. Your current term has not changed.'))));} finally {if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext c){final db=widget.db,t=UiText(c);return Scaffold(appBar:Header(t('مدیریت ترم‌ها','Manage terms'),'${t('ترم جاری','Current term')}: ${db.term}'),body:Feed([
    Panel(child:Column(children:[Section(db.term),Text(t('با شروع ترم جدید، درس‌ها، کلاس‌ها و فعالیت‌های این ترم در آرشیو می‌مانند.','Starting a new term keeps these courses, sessions and activities in the archive.')),FilledButton(onPressed:busy?null:startTerm,child:Text(t('شروع ترم جدید','Start new term')))])),Section(t('آرشیو ترم‌ها','Term archive')),if(db.archive.isEmpty)Blank(t('هنوز ترمی بایگانی نشده است.','No archived terms yet.')),for(final r in db.archive)Panel(child:ListTile(title:Text(r['term']),subtitle:Text(t('مشاهدهٔ سوابق','View records')),onTap:()=>page(c,ArchivedTerm(r))))]));}
}
class ArchivedTerm extends StatelessWidget {
  const ArchivedTerm(this.record,{super.key}); final RowData record;
  @override Widget build(BuildContext c){final t=UiText(c);
    final courses=(record['courses'] as List).cast<RowData>().map(Course.read).toList(),names={for(final v in courses)v.id:v.title};
    final sessions=(record['sessions'] as List).cast<RowData>().map(Session.read).toList()..sort((a,b)=>a.day!=b.day?a.day.compareTo(b.day):a.start.compareTo(b.start));
    final items=(record['items'] as List).cast<RowData>().map(Activity.read);
    String when(DateTime d)=>'${t.date(d)} • ${t.time(d.hour*60+d.minute)}';
    return Scaffold(appBar:Header(record['term'],t('آرشیو • فقط‌خواندنی','Archive • Read only')),body:Feed([Section(t('دروس','Courses')),if(courses.isEmpty)Blank(t('درسی ثبت نشده است.','No courses.')),for(final v in courses)ListTile(title:Text(v.title),subtitle:Text('${v.teacher} • ${t.number(v.credits)} ${t('واحد','credits')} • ${v.code}')),Section(t('کلاس‌های هفتگی','Weekly sessions')),if(sessions.isEmpty)Blank(t('کلاسی ثبت نشده است.','No sessions.')),for(final s in sessions)ListTile(title:Text(names[s.course]??t('درس','Course')),subtitle:Text('${t.day(s.day)} • ${t.time(s.start)} – ${t.time(s.end)} • ${s.room}')),Section(t('فعالیت‌ها','Activities')),if(items.isEmpty)Blank(t('فعالیتی ثبت نشده است.','No activities.')),for(final a in items)ExpansionTile(title:Text(a.title),subtitle:Text('${t(a.kind.label,a.kind.name)} • ${names[a.course]??t('مستقل','Independent')} • ${a.done?t('تکمیل‌شده','Completed'):t('ناتمام','Incomplete')}'),children:[ListTile(title:Text('${t('موعد اولیه','Original date')}: ${when(a.date)}')),if(a.kind==Kind.project)ListTile(title:Text('${t('پروژه','Project')}: ${a.groupTitle}')),for(final (i,d) in a.extensions.indexed)ListTile(title:Text('${t('تمدید','Extension')} ${t.number(i+1)}: ${when(d)}')),if(a.location.isNotEmpty)ListTile(title:Text(a.location)),if(a.note.isNotEmpty)ListTile(title:Text(a.note)),ListTile(title:Text('${t('پیشرفت','Progress')}: ${t.number((a.fraction*100).round())}${t('٪','%')}')),for(final (i,s) in a.steps.indexed)ListTile(leading:Icon(a.checked.contains(i)?Icons.check_circle_outline:Icons.circle_outlined),title:Text(s))])]));
  }
}

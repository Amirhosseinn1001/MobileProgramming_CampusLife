import 'package:flutter/material.dart';
import '../data/campus.dart';
import '../data/term_stats.dart';
import 'shared.dart';
import 'ui_text.dart';

class StatsPage extends StatelessWidget {
  const StatsPage(this.db, {super.key});
  final Campus db;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable:db,builder:(context,_) {
    final t=UiText(context);
    final stats=TermStats(db,DateTime.now());
    Widget metric(String label, String value) => Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Row(children:[Expanded(child:Text(label)),Text(value,style:const TextStyle(fontWeight:FontWeight.bold))]));
    Widget meter(String title,double fraction)=>Column(children:[metric(title,'${t.number((fraction*100).round())}${t('٪','%')}'),LinearProgressIndicator(value:fraction,minHeight:7,borderRadius:BorderRadius.circular(6)),const SizedBox(height:10)]);
    final h=t.number(stats.weeklyMinutes~/60), m=t.number(stats.weeklyMinutes%60);
    return Scaffold(appBar:Header(t('آمار عملکرد تحصیلی','Academic progress'),db.term),body:Feed([
      Panel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        if(stats.total==0) Text(t('هنوز فعالیت درسی ثبت نشده است.','No coursework yet.')) else ...[
          meter(t('درصد تکمیل','Completion'),stats.completion),
          metric(t('تکمیل‌شده','Completed'),t.number(stats.completed)),
          metric(t('باقی‌مانده','Remaining'),t.number(stats.remaining)),
          metric(t('از این تعداد، موعد گذشته','Overdue among remaining'),t.number(stats.overdue)),
          Text(t('هر فاز پروژه یک فعالیت است. رویدادها در آمار درسی نیستند.','Each phase counts separately. Events are excluded.'),style:Theme.of(context).textTheme.bodySmall),
        ],
        const Divider(),metric(t('کلاس در هفته','Weekly classes'),t('$h ساعت و $m دقیقه','${h}h ${m}m')),
      ])),
      if(db.courses.isNotEmpty) Panel(child:Column(children:[Section(t('تعداد تمرین‌های هر درس','Assignments by course')),for(final c in db.courses) metric(c.title,t.number(stats.assignments[c.id]??0))])),
      Section(t('پیشرفت پروژه‌ها','Project progress')),
      if(stats.projects.isEmpty) Blank(t('پروژه‌ای ثبت نشده است.','No projects yet.')),
      for(final phases in stats.projects.values) Panel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        meter(phases.first.groupTitle,TermStats.progress(phases)),
        Text('${db.courseName(phases.first.course)} • ${t.number(phases.length)} ${t('فاز، با وزن برابر','equally weighted phase(s)')}'),
      ])),
    ]));
  });
}

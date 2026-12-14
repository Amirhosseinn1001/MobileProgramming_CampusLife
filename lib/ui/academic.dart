import 'package:flutter/material.dart';
import '../data/campus.dart';
import 'activities.dart';
import 'shared.dart';
import 'ui_text.dart';

class Courses extends StatefulWidget {
  const Courses(this.db,{super.key}); final Campus db;
  @override State<Courses> createState()=>_CoursesState();
}
class _CoursesState extends State<Courses> {
  String query=''; int filter=0;
  @override Widget build(BuildContext c){
    final db=widget.db,t=UiText(c);
    final list=db.courses.where((v)=>'${v.title} ${v.teacher} ${v.code}'.toLowerCase().contains(query) && (filter==0 || filter==1 && db.sessions.any((s)=>s.course==v.id && (s.day==0||s.day==2)) || filter==2 && db.items.any((a)=>a.course==v.id&&a.kind==Kind.project)));
    return Feed([TextField(decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:t('جستجوی درس…','Search courses…')),onChanged:(v)=>setState(()=>query=v.trim().toLowerCase())),
      Wrap(spacing:8,children:[for(final (i,label) in [t('همه','All'),t('شنبه/دوشنبه','Saturday/Monday'),t('دارای پروژه','With projects')].indexed) ChoiceChip(label:Text(label),selected:filter==i,onSelected:(_)=>setState(()=>filter=i))]),
      if(list.isEmpty) Blank(t('درسی یافت نشد. با دکمهٔ + یک درس اضافه کنید.','No matching courses. Use + to add a course.')),
      for(final v in list) Panel(onTap:()=>page(c,CourseDetails(db,v)),child:ListTile(contentPadding:EdgeInsets.zero,leading:Container(width:5,height:52,color:Color(v.color)),title:Text(v.title),subtitle:Text('${v.teacher}\n${t.number(db.items.where((a)=>a.course==v.id).length)} ${t('فعالیت','activities')}'),trailing:Text('${t.number(v.credits)} ${t('واحد','credits')}')))]);
  }
}
class CourseDetails extends StatefulWidget {
  const CourseDetails(this.db,this.course,{super.key}); final Campus db; final Course course;
  @override State<CourseDetails> createState()=>_Details();
}
class _Details extends State<CourseDetails> {
  int tab=0;
  static const kinds=[Kind.assignment,Kind.assignment,Kind.project,Kind.exam];
  @override Widget build(BuildContext c){final t=UiText(c),db=widget.db,v=widget.course;
    return DefaultTabController(length:4,child:ListenableBuilder(listenable:db,builder:(_,__){
      final items=db.items.where((a)=>a.course==v.id&&(tab==0||a.kind==kinds[tab]||tab==3&&a.kind==Kind.quiz));
      return Scaffold(appBar:Header(v.title,'${t('کد درس','Course code')} ${v.code} • ${v.teacher}'),body:Column(children:[TabBar(isScrollable:true,tabAlignment:TabAlignment.start,onTap:(i)=>setState(()=>tab=i),tabs:[for(final l in [t('نمای کلی','Overview'),t('تمرین‌ها','Assignments'),t('پروژه‌ها','Projects'),t('آزمون‌ها','Tests')])Tab(text:l)]),Expanded(child:Feed(key:PageStorageKey('${v.id}_$tab'),[if(tab==0)for(final s in db.sessions.where((s)=>s.course==v.id))SessionCard(db,s,open:false),if(items.isEmpty)Blank(t('فعالیتی در این بخش ثبت نشده است.','No activities in this section.')),for(final a in items)ActivityCard(db,a)]))]),floatingActionButton:FloatingActionButton(tooltip:t('ثبت فعالیت درسی','Add course activity'),onPressed:()=>page(c,ActivityForm(db,course:v.id,kind:kinds[tab])),child:const Icon(Icons.add)));
    }));
  }
}
class SessionCard extends StatelessWidget {
  const SessionCard(this.db,this.s,{super.key,this.open=true});final Campus db; final Session s; final bool open;
  @override Widget build(BuildContext c){final t=UiText(c),v=db.courses.firstWhere((v)=>v.id==s.course);return Panel(onTap:open?()=>page(c,CourseDetails(db,v)):null,child:Row(children:[Container(width:5,height:46,color:Color(v.color)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(v.title,style:const TextStyle(fontWeight:FontWeight.bold)),Text('${s.room} • ${v.teacher}')])),Column(children:[Text(t.day(s.day)),Text('${t.time(s.start)} – ${t.time(s.end)}',textDirection:TextDirection.ltr,style:Theme.of(c).textTheme.bodySmall)])]));}
}
class Timetable extends StatefulWidget {
  const Timetable(this.db,{super.key});final Campus db; @override State<Timetable> createState()=>_Timetable();
}
class _Timetable extends State<Timetable> {
  int day=weekIndex(DateTime.now());
  @override Widget build(BuildContext c){final t=UiText(c),list=widget.db.schedule(day);return Feed([Wrap(spacing:5,children:[for(int i=0;i<7;i++) ChoiceChip(label:Text(t.day(i)),selected:day==i,onSelected:(_)=>setState(()=>day=i))]),const SizedBox(height:12),if(list.isEmpty)Blank(t('در این روز کلاسی ندارید.','No classes on this day.')),for(final s in list)SessionCard(widget.db,s)]);}
}
class AcademicForm extends StatefulWidget {
  const AcademicForm(this.db,{super.key,required this.session});final Campus db;final bool session;
  @override State<AcademicForm> createState()=>_Form();
}
class _Form extends State<AcademicForm> {
  final key=GlobalKey<FormState>(); String title='',teacher='',code='',room='',error='';String? course;int credits=3,day=0,start=480,end=600,color=0xff2563eb;
  @override void initState(){super.initState();course=widget.db.courses.firstOrNull?.id;}
  @override Widget build(BuildContext c){final t=UiText(c),db=widget.db;
    Widget field(String label,ValueChanged<String> change)=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(decoration:InputDecoration(labelText:label),onChanged:change,validator:(v)=>(v??'').trim().isEmpty?t('این فیلد الزامی است','This field is required'):null));
    return Scaffold(appBar:Header(widget.session?t('جلسهٔ هفتگی جدید','New weekly session'):t('درس جدید','New course'),db.term),body:Form(key:key,child:Feed([
      if(!widget.session)...[field(t('نام درس','Course name'),(v)=>title=v),field(t('کد درس','Course code'),(v)=>code=v),field(t('استاد','Instructor'),(v)=>teacher=v),DropdownButtonFormField<int>(decoration:InputDecoration(labelText:t('تعداد واحد','Credits')),value:credits,items:[for(int i=1;i<=6;i++)DropdownMenuItem(value:i,child:Text(t.number(i)))],onChanged:(v)=>setState(()=>credits=v!)),Wrap(spacing:6,children:[for(final (i,v) in [0xff2563eb,0xff7c3aed,0xff059669,0xffea580c].indexed)ChoiceChip(label:Text([t('آبی','Blue'),t('بنفش','Purple'),t('سبز','Green'),t('نارنجی','Orange')][i]),avatar:CircleAvatar(backgroundColor:Color(v)),selected:v==color,onSelected:(_)=>setState(()=>color=v))])]
      else ...[if(course==null)Blank(t('ابتدا در بخش دروس یک درس بسازید.','Add a course first.')) else DropdownButtonFormField<String>(isExpanded:true,value:course,items:[for(final v in db.courses)DropdownMenuItem(value:v.id,child:Text(v.title,overflow:TextOverflow.ellipsis))],onChanged:(v)=>setState(()=>course=v)),DropdownButtonFormField<int>(value:day,items:[for(int i=0;i<7;i++)DropdownMenuItem(value:i,child:Text(t.day(i)))],onChanged:(v)=>setState(()=>day=v!)),const SizedBox(height:12),field(t('اتاق یا مکان کلاس','Room or location'),(v)=>room=v),for(final first in [true,false])OutlinedButton(onPressed:()async{final n=first?start:end;final moment=await showTimePicker(context:c,initialTime:TimeOfDay(hour:n~/60,minute:n%60));if(moment==null||!mounted)return;final m=moment.hour*60+moment.minute;setState((){if(first){start=m;}else{end=m;}});},child:Text('${first?t('شروع','Start'):t('پایان','End')}: ${t.time(first?start:end)}'))],
      if(error.isNotEmpty)Text(error,style:TextStyle(color:Theme.of(c).colorScheme.error)),FilledButton(onPressed:widget.session&&course==null?null:(){if(!key.currentState!.validate())return;if(widget.session){if(start>=end||db.sessions.any((s)=>s.day==day&&start<s.end&&end>s.start)){setState(()=>error=t('ساعت پایان نامعتبر است یا با جلسهٔ دیگری تداخل دارد.','Check the end time and overlaps with other sessions.'));return;}db.sessions.add(Session(course!,day,start,end,room.trim()));}else{if(db.courses.any((v)=>v.code.toLowerCase()==code.trim().toLowerCase())){setState(()=>error=t('این کد درس تکراری است.','This course code already exists.'));return;}db.courses.add(Course(uid(),title.trim(),teacher.trim(),code.trim(),credits,color));}db.save();Navigator.pop(c);},child:Text(t('ثبت','Save')))
    ])));
  }
}

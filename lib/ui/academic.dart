import 'package:flutter/material.dart';
import '../data/campus.dart';
import 'activities.dart';
import 'shared.dart';

class Courses extends StatefulWidget {const Courses(this.db,{super.key});final Campus db;@override State<Courses> createState()=>_CoursesState();}
class _CoursesState extends State<Courses>{String query='';int filter=0;
 @override Widget build(BuildContext c){final db=widget.db;final list=db.courses.where((v)=>('${v.title} ${v.teacher} ${v.code}'.contains(query))&&(filter==0||filter==1&&db.sessions.any((s)=>s.course==v.id&&(s.day==0||s.day==2))||filter==2&&db.items.any((a)=>a.course==v.id&&a.kind==Kind.project))).toList();return Feed([TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'جستجوی درس...'),onChanged:(v)=>setState(()=>query=v.trim())),Wrap(spacing:8,children:[for(final (i,t) in ['همه','شنبه/دوشنبه','دارای پروژه'].indexed)ChoiceChip(label:Text(t),selected:filter==i,onSelected:(_)=>setState(()=>filter=i))]),if(list.isEmpty)const Blank('درسی یافت نشد. با دکمهٔ + یک درس اضافه کنید.'),for(final v in list)Panel(onTap:()=>page(c,CourseDetails(db,v)),child:Row(children:[Container(height:52,width:5,color:Color(v.color)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(v.title,style:const TextStyle(fontWeight:FontWeight.bold)),Text(v.teacher),Text('${fa(db.items.where((a)=>a.course==v.id).length)} فعالیت',style:Theme.of(c).textTheme.bodySmall)])),Text('${fa(v.credits)} واحد')]))]);}}
class CourseDetails extends StatefulWidget {const CourseDetails(this.db,this.course,{super.key});final Campus db;final Course course;@override State<CourseDetails> createState()=>_DetailState();}
class _DetailState extends State<CourseDetails> {
  int tab = 0;
  static const labels = ['نمای کلی', 'تمرین‌ها', 'پروژه‌ها', 'آزمون‌ها'];
  static const kinds = [Kind.assignment, Kind.assignment, Kind.project, Kind.exam];

  Widget contents(int index) {
    final db = widget.db, id = widget.course.id;
    final items = db.items.where((a) => a.course == id &&
        (index == 0 || a.kind == kinds[index] || index == 3 && a.kind == Kind.quiz));
    return Feed(key: PageStorageKey('${id}_$index'), [
      if (index == 0) for (final s in db.sessions.where((s) => s.course == id)) SessionCard(db, s, open: false),
      if (items.isEmpty) const Blank('فعالیتی در این بخش ثبت نشده است.'),
      for (final item in items) ActivityCard(db, item),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.course;
    return DefaultTabController(length: labels.length, child: ListenableBuilder(
      listenable: widget.db,
      builder: (_, __) => Scaffold(
        appBar: Header(v.title, 'کد درس ${v.code} • ${v.teacher}'),
        body: Column(children: [
          TabBar(isScrollable: true, tabAlignment: TabAlignment.start,
            onTap: (i) => setState(() => tab = i),
            tabs: [for (final label in labels) Tab(text: label)]),
          Expanded(child: IndexedStack(index: tab, children: List.generate(labels.length, contents))),
        ]),
        floatingActionButton: FloatingActionButton(tooltip: 'ثبت فعالیت درسی', child: const Icon(Icons.add),
          onPressed: () => page(context, ActivityForm(widget.db, course: v.id, kind: kinds[tab]))),
      ),
    ));
  }
}
class SessionCard extends StatelessWidget{const SessionCard(this.db,this.s,{super.key,this.open=true});final Campus db;final Session s;final bool open;@override Widget build(BuildContext c){final v=db.courses.firstWhere((v)=>v.id==s.course);return Panel(onTap:open?()=>page(c,CourseDetails(db,v)):null,child:Row(children:[Container(width:5,height:46,color:Color(v.color)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(v.title,style:const TextStyle(fontWeight:FontWeight.bold)),Text('${s.room} • ${v.teacher}',style:Theme.of(c).textTheme.bodySmall)])),Column(children:[Text(weekdays[s.day]),Text('${clock(s.start)} – ${clock(s.end)}',textDirection:TextDirection.ltr,style:TextStyle(color:Theme.of(c).colorScheme.primary,fontSize:12))])]));}}
class Timetable extends StatefulWidget {const Timetable(this.db,{super.key});final Campus db;@override State<Timetable> createState()=>_TimetableState();}
class _TimetableState extends State<Timetable>{int day=weekIndex(DateTime.now());@override Widget build(BuildContext c){final list=widget.db.schedule(day);return Feed([SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[for(final (i,d) in weekdays.indexed)Padding(padding:const EdgeInsets.only(left:5),child:ChoiceChip(label:Text(d),selected:day==i,onSelected:(_)=>setState(()=>day=i)))])),const SizedBox(height:12),if(list.isEmpty)const Blank('در این روز کلاسی ندارید.'),for(final s in list)SessionCard(widget.db,s)]);}}
class AcademicForm extends StatefulWidget{const AcademicForm(this.db,{super.key,required this.session});final Campus db;final bool session;@override State<AcademicForm> createState()=>_AcademicFormState();}
class _AcademicFormState extends State<AcademicForm>{final key=GlobalKey<FormState>();String title='',teacher='',code='',room='';late String? course;int credits=3,day=0,start=480,end=600,color=0xff2563eb;String error='';@override void initState(){super.initState();course=widget.db.courses.firstOrNull?.id;}
 Widget field(String label,ValueChanged<String> set)=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(decoration:InputDecoration(labelText:label),onChanged:set,validator:(v)=>(v??'').trim().isEmpty?'این فیلد الزامی است':null));
 @override Widget build(BuildContext c){final db=widget.db;return Scaffold(appBar:Header(widget.session?'جلسهٔ هفتگی جدید':'درس جدید',db.term),body:Form(key:key,child:Feed([if(!widget.session)...[field('نام درس',(v)=>title=v),field('کد درس',(v)=>code=v),field('استاد',(v)=>teacher=v),DropdownButtonFormField<int>(decoration:const InputDecoration(labelText:'تعداد واحد'),value:credits,items:[for(int i=1;i<=6;i++)DropdownMenuItem(value:i,child:Text(fa(i)))],onChanged:(v)=>setState(()=>credits=v!)),Wrap(spacing:6,children:[for(final (i,v) in [0xff2563eb,0xff7c3aed,0xff059669,0xffea580c].indexed)ChoiceChip(label:Text(['آبی','بنفش','سبز','نارنجی'][i]),avatar:CircleAvatar(backgroundColor:Color(v)),selected:v==color,onSelected:(_)=>setState(()=>color=v))]) ]else ...[if(course==null)const Blank('ابتدا در بخش دروس یک درس بسازید.') else DropdownButtonFormField<String>(value:course,items:[for(final v in db.courses)DropdownMenuItem(value:v.id,child:Text(v.title))],onChanged:(v)=>setState(()=>course=v)),DropdownButtonFormField<int>(value:day,items:[for(final (i,d) in weekdays.indexed)DropdownMenuItem(value:i,child:Text(d))],onChanged:(v)=>setState(()=>day=v!)),const SizedBox(height:12),field('اتاق یا مکان کلاس',(v)=>room=v),for(final first in [true,false])OutlinedButton(onPressed:()async{final n=first?start:end;final t=await showTimePicker(context:c,initialTime:TimeOfDay(hour:n~/60,minute:n%60));if(t!=null)setState((){if(first){start=t.hour*60+t.minute;}else{end=t.hour*60+t.minute;}});},child:Text('${first?'شروع':'پایان'}: ${clock(first?start:end)}'))],if(error.isNotEmpty)Text(error,style:TextStyle(color:Theme.of(c).colorScheme.error)),FilledButton(onPressed:widget.session&&course==null?null:(){if(!key.currentState!.validate())return;if(widget.session){if(start>=end||db.sessions.any((s)=>s.day==day&&start<s.end&&end>s.start)){setState(()=>error='ساعت پایان نامعتبر است یا با جلسهٔ دیگری تداخل دارد.');return;}db.sessions.add(Session(course!,day,start,end,room.trim()));}else{if(db.courses.any((v)=>v.code==code.trim())){setState(()=>error='این کد درس تکراری است.');return;}db.courses.add(Course(uid(),title.trim(),teacher.trim(),code.trim(),credits,color));}db.save();Navigator.pop(c);},child:const Text('ثبت'))])));}}

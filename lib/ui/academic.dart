import 'package:flutter/material.dart';
import '../data/campus.dart';
import 'activities.dart';
import 'shared.dart';
import 'compact_choice.dart';
import 'undo.dart';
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
  static const kinds = <List<Kind>>[
    Kind.values,
    [Kind.assignment],
    [Kind.project],
    [Kind.exam, Kind.quiz],
  ];
  @override Widget build(BuildContext c){final t=UiText(c),db=widget.db,v=widget.course;
    return DefaultTabController(length:4,child:ListenableBuilder(listenable:db,builder:(_,__){
      final items=db.items.where((a)=>a.course==v.id&&kinds[tab].contains(a.kind));
      return Scaffold(appBar:Header(v.title,'${t('کد درس','Course code')} ${v.code} • ${v.teacher}'),body:Column(children:[TabBar(isScrollable:true,tabAlignment:TabAlignment.start,onTap:(i)=>setState(()=>tab=i),tabs:[for(final l in [t('نمای کلی','Overview'),t('تمرین‌ها','Assignments'),t('پروژه‌ها','Projects'),t('آزمون‌ها','Tests')])Tab(text:l)]),Expanded(child:Feed(key:PageStorageKey('${v.id}_$tab'),[if(tab==0)for(final s in db.sessions.where((s)=>s.course==v.id))SessionCard(db,s,open:false),if(items.isEmpty)Blank(t('فعالیتی در این بخش ثبت نشده است.','No activities in this section.')),for(final a in items)ActivityCard(db,a)]))]),floatingActionButton:FloatingActionButton(tooltip:t('ثبت فعالیت درسی','Add course activity'),onPressed:()=>page(c,ActivityForm(db,course:v.id,kind:kinds[tab].first,allowedKinds:kinds[tab])),child:const Icon(Icons.add)));
    }));
  }
}
class SessionCard extends StatelessWidget {
  const SessionCard(this.db,this.s,{super.key,this.open=true,this.manage=false});
  final Campus db; final Session s; final bool open, manage;

  Widget _menu(BuildContext c, Course course) {
    final t = UiText(c);
    return PopupMenuButton<String>(
      tooltip: t('گزینه‌های کلاس', 'Class options'),
      icon: const Icon(Icons.more_vert),
      itemBuilder: (_) => [
        PopupMenuItem(value: 'edit', child: Text(t('ویرایش کلاس', 'Edit class'))),
        PopupMenuItem(value: 'delete', child: Text(t('حذف کلاس', 'Delete class'))),
      ],
      onSelected: (action) async {
        if (action == 'edit') {
          page(c, AcademicForm(db, session: true, original: s));
          return;
        }
        final slot = '${course.title} • ${t.day(s.day)} • ${t.time(s.start)}';
        final ok = await confirm(c, t(
          'این کلاس از برنامهٔ هفتگی حذف شود؟\n$slot\nدرس و فعالیت‌های آن باقی می‌مانند.',
          'Remove this weekly class?\n$slot\nThe course and its activities will stay.',
        ));
        if (ok && c.mounted) await deleteWithUndo(c,db,db.sessions,s,t('کلاس حذف شد.','Class deleted.'));
      },
    );
  }
  @override Widget build(BuildContext c){final t=UiText(c),v=db.courses.firstWhere((v)=>v.id==s.course);return Panel(onTap:open?()=>page(c,CourseDetails(db,v)):null,child:Row(children:[Container(width:5,height:46,color:Color(v.color)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(v.title,style:const TextStyle(fontWeight:FontWeight.bold)),Text('${s.room} • ${v.teacher}')])),Column(children:[Text(t.day(s.day)),Text('${t.time(s.start)} – ${t.time(s.end)}',textDirection:TextDirection.ltr,style:Theme.of(c).textTheme.bodySmall)]),if(manage)_menu(c,v)]));}
}
class Timetable extends StatelessWidget {
  const Timetable(this.db, {super.key, required this.day, required this.onDayChanged});
  final Campus db;
  final int day;
  final ValueChanged<int> onDayChanged;

  @override
  Widget build(BuildContext c) {
    final t = UiText(c), list = db.schedule(day);
    return Feed([
      Wrap(spacing: 5, children: [
        for (final i in db.orderedDays)
          ChoiceChip(label: Text(t.day(i)), selected: day == i,
              onSelected: (_) => onDayChanged(i)),
      ]),
      const SizedBox(height: 12),
      if (list.isEmpty) Blank(t('در این روز کلاسی ندارید.', 'No classes on this day.')),
      for (final s in list) SessionCard(db, s, manage: true),
    ]);
  }
}
class AcademicForm extends StatefulWidget {
  const AcademicForm(this.db,{super.key,required this.session,this.initialDay=0,this.original});
  final Campus db;
  final bool session;
  final int initialDay;
  final Session? original;
  @override State<AcademicForm> createState()=>_Form();
}
class _Form extends State<AcademicForm> {
  final key=GlobalKey<FormState>(); String title='',teacher='',code='',room='',error='';String? course;int credits=3,day=0,start=480,end=600,color=0xff2563eb;
  @override
  void initState() {
    super.initState();
    final s = widget.original;
    course = s?.course ?? widget.db.courses.firstOrNull?.id;
    day = s?.day ?? widget.initialDay;
    if (s != null) {
      start = s.start;
      end = s.end;
      room = s.room;
    }
  }
  @override Widget build(BuildContext c){final t=UiText(c),db=widget.db;
    Widget field(String label,ValueChanged<String> change,{String initial=''})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(initialValue:initial,decoration:InputDecoration(labelText:label),onChanged:change,validator:(v)=>(v??'').trim().isEmpty?t('این فیلد الزامی است','This field is required'):null));
    return Scaffold(appBar:Header(widget.original!=null?t('ویرایش کلاس','Edit class'):widget.session?t('جلسهٔ هفتگی جدید','New weekly session'):t('درس جدید','New course'),db.term),body:Form(key:key,child:Feed([
      if(!widget.session)...[field(t('نام درس','Course name'),(v)=>title=v),field(t('کد درس','Course code'),(v)=>code=v),field(t('استاد','Instructor'),(v)=>teacher=v),
        Align(alignment: AlignmentDirectional.centerStart, child: CompactChoice<int>(
          label: t('تعداد واحد', 'Credits'), value: credits,
          choices: {for (int i = 1; i <= 6; i++) i: t.number(i)},
          onChanged: (v) => setState(() => credits = v),
        )),Wrap(spacing:6,children:[for(final (i,v) in [0xff2563eb,0xff7c3aed,0xff059669,0xffea580c].indexed)ChoiceChip(label:Text([t('آبی','Blue'),t('بنفش','Purple'),t('سبز','Green'),t('نارنجی','Orange')][i]),avatar:CircleAvatar(backgroundColor:Color(v)),selected:v==color,onSelected:(_)=>setState(()=>color=v))])]
      else ...[if(course==null)Blank(t('ابتدا در بخش دروس یک درس بسازید.','Add a course first.')) else Wrap(spacing: 8, runSpacing: 4, children: [
        CompactChoice<String>(
          label: t('درس', 'Course'), value: course!,
          choices: {for (final v in db.courses) v.id: v.title},
          onChanged: (v) => setState(() => course = v),
        ),
        CompactChoice<int>(
          label: t('روز', 'Day'), value: day,
          choices: {for (final i in db.orderedDays) i: t.day(i)},
          onChanged: (v) => setState(() => day = v),
        ),
      ]),const SizedBox(height:12),field(t('اتاق یا مکان کلاس','Room or location'),(v)=>room=v,initial:room),for(final first in [true,false])OutlinedButton(onPressed:()async{final n=first?start:end;final moment=await showTimePicker(context:c,initialTime:TimeOfDay(hour:n~/60,minute:n%60));if(moment==null||!mounted)return;final m=moment.hour*60+moment.minute;setState((){if(first){start=m;}else{end=m;}});},child:Text('${first?t('شروع','Start'):t('پایان','End')}: ${t.time(first?start:end)}'))],
      if(error.isNotEmpty)Text(error,style:TextStyle(color:Theme.of(c).colorScheme.error)),FilledButton(onPressed:widget.session&&course==null?null:(){if(!key.currentState!.validate())return;if(widget.session){
        final old = widget.original;
        final overlaps = db.sessions.any((s) => !identical(s, old) &&
            s.day == day && start < s.end && end > s.start);
        if (start >= end || overlaps) {
          setState(() => error = t('ساعت پایان نامعتبر است یا با جلسهٔ دیگری تداخل دارد.', 'Check the end time and overlaps with other sessions.'));
          return;
        }
        final updated = Session(course!, day, start, end, room.trim());
        if (old == null) {
          db.sessions.add(updated);
        } else {
          final index = db.sessions.indexOf(old);
          if (index < 0) return;
          db.sessions[index] = updated;
        }
      }else{if(db.courses.any((v)=>v.code.toLowerCase()==code.trim().toLowerCase())){setState(()=>error=t('این کد درس تکراری است.','This course code already exists.'));return;}db.courses.add(Course(uid(),title.trim(),teacher.trim(),code.trim(),credits,color));}db.save();Navigator.pop(c);},child:Text(t('ثبت','Save')))
    ])));
  }
}

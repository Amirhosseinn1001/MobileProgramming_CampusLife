import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../data/campus.dart';
import 'shared.dart';
import 'solar_picker.dart';

extension _ActivityText on Campus {
  String t(String persian, String en) => english ? en : persian;
  String number(int n) => english ? '$n' : fa(n);
  String kindText(Kind k) => english ? const {Kind.assignment:'Assignment',Kind.project:'Project phase',Kind.quiz:'Quiz',Kind.exam:'Exam',Kind.event:'Event'}[k]! : k.label;
  String when(DateTime d) {
    if (!english) return '${dateLabel(d)} • ${at(d)}';
    final j = Jalali.fromDateTime(d);
    return '${j.day} ${solarMonths[j.month-1]} ${j.year} • ${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}';
  }
  String courseText(String id) => courses.where((c)=>c.id==id).firstOrNull?.title ?? t('شخصی / دانشگاهی','Personal / campus');
  String stateText(Activity a) {
    final label = a.status(DateTime.now());
    return english ? const {'تکمیل‌شده':'Completed','موعد گذشته':'Overdue','تمدیدشده':'Extended','در حال انجام':'In progress','شروع‌نشده':'Not started'}[label] ?? label : label;
  }
}

class ActivityCard extends StatelessWidget {
  const ActivityCard(this.db,this.a,{super.key});
  final Campus db; final Activity a;
  @override Widget build(BuildContext c) => Panel(onTap:()=>page(c,ActivityView(db,a)),child:Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
    Row(children:[Expanded(child:Text(a.title,style:const TextStyle(fontWeight:FontWeight.bold))),Text(db.stateText(a),style:TextStyle(fontSize:12,color:Theme.of(c).colorScheme.primary))]),
    Text('${db.courseText(a.course)} • ${db.when(a.due)}',style:Theme.of(c).textTheme.bodySmall),
    if(a.steps.isNotEmpty)...[const SizedBox(height:8),LinearProgressIndicator(value:a.fraction,borderRadius:BorderRadius.circular(5))],
  ]));
}

class ActivityView extends StatelessWidget {
  const ActivityView(this.db,this.a,{super.key}); final Campus db; final Activity a;
  @override Widget build(BuildContext c) {
    final t=db.t;
    return ListenableBuilder(listenable:db,builder:(_,__)=>Scaffold(appBar:Header(a.title,db.kindText(a.kind)),body:Feed([
      Panel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Section(db.courseText(a.course)),
        Text('${t('تاریخ اولیه','Original date')}: ${db.when(a.date)}'),
        for(final (i,d) in a.extensions.indexed) Text('${t('تمدید','Extension')} ${db.number(i+1)}: ${db.when(d)}'),
        if(a.location.isNotEmpty) Text('${t('مکان','Location')}: ${a.location}'),if(a.note.isNotEmpty) Text(a.note),Text('${t('وضعیت','Status')}: ${db.stateText(a)}'),
      ])),
      if(a.steps.isNotEmpty) Panel(child:Column(children:[Section(t('چک‌لیست (${fa(a.checked.length)} از ${fa(a.steps.length)})','Checklist (${a.checked.length} of ${a.steps.length})')),
        for(int i=0;i<a.steps.length;i++) CheckboxListTile(title:Text(a.steps[i]),value:a.checked.contains(i),onChanged:a.done?null:(v){v==true?a.checked.add(i):a.checked.remove(i);db.save();}),
      ])),
      if([Kind.exam,Kind.quiz].contains(a.kind)) Panel(child:Column(children:[Text(t('آمادگی: ${fa(a.progress)}٪','Readiness: ${a.progress}%')),Slider(value:a.progress.toDouble(),max:100,divisions:20,onChanged:a.done?null:(v){a.progress=v.round();db.save();})])),
      if(!a.done&&[Kind.assignment,Kind.project].contains(a.kind)) OutlinedButton.icon(icon:const Icon(Icons.more_time),label:Text(t('تمدید مهلت','Extend deadline')),onPressed:()async{
        final v=await pickMoment(c,a.due.add(const Duration(days:1))); if(v==null||!c.mounted)return;
        if(!v.isAfter(a.due)){ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(t('موعد جدید باید بعد از موعد فعلی باشد.','Choose a date after the current deadline.'))));return;}
        a.extendTo(v);await db.save();
      }),
      if(a.kind==Kind.project) Panel(child:Column(children:[Section('${t('پروژه','Project')}: ${a.groupTitle}'),
        for(final phase in db.items.where((p)=>p.projectId==a.projectId && p.course==a.course)) ListTile(title:Text(phase.title),subtitle:Text('${db.when(phase.due)} • ${db.stateText(phase)}'),selected:identical(phase,a),onTap:identical(phase,a)?null:()=>page(c,ActivityView(db,phase))),
        OutlinedButton(onPressed:()=>page(c,ActivityForm(db,course:a.course,kind:Kind.project,parentPhase:a)),child:Text(t('افزودن فاز به همین پروژه','Add a phase to this project'))),
      ])),
      if(a.kind==Kind.event) OutlinedButton.icon(icon:const Icon(Icons.edit_outlined), label:Text(t('ویرایش رویداد','Edit event')),onPressed:()=>page(c,ActivityForm(db,original:a))),
      FilledButton(onPressed:(){a.done=!a.done;db.save();},child:Text(a.done?t('بازگشایی','Reopen'):t('علامت‌گذاری به‌عنوان تکمیل‌شده','Mark as completed'))),
      TextButton.icon(icon:const Icon(Icons.delete_outline),label:Text(t('حذف','Delete')),onPressed:()async{
        if(await confirm(c,t('این فعالیت حذف شود؟','Delete this activity?'))&&c.mounted){Navigator.pop(c);db.items.remove(a);await db.save();}
      }),
    ])));
  }
}

class ActivityForm extends StatefulWidget {
  const ActivityForm(this.db,{super.key,this.course,this.date,this.kind=Kind.assignment,this.allowedKinds=Kind.values,this.original,this.parentPhase});
  final List<Kind> allowedKinds;
  final Activity? parentPhase; final Campus db; final String? course; final DateTime? date; final Kind kind; final Activity? original;
  @override State<ActivityForm> createState()=>_ActivityFormState();
}
class _ActivityFormState extends State<ActivityForm>{
  final form=GlobalKey<FormState>(); late Kind kind; late DateTime date; late String course;
  String projectTitle='',title='',note='',place='',steps='';
  @override void initState(){super.initState();final a=widget.original;kind=a?.kind??widget.kind;date=a?.date??widget.date??DateTime.now();course=a?.course??widget.course??widget.db.courses.firstOrNull?.id??'';title=a?.title??'';note=a?.note??'';place=a?.location??'';steps=a?.steps.join('\n')??'';if(course.isEmpty)kind=Kind.event;}
  Widget field(String label,String value,ValueChanged<String> change,{bool required=false,int lines=1})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(initialValue:value,maxLines:lines,decoration:InputDecoration(labelText:label),onChanged:change,validator:(v)=>required&&(v??'').trim().isEmpty?widget.db.t('این فیلد الزامی است','This field is required'):null));
  @override Widget build(BuildContext c){final db=widget.db,t=db.t;return Scaffold(appBar:Header(widget.original==null?t('ثبت فعالیت','Add activity'):t('ویرایش رویداد','Edit event'),t('اطلاعات محلی','Stored on this device')),body:Form(key:form,child:Feed([
    if (widget.allowedKinds.length == 1)
      InputDecorator(
        decoration: InputDecoration(labelText: t('نوع فعالیت', 'Activity type'), suffixIcon: const Icon(Icons.lock_outline)),
        child: Text(db.kindText(kind)),
      )
    else
      DropdownButtonFormField<Kind>(initialValue:kind,items:[for(final k in widget.allowedKinds)if(db.courses.isNotEmpty||k==Kind.event)DropdownMenuItem(value:k,child:Text(db.kindText(k)))],onChanged:widget.original!=null||widget.parentPhase!=null?null:(v)=>setState(()=>kind=v!)),const SizedBox(height:12),
    if(widget.course!=null)InputDecorator(decoration:InputDecoration(labelText:t('درس','Course'),suffixIcon:const Icon(Icons.lock_outline)),child:Text(db.courseText(widget.course!))) else if(kind!=Kind.event)DropdownButtonFormField<String>(value:course,items:[for(final s in db.courses)DropdownMenuItem(value:s.id,child:Text(s.title))],onChanged:(v)=>setState(()=>course=v!)),const SizedBox(height:12),
    if(kind==Kind.project&&widget.parentPhase==null)field(t('نام پروژه','Project name'),projectTitle,(v)=>projectTitle=v,required:true),
    if(widget.parentPhase!=null)Text('${t('پروژه','Project')}: ${widget.parentPhase!.groupTitle}'),
    field(kind==Kind.project?t('عنوان فاز','Phase title'):t('عنوان','Title'),title,(v)=>title=v,required:true),field(t('توضیحات / مباحث','Notes / topics'),note,(v)=>note=v,lines:2),field(t('مکان','Location'),place,(v)=>place=v),
    if(kind==Kind.assignment||kind==Kind.project)field(t('سؤال‌ها یا وظایف • هر مورد در یک خط','Questions or tasks • one per line'),steps,(v)=>steps=v,lines:3),
    OutlinedButton.icon(onPressed:()async{final d=await pickMoment(c,date);if(d!=null&&mounted)setState(()=>date=d);},icon:const Icon(Icons.calendar_month),label:Text(db.when(date))),
    FilledButton(onPressed:(){if(!form.currentState!.validate())return;final a=Activity(kind,widget.course??(kind==Kind.event?'':course),title.trim(),date,projectId:widget.parentPhase?.projectId,projectTitle:widget.parentPhase?.groupTitle??projectTitle.trim(),note:note,location:place,steps:kind==Kind.project||kind==Kind.assignment?steps.split('\n').map((v)=>v.trim()).where((v)=>v.isNotEmpty).toList():[]);final old=widget.original;if(old==null){db.items.add(a);}else{old.title=a.title;old.note=a.note;old.location=a.location;old.date=a.date;}db.save();Navigator.pop(c);},child:Text(t('ذخیره','Save'))),
  ])));}
}

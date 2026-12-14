import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

const solarMonths = ['Farvardin','Ordibehesht','Khordad','Tir','Mordad','Shahrivar','Mehr','Aban','Azar','Dey','Bahman','Esfand'];
String solarText(Object value, bool en) => en ? '$value' : '$value'.replaceAllMapped(RegExp('[0-9]'), (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)]);

List<String> weekLabels(bool en, int start) {
  final labels = en ? ['Sa','Su','Mo','Tu','We','Th','Fr'] : ['ش','ی','د','س','چ','پ','ج'];
  return List.generate(7, (i)=>labels[(start+i)%7]);
}

// Keep the picker in Solar Hijri; convert only at the application boundary.
Future<DateTime?> pickSolarDate(BuildContext context, DateTime initial, {int weekStart=0}) {
  final en = Localizations.localeOf(context).languageCode == 'en';
  var selected = Jalali.fromDateTime(initial);
  return showDialog<DateTime>(context: context, builder: (dialog) => StatefulBuilder(builder: (_, update) {
    final y = selected.year, m = selected.month;
    final first = Jalali(y, m, 1);
    final offset = (first.toDateTime().weekday + 1 - weekStart) % 7;
    void change(int year, int month) => update(() {
      final length = Jalali(year, month, 1).monthLength;
      selected = Jalali(year, month, selected.day > length ? length : selected.day);
    });
    return AlertDialog(scrollable: true, title: Text(en ? 'Choose Solar Hijri date' : 'انتخاب تاریخ شمسی'),
      content: SizedBox(width: 320, child: Column(mainAxisSize: MainAxisSize.min, children: [
        Wrap(spacing: 12, children: [
          DropdownButton<int>(value: y, menuMaxHeight: 240, items: [for (var n = y < 1278 ? y : 1278; n <= (y > 1579 ? y : 1579); n++) DropdownMenuItem(value: n, child: Text(solarText(n, en)))], onChanged: (n) {if(n != null) change(n, m);}),
          DropdownButton<int>(value: m, menuMaxHeight: 240, items: [for (var n=1; n<=12; n++) DropdownMenuItem(value:n, child:Text(en ? solarMonths[n-1] : Jalali(y,n,1).formatter.mN))], onChanged:(n){if(n!=null) change(y,n);}),
        ]),
        Row(children: [for(final day in weekLabels(en, weekStart)) Expanded(child: Center(child: Text(day)))]),
        for(var row=0; row*7<offset+first.monthLength; row++) Row(children:[for(var col=0; col<7; col++) Expanded(child: Builder(builder: (_) {
          final day=row*7+col-offset+1;
          if(day<1 || day>first.monthLength) return const SizedBox(height:40);
          return Semantics(selected:selected.day==day, button:true, child: Material(color:selected.day==day ? Theme.of(dialog).colorScheme.primaryContainer : Colors.transparent, borderRadius:BorderRadius.circular(8), child: InkWell(onTap:()=>update(()=>selected=Jalali(y,m,day)), child:SizedBox(height:40,child:Center(child:Text(solarText(day,en)))))));
        }))]),
      ])), actions: [TextButton(onPressed:()=>Navigator.pop(dialog),child:Text(en?'Cancel':'انصراف')),FilledButton(onPressed:()=>Navigator.pop(dialog,selected.toDateTime()),child:Text(en?'Select':'انتخاب'))]);
  }));
}

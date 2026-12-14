import 'package:flutter/material.dart';
import '../data/campus.dart';
import 'poster.dart';

Future<void> deleteWithUndo<T>(BuildContext context, Campus db, List<T> list,T item,String label,{bool pop=false}) async {
  final index=list.indexOf(item);
  if(index<0) return;
  final messenger=ScaffoldMessenger.of(context);
  final term=db.term;
  void message(String text)=>messenger.showSnackBar(SnackBar(content:Text(text)));
  void restore()=>list.insert(index>list.length?list.length:index,item);
  if(pop) Navigator.pop(context);
  list.removeAt(index);
  try {await db.save();} catch (_) {
    restore();
    try {await db.save();} catch (_) { /* The entry is still restored in memory. */ }
    if(messenger.mounted) message(db.english?'Deletion failed.':'حذف انجام نشد.');
    return;
  }
  if(!messenger.mounted)return;
  messenger.removeCurrentSnackBar();
  final notice=messenger.showSnackBar(SnackBar(duration:const Duration(seconds:6),content:Text(label),action:SnackBarAction(label:db.english?'Undo':'بازگردانی',onPressed:() async {
    if(db.term!=term || !(identical(list,db.sessions)||identical(list,db.items))){
      message(db.english?'The term has changed.':'ترم تغییر کرده است.');return;
    }
    final slot=item;
    if(slot is Session && db.sessions.any((s)=>s.day==slot.day && s.start<slot.end && slot.start<s.end)){
      message(db.english?'Cannot restore: class conflict.':'بازگردانی ممکن نیست؛ زمان کلاس تداخل دارد.');return;
    }
    restore();
    try {await db.save();} catch (_) {
      if(messenger.mounted) message(db.english?'Restored in memory only. Check storage.':'فقط در حافظه بازگردانده شد. فضای ذخیره‌سازی را بررسی کنید.');
    }
  })));
  await notice.closed;
  if(item is Activity && !list.contains(item)) await discardPoster(item.poster);
}

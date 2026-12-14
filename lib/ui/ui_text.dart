import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'solar_picker.dart';

class UiText {
  UiText(BuildContext context) : en = Localizations.localeOf(context).languageCode == 'en';
  final bool en;
  String call(String fa, String english) => en ? english : fa;
  String number(Object n) => solarText(n,en);
  String day(int i) => (en ? const ['Saturday','Sunday','Monday','Tuesday','Wednesday','Thursday','Friday'] : const ['شنبه','یکشنبه','دوشنبه','سه‌شنبه','چهارشنبه','پنجشنبه','جمعه'])[i];
  String time(int m) => number('${(m~/60).toString().padLeft(2,'0')}:${(m%60).toString().padLeft(2,'0')}');
  String date(DateTime d) { final j=Jalali.fromDateTime(d); return number('${j.day} ${en ? solarMonths[j.month-1] : j.formatter.mN} ${j.year}'); }
}

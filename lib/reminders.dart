import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'data/campus.dart';

final reminders = ReminderService();

typedef Notice = ({DateTime at, String title, String body});
Map<int, Notice> reminderPlan(Campus db, DateTime now) {
  final result = <int, Notice>{};
  if (db.reminderMinutes <= 0) return result;
  for (final (i, a) in db.items.indexed) {
    final at = a.due.subtract(Duration(minutes: db.reminderMinutes));
    if (!a.done && at.isAfter(now)) {
      result[i + 1] = (at: at, title: a.title, body: '${a.kind.label} • ${db.courseName(a.course)}');
    }
  }
  return result;
}

class ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  final status = ValueNotifier('برای فعال‌سازی، فاصله تا موعد را انتخاب کنید.');
  Future<bool?>? _init;
  Future<bool?> _ready() => _init ??= _plugin.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  Future<bool> permission() async {
    try {
      await _ready();
      return await _android?.requestNotificationsPermission() ?? false;
    } catch (_) { _init = null; return false; }
  }

  Future<void> _queue = Future.value();
  Timer? _timer;
  void attach(Campus db) {
    void refresh() {
      _timer?.cancel();
      _timer = Timer(const Duration(milliseconds: 100), () {
        _queue = _queue.then((_) => _sync(db));
      });
    }
    db.addListener(refresh);
    refresh();
  }

  Future<void> _sync(Campus db) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      status.value = 'اعلان محلی این نسخه مخصوص اندروید است.';
      return;
    }
    try {
      await _ready();
      final desired = reminderPlan(db, DateTime.now());
      final pending = {for (final p in await _plugin.pendingNotificationRequests()) if (p.payload?.startsWith('campus:') == true) p.id: p.payload};
      for (final id in pending.keys.where((id) => !desired.containsKey(id))) {
        await _plugin.cancel(id);
      }
      for (final entry in desired.entries) {
        final n = entry.value;
        final payload = 'campus:${jsonEncode([n.at.millisecondsSinceEpoch,n.title,n.body])}';
        if (pending[entry.key] == payload || !n.at.isAfter(DateTime.now())) continue;
        await _plugin.zonedSchedule(entry.key, n.title, n.body, tz.TZDateTime.from(n.at, tz.UTC), const NotificationDetails(android: AndroidNotificationDetails('academic_due', 'موعد فعالیت‌ها', importance: Importance.high)), androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, payload: payload);
      }
      status.value = db.reminderMinutes == 0 ? 'یادآوری خاموش است.' : await _android?.areNotificationsEnabled() != true ? 'مجوز اعلان در گوشی غیرفعال است.' : 'یادآوری برای فعالیت‌های ناتمام ترم جاری فعال است.';
    } catch (_) {
      _init = null;
      status.value = 'تنظیم اعلان انجام نشد؛ تنظیمات اندروید را بررسی و برنامه را دوباره باز کنید.';
    }
  }
}

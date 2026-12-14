import 'campus.dart';

class TermStats {
  TermStats(Campus db, DateTime now) {
    for (final slot in db.sessions) {
      weeklyMinutes += slot.end - slot.start;
    }
    for (final item in db.items) {
      if (item.kind == Kind.event) continue;
      total++;
      if (item.done) {
        completed++;
      } else if (item.due.isBefore(now)) {
        overdue++;
      }
      if (item.kind == Kind.assignment) {
        assignments.update(item.course, (n) => n + 1, ifAbsent: () => 1);
      }
      if (item.kind == Kind.project) {
        projects.putIfAbsent((item.course, item.projectId), () => []).add(item);
      }
    }
  }
  int weeklyMinutes = 0, total = 0, completed = 0, overdue = 0;
  int get remaining => total - completed;
  double get completion => total == 0 ? 0 : completed / total;
  final assignments = <String,int>{};
  final projects = <(String,String), List<Activity>>{};
  static double progress(List<Activity> phases) => phases.isEmpty ? 0 :
      phases.fold<double>(0, (sum, phase) => sum + phase.fraction) / phases.length;
}

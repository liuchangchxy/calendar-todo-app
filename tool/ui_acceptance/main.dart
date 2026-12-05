import 'package:dayspark/main.dart' show DaySparkApp;
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/events_provider.dart';
import 'package:dayspark/domain/providers/todos_provider.dart';
import 'package:dayspark/domain/providers/task_allocations_provider.dart';
import 'package:dayspark/infrastructure/platform/notification_service.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../test/support/ui_acceptance_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // QA preferences are process-local; native user settings are never touched.
  initializeAcceptancePreferences();
  await NotificationService.ensureTimeZoneInitialized();
  final session = DateTime.now().microsecondsSinceEpoch;
  final db = AppDatabase.forExecutor(
    driftDatabase(
      name: 'dayspark_d_final_acceptance_$session',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    ),
  );
  final container = ProviderContainer(
    overrides: [databaseProvider.overrideWithValue(db)],
  );
  await _seed(container, db);
  runApp(
    UncontrolledProviderScope(container: container, child: const DaySparkApp()),
  );
}

Future<void> _seed(ProviderContainer container, AppDatabase db) async {
  // R9.1's shipped calendars, colours and Today fixtures. The prototype is the
  // comparison target, so the QA surface must not invent a bluer 工作 calendar
  // or a different Today: same titles, same clocks, same categories.
  Future<int> calendar(String name, String color) =>
      db.calendarsDao.insertCalendar(
        CalendarsCompanion.insert(name: name, color: Value(color)),
      );
  final personal = await calendar('个人', '#5F7183');
  final work = await calendar('工作', '#8A7B5F');
  final home = await calendar('家事', '#A8481E');
  final health = await calendar('健康', '#5E7A64');
  final life = await calendar('生活', '#7D6E86');
  final study = await calendar('学习', '#7D5416');

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  DateTime at(int hour, [int minute = 0]) =>
      DateTime(now.year, now.month, now.day, hour, minute);
  DateTime day(int offset, [int hour = 0, int minute = 0]) =>
      DateTime(now.year, now.month, now.day + offset, hour, minute);

  final createTodo = container.read(createTodoProvider);
  Future<int> todo(
    String title, {
    required int calendarId,
    DateTime? due,
    int priority = 0,
    String status = 'NEEDS-ACTION',
  }) => createTodo(
    calendarId: calendarId,
    summary: title,
    priority: priority,
    status: status,
    dueDate: due,
    dueHasTime: due != null && (due.hour != 0 || due.minute != 0),
  );

  // Today's due list: three clocked and three date-only deadlines.
  final thesis = await todo(
    '写论文第三章',
    calendarId: study,
    due: at(17),
    priority: 1,
  );
  await todo('提交报告', calendarId: work, due: at(17), priority: 3);
  await todo('写 Q4 提案初稿', calendarId: work, due: today);
  final review = await todo('季度复盘', calendarId: work, due: today);
  await todo('整理会议纪要', calendarId: work, due: today);
  await todo('拟 Q4 复盘提纲', calendarId: work, due: today);

  // Overdue and a completed row, as the prototype's first screen shows them.
  await todo('缴电费', calendarId: home, due: day(-3));
  await todo('给房东转房租 ¥3,800', calendarId: home, due: day(-2));
  await todo('续签宽带合同', calendarId: home, due: day(-4));
  await todo('回复客户邮件', calendarId: work, due: today, status: 'COMPLETED');

  // One daily series with a missed occurrence, so 遗漏的重复待办 is real.
  final anchor = day(-2, 21);
  await createTodo(
    calendarId: health,
    summary: '服药记录',
    priority: 1,
    status: 'NEEDS-ACTION',
    startDate: anchor,
    dueDate: day(-1, 21),
    dueHasTime: true,
    recurrenceSpec: RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: RecurrenceAnchorSource.start,
        value: LocalDate(anchor.year, anchor.month, anchor.day),
      ),
      timeZone: 'Asia/Shanghai',
      rrule: 'FREQ=DAILY',
    ),
  );

  // The unplanned shelf: six open items, matching the prototype's count.
  for (final title in <String>[
    '整理实验数据',
    '回设计团队邮件',
    '给妈妈回电话',
    '读完《设计中的设计》',
    '更新简历',
    '整理书桌',
  ]) {
    await todo(title, calendarId: personal);
  }

  final allocate = container.read(createTaskAllocationProvider);
  await allocate(todoId: thesis, startAt: at(15), endAt: at(16, 30));
  await allocate(todoId: review, startAt: at(10), endAt: at(11));

  final event = container.read(createEventProvider);
  Future<void> meeting(
    String title,
    int calendarId,
    DateTime start,
    int minutes, {
    String? location,
  }) async {
    await event(
      calendarId: calendarId,
      summary: title,
      startDt: start,
      endDt: start.add(Duration(minutes: minutes)),
      isAllDay: false,
      location: location,
    );
  }

  await event(
    calendarId: work,
    summary: '设计冲刺',
    startDt: day(-3, 0),
    endDt: day(1, 0),
    isAllDay: true,
    location: '会议室 A',
  );
  await meeting('设计评审', work, at(10), 60, location: '3F 会议室');
  await meeting('牙医复诊', health, at(14, 30), 45, location: '口腔医院 2 楼');
  await meeting('整理周会纪要', work, at(16), 60);
  await meeting('钢琴课', life, at(17, 30), 30, location: '琴房 5');
  await meeting('和朋友吃饭', life, at(18, 30), 60, location: '南门小馆');
}

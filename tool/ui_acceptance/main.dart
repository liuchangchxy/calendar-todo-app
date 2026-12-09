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
import 'package:flutter_timezone/flutter_timezone.dart';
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
  }) async {
    final id = await createTodo(
      calendarId: calendarId,
      summary: title,
      priority: priority,
      status: status,
      dueDate: due,
      dueHasTime: due != null && (due.hour != 0 || due.minute != 0),
    );
    if (status == 'COMPLETED') {
      await (db.update(db.todos)..where((table) => table.id.equals(id))).write(
        TodosCompanion(completedAt: Value(now)),
      );
    }
    return id;
  }

  // The full R9.1 default dataset, not just the first screen. Both ends must
  // read the same records; otherwise a count or a row order difference can
  // masquerade as a visual defect.
  final thesis = await todo(
    '写论文第三章',
    calendarId: study,
    due: at(17),
    priority: 3,
  );
  await todo('提交报告', calendarId: work, due: at(17), priority: 2);
  await todo('写 Q4 提案初稿', calendarId: work, due: today, priority: 1);
  await todo('缴电费', calendarId: home, due: day(-3), priority: 2);
  await todo('给房东转房租 ¥3,800', calendarId: home, due: day(-2), priority: 2);
  await todo('续签宽带合同', calendarId: home, due: day(-4), priority: 1);
  await todo('整理报销单', calendarId: work, due: day(2));
  await todo('预约 12 月体检', calendarId: health, due: day(6));

  // Unplanned: six open items, matching the prototype's shelf.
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

  final review = await todo('季度复盘', calendarId: work, due: today, priority: 2);
  await todo('整理会议纪要', calendarId: work, due: today);
  await todo('拟 Q4 复盘提纲', calendarId: work, due: today);
  await todo('打印合同', calendarId: home, due: today);
  await todo('回复客户邮件', calendarId: work, due: today, status: 'COMPLETED');
  await todo('晨间拉伸', calendarId: health, due: today, status: 'COMPLETED');

  // A daily series with yesterday's occurrence missed, so 遗漏 is real.
  // The occurrence is a wall-clock fact like the prototype's (21:00), so the
  // rule runs in the device zone instead of a hard-coded one.
  var localZone = 'UTC';
  try {
    localZone = (await FlutterTimezone.getLocalTimezone()).identifier;
  } on Object {
    // The fallback still keeps the seed's absolute dates correct.
  }
  final medicationAnchor = day(-1, 21);
  await createTodo(
    calendarId: health,
    summary: '服药记录',
    priority: 1,
    status: 'NEEDS-ACTION',
    startDate: medicationAnchor,
    dueDate: day(-1, 21),
    dueHasTime: true,
    recurrenceSpec: RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: RecurrenceAnchorSource.start,
        value: LocalDateTime(
          medicationAnchor.year,
          medicationAnchor.month,
          medicationAnchor.day,
          21,
          0,
          0,
        ),
      ),
      timeZone: localZone,
      rrule: 'FREQ=DAILY',
    ),
  );

  // A weekly Monday series that has missed its last three Mondays.
  final weeklyAnchor = day(-21);
  await createTodo(
    calendarId: work,
    summary: '每周复盘',
    priority: 1,
    status: 'NEEDS-ACTION',
    startDate: weeklyAnchor,
    dueDate: day(1),
    recurrenceSpec: RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: RecurrenceAnchorSource.start,
        value: LocalDate(
          weeklyAnchor.year,
          weeklyAnchor.month,
          weeklyAnchor.day,
        ),
      ),
      timeZone: 'Asia/Shanghai',
      rrule: 'FREQ=WEEKLY;BYDAY=MO',
    ),
  );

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

  // The all-day sprint was seeded on four consecutive days; the prototype
  // draws each occurrence, so this is four events with the same title.
  for (var offset = -3; offset <= 0; offset++) {
    await event(
      calendarId: work,
      summary: '设计冲刺',
      startDt: day(offset, 0),
      endDt: day(offset, 23, 59),
      isAllDay: true,
      location: '会议室 A',
    );
  }
  await meeting('设计评审', work, at(10), 60, location: '3F 会议室');
  await meeting('牙医复诊', health, at(14, 30), 45, location: '口腔医院 2 楼');
  await meeting('整理周会纪要', work, at(16), 60);
  await meeting('钢琴课', life, at(17, 30), 30, location: '琴房 5');
  await meeting('和朋友吃饭', life, at(18, 30), 60, location: '南门小馆');
  await meeting('朋友生日', life, day(1, 19), 120);
  await meeting('午餐账单', life, day(2, 11), 60, location: '公司食堂');
  await meeting('电话客服', home, day(-1, 15, 30), 20);
  await event(
    calendarId: work,
    summary: '团队团建',
    startDt: day(3, 0),
    endDt: day(3, 23, 59),
    isAllDay: true,
    location: '西山步道',
  );
  await meeting('提交周报', work, day(1, 17), 30);
}

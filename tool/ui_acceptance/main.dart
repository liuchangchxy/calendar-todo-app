import 'package:dayspark/main.dart' show DaySparkApp;
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/events_provider.dart';
import 'package:dayspark/domain/providers/todos_provider.dart';
import 'package:dayspark/domain/providers/task_allocations_provider.dart';
import 'package:dayspark/domain/providers/tags_provider.dart';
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

  // The schema creates a built-in "Personal" row on a fresh database. The QA
  // dataset is the prototype's six named calendars with 个人 as the persisted
  // default; leaving the built-in row made every count and the Default badge
  // disagree with the frozen prototype.
  final builtInPersonal = (await db.select(db.calendars).get())
      .where((row) => row.name == 'Personal')
      .firstOrNull;
  await (db.update(db.calendars)..where((row) => row.id.equals(personal)))
      .write(const CalendarsCompanion(isDefault: Value(true)));
  if (builtInPersonal != null && builtInPersonal.id != personal) {
    await (db.delete(
      db.calendars,
    )..where((row) => row.id.equals(builtInPersonal.id))).go();
  }

  final createTag = container.read(createTagProvider);
  Future<int> tag(String name, String color) =>
      createTag(name: name, color: color);
  final tagThesis = await tag('论文', '#7D5416');
  final tagSchool = await tag('学校', '#5F7183');
  final tagWorkshop = await tag('工作坊', '#5E7A64');
  final tagReview = await tag('评审', '#8A7B5F');
  final tagProposal = await tag('提案', '#7D6E86');
  final tagTransfer = await tag('转账', '#A8481E');
  final tagExpense = await tag('报销', '#7D5416');
  final tagRetro = await tag('复盘', '#5F7183');
  final addTagToTodo = container.read(addTagToTodoProvider);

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
  // masquerade as a visual defect. Rows are created in the prototype's own
  // t1…t22 order: every equal-key sort in the UI (the planning rail's
  // priority-only sort, the 无截止 group, same-clock deadlines) falls back to
  // creation order, so a different seed order would paint a different list.
  final thesis = await todo(
    '写论文第三章',
    calendarId: study,
    due: at(17),
    priority: 3,
  );
  // The prototype's first to-do carries real detail content: notes, two tags
  // and a reminder. The QA surface must expose those sections rather than an
  // always-empty detail page.
  await (db.update(db.todos)..where((row) => row.id.equals(thesis))).write(
    const TodosCompanion(
      description: Value('先写方法部分的图表说明，再补讨论。'),
    ),
  );
  await addTagToTodo(todoId: thesis, tagId: tagThesis);
  await addTagToTodo(todoId: thesis, tagId: tagSchool);
  await db
      .into(db.reminders)
      .insert(
        RemindersCompanion.insert(
          parentType: 'todo',
          parentId: thesis,
          triggerTime: at(16, 45),
        ),
      );
  // t2 提交报告 — created right after the thesis, so 今天截止's 17:00 pair is
  // ordered by priority (论文 p3 above 报告 p2), like the prototype.
  await todo('提交报告', calendarId: work, due: at(17), priority: 2);
  // t3 写 Q4 提案初稿
  final q4Draft = await todo('写 Q4 提案初稿', calendarId: work, due: today, priority: 1);
  await addTagToTodo(todoId: q4Draft, tagId: tagProposal);

  // A daily series with yesterday's occurrence missed, so 遗漏 is real. It is
  // the prototype's t4, so it is created here, between t3 and t5: the planning
  // rail orders equal-priority rows by creation order, and 服药记录 must sit
  // above 每周复盘 there. The occurrence is a wall-clock fact like the
  // prototype's (21:00), so the rule runs in the device zone.
  var localZone = 'UTC';
  try {
    localZone = (await FlutterTimezone.getLocalTimezone()).identifier;
  } on Object {
    // The fallback still keeps the seed's absolute dates correct.
  }
  final medicationAnchor = day(-1, 21);
  final medication = await createTodo(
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
  // The prototype's t4 carries an absolute reminder at today 21:00. Without
  // it the occurrence detail reads `还没有提醒。` while the reference reads
  // `1 条 · 今天 21:00`, which is a fixture gap rather than a product gap.
  await db
      .into(db.reminders)
      .insert(
        RemindersCompanion.insert(
          parentType: 'todo',
          parentId: medication,
          triggerTime: at(21),
        ),
      );

  // t5 缴电费
  await todo('缴电费', calendarId: home, due: day(-3), priority: 2);
  // t6 给房东转房租
  final rent = await todo(
    '给房东转房租 ¥3,800',
    calendarId: home,
    due: day(-2),
    priority: 2,
  );
  await addTagToTodo(todoId: rent, tagId: tagTransfer);
  // t7 续签宽带合同
  await todo('续签宽带合同', calendarId: home, due: day(-4), priority: 1);
  // t8 整理报销单
  final expense = await todo('整理报销单', calendarId: work, due: day(2));
  await addTagToTodo(todoId: expense, tagId: tagExpense);
  // t9 预约 12 月体检
  await todo('预约 12 月体检', calendarId: health, due: day(6));

  // Unplanned: six open items, matching the prototype's shelf. Each carries
  // the prototype's own calendar (t10 study, t11 work, t12 life, t13 study,
  // t14 work, t15 home); putting them all in one calendar made the calendar
  // dots and the search-by-tag result disagree with the frozen prototype.
  final experiment = await todo('整理实验数据', calendarId: study, priority: 1);
  await addTagToTodo(todoId: experiment, tagId: tagThesis);
  await todo('回设计团队邮件', calendarId: work, priority: 1);
  await todo('给妈妈回电话', calendarId: life);
  await todo('读完《设计中的设计》', calendarId: study);
  await todo('更新简历', calendarId: work, priority: 1);
  await todo('整理书桌', calendarId: home);

  // A weekly Monday series that has missed its last three Mondays. It is the
  // prototype's t16 — created after the unplanned shelf and before t17, so the
  // planning rail's equal-priority rows keep the prototype's order.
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

  // t17…t22
  final review = await todo('季度复盘', calendarId: work, due: today, priority: 2);
  await addTagToTodo(todoId: review, tagId: tagRetro);
  await todo('整理会议纪要', calendarId: work, due: today);
  await todo('拟 Q4 复盘提纲', calendarId: work, due: today);
  await todo('打印合同', calendarId: home, due: today);
  await todo('回复客户邮件', calendarId: work, due: today, status: 'COMPLETED');
  await todo('晨间拉伸', calendarId: health, due: today, status: 'COMPLETED');

  final allocate = container.read(createTaskAllocationProvider);
  await allocate(todoId: thesis, startAt: at(15), endAt: at(16, 30));
  await allocate(todoId: review, startAt: at(10), endAt: at(11));

  final event = container.read(createEventProvider);
  final addTagToEvent = container.read(addTagToEventProvider);
  Future<int> meeting(
    String title,
    int calendarId,
    DateTime start,
    int minutes, {
    String? location,
    String? notes,
  }) {
    return event(
      calendarId: calendarId,
      summary: title,
      startDt: start,
      endDt: start.add(Duration(minutes: minutes)),
      isAllDay: false,
      location: location,
      description: notes,
    );
  }

  // One daily all-day series, exactly like the prototype's event e1: four
  // occurrences from t-3 through today. Seeding four separate rows made the
  // event count 14 instead of the prototype's 11 and hid recurring-event
  // occurrence behaviour from every comparison.
  final sprint = await event(
    calendarId: work,
    summary: '设计冲刺',
    startDt: day(-3, 0),
    endDt: day(-3, 23, 59),
    isAllDay: true,
    location: '会议室 A',
    description: '全天工作坊，带电脑。',
    rrule:
        'FREQ=DAILY;UNTIL=${day(0).year}${day(0).month.toString().padLeft(2, '0')}${day(0).day.toString().padLeft(2, '0')}',
  );
  await addTagToEvent(eventId: sprint, tagId: tagWorkshop);
  final designReview = await meeting(
    '设计评审',
    work,
    at(10),
    60,
    location: '3F 会议室',
    notes: '评审 R9.1 原型三个主页面。',
  );
  await addTagToEvent(eventId: designReview, tagId: tagReview);
  await db
      .into(db.reminders)
      .insert(
        RemindersCompanion.insert(
          parentType: 'event',
          parentId: designReview,
          triggerTime: at(9, 45),
        ),
      );
  await meeting('牙医复诊', health, at(14, 30), 45, location: '口腔医院 2 楼');
  await meeting('整理周会纪要', work, at(16), 60);
  await meeting('钢琴课', life, at(17, 30), 30, location: '琴房 5');
  await meeting('和朋友吃饭', life, at(18, 30), 60, location: '南门小馆', notes: '老地方。');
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

  // Trash fixtures, including the P0 restore case: an event whose calendar no
  // longer exists, so Restore must ask for a replacement calendar.
  final oldPhotos = await todo('整理旧照片', calendarId: life);
  await container.read(deleteTodoProvider)(oldPhotos);
  final legacyCalendar = await calendar('旧办公室', '#5F7183');
  final legacyReview = await event(
    calendarId: legacyCalendar,
    summary: '旧版发布评审',
    startDt: day(-9, 14),
    endDt: day(-9, 15),
    isAllDay: false,
    location: '旧办公室',
  );
  await container.read(deleteEventProvider)(legacyReview);
  await (db.delete(
    db.calendars,
  )..where((row) => row.id.equals(legacyCalendar))).go();
}

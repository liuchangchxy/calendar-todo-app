/* DaySpark R9.1 · core — time, paper, objects.
   Everything else (UI) reads from here; nothing here reads from the DOM. */
(function () {
  'use strict';
  const DS = (window.DS = window.DS || {});

  /* ---------------- time ---------------- */
  const pad = (n) => String(n).padStart(2, '0');
  const isoOf = (d) => d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate());
  const parseISO = (s) => { const p = String(s).split('-').map(Number); return new Date(p[0], p[1] - 1, p[2]); };
  const TODAY = isoOf(new Date());
  const addD = (s, n) => { const d = parseISO(s); d.setDate(d.getDate() + n); return isoOf(d); };
  const diffD = (a, b) => Math.round((parseISO(a) - parseISO(b)) / 864e5);
  const WD = ['日', '一', '二', '三', '四', '五', '六'];
  const wd = (s) => WD[parseISO(s).getDay()];
  const md = (s) => { const p = String(s).split('-').map(Number); return p[1] + ' 月 ' + p[2] + ' 日'; };
  const mdShort = (s) => { const p = String(s).split('-').map(Number); return p[1] + '/' + p[2]; };
  const ymd = (s) => { const p = String(s).split('-').map(Number); return p[0] + ' 年 ' + p[1] + ' 月 ' + p[2] + ' 日'; };
  const rel = (s) => {
    const n = diffD(s, TODAY);
    if (n === 0) return '今天'; if (n === 1) return '明天'; if (n === 2) return '后天'; if (n === -1) return '昨天';
    if (n > 2 && n < 7) return '周' + wd(s); if (n < -1 && n > -8) return '周' + wd(s);
    return md(s);
  };
  const weekStart = (s) => { const c = parseISO(s).getDay(); return addD(s, c === 0 ? -6 : 1 - c); };
  const mins = (t) => { const p = String(t || '00:00').split(':').map(Number); return p[0] * 60 + (p[1] || 0); };
  const clock = (m) => { m = Math.max(0, Math.min(1439, Math.round(m))); return pad(Math.floor(m / 60)) + ':' + pad(m % 60); };
  const durTxt = (a, b) => {
    const d = mins(b) - mins(a); if (d <= 0) return '0 分钟';
    const h = Math.floor(d / 60), m = d % 60; return (h ? h + ' 小时' : '') + (m ? (h ? ' ' : '') + m + ' 分钟' : '');
  };
  const nowMin = () => { const d = new Date(); return d.getHours() * 60 + d.getMinutes(); };
  const nearest30 = (m) => Math.min(1430, Math.round(m / 30) * 30 + 30);
  const mondayIndex = (s) => (parseISO(s).getDay() + 6) % 7;

  /* N days window (7 desktop / 5 mobile) starting 1 before selection unless edge */
  function railWindow(sel, n) {
    const centerOffset = Math.floor((n - 1) / 2);
    let start = addD(sel, -centerOffset);
    const lo = addD(sel, -Math.floor(n / 2));
    if (start > TODAY) start = TODAY;
    if (diffD(sel, start) > n - 1) start = addD(sel, -(n - 1));
    return { start, days: Array.from({ length: n }, (_, i) => addD(start, i)) };
  }

  /* ---------------- ids ---------------- */
  let seq = 1000;
  const uid = (p) => (p || 'id') + '_' + (++seq);

  /* ---------------- calendars & tags ---------------- */
  const CAL = {
    personal: { id: 'personal', name: '个人', color: '#5F7183', dcolor: '#9DB6CB' },
    work: { id: 'work', name: '工作', color: '#8A7B5F', dcolor: '#C9B48C' },
    home: { id: 'home', name: '家事', color: '#A8481E', dcolor: '#DB8E6A' },
    health: { id: 'health', name: '健康', color: '#5E7A64', dcolor: '#9CC0A3' },
    life: { id: 'life', name: '生活', color: '#7D6E86', dcolor: '#B7A5C6' },
    study: { id: 'study', name: '学习', color: '#7D5416', dcolor: '#D0A96C' },
  };
  const ACCENTS = [
    { id: 'terracotta', zh: '陶土', en: 'Terracotta', light: '#C2410C', dark: '#E0703C' },
    { id: 'blue', zh: '蓝', en: 'Blue', light: '#2D4F7C', dark: '#8FB0D9' },
    { id: 'teal', zh: '青', en: 'Teal', light: '#3F6B68', dark: '#8FB8B2' },
    { id: 'green', zh: '绿', en: 'Green', light: '#4C6B55', dark: '#A3C4A8' },
    { id: 'orange', zh: '橙', en: 'Orange', light: '#8A5237', dark: '#D9A184' },
    { id: 'purple', zh: '紫', en: 'Purple', light: '#63556F', dark: '#B7A5C6' },
    { id: 'pink', zh: '玫红', en: 'Rose', light: '#85525F', dark: '#C99AA5' },
  ];

  /* ---------------- seed ---------------- */
  function seed() {
    const t = (n) => addD(TODAY, n);
    const todos = [
      { id: 't1', title: '写论文第三章', notes: '先写方法部分的图表说明，再补讨论。', cal: 'study', priority: 3, tags: ['论文', '学校'],
        due: { kind: 'datetime', date: t(0), time: '17:00' }, repeat: 'none',
        allocs: [{ id: 'a1', date: t(0), start: '15:00', end: '16:30' }],
        reminders: [{ id: 'r1', offset: 15 }], subtasks: [
          { id: 's1', title: '查文献', done: true }, { id: 's2', title: '跑实验', done: true },
          { id: 's3', title: '整理图表', done: false }, { id: 's4', title: '写方法部分', done: false }],
        attach: [{ id: 'f1', name: '实验记录.csv', size: 2400, remote: true }], done: false },
      { id: 't2', title: '提交报告', notes: '', cal: 'work', priority: 2, tags: [],
        due: { kind: 'datetime', date: t(0), time: '17:00' }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't3', title: '写 Q4 提案初稿', notes: '', cal: 'work', priority: 1, tags: ['提案'],
        due: { kind: 'date', date: t(0), time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't4', title: '服药记录', notes: '', cal: 'health', priority: 1, tags: [],
        due: { kind: 'datetime', date: t(-1), time: '21:00' }, repeat: 'daily', occDone: (() => { const o = {}; for (let i = 14; i >= 2; i--) o[t(-i)] = true; return o; })(), occStart: t(-14), misses: [], allocs: [], reminders: [{ id: 'r2', offset: 0 }], subtasks: [], attach: [], done: false },
      { id: 't5', title: '缴电费', notes: '', cal: 'home', priority: 2, tags: [],
        due: { kind: 'date', date: t(-3), time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't6', title: '给房东转房租 ¥3,800', notes: '', cal: 'home', priority: 2, tags: ['转账'],
        due: { kind: 'date', date: t(-2), time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't7', title: '续签宽带合同', notes: '带上身份证复印件。', cal: 'home', priority: 1, tags: [],
        due: { kind: 'date', date: t(-4), time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't8', title: '整理报销单', notes: '', cal: 'work', priority: 0, tags: ['报销'],
        due: { kind: 'date', date: t(2), time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't9', title: '预约 12 月体检', notes: '', cal: 'health', priority: 0, tags: [],
        due: { kind: 'date', date: t(6), time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't10', title: '整理实验数据', notes: '', cal: 'study', priority: 1, tags: ['论文'],
        due: { kind: 'none', date: null, time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't11', title: '回设计团队邮件', notes: '', cal: 'work', priority: 1, tags: [],
        due: { kind: 'none', date: null, time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't12', title: '给妈妈回电话', notes: '', cal: 'life', priority: 0, tags: [],
        due: { kind: 'none', date: null, time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't13', title: '读完《设计中的设计》', notes: '', cal: 'study', priority: 0, tags: [],
        due: { kind: 'none', date: null, time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't14', title: '更新简历', notes: '', cal: 'work', priority: 1, tags: [],
        due: { kind: 'none', date: null, time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't15', title: '整理书桌', notes: '', cal: 'home', priority: 0, tags: [],
        due: { kind: 'none', date: null, time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't16', title: '每周复盘', notes: '', cal: 'work', priority: 1, tags: ['复盘'],
        due: { kind: 'date', date: t(1), time: null }, repeat: 'weekly', occDone: {}, occStart: t(-21), misses: [], allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't17', title: '季度复盘', notes: '', cal: 'work', priority: 2, tags: [],
        due: { kind: 'date', date: t(0), time: null }, repeat: 'none', allocs: [{ id: 'a2', date: t(0), start: '10:00', end: '11:00' }], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't18', title: '整理会议纪要', notes: '', cal: 'work', priority: 0, tags: [],
        due: { kind: 'date', date: t(0), time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't19', title: '拟 Q4 复盘提纲', notes: '', cal: 'work', priority: 0, tags: [],
        due: { kind: 'date', date: t(0), time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't20', title: '打印合同', notes: '', cal: 'home', priority: 0, tags: [],
        due: { kind: 'date', date: t(0), time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't21', title: '回复客户邮件', notes: '', cal: 'work', priority: 1, tags: [],
        due: { kind: 'date', date: t(0), time: null }, repeat: 'none', allocs: [], reminders: [], subtasks: [], attach: [], done: true, doneAt: t(0) },
      { id: 't22', title: '晨间拉伸', notes: '', cal: 'health', priority: 0, tags: [],
        due: { kind: 'none', date: null, time: null }, repeat: 'daily', occDone: (() => { const o = { [t(0)]: true }; for (let i = 30; i >= 1; i--) o[t(-i)] = true; return o; })(), occStart: t(-30), misses: [], allocs: [], reminders: [], subtasks: [], attach: [], done: false },
    ];
    const events = [
      { id: 'e1', title: '设计冲刺', notes: '全天工作坊，带电脑。', loc: '会议室 A', cal: 'work', tags: ['工作坊'],
        start: t(-3) + 'T00:00', end: t(2) + 'T23:59', allDay: true, repeat: 'daily', occStart: t(-3), reminders: [{ id: 'er1', offset: 10 }], exdates: [], attach: [], seriesEnd: t(2) },
      { id: 'e2', title: '设计评审', notes: '评审 R9.1 原型三个主页面。', loc: '3F 会议室', cal: 'work', tags: ['评审'],
        start: t(0) + 'T10:00', end: t(0) + 'T11:00', allDay: false, repeat: 'none', reminders: [{ id: 'er2', offset: 15 }], exdates: [], attach: [] },
      { id: 'e3', title: '牙医复诊', notes: '', loc: '口腔医院 2 楼', cal: 'health', tags: [],
        start: t(0) + 'T14:30', end: t(0) + 'T15:15', allDay: false, repeat: 'none', reminders: [{ id: 'er3', offset: 60 }], exdates: [], attach: [] },
      { id: 'e4', title: '整理周会纪要', notes: '', loc: '', cal: 'work', tags: [],
        start: t(0) + 'T16:00', end: t(0) + 'T17:00', allDay: false, repeat: 'none', reminders: [], exdates: [], attach: [] },
      { id: 'e5', title: '钢琴课', notes: '', loc: '琴房 5', cal: 'life', tags: [],
        start: t(0) + 'T17:30', end: t(0) + 'T18:00', allDay: false, repeat: 'weekly', reminders: [{ id: 'er4', offset: 30 }], exdates: [], attach: [] },
      { id: 'e6', title: '和朋友吃饭', notes: '老地方。', loc: '南门小馆', cal: 'life', tags: [],
        start: t(0) + 'T18:30', end: t(0) + 'T19:30', allDay: false, repeat: 'none', reminders: [], exdates: [], attach: [] },
      { id: 'e7', title: '朋友生日', notes: '', loc: '', cal: 'life', tags: [],
        start: t(1) + 'T19:00', end: t(1) + 'T21:00', allDay: false, repeat: 'none', reminders: [{ id: 'er5', offset: 1440 }], exdates: [], attach: [] },
      { id: 'e8', title: '午餐账单', notes: '和同事 AA。', loc: '公司食堂', cal: 'life', tags: [],
        start: t(2) + 'T11:00', end: t(2) + 'T12:00', allDay: false, repeat: 'none', reminders: [], exdates: [], attach: [] },
      { id: 'e9', title: '电话客服', notes: '宽带续签咨询。', loc: '', cal: 'home', tags: [],
        start: t(-1) + 'T15:30', end: t(-1) + 'T15:50', allDay: false, repeat: 'none', reminders: [], exdates: [], attach: [] },
      { id: 'e10', title: '团队团建', notes: '', loc: '西山步道', cal: 'work', tags: [],
        start: t(3) + 'T00:00', end: t(3) + 'T23:59', allDay: true, repeat: 'none', reminders: [], exdates: [], attach: [] },
      { id: 'e11', title: '提交周报', notes: '', loc: '', cal: 'work', tags: [],
        start: t(1) + 'T17:00', end: t(1) + 'T17:30', allDay: false, repeat: 'none', reminders: [], exdates: [], attach: [] },
    ];
    const tags = [
      { id: 'tg1', name: '论文', color: '#7D5416' }, { id: 'tg2', name: '学校', color: '#5F7183' },
      { id: 'tg3', name: '工作坊', color: '#5E7A64' }, { id: 'tg4', name: '评审', color: '#8A7B5F' },
      { id: 'tg5', name: '提案', color: '#7D6E86' }, { id: 'tg6', name: '转账', color: '#A8481E' },
      { id: 'tg7', name: '报销', color: '#7D5416' }, { id: 'tg8', name: '复盘', color: '#5F7183' },
    ];
    const trash = [
      { id: 'tr1', kind: 'todo', at: t(-1), todo: { id: 'tx1', title: '整理旧照片', cal: 'life', priority: 0, tags: [], due: { kind: 'none' }, allocs: [], repeat: 'none', reminders: [], subtasks: [], attach: [], done: false } },
      { id: 'tr2', kind: 'event', at: t(-2), event: { id: 'ex1', title: '旧版发布评审', cal: 'legacy', tags: [], start: t(-9) + 'T14:00', end: t(-9) + 'T15:00', allDay: false, repeat: 'none', reminders: [], exdates: [], attach: [], notes: '', loc: '旧办公室' } },
    ];
    return {
      todos, events, tags, trash,
      calendars: Object.values(CAL).map((c) => ({ ...c })),
      defaultCal: 'personal',
      importedUIDs: [],
      meta: { createdAt: TODAY, backupAt: null },
    };
  }

  /* ---------------- state ---------------- */
  const LS = 'dayspark.r9.1';
  const prefs0 = { theme: 'system', accent: 'terracotta', lang: 'zh', startup: 'today', aiOn: true, showDone: true, todoPref: { meta: true, due: true } };
  const S = DS.S = {
    ...prefs0,
    view: 'today',
    browse: TODAY,
    calView: 'month',
    todoMode: 'all',
    todoFilter: { cal: null, tag: null },
    detail: null,
    planOpen: true,
    calHidden: [],
    search: { open: false, q: '', sel: -1, tick: 0, shown: 8 },
    settings: { open: false, section: 'general' },
    accountOpen: false,
    aiOpen: false,
    aiCfgOpen: false,
    dataOpen: null,
    overlay: null,
    composer: null,
    meSub: null,
    mobileTab: 'today',
    mobileCalView: 'month',
    mobileCalSel: null,
    toasts: [],
    aiLog: [],
    account: { loggedIn: true, email: 'demo@dayspark.app', server: 'https://sync.dayspark.app', pw: '' },
    sync: { state: 'synced', last: TODAY + ' 08:42', pending: 0, busy: false },
    calReturn: null,
    onboarding: false,
  };

  function clone(o) { return JSON.parse(JSON.stringify(o)); }
  let D = seed();
  DS.TODAY = TODAY;

  function load() {
    try {
      const raw = localStorage.getItem(LS);
      if (!raw) return;
      const saved = JSON.parse(raw);
      if (saved.prefs) Object.assign(S, saved.prefs);
      if (saved.data && Array.isArray(saved.data.todos)) D = saved.data;
      if (saved.aiLog) S.aiLog = saved.aiLog;
    } catch (e) { /* a corrupt local copy must never block the app */ }
  }
  load();

  function persist() {
    try {
      const prefs = { theme: S.theme, accent: S.accent, lang: S.lang, startup: S.startup, aiOn: S.aiOn, showDone: S.showDone, todoPref: S.todoPref };
      localStorage.setItem(LS, JSON.stringify({ prefs, data: D, aiLog: S.aiLog.slice(-6) }));
    } catch (e) { /* storage full is non-fatal */ }
  }

  DS.D = D;
  DS.U2 = { pad, isoOf, parseISO, TODAY, addD, diffD, wd, md, mdShort, ymd, rel, weekStart, mins, clock, durTxt, nowMin, nearest30, mondayIndex, railWindow };
  DS.monthLabel = (b) => { const p = b.split('-').map(Number); return p[0] + ' 年 ' + p[1] + ' 月'; };
  DS.monthDays = (browse) => {
    const first = parseISO(browse.slice(0, 8) + '01');
    const start = weekStart(isoOf(first));
    return Array.from({ length: 42 }, (_, i) => addD(start, i));
  };
  DS.weekDays = (date) => { const s = weekStart(date); return Array.from({ length: 7 }, (_, i) => addD(s, i)); };
  DS.CAL = CAL;
  DS.ACCENTS = ACCENTS;
  DS.U = { pad, isoOf, parseISO, TODAY, addD, diffD, wd, md, mdShort, ymd, rel, weekStart, mins, clock, durTxt, nowMin, nearest30, mondayIndex, railWindow };
  DS.uid = uid;
  DS.persist = persist;
  DS.resetData = () => { D = seed(); DS.D = D; persist(); };
  DS.setData = (d) => { D = d; DS.D = D; };
  DS.nowIso = () => isoOf(new Date());

  /* ---------------- lookups ---------------- */
  DS.todo = (id) => D.todos.find((x) => x.id === id);
  DS.ev = (id) => D.events.find((x) => x.id === id);
  DS.tag = (id) => D.tags.find((x) => x.id === id);
  DS.cal = (id) => D.calendars.find((x) => x.id === id);
  DS.calName = (id) => (DS.cal(id) || { name: '已删除的日历' }).name;
  DS.isDark = () => (S.theme === 'dark') || (S.theme === 'system' && window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches);
  DS.cat = (id) => {
    const c = DS.cal(id) || { color: '#5E6158', dcolor: '#ABADA4', bg: null };
    const col = DS.isDark() ? c.dcolor : c.color;
    return { id, col, name: c.name, bg: 'color-mix(in oklab, ' + col + ' ' + (DS.isDark() ? '20%' : '11%') + ', var(--surface))', ink: DS.isDark() ? '#ECECE6' : '#3F413A' };
  };
  DS.catVars = (id) => { const c = DS.cat(id); return `--cat:${c.col};--cat-bg:${c.bg};--cat-ink:${c.ink}`; };
  DS.tagCol = (name) => { const t = D.tags.find((x) => x.name === name); return t ? t.color : '#5E6158'; };
  DS.defaultCal = () => DS.cal(D.defaultCal) || D.calendars[0] || { id: 'personal', name: '个人' };
  DS.calVisible = (id) => !S.calHidden.includes(id);

  /* ---------------- todo semantics ---------------- */
  DS.isDone = (t, date) => {
    if (!t) return false;
    if (t.repeat && t.repeat !== 'none') return !!(t.occDone && t.occDone[date || TODAY]);
    return !!t.done;
  };
  DS.activeAllocs = (t) => (t.allocs || []).filter((a) => a.date >= TODAY);
  DS.unscheduled = () => D.todos.filter((t) => !DS.isDone(t) && DS.activeAllocs(t).length === 0);
  DS.dueDate = (t) => (t.due && t.due.kind !== 'none' ? t.due.date : null);
  DS.dueAt = (t) => t.due && t.due.kind === 'datetime';
  DS.occursOn = (t, date) => {
    if (!t.repeat || t.repeat === 'none') return false;
    if (date < (t.occStart || TODAY)) return false;
    const start = t.occStart || TODAY;
    if (t.repeat === 'daily') return true;
    if (t.repeat === 'weekly') return ((parseISO(date).getDay() - parseISO(start).getDay()) % 7 + 7) % 7 === 0;
    if (t.repeat === 'monthly') return parseISO(date).getDate() === parseISO(start).getDate();
    return false;
  };
  DS.isOverdue = (t) => {
    if (t.repeat && t.repeat !== 'none') return false;
    const d = DS.dueDate(t); return !!d && d < TODAY && !DS.isDone(t);
  };
  DS.isDueToday = (t) => {
    if (t.repeat && t.repeat !== 'none') return DS.occursOn(t, TODAY) && !DS.isDone(t, TODAY);
    const d = DS.dueDate(t); return !!d && d === TODAY && !DS.isDone(t);
  };
  DS.dueChip = (t, date) => {
    const d = t.due;
    if (!d || d.kind === 'none') return null;
    const recurring = !!(t.repeat && t.repeat !== 'none');
    const day = recurring ? (date || TODAY) : d.date;
    const time = d.kind === 'datetime' ? d.time + ' ' : '';
    if (day < TODAY && !DS.isDone(t, day)) return { txt: mdShort(day) + (time ? ' ' + d.time : '') + ' 截止', red: true };
    if (day === TODAY) return { txt: (d.kind === 'datetime' ? d.time + ' ' : '今天') + '截止', red: false };
    return { txt: (recurring ? rel(day) : rel(day)) + (time ? ' ' + d.time : '') + '截止', red: false };
  };

  /* recurring todo occurrence on a date */
  DS.todoOccDates = (t, from, to) => {
    const out = [];
    if (!t.repeat || t.repeat === 'none') return out;
    let d = t.occStart || (t.due && t.due.date) || TODAY;
    while (d < from) { d = addD(d, t.repeat === 'daily' ? 1 : 7); }
    for (; d <= to; d = addD(d, t.repeat === 'daily' ? 1 : 7)) out.push(d);
    return out;
  };
  DS.missedOccurrences = () => {
    const out = [];
    for (const t of D.todos) {
      if (!t.repeat || t.repeat === 'none') continue;
      const dates = DS.todoOccDates(t, addD(TODAY, -7), addD(TODAY, -1)).filter((d) => !DS.isDone(t, d));
      if (dates.length) out.push({ todo: t, date: dates[dates.length - 1], missed: dates.length, dates });
    }
    return out.sort((a, b) => b.date.localeCompare(a.date));
  };
  DS.todoDoneOn = (t, date) => {
    if (t.repeat && t.repeat !== 'none') return !!(t.occDone && t.occDone[date]);
    return !!t.done && t.doneAt === date;
  };

  /* ---------------- events / occurrences ---------------- */
  DS.eventStart = (e) => e.start.slice(0, 10);
  DS.evOccursOn = (e, date) => {
    const sd = e.start.slice(0, 10);
    if (e.allDay && e.end) {
      const ed = e.end.slice(0, 10);
      if (date >= sd && date <= ed && e.repeat === 'daily') return true;
    }
    if (e.exdates && e.exdates.includes(date)) return false;
    if (!e.repeat || e.repeat === 'none') return sd === date;
    if (date < sd) return false;
    if (e.seriesEnd && date > e.seriesEnd) return false;
    const base = parseISO(sd), cur = parseISO(date);
    if (e.repeat === 'daily') return ((cur - base) / 864e5) % 1 === 0;
    if (e.repeat === 'weekly') return cur.getDay() === base.getDay();
    if (e.repeat === 'monthly') return cur.getDate() === base.getDate();
    return false;
  };
  DS.eventsOn = (date) => D.events.filter((e) => DS.calVisible(e.cal) && DS.evOccursOn(e, date))
    .sort((a, b) => (a.allDay === b.allDay ? a.start.localeCompare(b.start) : a.allDay ? -1 : 1));
  DS.allDayOn = (date) => DS.eventsOn(date).filter((e) => e.allDay);
  DS.timedOn = (date) => DS.eventsOn(date).filter((e) => !e.allDay);
  DS.allocsOn = (date) => {
    const out = [];
    for (const t of D.todos) {
      if (!t.allocs) continue;
      if (!DS.calVisible(t.cal)) continue;
      t.allocs.filter((a) => a.date === date).forEach((a) => out.push({ alloc: a, todo: t }));
    }
    return out.sort((a, b) => a.alloc.start.localeCompare(b.alloc.start));
  };
  DS.blocksOn = (date) => {
    const out = [];
    DS.timedOn(date).forEach((e) => out.push({ type: 'event', ref: e, start: e.start.slice(11, 16), end: e.end.slice(11, 16), cal: e.cal, title: e.title }));
    DS.allocsOn(date).forEach(({ alloc, todo }) => out.push({ type: 'alloc', ref: todo, alloc, start: alloc.start, end: alloc.end, cal: todo.cal, title: todo.title }));
    return out;
  };
  DS.dueMarkers = (date) => D.todos.filter((t) => {
    if (!DS.calVisible(t.cal)) return false;
    const d = t.due;
    if (!d || d.kind !== 'datetime') return false;
    if (t.repeat && t.repeat !== 'none') return DS.occursOn(t, date);
    return d.date === date;
  }).map((t) => ({ todo: t, time: t.due.time }));

  /* sorted agenda items for a date — right column of Today and Day view */
  DS.agenda = (date) => {
    const items = [];
    DS.eventsOn(date).forEach((e) => items.push({ kind: 'event', ev: e, allDay: e.allDay, at: e.allDay ? '00:00' : e.start.slice(11, 16) }));
    DS.allocsOn(date).forEach(({ alloc, todo }) => items.push({ kind: 'alloc', todo, alloc, at: alloc.start }));
    DS.dueMarkers(date).forEach(({ todo, time }) => items.push({ kind: 'due', todo, at: time }));
    return items.sort((a, b) => {
      if (!!a.allDay !== !!b.allDay) return a.allDay ? -1 : 1;
      if (a.at !== b.at) return a.at.localeCompare(b.at);
      const rank = { event: 0, alloc: 1, due: 2 }; return rank[a.kind] - rank[b.kind];
    });
  };

  /* ---------------- today groups ---------------- */
  DS.todayGroups = () => {
    const dueToday = D.todos.filter((t) => DS.isDueToday(t) && !DS.isDone(t))
      .sort((a, b) => {
        const at = a.due.kind === 'datetime' ? a.due.time : '23:59', bt = b.due.kind === 'datetime' ? b.due.time : '23:59';
        return at === bt ? b.priority - a.priority : at.localeCompare(bt);
      });
    const missed = DS.missedOccurrences();
    const overdue = D.todos.filter((t) => DS.isOverdue(t)).sort((a, b) => a.due.date.localeCompare(b.due.date));
    const done = D.todos.filter((t) => DS.todoDoneOn(t, TODAY));
    return { dueToday, missed, overdue, done };
  };
  DS.todayDue = () => D.todos.filter((t) => DS.isDueToday(t));

  /* ---------------- calendars helper ---------------- */
  DS.monthDays = (browse) => {
    const first = parseISO(browse.slice(0, 8) + '01');
    const start = weekStart(isoOf(first));
    return Array.from({ length: 42 }, (_, i) => addD(start, i));
  };
  DS.monthLabel = (browse) => { const p = browse.split('-').map(Number); return p[0] + ' 年 ' + p[1] + ' 月'; };
  DS.weekDays = (date) => { const s = weekStart(date); return Array.from({ length: 7 }, (_, i) => addD(s, i)); };
  DS.hasContent = (d) => DS.eventsOn(d).length > 0 || DS.allocsOn(d).length > 0 || DS.dueMarkers(d).length > 0;

  /* ---------------- composer draft ---------------- */
  DS.newDraft = (type, origin) => {
    const dz = DS.defaultCal().id;
    const d = {
      type: type || 'todo', open: true, title: '', more: false, origin: origin || 'today',
      cal: dz, tags: [], notes: '', remind: null, nlp: null, manual: {},
      todo: { due: { kind: 'none', date: null, time: null }, alloc: null, priority: 0, repeat: 'none' },
      event: { date: S.browse, start: null, end: null, allDay: false, loc: '', repeat: 'none' },
    };
    if (origin === 'calendar') {
      const now = DS.U.nowMin();
      if (S.browse === TODAY) { d.event.start = clock(now - (now % 30)); d.event.end = clock(Math.min(1430, (now - (now % 30)) + 30)); }
      else { d.event.start = '09:00'; d.event.end = '10:00'; }
    } else if (origin === 'widget-event') {
      d.type = 'event'; d.event.start = clock(nearest30(nowMin())); d.event.end = clock(nearest30(nowMin()) + 60);
    }
    return d;
  };

  /* ---------------- breakpoints ---------------- */
  DS.bp = () => {
    const w = window.innerWidth;
    if (w < 1000) return 'mobile';
    if (w < 1180) return 'narrow';
    if (w < 1440) return 'wide';
    return 'xwide';
  };
  DS.isMobile = () => DS.bp() === 'mobile';

  DS.getS = () => S;
  DS.state = S;
})();

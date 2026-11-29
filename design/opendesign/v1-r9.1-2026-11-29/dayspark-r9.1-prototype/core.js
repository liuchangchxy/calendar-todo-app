/* DaySpark R9.1 · core — time, recurrence, objects, navigation state.
   UI reads from here. Nothing here reads from the DOM except persist(). */
(function () {
  'use strict';
  const DS = (window.DS = window.DS || {});

  /* ---------------- time ---------------- */
  const pad = (n) => String(n).padStart(2, '0');
  const isoOf = (d) => d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate());
  const parseISO = (s) => { const p = String(s).slice(0, 10).split('-').map(Number); return new Date(p[0], p[1] - 1, p[2]); };
  const todayISO = () => isoOf(new Date());
  const addD = (s, n) => { const d = parseISO(s); d.setDate(d.getDate() + n); return isoOf(d); };
  const diffD = (a, b) => Math.round((parseISO(a) - parseISO(b)) / 864e5);
  const WD = ['日', '一', '二', '三', '四', '五', '六'];
  const WD2 = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];
  const wd = (s) => WD[parseISO(s).getDay()];
  const md = (s) => { const p = String(s).split('-').map(Number); return p[1] + ' 月 ' + p[2] + ' 日'; };
  const mdShort = (s) => { const p = String(s).split('-').map(Number); return p[1] + '/' + p[2]; };
  const ymd = (s) => { const p = String(s).split('-').map(Number); return p[0] + ' 年 ' + p[1] + ' 月 ' + p[2] + ' 日'; };
  const rel = (s) => {
    const n = diffD(s, todayISO());
    if (n === 0) return '今天'; if (n === 1) return '明天'; if (n === 2) return '后天'; if (n === -1) return '昨天';
    if (n > 2 && n < 7) return '周' + wd(s); if (n < -1 && n > -8) return '周' + wd(s);
    if (n >= 7 && n < 14) return '下周' + wd(s);
    return md(s);
  };
  const weekStart = (s) => { const c = parseISO(s).getDay(); return addD(s, c === 0 ? -6 : 1 - c); };
  const mins = (t) => { const p = String(t || '00:00').split(':').map(Number); return p[0] * 60 + (p[1] || 0); };
  const clock = (m) => { m = Math.max(0, Math.min(1440, Math.round(m))); return pad(Math.floor(m / 60)) + ':' + pad(m % 60); };
  const durTxt = (a, b) => { const d = mins(b) - mins(a); if (d <= 0) return '0 分钟'; const h = Math.floor(d / 60), m = d % 60; return (h ? h + ' 小时' : '') + (m ? (h ? ' ' : '') + m + ' 分钟' : ''); };
  const nowMin = () => { const d = new Date(); return d.getHours() * 60 + d.getMinutes(); };
  const nearest30up = (m) => { const r = Math.ceil(m / 30) * 30; return r >= 1440 ? 0 : r; };
  const mondayIndex = (s) => (parseISO(s).getDay() + 6) % 7;
  const weekDayIdx = (s) => (parseISO(s).getDay() === 0 ? 7 : parseISO(s).getDay()); /* 1..7 Mon..Sun */

  /* Combine a date + time into a full local timestamp `YYYY-MM-DDTHH:MM` */
  const stamp = (date, time) => date + 'T' + (time || '00:00');
  const stampDate = (s) => String(s || '').slice(0, 10);
  const stampTime = (s) => String(s || '').slice(11, 16);
  const stampMin = (s) => mins(stampTime(s));
  const stampAddMin = (s, n) => {
    const d = parseISO(s);
    d.setMinutes(stampMin(s) + n); /* set the clock explicitly: parseISO is midnight-only */
    return isoOf(d) + 'T' + pad(d.getHours()) + ':' + pad(d.getMinutes());
  };
  const durMin = (a, b) => Math.round((parseISO(b.slice(0, 10)) - parseISO(a.slice(0, 10))) / 864e5) * 1440 + (stampMin(b) - stampMin(a));

  /* ---------------- ids ---------------- */
  let seq = 0;
  const uid = (p) => (p || 'id') + '-' + Date.now().toString(36) + '-' + (++seq).toString(36);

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
    const t = (n) => addD(todayISO(), n);
    const rep = (freq, extra) => ({ freq, interval: 1, byWeekday: [], until: null, count: null, ...(extra || {}) });
    const todos = [
      { id: 't1', title: '写论文第三章', notes: '先写方法部分的图表说明，再补讨论。', cal: 'study', priority: 3, tags: ['tg1', 'tg2'],
        due: { hasTime: true, date: t(0), time: '17:00' }, repeat: null,
        allocs: [{ id: 'a1', date: t(0), start: '15:00', end: '16:30' }],
        reminders: [{ id: 'r1', at: t(0) + 'T16:45' }], subtasks: [], attach: [{ id: 'f1', name: '实验记录.csv', size: 2400, remote: true }], done: false },
      { id: 't2', title: '提交报告', notes: '', cal: 'work', priority: 2, tags: [],
        due: { hasTime: true, date: t(0), time: '17:00' }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't3', title: '写 Q4 提案初稿', notes: '', cal: 'work', priority: 1, tags: ['tg5'],
        due: { hasTime: false, date: t(0), time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't4', title: '服药记录', notes: '', cal: 'health', priority: 1, tags: [],
        due: { hasTime: true, date: t(-1), time: '21:00' }, repeat: rep('daily'), occDone: (() => { const o = {}; for (let i = 14; i >= 2; i--) o[t(-i)] = true; return o; })(), occStart: t(-14), allocs: [], reminders: [{ id: 'r2', at: t(0) + 'T21:00' }], subtasks: [], attach: [], done: false },
      { id: 't5', title: '缴电费', notes: '', cal: 'home', priority: 2, tags: [],
        due: { hasTime: false, date: t(-3), time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't6', title: '给房东转房租 ¥3,800', notes: '', cal: 'home', priority: 2, tags: ['tg6'],
        due: { hasTime: false, date: t(-2), time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't7', title: '续签宽带合同', notes: '带上身份证复印件。', cal: 'home', priority: 1, tags: [],
        due: { hasTime: false, date: t(-4), time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't8', title: '整理报销单', notes: '', cal: 'work', priority: 0, tags: ['tg7'],
        due: { hasTime: false, date: t(2), time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't9', title: '预约 12 月体检', notes: '', cal: 'health', priority: 0, tags: [],
        due: { hasTime: false, date: t(6), time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't10', title: '整理实验数据', notes: '', cal: 'study', priority: 1, tags: ['tg1'],
        due: { hasTime: false, date: null, time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't11', title: '回设计团队邮件', notes: '', cal: 'work', priority: 1, tags: [],
        due: { hasTime: false, date: null, time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't12', title: '给妈妈回电话', notes: '', cal: 'life', priority: 0, tags: [],
        due: { hasTime: false, date: null, time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't13', title: '读完《设计中的设计》', notes: '', cal: 'study', priority: 0, tags: [],
        due: { hasTime: false, date: null, time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't14', title: '更新简历', notes: '', cal: 'work', priority: 1, tags: [],
        due: { hasTime: false, date: null, time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't15', title: '整理书桌', notes: '', cal: 'home', priority: 0, tags: [],
        due: { hasTime: false, date: null, time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't16', title: '每周复盘', notes: '', cal: 'work', priority: 1, tags: ['tg8'],
        due: { hasTime: false, date: t(1), time: null }, repeat: rep('weekly', { byWeekday: [1] }), occDone: {}, occStart: t(-21), allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't17', title: '季度复盘', notes: '', cal: 'work', priority: 2, tags: [],
        due: { hasTime: false, date: t(0), time: null }, repeat: null, allocs: [{ id: 'a2', date: t(0), start: '10:00', end: '11:00' }], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't18', title: '整理会议纪要', notes: '', cal: 'work', priority: 0, tags: [],
        due: { hasTime: false, date: t(0), time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't19', title: '拟 Q4 复盘提纲', notes: '', cal: 'work', priority: 0, tags: [],
        due: { hasTime: false, date: t(0), time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't20', title: '打印合同', notes: '', cal: 'home', priority: 0, tags: [],
        due: { hasTime: false, date: t(0), time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false },
      { id: 't21', title: '回复客户邮件', notes: '', cal: 'work', priority: 1, tags: [],
        due: { hasTime: false, date: t(0), time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: true, doneAt: t(0) },
      { id: 't22', title: '晨间拉伸', notes: '', cal: 'health', priority: 0, tags: [],
        due: { hasTime: false, date: null, time: null }, repeat: rep('daily'), occDone: (() => { const o = { [t(0)]: true }; for (let i = 30; i >= 1; i--) o[t(-i)] = true; return o; })(), occStart: t(-30), allocs: [], reminders: [], subtasks: [], attach: [], done: false },
    ];
    const events = [
      { id: 'e1', title: '设计冲刺', notes: '全天工作坊，带电脑。', loc: '会议室 A', cal: 'work', tags: ['tg3'],
        start: t(-3) + 'T00:00', end: t(0) + 'T23:59', allDay: true, repeat: rep('daily', { until: t(0) }), occStart: t(-3), reminders: [{ id: 'er1', at: t(-3) + 'T08:50' }], exdates: [], attach: [] },
      { id: 'e2', title: '设计评审', notes: '评审 R9.1 原型三个主页面。', loc: '3F 会议室', cal: 'work', tags: ['tg4'],
        start: t(0) + 'T10:00', end: t(0) + 'T11:00', allDay: false, repeat: null, reminders: [{ id: 'er2', at: t(0) + 'T09:45' }], exdates: [], attach: [] },
      { id: 'e3', title: '牙医复诊', notes: '', loc: '口腔医院 2 楼', cal: 'health', tags: [],
        start: t(0) + 'T14:30', end: t(0) + 'T15:15', allDay: false, repeat: null, reminders: [{ id: 'er3', at: t(0) + 'T13:30' }], exdates: [], attach: [] },
      { id: 'e4', title: '整理周会纪要', notes: '', loc: '', cal: 'work', tags: [],
        start: t(0) + 'T16:00', end: t(0) + 'T17:00', allDay: false, repeat: null, reminders: [], exdates: [], attach: [] },
      { id: 'e5', title: '钢琴课', notes: '', loc: '琴房 5', cal: 'life', tags: [],
        start: t(0) + 'T17:30', end: t(0) + 'T18:00', allDay: false, repeat: rep('weekly', { byWeekday: [weekDayIdx(t(0))] }), occStart: t(0), reminders: [{ id: 'er4', at: t(0) + 'T17:00' }], exdates: [], attach: [] },
      { id: 'e6', title: '和朋友吃饭', notes: '老地方。', loc: '南门小馆', cal: 'life', tags: [],
        start: t(0) + 'T18:30', end: t(0) + 'T19:30', allDay: false, repeat: null, reminders: [], exdates: [], attach: [] },
      { id: 'e7', title: '朋友生日', notes: '', loc: '', cal: 'life', tags: [],
        start: t(1) + 'T19:00', end: t(1) + 'T21:00', allDay: false, repeat: null, reminders: [{ id: 'er5', at: t(0) + 'T19:00' }], exdates: [], attach: [] },
      { id: 'e8', title: '午餐账单', notes: '和同事 AA。', loc: '公司食堂', cal: 'life', tags: [],
        start: t(2) + 'T11:00', end: t(2) + 'T12:00', allDay: false, repeat: null, reminders: [], exdates: [], attach: [] },
      { id: 'e9', title: '电话客服', notes: '宽带续签咨询。', loc: '', cal: 'home', tags: [],
        start: t(-1) + 'T15:30', end: t(-1) + 'T15:50', allDay: false, repeat: null, reminders: [], exdates: [], attach: [] },
      { id: 'e10', title: '团队团建', notes: '', loc: '西山步道', cal: 'work', tags: [],
        start: t(3) + 'T00:00', end: t(3) + 'T23:59', allDay: true, repeat: null, reminders: [], exdates: [], attach: [] },
      { id: 'e11', title: '提交周报', notes: '', loc: '', cal: 'work', tags: [],
        start: t(1) + 'T17:00', end: t(1) + 'T17:30', allDay: false, repeat: null, reminders: [], exdates: [], attach: [] },
    ];
    const tags = [
      { id: 'tg1', name: '论文', color: '#7D5416' }, { id: 'tg2', name: '学校', color: '#5F7183' },
      { id: 'tg3', name: '工作坊', color: '#5E7A64' }, { id: 'tg4', name: '评审', color: '#8A7B5F' },
      { id: 'tg5', name: '提案', color: '#7D6E86' }, { id: 'tg6', name: '转账', color: '#A8481E' },
      { id: 'tg7', name: '报销', color: '#7D5416' }, { id: 'tg8', name: '复盘', color: '#5F7183' },
    ];
    const trash = [
      { id: 'tr1', kind: 'todo', at: t(-1), todo: { id: 'tx1', title: '整理旧照片', cal: 'life', priority: 0, tags: [], due: { hasTime: false, date: null, time: null }, allocs: [], repeat: null, reminders: [], subtasks: [], attach: [], done: false } },
      { id: 'tr2', kind: 'event', at: t(-2), event: { id: 'ex1', title: '旧版发布评审', cal: 'legacy', tags: [], start: t(-9) + 'T14:00', end: t(-9) + 'T15:00', allDay: false, repeat: null, reminders: [], exdates: [], attach: [], notes: '', loc: '旧办公室' } },
    ];
    return {
      todos, events, tags, trash,
      calendars: Object.values(CAL).map((c) => ({ ...c })),
      defaultCal: 'personal',
      importedUIDs: [],
      meta: { createdAt: todayISO(), backupAt: null },
    };
  }

  /* ---------------- state ---------------- */
  const LS = 'dayspark.r9.1';
  const prefs0 = { theme: 'system', accent: 'terracotta', lang: 'zh', startup: 'today', aiOn: true, showDone: true, todoPref: { meta: true, due: true } };
  const S = DS.S = {
    ...prefs0,
    view: 'today',
    browse: todayISO(),
    calView: 'month',
    todoMode: 'all',
    todoFilter: { cal: null, tag: null },
    detail: null,
    planOpen: true,
    calHidden: [],
    search: { open: false, q: '', sel: -1, shown: 8, return: null },
    aux: null,
    settings: { open: false, section: 'general', edit: null },
    accountOpen: false,
    aiOpen: false,
    aiCfgOpen: false,
    dataOpen: null,
    composer: null,
    mobTab: 'today',
    mobCalView: 'month',
    mobStack: [],
    railStart: addD(todayISO(), -1),
    exp: {},
    scroll: {},
    recentDone: null,
    storFail: false,
    todayKey: todayISO(),
    aiLog: [],
    account: { loggedIn: true, email: 'demo@dayspark.app', server: 'https://sync.dayspark.app', pw: '' },
    sync: { state: 'synced', last: todayISO() + ' 08:42', pending: 0, busy: false },
    lastAppliedAI: null,
    onboarded: false,
  };

  /* live TODAY — computed from the real clock, not frozen at load */
  Object.defineProperty(S, 'today', { get: () => todayISO(), configurable: true });

  function clone(o) { return JSON.parse(JSON.stringify(o)); }
  let D = seed();

  /* ---------------- migration / normalization ---------------- */
  const freqMap = { daily: 'daily', weekly: 'weekly', monthly: 'monthly', yearly: 'yearly' };
  function normRepeat(raw, startDate, weekday) {
    if (!raw || raw === 'none') return null;
    if (typeof raw === 'string') {
      const f = freqMap[raw] || null;
      if (!f) return null;
      return { freq: f, interval: 1, byWeekday: f === 'weekly' ? [weekday || weekDayIdx(startDate || todayISO())] : [], until: null, count: null };
    }
    if (!raw.freq) return null;
    return {
      freq: freqMap[raw.freq] || 'daily', interval: Math.max(1, +raw.interval || 1),
      byWeekday: (raw.byWeekday || []).map(Number).filter((n) => n >= 1 && n <= 7),
      until: raw.until || null, count: raw.count || null,
    };
  }
  function normReminders(list, fallbackIso) {
    return (list || []).map((r) => r && r.at ? r : { id: uid('r'), at: r && fallbackIso ? fallbackIso : fallbackIso }).filter((r) => r.at);
  }
  function tagIdByName(name) {
    let t = D.tags.find((x) => x.name === name);
    if (!t) { t = { id: uid('tg'), name, color: '#5E6158' }; D.tags.push(t); }
    return t.id;
  }

  function normalize(data) {
    const out = data;
    out.tags = Array.isArray(out.tags) ? out.tags : [];
    out.tags.forEach((tg) => { if (!tg.id) tg.id = uid('tg'); });
    out.calendars = Array.isArray(out.calendars) && out.calendars.length ? out.calendars : Object.values(CAL).map((c) => ({ ...c }));
    out.calendars.forEach((c) => { if (!c.dcolor) c.dcolor = c.color; });
    if (!out.calendars.find((c) => c.id === out.defaultCal)) out.defaultCal = out.calendars[0].id;
    out.importedUIDs = Array.isArray(out.importedUIDs) ? out.importedUIDs : [];
    out.trash = Array.isArray(out.trash) ? out.trash : [];

    out.todos = Array.isArray(out.todos) ? out.todos : [];
    out.events = Array.isArray(out.events) ? out.events : [];

    out.todos.forEach((t) => {
      t.tags = (t.tags || []).map((x) => (String(x).indexOf('tg') === 0 && out.tags.some((y) => y.id === x)) ? x : tagIdByName(x));
      if (t.due && t.due.kind) { /* legacy shape */ const k = t.due.kind; t.due = { hasTime: k === 'datetime', date: t.due.date || null, time: t.due.time || null }; }
      if (!t.due) t.due = { hasTime: false, date: null, time: null };
      if (t.due.hasTime === undefined) t.due.hasTime = !!t.due.time;
      t.repeat = normRepeat(t.repeat, t.occStart || t.due.date);
      if (t.repeat) {
        t.occStart = t.occStart || t.due.date || todayISO();
        t.occDone = t.occDone || {};
        if (t.repeat.freq === 'weekly' && !t.repeat.byWeekday.length) t.repeat.byWeekday = [weekDayIdx(t.occStart)];
      }
      t.priority = +t.priority || 0;
      t.subtasks = Array.isArray(t.subtasks) ? t.subtasks : [];
      t.allocs = Array.isArray(t.allocs) ? t.allocs : [];
      t.allocs.forEach((a) => { if (!a.id) a.id = uid('a'); });
      const fallback = t.due.date ? stamp(t.due.date, t.due.hasTime ? t.due.time : '09:00') : null;
      t.reminders = (t.reminders || []).map((r) => {
        if (r && r.at) return r;
        const at = fallback ? stampAddMin(fallback, -(r.offset || 0)) : null;
        return at ? { id: r.id || uid('r'), at } : null;
      }).filter(Boolean);
      t.attach = Array.isArray(t.attach) ? t.attach : [];
      if (typeof t.done !== 'boolean') t.done = false;
    });

    /* legacy checklist subtasks become real child todos */
    const children = [];
    out.todos.forEach((t) => {
      const legacy = t.subtasks.filter((s) => s && s.title);
      legacy.forEach((s) => {
        children.push({
          id: s.id || uid('t'), title: s.title, notes: '', cal: t.cal, priority: 0, tags: [],
          due: { hasTime: false, date: null, time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [],
          done: !!s.done, doneAt: s.done ? todayISO() : null, parentId: t.id,
        });
      });
      t.subtasks = [];
    });
    out.todos = out.todos.concat(children);

    out.events.forEach((e) => {
      e.tags = (e.tags || []).map((x) => (String(x).indexOf('tg') === 0 && out.tags.some((y) => y.id === x)) ? x : tagIdByName(x));
      if (!e.start) e.start = todayISO() + 'T00:00';
      if (!e.end) e.end = e.start;
      e.repeat = normRepeat(e.repeat, e.occStart || e.start.slice(0, 10));
      if (e.repeat) {
        e.occStart = e.occStart || e.start.slice(0, 10);
        if (e.seriesEnd && !e.repeat.until) e.repeat.until = e.seriesEnd;
        delete e.seriesEnd;
        if (e.repeat.freq === 'weekly' && !e.repeat.byWeekday.length) e.repeat.byWeekday = [weekDayIdx(e.occStart)];
      }
      e.exdates = Array.isArray(e.exdates) ? e.exdates : [];
      e.reminders = (e.reminders || []).map((r) => {
        if (r && r.at) return r;
        const at = stampAddMin(e.start, -(r.offset || 0));
        return { id: r.id || uid('r'), at };
      });
      e.attach = Array.isArray(e.attach) ? e.attach : [];
      e.tags = e.tags.filter(Boolean);
    });

    out.trash.forEach((x) => {
      const o = x.todo || x.event; if (!o) return;
      o.tags = (o.tags || []).map((n) => (String(n).indexOf('tg') === 0 ? n : tagIdByName(n)));
      if (x.todo) { if (x.todo.due && x.todo.due.kind) x.todo.due = { hasTime: x.todo.due.kind === 'datetime', date: x.todo.due.date || null, time: x.todo.due.time || null }; }
    });
    return out;
  }

  function load() {
    try {
      const raw = localStorage.getItem(LS);
      if (!raw) return;
      const saved = JSON.parse(raw);
      if (saved.prefs) {
        Object.assign(S, saved.prefs);
        /* H06: the startup page preference actually decides the first screen */
        const st = saved.prefs.startup;
        if (st === 'todo' || st === 'calendar' || st === 'today') { S.view = st; S.mobTab = st; }
      }
      if (saved.data && Array.isArray(saved.data.todos)) D = saved.data;
      if (Array.isArray(saved.aiLog)) S.aiLog = saved.aiLog;
    } catch (e) { /* corrupt local copy must never block the app */ }
  }
  load();
  D = normalize(D);

  /* ---------------- persistence ---------------- */
  let lastFail = 0;
  function persist() {
    try {
      const prefs = { theme: S.theme, accent: S.accent, lang: S.lang, startup: S.startup, aiOn: S.aiOn, showDone: S.showDone, todoPref: S.todoPref, railStart: S.railStart, exp: S.exp };
      localStorage.setItem(LS, JSON.stringify({ prefs, data: D, aiLog: S.aiLog.slice(-6) }));
      S.storFail = false;
      return true;
    } catch (e) {
      S.storFail = true;
      if (Date.now() - lastFail > 4000 && DS.onStorageError) { lastFail = Date.now(); DS.onStorageError(e); }
      return false;
    }
  }

  DS.D = D;
  DS.persist = persist;
  DS.uid = uid;
  DS.normalize = normalize;
  DS.clone = clone;

  const U = {
    pad, isoOf, parseISO, addD, diffD, wd, md, mdShort, ymd, rel, weekStart, mins, clock, durTxt, nowMin,
    nearest30up, mondayIndex, weekDayIdx, stamp, stampDate, stampTime, stampMin, stampAddMin, durMin,
    railWindow: null, TODAY: null,
  };
  Object.defineProperty(U, 'TODAY', { get: todayISO, configurable: true, enumerable: true });
  DS.U = U;
  DS.U2 = U;
  Object.defineProperty(DS, 'TODAY', { get: todayISO, configurable: true, enumerable: true });
  DS.CAL = CAL;
  DS.ACCENTS = ACCENTS;
  DS.todayISO = todayISO;
  DS.nowStamp = () => todayISO() + 'T' + clock(nowMin());

  /* ---------------- lookups ---------------- */
  DS.todo = (id) => D.todos.find((x) => x.id === id);
  DS.ev = (id) => D.events.find((x) => x.id === id);
  DS.tag = (id) => D.tags.find((x) => x.id === id);
  DS.tagName = (id) => (DS.tag(id) || { name: '已删除标签' }).name;
  DS.tagCol = (id) => (DS.tag(id) || { color: '#5E6158' }).color;
  DS.cal = (id) => D.calendars.find((x) => x.id === id);
  DS.calName = (id) => (DS.cal(id) || { name: '已删除的日历' }).name;
  DS.defaultCal = () => DS.cal(D.defaultCal) || D.calendars[0];
  DS.isDark = () => (S.theme === 'dark') || (S.theme === 'system' && window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches);
  /* breakpoints are measured from the viewport, never cached across renders */
  DS.bp = () => {
    const w = (window.innerWidth || document.documentElement.clientWidth || 0);
    if (w < 1000) return 'mobile';
    if (w < 1180) return 'narrow';
    if (w < 1440) return 'wide';
    return 'xwide';
  };
  DS.isMobile = () => DS.bp() === 'mobile';
  DS.cat = (id) => {
    const c = DS.cal(id) || { color: '#5E6158', dcolor: '#ABADA4' };
    const col = DS.isDark() ? c.dcolor : c.color;
    return { id, col, name: c.name, bg: 'color-mix(in oklab, ' + col + ' ' + (DS.isDark() ? '20%' : '11%') + ', var(--surface))', ink: DS.isDark() ? '#ECECE6' : '#3F413A' };
  };
  DS.catVars = (id) => { const c = DS.cat(id); return `--cat:${c.col};--cat-bg:${c.bg};--cat-ink:${c.ink}`; };
  DS.calVisible = (id) => !S.calHidden.includes(id);

  /* ---------------- recurrence ---------------- */
  function weekSerial(date) { return Math.floor(diffD(weekStart(date), '1970-01-05') / 7); }
  function monthSerial(date) { const p = parseISO(date); return p.getFullYear() * 12 + p.getMonth(); }
  function repMatch(rep, start, date) {
    if (!rep) return date === start;
    if (!start || date < start) return false;
    if (rep.until && date > rep.until) return false;
    const iv = Math.max(1, rep.interval || 1);
    if (rep.freq === 'daily') return diffD(date, start) % iv === 0;
    if (rep.freq === 'weekly') {
      const w = weekSerial(date) - weekSerial(start);
      if (w < 0 || w % iv !== 0) return false;
      const wk = rep.byWeekday && rep.byWeekday.length ? rep.byWeekday : [weekDayIdx(start)];
      return wk.includes(weekDayIdx(date));
    }
    if (rep.freq === 'monthly') {
      const m = monthSerial(date) - monthSerial(start);
      if (m < 0 || m % iv !== 0) return false;
      return parseISO(date).getDate() === parseISO(start).getDate();
    }
    if (rep.freq === 'yearly') {
      const p = parseISO(date), q = parseISO(start);
      const y = p.getFullYear() - q.getFullYear();
      return y >= 0 && y % iv === 0 && p.getMonth() === q.getMonth() && p.getDate() === q.getDate();
    }
    return false;
  }
  DS.repMatch = repMatch;
  DS.repLabel = (rep) => {
    if (!rep) return '不重复';
    const iv = rep.interval || 1;
    if (rep.freq === 'daily') return iv === 1 ? '每天' : '每 ' + iv + ' 天';
    if (rep.freq === 'weekly') {
      const wd = (rep.byWeekday || []).slice().sort().map((n) => '周' + WD[n % 7]);
      return (iv === 1 ? '每' : '每 ' + iv + ' 周') + (wd.length ? ' · ' + wd.join('、') : '');
    }
    if (rep.freq === 'monthly') return iv === 1 ? '每月' : '每 ' + iv + ' 个月';
    if (rep.freq === 'yearly') return iv === 1 ? '每年' : '每 ' + iv + ' 年';
    return '不重复';
  };
  DS.repUntilLabel = (rep) => (rep && rep.until ? '至 ' + rel(rep.until) : '');

  /* recurring todo occurrences between dates (inclusive) */
  DS.todoOccDates = (t, from, to) => {
    const out = [];
    if (!t.repeat) return out;
    let d = t.occStart || todayISO();
    if (to < d) return out;
    if (from > d) d = from;
    for (; d <= to; d = addD(d, 1)) {
      if (repMatch(t.repeat, t.occStart, d)) out.push(d);
      if (out.length > 400) break;
    }
    return out;
  };
  DS.todoOn = (t, date) => (t.repeat ? repMatch(t.repeat, t.occStart, date) : (t.due.date === date) || (!!t.allocs && t.allocs.some((a) => a.date === date)));

  /* ---------------- todo semantics ---------------- */
  DS.isDone = (t, date) => {
    if (!t) return false;
    if (t.repeat) return !!(t.occDone && t.occDone[date || todayISO()]);
    return !!t.done;
  };
  DS.activeAllocs = (t, date) => (t.allocs || []).filter((a) => a.date >= (date || todayISO()) && DS.calVisible(t.cal));
  DS.dueDate = (t) => (t.due && t.due.date ? t.due.date : null);
  DS.unscheduled = () => D.todos.filter((t) => !t.parentId && !DS.isDone(t) && DS.dueVisible(t) && DS.activeAllocs(t).length === 0);
  DS.dueVisible = (t) => (t.repeat ? true : true);
  DS.dueIso = (t, date) => (t.due && t.due.date ? stamp(date || t.due.date, t.due.hasTime ? (t.due.time || '23:59') : '23:59') : null);
  DS.isOverdue = (t, date) => {
    if (!t || !t.due || !t.due.date) return false;
    const d = date || todayISO();
    const target = t.repeat ? d : t.due.date;
    const done = DS.isDone(t, target);
    if (done) return false;
    if (target < d) return true;
    if (target > d) return false;
    if (!t.due.hasTime) return false; /* date-only is due all day */
    return mins(t.due.time || '23:59') < nowMin();
  };
  DS.isDueToday = (t) => {
    if (!t.due || !t.due.date) return false;
    const d = todayISO();
    if (t.repeat) {
      if (!repMatch(t.repeat, t.occStart, d)) return false;
      return !DS.isDone(t, d) && !(t.due.hasTime && mins(t.due.time || '23:59') < nowMin());
    }
    return t.due.date === d && !DS.isDone(t);
  };
  DS.dueChip = (t, date) => {
    const d = t.due;
    if (!d || !d.date) return null;
    const recurring = !!t.repeat;
    const day = recurring ? (date || todayISO()) : d.date;
    const time = d.hasTime ? (d.time + ' ') : '';
    const target = day === todayISO() && d.hasTime ? (mins(d.time) < nowMin()) : day < todayISO();
    if (target && !DS.isDone(t, day)) return { txt: (day === todayISO() ? time : mdShort(day) + ' ' + time) + '截止', red: true };
    if (day === todayISO()) return { txt: (d.hasTime ? time : '今天') + '截止', red: false };
    return { txt: rel(day) + ' ' + time + '截止', red: day < todayISO() };
  };

  /* ---------------- events / occurrences ---------------- */
  DS.eventStart = (e) => e.start.slice(0, 10);
  DS.eventOccDate = (e) => (e.repeat ? e.occStart || e.start.slice(0, 10) : e.start.slice(0, 10));
  /* Does the event cover `date`? returns segment {fullDay,startMin,endMin} or null */
  DS.eventSegment = (e, date) => {
    if (e.exdates && e.exdates.includes(date)) return null;
    const startD = e.start.slice(0, 10), endD = e.end.slice(0, 10);
    const span = Math.max(0, diffD(endD, startD));
    /* timed events that cross midnight extend one day past their end date */
    const crosses = !e.allDay && endD >= startD && (endD > startD || stampMin(e.end) <= stampMin(e.start));
    const isOn = (s) => date >= s && date <= addD(s, span + (crosses ? 1 : 0));
    let hit = false;
    if (e.repeat) {
      const base = e.occStart || startD;
      for (let i = 0; i <= Math.min(span, 400); i++) { if (repMatch(e.repeat, base, addD(date, -i))) { hit = true; break; } }
    } else hit = isOn(startD);
    if (!hit) return null;
    if (e.allDay) return { fullDay: true, startMin: 0, endMin: 1440 };
    const sMin = date === startD ? stampMin(e.start) : 0;
    let eMin = date === endD ? stampMin(e.end) : 1440;
    /* a timed event that crosses midnight (23:00 → 01:00) covers both days:
       minute-of-day ordering alone would read the second day as empty. */
    if (e.end.slice(0, 10) < e.start.slice(0, 10) || (span > 0 && stampMin(e.end) <= stampMin(e.start))) eMin = date >= endD ? stampMin(e.end) : 1440;
    if (eMin === 0) eMin = 1440;
    if (span > 0 && date > startD && date < endD) return { fullDay: false, startMin: 0, endMin: 1440 };
    if (date === endD && date > startD && stampMin(e.end) <= stampMin(e.start) && date === startD) return null;
    if (sMin >= eMin && date === startD) {
      if (span > 0) return { fullDay: false, startMin: stampMin(e.start), endMin: 1440 };
      return null;
    }
    if (date === endD && date > startD) return { fullDay: false, startMin: 0, endMin: Math.max(stampMin(e.end), 1) };
    return { fullDay: false, startMin: sMin, endMin: eMin };
  };
  DS.evOccursOn = (e, date) => !!DS.eventSegment(e, date);
  DS.eventsOn = (date) => D.events.filter((e) => DS.calVisible(e.cal) && DS.eventSegment(e, date))
    .sort((a, b) => (a.allDay === b.allDay ? a.start.localeCompare(b.start) : a.allDay ? -1 : 1));
  DS.allDayOn = (date) => D.events.filter((e) => DS.calVisible(e.cal) && e.allDay && DS.eventSegment(e, date));
  DS.timedOn = (date) => D.events.filter((e) => DS.calVisible(e.cal) && !e.allDay && DS.eventSegment(e, date));
  DS.allocsOn = (date) => {
    const out = [];
    D.todos.forEach((t) => {
      if (!DS.calVisible(t.cal)) return;
      (t.allocs || []).forEach((a) => {
        const endD = a.endDate || a.date;
        /* a cross-day plan is visible on both of its days, like a cross-day event */
        if (a.date === date) out.push({ alloc: a, todo: t, crossEnd: endD > a.date });
        else if (endD === date && endD > a.date) out.push({ alloc: a, todo: t, crossStart: true });
      });
    });
    return out.sort((x, y) => ((x.crossStart ? '00:00' : x.alloc.start)).localeCompare(y.crossStart ? '00:00' : y.alloc.start));
  };
  DS.blocksOn = (date) => {
    const out = [];
    DS.timedOn(date).forEach((e) => {
      const seg = DS.eventSegment(e, date);
      if (!seg) return;
      out.push({ type: 'event', ref: e, start: clock(seg.startMin), end: clock(seg.endMin), sMin: seg.startMin, eMin: seg.endMin, cal: e.cal, title: e.title, date });
    });
    DS.allocsOn(date).forEach(({ alloc, todo, crossStart, crossEnd }) => {
      const sMin = crossStart ? 0 : mins(alloc.start);
      const eMin = crossStart ? mins(alloc.end) : (crossEnd ? 1440 : (mins(alloc.end) <= mins(alloc.start) ? 1440 : mins(alloc.end)));
      out.push({
        type: 'alloc', ref: todo, alloc, start: crossStart ? '00:00' : alloc.start, end: crossEnd ? '24:00' : alloc.end,
        sMin, eMin, crossStart: !!crossStart, crossEnd: !!crossEnd,
        cal: todo.cal, title: todo.title, date,
      });
    });
    return out.sort((a, b) => a.sMin - b.sMin);
  };
  DS.dueMarkers = (date) => {
    const out = [];
    D.todos.forEach((t) => {
      if (!DS.calVisible(t.cal) || !t.due || !t.due.date || !t.due.hasTime) return;
      const on = t.repeat ? repMatch(t.repeat, t.occStart, date) : t.due.date === date;
      if (!on || t.parentId) return;
      out.push({ todo: t, time: t.due.time, date });
    });
    return out;
  };

  /* sorted agenda items for a date */
  DS.agenda = (date) => {
    const items = [];
    DS.allDayOn(date).forEach((e) => items.push({ kind: 'event', ev: e, allDay: true, at: '00:00' }));
    DS.timedOn(date).forEach((e) => { const seg = DS.eventSegment(e, date); if (seg) items.push({ kind: 'event', ev: e, allDay: false, at: clock(seg.startMin), seg }); });
    DS.allocsOn(date).forEach(({ alloc, todo, crossStart }) => items.push({ kind: 'alloc', todo, alloc, crossStart: !!crossStart, at: crossStart ? '00:00' : alloc.start }));
    DS.dueMarkers(date).forEach(({ todo, time }) => items.push({ kind: 'due', todo, at: time }));
    return items.sort((a, b) => {
      if (!!a.allDay !== !!b.allDay) return a.allDay ? -1 : 1;
      if (a.at !== b.at) return a.at.localeCompare(b.at);
      const rank = { event: 0, alloc: 1, due: 2 }; return rank[a.kind] - rank[b.kind];
    });
  };

  /* ---------------- today groups ---------------- */
  DS.missedOccurrences = () => {
    const out = [];
    D.todos.forEach((t) => {
      if (!t.repeat || t.parentId) return;
      const from = addD(todayISO(), -14);
      const dates = DS.todoOccDates(t, from, addD(todayISO(), -1)).filter((d) => !DS.isDone(t, d));
      if (dates.length) out.push({ todo: t, date: dates[dates.length - 1], missed: dates.length, dates });
    });
    return out.sort((a, b) => b.date.localeCompare(a.date));
  };
  DS.todoDoneOn = (t, date) => {
    if (t.repeat) return !!(t.occDone && t.occDone[date]);
    return !!t.done && t.doneAt === date;
  };
  DS.todayGroups = () => {
    const recent = DS.recentDone() || [];
    const dueToday = D.todos.filter((t) => !t.parentId && DS.isDueToday(t) && !DS.isDone(t))
      .sort((a, b) => {
        const at = a.due.hasTime ? a.due.time : '23:59', bt = b.due.hasTime ? b.due.time : '23:59';
        return at === bt ? b.priority - a.priority : at.localeCompare(bt);
      });
    const missed = DS.missedOccurrences();
    const overdue = D.todos.filter((t) => !t.parentId && !t.repeat && DS.isOverdue(t))
      .sort((a, b) => (a.due.date || '').localeCompare(b.due.date || ''));
    const done = D.todos.filter((t) => !t.parentId && DS.todoDoneOn(t, todayISO()));
    return { dueToday, missed, overdue, done, recent };
  };
  DS.todayDue = () => D.todos.filter((t) => !t.parentId && DS.isDueToday(t));

  /* ---------------- completed-in-place window ----------------
     §8.4 / G03: a completed row stays where it was for ~5s with Undo before
     regrouping. Records are session-scoped and swept on every render. */
  DS.RECENT_MS = 5000;
  DS.recentDone = (date) => {
    const now = Date.now();
    S.recentDone = (S.recentDone || []).filter((r) => now - r.at < DS.RECENT_MS && DS.todo(r.id));
    return S.recentDone.filter((r) => (r.occ || null) === (date || null) || r.occ === date);
  };
  DS.markRecentDone = (id, occ, group) => {
    S.recentDone = (S.recentDone || []).filter((r) => r.id !== id);
    S.recentDone.push({ id, occ: occ || null, at: Date.now(), group: group || 'none' });
    if (!DS._recentTimer) {
      DS._recentTimer = setTimeout(() => { DS._recentTimer = null; DS.render(); }, DS.RECENT_MS + 60);
    }
  };
  DS.groupOf = (t, date) => {
    if (t.repeat) return 'missed';
    if (DS.isDueToday(t)) return 'today';
    if (DS.isOverdue(t, date)) return 'overdue';
    return DS.dueDate(t) ? 'later' : 'none';
  };

  /* ---------------- calendars helper ---------------- */
  DS.monthDays = (browse) => {
    const first = parseISO((browse || todayISO()).slice(0, 8) + '01');
    const start = weekStart(isoOf(first));
    return Array.from({ length: 42 }, (_, i) => addD(start, i));
  };
  DS.monthLabel = (browse) => { const p = String(browse).split('-').map(Number); return p[0] + ' 年 ' + p[1] + ' 月'; };
  DS.weekDays = (date) => { const s = weekStart(date); return Array.from({ length: 7 }, (_, i) => addD(s, i)); };
  U.safeMonth = DS.safeMonth = (date, delta) => {
    const p = parseISO(date);
    const y = p.getFullYear(), m = p.getMonth() + delta;
    const first = new Date(y, m, 1);
    const last = new Date(y, m + 1, 0).getDate();
    return isoOf(new Date(y, m, Math.min(p.getDate(), last)));
    void first;
  };
  DS.hasContent = (d) => DS.eventsOn(d).length > 0 || DS.allocsOn(d).length > 0 || DS.dueMarkers(d).length > 0;

  /* ---------------- allocations: single writer ---------------- */
  DS.addAlloc = (t, v) => {
    /* endDate is part of the allocation contract: without it a 23:00→01:00
       plan silently loses its second day */
    const a = { id: uid('a'), date: v.date, start: v.start, end: v.end, occDate: v.occDate || null };
    if (v.endDate && v.endDate !== v.date) a.endDate = v.endDate;
    t.allocs = t.allocs || [];
    t.allocs.push(a);
    DS.persist();
    return a;
  };
  DS.updateAlloc = (t, id, patch) => {
    const a = (t.allocs || []).find((x) => x.id === id);
    if (!a) return null;
    Object.assign(a, patch);
    DS.persist();
    return a;
  };
  DS.removeAlloc = (t, id) => {
    const list = t.allocs || [];
    const idx = list.findIndex((x) => x.id === id);
    if (idx < 0) return null;
    const [a] = list.splice(idx, 1);
    DS.persist();
    return { alloc: a, index: idx };
  };
  DS.restoreAlloc = (t, a, idx) => {
    t.allocs = t.allocs || [];
    if (idx == null) t.allocs.push(a); else t.allocs.splice(idx, 0, a);
    DS.persist();
  };

  /* ---------------- rail window ---------------- */
  DS.railWindow = (sel, n) => {
    let start = S.railStart || addD(todayISO(), -1);
    if (sel < start) start = sel;
    if (sel > start) {
      const end = addD(start, n - 1);
      if (sel > end) start = addD(sel, -(n - 1));
    }
    S.railStart = start;
    return { start, days: Array.from({ length: n }, (_, i) => addD(start, i)) };
  };

  /* ---------------- composer draft ---------------- */
  DS.newDraft = (type, origin, opts) => {
    opts = opts || {};
    const dz = DS.defaultCal().id;
    const now = nowMin();
    const today = todayISO();
    const date = opts.date || (origin === 'calendar' ? S.browse : today);
    const startMin = date === today ? nearest30up(now) : 9 * 60;
    const d = {
      type: type || 'todo', open: true, origin: origin || 'today',
      title: opts.title || '', more: false, cal: opts.cal || dz, tags: [], notes: '', nlp: null, manual: {},
      attachments: [],
      reminders: [],
      todo: { due: { hasTime: false, date: null, time: null }, alloc: null, priority: 0, repeat: null },
      event: {
        start: stamp(date, clock(startMin)), end: stamp(date, clock(startMin + 60)),
        allDay: false, loc: '', repeat: null,
      },
      editing: !!opts.editing,
    };
    if (opts.due) d.todo.due = opts.due;
    if (opts.type === 'event') d.type = 'event';
    return d;
  };
  /* keep a single session draft: closing never destroys it */
  DS.draft = () => S.composer;
  DS.hasDraft = () => {
    const c = S.composer;
    if (!c) return false;
    return !!(c.title || c.notes || c.tags.length || c.reminders.length || c.attachments.length ||
      c.todo.due.date || c.todo.alloc || c.todo.priority || c.todo.repeat ||
      c.event.loc || c.event.repeat || c.editing);
  };
  DS.dropDraft = () => { S.composer = null; };

  /* ---------------- navigation ---------------- */
  DS.captureScroll = () => {
    const grab = (sel) => { const el = document.querySelector(sel); return el ? el.scrollTop : 0; };
    S.scroll = { list: grab('[data-scroll-in]'), grid: grab('[data-gscroll]'), plan: grab('[data-plan-scroll]'), search: grab('#search-res'), mobile: grab('.m-scroll'), settings: grab('[data-settings-scroll]'), page: grab('[data-page-scroll]') };
  };
  DS.restoreScroll = (snap) => { S.pendingScroll = snap || null; };
  DS.go = (view) => {
    DS.captureScroll();
    S.view = view; S.detail = null; S.aux = null; S.aiOpen = false; S.accountOpen = false; S.settings.open = false;
    if (view === 'todo') S.todoMode = S.todoMode || 'all';
    DS.persist(); DS.render();
  };
  DS.openDetail = (kind, id, date) => {
    const obj = kind === 'todo' ? DS.todo(id) : DS.ev(id);
    if (!obj) { DS.toast('这个对象已不存在'); return; }
    DS.captureScroll();
    if (DS.isMobile()) {
      if (!S.mobStack.length) S.mobStack.push({ kind: 'root', tab: S.mobTab });
      S.mobStack.push({ kind: kind + '-detail', id, date: date || null });
      DS.render(); return;
    }
    S.detail = { kind, id, date: date || null, from: { view: S.view, browse: S.browse, todoMode: S.todoMode } };
    S.aux = null; S.settings.open = false; S.aiOpen = false; S.accountOpen = false;
    DS.render();
  };
  DS.closeDetail = () => {
    if (DS.isMobile()) { DS.popMobile(); return; }
    const back = S.detail && S.detail.from;
    S.detail = null;
    if (back) { S.view = back.view; S.todoMode = back.todoMode || S.todoMode; }
    DS.restoreScroll(S.scroll);
    if (S.search.return) { DS.returnFromSearch(); return; }
    DS.render();
  };
  DS.openAux = (what, section) => {
    DS.captureScroll();
    S.aux = what; S.detail = null;
    S.settings.open = what === 'settings';
    if (what === 'settings') S.settings.section = section || S.settings.section || 'general';
    S.accountOpen = what === 'account'; S.aiOpen = what === 'ai';
    DS.render();
  };
  DS.closeAux = () => {
    S.aux = null; S.settings.open = false; S.accountOpen = false; S.aiOpen = false; S.settings.edit = null;
    DS.restoreScroll(S.scroll);
    DS.render();
  };
  DS.stackPush = (page) => { if (!S.mobStack.length) S.mobStack.push({ kind: 'root', tab: S.mobTab }); S.mobStack.push(page); DS.render(); };
  DS.popMobile = () => {
    if (S.mobStack.length) S.mobStack.pop();
    S.detail = null;
    /* leaving a detail that was opened from Search returns to Search with its state */
    if (!S.mobStack.length && S.search.return) { DS.returnFromSearch(); return; }
    DS.restoreScroll(S.scroll);
    DS.render();
  };
  DS.restoreSearch = () => {
    const r = S.search.return;
    if (!r) return;
    S.search.open = true; S.search.q = r.q; S.search.sel = r.sel; S.search.shown = r.shown;
    S.search.scroll = r.scroll;
    S.search.return = null;
  };

  /* ---------------- stats ---------------- */
  DS.snapshot = () => clone(D);
  DS.applyData = (d) => { D = normalize(d); DS.D = D; persist(); };
  DS.resetData = () => { D = seed(); D = normalize(D); DS.D = D; persist(); };

  DS.getS = () => S;
  DS.state = S;
})();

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
  /* U63: one shared weekend anchor for the parser and the date quick-picks.
     Saturday of the current week; on Sunday the current weekend is today. */
  const weekendStart = (s) => { const c = parseISO(s).getDay(); return c === 0 ? s : addD(s, 6 - c); };
  const mins = (t) => { const p = String(t || '00:00').split(':').map(Number); return p[0] * 60 + (p[1] || 0); };
  const clock = (m) => { m = Math.max(0, Math.min(1440, Math.round(m))); return pad(Math.floor(m / 60)) + ':' + pad(m % 60); };
  const durTxt = (a, b) => { const d = mins(b) - mins(a); if (d <= 0) return '0 分钟'; const h = Math.floor(d / 60), m = d % 60; return (h ? h + ' 小时' : '') + (m ? (h ? ' ' : '') + m + ' 分钟' : ''); };
  /* full-timestamp duration: 23:00 → 次日 01:00 is 2 小时 (R20) */
  const durStampTxt = (a, b) => {
    const d = durMin(a, b);
    if (d <= 0) return '0 分钟';
    const h = Math.floor(d / 60), m = d % 60;
    return (h ? h + ' 小时' : '') + (m ? (h ? ' ' : '') + m + ' 分钟' : '');
  };
  const nowMin = () => { const d = new Date(); return d.getHours() * 60 + d.getMinutes(); };
  /* round up to the next half hour; at deep night stay inside the day so a
     one-hour block can still be expressed as a full stamp (B11) */
  const nearest30up = (m) => { const r = Math.ceil(m / 30) * 30; return r >= 1440 ? 1380 : r; };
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
  /* absolute minutes since 1970-01-01, so all interval math is half-open and
     cross-day safe: [start, end). */
  const EPOCH = '1970-01-01';
  const absMin = (s) => diffD(String(s).slice(0, 10), EPOCH) * 1440 + stampMin(s);
  const fromAbs = (m) => {
    const d = Math.floor(m / 1440);
    return addD(EPOCH, d) + 'T' + clock(((m % 1440) + 1440) % 1440);
  };
  /* date-only all-day ranges are inclusive of the end date */
  const daySpan = (startDate, endDate) => Math.max(0, diffD(endDate, startDate));

  /* U165/U167: a calendar date must really exist (leap years included); no JS
     Date auto-carry. A clock is 00:00–23:59 — 24:00 is a display boundary only. */
  const isRealDate = (s) => {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(String(s || ''))) return false;
    const p = String(s).split('-').map(Number);
    if (p[0] < 1 || p[1] < 1 || p[1] > 12 || p[2] < 1) return false;
    return p[2] <= new Date(p[0], p[1], 0).getDate();
  };
  const isClock = (t) => {
    const m = String(t == null ? '' : t).match(/^(\d{2}):(\d{2})$/);
    if (!m) return false;
    return +m[1] >= 0 && +m[1] <= 23 && +m[2] >= 0 && +m[2] <= 59;
  };
  /* U163: the structured value the AI review shows ("YYYY-MM-DD HH:MM") is a
     real value, not natural language. Parse it strictly; NLP never sees it. */
  const parseStampInput = (str) => {
    const s = String(str == null ? '' : str).trim();
    const m = s.match(/^(\d{4})-(\d{1,2})-(\d{1,2})(?:[ T](\d{1,2}):(\d{2}))?$/);
    if (!m) return { valid: false, structured: false };
    const date = m[1] + '-' + pad(+m[2]) + '-' + pad(+m[3]);
    if (!isRealDate(date)) return { valid: false, structured: true, reason: '日期「' + m[1] + '-' + m[2] + '-' + m[3] + '」不存在' };
    if (m[4] != null) {
      const hh = +m[4], mm = +m[5];
      if (hh > 23 || mm > 59) return { valid: false, structured: true, reason: '时刻需要在 00:00–23:59 之间' };
      return { valid: true, structured: true, date, time: pad(hh) + ':' + pad(mm), hasTime: true };
    }
    return { valid: true, structured: true, date, time: null, hasTime: false };
  };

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
      /* U66: stored rules are integers too. A fractional value from old data is
         floored to a real repeat interval instead of generating half occurrences. */
      freq: freqMap[raw.freq] || 'daily', interval: Math.max(1, Math.floor(+raw.interval) || 1),
      byWeekday: (raw.byWeekday || []).map(Number).filter((n) => n >= 1 && n <= 7),
      until: raw.until || null, count: raw.count ? Math.max(1, Math.floor(+raw.count) || 1) : null,
    };
  }
  function normReminders(list, fallbackIso) {
    return (list || []).map((r) => r && r.at ? r : { id: uid('r'), at: r && fallbackIso ? fallbackIso : fallbackIso }).filter((r) => r.at);
  }
  /* U126: normalization resolves references against the dataset being normalized,
     never against the live global `D`. A legal id of any shape (e.g. `work-label`)
     is kept as an id; a legacy name is mapped inside `out.tags` only, so a refused
     write can never have touched the previous dataset. */
  function tagIdByName(ref, out) {
    const list = out.tags || [];
    const hit = list.find((x) => x.id === ref) || list.find((x) => x.name === ref);
    if (hit) return hit.id;
    const t = { id: uid('tg'), name: ref, color: '#5E6158' };
    list.push(t);
    return t.id;
  }
  function tagRef(ref, out) {
    const s = String(ref == null ? '' : ref);
    if (!s) return null;
    return (out.tags || []).some((y) => y.id === s) ? s : tagIdByName(s, out);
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
      t.tags = (t.tags || []).map((x) => tagRef(x, out)).filter(Boolean);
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
      e.tags = (e.tags || []).map((x) => tagRef(x, out)).filter(Boolean);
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
      o.tags = (o.tags || []).map((n) => tagRef(n, out)).filter(Boolean);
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

  /* ---------------- persistence ----------------
     persist() reports the truth: true only when the whole data set really landed
     in localStorage. Every shared writer checks it and rolls back on failure (T04). */
  let lastFail = 0;
  /* U58: a multi-item operation must land as ONE commit. Inside a batch, writers
     report true (the state is staged) and the single endBatch() decides whether the
     whole change reaches storage. No item is ever half-persisted. */
  let batchDepth = 0;
  function persist() {
    if (batchDepth > 0) return true;
    try {
      const prefs = { theme: S.theme, accent: S.accent, lang: S.lang, startup: S.startup, aiOn: S.aiOn, aiCfg: S.aiCfg, account: S.account, sync: S.sync, showDone: S.showDone, todoPref: S.todoPref, railStart: S.railStart, exp: S.exp };
      localStorage.setItem(LS, JSON.stringify({ prefs, data: D, aiLog: S.aiLog.slice(-6) }));
      S.storFail = false;
      /* S66/S67: every real write advances the dataset revision, so an Undo created
         against an earlier dataset can prove it is no longer safe to run */
      S.dataRev = (S.dataRev || 0) + 1;
      return true;
    } catch (e) {
      S.storFail = true;
      if (Date.now() - lastFail > 4000 && DS.onStorageError) { lastFail = Date.now(); DS.onStorageError(e); }
      return false;
    }
  }

  DS.D = D;
  DS.persist = persist;
  DS.beginBatch = () => { batchDepth += 1; };
  DS.endBatch = (commit) => {
    if (batchDepth > 0) batchDepth -= 1;
    if (batchDepth > 0) return true;
    if (commit === false) return true;
    return persist();
  };
  DS.uid = uid;
  DS.normalize = normalize;
  DS.clone = clone;

  const U = {
    pad, isoOf, parseISO, addD, diffD, wd, md, mdShort, ymd, rel, weekStart, weekendStart, mins, clock, durTxt, nowMin,
    nearest30up, mondayIndex, weekDayIdx, stamp, stampDate, stampTime, stampMin, stampAddMin, durMin,
    durStampTxt, absMin, fromAbs, daySpan, isRealDate, isClock, parseStampInput,
  };
  Object.defineProperty(U, 'TODAY', { get: todayISO, configurable: true, enumerable: true });
  DS.U = U;
  DS.U2 = U;
  DS.isRealDate = isRealDate;
  DS.isClock = isClock;
  DS.parseStampInput = parseStampInput;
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

  /* ---------------- object graph: parent / child, trash, restore ----------------
     One set of rules for every entry that deletes or restores:
     - a parent todo and its whole subtree move together
     - a tag reference is cleared on live objects AND trashed copies alike
     - restore re-checks identity so a restore never creates a duplicate */
  DS.children = (id) => D.todos.filter((t) => t.parentId === id);
  DS.subtree = (t) => {
    const out = [];
    const walk = (x) => { out.push(x); DS.children(x.id).forEach(walk); };
    if (t) walk(t);
    return out;
  };
  DS.removeTagsEverywhere = (tagId) => {
    const strip = (o) => { if (o && o.tags) o.tags = o.tags.filter((x) => x !== tagId); };
    D.todos.forEach(strip);
    D.events.forEach(strip);
    D.trash.forEach((x) => { strip(x.todo); strip(x.event); });
  };
  /* trash a todo together with its subtree; returns the items written */
  /* one trash item for the whole subtree: parent + children travel together and are
     restored together, so no orphan child can survive a partial restore (R02/R03) */
  DS.trashTodoTree = (id) => {
    const t = DS.todo(id); if (!t) return null;
    const tree = DS.subtree(t);
    const item = { id: uid('tr'), kind: 'todo', at: todayISO(), todo: JSON.parse(JSON.stringify(t)), children: tree.slice(1).map((x) => JSON.parse(JSON.stringify(x))), treeIds: tree.map((x) => x.id) };
    D.trash.unshift(item);
    D.todos = D.todos.filter((y) => !tree.some((x) => x.id === y.id));
    return item;
  };
  /* restore a subtree item; identity-checked so nothing is duplicated.
     Returns the ids that were really inserted, so an Undo removes exactly those
     and never a child that already existed before the restore (S09). */
  DS.restoreTodoTree = (item, calId) => {
    const inserted = [];
    const parentsFirst = [];
    const walk = (node) => { parentsFirst.push(node); (item.children || []).filter((c) => c.parentId === node.id).forEach(walk); };
    walk(item.todo);
    const rootCal = calId || item.todo.cal;
    parentsFirst.forEach((o) => {
      if (DS.todo(o.id)) return;
      o.cal = DS.cal(o.cal) ? o.cal : rootCal;
      /* U148/U151: never resurrect a tag id that no longer exists */
      o.tags = (o.tags || []).filter((gid) => !!DS.tag(gid));
      D.todos.unshift(o);
      inserted.push(o.id);
    });
    return inserted;
  };
  /* does the trash item still match a live object? never restore a duplicate */
  DS.trashIdentityOk = (item) => {
    const o = item.todo || item.event;
    if (!o) return false;
    return !(item.todo ? DS.todo(o.id) : DS.ev(o.id));
  };
  /* U151: resolve an id wherever it currently lives — live inventory or a trash
     root/subtree. A partially removed tag Undo must find the object that exists
     now, and never recreate a permanently deleted one. */
  DS.findAnyTodo = (id) => {
    const live = DS.todo(id);
    if (live) return live;
    for (let i = 0; i < D.trash.length; i++) {
      const x = D.trash[i];
      if (x.todo && x.todo.id === id) return x.todo;
      const kid = (x.children || []).find((c) => c.id === id);
      if (kid) return kid;
    }
    return null;
  };
  DS.findAnyEvent = (id) => {
    const live = DS.ev(id);
    if (live) return live;
    for (let i = 0; i < D.trash.length; i++) {
      const x = D.trash[i];
      if (x.event && x.event.id === id) return x.event;
    }
    return null;
  };
  /* U142: compare only the fields an Undo claims to restore, so unrelated edits
     stay legal while a later write to the same fields blocks the old Undo. */
  DS.fieldsMatch = (obj, snap) => {
    if (!obj || !snap) return false;
    return Object.keys(snap).every((k) => {
      const a = obj[k] === undefined ? null : obj[k];
      const b = snap[k] === undefined ? null : snap[k];
      return JSON.stringify(a) === JSON.stringify(b);
    });
  };
  DS.allocById = (t, id) => (t && t.allocs ? t.allocs.find((a) => a.id === id) : null);

  /* ---------------- recurrence ----------------
     One occurrence model. A series has a real anchor (occStart) and a rule; the
     instances are exactly the dates the rule produces. Two consequences matter
     for this prototype:
       · a month without the anchor's day (31 Jan → no 31 Feb) and a non-leap
         29 Feb are skipped without consuming COUNT (S01–S03);
       · within the anchor's own week, weekdays earlier than the anchor are not
          occurrences and are never counted (S01).
     Periods are walked, never days, so long histories stay cheap (S04). */
  function weekSerial(date) { return Math.floor(diffD(weekStart(date), '1970-01-05') / 7); }
  function monthSerial(date) { const p = parseISO(date); return p.getFullYear() * 12 + p.getMonth(); }
  function ruleWeekdays(rep, start) {
    const list = (rep && rep.byWeekday && rep.byWeekday.length) ? rep.byWeekday.slice() : [weekDayIdx(start)];
    return list.map(Number).filter((n) => n >= 1 && n <= 7).sort((a, b) => a - b);
  }
  function monthHasDay(y, m, day) { return day <= new Date(y, m, 0).getDate(); }

  /* Does `date` fail the rule structurally (ignoring COUNT)? Cheap and exact. */
  function ruleCovers(rep, start, date) {
    if (!rep || !start || !date || date < start) return false;
    if (rep.until && date > rep.until) return false;
    const iv = Math.max(1, rep.interval || 1);
    if (rep.freq === 'daily') return diffD(date, start) % iv === 0;
    if (rep.freq === 'weekly') {
      const w = weekSerial(date) - weekSerial(start);
      return w >= 0 && w % iv === 0 && ruleWeekdays(rep, start).includes(weekDayIdx(date));
    }
    if (rep.freq === 'monthly') {
      const m = monthSerial(date) - monthSerial(start);
      return m >= 0 && m % iv === 0 && parseISO(date).getDate() === parseISO(start).getDate();
    }
    if (rep.freq === 'yearly') {
      const p = parseISO(date), q = parseISO(start);
      const y = p.getFullYear() - q.getFullYear();
      return y >= 0 && y % iv === 0 && p.getMonth() === q.getMonth() && p.getDate() === q.getDate();
    }
    return false;
  }

  /* Walk the rule's periods from the anchor up to `to`, visiting each real
     occurrence. `visit(date, ordinal)` returns false to stop. COUNT is applied
     against real occurrences, never against periods. */
  function walkOcc(rep, start, to, visit) {
    if (!rep || !start) return;
    const toD = to || null;
    if (toD && toD < start) return;
    const iv = Math.max(1, rep.interval || 1);
    const until = rep.until || null;
    const count = rep.count ? +rep.count : null;
    const toMonth = toD ? monthSerial(toD) : Infinity;
    const toYear = toD ? parseISO(toD).getFullYear() : Infinity;
    let ord = 0;
    const emit = (d) => {
      if (d < start) return true;
      if (toD && d > toD) return false;
      if (until && d > until) return false;
      if (count && ord >= count) return false;
      ord += 1;
      return visit(d, ord - 1) !== false;
    };
    if (rep.freq === 'daily') {
      let d = start;
      for (let g = 0; g < 40000; g++) {
        if (!emit(d)) return;
        d = addD(d, iv);
        if (toD && d > toD) return;
      }
      return;
    }
    if (rep.freq === 'weekly') {
      const wk = ruleWeekdays(rep, start);
      const base0 = weekStart(start);
      for (let w = 0; w < 8000; w++) {
        const weekBase = addD(base0, w * iv * 7);
        if (toD && weekBase > toD) return;
        for (let i = 0; i < wk.length; i++) {
          const d = addD(weekBase, wk[i] - 1);
          if (!emit(d)) return;
        }
      }
      return;
    }
    if (rep.freq === 'monthly') {
      const p = parseISO(start);
      for (let j = 0; j < 4000; j++) {
        const k = j * iv;
        const mi = p.getMonth() + k; /* 0-based month index */
        const y = p.getFullYear() + Math.floor(mi / 12);
        const monthIdx = ((mi % 12) + 12) % 12;
        const m = monthIdx + 1;
        if (y * 12 + monthIdx > toMonth) return;
        /* a month without the anchor's day is skipped, not counted */
        if (!monthHasDay(y, m, p.getDate())) continue;
        const d = isoOf(new Date(y, m - 1, p.getDate()));
        if (toD && d > toD) return;
        if (!emit(d)) return;
      }
      return;
    }
    if (rep.freq === 'yearly') {
      const q = parseISO(start);
      for (let j = 0; j < 1000; j++) {
        const y = q.getFullYear() + j * iv;
        if (y > toYear) return;
        const dd = new Date(y, q.getMonth(), q.getDate());
        /* 29 Feb in a non-leap year has no instance and must not consume COUNT */
        if (dd.getMonth() !== q.getMonth() || dd.getDate() !== q.getDate()) continue;
        const d = isoOf(dd);
        if (toD && d > toD) return;
        if (!emit(d)) return;
      }
    }
  }
  DS.walkOccurrences = walkOcc;

  /* 0-based real occurrence ordinal, or -1 when `date` is not an instance.
     COUNT-limited walks stop as soon as they pass the count, so this is cheap. */
  DS.occIndex = function (rep, start, date) {
    if (!ruleCovers(rep, start, date)) return -1;
    let found = -1;
    walkOcc(rep, start, date, (d, i) => {
      if (d === date) { found = i; return false; }
      return true;
    });
    return found;
  };
  function repMatch(rep, start, date) {
    if (!rep) return date === start;
    if (!ruleCovers(rep, start, date)) return false;
    if (!rep.count) return true;
    let found = -1;
    walkOcc(rep, start, date, (d, i) => {
      if (d === date) { found = i; return false; }
      return true;
    });
    return found >= 0 && found < +rep.count;
  }
  DS.repMatch = repMatch;
  DS.repLabel = (rep) => {
    if (!rep) return '不重复';
    const iv = rep.interval || 1;
    let base = '不重复';
    if (rep.freq === 'daily') base = iv === 1 ? '每天' : '每 ' + iv + ' 天';
    else if (rep.freq === 'weekly') {
      const wd = (rep.byWeekday || []).slice().sort().map((n) => '周' + WD[n % 7]);
      base = (iv === 1 ? '每周' : '每 ' + iv + ' 周') + (wd.length ? ' · ' + wd.join('、') : '');
    }
    else if (rep.freq === 'monthly') base = iv === 1 ? '每月' : '每 ' + iv + ' 个月';
    else if (rep.freq === 'yearly') base = iv === 1 ? '每年' : '每 ' + iv + ' 年';
    if (rep.count) base += ' · 共 ' + (+rep.count) + ' 次';
    return base;
  };
  DS.repUntilLabel = (rep) => (rep && rep.until ? '至 ' + rel(rep.until) : '');

  /* recurring todo occurrences inside [from, to]; walks periods, never every day,
     so a centuries-long window costs nothing (S04) and nothing is truncated */
  DS.todoOccDates = (t, from, to) => {
    const out = [];
    if (!t || !t.repeat) return out;
    const anchor = t.occStart || todayISO();
    const end = to || addD(anchor, 36500);
    if (end < anchor) return out;
    walkOcc(t.repeat, anchor, end, (d) => {
      if (d >= from) out.push(d);
      return true;
    });
    return out;
  };
  /* how many real occurrences sit before `date` (used for "遗漏 N 次") */
  DS.occCountBefore = (t, date, from) => {
    if (!t || !t.repeat) return 0;
    let n = 0;
    walkOcc(t.repeat, t.occStart || date, date, (d) => { if (d < date && (!from || d >= from)) n += 1; return true; });
    return n;
  };
  DS.todoOn = (t, date) => (t.repeat ? repMatch(t.repeat, t.occStart, date) : (t.due.date === date) || (!!t.allocs && t.allocs.some((a) => a.date === date)));

  /* ---------------- todo semantics ---------------- */
  DS.isDone = (t, date) => {
    if (!t) return false;
    if (t.repeat) return !!(t.occDone && t.occDone[date || todayISO()]);
    return !!t.done;
  };
  /* A plan is valid (Active TaskAllocation) while it still has any time left —
     judged on the complete end stamp, not just the end date: a plan that ended
     this morning is finished, a plan still running or starting later is not (S10).
     A plan that visibly serves a *later* series occurrence stays active even after
     its own clock passed, so arranging Monday's occurrence on Tuesday is not
     immediately "unscheduled" again (B14). Hidden calendars are a display filter
     only, never a business rule (B12). */
  DS.allocLive = (a, nowStamp) => {
    const now = nowStamp || DS.nowStamp();
    const endStamp = DS.allocEndStamp(a);
    if (absMin(endStamp) > absMin(now)) return true;
    /* a plan explicitly tied to a later occurrence: keep it while that occurrence is ahead */
    if (a.occDate && a.occDate > now.slice(0, 10)) return true;
    return false;
  };
  DS.allocActive = (a, date) => DS.allocDates(a).indexOf(date || todayISO()) >= 0;
  DS.activeAllocs = (t, date) => (t.allocs || []).filter((a) => (date ? DS.allocActive(a, date) : DS.allocLive(a)));
  DS.dueDate = (t) => (t.due && t.due.date ? t.due.date : null);
  /* U193: a series with no remaining actionable instance is not "unscheduled" —
     offering it would be a fake scheduling target. */
  DS.repeatActionable = (t) => (t && t.repeat ? DS.occChoices(t, todayISO(), 730, 'open').length > 0 : true);
  DS.unscheduled = () => D.todos.filter((t) => !t.parentId && !DS.isDone(t) && DS.dueVisible(t) && DS.activeAllocs(t, null).length === 0 && DS.repeatActionable(t));
  /* U193: one classification shared by desktop Planning, the slot picker and the
     mobile sheet. Every unscheduled object lands in exactly one group; a series
     that is not due today is a series row, never a fake overdue one. */
  DS.planGroup = (t) => {
    if (!t) return 'none';
    if (DS.isOverdue(t, t.repeat ? todayISO() : null)) return 'overdue';
    if (DS.isDueToday(t)) return 'today';
    if (t.repeat) return 'series';
    const d = DS.dueDate(t);
    return d && d > todayISO() ? 'later' : 'none';
  };
  DS.dueVisible = (t) => (t.repeat ? true : true);
  DS.dueIso = (t, date) => (t.due && t.due.date ? stamp(date || t.due.date, t.due.hasTime ? (t.due.time || '23:59') : '23:59') : null);
  /* (isOverdue is defined above, together with isDueToday, so the two groups
     can never both claim the same row) */
  /* B13: 今天截止 and 已逾期 are mutually exclusive. A same-day timed due that
     already passed is overdue for the rest of its own day, not both. */
  DS.isDueToday = (t) => {
    if (!t.due || !t.due.date) return false;
    const d = todayISO();
    if (t.repeat) {
      if (!repMatch(t.repeat, t.occStart, d)) return false;
      if (DS.isDone(t, d)) return false;
      return !(t.due.hasTime && mins(t.due.time || '23:59') < nowMin());
    }
    if (t.due.date !== d || DS.isDone(t)) return false;
    return !(t.due.hasTime && mins(t.due.time || '23:59') < nowMin());
  };
  /* same-day timed due already passed: it is overdue today, counted once */
  DS.isOverdue = (t, date) => {
    if (!t || !t.due || !t.due.date) return false;
    const d = date || todayISO();
    /* U129: a series is overdue on the day it has a real instance, judged against
       THAT instance's own due clock on THAT day — never the series' stored anchor
       compared with the current clock on an arbitrary browsed date. */
    if (t.repeat) {
      if (!repMatch(t.repeat, t.occStart, d)) return false;
      if (DS.isDone(t, d)) return false;
      if (!t.due.hasTime) return d < todayISO();
      const due = stamp(d, t.due.time);
      return absMin(due) < absMin(DS.nowStamp());
    }
    if (DS.isDone(t)) return false;
    /* a plain due is judged against the real clock, never against a browsed future
       day: at 18:00 today, tomorrow 09:00 is not overdue (U129) */
    if (t.due.date > todayISO()) return false;
    if (t.due.date < todayISO()) return true;
    if (!t.due.hasTime) return false; /* date-only is due all day */
    return mins(t.due.time || '23:59') < nowMin();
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

  /* ---------------- events / occurrences ----------------
     One interval model for every page: timed intervals are half-open
     [start, end) on absolute minutes; all-day ranges include their end date.
     A repeating occurrence is a real instance with its own start/end stamps,
     so a later weekly occurrence keeps its one hour (B01) and a normal crossing
     event never gains a phantom day (B02). */
  DS.eventStart = (e) => e.start.slice(0, 10);
  DS.eventOccDate = (e) => (e.repeat ? e.occStart || e.start.slice(0, 10) : e.start.slice(0, 10));

  function timedLastDate(startStamp, endStamp) {
    const d = endStamp.slice(0, 10);
    /* an interval that ends exactly at midnight has no segment on that day */
    return stampTime(endStamp) === '00:00' && d > startStamp.slice(0, 10) ? addD(d, -1) : d;
  }
  function instanceOf(e, occDate) {
    if (!e.repeat) {
      return { occStart: e.start.slice(0, 10), startStamp: e.start, endStamp: e.end, allDay: !!e.allDay };
    }
    if (!occDate) return null;
    if (e.allDay) {
      return {
        occStart: occDate, startStamp: occDate + 'T00:00',
        endStamp: addD(occDate, daySpan(e.start.slice(0, 10), e.end.slice(0, 10))) + 'T23:59',
        allDay: true,
      };
    }
    const dur = durMin(e.start, e.end);
    const st = stamp(occDate, stampTime(e.start) || '00:00');
    return { occStart: occDate, startStamp: st, endStamp: fromAbs(absMin(st) + dur), allDay: false };
  }
  function instCovers(inst, date) {
    if (!inst) return false;
    if (inst.allDay) return date >= inst.startStamp.slice(0, 10) && date <= inst.endStamp.slice(0, 10);
    return absMin(inst.startStamp) < absMin(date + 'T24:00') && absMin(inst.endStamp) > absMin(date + 'T00:00');
  }
  /* U123: every real occurrence whose interval touches `date`. A daily event that
     lasts two days therefore has TWO real instances on its second day; both must
     be reachable, not collapsed into the first one that covers the day. Ordered
     by their own start, so each instance keeps a stable identity.
     Each entry is {occStart, startStamp, endStamp, allDay}. */
  DS.evInstances = (e, date) => {
    if (!e.repeat) { const inst = instanceOf(e, null); return instCovers(inst, date) ? [inst] : []; }
    const base = e.occStart || e.start.slice(0, 10);
    const span = e.allDay
      ? daySpan(e.start.slice(0, 10), e.end.slice(0, 10))
      : Math.max(0, diffD(timedLastDate(e.start, e.end), e.start.slice(0, 10)));
    const found = [];
    /* candidate starts strictly before or on `date`: a later start cannot cover an
       earlier day, and the window is bounded by the instance's real span */
    for (let i = span; i >= 0; i--) {
      const d = addD(date, -i);
      /* R11-F: candidates start from the newest and walk backwards. A candidate
         before the series anchor is skipped, never used to end the whole loop —
         otherwise the first day of a multi-day series instance disappears. */
      if (d < base) continue;
      if (!ruleCovers(e.repeat, base, d)) continue;
      if (!repMatch(e.repeat, base, d)) continue;
      if ((e.exdates || []).includes(d)) continue; /* this occurrence itself is excluded */
      const inst = instanceOf(e, d);
      if (!instCovers(inst, date)) continue;
      /* monthly/yearly rules can put two starts on one day (e.g. an instance of an
         earlier month still running) — identity is the start date, so the same
         start never appears twice */
      if (found.some((x) => x.occStart === inst.occStart)) continue;
      found.push(inst);
    }
    return found.sort((a, b) => a.startStamp.localeCompare(b.startStamp));
  };
  /* the real instance that covers `date`, or null.
     The EXDATE check is per occurrence start date — a cross-midnight instance
     covers two days but is one instance, so deleting "this one" removes all of
     its segments and leaves every other occurrence alone (T01). */
  DS.evInstance = (e, date, occ) => {
    if (!e.repeat) {
      const inst = instanceOf(e, null);
      return instCovers(inst, date) ? inst : null;
    }
    /* U123/U131: an explicit occurrence identity wins; otherwise the latest real
       instance that covers the day is the segment the user clicked. */
    if (occ) {
      if ((e.exdates || []).includes(occ)) return null;
      if (!ruleCovers(e.repeat, e.occStart || e.start.slice(0, 10), occ)) return null;
      if (!repMatch(e.repeat, e.occStart || e.start.slice(0, 10), occ)) return null;
      const inst = instanceOf(e, occ);
      return instCovers(inst, date || occ) ? inst : null;
    }
    const base = e.occStart || e.start.slice(0, 10);
    const span = e.allDay ? daySpan(e.start.slice(0, 10), e.end.slice(0, 10)) : Math.max(0, diffD(timedLastDate(e.start, e.end), e.start.slice(0, 10)));
    /* candidate starts: at most (span+1) days back — a long multi-day instance must
       still be found when its later segment is opened */
    for (let i = 0; i <= span + 1; i++) {
      const d = addD(date, -i);
      if (d < base) break;
      if (!ruleCovers(e.repeat, base, d)) continue;
      if (!repMatch(e.repeat, base, d)) continue;
      if ((e.exdates || []).includes(d)) continue; /* this occurrence itself is excluded */
      const inst = instanceOf(e, d);
      if (instCovers(inst, date)) return inst;
    }
    return null;
  };
  function segmentOfInstance(e, inst, date) {
    if (!inst) return null;
    if (e.allDay) return { fullDay: true, startMin: 0, endMin: 1440, occStart: inst.occStart, startStamp: inst.startStamp, endStamp: inst.endStamp };
    const dayStart = absMin(date + 'T00:00'), dayEnd = dayStart + 1440;
    const from = Math.max(absMin(inst.startStamp), dayStart);
    const to = Math.min(absMin(inst.endStamp), dayEnd);
    if (to <= from) return null;
    return { fullDay: false, startMin: from - dayStart, endMin: to - dayStart, occStart: inst.occStart, startStamp: inst.startStamp, endStamp: inst.endStamp };
  }
  /* Does the event cover `date`? returns segment {fullDay,startMin,endMin} or null.
     Pass `occ` when the caller already knows which occurrence it is looking at. */
  DS.eventSegment = (e, date, occ) => segmentOfInstance(e, DS.evInstance(e, date, occ), date);
  /* U123: every visible timed segment on `date`, one per real instance. A daily
     event lasting two days shows its own two blocks on the second day. */
  DS.eventSegmentsOn = (date) => {
    const out = [];
    D.events.forEach((e) => {
      if (!DS.calVisible(e.cal) || e.allDay) return;
      DS.evInstances(e, date).forEach((inst) => {
        const seg = segmentOfInstance(e, inst, date);
        if (seg) out.push({ ev: e, seg, occStart: inst.occStart });
      });
    });
    return out.sort((a, b) => a.seg.startMin - b.seg.startMin);
  };
  DS.evOccursOn = (e, date) => !!DS.eventSegment(e, date);
  DS.eventsOn = (date) => D.events.filter((e) => DS.calVisible(e.cal) && DS.eventSegment(e, date))
    .sort((a, b) => (a.allDay === b.allDay ? a.start.localeCompare(b.start) : a.allDay ? -1 : 1));
  DS.allDayOn = (date) => D.events.filter((e) => DS.calVisible(e.cal) && e.allDay && DS.eventSegment(e, date));
  /* U194: every real all-day INSTANCE touching a day, with its occurrence identity.
     Month cells and mobile dots use this; timed grids deliberately stay timed-only. */
  DS.allDayInstancesOn = (date) => {
    const out = [];
    D.events.forEach((e) => {
      if (!DS.calVisible(e.cal) || !e.allDay) return;
      DS.evInstances(e, date).forEach((inst) => out.push({ ev: e, occStart: inst.occStart, inst }));
    });
    return out;
  };
  DS.timedOn = (date) => D.events.filter((e) => DS.calVisible(e.cal) && !e.allDay && DS.eventSegment(e, date));
  /* How much of a plan is visible on `date`, as the real clipped segment:
     23:00–次日 01:00 shows 23:00–24:00 on the first day and 00:00–01:00 on the
     next; a three-day plan shows full day / full day / its tail. The stored
     interval is untouched — this only shapes what that day shows (S11/S59). */
  DS.allocSeg = (a, date) => {
    const startAbs = absMin(DS.allocStartStamp(a));
    const endAbs = absMin(DS.allocEndStamp(a));
    const dayStart = absMin(date + 'T00:00');
    const dayEnd = dayStart + 1440;
    const from = Math.max(startAbs, dayStart);
    const to = Math.min(endAbs, dayEnd);
    if (to <= from) return null;
    const totalDates = DS.allocDates(a).length;
    const dayIdx = diffD(date, a.date);
    const lastIdx = totalDates - 1;
    return {
      date, sMin: from - dayStart, eMin: to - dayStart,
      start: clock(from - dayStart), end: to >= dayEnd ? '24:00' : clock(to - dayStart),
      crossStart: dayIdx > 0, crossEnd: dayIdx < lastIdx,
      endDate: DS.allocEndStamp(a).slice(0, 10),
      occDate: a.occDate || null,
      dayIdx, days: totalDates,
    };
  };
  DS.allocDates = (a) => {
    const endD = a.endDate || a.date;
    /* half-open end: an end at exactly 00:00 belongs to the previous day */
    const last = (mins(a.end || '00:00') === 0 && endD > a.date) ? addD(endD, -1) : endD;
    const out = [];
    for (let d = a.date; d <= last; d = addD(d, 1)) out.push(d);
    return out;
  };
  /* A plan is displayed only when its calendar is visible. Validity stays a
     business fact (B12); this is the display filter every Calendar page obeys (T02). */
  DS.allocsOn = (date) => {
    const out = [];
    D.todos.forEach((t) => {
      if (!DS.calVisible(t.cal)) return;
      (t.allocs || []).forEach((a) => {
        const dates = DS.allocDates(a);
        if (dates.indexOf(date) < 0) return;
        /* the plan stays valid regardless of the display filter (B12); the visible
           date list is clipped to the day in the display layer */
        const endD = a.endDate || a.date;
        if (date === a.date) out.push({ alloc: a, todo: t, crossEnd: endD > a.date });
        else if (date === endD && endD > a.date) out.push({ alloc: a, todo: t, crossStart: true });
        else out.push({ alloc: a, todo: t, crossStart: true, crossEnd: true });
      });
    });
    return out.sort((x, y) => ((x.crossStart ? '00:00' : x.alloc.start)).localeCompare(y.crossStart ? '00:00' : y.alloc.start));
  };
  DS.blocksOn = (date) => {
    const out = [];
    DS.eventSegmentsOn(date).forEach(({ ev: e, seg }) => {
      out.push({ type: 'event', ref: e, start: clock(seg.startMin), end: clock(seg.endMin < 1440 ? seg.endMin : 1440), sMin: seg.startMin, eMin: seg.endMin, cal: e.cal, title: e.title, date, occStart: seg.occStart });
    });
    DS.allocsOn(date).forEach(({ alloc, todo }) => {
      const seg = DS.allocSeg(alloc, date);
      if (!seg) return;
      out.push({
        type: 'alloc', ref: todo, alloc, start: seg.start, end: seg.end,
        sMin: seg.sMin, eMin: seg.eMin,
        crossStart: seg.crossStart, crossEnd: seg.crossEnd,
        cal: todo.cal, title: todo.title, date,
      });
    });
    return out.sort((a, b) => a.sMin - b.sMin);
  };
  DS.dueMarkers = (date) => {
    const out = [];
    D.todos.forEach((t) => {
      if (!DS.calVisible(t.cal)) return; /* T02: a hidden calendar hides its due marks too */
      if (!t.due || !t.due.date || !t.due.hasTime) return;
      const on = t.repeat ? repMatch(t.repeat, t.occStart, date) : t.due.date === date;
      if (!on || t.parentId) return;
      out.push({ todo: t, time: t.due.time, date });
    });
    return out;
  };

  /* sorted agenda items for a date.
     An occurrence covering several days is listed once per day (its real clipped
     segment), so "delete this occurrence" and "open this segment" always refer
     to the instance that is actually on screen (T01). */
  DS.agenda = (date) => {
    const items = [];
    DS.allDayOn(date).forEach((e) => {
      DS.evInstances(e, date).forEach((inst) => items.push({ kind: 'event', ev: e, allDay: true, at: '00:00', seg: { occStart: inst.occStart, startMin: 0, endMin: 1440 }, occDate: inst.occStart }));
    });
    DS.eventSegmentsOn(date).forEach(({ ev: e, seg }) => items.push({ kind: 'event', ev: e, allDay: false, at: clock(seg.startMin), seg, occDate: seg.occStart }));
    DS.allocsOn(date).forEach(({ alloc, todo }) => {
      const seg = DS.allocSeg(alloc, date);
      if (!seg) return;
      items.push({ kind: 'alloc', todo, alloc, seg, crossStart: seg.crossStart, at: seg.start, occDate: alloc.occDate || null });
    });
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
      /* real history from the series anchor; every open occurrence is one row,
         newest first, so a long series never collapses into a single aggregate (S04) */
      const from = t.occStart || (t.due && t.due.date) || addD(todayISO(), -30);
      const dates = DS.todoOccDates(t, from, addD(todayISO(), -1)).filter((d) => !DS.isDone(t, d));
      dates.slice(-160).reverse().forEach((d) => {
        out.push({ todo: t, date: d, missed: dates.length, dates });
      });
    });
    return out.sort((a, b) => b.date.localeCompare(a.date));
  };
  DS.todoDoneOn = (t, date) => {
    if (t.repeat) return !!(t.occDone && t.occDone[date]);
    return !!t.done && t.doneAt === date;
  };
  DS.todayGroups = () => {
    const dueToday = D.todos.filter((t) => !t.parentId && DS.isDueToday(t) && !DS.isDone(t))
      .sort((a, b) => {
        const at = a.due.hasTime ? a.due.time : '23:59', bt = b.due.hasTime ? b.due.time : '23:59';
        return at === bt ? b.priority - a.priority : at.localeCompare(bt);
      });
    const missed = DS.missedOccurrences();
    /* non-repeating overdue, plus a repeating todo whose own today instance
       already passed its clock — each row appears in exactly one group */
    const overdue = D.todos.filter((t) => {
      if (t.parentId || DS.isDueToday(t) || DS.isDone(t)) return false;
      if (t.repeat) return !!t.due && t.due.date && repMatch(t.repeat, t.occStart, todayISO()) && DS.isOverdue(t, todayISO());
      return DS.isOverdue(t);
    }).sort((a, b) => ((a.repeat ? todayISO() : a.due.date) || '').localeCompare((b.repeat ? todayISO() : b.due.date) || ''));
    const done = D.todos.filter((t) => !t.parentId && DS.todoDoneOn(t, todayISO()));
    /* a row completed from Today keeps its place for the window (S14) */
    const recent = (S.recentDone || []).filter((r) => Date.now() - r.at < DS.RECENT_MS && DS.todo(r.id))
      .map((r) => ({ r, t: DS.todo(r.id) }));
    return { dueToday, missed, overdue, done, recent };
  };
  DS.todayDue = () => D.todos.filter((t) => !t.parentId && DS.isDueToday(t));

  /* A shared helper for every Now/timeline card: the item's real clipped segment
     on `date`, not its raw stored clock. Returns null when it does not touch the
     day. This is what keeps 23:00–次日 01:00 from showing "正在进行" all day
     after it has ended (S11). */
  DS.itemSeg = (a, date) => {
    if (!a) return null;
    if (a.kind === 'event') {
      const seg = a.seg || DS.eventSegment(a.ev, date);
      if (!seg) return null;
      return { sMin: seg.startMin, eMin: seg.endMin, at: clock(seg.startMin), endTxt: seg.endMin >= 1440 ? '24:00' : clock(seg.endMin) };
    }
    if (a.kind === 'alloc') return DS.allocSeg(a.alloc, date);
    if (a.kind === 'due') { const m = mins(a.at); return { sMin: m, eMin: m, at: a.at, endTxt: a.at }; }
    return null;
  };
  /* ---------------- completed-in-place window ----------------
     §8.4 / G03: a completed row stays where it was for ~5s with Undo before
     regrouping. Records are session-scoped and swept on every render.
     R8-D / U113 / U114: the record remembers the surface date AND the group it
     was in, because "where it was" depends on which page and which date the
     user acted on — a plain todo completed while browsing a due date must stay
     on that date, not be pulled back to today. */
  DS.RECENT_MS = 5000;
  DS.recentDone = (date) => {
    const now = Date.now();
    S.recentDone = (S.recentDone || []).filter((r) => now - r.at < DS.RECENT_MS && DS.todo(r.id));
    if (date == null) return S.recentDone.slice();
    return S.recentDone.filter((r) => (r.date || r.occ || null) === date);
  };
  /* rows completed from one surface: keep them in that surface's own place for
     the window, with the group they came from, so Done rows do not vanish (S14) */
  DS.recentIn = (date, group) => DS.recentDone(date).filter((r) => (group ? r.group === group : true));
  /* U136: is this exact id+occurrence still inside its in-place window? The
     completed group must not repeat a row another group is already pinning. */
  DS.recentHas = (id, occ) => DS.recentDone().some((r) => r.id === id && (r.occ || null) === (occ || null));
  /* drop a record (completing then cancelling must never leave a stale pinned row) */
  DS.recentDoneDrop = (id, occ) => {
    S.recentDone = (S.recentDone || []).filter((r) => !(r.id === id && (r.occ || null) === (occ || null)));
  };
  DS.markRecentDone = (id, occ, group, date) => {
    /* keyed by todo + occurrence so two occurrences both keep their in-place row (R22) */
    S.recentDone = (S.recentDone || []).filter((r) => !(r.id === id && (r.occ || null) === (occ || null)));
    S.recentDone.push({ id, occ: occ || null, date: date || occ || null, at: Date.now(), group: group || 'none' });
    /* one session-scoped sweep: after the window, re-render so the row rejoins
       its real group. Idempotent — a later completion just refreshes it.
       U132: never repaint under an open editor; the pinned row leaves on the next
       safe render instead of destroying the text the user is still writing. */
    clearTimeout(DS._recentTimer);
    DS._recentTimer = setTimeout(() => {
      DS._recentTimer = null;
      if (DS.isEditing()) { S.recentDoneExpired = true; return; }
      S.recentDone = (S.recentDone || []).filter((r) => Date.now() - r.at < DS.RECENT_MS);
      DS.render();
    }, DS.RECENT_MS + 60);
  };
  /* true while a surface the user is typing in (or a modal) owns the screen */
  DS.isEditing = () => {
    if (S.overlay) return true;
    const ae = document.activeElement;
    if (ae && /input|textarea|select/i.test(ae.tagName || '')) return true;
    return !!(S.detail && DS.busyEditing && DS.busyEditing());
  };
  /* undo key: only the specific association removed comes back (S23/S24).
     U190: the shared association writers report the REAL persistence result and
     restore the exact association on refusal, so every caller can tell the truth. */
  DS.removeTagOnce = (obj, tagId) => {
    if (!obj || !(obj.tags || []).includes(tagId)) return null;
    const before = obj.tags.slice();
    obj.tags = obj.tags.filter((x) => x !== tagId);
    if (!DS.persist()) { obj.tags = before; return null; }
    DS.render();
    return { before };
  };
  DS.restoreTagOnce = (obj, tagId) => {
    if (!obj || !DS.tag(tagId)) return false; /* never resurrect a deleted tag */
    obj.tags = obj.tags || [];
    if (obj.tags.includes(tagId)) return true;
    const before = obj.tags.slice();
    obj.tags.push(tagId);
    if (!DS.persist()) { obj.tags = before; return false; }
    return true;
  };
  /* attachments: remove one by id, restore only that id (S24) */
  DS.removeAttachOnce = (obj, fileId) => {
    if (!obj) return null;
    const list = obj.attach || [];
    const idx = list.findIndex((f) => f.id === fileId);
    if (idx < 0) return null;
    const file = { ...list[idx] };
    obj.attach = list.filter((f) => f.id !== fileId);
    if (!DS.persist()) { obj.attach = list; return null; }
    DS.render();
    return { file, index: idx };
  };
  DS.restoreAttachOnce = (obj, rec) => {
    if (!obj || !rec || !rec.file) return false;
    obj.attach = obj.attach || [];
    if (obj.attach.some((f) => f.id === rec.file.id)) return true;
    const before = obj.attach.slice();
    obj.attach.splice(Math.min(rec.index, obj.attach.length), 0, rec.file);
    if (!DS.persist()) { obj.attach = before; return false; }
    return true;
  };
  DS.groupOf = (t, date) => {
    const d = date || todayISO();
    if (t.repeat) {
      /* U113: a series completed from Today must pin in the group it was seen in,
         not always in "missed" — that is only true for a past occurrence. */
      if (d < todayISO()) return 'missed';
      if (DS.isDueToday(t)) return 'today';
      if (DS.isOverdue(t, d)) return 'overdue';
      return 'series';
    }
    if (DS.isDueToday(t)) return 'today';
    if (DS.isOverdue(t, date)) return 'overdue';
    return DS.dueDate(t) ? 'later' : 'none';
  };
  /* U112: does the plan's block read as "done" on `date`? A plan belongs to the
     occurrence it serves, so its state is that occurrence's own — completing
     today's instance must not tick tomorrow's block (and vice versa). */
  DS.planDone = (t, a, date) => {
    if (!t) return false;
    if (t.repeat) {
      const occ = a && a.occDate ? a.occDate : null;
      const d = occ || date || todayISO();
      return DS.isDone(t, d);
    }
    return !!t.done;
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

  /* ---------------- plans (allocations): one writer, one identity ----------------
     Every entry — Today row, Todo list, Detail, subtask row, desktop/mobile
     Planning, blank slot, drag and AI — calls these. A plan carries:
       date/start (+ optional endDate/end)  the real interval
       occDate                              which series occurrence it serves
     `occDate` is independent from `date`: arranging Monday's occurrence on
     Tuesday keeps occDate = Monday (B14). */
  DS.allocEndStamp = (a) => stamp(a.endDate || a.date, a.end || '00:00');
  DS.allocStartStamp = (a) => stamp(a.date, a.start || '00:00');
  DS.allocRange = (v) => ({ date: v.date, start: v.start || '00:00', end: v.end || '00:00', endDate: v.endDate || v.date });
  DS.allocValid = (v) => {
    if (!v || !v.date || !v.start) return false;
    /* U167: validate the real date, both clocks and a positive duration. A stored
       "25:00–26:00" used to pass because only the duration was checked. Cross-midnight
       stays legal (endDate later, or an earlier end clock on the same start date). */
    if (!isRealDate(v.date)) return false;
    if (v.endDate && !isRealDate(v.endDate)) return false;
    if (!isClock(v.start) || !isClock(v.end || '00:00')) return false;
    if (v.endDate && v.endDate < v.date) return false;
    const a = stamp(v.date, v.start), b = stamp(v.endDate || v.date, v.end || '00:00');
    return durMin(a, b) > 0;
  };
  /* does this plan serve occurrence `occ`? (non-series plans belong to the todo as a whole) */
  DS.allocFor = (a, t, occ) => (t && t.repeat ? (a.occDate || null) === (occ || null) : true);
  DS.plansFor = (t, occ) => (t.allocs || []).filter((a) => DS.allocFor(a, t, occ));

  /* U81/U107: every public plan writer reports the real persistence result. On a
     refused write the in-memory mutation is rolled back, so the caller can never
     show "saved" while memory and disk disagree. `opts.defer` lets one business
     operation (arrange) stage the plan and make the single commit itself. */
  DS.addAlloc = (t, v, opts) => {
    /* canonical write path: keeps the whole interval, never a half one (B07) */
    if (!DS.allocValid(v)) return null;
    const a = { id: uid('a'), date: v.date, start: v.start, end: v.end, occDate: v.occDate || null };
    if (v.endDate && v.endDate !== v.date) a.endDate = v.endDate;
    t.allocs = t.allocs || [];
    t.allocs.push(a);
    if (opts && opts.defer) return a;
    if (!DS.persist()) { t.allocs = t.allocs.filter((x) => x.id !== a.id); return null; }
    return a;
  };
  DS.updateAlloc = (t, id, patch) => {
    const a = (t.allocs || []).find((x) => x.id === id);
    if (!a) return null;
    const next = { ...a, ...patch };
    /* U196: "same day" is represented by the ABSENCE of endDate. Normalising here
       means an Undo that restores a same-day interval really removes a newer
       endDate instead of leaving it behind. */
    if (next.endDate == null || next.endDate === next.date) delete next.endDate;
    if (!DS.allocValid(next)) return null;
    const prev = { ...a };
    Object.keys(a).forEach((k) => { if (!(k in next)) delete a[k]; });
    Object.assign(a, next);
    if (!DS.persist()) {
      Object.keys(a).forEach((k) => { if (!(k in prev)) delete a[k]; });
      Object.assign(a, prev);
      return null;
    }
    return a;
  };
  DS.removeAlloc = (t, id) => {
    const list = t.allocs || [];
    const idx = list.findIndex((x) => x.id === id);
    if (idx < 0) return null;
    const [a] = list.splice(idx, 1);
    if (!DS.persist()) { list.splice(idx, 0, a); return null; }
    return { alloc: a, index: idx };
  };
  DS.restoreAlloc = (t, a, idx) => {
    t.allocs = t.allocs || [];
    /* restore by identity, never by pushing a duplicate */
    if (t.allocs.some((x) => x.id === a.id)) return true;
    if (idx == null) t.allocs.push(a); else t.allocs.splice(idx, 0, a);
    if (!DS.persist()) { t.allocs = t.allocs.filter((x) => x.id !== a.id); return false; }
    return true;
  };

  /* ---------------- occurrence identity ---------------- */
  /* A series occurrence is a real date with a real start. Completed occurrences
     are still listed (they carry their own state) but cannot be arranged. */
  DS.occChoices = (t, from, days, mode) => {
    if (!t || !t.repeat) return [];
    const base = from || todayISO();
    const anchor = t.occStart || base;
    const to = addD(base, days || 120);
    /* every real instance inside the window, walked from the series anchor so
       already-completed history is present too (U128) */
    const all = DS.todoOccDates(t, anchor < base ? anchor : base, to);
    /* the series entry offers every real instance the user may still act on — newer
       missed ones first, then the ones still ahead (R07) */
    const missed = all.filter((d) => d < base && !DS.occDone(t, d)).sort((a, b) => b.localeCompare(a));
    const ahead = all.filter((d) => d >= base && !DS.occDone(t, d));
    const open = missed.concat(ahead);
    /* U128: the action decides. Completing must also reach a *done* past instance
       (otherwise a completed occurrence can never be un-completed); arranging must
       not offer one. Completed ones are grouped last, never interleaved. */
    if (mode !== 'complete' && mode !== 'open' && mode !== 'all') return open;
    const donePast = all.filter((d) => d < base && DS.occDone(t, d)).sort((a, b) => b.localeCompare(a));
    const doneAhead = all.filter((d) => d >= base && DS.occDone(t, d));
    const combined = open.concat(donePast, doneAhead);
    return combined.length ? combined : all;
  };
  /* U146: the next real instance is computed from the rule itself. A fixed
     400-day forward probe missed legal intervals longer than that (e.g. every
     two years), so it returned an old instance or nothing. Walk the rule until
     the first occurrence at/after the date; only when the rule truly has no
     later instance fall back to the previous one. COUNT/UNTIL still apply. */
  DS.nearestOccFor = (rep, start, date) => {
    if (!rep || !start || !date) return null;
    if (DS.repMatch(rep, start, date)) return date;
    let next = null;
    walkOcc(rep, start, null, (d) => {
      if (d >= date) { next = d; return false; }
      return true;
    });
    if (next) return next;
    let prev = null;
    walkOcc(rep, start, date, (d) => { prev = d; return true; });
    return prev;
  };
  DS.nearestOcc = (t, date) => (t && t.repeat ? DS.nearestOccFor(t.repeat, t.occStart || date, date) : null);
  /* links a plan to a real occurrence, or reports that the rule has none */
  DS.linkPlanOcc = (t, planDate) => (t && t.repeat ? DS.nearestOcc(t, planDate) : null);
  DS.occValid = (t, d) => !!t && !!d && (t.repeat ? repMatch(t.repeat, t.occStart, d) : (t.due.date === d || (t.allocs || []).some((a) => (a.occDate || a.date) === d)));
  DS.occDone = (t, d) => (t && t.repeat ? !!(t.occDone && t.occDone[d]) : !!t.done);
  /* series entry: choose the real occurrence, never guess today (B06/R07).
     Every actionable instance is reachable — newer missed ones first, then the
     ones ahead — with paging and a far jump, never a silent 40-row cap (T05). */
  DS.pickOccurrence = function (t, opts, cb) {
    opts = opts || {};
    DS.occurrencePicker(t, opts, cb);
  };

  DS.occurrencePicker = function (t, opts, cb) {
    opts = opts || {};
    const from = opts.from || (t.due && t.due.date) || todayISO();
    const mode = opts.mode;
    const anchorDate = t.occStart || from;
    let dates = DS.occChoices(t, from, opts.days || 730, mode);
    const PAGE = 12;
    let page = 0;
    let jump = '';
    let note = '';
    const paint = () => {
      const total = dates.length;
      const pages = Math.max(1, Math.ceil(total / PAGE));
      if (page > pages - 1) page = pages - 1;
      if (page < 0) page = 0;
      const slice = dates.slice(page * PAGE, page * PAGE + PAGE);
      const head = total ? '第 ' + (page + 1) + '/' + pages + ' 页 · 共 ' + total + ' 个可操作实例' : '';
      DS.dialog({
        title: opts.title || '选择哪一次？', width: 420,
        body: '<div class="ok-note">' + (mode === 'complete' || mode === 'open' || mode === 'all'
          ? '完成与取消完成按实例记录；已完成的过去实例也可以在这里取消。'
          : '安排只发生在未完成的实例上；已完成的这一次不可再安排。') + '</div>' +
          /* U144: the far-jump entry exists even when the initial list is empty, so a
             legitimate instance outside the 730-day window is still reachable. */
          '<div class="occ-head"><span class="k">' + (head || '这个系列还没有已加载的可操作实例') + '</span>' +
            '<label class="occ-jump"><span>跳到</span><input type="date" data-jump value="' + jump + '" aria-label="跳到某个日期"></label></div>' +
          (note ? '<div class="ok-note">' + note + '</div>' : '') +
          '<div class="pick-list">' + (slice.length ? slice.map((d) => {
            const done = DS.occDone(t, d);
            const plans = DS.plansFor(t, d).length;
            const state = d < from ? '遗漏' : d === todayISO() ? '今天' : '未来';
            return '<button class="pick-row' + (d === opts.selected ? ' on' : '') + '" type="button" data-occpick="' + d + '"><span class="t">' + U.md(d) + ' · 周' + U.wd(d) + '</span>' +
              '<span class="m">' + state + ' · ' + (done ? '已完成这次' : '未完成') + (plans ? ' · ' + plans + ' 段计划' : '') + '</span></button>';
          }).join('') : '<div class="ok-note">这个系列在该窗口内没有可选的实例；可以用上面的「跳到」按真实规则定位某个日期。</div>') + '</div>' +
          (pages > 1 ? '<div class="occ-nav"><button class="btn sm" type="button" data-pg="-1"' + (page === 0 ? ' disabled' : '') + '>← 更早</button>' +
            '<span class="hint">' + U.mdShort(dates[page * PAGE]) + ' – ' + U.mdShort(dates[Math.min(total - 1, page * PAGE + PAGE - 1)]) + '</span>' +
            '<button class="btn sm" type="button" data-pg="1"' + (page >= pages - 1 ? ' disabled' : '') + '>更晚 →</button></div>' : ''),
        foot: '<div class="sp"></div><button class="btn" type="button" data-c>关闭</button>',
        /* U161: cancelling a nested occurrence picker must return to the surface
           that opened it (the AI review card) with every unsubmitted field intact. */
        onClose: (cancel) => { if (cancel && opts.onCancel) opts.onCancel(); },
        onMount: (root, close) => {
          root.querySelectorAll('[data-occpick]').forEach((b) => b.onclick = () => { close(); cb(b.dataset.occpick); });
          root.querySelectorAll('[data-pg]').forEach((b) => b.onclick = () => { page += +b.dataset.pg; paint(); });
          const j = root.querySelector('[data-jump]');
          if (j) j.onchange = () => {
            jump = j.value;
            if (!jump) { note = ''; paint(); return; }
            /* U145: the far jump shares the action filter with the initial list, so a
               completed instance can never be arranged from here either. */
            const nextOcc = DS.nearestOccFor(t.repeat, anchorDate, jump);
            let target = U.addD(jump, 370);
            if (nextOcc && nextOcc > target) target = U.addD(nextOcc, 370);
            const baseEnd = U.addD(from, 730);
            const startBase = jump < from ? jump : from;
            const endD = target > baseEnd ? target : baseEnd;
            const spanDays = Math.max(0, U.diffD(endD, startBase));
            dates = DS.occChoices(t, startBase, spanDays, mode);
            const isInst = DS.repMatch(t.repeat, anchorDate, jump);
            const actionable = mode !== 'complete' && mode !== 'open' && mode !== 'all';
            let idx = dates.indexOf(jump);
            if (idx < 0) {
              idx = dates.findIndex((d) => d >= jump);
              if (idx < 0) idx = dates.length - 1;
              const near = idx >= 0 && dates[idx] ? U.md(dates[idx]) : '';
              if (!isInst) note = '「' + jump + '」不是这个系列的实例。' + (near ? '已定位到最近的可用实例 ' + near + '。' : '这个日期附近没有可用实例。');
              else if (DS.occDone(t, jump) && actionable) note = '这一天已完成，安排模式下不可选。' + (near ? '已定位到最近的可用实例 ' + near + '。' : '');
              else note = '这一天当前不可操作。' + (near ? '已定位到最近的可用实例 ' + near + '。' : '附近没有可用实例。');
            } else note = '';
            page = idx < 0 ? 0 : Math.floor(idx / PAGE);
            paint();
          };
          root.querySelector('[data-c]').onclick = () => close(true);
        },
      });
    };
    paint();
  };

  /* ---------------- completion: one path for every entry ---------------- */
  /* Every completion / cancel / Undo is judged against a snapshot of the object
     it changed. A refused write restores that snapshot (memory and disk stay
     equal); an Undo runs only while the fields it claims to restore are still
     untouched — unrelated pages, other objects and their own writes no longer
     disable it (R8-B/R8-C/R8-D). */
  const sameJson = (a, b) => JSON.stringify(a) === JSON.stringify(b);
  function todoSnap(t) { return JSON.parse(JSON.stringify(t)); }
  function restoreTodoSnap(t, snap) {
    Object.keys(t).forEach((k) => { if (!(k in snap)) delete t[k]; });
    Object.keys(snap).forEach((k) => { t[k] = JSON.parse(JSON.stringify(snap[k])); });
  }
  /* An Undo is local: it is safe while the fields it will rewrite are still
     exactly what right now's action left behind. Comparing against the written
     state (not the pre-action one) means paging, edits to other todos and their
     writes never disable it, while a later re-arrange or re-completion does. */
  function undoStillSafe(t, written) {
    /* a new plan is the destructive case: restoring the old plans would keep the
       new work AND resurrect stale ones, so it is checked and named first */
    if (!sameJson(t.allocs || [], written.allocs || [])) return '完成之后又有新的计划安排；撤销会恢复过期计划，因此不再可用';
    if (t.repeat) {
      if (!sameJson(t.occDone || {}, written.occDone || {})) return '这次系列的完成记录已经变了，撤销不再可用';
    } else if (t.done !== written.done || (t.doneAt || null) !== (written.doneAt || null)) {
      return '这条待办的完成状态已经变了，撤销不再可用';
    }
    return null;
  }
  /* Releases only plans that have not started yet, judged on full timestamps;
     Undo restores exactly those, by identity. A completed occurrence cannot be
     arranged. */
  function releaseFuturePlans(t, occ) {
    const nowStamp = DS.nowStamp();
    const nowAbs = absMin(nowStamp);
    const released = [];
    (t.allocs || []).slice().forEach((a) => {
      if (!DS.allocFor(a, t, occ)) return;
      if (absMin(DS.allocStartStamp(a)) <= nowAbs) return; /* already running or history: keep */
      const index = t.allocs.findIndex((x) => x.id === a.id);
      if (index >= 0) { released.push({ alloc: { ...a }, index }); t.allocs.splice(index, 1); }
    });
    return released;
  }
  function restorePlans(t, released) {
    released.slice().sort((a, b) => a.index - b.index).forEach((r) => {
      t.allocs = t.allocs || [];
      if (t.allocs.some((x) => x.id === r.alloc.id)) return;
      t.allocs.splice(Math.min(r.index, t.allocs.length), 0, r.alloc);
    });
  }
  /* one toast for a refused Undo: state is untouched, reason is named */
  function undoRefused(why) {
    DS.toast('撤销没有执行：' + why + '。当前状态保持不变', null, null, { ttl: 6500 });
  }
  DS.completeTodo = function (id, occDate, viewDate, groupHint) {
    if (typeof occDate === 'boolean') occDate = null;
    const t = DS.todo(id); if (!t) return false;
    const today = todayISO();
    const pin = viewDate || today;
    if (t.repeat) {
      const d = occDate;
      if (!d) return false; /* callers must choose a real occurrence (B06) */
      if (!repMatch(t.repeat, t.occStart, d)) { DS.toast('这一天不是这个系列的实例'); return false; }
      const snap = todoSnap(t);
      if (DS.occDone(t, d)) {
        delete t.occDone[d];
        DS.recentDoneDrop(t.id, d);
        /* U105/R8-B: a cancelled completion is only real when the write landed;
           otherwise the exact completed state (and its plans) is put back. */
        const okC = DS.persist(); DS.render();
        if (!okC) {
          restoreTodoSnap(t, snap); DS.render();
          DS.toast('本地存储写入失败：没有取消这次完成，实例保持已完成。请检查浏览器存储权限后重试。', null, null, { ttl: 7000 });
          return false;
        }
        const written = todoSnap(t);
        DS.toast('已取消 ' + U.mdShort(d) + ' 的完成', '撤销', () => {
          /* U153: resolve the object that exists now — a whole-dataset rollback may
             have replaced the object graph since this callback was created. */
          const cur = DS.todo(t.id);
          if (!cur) { undoRefused('对象已不在当前数据中'); return; }
          const why = undoStillSafe(cur, written);
          if (why) { undoRefused(why); return; }
          const before = todoSnap(cur);
          cur.occDone[d] = true;
          const rel = releaseFuturePlans(cur, d);
          /* U105/R8-B: roll back before drawing the refusal toast */
          if (!DS.persist()) { restoreTodoSnap(cur, before); DS.render(); undoRefused('本地存储写入失败'); return; }
          DS.render();
          void rel;
        });
        return true;
      }
      const released = releaseFuturePlans(t, d);
      t.occDone[d] = true;
      DS.markRecentDone(t.id, d, groupHint || DS.groupOf(t, d), pin);
      const ok = DS.persist(); DS.render();
      if (!ok) {
        restoreTodoSnap(t, snap);
        S.recentDone = (S.recentDone || []).filter((r) => !(r.id === t.id && r.occ === d));
        DS.render();
        DS.toast('本地存储写入失败：没有保存这次完成，实例保持未完成。请检查浏览器存储权限后重试。', null, null, { ttl: 7000 });
        return false;
      }
      /* an Undo restores the completion state AND the plans this completion
         released — but only while both are still exactly as it left them. */
      const written = todoSnap(t);
      DS.toast('已完成 ' + U.mdShort(d) + ' 这一次' + (released.length ? '，并释放 ' + released.length + ' 段计划' : ''), '撤销', () => {
        /* U153/U136: resolve the live object and drop the in-place completion row
           only when the Undo really landed. */
        const cur = DS.todo(t.id);
        if (!cur) { undoRefused('对象已不在当前数据中'); return; }
        const why = undoStillSafe(cur, written);
        if (why) { undoRefused(why); return; }
        const before = todoSnap(cur);
        delete cur.occDone[d];
        restorePlans(cur, released);
        if (!DS.persist()) { restoreTodoSnap(cur, before); DS.render(); undoRefused('本地存储写入失败'); return; }
        DS.recentDoneDrop(t.id, d);
        DS.render();
      });
      return true;
    }
    const snap = todoSnap(t);
    if (t.done) {
      t.done = false; delete t.doneAt;
      DS.recentDoneDrop(id, null);
      /* U105/R8-B: the cancellation is only real when the write landed */
      const okC = DS.persist(); DS.render();
      if (!okC) {
        restoreTodoSnap(t, snap); DS.render();
        DS.toast('本地存储写入失败：没有取消完成，待办保持已完成。请检查浏览器存储权限后重试。', null, null, { ttl: 7000 });
        return false;
      }
      const written = todoSnap(t);
      DS.toast('已取消完成「' + t.title + '」', '撤销', () => {
        const cur = DS.todo(id);
        if (!cur) { undoRefused('对象已不在当前数据中'); return; }
        const why = undoStillSafe(cur, written);
        if (why) { undoRefused(why); return; }
        const before = todoSnap(cur);
        cur.done = true; if (snap.doneAt) cur.doneAt = snap.doneAt;
        /* re-completing obeys the same rule as completing: future plans are released */
        releaseFuturePlans(cur, null);
        if (!DS.persist()) { restoreTodoSnap(cur, before); DS.render(); undoRefused('本地存储写入失败'); return; }
        DS.render();
      });
      return true;
    }
    /* S14: capture the row's real group BEFORE marking it done — groupOf of a
       finished plain todo no longer says "today", so the pinned row would land in
       the wrong group instead of staying where the user completed it. */
    const fromGroup = groupHint || DS.groupOf(t, today);
    t.done = true; t.doneAt = today;
    const released = releaseFuturePlans(t, null);
    DS.markRecentDone(id, null, fromGroup, pin);
    /* one write, not two: group the notification around the real persist result */
    const ok = DS.persist(); DS.render();
    if (!ok) {
      restoreTodoSnap(t, snap);
      S.recentDone = (S.recentDone || []).filter((r) => !(r.id === id && !r.occ));
      DS.render();
      DS.toast('本地存储写入失败：没有保存完成状态，待办保持未完成。请检查浏览器存储权限后重试。', null, null, { ttl: 7000 });
      return false;
    }
    const written = todoSnap(t);
    DS.toast('已完成「' + t.title + '」' + (released.length ? '，并释放 ' + released.length + ' 段未来计划' : ''), '撤销', () => {
      const cur = DS.todo(id);
      if (!cur) { undoRefused('对象已不在当前数据中'); return; }
      const why = undoStillSafe(cur, written);
      if (why) { undoRefused(why); return; }
      const before = todoSnap(cur);
      cur.done = false; delete cur.doneAt;
      restorePlans(cur, released);
      /* U105/R8-B: a refused Undo puts the exact completed state back — the toast
         is drawn after the rollback, so it never claims a state the model lacks */
      if (!DS.persist()) { restoreTodoSnap(cur, before); DS.render(); undoRefused('本地存储写入失败'); return; }
      /* R11-E/U136: a successful Undo removes the in-place completed row */
      DS.recentDoneDrop(id, null);
      DS.render();
    });
    return true;
  };
  /* Every row/entry calls this: a series without a known occurrence asks first.
     A known instance (occDate) completes directly. `viewDate` is the surface the
     user acted on, so the in-place row keeps its place on that date (U113/U114). */
  DS.completeViaUI = function (id, occDate, viewDate, groupHint) {
    const t = DS.todo(id); if (!t) return;
    if (t.repeat && !occDate) { DS.pickOccurrence(t, { title: '完成哪一次？', from: todayISO(), mode: 'complete' }, (d) => DS.completeTodo(id, d, viewDate, groupHint)); return; }
    DS.completeTodo(id, occDate || null, viewDate, groupHint);
  };

  /* ---------------- arranging: one path for every entry ---------------- */
  /* opts: {occDate, date, start, end, endDate, slot, ask}
     `ask` opens the schedule picker; otherwise the given interval is written.
     A completed object — a finished occurrence, or a finished plain todo — may
     not gain a new plan; this is checked here so every entry agrees (S16/S45). */
  DS.canArrange = (t, occ) => {
    if (!t) return { ok: false, why: '对象已不存在' };
    if (t.repeat) { if (occ && DS.occDone(t, occ)) return { ok: false, why: '这次已经完成，不能再安排' }; }
    else if (t.done) return { ok: false, why: '这条待办已完成，不能再安排' };
    return { ok: true };
  };
  DS.arrangeTodo = function (t, opts) {
    opts = opts || {};
    if (!t) return;
    const occ = opts.occDate || null;
    const gate = DS.canArrange(t, occ);
    if (!gate.ok) { DS.toast(gate.why); return; }
    const write = (v) => {
      /* U192: a slot's visible end "24:00" is the day boundary, never a stored
         clock. Normalise it to the next day's real 00:00 before validation. */
      let endDate = v.endDate || null;
      let end = v.end;
      if (end === '24:00') { end = '00:00'; if (!endDate) endDate = addD(v.date, 1); }
      /* U107: this is ONE business operation. Stage the plan without its own write
         and commit once; a refused write removes it from memory with no second,
         possibly diverging commit. */
      const a = DS.addAlloc(t, { date: v.date, start: v.start, end, endDate, occDate: occ }, { defer: true });
      if (!a) { DS.toast('这段计划的时间无效，未写入'); return; }
      const ok = DS.persist();
      if (!ok) {
        t.allocs = (t.allocs || []).filter((x) => x.id !== a.id);
        DS.render();
        DS.toast('本地存储写入失败：这段计划没有保存。请检查浏览器存储权限后重试。', null, null, { ttl: 7000 });
        return;
      }
      DS.render();
      const written = { date: a.date, start: a.start, end: a.end, endDate: a.endDate || null };
      DS.toast('已为「' + t.title + '」安排 ' + U.mdShort(a.date) + ' ' + a.start + '–' + (a.endDate && a.endDate !== a.date ? U.mdShort(a.endDate) + ' ' : '') + a.end + '（截止未改）', '撤销', () => {
        /* U177: the Undo owns only the interval THIS action wrote. A later edit of
           the same plan is newer work and blocks it; a refused delete is reported. */
        const cur = DS.todo(t.id);
        if (!cur) { undoRefused('对象已不在当前数据中'); return; }
        const curA = DS.allocById(cur, a.id);
        if (!curA) { undoRefused('这段计划已不在当前数据中'); return; }
        if (!DS.fieldsMatch(curA, written)) { undoRefused('这段计划之后又被修改'); return; }
        if (!DS.removeAlloc(cur, a.id)) { undoRefused('本地存储写入失败'); return; }
        DS.render();
      });
    };
    if (opts.ask) {
      DS.schedulePicker({ date: opts.date || occ || (t.due && t.due.date) || S.browse || todayISO() }, write);
      return;
    }
    const base = opts.date || occ || todayISO();
    write({ date: base, start: opts.start || '09:00', end: opts.end || clock(mins(opts.start || '09:00') + 60), endDate: opts.endDate });
  };
  /* entry used by list rows / detail / mobile: knows whether an occurrence is already fixed */
  DS.arrangeViaUI = function (t, occDate, opts) {
    opts = opts || {};
    if (!t) return;
    const gate = DS.canArrange(t, t.repeat ? occDate : null);
    if (!gate.ok) { DS.toast(gate.why); return; }
    if (t.repeat && !occDate) { DS.pickOccurrence(t, { title: '安排哪一次？', from: todayISO() }, (d) => DS.arrangeTodo(t, { ...opts, occDate: d, ask: true })); return; }
    DS.arrangeTodo(t, { ...opts, occDate: occDate || null, ask: true });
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
    /* the default end is a real stamp, never a 24:00 clock: 23:30 + 1h crosses
       midnight only when the day can still express it (B11/B30) */
    const startStamp = stamp(date, clock(startMin));
    /* 23:30 + 1h is a real next-day 00:30, not a 24:00 clock on the same day */
    const endStamp = stampAddMin(startStamp, 60);
    const d = {
      type: type || 'todo', open: true, origin: origin || 'today',
      title: opts.title || '', more: false, cal: opts.cal || dz, tags: [], notes: '', nlp: null, manual: {},
      attachments: [],
      reminders: [],
      todo: { due: { hasTime: false, date: null, time: null }, alloc: null, priority: 0, repeat: null },
      event: {
        start: startStamp, end: endStamp,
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
    /* any real edit counts, including calendar, all-day and event time (R19) */
    return !!(c.title || c.notes || c.tags.length || c.reminders.length || c.attachments.length ||
      c.todo.due.date || c.todo.alloc || c.todo.priority || c.todo.repeat ||
      c.event.loc || c.event.repeat || c.editing ||
      (c.manual && (c.manual.cal || c.manual.time || c.manual.allDay)) ||
      c.cal !== DS.defaultCal().id);
  };
  DS.dropDraft = () => { S.composer = null; };

  /* S68: a live draft must never keep pointing at a deleted calendar or tag. Called
     after every delete of those; the draft is repaired in place and the user is told
     which reference was replaced — nothing invalid is written silently. */
  DS.reconcileDraft = (what, removedId) => {
    const c = S.composer;
    if (!c) return;
    if (what === 'cal') {
      if (!DS.cal(c.cal)) {
        const nd = DS.defaultCal().id;
        c.cal = nd;
        DS.toast('草稿里的日历已被删除，已改为默认日历「' + DS.calName(nd) + '」');
      }
      if (c.todo && c.todo.alloc && c.todo.alloc.cal && !DS.cal(c.todo.alloc.cal)) delete c.todo.alloc.cal;
    }
    if (what === 'tag') {
      const had = (c.tags || []).filter((id) => DS.tag(id));
      if (had.length !== (c.tags || []).length) {
        c.tags = had;
        DS.toast('草稿里的标签已被删除，已从草稿移除');
      }
    }
    DS.render();
  };

  /* ---------------- navigation ----------------
     Each source layer keeps its own scroll snapshot, so opening a detail from
     Search and then a child from that detail does not overwrite the outer layer's
     position (R18). */
  DS.captureScroll = (key) => {
    const grab = (sel) => { const el = document.querySelector(sel); return el ? el.scrollTop : 0; };
    const snap = { list: grab('[data-scroll-in]'), grid: grab('[data-gscroll]'), plan: grab('[data-plan-scroll]'), search: grab('#search-res'), mobile: grab('.m-scroll'), settings: grab('[data-settings-scroll]'), page: grab('[data-page-scroll]'), agenda: grab('[data-agscroll]') };
    S.scrolls = S.scrolls || [];
    const layer = { key: key || 'root', snap, at: Date.now() };
    /* keep only the layers currently active: a fresh root capture clears old ones */
    if (!key && !(S.detail || S.aux || (S.search && S.search.open))) S.scrolls = [];
    /* two captures inside one click (the row and openDetail both record the same
       surface) must not stack duplicates, or a single close pops the wrong layer */
    const last = S.scrolls[S.scrolls.length - 1];
    const same = (a, b) => Object.keys(a).every((k) => a[k] === b[k]);
    if (last && last.key === layer.key && same(last.snap, snap) && layer.at - last.at < 150) {
      last.at = layer.at; S.scroll = snap; return snap;
    }
    S.scrolls.push(layer);
    S.scroll = snap;
    return snap;
  };
  /* pop the most recent snapshot for this layer; each page restores only its own */
  DS.popScroll = (key) => {
    const k = key || 'root';
    const list = S.scrolls || [];
    for (let i = list.length - 1; i >= 0; i--) {
      if (list[i].key === k) { const snap = list[i].snap; list.splice(i, 1); return snap; }
    }
    return null;
  };
  DS.restoreScroll = (snap) => { S.pendingScroll = snap || null; };
  DS.go = (view) => {
    DS.captureScroll();
    S.view = view; S.detail = null; S.aux = null; S.aiOpen = false; S.accountOpen = false; S.settings.open = false;
    if (view === 'todo') S.todoMode = S.todoMode || 'all';
    DS.persist(); DS.render();
  };
  DS.openDetail = (kind, id, date, allocId) => {
    const obj = kind === 'todo' ? DS.todo(id) : DS.ev(id);
    if (!obj) { DS.toast('这个对象已不存在'); return; }
    if (DS.isMobile()) {
      if (!S.mobStack.length) S.mobStack.push({ kind: 'root', tab: S.mobTab });
      /* the whole back chain is kept, so a child opened from a child returns to
         its real parent, not just one level (S61) */
      const prev = S.mobStack[S.mobStack.length - 1];
      S.mobStack.push({ kind: kind + '-detail', id, date: date || null, allocId: allocId || null, from: prev });
      DS.render(); return;
    }
    const prevDetail = S.detail;
    DS.captureScroll(prevDetail ? 'detail' : 'root');
    S.detail = {
      kind, id, date: date || null, allocId: allocId || null,
      /* a real chain of parents, not a single slot: level 3 → level 2 → level 1 → root */
      trail: (prevDetail ? (prevDetail.trail || []).concat([{ kind: prevDetail.kind, id: prevDetail.id, date: prevDetail.date || null }]) : []),
      from: { view: S.view, browse: S.browse, todoMode: S.todoMode },
    };
    S.aux = null; S.settings.open = false; S.aiOpen = false; S.accountOpen = false;
    DS.render();
  };
  DS.closeDetail = () => {
    if (DS.isMobile()) { DS.popMobile(); return; }
    const d = S.detail;
    const trail = (d && d.trail) || [];
    if (trail.length) {
      /* back one level on the real chain, keeping that level's own instance */
      const parent = trail[trail.length - 1];
      S.detail = { kind: parent.kind, id: parent.id, date: parent.date || null, allocId: null, trail: trail.slice(0, -1), from: d.from };
      S.pendingScroll = DS.popScroll('detail') || null;
      DS.render(); return;
    }
    S.detail = null;
    if (d && d.from) { S.view = d.from.view; S.todoMode = d.from.todoMode || S.todoMode; }
    S.pendingScroll = DS.popScroll('root') || null;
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
    const popped = S.mobStack.length ? S.mobStack.pop() : null;
    S.detail = null;
    /* U68: closing a mobile auxiliary page also clears the desktop flag, so a later
       resize cannot reopen a page the user already left. */
    if (popped && popped.kind === 'settings') { S.settings.open = false; S.aux = null; }
    if (popped && popped.kind === 'account') { S.accountOpen = false; S.aux = null; }
    if (popped && popped.kind === 'ai') { S.aiOpen = false; S.aux = null; }
    /* the previous page on the stack is whatever it was — a parent detail of any
       depth, a settings page or the root. Returning is just leaving the top. */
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
  /* U156: a signature of the BUSINESS dataset only. Page switching and other UI
     preferences persist but never change D, so a whole-dataset restore Undo stays
     valid across navigation and stops only when real objects change. */
  DS.dataSignature = () => JSON.stringify(D);
  /* U58: after a refused atomic commit, put the exact pre-batch dataset back.
     Nothing that the batch staged may survive in memory. */
  DS.restoreSnapshot = (snap) => {
    D = normalize(clone(snap));
    DS.D = D;
    DS.bumpRev();
    DS.invalidateUi();
    return D;
  };
  /* A whole-dataset swap. The caller gets back the exact data set that was live
     before, so an Undo can restore it; dataRev makes clear that any callback
     created before the swap belongs to a dataset that no longer exists.
     The caller keeps owning `DS.D` after the swap: normalize() mutates the very
     object it is given, so the same reference stays live for every UI closure. */
  DS.applyData = (d) => {
    const prev = D;
    /* U96: normalize FIRST, then commit exactly what will be live in memory. The
       stored copy and the in-memory dataset are the same normalized object graph,
       so a reload cannot show different content from the page that just restored. */
    const next = normalize(clone(d));
    const ok = persistWith(next);
    if (ok) {
      D = next;
      DS.D = D;
      DS.bumpRev();
      DS.invalidateUi();
    }
    return { ok: ok, prev: prev, next: ok ? D : prev };
  };
  function persistWith(next) {
    try {
      const prefs = { theme: S.theme, accent: S.accent, lang: S.lang, startup: S.startup, aiOn: S.aiOn, aiCfg: S.aiCfg, account: S.account, sync: S.sync, showDone: S.showDone, todoPref: S.todoPref, railStart: S.railStart, exp: S.exp };
      localStorage.setItem(LS, JSON.stringify({ prefs, data: next, aiLog: S.aiLog.slice(-6) }));
      S.storFail = false;
      return true;
    } catch (e) {
      S.storFail = true;
      if (Date.now() - lastFail > 4000 && DS.onStorageError) { lastFail = Date.now(); DS.onStorageError(e); }
      return false;
    }
  }
  DS.resetData = () => { D = seed(); D = normalize(D); DS.D = D; persist(); };

  DS.getS = () => S;
  DS.state = S;

  /* ---------------- dataset identity ----------------
     A whole-dataset replacement (restore backup) is a real boundary: pending
     Undo callbacks, open details and drafts that point at the old objects must
     stop being actionable, and a later Undo of the restore must never overwrite
     writes made after it (S66/S67). Every write bumps `dataRev`; a restore
     remembers the revision it landed on, and its own Undo is only valid while
     nothing else has been written since. */
  S.dataRev = 0;
  DS.dataRev = () => S.dataRev;
  DS.bumpRev = () => { S.dataRev = (S.dataRev || 0) + 1; };
  DS.invalidateUi = () => {
    if (S.detail && !(S.detail.kind === 'todo' ? DS.todo(S.detail.id) : DS.ev(S.detail.id))) S.detail = null;
    S.mobStack = (S.mobStack || []).filter((p) => {
      if (!p || p.kind === 'root') return true;
      const isT = /todo-detail$/.test(p.kind || ''), isE = /event-detail$/.test(p.kind || '');
      if (isT) return !!DS.todo(p.id);
      if (isE) return !!DS.ev(p.id);
      return true;
    });
    if (S.search && S.search.open) { S.search.q = S.search.q || ''; }
    /* U97: a live draft must not keep pointing at a calendar/tag that no longer
       exists after a dataset swap. Repair it now; the user keeps editing the same
       draft instead of discovering dead references on save. */
    if (S.composer) {
      const c = S.composer;
      if (c.cal && !DS.cal(c.cal)) {
        c.cal = (DS.D.calendars[0] || {}).id || DS.D.defaultCal;
        c.manual = c.manual || {};
        c.manual.cal = false;
      }
      if (Array.isArray(c.tags)) c.tags = c.tags.filter((id) => !!DS.tag(id));
      if (Array.isArray(c.reminders)) c.reminders = c.reminders.slice();
    }
    return true;
  };
  /* a write that must be refused when it would silently overwrite newer work */
  DS.revisionGuard = (rev, explain) => {
    if (rev == null) return true;
    if (S.dataRev === rev) return true;
    if (explain) DS.toast(explain, null, null, { ttl: 6000 });
    return false;
  };
})();

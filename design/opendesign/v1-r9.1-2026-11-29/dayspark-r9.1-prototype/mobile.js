/* DaySpark R9.1 · Mobile shell — four dock tabs, real sub-pages, preserved state.
   Week view = 7-day context strip + selected day's full timeline (never a squeezed grid). */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  const TABS = [['today', '今天', 'spark'], ['todo', '待办', 'listCheck'], ['calendar', '日历', 'calendar'], ['me', '我的', 'user']];

  DS.mobileDock = function (tab) {
    return '<nav class="m-dock" aria-label="主导航">' + TABS.map(([k, l, ic]) =>
      '<button type="button" data-tab="' + k + '"' + (k === tab ? ' class="on" aria-current="page"' : '') + '>' + I(ic, 19) + '<span>' + l + '</span></button>').join('') + '</nav>';
  };

  function dock(tab) { return DS.mobileDock(tab); }

  function top(title, wd, right) {
    return '<div class="m-top"><h1>' + esc(title) + '</h1>' + (wd ? '<span class="wd">' + wd + '</span>' : '') + '<div class="sp"></div>' +
      (right || '<button class="iconbtn" type="button" data-search aria-label="搜索">' + I('search', 18) + '</button>') + '</div>';
  }

  /* ---------- one mobile row ---------- */
  function mRow(t, o) {
    o = o || {};
    const occ = o.occ !== undefined ? o.occ : (t.repeat ? (o.date || null) : null);
    const viewDate = o.viewDate || o.date || U.TODAY;
    /* U181: a series-level row is a neutral "choose an instance" entry, not a
       fake whole-series completion state. */
    const seriesNoOcc = !!t.repeat && !occ;
    const done = o.done != null ? o.done : (seriesNoOcc ? false : DS.isDone(t, occ || undefined));
    const isSeries = !!t.repeat;
    const due = DS.dueChip(t, occ || (isSeries ? U.TODAY : null));
    /* U52: the same list preferences drive the mobile list as the desktop list. */
    const pref = S.todoPref || {};
    const showCal = pref.meta !== false;
    const showDue = pref.due !== false;
    let meta = showCal ? '<span class="sw" style="background:' + DS.cat(t.cal).col + '"></span>' + esc(DS.calName(t.cal)) : '';
    const addMeta = (txt) => { meta += (meta ? ' · ' : '') + txt; };
    if (isSeries) addMeta(esc(DS.repLabel(t.repeat)));
    /* U82: use the plan that belongs to this occurrence, not the series' earliest */
    const pool = occ ? DS.plansFor(t, occ) : (t.allocs || []);
    const a = pool.slice().sort((x, y) => x.date.localeCompare(y.date))[0];
    if (a && o.showAlloc !== false) addMeta(U.mdShort(a.date) + ' ' + a.start + ' 已安排');
    if (o.missed) addMeta('遗漏 ' + o.missed + ' 次');
    const dueRow = showDue && due ? '<span class="due' + (due.red ? ' red' : '') + '">' + esc(due.txt) + '</span>' : '';
    return '<div class="m-row-wrap' + (done ? ' done' : '') + '" data-mrow="' + t.id + '"' + (occ ? ' data-mocc="' + occ + '"' : '') + ' data-mview="' + viewDate + '"' + (o.group ? ' data-mgroup="' + o.group + '"' : '') + '>' +
      '<button class="ck' + (done ? ' on' : '') + '" type="button" data-mck aria-label="' + (seriesNoOcc ? '选择要完成的实例' : (done ? '取消完成 ' : '完成 ') + esc(t.title)) + '">' + (done ? I('check', 10) : '') + '</button>' +
      '<button class="txt" type="button" data-mopen aria-label="打开 ' + esc(t.title) + '"><span class="t">' + esc(t.title) + '</span><span class="m">' + meta + '</span>' + dueRow + '</button>' +
      '<button class="act" type="button" data-marr aria-label="安排 ' + esc(t.title) + '">' + I('squareCheck', 14) + '</button></div>';
  }

  function bindMRows(root) {
    root.querySelectorAll('[data-mrow]').forEach((row) => {
      const id = row.dataset.mrow, occ = row.dataset.mocc || null;
      const view = row.dataset.mview || null, grp = row.dataset.mgroup || null;
      const ck = row.querySelector('[data-mck]'); if (ck) ck.onclick = () => DS.completeViaUI(id, occ, view || occ || U.TODAY, grp);
      const open = row.querySelector('[data-mopen]'); if (open) open.onclick = () => DS.openTodoDetail(id, occ);
      const ar = row.querySelector('[data-marr]'); if (ar) ar.onclick = () => { const t = DS.todo(id); if (t) DS.arrangeViaUI(t, occ); };
    });
  }
  DS.mRow = mRow;

  /* ---------- Now ---------- */
  function nowNext() {
    const now = U.nowMin();
    const items = DS.agenda(U.TODAY).filter((a) => !a.allDay);
    /* S11: judge on the item's real clipped segment for TODAY, never its raw clock */
    const segEnd = (a) => {
      if (a.kind === 'event') return a.seg ? a.seg.endMin : 1440;
      if (a.kind === 'alloc') return a.seg ? a.seg.eMin : (U.mins(a.alloc.end) <= U.mins(a.alloc.start) ? 1440 : U.mins(a.alloc.end));
      return U.mins(a.at);
    };
    const startMin = (a) => (a.kind === 'alloc' && a.seg ? a.seg.sMin : U.mins(a.at));
    const cur = items.find((a) => startMin(a) <= now && now < segEnd(a));
    const next = items.find((a) => startMin(a) > now);
    return { cur, next };
  }

  function timeline(date) {
    const ag = DS.agenda(date);
    if (!ag.length) return '<div class="empty small"><b>这天没有安排</b><p>日程、计划执行和截止会按时间出现在这里。</p></div>';
    return '<div class="m-tl">' + ag.map((a) => {
      if (a.kind === 'event') {
        const seg = a.seg || DS.eventSegment(a.ev, date);
        return '<button class="m-tl-row" type="button" style="' + DS.catVars(a.ev.cal) + '" data-ev="' + a.ev.id + '" data-evdate="' + (a.occDate || date) + '"><span class="tm">' + (a.allDay ? '全天' : a.at) + '</span>' +
          '<span class="bar ev"></span><span class="c"><b>' + esc(a.ev.title) + '</b><span>' + (a.allDay ? '全天' : a.at + '–' + (seg && seg.endMin >= 1440 ? '24:00' : a.ev.end.slice(11, 16))) + ' · ' + esc(DS.calName(a.ev.cal)) + '</span></span></button>';
      }
      if (a.kind === 'alloc') return '<button class="m-tl-row" type="button" style="' + DS.catVars(a.todo.cal) + '" data-td="' + a.todo.id + '" data-tddate="' + date + '" data-alloc="' + (a.alloc && a.alloc.id || '') + '" data-occ="' + (a.alloc && a.alloc.occDate || '') + '"><span class="tm">' + a.at + '</span>' +
        '<span class="bar al"></span><span class="c"><b>' + esc(a.todo.title) + '</b><span>' + a.at + '–' + (a.seg ? a.seg.end : (U.mins(a.alloc.end) <= U.mins(a.alloc.start) ? '24:00' : a.alloc.end)) + ' · 计划执行</span></span></button>';
      return '<button class="m-tl-row due" type="button" data-td="' + a.todo.id + '" data-tddate="' + date + '" data-occ="' + (a.alloc && a.alloc.occDate || '') + '"><span class="tm">' + a.at + '</span>' +
        '<span class="bar due"></span><span class="c"><b>' + esc(a.todo.title) + '</b><span>截止 · 不占时间轴</span></span></button>';
    }).join('') + '</div>';
  }
  DS.mobileTimeline = timeline;

  /* ---------- Today ---------- */
  DS.mobileToday = function () {
    const g = DS.todayGroups();
    const { cur, next } = nowNext();
    const now = U.nowMin();
    let nowCard;
    if (cur || next) {
      const a = cur || next;
      const calId = a.kind === 'event' ? a.ev.cal : a.todo.cal;
      const title = a.kind === 'event' ? a.ev.title : a.todo.title;
      const seg = DS.itemSeg(a, U.TODAY);
      const whenNow = (x) => (x ? x.at + '–' + x.endTxt : '');
      const when = a.kind === 'event' ? (a.ev.allDay ? '全天' : whenNow(seg))
        : a.kind === 'alloc' ? whenNow(seg) + ' · 计划' : '截止 ' + a.at;
      const nowOcc = a.kind === 'event' ? (a.occDate || '') : a.kind === 'alloc' ? (a.alloc.occDate || '') : U.TODAY;
      const nowAlloc = a.kind === 'alloc' ? (a.alloc.id || '') : '';
      nowCard = '<div class="m-nowcard" style="' + DS.catVars(calId) + '">' +
        '<span class="k">' + I('clock', 11) + (cur ? '正在进行 · 现在 ' + U.clock(now) : '接下来 ' + a.at) + '</span>' +
        '<button class="n" type="button" data-nowopen="' + (a.kind === 'event' ? 'event:' : 'todo:') + (a.kind === 'event' ? a.ev.id : a.todo.id) + '" data-now-occ="' + nowOcc + '" data-now-alloc="' + nowAlloc + '">' + esc(title) + '</button>' +
        '<span class="m">' + when + ' · ' + esc(DS.calName(calId)) + '</span></div>';
    } else {
      nowCard = '<div class="m-nowcard plain"><span class="k">现在 ' + U.clock(now) + '</span><span class="n">今天没有进行中的日程</span><span class="m">空白也是今天的一部分。</span></div>';
    }

    const ex = (k) => S.exp['m:' + k] === true;
    let html = '<div class="m-app">' + top(U.md(U.TODAY), '周' + U.wd(U.TODAY)) + '<div class="m-scroll" data-m-scroll>' + nowCard;

    /* U113: a row completed from Today keeps its place for the window, in the
       group it was completed from — the same contract as Desktop, on one record. */
    const pinRows = (key) => DS.recentDone(U.TODAY).filter((r) => r.group === key)
      .map((r) => ({ r, t: DS.todo(r.id) })).filter((x) => x.t);
    const pinHTML = (key) => pinRows(key).map((x) => mRow(x.t, { date: x.r.occ || x.r.date, done: true, group: key })).join('');

    /* today's due: cap 3, expand in place. U110: a repeating row carries today's
       real instance so completing/opening/arranging targets that occurrence. */
    const duePrev = ex('due') ? g.dueToday : g.dueToday.slice(0, 3);
    const pinDue = pinHTML('today');
    html += '<div class="m-sec"><div class="m-h"><b>今天截止</b><span class="ct">' + (g.dueToday.length + pinRows('today').length) + '</span><div class="sp"></div>' +
      (g.dueToday.length > 3 ? '<button class="more" type="button" data-mexp="due">' + (ex('due') ? '收起' : '还有 ' + (g.dueToday.length - 3) + ' 项') + '</button>' : '') + '</div>' +
      (duePrev.length || pinDue ? pinDue + duePrev.map((t) => mRow(t, { date: U.TODAY, viewDate: U.TODAY, group: 'today' })).join('') : '<div class="m-hint">今天没有截止的事项。</div>') + '</div>';

    const pinMissed = pinHTML('missed');
    if (g.missed.length || pinMissed) {
      const mp = ex('missed') ? g.missed : g.missed.slice(0, 3);
      html += '<div class="m-sec"><div class="m-h"><b>遗漏的重复待办</b><span class="ct">' + (g.missed.length + pinRows('missed').length) + '</span><div class="sp"></div>' +
        (g.missed.length > 3 ? '<button class="more" type="button" data-mexp="missed">' + (ex('missed') ? '收起' : '还有 ' + (g.missed.length - 3) + ' 项') + '</button>' : '') + '</div>' +
        /* U138: a missed occurrence is completed from TODAY'S page, not its own date */
        pinMissed + mp.map((m) => mRow(m.todo, { date: m.date, viewDate: U.TODAY, missed: m.missed, group: 'missed' })).join('') + '</div>';
    }
    const pinOver = pinHTML('overdue');
    if (g.overdue.length || pinOver) {
      const op = ex('overdue') ? g.overdue : g.overdue.slice(0, 3);
      html += '<div class="m-sec"><div class="m-h"><b>已逾期</b><span class="ct">' + (g.overdue.length + pinRows('overdue').length) + '</span><div class="sp"></div>' +
        (g.overdue.length > 3 ? '<button class="more" type="button" data-mexp="overdue">' + (ex('overdue') ? '收起' : '还有 ' + (g.overdue.length - 3) + ' 项') + '</button>' : '') + '</div>' +
        pinOver + op.map((t) => mRow(t, { date: U.TODAY, viewDate: U.TODAY, group: 'overdue' })).join('') + '</div>';
    }
    /* full timeline entry — never hidden behind a jump */
    const todayAg = DS.agenda(U.TODAY);
    html += '<div class="m-sec"><div class="m-h"><b>今天的时间</b><span class="ct">' + todayAg.length + '</span><div class="sp"></div>' +
      '<button class="more" type="button" data-mgo-cal>' + '打开日历' + '</button></div>' +
      (todayAg.length ? '<div class="m-timeline-wrap">' + timeline(U.TODAY) + '</div>' : '<div class="m-hint">今天没有行程。</div>') + '</div>';

    /* U136: a row still pinned in its original group must not reappear here;
       U139: a repeating done row carries today's instance, so un-completing it
       acts on today instead of asking which occurrence. */
    const pinnedDone = (t) => DS.recentHas(t.id, t.repeat ? U.TODAY : null);
    const doneRows = g.done.filter((t) => !pinnedDone(t));
    if (S.showDone && doneRows.length) {
      const dp = ex('done') ? doneRows : doneRows.slice(0, 3);
      html += '<div class="m-sec"><div class="m-h"><b>已完成</b><span class="ct">' + doneRows.length + '</span><div class="sp"></div>' +
        (doneRows.length > 3 ? '<button class="more" type="button" data-mexp="done">' + (ex('done') ? '收起' : '全部') + '</button>' : '') + '</div>' +
        dp.map((t) => mRow(t, { date: t.repeat ? U.TODAY : null, viewDate: U.TODAY, done: true, doneOn: t.doneAt || U.TODAY, showAlloc: false })).join('') + '</div>';
    }
    const uns = DS.unscheduled().length;
    html += '<div class="m-sec"><button class="m-weak" type="button" data-mgo-uns>' + I('layers', 13) + '<span>还有 <b>' + uns + '</b> 个未安排待办</span><span class="go">去安排 ' + I('arrowR', 11) + '</span></button></div>';
    html += '<div style="height:8px"></div></div>' + DS.mobileComposerBar('today') + dock('today') + '</div>';
    return html;
  };

  DS.bindMobileToday = function (root) {
    bindMRows(root);
    DS.bindComposerBar(root);
    root.querySelectorAll('[data-mexp]').forEach((b) => b.onclick = () => {
      const k = 'm:' + b.dataset.mexp; S.exp[k] = !(S.exp[k] === true); DS.persist(); DS.render();
    });
    /* the entry says "today", so it must show the real today day view (R33) */
    root.querySelectorAll('[data-mgo-cal]').forEach((b) => b.onclick = () => { DS.mobileSwitch('calendar'); S.mobCalView = 'day'; S.browse = U.TODAY; DS._gridScrolled = false; DS.render(); });
    root.querySelectorAll('[data-mgo-now]').forEach((b) => b.onclick = () => { DS.mobileSwitch('calendar'); S.mobCalView = 'day'; S.browse = U.TODAY; DS._gridScrolled = false; DS.render(); });
    root.querySelectorAll('[data-mgo-uns]').forEach((b) => b.onclick = () => { DS.mobileSwitch('todo'); S.todoMode = 'unscheduled'; DS.render(); });
    root.querySelectorAll('[data-mgo-todo]').forEach((b) => b.onclick = () => { DS.mobileSwitch('todo'); DS.render(); });
    root.querySelectorAll('[data-nowopen]').forEach((b) => b.onclick = () => {
      const [k, id] = b.dataset.nowopen.split(':');
      const occ = b.dataset.nowOcc || null;
      /* S12: the Now card opens the real occurrence and plan it names, not today's guess */
      if (k === 'event') DS.openEventDetail(id, occ || U.TODAY); else DS.openTodoDetail(id, occ, b.dataset.nowAlloc || null);
    });
    root.querySelectorAll('[data-ev]').forEach((b) => b.onclick = () => DS.openEventDetail(b.dataset.ev, b.dataset.evdate));
    root.querySelectorAll('[data-td]').forEach((b) => b.onclick = () => DS.openTodoDetail(b.dataset.td, b.dataset.occ || b.dataset.tddate || null, b.dataset.alloc || null));
    root.querySelectorAll('[data-search]').forEach((b) => b.onclick = () => DS.openSearch());
    restoreScroll(root);
  };

  /* ---------- Todo ---------- */
  DS.mobileTodo = function () {
    const tabs = '<div class="m-tabs cal-tabs">' + [['unscheduled', '未安排'], ['all', '全部'], ['due', '截止']].map(([k, l]) =>
      '<button type="button" data-mode="' + k + '"' + (S.todoMode === k ? ' class="on"' : '') + '>' + l + '</button>').join('') + '</div>';
    /* 5-day rail, anchored but not recentred on every click */
    const n = 5;
    const start = S.mobRail || U.addD(U.TODAY, -1);
    let st = start;
    if (S.browse < st) st = S.browse;
    if (S.browse > U.addD(st, n - 1)) st = U.addD(S.browse, -(n - 1));
    S.mobRail = st;
    const days = Array.from({ length: n }, (_, i) => U.addD(st, i));
    const rail = S.todoMode === 'due' ? '<div class="m-rail"><button class="mrail-title" type="button" data-bp>' + I('calendar', 11) + U.md(S.browse) + '</button>' +
      '<div class="mrail-days">' + days.map((d) => {
        const n2 = DS.D.todos.filter((t) => !t.parentId && !DS.isDone(t, d) && (t.repeat ? DS.repMatch(t.repeat, t.occStart, d) : t.due.date === d)).length;
        return '<button type="button" class="mr' + (d === S.browse ? ' on' : '') + (d === U.TODAY ? ' today' : '') + '" data-day="' + d + '" aria-label="' + U.ymd(d) + '"><span class="n">' + (d === U.TODAY ? '今天' : '周' + U.wd(d)) + '</span><span class="d">' + (+d.slice(8)) + '</span><span class="dm"' + (n2 ? '' : ' style="visibility:hidden"') + '></span></button>';
      }).join('') + '</div>' +
      '<button class="mrail-today" type="button" data-today-btn>回今天</button></div>' : '';
    return '<div class="m-app">' + top('待办', '', '<button class="iconbtn" type="button" data-search aria-label="搜索">' + I('search', 18) + '</button>') +
      '<div class="m-filters">' + tabs + '<button class="iconbtn" type="button" data-filter aria-label="筛选">' + I('filter', 17) + '</button></div>' + rail +
      '<div class="m-scroll" data-m-scroll>' + (S.todoMode === 'due' ? '' : '') + '<div class="m-todo-body">' + mobileTodoList() + '</div><div style="height:8px"></div></div>' +
      DS.mobileComposerBar('todo') + dock('todo') + '</div>';
  };

  function mobileTodoList() {
    const f = S.todoFilter;
    const pass = (t) => (!f.cal || t.cal === f.cal) && (!f.tag || (t.tags || []).includes(f.tag));
    const grp = (key, label, list, opts) => {
      opts = opts || {};
      if (!list.length) return '';
      const def = opts.open !== false;
      const on = S.exp['mtodo:' + key] === undefined ? def : S.exp['mtodo:' + key];
      return '<button class="m-grp" type="button" data-mtg="' + key + '" aria-expanded="' + on + '">' + I(on ? 'chevD' : 'chevR', 12) + '<span>' + label + '</span><span class="ct">' + list.length + '</span></button>' +
        (on ? list.map((t) => mRow(t, opts.date ? { date: opts.date } : {})).join('') : '');
    };
    /* S15: rows just completed here keep their place for the window, drawn done,
       with Undo — the same completion contract as Desktop, on one shared record. */
    const recentAll = DS.recentDone(null);
    const isRecent = (t) => recentAll.some((r) => r.id === t.id);
    const pin = (key) => recentAll.filter((r) => r.group === key).map((r) => DS.todo(r.id)).filter((t) => t && pass(t));
    /* a pinned row is drawn done and counts in its old group, exactly once */
    const merged = (list, key) => {
      const p = pin(key).filter((t) => !list.includes(t));
      return p.concat(list);
    };
    let out = '';
    if (S.todoMode === 'all') {
      const active = DS.D.todos.filter((t) => !t.parentId && (t.repeat ? true : (!t.done || isRecent(t)))).filter(pass);
      /* every item lands in exactly one group; a recurring series whose own due date
         is in the past still appears, instead of silently dropping out (R35) */
      const dueToday = active.filter((t) => DS.isDueToday(t) || (pin('today').includes(t)));
      const overdue = active.filter((t) => !dueToday.includes(t) && ((DS.isOverdue(t) && !(t.repeat && DS.isDueToday(t))) || pin('overdue').includes(t)));
      const series = active.filter((t) => !dueToday.includes(t) && !overdue.includes(t) && t.repeat);
      const later = active.filter((t) => !dueToday.includes(t) && !overdue.includes(t) && !t.repeat && DS.dueDate(t) && DS.dueDate(t) >= U.TODAY);
      const none = active.filter((t) => !dueToday.includes(t) && !overdue.includes(t) && !later.includes(t) && !t.repeat && !DS.dueDate(t));
      out = grp('overdue', '逾期', overdue, { date: U.TODAY }) + grp('today', '今天截止', dueToday, { date: U.TODAY }) + grp('series', '重复系列', series) + grp('later', '之后', later) + grp('none', '无截止', none);
      const done = DS.D.todos.filter((t) => !t.parentId && !t.repeat && t.done && !isRecent(t)).filter(pass);
      if (S.showDone && done.length) out += grp('done', '已完成', done, { open: false, done: true });
    } else if (S.todoMode === 'unscheduled') {
      const arr = DS.unscheduled().filter(pass);
      out = '<div class="m-subhead">有截止但未安排</div>' + arr.filter((t) => DS.dueDate(t)).map((t) => mRow(t)).join('') +
        '<div class="m-subhead">无截止未安排</div>' + arr.filter((t) => !DS.dueDate(t)).map((t) => mRow(t)).join('');
    } else {
      const onDay = (t) => (t.repeat ? DS.repMatch(t.repeat, t.occStart, S.browse) : t.due.date === S.browse);
      const arr = DS.D.todos.filter((t) => !t.parentId && onDay(t) && !DS.isDone(t, S.browse)).filter(pass);
      /* U114: a plain todo completed while browsing a due date keeps its place on
         that date; the record now carries the surface date.
         U179: a repeat record must also name THIS day's occurrence. */
      const pinned = recentAll.filter((r) => (r.date || r.occ || null) === S.browse)
        .map((r) => ({ r, t: DS.todo(r.id) })).filter((x) => x.t && onDay(x.t) && pass(x.t) &&
          (x.t.repeat ? (x.r.occ || null) === S.browse : true));
      const pinIds = pinned.map((x) => x.t.id);
      const done = DS.D.todos.filter((t) => !t.parentId && onDay(t) && DS.isDone(t, S.browse) && !pinIds.includes(t.id)).filter(pass);
      out = arr.map((t) => mRow(t, t.repeat ? { date: S.browse, group: 'due' } : { date: S.browse, group: 'due' })).join('') +
        pinned.map((x) => mRow(x.t, { date: S.browse, done: true, group: x.r.group })).join('') +
        (S.showDone !== false && done.length ? grp('done', '已完成', done, { open: false, done: true, date: S.browse }) : '');
    }
    if (!out.trim()) out = '<div class="empty"><b>没有匹配的待办</b><p>' + (S.todoMode === 'due' ? U.md(S.browse) + ' 没有截止事项。可以在日历里换一天。' : '清除筛选，或从下方创建一条。') + '</p></div>';
    return out;
  }

  DS.bindMobileTodo = function (root) {
    bindMRows(root);
    DS.bindComposerBar(root);
    root.querySelectorAll('[data-mode]').forEach((b) => b.onclick = () => { S.todoMode = b.dataset.mode; DS.render(); });
    root.querySelectorAll('[data-day]').forEach((b) => b.onclick = () => { S.browse = b.dataset.day; DS.render(); });
    root.querySelectorAll('[data-today-btn]').forEach((b) => b.onclick = () => { S.browse = U.TODAY; S.mobRail = U.addD(U.TODAY, -1); DS.render(); });
    root.querySelectorAll('[data-bp]').forEach((b) => b.onclick = () => DS.browsePicker());
    root.querySelectorAll('[data-filter]').forEach((b) => b.onclick = () => DS.todoFilter(b));
    root.querySelectorAll('[data-mtg]').forEach((b) => b.onclick = () => {
      const k = 'mtodo:' + b.dataset.mtg;
      const cur = S.exp[k] === undefined ? (b.dataset.mtg !== 'done') : S.exp[k];
      S.exp[k] = !cur; DS.persist(); DS.render();
    });
    root.querySelectorAll('[data-search]').forEach((b) => b.onclick = () => DS.openSearch());
    restoreScroll(root);
  };

  /* ---------- Calendar ---------- */
  DS.mobileCalendar = function () {
    const tabs = '<div class="m-tabs cal-tabs">' + [['month', '月'], ['week', '周'], ['day', '日']].map(([k, l]) =>
      '<button type="button" data-mview="' + k + '"' + (S.mobCalView === k ? ' class="on"' : '') + '>' + l + '</button>').join('') + '</div>';
    const title = S.mobCalView === 'month' ? DS.monthLabel(S.browse) : U.md(S.browse) + ' 周' + U.wd(S.browse);
    const unit = S.mobCalView === 'month' ? '月' : S.mobCalView === 'week' ? '周' : '天';
    const head = '<div class="m-top"><button class="m-cal-title" type="button" data-mbp aria-label="选择日期"><h1>' + esc(title) + '</h1>' + I('chevD', 11) + '</button>' +
      '<div class="sp"></div>' +
      '<button class="iconbtn" type="button" data-mtoday aria-label="回到今天">' + I('clock', 17) + '</button>' +
      '<button class="iconbtn" type="button" data-mcalf aria-label="筛选日历">' + I('filter', 17) + '</button></div>' +
      '<div class="m-calbar"><button class="iconbtn" type="button" data-mprev aria-label="上一' + unit + '">' + I('chevL', 18) + '</button>' + tabs +
      '<button class="iconbtn" type="button" data-mnext aria-label="下一' + unit + '">' + I('chevR', 18) + '</button></div>';
    let body = '';
    if (S.mobCalView === 'month') body = mobileMonth();
    else if (S.mobCalView === 'week') body = mobileWeek();
    else body = '<div class="m-scroll" data-m-scroll><div class="m-day-head"><b>' + U.md(S.browse) + '</b><span>周' + U.wd(S.browse) + '</span></div>' + timeline(S.browse) +
      /* blank hours are real actions on Mobile too: three choices, same as Desktop (E09) */
      '<div class="m-slots"><div class="m-sec-h"><b>空白时段</b><span>点一小时新建</span></div>' +
      Array.from({ length: 24 }, (_, h) => { const st = U.pad(h) + ':00', en = h + 1 >= 24 ? '24:00' : U.pad(h + 1) + ':00';
        return '<button class="m-slot" type="button" data-mslot="' + h + '"><span>' + st + '–' + en + '</span><span class="go">' + I('plus', 12) + '</span></button>'; }).join('') + '</div>' +
      '<div class="m-weak" data-mplan>' + I('squareCheck', 13) + '从待安排里挑一件 <span class="go">打开 Planning</span></div></div>';
    return '<div class="m-app">' + head + body + DS.mobileComposerBar('calendar') + dock('calendar') + '</div>' +
      '<button class="m-fab" type="button" data-mfab aria-label="新建日程">' + I('plus', 20) + '</button>';
  };

  function mobileMonth() {
    const days = DS.monthDays(S.browse);
    const cur = S.browse.slice(0, 7);
    return '<div class="m-scroll" data-m-scroll><div class="m-month"><div class="mh">' + ['一', '二', '三', '四', '五', '六', '日'].map((w) => '<span>' + w + '</span>').join('') + '</div>' +
      '<div class="mg">' + days.map((d) => {
        const out = d.slice(0, 7) !== cur;
        const blocks = DS.blocksOn(d).length;
        /* every date marks its real due items, not only today (R34) */
        const dues = DS.dueMarkers(d).length;
        /* U194: real all-day instances are content too — the month dot count must
           include them, exactly like a timed block. */
        const allday = DS.allDayInstancesOn(d).length;
        const n = blocks + dues + allday;
        return '<button type="button" class="mmc' + (out ? ' out' : '') + (d === S.browse ? ' sel' : '') + (d === U.TODAY ? ' today' : '') + '" data-mday="' + d + '" aria-label="' + U.ymd(d) + '">' +
          '<span class="dn">' + (+d.slice(8)) + '</span><span class="mmc-dots">' + (n ? new Array(Math.min(3, n)).fill('<i></i>').join('') : '') + '</span></button>';
      }).join('') + '</div></div>' +
      '<div class="m-day-head"><b>' + U.md(S.browse) + '</b><span>周' + U.wd(S.browse) + '</span><button class="btn sm" type="button" data-mdayview>日视图</button></div>' + timeline(S.browse) +
      '<div class="m-weak" data-mplan>' + I('squareCheck', 13) + '打开待安排 <span class="go">' + DS.unscheduled().length + ' 项</span></div></div>';
  }

  function mobileWeek() {
    const days = DS.weekDays(S.browse);
    const strip = '<div class="m-week"><div class="mwk-head">' + days.map((d) =>
      '<button type="button" class="mwk' + (d === S.browse ? ' on' : '') + (d === U.TODAY ? ' today' : '') + '" data-mwk="' + d + '" aria-label="' + U.ymd(d) + '">' +
      '<span class="n">' + (d === U.TODAY ? '今天' : '周' + U.wd(d)) + '</span><span class="d">' + (+d.slice(8)) + '</span><span class="wmk"' + (DS.hasContent(d) ? '' : ' style="visibility:hidden"') + '></span></button>').join('') + '</div></div>';
    return '<div class="m-scroll" data-m-scroll>' + strip +
      '<div class="m-day-head"><b>' + U.md(S.browse) + '</b><span>周' + U.wd(S.browse) + '</span></div>' + timeline(S.browse) +
      '<div class="m-weak" data-mplan>' + I('squareCheck', 13) + '打开待安排 <span class="go">' + DS.unscheduled().length + ' 项</span></div></div>';
  }

  DS.bindMobileCalendar = function (root) {
    DS.bindComposerBar(root);
    root.querySelectorAll('[data-mview]').forEach((b) => b.onclick = () => { S.mobCalView = b.dataset.mview; DS.persist(); DS.render(); });
    root.querySelectorAll('[data-mprev]').forEach((b) => b.onclick = () => {
      S.browse = S.mobCalView === 'month' ? DS.safeMonth(S.browse, -1) : DS.mobCalView === 'week' ? U.addD(S.browse, -7) : U.addD(S.browse, -1);
      DS.render();
    });
    root.querySelectorAll('[data-mnext]').forEach((b) => b.onclick = () => {
      S.browse = S.mobCalView === 'month' ? DS.safeMonth(S.browse, 1) : S.mobCalView === 'week' ? U.addD(S.browse, 7) : U.addD(S.browse, 1);
      DS.render();
    });
    root.querySelectorAll('[data-mbp]').forEach((b) => b.onclick = () => { DS.captureScroll(); DS.browsePicker(); });
    root.querySelectorAll('[data-mtoday]').forEach((b) => b.onclick = () => { S.browse = U.TODAY; DS.render(); });
    root.querySelectorAll('[data-mcalf]').forEach((b) => b.onclick = () => DS.dialog({
      title: '显示日历', width: 340,
      body: '<div class="cal-list">' + DS.D.calendars.map((c) => '<button type="button" data-hcal="' + c.id + '" class="cal-item' + (S.calHidden.includes(c.id) ? '' : ' on') + '"><span class="sw2"><i style="background:' + (DS.isDark() ? c.dcolor : c.color) + '"></i></span><span class="n">' + esc(c.name) + '</span>' +
        (c.id === DS.D.defaultCal ? '<span class="def">默认</span>' : '') + '<span class="badge">' + (S.calHidden.includes(c.id) ? '隐藏' : '显示') + '</span></button>').join('') + '</div>',
      foot: '<div class="sp"></div><button class="btn primary" type="button" data-ok>完成</button>',
      onMount: (r, close) => {
        r.querySelectorAll('[data-hcal]').forEach((b) => b.onclick = () => {
          const id = b.dataset.hcal;
          S.calHidden = S.calHidden.includes(id) ? S.calHidden.filter((x) => x !== id) : S.calHidden.concat([id]);
          DS.persist(); close(); DS.render();
        });
        r.querySelector('[data-ok]').onclick = () => close();
      },
    }));
    /* U200: a tap on a Month cell only moves Browse Date and the Agenda. Entering
       Day is the separate 日视图 button (desktop keeps its double-click). */
    root.querySelectorAll('[data-mday]').forEach((b) => b.onclick = () => {
      S.browse = b.dataset.mday; DS.render();
    });
    root.querySelectorAll('[data-mwk]').forEach((b) => b.onclick = () => { S.browse = b.dataset.mwk; DS.render(); });
    root.querySelectorAll('[data-mdayview]').forEach((b) => b.onclick = () => { S.mobCalView = 'day'; DS.render(); });
    root.querySelectorAll('[data-mplan]').forEach((b) => b.onclick = () => DS.mobilePlanSheet());
    root.querySelectorAll('[data-mslot]').forEach((b) => b.onclick = () => {
      const h = +b.dataset.mslot, d = S.browse;
      const st = U.pad(h) + ':00', en = h + 1 >= 24 ? '24:00' : U.pad(h + 1) + ':00';
      DS.dialog({
        title: U.md(d) + ' ' + st + '–' + en, width: 360,
        body: '<div class="slot-actions"><button type="button" data-a="event"><b>新建日程</b><span>' + st + '–' + en + ' · 1 小时</span></button>' +
          '<button type="button" data-a="todo"><b>新建待办并安排</b><span>创建待办并占用这段</span></button>' +
          '<button type="button" data-a="pick"><b>挑选已有待办</b><span>从待安排里选一件</span></button></div>',
        onMount: (root2, close) => {
          root2.querySelectorAll('[data-a]').forEach((btn) => btn.onclick = () => {
            const a = btn.dataset.a; close();
            if (a === 'event') DS.openComposer('event', 'calendar', { date: d, slot: { start: st, end: en }, create: true });
            else if (a === 'todo') DS.openComposer('todo', 'calendar', { date: d, slot: { start: st, end: en }, create: true });
            else DS.mobilePlanSheet({ date: d, start: st, end: en });
          });
        },
      });
    });
    root.querySelectorAll('[data-ev]').forEach((b) => b.onclick = () => DS.openEventDetail(b.dataset.ev, b.dataset.evdate));
    root.querySelectorAll('[data-td]').forEach((b) => b.onclick = () => DS.openTodoDetail(b.dataset.td, b.dataset.occ || b.dataset.tddate || null, b.dataset.alloc || null));
    root.querySelectorAll('[data-mfab]').forEach((b) => b.onclick = () => DS.openComposer('event', 'calendar', { date: S.browse, create: true }));
    restoreScroll(root);
  };

  /* mobile planning sheet */
  DS.mobilePlanSheet = function (slot) {
    slot = slot || {};
    let q = '';
    const paint = () => {
      /* the plan sheet lists every unscheduled todo (search + accurate groups), and
         remembers the tapped blank hour so picking one fills that slot (E07/E09) */
      const list = DS.unscheduled().filter((t) => !q || t.title.toLowerCase().includes(q));
      /* U193: the same shared classification as Desktop, so every eligible series
         appears exactly once and count == visible rows. */
      const buckets = { overdue: [], today: [], series: [], later: [], none: [] };
      list.forEach((t) => { buckets[DS.planGroup(t)].push(t); });
      const groups = [['逾期', buckets.overdue], ['今天截止', buckets.today], ['重复系列', buckets.series], ['之后', buckets.later], ['无截止', buckets.none]];
      DS.dialog({
        title: '待安排', width: 440, mobileSheet: true,
        body: '<label class="srch"><span class="lb">搜索</span><input data-pq placeholder="标题" value="' + esc(q) + '"></label>' +
          '<div class="pick-list">' + (list.length ? groups.map(([l, arr]) => arr.length ? '<div class="plan-cap">' + l + '</div>' + arr.map((t) =>
            '<button class="pick-row" type="button" data-pick="' + t.id + '"><span class="t">' + esc(t.title) + '</span><span class="m">' + esc(DS.calName(t.cal)) + '</span></button>').join('') : '').join('') :
            '<div class="ok-note">没有可安排的待办。</div>') + '</div>',
        foot: '<div class="sp"></div><button class="btn" type="button" data-c>关闭</button>',
        onMount: (root, close) => {
          const inp = root.querySelector('[data-pq]');
          inp.oninput = () => { q = inp.value; const pos = inp.selectionStart; paint(); const el = document.querySelector('[data-pq]'); if (el) { el.focus(); try { el.setSelectionRange(pos, pos); } catch (e) {} } };
          root.querySelectorAll('[data-pick]').forEach((b) => b.onclick = () => {
            close();
            const t = DS.todo(b.dataset.pick); if (!t) return;
            /* a blank slot pre-fills the tapped hour; a plain Planning entry opens
               the real Schedule Picker instead of silently writing 09:00–10:00 (R31).
               A repeating todo picks its real occurrence first, on both platforms (R32/B04). */
            const slotOpts = (slot.date || slot.start)
              ? { date: slot.date || S.browse, start: slot.start || '00:00', end: slot.end || U.clock(U.mins(slot.start || '00:00') + 60), slot: true }
              : null;
            if (t.repeat) {
              DS.pickOccurrence(t, { title: '安排哪一次？', from: U.TODAY }, (d) => {
                DS.arrangeTodo(t, Object.assign({ occDate: d }, slotOpts || { ask: true }));
              });
              return;
            }
            if (slotOpts) DS.arrangeTodo(t, slotOpts);
            else DS.arrangeViaUI(t, null);
          });
          root.querySelector('[data-c]').onclick = () => close(true);
        },
      });
    };
    paint();
  };

  /* ---------- sub pages ---------- */
  DS.mobileSubPage = function (page) {
    if (!page) return '';
    if (page.kind === 'todo-detail') {
      const t = DS.todo(page.id);
      if (!t) return simpleTop('待办') + '<div class="empty" style="padding:40px 20px">这条待办已不在库存里。<div style="margin-top:14px"><button class="btn" type="button" data-back>返回</button></div></div>';
      const built = DS.todoDetail(page.id, { mobile: true, date: page.date });
      if (!built) return simpleTop('待办') + '<div class="empty" style="padding:40px 20px">这条待办已不在库存里。<div style="margin-top:14px"><button class="btn" type="button" data-back>返回</button></div></div>';
      return '<div class="m-app"><div class="m-sub-top"><button class="iconbtn" type="button" data-back aria-label="返回">' + I('arrowL', 19) + '</button>' +
        '<b>' + (t.repeat ? (page.date ? '待办 · 本次' : '待办 · 系列') : '待办') + '</b><span class="sp"></span></div>' +
        '<div class="m-scroll" data-m-scroll>' + built.html + '</div></div>';
    }
    if (page.kind === 'event-detail') {
      const e = DS.ev(page.id);
      if (!e) return simpleTop('日程') + '<div class="empty" style="padding:40px 20px">这个日程已不在库存里。<div style="margin-top:14px"><button class="btn" type="button" data-back>返回</button></div></div>';
      const built = DS.eventDetail(page.id, { mobile: true, date: page.date });
      if (!built) return simpleTop('日程') + '<div class="empty" style="padding:40px 20px">这个日程已不在库存里。<div style="margin-top:14px"><button class="btn" type="button" data-back>返回</button></div></div>';
      return '<div class="m-app"><div class="m-sub-top"><button class="iconbtn" type="button" data-back aria-label="返回">' + I('arrowL', 19) + '</button>' +
        '<b>' + (e.repeat ? (page.date ? '日程 · 本次' : '日程 · 系列') : '日程') + '</b><span class="sp"></span></div>' +
        '<div class="m-scroll" data-m-scroll>' + built.html + '</div></div>';
    }
    if (page.kind === 'settings') return DS.settingsMobile();
    if (page.kind === 'account') return DS.accountView();
    if (page.kind === 'ai') return DS.aiView();
    return '';
  };

  function simpleTop(title) {
    return '<div class="m-app"><div class="m-sub-top"><button class="iconbtn" type="button" data-back aria-label="返回">' + I('arrowL', 19) + '</button><b>' + esc(title) + '</b><span class="sp"></span></div>';
  }

  DS.bindMobileSub = function (root, page) {
    root.querySelectorAll('[data-back]').forEach((b) => b.onclick = () => DS.popMobile());
    if (!page) return;
    if (page.kind === 'todo-detail' || page.kind === 'event-detail') {
      const built = page.kind === 'todo-detail' ? DS.todoDetail(page.id, { mobile: true, date: page.date }) : DS.eventDetail(page.id, { mobile: true, date: page.date });
      if (!built) { DS.popMobile(); return; }
      const host = root.querySelector('.m-scroll') || root;
      built.mount(host, { close: () => DS.popMobile() });
    } else if (page.kind === 'settings') DS.bindSettings(root);
    else if (page.kind === 'account') DS.bindAccount(root);
    else if (page.kind === 'ai') DS.bindAI(root);
  };

  /* ---------- tab switching keeps per-tab scroll ---------- */
  DS.mobileSwitch = function (tab) {
    const sc = document.querySelector('[data-m-scroll]');
    S.mobScroll = S.mobScroll || {};
    if (sc) S.mobScroll[S.mobTab] = sc.scrollTop;
    if (S.mobTab === 'me' && sc) S.mobMeScroll = sc.scrollTop;
    /* U68: switching tabs leaves every deeper page. Desktop's S.detail must not
       keep a copy of a detail the user has visibly closed. */
    S.mobTab = tab; S.mobStack = []; S.detail = null;
    S.settings.open = false; S.accountOpen = false; S.aiOpen = false; S.aux = null;
  };

  function restoreScroll(root) {
    const el = root.querySelector('[data-m-scroll]');
    if (!el) return;
    if (S.pendingMobScroll != null) { el.scrollTop = S.pendingMobScroll; S.pendingMobScroll = null; return; }
    if (S.mobScroll && S.mobScroll[S.mobTab] != null) el.scrollTop = S.mobScroll[S.mobTab];
  }
  DS.restoreMobileScroll = restoreScroll;

  /* ---------- mobile router ---------- */
  DS.mobileRoot = function () {
    if (S.search.open) return DS.searchOverlay();
    if (S.mobStack.length) {
      const page = S.mobStack[S.mobStack.length - 1];
      if (page.kind !== 'root') return DS.mobileSubPage(page);
    }
    if (S.mobTab === 'todo') return DS.mobileTodo();
    if (S.mobTab === 'calendar') return DS.mobileCalendar();
    if (S.mobTab === 'me') return DS.meView();
    return DS.mobileToday();
  };

  DS.bindMobileRoot = function (root) {
    if (S.search.open) return DS.bindMobileSearch(root);
    const page = S.mobStack.length ? S.mobStack[S.mobStack.length - 1] : null;
    if (page && page.kind !== 'root') {
      root.querySelectorAll('[data-tab]').forEach((b) => b.onclick = () => { DS.mobileSwitch(b.dataset.tab); DS.render(); });
      DS.bindMobileSub(root, page);
      return;
    }
    root.querySelectorAll('[data-tab]').forEach((b) => b.onclick = () => { DS.mobileSwitch(b.dataset.tab); DS.render(); });
    if (S.mobTab === 'todo') DS.bindMobileTodo(root);
    else if (S.mobTab === 'calendar') DS.bindMobileCalendar(root);
    else if (S.mobTab === 'me') DS.bindMe(root);
    else DS.bindMobileToday(root);
  };
})();

/* DaySpark R9.1 · Mobile — full pages, 48dp targets, no squeezed desktop. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ---------- navigation stack ---------- */
  S.mobileStack = S.mobileStack || [];
  DS.pushMobile = function (p) { S.mobileStack.push(p); DS.render(); };
  DS.popMobile = function () {
    if (S.mobileStack.length) S.mobileStack.pop();
    else { S.mobilePage = null; }
    DS.render();
  };
  DS.currentMobilePage = function () { return S.mobileStack.length ? S.mobileStack[S.mobileStack.length - 1] : null; };

  function dock(active) {
    const items = [['today', '今天', 'sun'], ['todo', '待办', 'check'], ['calendar', '日历', 'calendar'], ['me', '我的', 'user']];
    return '<div class="m-dock" role="tablist">' + items.map(([k, l, ic]) =>
      '<button type="button" role="tab" aria-selected="' + (active === k) + '"' + (active === k ? ' class="on"' : '') + ' data-mtab="' + k + '">' + I(ic === 'check' ? 'listCheck' : ic, 21) + l + '</button>').join('') + '</div>';
  }
  DS.mobileDock = dock;

  function mTop(title, sub, opts) {
    opts = opts || {};
    return '<div class="m-top">' + (opts.back ? '<button class="iconbtn" type="button" data-back aria-label="返回" style="margin-left:-8px">' + I('arrowL', 19) + '</button>' : '') +
      '<h1>' + esc(title) + '</h1>' + (sub ? '<span class="sub">' + esc(sub) + '</span>' : '') +
      '<button class="iconbtn" type="button" data-ms aria-label="搜索">' + I('search', 19) + '</button></div>';
  }

  /* ---------- reusable mobile row ---------- */
  function mRow(t, o) {
    o = o || {};
    const done = o.done != null ? o.done : DS.isDone(t);
    const isSeries = !!(t.repeat && t.repeat !== 'none');
    const due = DS.dueChip(t, o.date || (isSeries ? U.TODAY : null));
    let meta = '<span class="c"></span>' + esc(DS.calName(t.cal));
    if (isSeries) meta += ' · ' + (t.repeat === 'daily' ? '每日' : t.repeat === 'weekly' ? '每周' : '每月');
    if (o.alloc || (t.allocs && t.allocs[0])) {
      const a = o.alloc || t.allocs[0];
      meta += ' · ' + U.mdShort(a.date) + ' ' + a.start + ' 已安排';
    }
    const dueRow = due ? '<span class="due' + (due.red ? ' red' : '') + '">' + esc(due.txt) + '</span>' : '';
    return '<div class="m-row-wrap" style="' + DS.catVars(t.cal) + ';border-bottom:1px solid var(--line2)">' +
      '<div class="m-row' + (done ? ' done' : '') + '" data-mrow="' + t.id + '"' + (o.date ? ' data-mocc="' + o.date + '"' : '') + '>' +
      '<span class="ck-wrap"><button class="ck' + (done ? ' on' : '') + '" type="button" data-mck aria-label="' + (done ? '取消完成' : '完成') + ' ' + esc(t.title) + '">' + (done ? I('check', 10) : '') + '</button></span>' +
      '<button class="txt" type="button" data-mopen aria-label="打开 ' + esc(t.title) + '"><span class="t">' + esc(t.title) + '</span>' +
      '<span class="m">' + meta + '</span>' + dueRow + '</button>' +
      '<span class="arr">' + I('chevR', 12) + '</span></div></div>';
  }
  DS.mRow = mRow;

  function bindMRows(root) {
    root.querySelectorAll('[data-mrow]').forEach((row) => {
      const id = row.dataset.mrow, occ = row.dataset.mocc || null;
      row.querySelector('[data-mck]').onclick = (e) => { e.stopPropagation(); DS.completeTodo(id, false, occ); };
      row.querySelector('[data-mopen]').onclick = () => DS.pushMobile({ kind: 'todo-detail', id, date: occ });
    });
  }

  /* ---------- Today ---------- */
  function nowNext() {
    const now = U.nowMin();
    const items = DS.agenda(U.TODAY).filter((a) => !a.allDay);
    const cur = items.find((a) => {
      const end = a.kind === 'event' ? U.mins(a.ev.end.slice(11, 16)) : a.kind === 'alloc' ? U.mins(a.alloc.end) : U.mins(a.at);
      return U.mins(a.at) <= now && now < end;
    });
    const next = items.find((a) => U.mins(a.at) > now);
    return { cur, next };
  }

  DS.mobileToday = function () {
    const g = DS.todayGroups();
    const { cur, next } = nowNext();
    const nowCard = cur || next ? '<div class="m-nowcard" style="' + DS.catVars((cur ? (cur.ev ? cur.ev.cal : cur.todo.cal) : (next.ev ? next.ev.cal : next.todo.cal))) + '">' +
      '<span class="k">' + I('clock', 11) + (cur ? '正在进行 · 现在 ' + U.clock(U.nowMin()) : '接下来 · ' + next.at) + '</span>' +
      '<span class="n">' + esc(cur ? (cur.kind === 'event' ? cur.ev.title : cur.todo.title) : (next.kind === 'event' ? next.ev.title : next.todo.title)) + '</span>' +
      '<span class="m">' + (cur ? (cur.kind === 'event' ? cur.at + '–' + cur.ev.end.slice(11, 16) : cur.kind === 'alloc' ? cur.at + '–' + cur.alloc.end + ' · 计划执行' : '截止 ' + cur.at) :
        (next.kind === 'event' ? next.at + '–' + next.ev.end.slice(11, 16) : next.kind === 'alloc' ? next.at + '–' + next.alloc.end + ' · 计划执行' : '截止 ' + next.at)) +
      ' · ' + esc(DS.calName(cur ? (cur.ev ? cur.ev.cal : cur.todo.cal) : (next.ev ? next.ev.cal : next.todo.cal))) + '</span>' +
      '<span class="row2">' + (cur && cur.todo ? '<button class="btn" type="button" data-mnowopen="' + cur.todo.id + '">打开</button>' : '') +
      (next && next.todo ? '<button class="btn" type="button" data-marrange="' + next.todo.id + '">安排时间</button>' : '') + '</span></div>'
      : '<div class="m-nowcard" style="border-left-color:var(--border)"><span class="k" style="color:var(--muted)">现在 ' + U.clock(U.nowMin()) + '</span><span class="n">今天没有进行中的日程</span><span class="m">空白是今天的一部分，稍后再安排。</span></div>';

    let html = '<div class="m-app">' + mTop(U.md(U.TODAY), '周' + U.wd(U.TODAY)) + '<div class="m-scroll">' + nowCard;
    // 今天截止 first
    const dueT = g.dueToday.slice(0, 4);
    if (dueT.length) {
      html += '<div class="m-sec"><div class="m-h"><b>今天截止</b><span class="ct">' + g.dueToday.length + '</span><span class="sp"></span>' +
        (g.dueToday.length > 4 ? '<button class="more" type="button" data-mgo="todo">全部</button>' : '') + '</div>' +
        dueT.map((t) => mRow(t)).join('') + '</div>';
    }
    // missed recurring
    if (g.missed.length) {
      html += '<div class="m-sec"><div class="m-h"><b>遗漏的重复待办</b><span class="ct">' + g.missed.length + '</span><span class="sp"></span>' +
        '<button class="more" type="button" data-mgo="todo">全部</button></div>' +
        g.missed.slice(0, 3).map((m) => mRow(m.todo, { date: m.date })).join('') + '</div>';
    }
    // overdue as a summary line — never ahead of today's own work
    if (g.overdue.length) {
      html += '<div class="m-sec"><div class="m-weak" data-mgo="todo" style="' + DS.catVars('home') + '"><span>' + I('alert', 13) + '</span><span><b style="color:var(--ink2)">' + g.overdue.length + '</b> 项已逾期，最早的 ' + U.mdShort(g.overdue[0].due.date) + '</span><span class="go">查看 ' + I('arrowR', 11) + '</span></div></div>';
    }
    if (g.done.length && S.showDone) {
      html += '<div class="m-sec"><div class="m-h"><b>已完成</b><span class="ct">' + g.done.length + '</span></div>' + g.done.slice(0, 3).map((t) => mRow(t, { done: true })).join('') + '</div>';
    }
    // weak unplanned entry
    const uns = DS.unscheduled().length;
    html += '<div class="m-sec"><div class="m-weak" data-mgo="todo"><span>' + I('layers', 13) + '</span><span>还有 <b style="color:var(--ink2)">' + uns + '</b> 个未安排待办</span><span class="go">挑一件 ' + I('arrowR', 11) + '</span></div></div>';
    html += '<div style="height:8px"></div></div>' + DS.mobileComposerBar('today') + dock('today') + '</div>';
    return html;
  };

  DS.bindMobileToday = function (root) {
    bindMRows(root);
    root.querySelectorAll('[data-mtab]').forEach((b) => b.onclick = () => { S.mobileTab = b.dataset.mtab; S.mobileStack = []; DS.render(); });
    root.querySelectorAll('[data-ms]').forEach((b) => b.onclick = () => DS.openSearch());
    root.querySelectorAll('[data-mgo]').forEach((b) => b.onclick = () => { S.mobileTab = b.dataset.mgo === 'todo' ? 'todo' : S.mobileTab; if (b.dataset.mgo === 'todo') S.todoMode = 'all'; DS.render(); });
    root.querySelectorAll('[data-mnowopen]').forEach((b) => b.onclick = () => DS.pushMobile({ kind: 'todo-detail', id: b.dataset.mnowopen }));
    root.querySelectorAll('[data-marrange]').forEach((b) => b.onclick = () => DS.arrangeTodo(DS.todo(b.dataset.marrange)));
    bindMobileComposer(root, 'today');
  };

  function bindMobileComposer(root, origin) {
    root.querySelectorAll('[data-open]').forEach((b) => b.onclick = () => DS.openMobileComposer(b.dataset.open));
  }

  /* ---------- Todo ---------- */
  DS.mobileTodo = function () {
    const tabs = [['unscheduled', '未安排'], ['all', '全部'], ['due', '截止']];
    let head = mTop('待办', null) + '<div class="m-tabseg" role="tablist">' + tabs.map(([k, l]) =>
      '<button type="button" role="tab" aria-selected="' + (S.todoMode === k) + '"' + (S.todoMode === k ? ' class="on"' : '') + ' data-mtt="' + k + '">' + l + '</button>').join('') + '</div>';
    let rail = '';
    if (S.todoMode === 'due' || S.todoMode === 'all') {
      const w = U.railWindow(S.browse, 5);
      rail = '<div class="m-datebar">' + w.days.map((d) => {
        const n = DS.D.todos.filter((t) => DS.dueDate(t) === d && !DS.isDone(t)).length;
        return '<button class="m-rd' + (d === S.browse ? ' on' : '') + (d === U.TODAY ? ' is-today' : '') + (n ? ' has' : '') + '" type="button" data-mday="' + d + '">' +
          '<span class="n">' + (d === U.TODAY ? '今天' : '周' + U.wd(d)) + '</span><span class="d">' + (+d.slice(8)) + '</span><span class="m"></span></button>';
      }).join('') + '</div>';
    }
    let list = '';
    if (S.todoMode === 'all') {
      const arr = DS.D.todos.filter((t) => (t.repeat ? true : !t.done));
      const groups = [['逾期', arr.filter((t) => DS.isOverdue(t))], ['今天截止', arr.filter((t) => DS.isDueToday(t))],
      ['之后', arr.filter((t) => { const d = DS.dueDate(t); return d && d > U.TODAY; })], ['无截止', arr.filter((t) => !DS.dueDate(t))]];
      groups.forEach(([l, a]) => { if (a.length) list += '<div class="m-sec"><div class="m-h"><b>' + l + '</b><span class="ct">' + a.length + '</span></div>' + a.map((t) => mRow(t)).join('') + '</div>'; });
    } else if (S.todoMode === 'unscheduled') {
      const arr = DS.unscheduled();
      const wd = arr.filter((t) => DS.dueDate(t)).sort((a, b) => a.due.date.localeCompare(b.due.date));
      const nd = arr.filter((t) => !DS.dueDate(t));
      if (wd.length) list += '<div class="m-sec"><div class="m-h"><b>有截止但未安排</b><span class="ct">' + wd.length + '</span></div>' + wd.map((t) => mRow(t)).join('') + '</div>';
      if (nd.length) list += '<div class="m-sec"><div class="m-h"><b>无截止未安排</b><span class="ct">' + nd.length + '</span></div>' + nd.map((t) => mRow(t)).join('') + '</div>';
      if (!arr.length) list += '<div class="m-sec" style="padding-top:16px"><div class="empty" style="padding:12px 0"><b>全部待办都已安排</b><p>没有可放进时间的未安排项。</p></div></div>';
    } else {
      const arr = DS.D.todos.filter((t) => DS.dueDate(t) === S.browse);
      const open = arr.filter((t) => !DS.isDone(t));
      const done = arr.filter((t) => DS.isDone(t));
      list = '<div class="m-sec"><div class="m-head" style="padding:12px 0 4px"><h2 style="font-size:18px">' + U.md(S.browse) + '</h2><span class="w">周' + U.wd(S.browse) + '</span><span class="ct">' + arr.length + ' 项</span></div>' +
        (open.length ? open.map((t) => mRow(t)).join('') : '<div class="empty" style="padding:14px 0"><b>这天没有截止</b><p>截止是约束，不是每天必须有的事。</p></div>') +
        (done.length ? '<div class="m-h" style="margin-top:10px"><b>已完成</b><span class="ct">' + done.length + '</span></div>' + done.map((t) => mRow(t, { done: true })).join('') : '') + '</div>';
    }
    return '<div class="m-app">' + head + rail + '<div class="m-scroll">' + list + '</div>' + DS.mobileComposerBar('todo') + dock('todo') + '</div>';
  };

  DS.bindMobileTodo = function (root) {
    bindMRows(root);
    root.querySelectorAll('[data-mtab]').forEach((b) => b.onclick = () => { S.mobileTab = b.dataset.mtab; S.mobileStack = []; DS.render(); });
    root.querySelectorAll('[data-mtt]').forEach((b) => b.onclick = () => { S.todoMode = b.dataset.mtt; DS.render(); });
    root.querySelectorAll('[data-mday]').forEach((b) => b.onclick = () => { S.browse = b.dataset.mday; if (S.todoMode !== 'due') S.todoMode = 'due'; DS.render(); });
    root.querySelectorAll('[data-ms]').forEach((b) => b.onclick = () => DS.openSearch());
    bindMobileComposer(root, 'todo');
  };

  /* ---------- Calendar ---------- */
  function mCalHead(view) {
    const t = view === 'month' ? DS.monthLabel(S.browse) : view === 'week' ? '周 · ' + U.mdShort(U.weekStart(S.browse)) + '–' + U.mdShort(U.addD(U.weekStart(S.browse), 6)) : U.md(S.browse);
    return '<div class="m-calhead"><button class="iconbtn" type="button" data-mprev aria-label="上一页">' + I('chevL', 17) + '</button>' +
      '<button class="iconbtn" type="button" data-mnext aria-label="下一页">' + I('chevR', 17) + '</button>' +
      '<h2 style="text-align:center;flex:1">' + t + '</h2>' +
      '<button class="btn sm" type="button" data-mtoday>今天</button>' +
      '<button class="iconbtn" type="button" data-ms aria-label="搜索">' + I('search', 18) + '</button></div>';
  }

  function mSeg(view) {
    return '<div class="m-tabseg" role="tablist" style="margin:0 16px 10px">' + [['month', '月'], ['week', '周'], ['day', '日']].map(([k, l]) =>
      '<button type="button" role="tab" aria-selected="' + (view === k) + '"' + (view === k ? ' class="on"' : '') + ' data-mview="' + k + '">' + l + '</button>').join('') + '</div>';
  }

  function mMonth() {
    const days = DS.monthDays(S.browse);
    const cur = S.browse.slice(0, 7);
    let html = '<div class="m-month">' + ['一', '二', '三', '四', '五', '六', '日'].map((w) => '<div class="m-mh">' + w + '</div>').join('');
    days.forEach((d) => {
      const out = d.slice(0, 7) !== cur;
      const evN = DS.eventsOn(d).length, alN = DS.allocsOn(d).length, duN = DS.dueMarkers(d).length;
      const marks = (!out && (evN || alN || duN)) ? '<span class="mk">' + (evN ? '<i style="background:' + DS.cat(DS.eventsOn(d)[0].cal).col + '"></i>' : '') +
        (alN ? '<i style="border:1px solid var(--muted);background:transparent"></i>' : '') + (duN ? '<span class="ln"></span>' : '') + '</span>' : '';
      html += '<button class="m-cell' + (out ? ' out' : '') + (d === S.browse ? ' sel' : '') + (d === U.TODAY ? ' today' : '') + '" type="button" data-mcell="' + d + '"><span class="d">' + (+d.slice(8)) + '</span>' + marks + '</button>';
    });
    html += '</div>';
    return html;
  }

  function mAgendaUnder(d) {
    const ag = DS.agenda(d);
    let html = '<div class="m-head" style="padding:12px 16px 4px"><div><h2 style="font-size:19px">' + U.md(d) + '</h2><span class="w">周' + U.wd(d) + ' · ' + ag.length + ' 项</span></div>' +
      '<button class="btn sm" type="button" data-mopen-day style="margin-left:auto">日视图</button></div>';
    html += '<div class="m-sec" style="padding:0 16px 8px">' + (ag.length ? ag.map((a) => {
      if (a.kind === 'event') return '<button class="ag-row" type="button" style="' + DS.catVars(a.ev.cal) + '" data-mev="' + a.ev.id + '"><span class="t">' + (a.allDay ? '全天' : a.at) + '</span><span><span class="n">' + esc(a.ev.title) + '</span><span class="m"><span class="c"></span>' + (a.allDay ? '全天' : a.at + '–' + a.ev.end.slice(11, 16)) + ' · ' + esc(DS.calName(a.ev.cal)) + '</span></span></button>';
      if (a.kind === 'alloc') return '<button class="ag-row alloc" type="button" style="' + DS.catVars(a.todo.cal) + '" data-mtodo="' + a.todo.id + '"><span class="t">' + a.at + '</span><span><span class="n"><span class="sq"></span>' + esc(a.todo.title) + '</span><span class="m">' + a.at + '–' + a.alloc.end + ' · 计划执行</span></span></button>';
      return '<button class="ag-row due' + (a.todo.due.date < U.TODAY ? ' red' : '') + '" type="button" data-mtodo="' + a.todo.id + '"><span class="t">' + a.at + '</span><span><span class="n">' + esc(a.todo.title) + '</span><span class="m">截止 · 不占时间轴</span></span></button>';
    }).join('') : '<div class="ag-empty" style="padding:10px 0">这天没有安排。</div>') + '</div>';
    return html;
  }

  function mWeek() {
    const days = DS.weekDays(S.browse);
    const sel = S.mobileCalSel && days.includes(S.mobileCalSel) ? S.mobileCalSel : S.browse;
    let html = '<div class="m-week7">' + days.map((d) => {
      const n = DS.eventsOn(d).length + DS.allocsOn(d).length;
      return '<button class="m-wd' + (d === sel ? ' sel' : '') + (d === U.TODAY ? ' today' : '') + '" type="button" data-mwd="' + d + '">' +
        '<span class="n">' + U.wd(d) + '</span><span class="d">' + (+d.slice(8)) + '</span><span class="mk">' + (n ? Array.from({ length: Math.min(3, n) }, () => '<i></i>').join('') : '') + '</span></button>';
    }).join('') + '</div>';
    return html + mAgendaUnder(sel);
  }

  function mDayTimeline(d) {
    const ag = DS.agenda(d);
    let html = '<div class="m-head"><div><h2>' + U.md(d) + '</h2><span class="w">周' + U.wd(d) + '</span></div><span class="ct">' + ag.length + ' 项</span></div>';
    html += '<div class="m-tl"><div class="tl">';
    const allDay = ag.filter((a) => a.allDay);
    if (allDay.length) html += '<div class="allday"><span class="allday-label">全天</span><div class="allday-items">' + allDay.map((a) =>
      '<button class="allday-chip" type="button" style="' + DS.catVars(a.ev.cal) + '" data-mev="' + a.ev.id + '">' + esc(a.ev.title) + '</button>').join('') + '</div></div>';
    const timed = ag.filter((a) => !a.allDay);
    if (!timed.length) html += '<div class="time-empty" style="padding:22px 4px"><b>这天没有安排</b>在下方创建器里新增日程或待办，或从「待办 → 未安排」安排一件。</div>';
    let nowIn = false;
    timed.forEach((a) => {
      if (!nowIn && d === U.TODAY && U.mins(a.at) > U.nowMin()) { html += '<div class="now-row"><span class="t">现在 ' + U.clock(U.nowMin()) + '</span><div></div><div class="line"></div></div>'; nowIn = true; }
      if (a.kind === 'event') html += '<div class="tl-row"><span class="tl-time">' + a.at + '</span><span class="tl-rail"><span class="dot" style="--cat:' + DS.cat(a.ev.cal).col + '"></span></span>' +
        '<button class="tl-block event" type="button" style="' + DS.catVars(a.ev.cal) + '" data-mev="' + a.ev.id + '"><span class="bt">' + esc(a.ev.title) + '</span><span class="bm">' + a.at + '–' + a.ev.end.slice(11, 16) + ' · ' + esc(DS.calName(a.ev.cal)) + (a.ev.loc ? ' · ' + esc(a.ev.loc) : '') + '</span></button></div>';
      else if (a.kind === 'alloc') html += '<div class="tl-row"><span class="tl-time">' + a.at + '</span><span class="tl-rail"><span class="dot" style="--cat:' + DS.cat(a.todo.cal).col + '"></span></span>' +
        '<button class="tl-block alloc" type="button" style="' + DS.catVars(a.todo.cal) + '" data-mtodo="' + a.todo.id + '"><span class="bt"><span class="sq"></span>' + esc(a.todo.title) + '</span><span class="bm">' + a.at + '–' + a.alloc.end + ' · <span class="plan">计划</span></span></button></div>';
      else html += '<button class="tl-due' + (a.todo.due.date < U.TODAY ? ' red' : '') + '" type="button" data-mtodo="' + a.todo.id + '"><span class="tl-time">' + a.at + '</span><span class="tl-rail"><span class="line"></span><span class="glyph"></span></span><span class="tl-label"><b>' + esc(a.todo.title) + '</b><span class="scope">截止</span></span></button>';
    });
    if (d === U.TODAY && !nowIn && timed.length) html += '<div class="now-row"><span class="t">现在 ' + U.clock(U.nowMin()) + '</span><div></div><div class="line"></div></div>';
    html += '</div></div>';
    return html;
  }

  DS.mobileCalendar = function () {
    const view = S.mobileCalView;
    let body = view === 'month' ? mMonth() + mAgendaUnder(S.browse) : view === 'week' ? mWeek() : mDayTimeline(S.browse);
    return '<div class="m-app">' + mCalHead(view) + mSeg(view) + '<div class="m-scroll">' + body + '<div style="height:10px"></div></div>' + DS.mobileComposerBar('calendar') + dock('calendar') + '</div>';
  };

  DS.bindMobileCalendar = function (root) {
    root.querySelectorAll('[data-mtab]').forEach((b) => b.onclick = () => { S.mobileTab = b.dataset.mtab; S.mobileStack = []; DS.render(); });
    root.querySelectorAll('[data-mview]').forEach((b) => b.onclick = () => { S.mobileCalView = b.dataset.mview; DS.render(); });
    root.querySelectorAll('[data-mprev]').forEach((b) => b.onclick = () => {
      if (S.mobileCalView === 'month') { const d = U.parseISO(S.browse); d.setMonth(d.getMonth() - 1); S.browse = U.isoOf(d); }
      else if (S.mobileCalView === 'week') S.browse = U.addD(S.browse, -7);
      else S.browse = U.addD(S.browse, -1);
      DS.render();
    });
    root.querySelectorAll('[data-mnext]').forEach((b) => b.onclick = () => {
      if (S.mobileCalView === 'month') { const d = U.parseISO(S.browse); d.setMonth(d.getMonth() + 1); S.browse = U.isoOf(d); }
      else if (S.mobileCalView === 'week') S.browse = U.addD(S.browse, 7);
      else S.browse = U.addD(S.browse, 1);
      DS.render();
    });
    root.querySelectorAll('[data-mtoday]').forEach((b) => b.onclick = () => { S.browse = U.TODAY; S.mobileCalSel = U.TODAY; DS.render(); });
    root.querySelectorAll('[data-mcell]').forEach((b) => b.onclick = () => { S.browse = b.dataset.mcell; S.mobileCalSel = b.dataset.mcell; DS.render(); });
    root.querySelectorAll('[data-mwd]').forEach((b) => b.onclick = () => { S.mobileCalSel = b.dataset.mwd; S.browse = b.dataset.mwd; DS.render(); });
    root.querySelectorAll('[data-mopen-day]').forEach((b) => b.onclick = () => { S.mobileCalView = 'day'; DS.render(); });
    root.querySelectorAll('[data-mev]').forEach((b) => b.onclick = () => DS.pushMobile({ kind: 'event-detail', id: b.dataset.mev, date: b.dataset.mevdate || S.browse }));
    root.querySelectorAll('[data-mtodo]').forEach((b) => b.onclick = () => DS.pushMobile({ kind: 'todo-detail', id: b.dataset.mtodo }));
    root.querySelectorAll('[data-ms]').forEach((b) => b.onclick = () => DS.openSearch());
    bindMobileComposer(root, 'calendar');
  };

  /* ---------- mobile detail / settings / account / ai pages ---------- */
  DS.mobileSubPage = function (page) {
    if (!page) return '';
    if (page.kind === 'todo-detail') {
      const t = DS.todo(page.id);
      if (!t) return mobileSimpleTop('待办') + '<div class="empty" style="padding:24px">这条待办已不存在。</div>';
      const built = DS.todoDetail(page.id, { mobile: true, date: page.date });
      return '<div class="m-app" style="position:relative;inset:auto;height:100%"><div class="m-sub-top"><button class="iconbtn" type="button" data-mback aria-label="返回">' + I('arrowL', 19) + '</button><b>' + (t.repeat && t.repeat !== 'none' ? '待办 · 本次' : '待办') + '</b>' +
        '<button class="iconbtn" type="button" data-mmenu aria-label="更多">' + I('dots', 18) + '</button></div>' + built.html + '</div>';
    }
    if (page.kind === 'event-detail') {
      const e = DS.ev(page.id);
      if (!e) return mobileSimpleTop('日程') + '<div class="empty" style="padding:24px">这个日程已不存在。</div>';
      const built = DS.eventDetail(page.id, { mobile: true, date: page.date });
      return '<div class="m-app" style="position:relative;inset:auto;height:100%"><div class="m-sub-top"><button class="iconbtn" type="button" data-mback aria-label="返回">' + I('arrowL', 19) + '</button><b>日程</b>' +
        '<button class="iconbtn" type="button" data-mmenu aria-label="更多">' + I('dots', 18) + '</button></div>' + built.html + '</div>';
    }
    return '';
  };

  function mobileSimpleTop(title) {
    return '<div class="m-app"><div class="m-sub-top"><button class="iconbtn" type="button" data-mback aria-label="返回">' + I('arrowL', 19) + '</button><b>' + title + '</b><span class="sp"></span></div>';
  }

  DS.bindMobileSub = function (root, page) {
    root.querySelectorAll('[data-mback]').forEach((b) => b.onclick = () => DS.popMobile());
    if (!page) return;
    const built = page.kind === 'todo-detail' ? DS.todoDetail(page.id, { mobile: true, date: page.date }) : DS.eventDetail(page.id, { mobile: true, date: page.date });
    const hp = root.querySelector('.dp-head'), bp = root.querySelector('.dp-body');
    if (hp) hp.style.display = 'none';
    if (bp) bp.style.paddingTop = '0';
    built.mount(root, { close: () => DS.popMobile() });
    root.querySelectorAll('[data-mmenu]').forEach((b) => b.onclick = (e) => {
      const o = page.kind === 'todo-detail' ? DS.todo(page.id) : DS.ev(page.id);
      DS.menu(e.currentTarget, [
        { label: '删除本次' + (page.date && o.repeat !== 'none' ? '（' + U.mdShort(page.date) + '）' : ''), icon: 'trash', danger: true, fn: () => {
          if (page.kind === 'todo-detail' && o.repeat !== 'none') DS.completeTodo(o.id, false, page.date);
          else if (page.kind === 'event-detail' && o.repeat !== 'none') DS.deleteEventOccurrence(o, page.date || o.start.slice(0, 10));
          else DS.popMobile();
        } },
        { label: '移到回收站', icon: 'trash', danger: true, fn: () => { DS.popMobile(); if (page.kind === 'todo-detail') DS.trashTodo(page.id); else DS.trashEvent(page.id); } },
      ], o ? o.title : '');
    });
  };

  /* ---------- top-level mobile router ---------- */
  DS.mobileRoot = function () {
    const page = DS.currentMobilePage();
    if (page) {
      if (page.kind === 'todo-detail' || page.kind === 'event-detail') return DS.mobileSubPage(page);
      if (page.kind === 'settings') return DS.settingsView();
      if (page.kind === 'account') return DS.accountView();
      if (page.kind === 'ai') return DS.aiView();
    }
    if (S.settings.open) return DS.settingsView();
    if (S.accountOpen) return DS.accountView();
    if (S.aiOpen) return DS.aiView();
    if (S.mobileTab === 'todo') return DS.mobileTodo();
    if (S.mobileTab === 'calendar') return DS.mobileCalendar();
    if (S.mobileTab === 'me') return DS.meView();
    return DS.mobileToday();
  };

  DS.bindMobileRoot = function (root) {
    const page = DS.currentMobilePage();
    if (page) {
      if (page.kind === 'settings') return DS.bindSettings(root);
      if (page.kind === 'account') return DS.bindAccount(root);
      if (page.kind === 'ai') return DS.bindAI(root);
      return DS.bindMobileSub(root, page);
    }
    if (S.settings.open) return DS.bindSettings(root);
    if (S.accountOpen) return DS.bindAccount(root);
    if (S.aiOpen) return DS.bindAI(root);
    if (S.mobileTab === 'todo') return DS.bindMobileTodo(root);
    if (S.mobileTab === 'calendar') return DS.bindMobileCalendar(root);
    if (S.mobileTab === 'me') return DS.bindMe(root);
    return DS.bindMobileToday(root);
  };
})();

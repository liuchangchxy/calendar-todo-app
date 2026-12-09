/* DaySpark R9.1 · Todo — three modes over one shared Browse Date rail. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  const MODES = [['unscheduled', '未安排'], ['all', '全部'], ['due', '截止']];

  function isActiveGroup(t) { return !t.done; }

  /* ---------- 7-day continuous rail ---------- */
  function rail() {
    const win = DS.railWindow(S.browse, 7);
    const marks = (d) => DS.D.todos.some((t) => (t.repeat ? DS.repMatch(t.repeat, t.occStart, d) : (t.due.date === d)) && !t.parentId);
    return '<div class="todo-rail">' +
      '<button class="rail-title" type="button" data-bp>' + I('calendar', 12) + '<span>' + U.md(S.browse) + '</span><span class="w">周' + U.wd(S.browse) + '</span>' + I('chevD', 11) + '</button>' +
      '<button class="btn sm ghost" type="button" data-today-btn>回今天</button>' +
      '<button class="btn sm ghost" type="button" data-filter-btn>' + I('filter', 12) + (S.todoFilter.cal || S.todoFilter.tag ? '已筛选' : '筛选') + '</button>' +
      '<div class="rail-days" data-railwind>' + win.days.map((d) => {
        const n = DS.D.todos.filter((t) => !t.parentId && !DS.isDone(t, d) && (t.repeat ? DS.repMatch(t.repeat, t.occStart, d) : t.due.date === d)).length;
        return '<button class="rd' + (d === S.browse ? ' on' : '') + (d === U.TODAY ? ' is-today' : '') + '" type="button" data-day="' + d + '" aria-label="' + U.ymd(d) + '">' +
          '<span class="n">' + (d === U.TODAY ? '今天' : '周' + U.wd(d)) + '</span><span class="d">' + (+d.slice(8)) + '</span>' +
          '<span class="dm"' + (marks(d) ? ' aria-hidden="true"' : ' style="visibility:hidden"') + '></span></button>';
      }).join('') + '</div>' +
      '<div class="rail-nav"><button type="button" data-rail="-7">' + I('chevL', 11) + '上一周</button>' +
      '<button type="button" data-railfar>远跳</button>' +
      '<button type="button" data-rail="7">下一周 ' + I('chevR', 11) + '</button></div>' +
      '</div>';
  }

  function filterLine() {
    const f = S.todoFilter;
    if (!f.cal && !f.tag) return '';
    return '<div class="filter-line"><span class="k">筛选</span>' +
      (f.cal ? '<span class="chip">' + esc(DS.calName(f.cal)) + '<button class="x" type="button" data-clearf="cal" aria-label="清除日历筛选">' + I('x', 10) + '</button></span>' : '') +
      (f.tag ? '<span class="chip"># ' + esc(DS.tagName(f.tag)) + '<button class="x" type="button" data-clearf="tag" aria-label="清除标签筛选">' + I('x', 10) + '</button></span>' : '') +
      '<button class="btn sm ghost" type="button" data-clearf="all">清除</button></div>';
  }

  function pass(t) {
    const f = S.todoFilter;
    if (f.cal && t.cal !== f.cal) return false;
    if (f.tag && !(t.tags || []).includes(f.tag)) return false;
    return true;
  }

  const sortDue = (a, b) => {
    const ad = (a.due && a.due.date) || '9999-99-99', bd = (b.due && b.due.date) || '9999-99-99';
    return ad === bd ? b.priority - a.priority : ad.localeCompare(bd);
  };
  const sortPri = (a, b) => b.priority - a.priority;

  /* group header, session-scoped collapse state */
  function group(key, label, list, opts) {
    opts = opts || {};
    if (!list.length) return '';
    const def = opts.open !== false;
    const on = S.exp['todo:' + key] === undefined ? def : S.exp['todo:' + key];
    return '<button class="grp" type="button" data-tg="' + key + '" aria-expanded="' + on + '">' + I('chevR', 11) +
      '<span>' + label + '</span><span class="ct">' + list.length + '</span></button>' +
      (on ? list.map((t) => (opts.render ? opts.render(t) : DS.todoRowHTML(t, opts.date ? { date: opts.date, group: key } : { group: key }))).join('') : '');
  }

  /* §8.4: just-completed rows stay in place for ~5s, rendered completed */
  /* U115: a pinned row is still subject to the active calendar/tag filter —
     completing an item must never make it punch through the filter it fails. */
  function recentFor(groupKey, date) {
    return (DS.recentDone(date) || []).filter((r) => r.group === groupKey)
      .map((r) => DS.todo(r.id)).filter((t) => t && pass(t));
  }

  function listHTML() {
    const f = S.todoFilter;
    let out = '';
    if (S.todoMode === 'all') {
      const live = DS.D.todos.filter((t) => !t.parentId);
      const recentAny = DS.recentDone(null);
      const isRecentDone = (t) => recentAny.some((r) => r.id === t.id);
      const KNOWN = ['overdue', 'today', 'series', 'later', 'none'];
      const naturalKey = (t) => {
        if (t.repeat) return 'series';
        const d = DS.dueDate(t);
        if (!d) return 'none';
        if (d === U.TODAY) return 'today';
        if (d < U.TODAY) return 'overdue';
        return 'later';
      };
      /* U135: keep the record's original group; records made on another surface
         (Today's missed/done groups) fall back to the item's natural group here.
         A series always owns 重复系列, so one instance can never duplicate it. */
      const recKey = (t, r) => t.repeat ? 'series' : (KNOWN.indexOf(r.group) >= 0 ? r.group : naturalKey(t));
      const pinRecs = recentAny.map((r) => ({ r, t: DS.todo(r.id) }))
        .filter((x) => x.t && pass(x.t))
        .map((x) => ({ r: x.r, t: x.t, key: recKey(x.t, x.r) }));
      const pinFor = (key) => {
        const seen = {}; const list = [];
        pinRecs.forEach((x) => { if (x.key === key && !seen[x.t.id]) { seen[x.t.id] = 1; list.push(x.t); } });
        return list;
      };
      const recFor = (t, key) => {
        const x = pinRecs.find((p) => p.key === key && p.t.id === t.id);
        return x ? x.r : null;
      };
      const done = DS.D.todos.filter((t) => !t.parentId && (t.repeat ? false : t.done) && !isRecentDone(t)).filter(pass);
      /* S05: a just-completed plain row is pinned in place, but a SERIES is not
         "done" as an object — completing one instance must never remove the series
         from its group for the 5s window (or after it). */
      const liveActive = live.filter((t) => !(isRecentDone(t) && !t.repeat)).filter(pass);
      /* every live item is assigned to exactly one group; a recurring series is
         never dropped just because its own due date is in the past (R35).
         S05: completion belongs to an instance, never to the series — a series whose
         today instance is done is still an active series and stays in 重复系列. */
      const isDoneToday = (t) => (t.repeat ? DS.isDone(t, U.TODAY) : !!t.done);
      const overdue = liveActive.filter((t) => DS.isOverdue(t) && !DS.isDueToday(t) && !isDoneToday(t));
      const today = liveActive.filter((t) => !overdue.includes(t) && DS.isDueToday(t) && !isDoneToday(t));
      const series = liveActive.filter((t) => t.repeat && !overdue.includes(t) && !today.includes(t));
      const later = liveActive.filter((t) => !t.repeat && !overdue.includes(t) && !today.includes(t) && DS.dueDate(t) && DS.dueDate(t) > U.TODAY && !t.done);
      const none = liveActive.filter((t) => !t.repeat && !overdue.includes(t) && !today.includes(t) && !later.includes(t) && !DS.dueDate(t) && !t.done);
      /* U135: a completed row is merged back into its ORIGINAL group exactly once,
         drawn with its completion state; the record carries the occurrence it
         completed, while the surface date stays today. */
      /* U180: one series owns exactly ONE natural group in 全部. A record made on
         another surface must not create a second row next to the live one. */
      const present = {};
      [overdue, today, series, later, none].forEach((arr) => arr.forEach((t) => { present[t.id] = 1; }));
      const mergePins = (key, base) => pinFor(key).filter((t) => !present[t.id] && !base.includes(t)).concat(base);
      const renderIn = (key) => (t) => {
        const rec = recFor(t, key);
        if (rec) return DS.todoRowHTML(t, { date: rec.occ || rec.date || null, viewDate: U.TODAY, group: key });
        /* U181: only today's real instance (今天截止 / 已逾期) shows a concrete
           completion state; the neutral 重复系列 row asks which instance. */
        const concrete = t.repeat && (key === 'today' || key === 'overdue');
        return DS.todoRowHTML(t, { date: concrete ? U.TODAY : null, viewDate: U.TODAY, group: key });
      };
      const showDone = S.showDone !== false;
      out = group('overdue', '逾期', mergePins('overdue', overdue).sort(sortDue), { open: true, render: renderIn('overdue') }) +
        group('today', '今天截止', mergePins('today', today).sort(sortDue), { open: true, render: renderIn('today') }) +
        group('series', '重复系列', mergePins('series', series), { open: true, render: renderIn('series') }) +
        group('later', '之后', mergePins('later', later).sort(sortDue), { open: true, render: renderIn('later') }) +
        group('none', '无截止', mergePins('none', none).sort(sortPri), { open: true, render: renderIn('none') }) +
        (showDone ? group('done', '已完成', done, { open: false, done: true }) : '');
    } else if (S.todoMode === 'unscheduled') {
      const arr = DS.unscheduled().filter(pass);
      const withDue = arr.filter((t) => DS.dueDate(t)).sort((a, b) => (a.due.date || '').localeCompare(b.due.date || '') || b.priority - a.priority);
      const noDue = arr.filter((t) => !DS.dueDate(t)).sort((a, b) => b.priority - a.priority);
      out = (withDue.length ? '<div class="todo-datehead">有截止但未安排<span class="ct">' + withDue.length + '</span></div>' + withDue.map((t) => DS.todoRowHTML(t)).join('') : '') +
        (noDue.length ? '<div class="todo-datehead">无截止未安排<span class="ct">' + noDue.length + '</span></div>' + noDue.map((t) => DS.todoRowHTML(t)).join('') : '');
    } else {
      const date = S.browse;
      const onDay = (t) => (t.repeat ? DS.repMatch(t.repeat, t.occStart, date) : t.due.date === date);
      const recent = DS.recentDone(date);
      const arr = DS.D.todos.filter((t) => !t.parentId && onDay(t) && !DS.isDone(t, date)).filter(pass)
        .sort((a, b) => {
          const at = a.due.hasTime ? a.due.time : '23:59', bt = b.due.hasTime ? b.due.time : '23:59';
          return at === bt ? b.priority - a.priority : at.localeCompare(bt);
        });
      /* U114/U116: the record carries the surface date; the pinned list and the
         active list never both contain the same object.
         U179: a repeat record also has to name THIS day's occurrence. Completing
         yesterday's missed instance from Today must not replace today's row. */
      const pinned = recent.filter((r) => (r.date || r.occ || null) === date)
        .map((r) => ({ r, t: DS.todo(r.id) })).filter((x) => x.t && onDay(x.t) && pass(x.t) &&
          (x.t.repeat ? (x.r.occ || null) === date : true));
      const pinIds = pinned.map((x) => x.t.id);
      const done = DS.D.todos.filter((t) => !t.parentId && onDay(t) && DS.isDone(t, date) && (t.repeat || t.done) && !pinIds.includes(t.id)).filter(pass);
      /* U137: every due-page row carries the browse date as its surface date; a
         plain todo completed here stays in this day's list for the window even
         though its real completion date is today. */
      out = arr.filter((t) => !pinIds.includes(t.id)).map((t) => DS.todoRowHTML(t, t.repeat ? { date, viewDate: date, group: 'today' } : { date: null, viewDate: date, group: 'today' })).join('') +
        pinned.map((x) => DS.todoRowHTML(x.t, { done: DS.isDone(x.t, x.t.repeat ? date : undefined), date: x.r.occ || x.r.date || null, viewDate: (x.r.date || null) === date ? date : null, group: x.r.group })).join('') +
        (S.showDone !== false && done.length ? group('done', '已完成', done, { open: false, done: true, date }) : '');
    }
    if (!out) {
      out = S.todoMode === 'due'
        ? '<div class="empty"><b>' + U.md(S.browse) + ' 没有截止</b><p>截止是约束，不是每天必须有事。换一天，或创建一条带截止的待办。</p>' +
          '<div class="acts2"><button class="btn" type="button" data-new-due>新建 ' + U.mdShort(S.browse) + ' 截止的待办</button><button class="btn ghost" type="button" data-empty-new>创建待办</button></div></div>'
        : S.todoMode === 'unscheduled'
          ? '<div class="empty"><b>所有待办都有计划执行时间</b><p>没有可放进时间的未安排项。可以在日历里拖动或重排已有计划。</p><button class="btn" type="button" data-empty-new>创建待办</button></div>'
          : '<div class="empty"><b>还没有匹配的待办</b><p>清除筛选，或从下方创建器新建一条。</p><button class="btn" type="button" data-empty-new>创建待办</button></div>';
    }
    return out;
  }

  DS.todoDesktop = function () {
    const bp = DS.bp();
    const detailOpen = !!S.detail && bp !== 'mobile';
    const tabs = '<div class="todo-tabs" role="tablist">' + MODES.map(([k, l]) =>
      '<button type="button" role="tab" aria-selected="' + (S.todoMode === k) + '"' + (S.todoMode === k ? ' class="on"' : '') + ' data-mode="' + k + '">' + l + '</button>').join('') + '</div>';
    const activeCount = DS.D.todos.filter((t) => !t.parentId && isActiveGroup(t)).length;
    const cnt = S.todoMode === 'due' ? U.md(S.browse) + ' 截止' : activeCount + ' 项未完成';
    const head = '<div class="todo-head">' + tabs + '<span class="todo-count">' + cnt + '</span><div class="ml">' +
      '<button class="btn sm" type="button" data-filter-btn>' + I('filter', 12) + '筛选</button>' +
      '<button class="btn sm" type="button" data-plan>' + I('squareCheck', 12) + '待安排 ' + DS.unscheduled().length + '</button>' +
      '</div></div>';

    if (detailOpen) {
      /* master + detail share one page; detail owns its own scroll */
      const showMaster = bp !== 'narrow' && bp !== 'mobile';
      const detail = DS.detailPane(bp === 'xwide' ? 'wide' : '');
      if (showMaster) {
        return '<div class="page"><div class="todo-body master">' +
          '<div class="todo-list" data-todo-scroll>' + '<div class="todo-inner">' + head + filterLine() +
          '<div class="todo-scroll" data-scroll-in>' + listHTML() + '</div></div>' + DS.composerBar('todo') + '</div>' + detail + '</div></div>';
      }
      /* narrow desktop: inline detail page replaces the list, with a clear return */
      return '<div class="page detail-inline">' + DS.detailPage(() => DS.closeDetail()) + '</div>' + DS.composerBar('todo');
    }

    const listWidth = bp === 'narrow' ? 'max-width:860px;' : 'max-width:820px;';
    return '<div class="page"><div class="todo-body">' +
      '<div class="todo-list" data-todo-scroll style="' + listWidth + (S.todoMode !== 'unscheduled' ? '' : ';max-width:760px') + '">' +
      '<div class="todo-inner">' + head + (S.todoMode !== 'unscheduled' ? rail() : '') + filterLine() +
      '<div class="todo-scroll" data-scroll-in>' + listHTML() + '</div></div>' + DS.composerBar('todo') + '</div></div></div>';
  };

  DS.bindTodo = function (root) {
    DS.bindRows(root);
    DS.bindComposerBar(root);
    if (S.detail) {
      const pane = root.querySelector('[data-detail-pane]');
      if (pane) DS.mountDetailPane(root);
      const page = root.querySelector('[data-detail-page]');
      if (page) DS.mountDetailPage(root);
    }
    root.querySelectorAll('[data-mode]').forEach((b) => b.onclick = () => { S.todoMode = b.dataset.mode; S.detail = null; DS.render(); });
    root.querySelectorAll('[data-day]').forEach((b) => b.onclick = () => {
      const d = b.dataset.day;
      S.browse = d;
      if (S.todoMode !== 'due') S.todoMode = 'due';
      DS.render();
    });
    root.querySelectorAll('[data-bp]').forEach((b) => b.onclick = () => DS.browsePicker());
    root.querySelectorAll('[data-today-btn]').forEach((b) => b.onclick = () => { S.browse = U.TODAY; S.railStart = U.addD(U.TODAY, -1); DS.render(); });
    root.querySelectorAll('[data-rail]').forEach((b) => b.onclick = () => {
      const n = +b.dataset.rail;
      S.browse = U.addD(S.browse, n);
      S.railStart = DS.railAnchor(S.browse, 7);
      const wasDue = S.todoMode === 'due';
      if (!wasDue) S.todoMode = 'due';
      DS.render();
    });
    root.querySelectorAll('[data-railfar]').forEach((b) => b.onclick = () => DS.browsePicker());
    root.querySelectorAll('[data-filter-btn]').forEach((b) => b.onclick = () => DS.todoFilter(b));
    root.querySelectorAll('[data-clearf]').forEach((b) => b.onclick = () => {
      const k = b.dataset.clearf;
      if (k === 'cal') S.todoFilter.cal = null; else if (k === 'tag') S.todoFilter.tag = null; else S.todoFilter = { cal: null, tag: null };
      DS.persist(); DS.render();
    });
    root.querySelectorAll('[data-tg]').forEach((b) => b.onclick = () => {
      S.exp = S.exp || {}; const k = 'todo:' + b.dataset.tg;
      const cur = S.exp[k] === undefined ? (b.dataset.tg !== 'done') : S.exp[k];
      S.exp[k] = !cur; DS.persist(); DS.render();
    });
    root.querySelectorAll('[data-empty-new]').forEach((b) => b.onclick = () => DS.openComposer('todo', 'todo'));
    root.querySelectorAll('[data-new-due]').forEach((b) => b.onclick = () => DS.openComposer('todo', 'todo', { due: { hasTime: false, date: S.browse, time: null }, create: true }));
    root.querySelectorAll('[data-plan]').forEach((b) => b.onclick = () => {
      S.detail = null; S.view = 'calendar'; S.calView = 'week'; S.planOpen = true; DS.render();
    });
    restoreScroll(root);
  };


  DS.railAnchor = (sel, n) => U.addD(sel, -Math.floor((n - 1) / 2));

  function restoreScroll(root) {
    if (!S.pendingScroll) return;
    const s = S.pendingScroll; S.pendingScroll = null;
    const el = root.querySelector('[data-scroll-in]'); if (el) el.scrollTop = s.list || 0;
    const pane = root.querySelector('[data-detail-pane]'); if (pane) pane.scrollTop = s.detail || 0;
  }

  /* ---------- filter sheet (draft: only Apply writes) ---------- */
  DS.todoFilter = function (anchor) {
    const draft = { cal: S.todoFilter.cal, tag: S.todoFilter.tag };
    const body = () => '<div class="section-h"><b>日历</b></div><div class="quick">' +
      '<button type="button" data-fc=""' + (!draft.cal ? ' class="on"' : '') + '>全部</button>' +
      DS.D.calendars.map((c) => '<button type="button" data-fc="' + c.id + '"' + (draft.cal === c.id ? ' class="on"' : '') + '><span class="sw" style="background:' + (DS.isDark() ? c.dcolor : c.color) + '"></span>' + esc(c.name) + '</button>').join('') + '</div>' +
      '<div class="section-h" style="margin-top:14px"><b>标签</b></div><div class="quick">' +
      '<button type="button" data-ft=""' + (!draft.tag ? ' class="on"' : '') + '>全部</button>' +
      DS.D.tags.map((t) => '<button type="button" data-ft="' + esc(t.id) + '"' + (draft.tag === t.id ? ' class="on"' : '') + '><span class="sw" style="background:' + t.color + '"></span>' + esc(t.name) + '</button>').join('') + '</div>' +
      '<div class="ok-note">筛选只作用于当前浏览；不会改任何待办的日历或标签。</div>';
    DS.dialog({
      title: '筛选待办', width: 380, body: body(),
      foot: '<button class="btn ghost" type="button" data-clear>清除筛选</button><div class="sp"></div><button class="btn" type="button" data-c>取消</button><button class="btn primary" type="button" data-ok>应用</button>',
      onMount: (root, close) => {
        const paint = () => { const b = root.querySelector('.ov-b'); b.innerHTML = body(); bindBtns(); };
        const bindBtns = () => {
          root.querySelectorAll('[data-fc]').forEach((b) => b.onclick = () => { draft.cal = b.dataset.fc || null; paint(); });
          root.querySelectorAll('[data-ft]').forEach((b) => b.onclick = () => { draft.tag = b.dataset.ft || null; paint(); });
        };
        bindBtns();
        root.querySelector('[data-c]').onclick = () => close(true);
        root.querySelector('[data-clear]').onclick = () => { close(); S.todoFilter = { cal: null, tag: null }; DS.persist(); DS.render(); };
        root.querySelector('[data-ok]').onclick = () => { close(); S.todoFilter = { cal: draft.cal, tag: draft.tag }; DS.persist(); DS.render(); };
      },
    });
    void anchor;
  };
})();

/* DaySpark R9.1 · Today — decision page, not a debt warehouse.
   Order: today's due → missed → overdue → done. Each active group caps at 3
   and expands in place; done never takes first-screen space. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ---------- shared todo row ---------- */
  DS.todoRowHTML = function (t, o) {
    o = o || {};
    const occ = o.date || null;
    /* U181: a series-level row (no concrete occurrence) has no single completion
       state. Showing today's check while the action asks "which one" is a lie;
       such a row stays neutral and opens the instance picker. */
    const seriesNoOcc = !!t.repeat && !occ;
    const done = o.done != null ? o.done : (seriesNoOcc ? false : DS.isDone(t, occ || undefined));
    const isSeries = !!t.repeat;
    const due = DS.dueChip(t, occ || (isSeries ? U.TODAY : null));
    /* U52: the list preferences are real switches, not decoration. Both the desktop
       Today list and the mobile list read the same values. */
    const pref = S.todoPref || {};
    const showCal = o.showCal !== false && pref.meta !== false;
    const showDue = pref.due !== false;
    let meta = showCal ? '<span class="cat"><span class="c"></span>' + esc(DS.calName(t.cal)) + '</span>' : '';
    const bits = [];
    if (isSeries) bits.push(esc(DS.repLabel(t.repeat).replace(/^每/, '每')));
    if (o.showAlloc !== false) {
      /* U82: an instance row must show ITS plan, not the earliest plan in the whole
         series. Only a series-level row (no occurrence) falls back to all plans. */
      const pool = occ ? DS.plansFor(t, occ) : (t.allocs || []);
      const a = pool.slice().sort((x, y) => x.date.localeCompare(y.date))[0];
      if (a) bits.push('已安排 ' + U.mdShort(a.date) + ' ' + a.start);
    }
    if (o.missed) bits.push('已遗漏 ' + o.missed);
    if (o.done && o.doneOn) bits.push('完成于 ' + U.mdShort(o.doneOn));
    if (bits.length) meta += (meta ? '<span class="sep">·</span>' : '') + bits.map((b) => '<span class="hiv">' + b + '</span>').join('<span class="sep">·</span>');
    const dueTxt = showDue && due ? '<span class="due' + (due.red ? ' red' : '') + '">' + esc(due.txt) + '</span>' : '';
    /* U137/U138: the surface date the user acted on is independent of the occurrence
       date. A missed instance belongs to today's page; a plain item completed while
       browsing a due date belongs to that date. */
    const viewDate = o.viewDate || null;
    return '<div class="row-wrap' + (done ? ' done-row' : '') + '" data-row="' + t.id + '"' + (occ ? ' data-occ="' + occ + '"' : '') + (viewDate ? ' data-view="' + viewDate + '"' : '') + (o.group ? ' data-group="' + o.group + '"' : '') + '>' +
      '<div class="row">' +
      '<button class="ck' + (done ? ' on' : '') + '" type="button" data-ck aria-label="' + (seriesNoOcc ? '选择要完成的实例' : (done ? '取消完成 ' : '完成 ') + esc(t.title)) + '">' + (done ? I('check', 9) : '') + '</button>' +
      '<button class="row-main" type="button" data-rowopen aria-label="打开 ' + esc(t.title) + '">' +
      '<span class="row-t">' + (t.priority === 3 ? '<span class="pflag">!</span> ' : '') + esc(t.title) + '</span>' +
      '<span class="row-m">' + meta + '</span></button>' +
      '<span class="row-side">' + dueTxt + '</span></div>' +
      '<div class="acts"><button type="button" data-arrange>' + I('squareCheck', 12) + '安排</button><button type="button" data-menu aria-label="更多">' + I('dots', 12) + '</button></div></div>';
  };

  DS.bindRows = function (root) {
    root.querySelectorAll('[data-row]').forEach((w) => {
      const id = w.dataset.row; const occ = w.dataset.occ || null; const grp = w.dataset.group || null;
      const view = w.dataset.view || null;
      const ck = w.querySelector('[data-ck]');
      /* U113/U114/U137/U138: the occurrence and the surface date travel separately */
      if (ck) ck.onclick = (e) => { e.stopPropagation(); DS.completeViaUI(id, occ, view || occ || U.TODAY, grp); };
      const open = w.querySelector('[data-rowopen]');
      if (open) open.onclick = () => DS.openTodoDetail(id, occ);
      const ar = w.querySelector('[data-arrange]');
      if (ar) ar.onclick = (e) => {
        /* S50: Today's context is today, never the series due */
        e.stopPropagation(); const t = DS.todo(id); if (t) DS.arrangeViaUI(t, occ, { date: U.TODAY });
      };
      const mn = w.querySelector('[data-menu]');
      if (mn) mn.onclick = (e) => {
        e.stopPropagation();
        const t = DS.todo(id);
        DS.menu(mn, [
          { label: '打开详情', icon: 'edit', fn: () => DS.openTodoDetail(id, occ) },
          { label: '安排到时间', icon: 'squareCheck', fn: () => DS.arrangeViaUI(t, occ) },
          { label: '移到回收站', icon: 'trash', danger: true, fn: () => DS.trashTodo(id) },
        ], t ? t.title : '');
      };
    });
  };

  /* ---------- group header with "还有 N 项" ---------- */
  const CAP = 3;
  function expanded(key) {
    S.exp = S.exp || {};
    return S.exp['today:' + key] !== undefined ? S.exp['today:' + key] : false;
  }
  function groupHead(key, label, n, opts) {
    opts = opts || {};
    const exp = expanded(key);
    const hidden = Math.max(0, n - CAP);
    return '<button class="grp" type="button" data-exp="today:' + key + '" aria-expanded="' + exp + '">' +
      I('chevR', 11) + '<span class="grp-t">' + label + '</span><span class="ct">' + n + '</span><span class="sp"></span>' +
      (!exp && hidden ? '<span class="more">还有 ' + hidden + ' 项 ' + I('chevD', 10) + '</span>' : '') + '</button>';
  }
  function capped(list, key, opts) {
    if (!expanded(key)) return list.slice(0, CAP);
    return list;
  }
  /* S14: a row just completed from today keeps its place for ~5s, drawn done,
     then rejoins the real groups when the window closes. */
  function pinnedRows(key, date) {
    return DS.recentDone(date === undefined ? U.TODAY : date).filter((r) => r.group === key).map((r) => ({ r, t: DS.todo(r.id) })).filter((x) => x.t);
  }
  function recentRow(x) {
    return DS.todoRowHTML(x.t, { date: x.r.occ || x.r.date || null, done: true, doneOn: x.r.occ || x.r.date || U.TODAY, showAlloc: false, group: x.r.group });
  }

  /* ---------- desktop ---------- */
  DS.todayDesktop = function () {
    const g = DS.todayGroups();
    const now = U.nowMin();
    const timed = DS.agenda(U.TODAY).filter((a) => !a.allDay);
    /* Now / next are judged on each item's real segment for TODAY, never its raw
       stored clock: a 23:00–次日 01:00 plan shows 23:00–24:00 today, and after
       midnight it belongs to the next day's segment (S11). */
    const segOf = (a) => DS.itemSeg(a, U.TODAY);
    const current = timed.find((a) => {
      const s = segOf(a);
      if (!s) return false;
      const end = a.kind === 'due' ? s.sMin : s.eMin;
      return s.sMin <= now && now < end;
    });
    const next = timed.find((a) => { const s = segOf(a); return s && s.sMin > now; });
    const uns = DS.unscheduled();
    const late = g.overdue.length;

    let left = '<div class="tasks" data-scroll-in>' + '<div class="zone">需要处理<span class="st">' + (g.dueToday.length ? g.dueToday.length + ' 项今天截止' : '') + '</span></div>';

    /* today / missed / overdue caps keep today's real work on the first screen */
    const pinToday = pinnedRows('today');
    left += groupHead('due', '今天截止', g.dueToday.length + pinToday.length, { open: true });
    left += pinToday.map(recentRow).join('');
    /* S13: a repeating row in 今天截止 is that day's real instance; complete it
       directly instead of asking again. A plain due row stays series-free. */
    left += capped(g.dueToday, 'due').map((t) => DS.todoRowHTML(t, t.repeat ? { date: U.TODAY, viewDate: U.TODAY, group: 'today' } : { viewDate: U.TODAY, group: 'today' })).join('');
    if (!g.dueToday.length && !pinToday.length) left += '<div class="note">今天没有截止的事项。空白是今天的一部分。</div>';

    const pinMissed = pinnedRows('missed');
    if (g.missed.length || pinMissed.length) {
      left += groupHead('missed', '遗漏的重复待办', g.missed.length + pinMissed.length);
      left += pinMissed.map(recentRow).join('');
      /* U138: a missed occurrence is completed from TODAY'S page, not from its own date */
      left += capped(g.missed, 'missed').map((m) => DS.todoRowHTML(m.todo, { date: m.date, viewDate: U.TODAY, missed: m.missed, group: 'missed' })).join('');
    }
    const pinOver = pinnedRows('overdue');
    if (g.overdue.length || pinOver.length) {
      left += groupHead('overdue', '已逾期', g.overdue.length + pinOver.length);
      left += pinOver.map(recentRow).join('');
      left += capped(g.overdue, 'overdue').map((t) => DS.todoRowHTML(t, t.repeat ? { date: U.TODAY, viewDate: U.TODAY, missed: 0, group: 'overdue' } : { viewDate: U.TODAY, missed: 0, group: 'overdue' })).join('');
    }
    /* U134: this list honours "显示已完成待办" like the mobile list already does.
       U136: the completed group excludes the row still pinned in its original group;
       U139: a repeating done row carries today's instance, so un-completing it acts
       on today instead of asking again. */
    const pinnedDone = (t) => DS.recentHas(t.id, t.repeat ? U.TODAY : null);
    const doneRows = g.done.filter((t) => !pinnedDone(t));
    if (S.showDone !== false && doneRows.length) {
      left += groupHead('done', '已完成', doneRows.length);
      if (expanded('done')) left += doneRows.map((t) => DS.todoRowHTML(t, { date: t.repeat ? U.TODAY : null, viewDate: U.TODAY, done: true, doneOn: t.doneAt || U.TODAY, showAlloc: false })).join('');
    }
    left += '<button class="weak" type="button" data-uns>' + I('layers', 13) + '<span>还有 <b>' + uns.length + '</b> 个未安排待办</span><span class="go">挑一件安排到今天 ' + I('arrowR', 12) + '</span></button>';
    left += '</div>';

    /* right: real timeline, independent scroll, no truncation */
    const ag = DS.agenda(U.TODAY);
    const allDay = ag.filter((a) => a.allDay);
    let right = '<div class="timecol" data-timecol>';
    if (allDay.length) {
      right += '<div class="allday"><span class="allday-label">全天</span><div class="allday-items">' + allDay.map((a) =>
        '<button class="allday-chip" type="button" data-ev="' + a.ev.id + '" data-evdate="' + (a.occDate || U.TODAY) + '" style="' + DS.catVars(a.ev.cal) + '">' + esc(a.ev.title) + '</button>').join('') + '</div></div>';
    }
    right += '<div class="tl" data-scroll-in-b>';
    if (current || next) {
      const a = current || next;
      const s = segOf(a);
      const calId = a.kind === 'event' ? a.ev.cal : a.todo.cal;
      const when = a.kind === 'event' ? (current ? '正在进行' : '接下来') + ' · ' + s.at + '–' + s.endTxt
        : a.kind === 'alloc' ? (current ? '正在进行' : '接下来') + ' · ' + s.at + '–' + s.endTxt + ' · 计划'
        : (current ? '现在截止' : '接下来') + ' · 截止 ' + s.at;
      /* Now opens the real object AND the real occurrence/plan it names (S12/S13) */
      const nowAttr = a.kind === 'event'
        ? 'data-now-obj="event" data-now-id="' + a.ev.id + '" data-now-occ="' + (a.occDate || '') + '"'
        : a.kind === 'alloc'
          ? 'data-now-obj="todo" data-now-id="' + a.todo.id + '" data-now-occ="' + (a.alloc.occDate || '') + '" data-now-alloc="' + a.alloc.id + '"'
          : 'data-now-obj="todo" data-now-id="' + a.todo.id + '" data-now-occ="' + U.TODAY + '"';
      right += '<button class="now-card slim" type="button" ' + nowAttr + ' style="' + DS.catVars(calId) + '">' +
        '<span class="k">' + I('clock', 11) + when + '</span><span class="n">' + esc(a.kind === 'event' ? a.ev.title : a.todo.title) + '</span>' +
        '<span class="m">' + esc(DS.calName(calId)) + ' · 现在 ' + U.clock(now) + '</span></button>';
    }
    if (!timed.length && !allDay.length) {
      right += '<div class="time-empty"><b>今天还没有安排</b>日程、计划执行和截止会按时间出现在这里。从左栏挑一件安排，或直接在下方创建。</div>' + '<div class="now-row"><span class="t">现在 ' + U.clock(now) + '</span><div></div><div class="line"></div></div>';
    } else {
      let inserted = false;
      ag.forEach((a) => {
        if (a.allDay) return;
        if (!inserted && U.mins(a.at) > now) { right += '<div class="now-row"><span class="t">现在 ' + U.clock(now) + '</span><div></div><div class="line"></div></div>'; inserted = true; }
        if (a.kind === 'event') {
          const seg = a.seg || DS.eventSegment(a.ev, U.TODAY);
          right += '<div class="tl-row"><span class="tl-time">' + a.at + '</span><span class="tl-rail"><span class="dot" style="--cat:' + DS.cat(a.ev.cal).col + '"></span></span>' +
            '<button class="tl-block event" type="button" style="' + DS.catVars(a.ev.cal) + '" data-ev="' + a.ev.id + '" data-evdate="' + (a.occDate || U.TODAY) + '">' +
            '<span class="bt">' + esc(a.ev.title) + '</span><span class="bm">' + a.at + '–' + (seg && seg.endMin >= 1440 ? '24:00' : (seg ? U.clock(seg.endMin) : U.clock(U.mins(a.ev.end.slice(11, 16))))) + ' · ' + esc(DS.calName(a.ev.cal)) + (a.ev.loc ? ' · ' + esc(a.ev.loc) : '') + '</span></button></div>';
        } else if (a.kind === 'alloc') {
          const done = DS.planDone(a.todo, a.alloc, U.TODAY);
          const s = a.seg || DS.allocSeg(a.alloc, U.TODAY);
          right += '<div class="tl-row"><span class="tl-time">' + s.start + '</span><span class="tl-rail"><span class="dot" style="--cat:' + DS.cat(a.todo.cal).col + '"></span></span>' +
            '<button class="tl-block alloc' + (done ? ' isdone' : '') + '" type="button" style="' + DS.catVars(a.todo.cal) + '" data-td="' + a.todo.id + '" data-tddate="' + U.TODAY + '" data-alloc="' + (a.alloc && a.alloc.id || '') + '" data-occ="' + (a.alloc && a.alloc.occDate || '') + '">' +
            '<span class="bt"><span class="sq"></span>' + esc(a.todo.title) + '</span><span class="bm">' + s.start + '–' + s.end + ' · <span class="plan">计划</span> · ' + esc(DS.calName(a.todo.cal)) + '</span></button></div>';
        } else {
          const over = DS.isOverdue(a.todo, U.TODAY);
          right += '<button class="tl-due' + (over ? ' red' : '') + '" type="button" data-td="' + a.todo.id + '" data-tddate="' + U.TODAY + '"><span class="tl-time">' + a.at + '</span>' +
            '<span class="tl-rail"><span class="line"></span><span class="glyph"></span></span><span class="tl-label"><b>' + esc(a.todo.title) + '</b><span class="scope">截止 · 不占时间轴</span></span></button>';
        }
      });
      if (!inserted) right += '<div class="now-row"><span class="t">现在 ' + U.clock(now) + '</span><div></div><div class="line"></div></div>';
    }
    right += '</div></div>';

    /* A01: Today opens a real Detail. Wide screens keep the decision page and add
       the detail pane beside it; narrow desktops get the formal detail page. */
    const bp = DS.bp();
    if (S.detail) {
      if (bp === 'narrow' || bp === 'mobile') {
        return '<div class="page detail-inline">' + DS.detailPage(() => DS.closeDetail()) + '</div>';
      }
    }

    /* At ≥1440 the decision page, the agenda and the inspector coexist; at
       1180–1439 the inspector replaces the agenda column, like the Todo master-
       detail split. */
    const detailRight = S.detail
      ? (bp === 'xwide'
        ? '<div class="t-main t-side">' + right + '</div><div class="t-main t-detailcol">' + DS.detailPane('wide') + '</div>'
        : '<div class="t-main t-side">' + DS.detailPane('') + '</div>')
      : '<div class="t-main t-side">' + right + '</div>';
    const detailLaid = !!S.detail;
    return '<div class="page"><div class="today' + (detailLaid ? ' has-detail' : '') + (detailLaid && bp === 'xwide' ? ' has-3col' : '') + '"><div class="t-main">' +
      '<div class="page-head"><div class="date-head"><h1>' + U.md(U.TODAY) + '</h1><span class="wd">周' + U.wd(U.TODAY) + '</span>' +
      '<span class="head-side"><span class="clock" data-clock>' + U.clock(now) + '</span><span class="dotsep">·</span><span>' + g.dueToday.length + ' 项今天截止</span>' + (late ? '<span class="dotsep">·</span><span class="warn">' + late + ' 项逾期</span>' : '') + '</span></div></div>' +
      left + '</div>' + detailRight + '</div>' +
      DS.composerBar('today') + '</div>';
  };

  DS.bindToday = function (root) {
    DS.bindRows(root);
    DS.bindComposerBar(root);
    if (S.detail) {
      const pane = root.querySelector('[data-detail-pane]');
      if (pane) DS.mountDetailPane(root);
      const page = root.querySelector('[data-detail-page]');
      if (page) DS.mountDetailPage(root);
    }
    root.querySelectorAll('[data-exp]').forEach((b) => b.onclick = () => {
      const k = b.dataset.exp; S.exp = S.exp || {};
      const cur = S.exp[k] !== undefined ? S.exp[k] : false;
      S.exp[k] = !cur; DS.persist(); DS.render();
    });
    root.querySelectorAll('[data-uns]').forEach((b) => b.onclick = () => DS.go('todo') || (S.todoMode = 'unscheduled', DS.render()));
    root.querySelectorAll('[data-now-obj]').forEach((b) => b.onclick = () => {
      const occ = b.dataset.nowOcc || null;
      if (b.dataset.nowObj === 'event') DS.openEventDetail(b.dataset.nowId, occ || U.TODAY);
      else DS.openTodoDetail(b.dataset.nowId, occ, b.dataset.nowAlloc || null);
    });
    root.querySelectorAll('[data-ev]').forEach((b) => b.onclick = () => DS.openEventDetail(b.dataset.ev, b.dataset.evdate));
    root.querySelectorAll('[data-td]').forEach((b) => b.onclick = () => DS.openTodoDetail(b.dataset.td, b.dataset.occ || b.dataset.tddate || null, b.dataset.alloc || null));
    /* restore scroll after re-render */
    if (S.pendingScroll) {
      const s = S.pendingScroll; S.pendingScroll = null;
      const l = root.querySelector('.tasks'); if (l) l.scrollTop = s.list || 0;
    }
  };

})();

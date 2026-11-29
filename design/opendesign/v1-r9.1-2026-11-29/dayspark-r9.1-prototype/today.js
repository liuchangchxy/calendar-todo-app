/* DaySpark R9.1 · Today — decision page, not a debt warehouse. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ---------- shared rows ---------- */
  DS.todoRowHTML = function (t, o) {
    o = o || {};
    const done = o.done != null ? o.done : DS.isDone(t);
    const isSeries = !!(t.repeat && t.repeat !== 'none');
    const date = o.date || null;
    const due = DS.dueChip(t, date || (isSeries ? U.TODAY : null));
    let meta = '<span class="cat">' + (o.showCal !== false ? '<span class="c"></span>' + esc(DS.calName(t.cal)) : '') + '</span>';
    const bits = [];
    if (isSeries) bits.push('每日'.replace('每日', t.repeat === 'daily' ? '每日' : t.repeat === 'weekly' ? '每周' : '每月'));
    if (o.showAlloc !== false) {
      const a = t.allocs && t.allocs[0];
      if (a) bits.push(U.mdShort(a.date) + ' ' + a.start + '–' + a.end + ' 已安排');
    }
    if (o.missed) bits.push('<span class="miss">已遗漏 ' + o.missed + '</span>');
    if (o.done && o.doneOn) bits.push('完成于 ' + U.mdShort(o.doneOn));
    if (bits.length) meta += '<span class="sep">·</span>' + bits.map((b) => '<span' + (b.includes('miss') ? '' : ' class="hiv"') + '>' + b + '</span>').join('<span class="sep">·</span>');
    const dueTxt = due ? '<span class="due' + (due.red ? ' red' : '') + '">' + esc(due.txt) + '</span>' : '';
    return '<div class="row-wrap' + (done ? ' done-row' : '') + '" data-row="' + t.id + '"' + (date ? ' data-occ="' + date + '"' : '') + '>' +
      '<div class="row" style="' + (done ? 'opacity:.75' : '') + '">' +
      '<button class="ck' + (done ? ' on' : '') + '" type="button" data-ck aria-label="' + (done ? '取消完成 ' : '完成 ') + esc(t.title) + '">' + (done ? I('check', 9) : '') + '</button>' +
      '<button class="row-main" type="button" data-open aria-label="打开 ' + esc(t.title) + '">' +
      '<span class="row-t">' + (t.priority === 3 ? '<span style="color:var(--err);font-weight:650">!</span> ' : '') + esc(t.title) + '</span>' +
      '<span class="row-m">' + meta + '</span></button>' +
      '<span class="row-side">' + dueTxt + '</span></div>' +
      '<div class="acts"><button type="button" data-arrange>' + I('squareCheck', 12) + '安排</button><button type="button" data-menu aria-label="更多">' + I('dots', 12) + '</button></div></div>';
  };

  DS.bindRows = function (root) {
    root.querySelectorAll('[data-row]').forEach((w) => {
      const id = w.dataset.row; const occ = w.dataset.occ || null;
      const ck = w.querySelector('[data-ck]');
      if (ck) ck.onclick = (e) => { e.stopPropagation(); DS.completeTodo(id, false, occ); };
      const open = w.querySelector('[data-open]');
      if (open) open.onclick = () => DS.openTodoDetail(id, occ);
      const ar = w.querySelector('[data-arrange]');
      if (ar) ar.onclick = (e) => { e.stopPropagation(); const t = DS.todo(id); if (t) DS.arrangeTodo(t); };
      const mn = w.querySelector('[data-menu]');
      if (mn) mn.onclick = (e) => {
        e.stopPropagation();
        const t = DS.todo(id);
        DS.menu(mn, [
          { label: '打开详情', icon: 'edit', fn: () => DS.openTodoDetail(id, occ) },
          { label: '安排到时间', icon: 'squareCheck', fn: () => DS.arrangeTodo(t) },
          { label: '移到回收站', icon: 'trash', danger: true, fn: () => DS.trashTodo(id) },
        ], t ? t.title : '');
      };
    });
  };

  /* group header with cap + expand */
  function groupHead(key, label, n, opts) {
    const expanded = S.todayExp && S.todayExp[key] !== undefined ? S.todayExp[key] : false;
    const more = opts && opts.more ? opts.more : 0;
    return '<button class="grp" type="button" data-exp="' + key + '" aria-expanded="' + expanded + '">' +
      I('chevR', 11) + '<span>' + label + '</span><span class="ct">' + n + '</span>' +
      (!expanded && more > 0 ? '<span class="more">还有 ' + more + ' 项 ' + I('chevR', 10) + '</span>' : '') + '</button>';
  }

  const CAP = 3;
  function capped(list, key) {
    const exp = S.todayExp && S.todayExp[key] !== undefined ? S.todayExp[key] : false;
    return exp ? list : list.slice(0, CAP);
  }

  /* ---------- desktop ---------- */
  DS.todayDesktop = function () {
    if (!S.todayExp) S.todayExp = {};
    const g = DS.todayGroups();
    const now = U.nowMin();
    const next = DS.agenda(U.TODAY).filter((a) => {
      if (a.allDay) return false;
      const end = a.kind === 'event' ? U.mins(a.ev.end.slice(11, 16)) : a.kind === 'alloc' ? U.mins(a.alloc.end) : U.mins(a.at);
      return end > now;
    })[0];
    const uns = DS.unscheduled();
    const lateCount = g.overdue.length;

    let left = '<div class="tasks" data-tasks>';
    if (now > 0 && next) {
      const when = next.allDay ? '全天' : next.kind === 'event' ? next.at + '–' + next.ev.end.slice(11, 16) : next.kind === 'alloc' ? next.at + '–' + next.alloc.end : '截止 ' + next.at;
      left += '<button class="now-card" type="button" data-now' + (next.kind === 'event' ? ' data-nowev="' + next.ev.id + '"' : ' data-nowtd="' + next.todo.id + '"') + '>' + '<span class="k">' + (U.mins(next.at) <= now && !next.allDay ? '正在进行' : '接下来') + '</span>' +
        '<span class="n">' + esc(next.kind === 'event' ? next.ev.title : next.todo.title) + '</span>' +
        '<span class="m">' + when + ' · ' + esc(DS.calName(next.kind === 'event' ? next.ev.cal : next.todo.cal)) + '</span></button>';
    }
    left += '<div class="zone" style="margin-top:4px">需要处理<span class="st"></span></div>';

    // overdue first only as a capped summary, so today's own work stays on screen
    if (g.overdue.length) {
      left += groupHead('overdue', '已逾期', g.overdue.length, { more: Math.max(0, g.overdue.length - CAP) });
      left += capped(g.overdue, 'overdue').map((t) => DS.todoRowHTML(t, { missed: 0 })).join('');
    }
    left += groupHead('due', '今天截止', g.dueToday.length, { more: Math.max(0, g.dueToday.length - CAP) });
    left += capped(g.dueToday, 'due').map((t) => DS.todoRowHTML(t)).join('');
    if (!g.dueToday.length) left += '<div class="note" style="padding:2px 4px 6px">今天没有截止的事项。空白是今天的一部分。</div>';
    if (g.missed.length) {
      left += groupHead('missed', '遗漏的重复待办', g.missed.length, { more: Math.max(0, g.missed.length - CAP) });
      left += capped(g.missed, 'missed').map((m) => DS.todoRowHTML(m.todo, { date: m.date, missed: 1 })).join('');
    }
    if (g.done.length) {
      left += groupHead('done', '已完成', g.done.length, {});
      if (S.todayExp.done) left += g.done.map((t) => DS.todoRowHTML(t, { done: true, doneOn: t.doneAt || U.TODAY, showAlloc: false })).join('');
    }
    left += '<button class="weak" type="button" data-uns><span>' + I('layers', 13) + '</span><span>还有 <b>' + uns.length + '</b> 个未安排待办</span><span class="go">挑一件安排到今天 ' + I('arrowR', 12) + '</span></button>';
    left += '</div>';

    // right: the real day, independent scroll, no 3-item truncation
    const ag = DS.agenda(U.TODAY);
    let right = '<div class="timecol" data-timecol><div class="tl">';
    const allDay = ag.filter((a) => a.allDay);
    if (allDay.length) right += '<div class="allday"><span class="allday-label">全天</span><div class="allday-items">' + allDay.map((a) =>
      '<button class="allday-chip" type="button" style="' + DS.catVars(a.ev.cal) + '" data-ev="' + a.ev.id + '" data-evdate="' + U.TODAY + '">' + esc(a.ev.title) + '</button>').join('') + '</div></div>';
    let nowInserted = false;
    const timed = ag.filter((a) => !a.allDay);
    if (!timed.length) {
      right += '<div class="time-empty"><b>今天还没有安排</b>日程、计划执行和截止会按时间出现在这里；从左栏挑一件安排，或直接在下方创建。</div>';
      right += '<div class="now-row"><span class="t">现在 ' + U.clock(now) + '</span><div></div><div class="line"></div></div>';
    } else {
      timed.forEach((a) => {
        if (!nowInserted && U.mins(a.at) > now) { right += '<div class="now-row"><span class="t">现在 ' + U.clock(now) + '</span><div></div><div class="line"></div></div>'; nowInserted = true; }
        if (a.kind === 'event') {
          right += '<div class="tl-row"><span class="tl-time">' + (a.ev.allDay ? '全天' : a.at) + '</span><span class="tl-rail"><span class="dot" style="--cat:' + DS.cat(a.ev.cal).col + '"></span></span>' +
            '<button class="tl-block event" type="button" style="' + DS.catVars(a.ev.cal) + '" data-ev="' + a.ev.id + '" data-evdate="' + U.TODAY + '">' +
            '<span class="bt">' + esc(a.ev.title) + '</span><span class="bm">' + a.at + '–' + a.ev.end.slice(11, 16) + ' · ' + esc(DS.calName(a.ev.cal)) + (a.ev.loc ? ' · ' + esc(a.ev.loc) : '') + '</span></button></div>';
        } else if (a.kind === 'alloc') {
          const done = DS.isDone(a.todo);
          right += '<div class="tl-row"><span class="tl-time">' + a.at + '</span><span class="tl-rail"><span class="dot" style="--cat:' + DS.cat(a.todo.cal).col + '"></span></span>' +
            '<button class="tl-block alloc" type="button" style="' + DS.catVars(a.todo.cal) + (done ? ';opacity:.62' : '') + '" data-td="' + a.todo.id + '" data-tddate="' + U.TODAY + '">' +
            '<span class="bt"><span class="sq"></span>' + esc(a.todo.title) + '</span><span class="bm">' + a.at + '–' + a.alloc.end + ' · <span class="plan">计划</span> · ' + esc(DS.calName(a.todo.cal)) + '</span></button></div>';
        } else {
          const over = a.todo.due.date < U.TODAY;
          right += '<button class="tl-due' + (over ? ' red' : '') + '" type="button" data-td="' + a.todo.id + '"><span class="tl-time">' + a.at + '</span>' +
            '<span class="tl-rail"><span class="line"></span><span class="glyph"></span></span><span class="tl-label"><b>' + esc(a.todo.title) + '</b><span class="scope">截止 · 不占时间轴</span></span></button>';
        }
      });
      if (!nowInserted) right += '<div class="now-row"><span class="t">现在 ' + U.clock(now) + '</span><div></div><div class="line"></div></div>';
    }
    right += '</div></div>';

    return '<div class="page"><div class="today"><div class="t-main">' +
      '<div class="page-head"><div class="date-head"><h1>' + U.md(U.TODAY) + '</h1><span class="wd">周' + U.wd(U.TODAY) + '</span></div>' +
      '<div class="head-side">' + (g.dueToday.length ? '' : '') + '现在 ' + U.clock(now) + ' · ' + g.dueToday.length + ' 项今天截止' + (lateCount ? ' · ' + lateCount + ' 项逾期' : '') + '</div></div>' +
      left + '</div>' + '<div class="t-main" style="border-left:0">' + right + '</div></div>' +
      DS.composerBar('today') + '</div>';
  };

  DS.bindToday = function (root) {
    DS.bindRows(root);
    DS.bindComposerBar(root);
    root.querySelectorAll('[data-exp]').forEach((b) => b.onclick = (e) => {
      const k = b.dataset.exp; S.todayExp = S.todayExp || {};
      const cur = S.todayExp[k] !== undefined ? S.todayExp[k] : false;
      S.todayExp[k] = !cur; DS.render();
    });
    root.querySelectorAll('[data-more]').forEach((b) => b.onclick = (e) => {
      e.stopPropagation(); S.todayExp = S.todayExp || {}; S.todayExp[b.dataset.more] = true; DS.render();
    });
    root.querySelectorAll('[data-uns]').forEach((b) => b.onclick = () => { S.view = 'todo'; S.todoMode = 'unscheduled'; DS.render(); });
    root.querySelectorAll('[data-now]').forEach((b) => b.onclick = () => {
      if (b.dataset.nowev) DS.openEventDetail(b.dataset.nowev, U.TODAY);
      else if (b.dataset.nowtd) DS.openTodoDetail(b.dataset.nowtd, U.TODAY);
    });
    root.querySelectorAll('[data-ev]').forEach((b) => b.onclick = () => DS.openEventDetail(b.dataset.ev, b.dataset.evdate));
    root.querySelectorAll('[data-td]').forEach((b) => b.onclick = () => DS.openTodoDetail(b.dataset.td, b.dataset.tddate || null));
  };
})();

/* DaySpark R9.1 · Calendar — Month / Week / Day; drag planning; right rail. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  const HOUR = 56; // px per hour
  const DAY0 = 7, DAY1 = 22; // visible band

  /* ---------- header ---------- */
  function head() {
    const views = [['month', '月'], ['week', '周'], ['day', '日']];
    const title = S.calView === 'month' ? DS.monthLabel(S.browse)
      : S.calView === 'week' ? (() => { const ws = U.weekStart(S.browse), we = U.addD(ws, 6); return U.mdShort(ws) + ' – ' + U.mdShort(we); })()
        : U.md(S.browse) + ' 周' + U.wd(S.browse);
    const hasHidden = S.calHidden.length;
    return '<div class="cal-head"><button class="iconbtn" type="button" data-prev aria-label="上一页">' + I('chevL', 15) + '</button>' +
      '<button class="cal-title" type="button" data-bp>' + title + ' ' + I('chevD', 11) + '</button>' +
      '<button class="iconbtn" type="button" data-next aria-label="下一页">' + I('chevR', 15) + '</button>' +
      '<button class="btn sm" type="button" data-today>今天</button>' +
      '<div class="ml"><span class="seg">' + views.map(([v, l]) => '<button type="button" data-view="' + v + '"' + (S.calView === v ? ' class="on"' : '') + '>' + l + '</button>').join('') + '</span>' +
      '<button class="btn sm" type="button" data-calfilter aria-label="显示日历">' + I('filter', 12) + '显示日历' + (hasHidden ? '（' + (DS.D.calendars.length - hasHidden) + '/' + DS.D.calendars.length + '）' : '') + '</button>' +
      (S.calView !== 'month' ? '<button class="btn sm" type="button" data-plan-toggle>' + I('squareCheck', 12) + '待安排 ' + DS.unscheduled().length + '</button>' : '') +
      '</div></div>';
  }

  /* ---------- calendar visibility picker (browse only) ---------- */
  DS.calFilter = function (anchor) {
    let temp = S.calHidden.slice();
    const paint = () => {
      const body = '<div style="display:flex;flex-direction:column;gap:1px">' + DS.D.calendars.map((c) =>
        '<button type="button" class="opt-row" data-h="' + c.id + '" style="border-bottom:1px solid var(--line2);padding:9px 2px;width:100%">' +
        '<span class="sw2" style="width:18px;height:18px"><i style="background:' + (DS.isDark() ? c.dcolor : c.color) + '"></i></span>' +
        '<span style="flex:1;text-align:left">' + esc(c.name) + (c.id === DS.D.defaultCal ? '<span class="def" style="margin-left:6px">默认</span>' : '') + '</span>' +
        '<span class="badge' + (!temp.includes(c.id) ? ' series' : '') + '">' + (!temp.includes(c.id) ? '隐藏' : '显示') + '</span></button>').join('') + '</div>' +
        '<div class="ok-note">只控制浏览可见性。不改变对象归属，也不影响新对象默认日历。</div>';
      const opts = {
        title: '显示日历', width: 340, body,
        foot: '<div class="sp"></div><button class="btn" type="button" data-c>取消</button><button class="btn primary" type="button" data-ok>应用</button>',
        onMount: (root, close) => {
          root.querySelectorAll('[data-h]').forEach((b) => b.onclick = () => {
            const id = b.dataset.h;
            temp = temp.includes(id) ? temp.filter((x) => x !== id) : temp.concat([id]);
            paint();
          });
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-ok]').onclick = () => { close(); S.calHidden = temp; DS.render(); };
        },
      };
      DS.dialog(opts);
    };
    paint();
  };

  /* ---------- month ---------- */
  function monthHTML() {
    const days = DS.monthDays(S.browse);
    const cur = S.browse.slice(0, 7);
    const wd = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return '<div class="month"><div class="mh">' + wd.map((w) => '<div>' + w + '</div>').join('') + '</div>' +
      '<div class="mg">' + days.map((d) => {
        const out = d.slice(0, 7) !== cur;
        const allBlocks = DS.blocksOn(d);
        const allDues = DS.D.todos.filter((t) => DS.dueDate(t) === d && DS.calVisible(t.cal));
        const evs = allBlocks.slice(0, 3);
        const dues = allDues.slice(0, Math.max(0, 4 - evs.length));
        const total = allBlocks.length + allDues.length;
        let items = evs.map((b) => {
          if (b.type === 'event') return '<button class="mcel ev" type="button" style="' + DS.catVars(b.cal) + '" data-ev="' + b.ref.id + '" data-evdate="' + d + '"><span style="display:none"></span>' + esc(b.title) + '</button>';
          return '<button class="mcel alloc" type="button" style="' + DS.catVars(b.cal) + '" data-td="' + b.ref.id + '" data-tddate="' + d + '"><span class="sq" style="border-color:' + DS.cat(b.cal).col + '"></span>' + b.start + ' ' + esc(b.title) + '</button>';
        }).join('');
        items += dues.map((t) => '<button class="mcel due' + (t.due.date < U.TODAY && !DS.isDone(t) ? ' red' : '') + (DS.isDone(t) ? ' done' : '') + '" type="button" data-td="' + t.id + '"><span class="dm"></span>截止 ' + esc(t.title) + '</button>').join('');
        if (total > evs.length + dues.length) items += '<span class="mc-more">+' + (total - evs.length - dues.length) + '</span>';
        return '<div class="mc' + (out ? ' out' : '') + (d === S.browse ? ' sel' : '') + (d === U.TODAY ? ' today' : '') + '" data-mday="' + d + '" role="button" tabindex="0" aria-label="' + U.ymd(d) + '">' +
          '<span class="mc-day"><span class="dn">' + (+d.slice(8)) + '</span></span><span class="evs">' + (out ? '' : items) + '</span></div>';
      }).join('') + '</div></div>';
  }

  function agendaPane() {
    const ag = DS.agenda(S.browse);
    return '<div class="agenda"><div class="ag-head"><div class="tt"><h2>' + U.md(S.browse) + '</h2><div class="sub">周' + U.wd(S.browse) + ' · ' + ag.length + ' 项</div></div>' +
      '<button class="btn sm" type="button" data-open-day>打开日视图</button></div>' +
      '<div class="ag-body">' + (ag.length ? ag.map((a) => {
        if (a.kind === 'event') return '<button class="ag-row" type="button" style="' + DS.catVars(a.ev.cal) + '" data-ev="' + a.ev.id + '" data-evdate="' + S.browse + '"><span class="t">' + (a.allDay ? '全天' : a.at) + '</span>' +
          '<span><span class="n">' + esc(a.ev.title) + '</span><span class="m"><span class="c"></span>' + (a.allDay ? '全天' : a.at + '–' + a.ev.end.slice(11, 16)) + ' · ' + esc(DS.calName(a.ev.cal)) + '</span></span></button>';
        if (a.kind === 'alloc') return '<button class="ag-row alloc' + (DS.isDone(a.todo) ? ' done' : '') + '" type="button" style="' + DS.catVars(a.todo.cal) + '" data-td="' + a.todo.id + '" data-tddate="' + S.browse + '"><span class="t">' + a.at + '</span>' +
          '<span><span class="n"><span class="sq"></span>' + esc(a.todo.title) + '</span><span class="m">' + a.at + '–' + a.alloc.end + ' · 计划执行</span></span></button>';
        const over = a.todo.due.date < U.TODAY;
        return '<button class="ag-row due' + (over ? ' red' : '') + '" type="button" data-td="' + a.todo.id + '" data-tddate="' + S.browse + '"><span class="t">' + a.at + '</span>' +
          '<span><span class="n">' + esc(a.todo.title) + '</span><span class="m">截止 · 不占时间轴</span></span></button>';
      }).join('') : '<div class="ag-empty">这天没有安排。单击其他日期只更新这份摘要；要进入时间网格，用「打开日视图」。</div>') + '</div></div>';
  }

  /* ---------- week / day grid ---------- */
  /* Assign overlapping blocks to side-by-side lanes so nothing is painted on top. */
  function layoutBlocks(blocks) {
    const items = blocks.map((b) => {
      const s = Math.max(DAY0 * 60, U.mins(b.start));
      const e = Math.min(DAY1 * 60, U.mins(b.end));
      return { b, s, e };
    }).filter((x) => x.e > x.s);
    items.sort((a, b) => a.s - b.s || b.e - a.e);
    const out = [];
    let cluster = [], clusterEnd = -1;
    const flush = () => {
      if (!cluster.length) return;
      const lanes = [];
      cluster.forEach((it) => {
        let li = lanes.findIndex((end) => end <= it.s);
        if (li < 0) { li = lanes.length; lanes.push(it.e); } else lanes[li] = it.e;
        it.lane = li;
      });
      const n = lanes.length;
      cluster.forEach((it) => { it.lanes = n; out.push(it); });
      cluster = [];
    };
    items.forEach((it) => {
      if (cluster.length && it.s >= clusterEnd) { flush(); clusterEnd = -1; }
      cluster.push(it); clusterEnd = Math.max(clusterEnd, it.e);
    });
    flush();
    return out;
  }

  function gridHTML(days, opts) {
    opts = opts || {};
    const colW = 100 / days.length;
    const nowTop = ((U.nowMin() / 60 - DAY0) * HOUR);
    const cols = days.map((d) => {
      const laid = layoutBlocks(DS.blocksOn(d));
      return '<div class="g-day" data-gday="' + d + '" style="' + DS.catVars('personal') + '">' +
        Array.from({ length: DAY1 - DAY0 + 1 }, (_, i) => '<div class="g-slot' + (i % 2 ? '' : ' dark') + '" style="top:' + ((DAY0 + i - DAY0) * HOUR) + 'px"></div>').join('') +
        laid.map(({ b, s, e, lane, lanes }) => {
          const top = ((s - DAY0 * 60) / 60) * HOUR;
          const h = Math.max(18, ((e - s) / 60) * HOUR - 2);
          const place = lanes > 1
            ? ';left:calc(' + (lane / lanes * 100).toFixed(4) + '% + 3px);width:calc(' + (100 / lanes).toFixed(4) + '% - 6px)'
            : ';left:3px;width:calc(100% - 6px)';
          if (b.type === 'event') {
            return '<button class="blk ev" type="button" draggable="' + (b.ref.repeat === 'none' ? 'true' : 'false') + '" style="' + DS.catVars(b.cal) + ';top:' + top + 'px;height:' + h + 'px' + place + '" data-ev="' + b.ref.id + '" data-blk="' + b.ref.id + '" data-evdate="' + d + '">' +
              '<span class="bt">' + esc(b.title) + '</span><span class="bm">' + b.start + (h > 34 ? '–' + b.end : '') + '</span>' +
              (b.ref.repeat !== 'none' ? '<span class="rz" style="display:none"></span>' : '<span class="rz" data-rz></span>') + '</button>';
          }
          const done = DS.isDone(b.ref);
          return '<button class="blk al" type="button" draggable="true" style="' + DS.catVars(b.cal) + ';top:' + top + 'px;height:' + h + 'px' + place + (done ? ';opacity:.6' : '') + '" data-alloc="' + b.alloc.id + '" data-tddrag="' + b.ref.id + '">' +
            '<span class="bt"><span class="sq"></span>' + esc(b.title) + '</span><span class="bm">' + (h > 34 ? '<span class="plan">计划</span> ' + b.start + '–' + b.end : b.start) + '</span><span class="rz" data-rz></span></button>';
        }).join('') +
        (opts.day && DS.dueMarkers(d).length ? (() => {
          const byTime = {};
          DS.dueMarkers(d).forEach((m) => { (byTime[m.time] = byTime[m.time] || []).push(m.todo.title); });
          return Object.keys(byTime).map((time) => {
            const top = ((U.mins(time) - DAY0 * 60) / 60) * HOUR;
            if (top < 0 || top > (DAY1 - DAY0) * HOUR) return '';
            return '<div class="g-due' + (d < U.TODAY ? ' red' : '') + '" style="top:' + top + 'px"><span class="lb">' + esc(byTime[time].join(' · ')) + '</span></div>';
          }).join('');
        })() : '') +
        (d === U.TODAY ? '<div class="g-now" style="top:' + Math.max(0, nowTop) + 'px"><span class="lb">' + U.clock(U.nowMin()) + '</span></div>' : '') +
        Array.from({ length: DAY1 - DAY0 }, (_, i) => '<div class="hit" data-slot="' + d + '" data-h="' + (DAY0 + i) + '" style="top:' + (i * HOUR) + 'px;height:' + HOUR + 'px"></div>').join('') +
        '</div>';
    }).join('');
    const headCols = days.map((d) => '<div class="g-col' + (d === U.TODAY ? ' today' : '') + (d === S.browse ? ' sel' : '') + '" data-ghead="' + d + '">' +
      '<span class="n">周' + U.wd(d) + '</span><span class="d">' + (+d.slice(8)) + '</span></div>').join('');
    const allDayRow = DS.allDayOn(days[0]) || DS.allDayOn(days[Math.min(1, days.length - 1)]) ? '' : '';
    const alldays = days.some((d) => DS.allDayOn(d).length)
      ? '<div class="g-allday"><div class="g-gut">全天</div><div class="g-cols" style="grid-template-columns:repeat(' + days.length + ',minmax(0,1fr))">' + days.map((d) =>
        '<div class="col">' + DS.allDayOn(d).map((e) => '<button class="g-ad" type="button" style="' + DS.catVars(e.cal) + '" data-ev="' + e.id + '" data-evdate="' + d + '">' + esc(e.title) + '</button>').join('') + '</div>').join('') + '</div></div>'
      : '';

    return '<div class="grid"><div class="g-head"><div class="g-gut"></div><div class="g-cols" style="grid-template-columns:repeat(' + days.length + ',minmax(0,1fr))">' + headCols + '</div></div>' + alldays +
      '<div class="g-scroll" data-gscroll><div class="g-time" style="height:' + ((DAY1 - DAY0) * HOUR + 12) + 'px">' +
      '<div class="g-hours">' + Array.from({ length: DAY1 - DAY0 }, (_, i) => '<div class="g-hour" style="top:' + (i * HOUR) + 'px"><b>' + U.pad(DAY0 + i) + ':00</b></div>').join('') + '</div>' +
      '<div class="g-body" style="grid-template-columns:repeat(' + days.length + ',minmax(0,1fr))">' + cols + '</div></div></div></div>';
  }

  /* ---------- planning sidebar ---------- */
  function planPane() {
    const list = DS.unscheduled();
    const groups = [
      ['逾期未安排', list.filter((t) => DS.isOverdue(t))],
      ['今天截止未安排', list.filter((t) => DS.isDueToday(t))],
      ['近期有截止', list.filter((t) => { if (t.repeat && t.repeat !== 'none') return false; const d = DS.dueDate(t); return d && d > U.TODAY && U.diffD(d, U.TODAY) <= 7; })],
      ['无截止', list.filter((t) => !DS.dueDate(t))],
    ];
    let html = '<div class="side side-plan"><div class="plan-h"><b>待安排</b><span class="ct">' + list.length + '</span><div class="sp" style="flex:1"></div>' +
      '<button class="x" type="button" data-plan-close aria-label="收起待安排">' + I('x', 12) + '</button></div><div class="plan-b">';
    groups.forEach(([label, arr]) => {
      if (!arr.length) return;
      const sorted = arr.slice().sort((a, b) => b.priority - a.priority);
      html += '<div class="plan-cap">' + label + '</div>' + sorted.map((t) => {
        const d = DS.dueDate(t); const over = d && d < U.TODAY;
        const recurring = t.repeat && t.repeat !== 'none';
        const meta = '<span class="c"></span>' + esc(DS.calName(t.cal)) + (recurring
          ? ' · ' + (t.repeat === 'daily' ? '每日' : t.repeat === 'weekly' ? '每周' : '每月') + (d && t.due.kind === 'datetime' ? ' ' + t.due.time : '')
          : d ? ' · <span' + (over ? ' class="p1"' : '') + '>' + (over ? '逾期 ' + U.mdShort(d) : U.mdShort(d) + ' 截止') + '</span>' : '');
        return '<div class="plan-row" data-planrow="' + t.id + '" draggable="true" style="' + DS.catVars(t.cal) + '">' + I('grip', 11) +
          '<button class="txt" type="button" data-td="' + t.id + '"><span class="t">' + esc(t.title) + '</span><span class="m">' + meta + '</span></button>' +
          '<button class="add" type="button" data-arrange="' + t.id + '" aria-label="安排 ' + esc(t.title) + '">' + I('plus', 13) + '</button></div>';
      }).join('');
    });
    if (!list.length) html += '<div class="plan-empty">所有待办都已有计划执行时间。空白的一天也是安排的一部分。</div>';
    html += '<div class="ok-note" style="padding:14px 8px 4px;margin:0">拖到时间网格会创建计划执行；点 ＋ 打开带 Apply 的时段编辑器。</div>';
    html += '</div></div>';
    return html;
  }

  /* ---------- inspector (right rail shared with planning at >=1440) ---------- */
  function inspector() { return DS.detailPane(''); }

  DS.calendarDesktop = function () {
    const bp = DS.bp();
    const days = S.calView === 'week' ? DS.weekDays(S.browse) : [S.browse];
    let main = '';
    if (S.calView === 'month') main = monthHTML();
    else main = gridHTML(days, { day: S.calView === 'day' });
    const showPlan = S.calView !== 'month' && !S.detail && S.planOpen && (bp === 'wide' || bp === 'xwide');
    const showAgenda = S.calView === 'month' && !S.detail;
    const right = S.detail ? inspector() : showPlan ? planPane() : '';
    return '<div class="page">' + head() + '<div class="cal-body"><div class="cal-main">' + main + '</div>' +
      (showAgenda ? agendaPane() : '') + right + '</div>' + DS.composerBar('calendar') + '</div>';
  };

  /* ---------- binding ---------- */
  DS.bindCalendar = function (root) {
    DS.bindComposerBar(root);
    DS.mountDetailPane(root);
    const bp = DS.bp();
    const step = (dir) => {
      if (S.calView === 'month') { const d = U.parseISO(S.browse); d.setMonth(d.getMonth() + dir); S.browse = U.isoOf(d); }
      else if (S.calView === 'week') S.browse = U.addD(S.browse, 7 * dir);
      else S.browse = U.addD(S.browse, dir);
      DS.render();
    };
    root.querySelectorAll('[data-prev]').forEach((b) => b.onclick = () => step(-1));
    root.querySelectorAll('[data-next]').forEach((b) => b.onclick = () => step(1));
    root.querySelectorAll('[data-today]').forEach((b) => b.onclick = () => { S.browse = U.TODAY; DS.render(); });
    root.querySelectorAll('[data-view]').forEach((b) => b.onclick = () => { S.calView = b.dataset.view; DS.render(); });
    root.querySelectorAll('[data-bp]').forEach((b) => b.onclick = () => DS.browsePicker(b));
    root.querySelectorAll('[data-calfilter]').forEach((b) => b.onclick = () => DS.calFilter(b));
    root.querySelectorAll('[data-plan-toggle]').forEach((b) => b.onclick = () => {
      if (bp === 'narrow') {
        if (S.detail) S.detail = null;
        openPlanOverlay();
      } else { S.detail = null; S.planOpen = !S.planOpen; DS.render(); }
    });
    root.querySelectorAll('[data-plan-close]').forEach((b) => b.onclick = () => { S.planOpen = false; DS.render(); });

    // month: one click only moves browse + agenda, never enters day
    root.querySelectorAll('[data-mday]').forEach((cell) => cell.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); if (!e.target.closest('[data-ev],[data-td]')) { S.browse = cell.dataset.mday; if (S.detail) S.detail = null; DS.render(); } }
    }));
    root.querySelectorAll('[data-mday]').forEach((cell) => cell.onclick = (e) => {
      if (e.target.closest('[data-ev],[data-td]')) return;
      const d = cell.dataset.mday;
      S.browse = d;
      if (S.detail) S.detail = null;
      DS.render();
    });
    root.querySelectorAll('[data-mday]').forEach((cell) => cell.addEventListener('dblclick', (e) => {
      if (e.target.closest('[data-ev],[data-td]')) return;
      S.browse = cell.dataset.mday; S.calView = 'day'; DS.render();
    }));
    root.querySelectorAll('[data-open-day]').forEach((b) => b.onclick = () => { S.calView = 'day'; if (S.detail) S.detail = null; DS.render(); });
    root.querySelectorAll('[data-ghead]').forEach((b) => b.onclick = () => { S.browse = b.dataset.ghead; if (S.calView !== 'day') S.calView = 'day'; DS.render(); });

    root.querySelectorAll('[data-ev]').forEach((b) => b.onclick = (e) => {
      e.stopPropagation();
      if (b.dataset.dragskip) return;
      DS.openEventDetail(b.dataset.ev, b.dataset.evdate);
    });
    root.querySelectorAll('[data-td]').forEach((b) => b.onclick = (e) => { e.stopPropagation(); DS.openTodoDetail(b.dataset.td, b.dataset.tddate || null); });
    root.querySelectorAll('[data-arrange]').forEach((b) => b.onclick = (e) => { e.stopPropagation(); const t = DS.todo(b.dataset.arrange); if (t) DS.arrangeTodo(t, { date: S.browse }); });

    bindSlots(root);
    bindDrag(root);

    root.querySelectorAll('[data-planrow]').forEach((row) => {
      row.addEventListener('dragstart', (e) => {
        e.dataTransfer.setData('text/plain', JSON.stringify({ kind: 'todo', id: row.dataset.planrow }));
        e.dataTransfer.effectAllowed = 'copy';
        const ghost = document.createElement('div');
        ghost.className = 'drag-ghost'; ghost.innerHTML = esc(DS.todo(row.dataset.planrow).title) + '<span class="plan">拖到时间槽 · 只新增计划执行</span>';
        document.body.appendChild(ghost);
        e.dataTransfer.setDragImage(ghost, 10, 10);
        setTimeout(() => ghost.remove(), 0);
      });
    });
    // auto-scroll the grid to now / working hours once per calendar render
    const sc = root.querySelector('[data-gscroll]');
    if (sc && !S._gridScrolled) {
      const target = Math.max(0, Math.floor(U.nowMin() / 60 - DAY0 - 1) * HOUR + 14);
      sc.scrollTop = S.browse === U.TODAY ? target : (9 - DAY0) * HOUR + 14;
      S._gridScrolled = true;
    }
  };

  function openPlanOverlay() {
    const list = DS.unscheduled();
    const body = '<div class="plan-b" style="padding:0 0 8px">' + (list.length ? list.map((t) => {
      const d = DS.dueDate(t);
      return '<div class="plan-row" style="' + DS.catVars(t.cal) + ';cursor:default">' +
        '<button class="txt" type="button" data-td="' + t.id + '"><span class="t">' + esc(t.title) + '</span><span class="m"><span class="c"></span>' + esc(DS.calName(t.cal)) + (d ? ' · ' + (d < U.TODAY ? '逾期 ' : '') + U.mdShort(d) : '') + '</span></button>' +
        '<button class="add" type="button" data-ar="' + t.id + '">' + I('plus', 13) + '</button></div>';
    }).join('') : '<div class="plan-empty">全部待办都已安排。</div>') + '</div>';
    DS.dialog({ title: '待安排 · ' + list.length + ' 项', width: 320, height: 520, body, onMount: (root, close) => {
      root.querySelectorAll('[data-td]').forEach((b) => b.onclick = () => { close(); DS.openTodoDetail(b.dataset.td); });
      root.querySelectorAll('[data-ar]').forEach((b) => b.onclick = () => { close(); DS.arrangeTodo(DS.todo(b.dataset.ar), { date: S.browse }); });
    } });
  }

  /* empty slot: pick Event / Todo+Allocation / existing todo */
  function bindSlots(root) {
    root.querySelectorAll('[data-slot]').forEach((slot) => {
      slot.addEventListener('click', () => {
        const d = slot.dataset.slot, h = +slot.dataset.h;
        openSlot(d, U.clock(h * 60), U.clock(h * 60 + 60));
      });
      slot.addEventListener('dragover', (e) => { e.preventDefault(); e.dataTransfer.dropEffect = 'copy'; slot.style.background = 'color-mix(in oklab, var(--ink) 8%, transparent)'; });
      slot.addEventListener('dragleave', () => { slot.style.background = ''; });
      slot.addEventListener('drop', (e) => {
        e.preventDefault(); slot.style.background = '';
        let payload; try { payload = JSON.parse(e.dataTransfer.getData('text/plain')); } catch { return; }
        const h = +slot.dataset.h;
        if (payload.kind === 'todo') {
          const t = DS.todo(payload.id); if (!t) return;
          const a = { id: DS.uid('a'), date: slot.dataset.slot, start: U.clock(h * 60), end: U.clock(h * 60 + 60) };
          t.allocs = (t.allocs || []).filter((x) => x.date < U.TODAY); t.allocs.push(a);
          DS.persist(); DS.render();
          DS.toast('已安排「' + t.title + '」' + U.mdShort(a.date) + ' ' + a.start + '–' + a.end + '（截止未改）', '撤销', () => {
            t.allocs = t.allocs.filter((x) => x.id !== a.id); DS.persist(); DS.render();
          });
        } else if (payload.kind === 'alloc') {
          const t = DS.todo(payload.id);
          if (!t) return;
          const a = t.allocs.find((x) => x.id === payload.aid);
          if (a) {
            const dur = Math.max(30, U.mins(a.end) - U.mins(a.start));
            a.date = slot.dataset.slot; a.start = U.clock(h * 60); a.end = U.clock(h * 60 + dur);
            DS.persist(); DS.render();
            DS.toast('已移动计划执行到 ' + a.start + '–' + a.end, '撤销', () => { a.date = payload.date; a.start = payload.start; a.end = payload.end; DS.persist(); DS.render(); });
          }
        } else if (payload.kind === 'event') {
          const ev = DS.ev(payload.id); if (!ev || ev.repeat !== 'none') return;
          const dur = U.mins(ev.end.slice(11, 16)) - U.mins(ev.start.slice(11, 16));
          const before = { start: ev.start, end: ev.end };
          ev.start = slot.dataset.slot + 'T' + U.clock(h * 60);
          ev.end = slot.dataset.slot + 'T' + U.clock(h * 60 + Math.max(30, dur));
          DS.persist(); DS.render();
          DS.toast('已移动日程到 ' + U.mdShort(slot.dataset.slot) + ' ' + U.clock(h * 60), '撤销', () => { ev.start = before.start; ev.end = before.end; DS.persist(); DS.render(); });
        }
      });
    });
  }
  function specialDur(a) { return Math.max(30, U.mins(a.end) - U.mins(a.start)); }

  function openSlot(d, st, en) {
    const menu = '<div class="mmenu" style="position:relative;left:auto;right:auto;bottom:auto;box-shadow:none;border:1px solid var(--border);border-radius:8px;margin-bottom:10px">' +
      '<button type="button" data-a="ev">' + I('calendar', 15) + '新建日程 <span style="margin-left:auto;font-size:11px;color:var(--muted)">' + st + '–' + en + '</span></button>' +
      '<button type="button" data-a="td">' + I('squareCheck', 15) + '新建待办并安排在这里</button>' +
      '<button type="button" data-a="pick">' + I('layers', 15) + '安排已有待办</button></div>';
    DS.dialog({
      title: U.md(d) + ' · ' + st + ' 空档', width: 340,
      body: menu + '<div class="ok-note" style="margin-top:0">新建待办并安排在这里只产生计划执行，不自动添加截止。</div>',
      onMount: (root, close) => {
        root.querySelector('[data-a="ev"]').onclick = () => {
          close();
          DS.openComposer('event', 'calendar-open', { event: { date: d, start: st, end: en, allDay: false, loc: '', repeat: 'none' }, cal: DS.D.defaultCal, open: true, origin: 'calendar' });
        };
        root.querySelector('[data-a="td"]').onclick = () => {
          close();
          const draft = DS.newDraft('todo', 'calendar');
          draft.todo.alloc = { id: DS.uid('a'), date: d, start: st, end: en };
          S.composer = draft; S.composer.open = true; DS.render();
          const host = document.querySelector('.cbar');
          if (host) { const el = document.getElementById('cmp-input'); if (el) el.focus(); }
        };
        root.querySelector('[data-a="pick"]').onclick = () => {
          close(); DS.pickTodoForSlot(d, st, en);
        };
      },
    });
  }

  DS.pickTodoForSlot = function (d, st, en) {
    const list = DS.unscheduled();
    DS.dialog({
      title: '安排已有待办', width: 380,
      body: '<div class="quick" style="margin-bottom:8px"><span style="font-size:11px;color:var(--muted)">时段 ' + st + '–' + en + ' · ' + U.mdShort(d) + '</span></div>' +
        (list.length ? list.map((t) => '<button type="button" data-p="' + t.id + '" class="opt-row" style="width:100%;border-bottom:1px solid var(--line2)">' +
          '<span class="c" style="width:6px;height:6px;border-radius:50%;background:' + DS.cat(t.cal).col + '"></span><span style="flex:1;text-align:left;font-size:12.5px">' + esc(t.title) + '</span>' +
          '<span style="font-size:10.5px;color:var(--muted)">' + esc(DS.calName(t.cal)) + '</span></button>').join('') : '<div class="note">没有未安排待办。</div>') +
        '<div class="ok-note">只新增计划执行；原待办的截止、日历、优先级、重复都不变。</div>',
      onMount: (root, close) => {
        root.querySelectorAll('[data-p]').forEach((b) => b.onclick = () => {
          close(); const t = DS.todo(b.dataset.p);
          const a = { id: DS.uid('a'), date: d, start: st, end: en };
          t.allocs = (t.allocs || []).filter((x) => x.date < U.TODAY); t.allocs.push(a); DS.persist(); DS.render();
          DS.toast('已为「' + t.title + '」安排 ' + U.mdShort(d) + ' ' + st + '–' + en, '撤销', () => { t.allocs = t.allocs.filter((x) => x.id !== a.id); DS.persist(); DS.render(); });
        });
      },
    });
  };

  /* ---------- drag: existing blocks + resize ---------- */
  function bindDrag(root) {
    root.querySelectorAll('.blk.ev[draggable="true"]').forEach((blk) => {
      blk.addEventListener('dragstart', (e) => {
        e.stopPropagation();
        e.dataTransfer.setData('text/plain', JSON.stringify({ kind: 'event', id: blk.dataset.ev, date: blk.dataset.evdate }));
        e.dataTransfer.effectAllowed = 'move';
        blk.classList.add('dragging');
      });
      blk.addEventListener('dragend', () => blk.classList.remove('dragging'));
    });
    root.querySelectorAll('[data-tddrag]').forEach((blk) => {
      const tid = blk.dataset.tddrag;
      const aid = blk.dataset.alloc;
      blk.addEventListener('dragstart', (e) => {
        e.stopPropagation();
        const at = DS.todo(tid);
        const aa = at ? at.allocs.find((x) => x.id === aid) : null;
        e.dataTransfer.setData('text/plain', JSON.stringify({ kind: 'alloc', id: tid, aid, date: aa ? aa.date : null, start: aa ? aa.start : null, end: aa ? aa.end : null }));
        e.dataTransfer.effectAllowed = 'move';
        blk.classList.add('dragging');
      });
      blk.addEventListener('dragend', () => blk.classList.remove('dragging'));
    });
    // resize a timed event by dragging its bottom handle
    root.querySelectorAll('.blk.ev[draggable="true"] [data-rz]').forEach((rz) => {
      let startY = 0, startEnd = 0, blk = null, moved = false;
      rz.addEventListener('mousedown', (e) => {
        e.preventDefault(); e.stopPropagation();
        blk = rz.closest('.blk.ev');
        const ev = DS.ev(blk.dataset.ev);
        startY = e.clientY; startEnd = U.mins(ev.end.slice(11, 16)); moved = false;
        const day = ev.end.slice(0, 10);
        const mm = (m) => {
          const d = Math.round(((m.clientY - startY) / HOUR) * 4) * 15;
          if (Math.abs(m.clientY - startY) > 2) moved = true;
          const end = Math.max(U.mins(ev.start.slice(11, 16)) + 15, startEnd + d);
          ev.end = day + 'T' + U.clock(end);
          blk.style.height = Math.max(18, ((end - U.mins(ev.start.slice(11, 16))) / 60) * HOUR - 2) + 'px';
        };
        const mu = () => { document.removeEventListener('mousemove', mm); document.removeEventListener('mouseup', mu); if (moved) { DS.persist(); DS.render(); } };
        document.addEventListener('mousemove', mm); document.addEventListener('mouseup', mu);
      });
    });

    // resize existing allocation by dragging its bottom handle
    root.querySelectorAll('[data-tddrag] [data-rz]').forEach((rz) => {
      let startY = 0, startEnd = null, blk = null, day = null, moved = false;
      rz.addEventListener('mousedown', (e) => {
        e.preventDefault(); e.stopPropagation();
        blk = rz.closest('[data-tddrag]'); day = blk.closest('[data-gday]').dataset.gday;
        const t = DS.todo(blk.dataset.tddrag); const a = t.allocs.find((x) => x.id === blk.dataset.alloc);
        startY = e.clientY; startEnd = U.mins(a.end); moved = false;
        const mm = (ev) => {
          const d = Math.round(((ev.clientY - startY) / HOUR) * 4) * 15;
          if (Math.abs(ev.clientY - startY) > 2) moved = true;
          a.end = U.clock(Math.max(U.mins(a.start) + 15, (startEnd + d))); blk.style.height = Math.max(18, ((U.mins(a.end) - U.mins(a.start)) / 60) * HOUR - 2) + 'px';
        };
        const mu = () => {
          document.removeEventListener('mousemove', mm); document.removeEventListener('mouseup', mu);
          if (moved) { DS.persist(); DS.render(); }
        };
        document.addEventListener('mousemove', mm); document.addEventListener('mouseup', mu);
      });
    });
  }

  /* drop handler for day columns (drag from planning rail onto a day column body) */
  DS.bindCalendarOverlayDrops = function () {};
})();

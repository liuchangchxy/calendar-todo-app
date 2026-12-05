/* DaySpark R9.1 · Calendar — Month / Week / Day; drag planning; shared right rail.
   24h grid, cross-day segments, Overlap lanes, Due markers as objects. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  const HOUR = 52;      // px per hour
  const DAY0 = 0, DAY1 = 24; // full day band

  /* ---------- header ---------- */
  function head() {
    const views = [['month', '月'], ['week', '周'], ['day', '日']];
    const title = S.calView === 'month' ? DS.monthLabel(S.browse)
      : S.calView === 'week' ? (() => { const ws = U.weekStart(S.browse); return U.mdShort(ws) + ' – ' + U.mdShort(U.addD(ws, 6)); })()
        : U.md(S.browse) + ' 周' + U.wd(S.browse);
    const visN = DS.D.calendars.length - S.calHidden.length;
    return '<div class="cal-head"><div class="cal-nav"><button class="iconbtn" type="button" data-prev aria-label="上一页">' + I('chevL', 15) + '</button>' +
      '<button class="cal-title" type="button" data-bp>' + esc(title) + I('chevD', 11) + '</button>' +
      '<button class="iconbtn" type="button" data-next aria-label="下一页">' + I('chevR', 15) + '</button>' +
      '<button class="btn sm" type="button" data-today>今天</button></div>' +
      '<div class="ml"><span class="seg" role="tablist">' + views.map(([v, l]) => '<button type="button" role="tab" aria-selected="' + (S.calView === v) + '" data-view="' + v + '"' + (S.calView === v ? ' class="on"' : '') + '>' + l + '</button>').join('') + '</span>' +
      '<button class="btn sm" type="button" data-calfilter aria-label="显示日历">' + I('filter', 12) + '日历 ' + visN + '/' + DS.D.calendars.length + '</button>' +
      (S.calView !== 'month' ? '<button class="btn sm" type="button" data-plan-toggle>' + I('squareCheck', 12) + '待安排 ' + DS.unscheduled().length + '</button>' : '') +
      '</div></div>';
  }

  /* ---------- calendar visibility (browse only) ---------- */
  function calFilter() {
    let temp = S.calHidden.slice();
    const paint = () => {
      DS.dialog({
        title: '显示日历', width: 350,
        body: '<div class="cal-list">' + DS.D.calendars.map((c) =>
          '<button type="button" data-h="' + c.id + '" class="cal-item' + (!temp.includes(c.id) ? ' on' : '') + '">' +
          '<span class="sw2"><i style="background:' + (DS.isDark() ? c.dcolor : c.color) + '"></i></span>' +
          '<span class="n">' + esc(c.name) + '</span>' + (c.id === DS.D.defaultCal ? '<span class="def">默认</span>' : '') +
          '<span class="badge' + (temp.includes(c.id) ? ' series' : '') + '">' + (temp.includes(c.id) ? '隐藏' : '显示') + '</span></button>').join('') + '</div>' +
          '<div class="ok-note">只控制浏览可见性；不改对象归属，也不影响新对象默认日历。</div>',
        foot: '<div class="sp"></div><button class="btn" type="button" data-c>取消</button><button class="btn primary" type="button" data-ok>应用</button>',
        onMount: (root, close) => {
          root.querySelectorAll('[data-h]').forEach((b) => b.onclick = () => {
            const id = b.dataset.h;
            temp = temp.includes(id) ? temp.filter((x) => x !== id) : temp.concat([id]);
            paint();
          });
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-ok]').onclick = () => { close(); S.calHidden = temp; DS.persist(); DS.render(); };
        },
      });
    };
    paint();
  }

  /* ---------- month ---------- */
  function monthHTML() {
    const days = DS.monthDays(S.browse);
    const cur = S.browse.slice(0, 7);
    return '<div class="month"><div class="mh">' + ['周一', '周二', '周三', '周四', '周五', '周六', '周日'].map((w) => '<div>' + w + '</div>').join('') + '</div>' +
      '<div class="mg">' + days.map((d) => {
        const out = d.slice(0, 7) !== cur;
        const blocks = DS.blocksOn(d);
        /* U194: all-day instances are real content in the Month cell too. They are
           kept out of the timed grid (blocksOn) on purpose. */
        const alldays = DS.allDayInstancesOn(d);
        /* Due is a property of the todo, not of the browse date: month cells mark
           only timed blocks. Due lives in the agenda and the Day/Week rails (E05). */
        const total = blocks.length + alldays.length;
        const shownAll = alldays.slice(0, 3);
        const shownBlocks = blocks.slice(0, Math.max(0, 3 - shownAll.length));
        let items = shownAll.map(({ ev, occStart }) =>
          '<button class="mcel ev" type="button" style="' + DS.catVars(ev.cal) + '" data-ev="' + ev.id + '" data-evdate="' + (occStart || d) + '">' + esc(ev.title) + '</button>').join('') +
          shownBlocks.map((b) => b.type === 'event'
          ? '<button class="mcel ev" type="button" style="' + DS.catVars(b.cal) + '" data-ev="' + b.ref.id + '" data-evdate="' + ((b.occStart) || d) + '">' + esc(b.title) + '</button>'
          : '<button class="mcel alloc" type="button" style="' + DS.catVars(b.cal) + '" data-td="' + b.ref.id + '" data-tddate="' + d + '" data-alloc="' + (b.alloc && b.alloc.id || '') + '" data-occ="' + (b.alloc && b.alloc.occDate || '') + '"><span class="sq"></span>' + b.start + ' ' + esc(b.title) + '</button>').join('');
        if (total > 3) items += '<span class="mc-more">+' + (total - 3) + '</span>';
        return '<div class="mc' + (out ? ' out' : '') + (d === S.browse ? ' sel' : '') + (d === U.TODAY ? ' today' : '') + '" data-mday="' + d + '" role="button" tabindex="0" aria-label="' + U.ymd(d) + '">' +
          '<span class="dn">' + (+d.slice(8)) + '</span>' +
          '<span class="evs">' + (out ? '' : items) + '</span></div>';
      }).join('') + '</div></div>';
  }

  /* ---------- agenda (right pane in Month) ---------- */
  function agendaPane() {
    const ag = DS.agenda(S.browse);
    return '<div class="agenda"><div class="ag-h"><b>' + U.md(S.browse) + '</b><span class="wd">周' + U.wd(S.browse) + '</span><div class="sp"></div>' +
      '<button class="btn sm" type="button" data-dayview>日视图 ' + I('chevR', 11) + '</button></div>' +
      '<div class="ag-scroll" data-agscroll>' + (ag.length ? ag.map((a) => {
        if (a.kind === 'event') return '<button class="ag-row" type="button" style="' + DS.catVars(a.ev.cal) + '" data-ev="' + a.ev.id + '" data-evdate="' + (a.occDate || S.browse) + '"><span class="t">' + (a.allDay ? '全天' : a.at) + '</span>' +
          '<span class="c"><span class="n">' + esc(a.ev.title) + '</span><span class="m"><span class="sw"></span>' + (a.allDay ? '全天' : a.at + '–' + (a.seg && a.seg.endMin >= 1440 ? '24:00' : a.ev.end.slice(11, 16))) + ' · ' + esc(DS.calName(a.ev.cal)) + '</span></span></button>';
        if (a.kind === 'alloc') return '<button class="ag-row alloc' + (DS.planDone(a.todo, a.alloc, S.browse) ? ' done' : '') + '" type="button" style="' + DS.catVars(a.todo.cal) + '" data-td="' + a.todo.id + '" data-tddate="' + S.browse + '" data-alloc="' + (a.alloc && a.alloc.id || '') + '" data-occ="' + (a.alloc && a.alloc.occDate || '') + '"><span class="t">' + a.at + '</span>' +
          '<span class="c"><span class="n"><span class="sq"></span>' + esc(a.todo.title) + '</span><span class="m">' + a.at + '–' + (a.seg ? a.seg.end : (U.mins(a.alloc.end) <= U.mins(a.alloc.start) ? '24:00' : a.alloc.end)) + ' · 计划执行</span></span></button>';
        return '<button class="ag-row due' + (DS.isOverdue(a.todo, S.browse) ? ' red' : '') + '" type="button" data-td="' + a.todo.id + '" data-tddate="' + S.browse + '"><span class="t">' + a.at + '</span>' +
          '<span class="c"><span class="n">' + esc(a.todo.title) + '</span><span class="m">截止 · 不占时间轴</span></span></button>';
      }).join('') : '<div class="ag-empty">这天没有安排。单击日期只更新这份摘要；要进入时间网格，点「日视图」或双击日期格。</div>') + '</div></div>';
  }

  /* ---------- overlap lanes ---------- */
  function layout(blocks) {
    const items = blocks.filter((b) => b.eMin > b.sMin).map((b) => ({ b, s: b.sMin, e: b.eMin })).sort((a, b) => a.s - b.s || b.e - a.e);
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
      cluster = []; clusterEnd = -1;
    };
    items.forEach((it) => {
      if (cluster.length && it.s >= clusterEnd) flush();
      cluster.push(it); clusterEnd = Math.max(clusterEnd, it.e);
    });
    flush();
    return out;
  }

  /* ---------- time grid ---------- */
  function gridHTML(days, opts) {
    opts = opts || {};
    const nowMin = U.nowMin();
    const nowTop = (nowMin / 60) * HOUR;
    const cols = days.map((d) => {
      const laid = layout(DS.blocksOn(d));
      const dues = DS.dueMarkers(d);
      return '<div class="g-day" data-gday="' + d + '">' +
        Array.from({ length: 25 }, (_, i) => '<div class="g-line" style="top:' + (i * HOUR) + 'px"></div>').join('') +
        laid.map(({ b, s, e, lane, lanes }) => {
          const top = (s / 60) * HOUR;
          const h = Math.max(16, ((e - s) / 60) * HOUR - 2);
          const place = lanes > 1
            ? ';left:calc(' + (lane / lanes * 100).toFixed(3) + '% + 2px);width:calc(' + (100 / lanes).toFixed(3) + '% - 4px)'
            : ';left:2px;width:calc(100% - 4px)';
          if (b.type === 'event') {
            const drag = !b.ref.repeat;
            return '<button class="blk ev" type="button"' + (drag ? ' draggable="true"' : ' draggable="false"') + ' style="' + DS.catVars(b.cal) + ';top:' + top + 'px;height:' + h + 'px' + place + '" data-ev="' + b.ref.id + '" data-blk="' + b.ref.id + '" data-evdate="' + (b.occStart || d) + '" data-blkdate="' + d + '"' + (drag ? ' data-drag-ev' : '') + '>' +
              '<span class="bt">' + esc(b.title) + '</span><span class="bm">' + b.start + (h > 30 ? '–' + (e >= 1440 ? '24:00' : U.clock(e)) : '') + '</span>' +
              (drag ? '<span class="rz" data-rz-ev aria-label="调整结束时间"></span>' : '') + '</button>';
          }
          const done = DS.planDone(b.ref, b.alloc, d);
          return '<button class="blk al' + (done ? ' isdone' : '') + '" type="button" draggable="true" style="' + DS.catVars(b.cal) + ';top:' + top + 'px;height:' + h + 'px' + place + '" data-td="' + b.ref.id + '" data-tddate="' + d + '" data-occ="' + (b.alloc.occDate || '') + '" data-alloc="' + b.alloc.id + '" data-drag-alloc>' +
            '<span class="bt"><span class="sq"></span>' + esc(b.title) + '</span><span class="bm">' + (h > 30 ? '<span class="plan">计划</span> ' + b.start + '–' + (e >= 1440 ? '24:00' : U.clock(e)) : b.start) + '</span><span class="rz" data-rz-alloc aria-label="调整结束时间"></span></button>';
        }).join('') +
        dues.map((m) => {
          const top = U.mins(m.time) * HOUR / 60;
          return '<button class="g-due' + (DS.isOverdue(m.todo, d) ? ' red' : '') + '" type="button" style="top:' + top + 'px" data-td="' + m.todo.id + '" data-tddate="' + d + '" aria-label="截止 ' + esc(m.todo.title) + '">' +
            '<span class="lb">' + m.time + ' ' + esc(m.todo.title) + '</span></button>';
        }).join('') +
        (d === U.TODAY ? '<div class="g-now" style="top:' + nowTop + 'px"><span class="lb">' + U.clock(nowMin) + '</span></div>' : '') +
        Array.from({ length: 24 }, (_, i) => '<button class="hit" type="button" data-slot="' + d + '" data-h="' + i + '" style="top:' + (i * HOUR) + 'px;height:' + HOUR + 'px" aria-label="' + d + ' ' + U.pad(i) + ':00 新建"></button>').join('') +
        '</div>';
    }).join('');
    const headCols = days.map((d) => '<button class="g-col' + (d === U.TODAY ? ' today' : '') + (d === S.browse ? ' sel' : '') + '" type="button" data-ghead="' + d + '" aria-label="' + U.ymd(d) + '">' +
      '<span class="n">周' + U.wd(d) + '</span><span class="d">' + (+d.slice(8)) + '</span></button>').join('');
    const alldays = days.some((d) => DS.allDayOn(d).length)
      ? '<div class="g-allday"><div class="g-gut">全天</div><div class="g-cols" style="grid-template-columns:repeat(' + days.length + ',minmax(0,1fr))">' +
        days.map((d) => '<div class="col">' + DS.allDayOn(d).map((e) => DS.evInstances(e, d).map((inst) => '<button class="g-ad" type="button" style="' + DS.catVars(e.cal) + '" data-ev="' + e.id + '" data-evdate="' + (inst.occStart || d) + '">' + esc(e.title) + '</button>').join('')).join('') + '</div>').join('') + '</div></div>'
      : '';

    return '<div class="grid"><div class="g-head"><div class="g-gut"></div><div class="g-cols" style="grid-template-columns:repeat(' + days.length + ',minmax(0,1fr))">' + headCols + '</div></div>' + alldays +
      '<div class="g-scroll" data-gscroll><div class="g-time" style="height:' + (24 * HOUR + 8) + 'px">' +
      '<div class="g-hours">' + Array.from({ length: 24 }, (_, i) => '<div class="g-hour" style="top:' + (i * HOUR) + 'px"><b>' + U.pad(i) + ':00</b></div>').join('') + '</div>' +
      '<div class="g-body" style="grid-template-columns:repeat(' + days.length + ',minmax(0,1fr))">' + cols + '</div></div></div></div>';
  }

  /* ---------- Planning pane ---------- */
  function planPane() {
    const list = DS.unscheduled();
    const q = (S.planQ || '').toLowerCase();
    const filtered = q ? list.filter((t) => t.title.toLowerCase().includes(q)) : list;
    /* U193: one shared classification decides both eligibility and the row's group.
       A series with a real upcoming/actionable instance is 重复系列, never a fake
       overdue row, and the header count always equals the visible rows. */
    const buckets = { overdue: [], today: [], series: [], later: [], none: [] };
    filtered.forEach((t) => { buckets[DS.planGroup(t)].push(t); });
    const groups = [
      ['逾期未安排', buckets.overdue],
      ['今天截止未安排', buckets.today],
      ['重复系列', buckets.series],
      ['之后有截止', buckets.later],
      ['无截止', buckets.none],
    ];
    let html = '<div class="side side-plan"><div class="plan-h"><b>待安排</b><span class="ct">' + list.length + '</span><div class="sp"></div>' +
      '<button class="x" type="button" data-plan-close aria-label="收起待安排">' + I('x', 12) + '</button></div>' +
      '<div class="plan-search"><label class="srch"><span class="lb">搜索待安排</span><input data-plan-q placeholder="标题" value="' + esc(S.planQ || '') + '"></label></div>' +
      '<div class="plan-b" data-plan-scroll>';
    groups.forEach(([label, arr]) => {
      const inGroup = filtered.filter((t) => arr.includes(t));
      if (!inGroup.length) return;
      inGroup.sort((a, b) => b.priority - a.priority);
      html += '<div class="plan-cap">' + label + '</div>' + inGroup.map((t) => {
        const d = DS.dueDate(t); const over = d && d < U.TODAY;
        const meta = '<span class="sw" style="background:' + DS.cat(t.cal).col + '"></span>' + esc(DS.calName(t.cal)) +
          (t.repeat ? ' · ' + esc(DS.repLabel(t.repeat)) : d ? ' · ' + (over ? '逾期 ' + U.mdShort(d) : U.mdShort(d) + ' 截止') : '');
        return '<div class="plan-row" data-planrow="' + t.id + '" draggable="true" style="' + DS.catVars(t.cal) + '">' + I('grip', 11) +
          '<button class="txt" type="button" data-td="' + t.id + '"><span class="t">' + esc(t.title) + '</span><span class="m">' + meta + '</span></button>' +
          '<button class="add" type="button" data-arrange="' + t.id + '" aria-label="安排 ' + esc(t.title) + '">' + I('plus', 13) + '</button></div>';
      }).join('');
    });
    if (!list.length) html += '<div class="plan-empty">所有待办都已有计划执行时间。空白的一天也是安排的一部分。</div>';
    else if (!filtered.length) html += '<div class="plan-empty">没有匹配「' + esc(S.planQ) + '」的待安排项。</div>';
    html += '<div class="ok-note">拖到时间网格会直接创建计划执行；点 ＋ 打开带 Apply 的时段编辑器。</div></div></div>';
    return html;
  }

  DS.calendarDesktop = function () {
    const bp = DS.bp();
    const days = S.calView === 'week' ? DS.weekDays(S.browse) : [S.browse];
    const railWide = bp === 'xwide';
    const showPlan = S.calView !== 'month' && !S.detail && S.planOpen && (railWide || bp === 'wide');
    const showAgenda = S.calView === 'month' && !S.detail;
    let main = '';
    if (S.calView === 'month') main = monthHTML();
    else main = gridHTML(days);
    /* A05: the formal detail container at every desktop breakpoint. */
    if (S.detail && bp !== 'xwide') {
      return '<div class="page">' + head() + '<div class="cal-body"><div class="cal-main is-detail">' +
        DS.detailPage(() => DS.closeDetail()) + '</div></div>' + DS.composerBar('calendar') + '</div>';
    }
    let right = '';
    if (S.detail && bp === 'xwide') right = DS.detailPane('wide');
    else if (!S.detail && showPlan) right = planPane();
    return '<div class="page">' + head() + '<div class="cal-body"><div class="cal-main">' + main + '</div>' +
      (showAgenda ? agendaPane() : '') + right + '</div>' + DS.composerBar('calendar') + '</div>';
  };

  /* ---------- slot menu: three actions ---------- */
  function slotMenu(d, h) {
    const pad = (n) => U.pad(n);
    const st = pad(h) + ':00', en = pad(Math.min(24, h + 1)) + (h + 1 >= 24 ? ':00' : ':00');
    const endT = h + 1 >= 24 ? '24:00' : en;
    DS.dialog({
      title: U.md(d) + ' ' + st + '–' + endT,
      width: 360,
      body: '<div class="slot-actions"><button type="button" data-a="event"><b>新建日程</b><span>' + st + '–' + endT + ' · 1 小时</span></button>' +
        '<button type="button" data-a="todo"><b>新建待办并安排</b><span>创建 Todo + 这段计划执行</span></button>' +
        '<button type="button" data-a="pick"><b>挑选已有待办</b><span>从待安排里选一件</span></button></div>' +
        '<div class="ok-note">这段时间会预填；不自动创建截止。</div>',
      onMount: (root, close) => {
        root.querySelectorAll('[data-a]').forEach((b) => b.onclick = () => {
          const a = b.dataset.a; close();
          if (a === 'event') {
            /* S26/S29: one explicit creation, slot prefill applied at creation time.
               No delayed second write that can overwrite a kept draft. */
            DS.openComposer('event', 'calendar', { date: d, create: true, slot: { start: st, end: endT } });
          } else if (a === 'todo') {
            DS.openComposer('todo', 'calendar', { date: d, create: true, slot: { start: st, end: endT } });
          } else openPlanOverlay({ date: d, start: st, end: endT });
        });
      },
    });
  }
  DS.slotMenu = slotMenu;

  function openPlanOverlay(slot) {
    slot = slot || {};
    let q = '';
    const paint = () => {
      const list = DS.unscheduled().filter((t) => !q || t.title.toLowerCase().includes(q));
      /* U193: the blank-slot picker uses the same eligibility and grouping as the
         Planning pane, so every listed object is arrangeable and appears once. */
      const buckets = { overdue: [], today: [], series: [], later: [], none: [] };
      list.forEach((t) => { buckets[DS.planGroup(t)].push(t); });
      const groups = [['逾期', buckets.overdue], ['今天截止', buckets.today], ['重复系列', buckets.series], ['之后', buckets.later], ['无截止', buckets.none]];
      const rows = (arr) => arr.map((t) => '<button class="pick-row" type="button" data-pick="' + t.id + '"><span class="t">' + esc(t.title) + '</span>' +
        '<span class="m">' + esc(DS.calName(t.cal)) + (DS.dueDate(t) ? ' · ' + U.mdShort(DS.dueDate(t)) + ' 截止' : '') + '</span></button>').join('');
      const grouped = groups.filter(([, arr]) => arr.length).map(([label, arr]) =>
        '<div class="plan-cap">' + label + '</div>' + rows(arr)).join('');
      DS.dialog({
        title: '挑选已有待办', width: 400,
        body: '<label class="srch"><span class="lb">搜索</span><input data-q placeholder="标题" value="' + esc(q) + '"></label>' +
          '<div class="pick-list">' + (list.length ? grouped : '<div class="ok-note">没有可安排的待办。</div>') + '</div>',
        onMount: (root, close) => {
          const inp = root.querySelector('[data-q]');
          inp.oninput = () => { q = inp.value; const pos = inp.selectionStart; paint(); const e2 = document.querySelector('[data-q]'); if (e2) { e2.focus(); try { e2.setSelectionRange(pos, pos); } catch (e) {} } };
          root.querySelectorAll('[data-pick]').forEach((b) => b.onclick = () => {
            close();
            const t = DS.todo(b.dataset.pick); if (!t) return;
            /* S49: a repeating todo must pick its real occurrence BEFORE the slot
               write, preserving the tapped slot date and clock — never a plan with
               no instance. */
            const writeSlot = (occ) => {
              if (slot.date) DS.arrangeTodo(t, { occDate: occ, date: slot.date, start: slot.start || '09:00', end: slot.end || U.clock(U.mins(slot.start || '09:00') + 60), endDate: slot.end === '24:00' ? U.addD(slot.date, 1) : null, ask: false });
              else DS.arrangeViaUI(t, occ);
            };
            if (t.repeat) DS.pickOccurrence(t, { title: '安排哪一次？', from: slot.date || U.TODAY }, writeSlot);
            else writeSlot(null);
          });
        },
      });
    };
    paint();
  }

  /* ---------- binding ---------- */
  DS.bindCalendar = function (root) {
    DS.bindComposerBar(root);
    if (S.detail) DS.mountDetailPane(root);
    if (S.detail) {
      const page = root.querySelector('[data-detail-page]');
      if (page) DS.mountDetailPage(root);
    }
    root.querySelectorAll('[data-prev]').forEach((b) => b.onclick = () => step(-1));
    root.querySelectorAll('[data-next]').forEach((b) => b.onclick = () => step(1));
    root.querySelectorAll('[data-today]').forEach((b) => b.onclick = () => { S.browse = U.TODAY; DS.persist(); DS.render(); });
    root.querySelectorAll('[data-view]').forEach((b) => b.onclick = () => { S.calView = b.dataset.view; S._gridScrolled = false; DS.persist(); DS.render(); });
    root.querySelectorAll('[data-bp]').forEach((b) => b.onclick = () => { DS.captureScroll(); DS.browsePicker(); });
    root.querySelectorAll('[data-calfilter]').forEach((b) => b.onclick = () => calFilter());
    root.querySelectorAll('[data-plan-toggle]').forEach((b) => b.onclick = () => { S.planOpen = !S.planOpen; DS.render(); });
    root.querySelectorAll('[data-plan-close]').forEach((b) => b.onclick = () => { S.planOpen = false; DS.render(); });
    root.querySelectorAll('[data-dayview]').forEach((b) => b.onclick = () => { S.calView = 'day'; S._gridScrolled = false; DS.render(); });
    root.querySelectorAll('[data-ghead]').forEach((b) => b.onclick = () => { S.browse = b.dataset.ghead; DS.render(); });

    /* month: single click browses; double click / day button enters Day */
    let lastClick = { d: null, t: 0 };
    root.querySelectorAll('[data-mday]').forEach((cell) => {
      const act = () => {
        const d = cell.dataset.mday;
        const now = performance.now();
        const dbl = lastClick.d === d && (now - lastClick.t) < 420;
        lastClick = { d, t: now };
        S.browse = d;
        if (dbl) { S.calView = 'day'; S._gridScrolled = false; }
        DS.captureScroll(); DS.persist(); DS.render();
      };
      cell.onclick = (e) => { if (e.target.closest('[data-ev],[data-td]')) return; act(); };
      cell.ondblclick = (e) => { if (e.target.closest('[data-ev],[data-td]')) return; S.browse = cell.dataset.mday; S.calView = 'day'; S._gridScrolled = false; DS.render(); };
      cell.onkeydown = (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); act(); } };
    });
    root.querySelectorAll('[data-ev]').forEach((b) => b.onclick = () => { DS.captureScroll(); DS.openEventDetail(b.dataset.ev, b.dataset.evdate || null); });
    root.querySelectorAll('[data-td]').forEach((b) => b.onclick = (e) => { e.stopPropagation(); DS.captureScroll(); DS.openTodoDetail(b.dataset.td, b.dataset.occ || b.dataset.tddate || null, b.dataset.alloc || null); });

    /* plan rows */
    root.querySelectorAll('[data-arrange]').forEach((b) => b.onclick = (e) => {
      e.stopPropagation(); const t = DS.todo(b.dataset.arrange);
      /* S50: Planning's context is the Browse Date, never the todo's due. The picker
         must open on that date with no guessed start. */
      if (t) DS.arrangeViaUI(t, null, { date: S.browse });
    });
    const pq = root.querySelector('[data-plan-q]');
    if (pq) {
      pq.oninput = () => {
        S.planQ = pq.value;
        const pos = pq.selectionStart;
        DS.render();
        const el = document.querySelector('[data-plan-q]');
        if (el) { el.focus(); try { el.setSelectionRange(pos, pos); } catch (e) {} }
      };
    }
    root.querySelectorAll('[data-planrow]').forEach((row) => {
      row.ondragstart = (e) => {
        const t = DS.todo(row.dataset.planrow); if (!t) return;
        e.dataTransfer.setData('text/plain', 'plan:' + t.id);
        e.dataTransfer.effectAllowed = 'move';
      };
      const txt = row.querySelector('.txt');
      if (txt) txt.onclick = () => { const t = DS.todo(row.dataset.planrow); if (t) DS.openTodoDetail(t.id); };
    });

    /* blank slots */
    root.querySelectorAll('[data-slot]').forEach((hit) => {
      hit.onclick = () => slotMenu(hit.dataset.slot, +hit.dataset.h);
      hit.ondblclick = (e) => { e.preventDefault(); slotMenu(hit.dataset.slot, +hit.dataset.h); };
    });

    /* drop from planning into a day column: create allocation at drop time */
    root.querySelectorAll('[data-gday]').forEach((col) => {
      col.ondragover = (e) => {
        const types = Array.from(e.dataTransfer.types || []);
        if (types.includes('text/plain') || types.includes('application/x-dayspark')) { e.preventDefault(); e.dataTransfer.dropEffect = 'move'; }
      };
      col.ondrop = (e) => {
        e.preventDefault();
        const raw = e.dataTransfer.getData('text/plain') || e.dataTransfer.getData('application/x-dayspark');
        if (!raw) return;
        const rect = col.getBoundingClientRect();
        const y = e.clientY - rect.top;
        /* the last hour is arrangeable too: allow 23:15/23:30/23:45 (R24) */
        const minAt = Math.max(0, Math.min(23 * 60 + 45, Math.round((y / HOUR) * 60 / 15) * 15));
        const d = col.dataset.gday;
        if (raw.indexOf('plan:') === 0) {
          const t = DS.todo(raw.slice(5)); if (!t) return;
          /* S50: a drop carries the explicit slot date/time; a plain Planning drag
             over a day column with no slot is still this column's day at the drop
             minute. Nothing here falls back to a guessed due date. */
          const ends = U.stampAddMin(U.stamp(d, U.clock(minAt)), 60);
          /* a repeating todo must pick its real occurrence before the drop is written (B04) */
          const write = (occ) => DS.arrangeTodo(t, { occDate: occ, date: d, start: U.clock(minAt), end: ends.slice(11, 16), endDate: ends.slice(0, 10) !== d ? ends.slice(0, 10) : null });
          if (t.repeat) DS.pickOccurrence(t, { title: '安排哪一次？', from: U.TODAY }, write);
          else write(null);
        } else if (raw.indexOf('alloc:') === 0) {
          /* U140/U141: the payload carries the DISPLAY day the segment came from.
             That is the only reliable test for "is this the tail of a cross-day
             plan?" — comparing against the target column let a Mon plan be rejected
             when dragged to Tue. */
          const parts = raw.slice(6).split(':');
          const tid = parts[0], aid = parts[1], fromDay = parts[2] || null;
          const t = DS.todo(tid); const a = (t && t.allocs || []).find((x) => x.id === aid); if (!a) return;
          /* S51: a later segment of a cross-day plan cannot be dragged independently.
             Moving the visible segment must not relocate the whole start, so say so. */
          if (fromDay && fromDay !== a.date) {
            DS.toast('跨日计划的后半段不能单独拖动；请拖动开始那天的分段，或在详情里改时间');
            return;
          }
          /* S52: go through the shared writer — full interval, validation, persist result */
          const len = Math.max(15, U.durMin(U.stamp(a.date, a.start), U.stamp(a.endDate || a.date, a.end)));
          const startS = U.stamp(d, U.clock(minAt));
          const endS = U.stampAddMin(startS, len);
          const prev = { date: a.date, start: a.start, end: a.end, endDate: a.endDate || null };
          const r = DS.updateAlloc(t, a.id, { date: d, start: U.clock(minAt), end: endS.slice(11, 16), endDate: endS.slice(0, 10) !== d ? endS.slice(0, 10) : null });
          DS.render();
          if (!r) { DS.toast('这段计划未能移动：时间无效或本地存储写入失败'); return; }
          /* U142: this Undo only owns the values THIS move wrote. A second move of
             the same plan is newer work and blocks it. */
          const written = { date: r.date, start: r.start, end: r.end, endDate: r.endDate || null };
          DS.toast('计划已移动', '撤销', () => {
            const curT = DS.todo(tid);
            const curA = DS.allocById(curT, aid);
            if (!curA) { DS.toast('撤销没有执行：这段计划已不在当前数据中'); return; }
            if (!DS.fieldsMatch(curA, written)) { DS.toast('撤销没有执行：这段计划之后又被移动或修改；当前状态保持不变', null, null, { ttl: 6500 }); return; }
            if (!DS.updateAlloc(curT, aid, { date: prev.date, start: prev.start, end: prev.end, endDate: prev.endDate })) DS.toast('撤销未写入：计划保持移动后的时间', null, null, { ttl: 7000 });
            DS.render();
          });
        }
      };
    });

    /* drag existing allocations / events */
    root.querySelectorAll('[data-drag-alloc]').forEach((blk) => {
      blk.ondragstart = (e) => {
        e.stopPropagation();
        const allocId = blk.dataset.alloc, tid = blk.dataset.td;
        /* U140: send the DISPLAY day of the segment being dragged, not the plan's
           start date, so only a cross-day tail is refused. */
        e.dataTransfer.setData('text/plain', 'alloc:' + tid + ':' + allocId + ':' + (blk.dataset.tddate || ''));
        e.dataTransfer.effectAllowed = 'move';
      };
    });
    root.querySelectorAll('[data-drag-ev]').forEach((blk) => {
      blk.ondragstart = (e) => {
        e.stopPropagation();
        /* U141: the drag identity is the DISPLAY day (a tail segment differs from
           the event's start day); opening the detail still uses data-evdate. */
        const fromDay = blk.dataset.blkdate || blk.dataset.evdate;
        e.dataTransfer.setData('text/plain', 'event:' + blk.dataset.ev + ':' + fromDay);
        e.dataTransfer.effectAllowed = 'move';
        S._dragStart = { y: e.clientY, id: blk.dataset.ev, date: fromDay };
      };
      blk.onclick = () => DS.openEventDetail(blk.dataset.ev, blk.dataset.evdate);
    });
    root.querySelectorAll('[data-gday]').forEach((col) => {
      const prevDrop = col.ondrop;
      col.ondrop = (e) => {
        const raw = e.dataTransfer.getData('text/plain');
        if (raw && raw.indexOf('event:') === 0) {
          e.preventDefault();
          const [, id, fromDate] = raw.split(':');
          const ev = DS.ev(id); if (!ev || ev.repeat) return;
          /* a later segment of a cross-day event cannot be moved independently:
             say so instead of silently moving the whole series start (R26) */
          if (fromDate && fromDate !== ev.start.slice(0, 10)) { DS.toast('跨日日程的后半段不能单独拖动；请拖动开始那天的分段，或直接改时间'); return; }
          const rect = col.getBoundingClientRect();
          const y = e.clientY - rect.top;
          /* the last hour is draggable for events too (R24): 23:15/30/45, end may cross */
          const minAt = Math.max(0, Math.min(23 * 60 + 45, Math.round((y / HOUR) * 60 / 15) * 15));
          const durMin = Math.max(15, U.durMin(ev.start, ev.end));
          const prev = { start: ev.start, end: ev.end };
          const startD = col.dataset.gday;
          const startS = U.stamp(startD, U.clock(minAt));
          const endS = U.stampAddMin(startS, durMin);
          ev.start = startS; ev.end = endS;
          /* R8-F: one commit, and a refused write restores the original interval
             instead of claiming a move that never reached storage. */
          if (!DS.persist()) {
            ev.start = prev.start; ev.end = prev.end; DS.render();
            DS.toast('本地存储写入失败：日程没有移动，已恢复原时间。请检查浏览器存储权限后重试。', null, null, { ttl: 7000 });
            return;
          }
          DS.render();
          const writtenEv = { start: ev.start, end: ev.end };
          DS.toast('已移动「' + ev.title + '」到 ' + U.mdShort(startD) + ' ' + U.clock(minAt), '撤销', () => {
            /* U142: re-resolve the object and only undo the exact interval this move
               wrote; a later move/resize is newer work and blocks it. */
            const cur = DS.ev(id);
            if (!cur) { DS.toast('撤销没有执行：日程已不在当前数据中'); return; }
            if (!DS.fieldsMatch(cur, writtenEv)) { DS.toast('撤销没有执行：日程之后又被移动或调整；当前状态保持不变', null, null, { ttl: 6500 }); return; }
            const shifted = { start: cur.start, end: cur.end };
            cur.start = prev.start; cur.end = prev.end;
            if (!DS.persist()) {
              cur.start = shifted.start; cur.end = shifted.end; DS.render();
              DS.toast('撤销未写入：日程保持移动后的时间', null, null, { ttl: 7000 });
              return;
            }
            DS.render();
          });
          void fromDate;
          return;
        }
        if (prevDrop) prevDrop(e);
      };
    });

    /* resize handles: 15 minute minimum, cross-midnight aware */
    root.querySelectorAll('[data-rz-ev]').forEach((rz) => {
      rz.onmousedown = (e) => {
        e.preventDefault(); e.stopPropagation();
        const blk = rz.closest('.blk.ev'); const ev = DS.ev(blk.dataset.ev);
        const startY = e.clientY; const orig = ev.end; const origAbs = U.absMin(ev.end); const startAbs = U.absMin(ev.start);
        const moved = (ev2) => {
          const dy = ev2.clientY - startY;
          /* resize on the real end timestamp: a cross-midnight event keeps its real
             duration instead of snapping to the start-day clock (R25) */
          const delta = Math.round(dy / HOUR * 60 / 15) * 15;
          const target = Math.max(startAbs + 15, origAbs + delta);
          ev.end = U.fromAbs(target);
          DS.render();
        };
        const up = () => {
          document.removeEventListener('mousemove', moved);
          document.removeEventListener('mouseup', up);
          const next = ev.end;
          /* R8-F: a cancelled drag (no change) commits nothing; a refused write
             restores the original end and does not announce success. */
          if (next === orig) { DS.render(); return; }
          if (!DS.persist()) {
            ev.end = orig; DS.render();
            DS.toast('本地存储写入失败：结束时间没有调整，已恢复原值。请检查浏览器存储权限后重试。', null, null, { ttl: 7000 });
            return;
          }
          const writtenEnd = { end: ev.end };
          DS.toast('已调整「' + ev.title + '」结束时间', '撤销', () => {
            const cur = DS.ev(ev.id);
            if (!cur) { DS.toast('撤销没有执行：日程已不在当前数据中'); return; }
            if (!DS.fieldsMatch(cur, writtenEnd)) { DS.toast('撤销没有执行：结束时间之后又被调整；当前状态保持不变', null, null, { ttl: 6500 }); return; }
            const after = cur.end;
            cur.end = orig;
            if (!DS.persist()) { cur.end = after; DS.render(); DS.toast('撤销未写入：结束时间保持调整后的值', null, null, { ttl: 7000 }); return; }
            DS.render();
          });
        };
        document.addEventListener('mousemove', moved);
        document.addEventListener('mouseup', up);
      };
    });
    root.querySelectorAll('[data-rz-alloc]').forEach((rz) => {
      rz.onmousedown = (e) => {
        e.preventDefault(); e.stopPropagation();
        const blk = rz.closest('.blk.al'); const t = DS.todo(blk.dataset.td); const a = (t.allocs || []).find((x) => x.id === blk.dataset.alloc);
        if (!a) return;
        const startY = e.clientY;
        const orig = { end: a.end, endDate: a.endDate || null };
        const origAbs = U.absMin(DS.allocEndStamp(a)); const startAbs = U.absMin(DS.allocStartStamp(a));
        const moved = (ev2) => {
          const dy = ev2.clientY - startY;
          const target = Math.max(startAbs + 15, origAbs + Math.round(dy / HOUR * 60 / 15) * 15);
          const endS = U.fromAbs(target);
          a.end = endS.slice(11, 16);
          if (endS.slice(0, 10) !== a.date) a.endDate = endS.slice(0, 10); else delete a.endDate;
          DS.render();
        };
        const up = () => {
          document.removeEventListener('mousemove', moved);
          document.removeEventListener('mouseup', up);
          const next = { end: a.end, endDate: a.endDate || null };
          const same = next.end === orig.end && (next.endDate || null) === (orig.endDate || null);
          if (same) { DS.render(); return; } /* no movement: no write */
          /* R8-F: the resize goes through the public allocation writer; a refused
             write puts the original end back and says so. */
          a.end = orig.end; if (orig.endDate) a.endDate = orig.endDate; else delete a.endDate;
          const r = DS.updateAlloc(t, a.id, { end: next.end, endDate: next.endDate });
          DS.render();
          if (!r) { DS.toast('本地存储写入失败：计划结束时间没有调整，已恢复原值', null, null, { ttl: 7000 }); return; }
          const writtenEnd = { end: a.end, endDate: a.endDate || null };
          DS.toast('已调整计划结束时间', '撤销', () => {
            const curT = DS.todo(t.id);
            const curA = DS.allocById(curT, a.id);
            if (!curA) { DS.toast('撤销没有执行：这段计划已不在当前数据中'); return; }
            if (!DS.fieldsMatch(curA, writtenEnd)) { DS.toast('撤销没有执行：计划结束时间之后又被调整；当前状态保持不变', null, null, { ttl: 6500 }); return; }
            if (!DS.updateAlloc(curT, a.id, orig)) { DS.toast('撤销未写入：计划保持调整后的结束时间', null, null, { ttl: 7000 }); DS.render(); return; }
            DS.render();
          });
        };
        document.addEventListener('mousemove', moved);
        document.addEventListener('mouseup', up);
      };
    });

    /* restore scroll */
    /* each scroll region restores on its own; the snapshot is cleared only after
       the grid, Planning and Agenda have all had their chance (R27) */
    const pend = S.pendingScroll;
    const applyPend = () => {
      if (!pend) return;
      const g2 = root.querySelector('[data-gscroll]'); if (g2 && pend.grid != null) g2.scrollTop = pend.grid;
      const ag2 = root.querySelector('[data-agscroll]'); if (ag2 && pend.agenda != null) ag2.scrollTop = pend.agenda;
      const pl2 = root.querySelector('[data-plan-scroll]'); if (pl2 && pend.plan != null) pl2.scrollTop = pend.plan;
    };
    const sc = root.querySelector('[data-gscroll]');
    if (sc) {
      if (pend && pend.grid != null) sc.scrollTop = pend.grid;
      else if (!S._gridScrolled) {
        sc.scrollTop = Math.max(0, U.nowMin() / 60 * HOUR - 2 * HOUR);
        S._gridScrolled = true;
      }
    }
    applyPend();
    if (pend) {
      /* a freshly mounted scroller has no layout yet; an assignment made before the
         first frame is clamped to 0. Apply again after layout, then forget (R18/R27) */
      requestAnimationFrame(applyPend);
      S.pendingScroll = null;
    }
  };

  function step(n) {
    DS.captureScroll();
    if (S.calView === 'month') S.browse = U.safeMonth(S.browse, n);
    else if (S.calView === 'week') S.browse = U.addD(S.browse, n * 7);
    else S.browse = U.addD(S.browse, n);
    S._gridScrolled = false;
    DS.persist(); DS.render();
  }
})();

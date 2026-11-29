/* DaySpark R9.1 · pickers — four date surfaces with deliberately different contracts.
   Browse: point-click, writes immediately. Due / Schedule / Event Time: drafts,
   only Apply writes. Esc / scrim / swipe / back all mean cancel. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ---------- shared month grid with year/month far jump ---------- */
  function monthBody(state) {
    // state: {view:'grid'|'month'|'year', cursor:'YYYY-MM', sel:'YYYY-MM-DD', marks:fn}
    const cur = state.cursor;
    const y = +cur.slice(0, 4), m = +cur.slice(5, 7);
    const first = cur + '-01';
    const start = U.weekStart(first);
    const days = Array.from({ length: 42 }, (_, i) => U.addD(start, i));
    const wd = ['一', '二', '三', '四', '五', '六', '日'];
    let html = '<div class="cal-pick">';
    if (state.view === 'month') {
      html += '<div class="cp-years"><button type="button" data-ym="-1" aria-label="上一年">' + I('chevL', 14) + '</button><b>' + (y - 1) + ' 年</b><button type="button" data-ym="1" aria-label="下一年">' + I('chevR', 14) + '</button></div>';
      html += '<div class="cp-far" style="grid-template-columns:repeat(3,1fr)">';
      for (let i = 1; i <= 12; i++) {
        const mm = y + '-' + U.pad(i);
        html += '<button type="button" data-month="' + mm + '" class="' + (m === i ? 'sel' : '') + '">' + i + ' 月</button>';
      }
      html += '</div>';
      return html + '</div>';
    }
    if (state.view === 'year') {
      const yrs = [];
      const base = Math.floor(y / 12) * 12;
      for (let i = 0; i < 12; i++) yrs.push(base + i);
      html += '<div class="cp-years"><button type="button" data-ym="-12" aria-label="上一组">' + I('chevL', 14) + '</button><b>' + base + '–' + (base + 11) + '</b><button type="button" data-ym="12" aria-label="下一组">' + I('chevR', 14) + '</button></div>';
      html += '<div class="cp-far" style="grid-template-columns:repeat(4,1fr)">';
      yrs.forEach((yy) => { html += '<button type="button" data-year="' + yy + '" class="' + (yy === y ? 'sel' : '') + '">' + yy + '</button>'; });
      html += '</div>';
      return html + '</div>';
    }
    html += '<div class="cp-head"><button type="button" data-step="-1" aria-label="上个月">' + I('chevL', 13) + '</button>' +
      '<button type="button" class="cp-title" data-far="month">' + y + ' 年 ' + m + ' 月' + I('chevD', 10) + '</button>' +
      '<button type="button" data-step="1" aria-label="下个月">' + I('chevR', 13) + '</button></div>';
    html += '<div class="cp-wd">' + wd.map((w) => '<span>' + w + '</span>').join('') + '</div>';
    html += '<div class="cp-grid">';
    days.forEach((d) => {
      const out = d.slice(0, 7) !== cur;
      const cls = ['cp-cell', out ? 'out' : '', d === U.TODAY ? 'today' : '', d === state.sel ? 'sel' : ''].join(' ');
      const mk = state.marks && !out && state.marks(d) ? '<span class="d2"></span>' : '';
      html += '<button type="button" class="' + cls + '" data-d="' + d + '" aria-label="' + U.ymd(d) + '">' + (+d.slice(8)) + mk + '</button>';
    });
    html += '</div></div>';
    return html;
  }

  /**
   * openCalendarPicker(opts)
   * {title, sel, quick:[{label, date}], marks(date), onPick(date), footLeft, clear:{label,fn}, applyHint}
   */
  DS.datePicker = function (opts) {
    const st = { view: 'grid', cursor: (opts.sel || U.TODAY).slice(0, 7), sel: opts.sel || U.TODAY };
    const render = () => {
      DS.dialog({
        title: opts.title,
        width: 372,
        blockScrim: false,
        body: (opts.quick ? '<div class="quick">' + opts.quick.map((q, i) => '<button type="button" data-q="' + i + '">' + esc(q.label) + '</button>').join('') + '</div>' : '') + monthBody(st),
        foot: (opts.clear ? '<button class="btn ghost" type="button" data-clear>' + esc(opts.clear.label) + '</button>' : '') + '<div class="sp"></div>' +
          '<span style="font-size:11px;color:var(--muted)">' + (opts.applyHint || '点日期立即生效') + '</span>',
        onMount: (root, close) => {
          const bind = () => {
            root.querySelectorAll('[data-d]').forEach((b) => b.onclick = () => { close(); opts.onPick(b.dataset.d, close); });
            root.querySelectorAll('[data-step]').forEach((b) => b.onclick = () => {
              const d = U.parseISO(st.cursor + '-01'); d.setMonth(d.getMonth() + (+b.dataset.step));
              st.cursor = d.getFullYear() + '-' + U.pad(d.getMonth() + 1); render();
            });
            root.querySelectorAll('[data-far]').forEach((b) => b.onclick = () => { st.view = b.dataset.far; render(); });
            root.querySelectorAll('[data-ym]').forEach((b) => b.onclick = () => {
              const d = U.parseISO(st.cursor + '-01'); d.setMonth(d.getMonth() + (+b.dataset.ym));
              st.cursor = d.getFullYear() + '-' + U.pad(d.getMonth() + 1); render();
            });
            root.querySelectorAll('[data-month]').forEach((b) => b.onclick = () => { st.cursor = b.dataset.month; st.view = 'grid'; render(); });
            root.querySelectorAll('[data-year]').forEach((b) => b.onclick = () => { st.cursor = b.dataset.year + st.cursor.slice(4); st.view = 'month'; render(); });
            root.querySelectorAll('[data-q]').forEach((b) => b.onclick = () => { close(); opts.onPick(opts.quick[+b.dataset.q].date, close); });
            const cl = root.querySelector('[data-clear]');
            if (cl) cl.onclick = () => { close(); opts.clear.fn(); };
          };
          bind();
        },
      });
    };
    render();
  };

  /* ---------- Browse picker: only moves the browse date ---------- */
  DS.browsePicker = function (anchor) {
    DS.datePicker({
      title: '浏览日期',
      sel: S.browse,
      marks: (d) => DS.hasContent(d),
      quick: [{ label: '今天', date: U.TODAY }, { label: '明天', date: U.addD(U.TODAY, 1) }, { label: '下周', date: U.addD(U.TODAY, 7) }],
      applyHint: '点日期立即生效 · 不写数据',
      onPick: (d) => { S.browse = d; DS.render(); },
    });
  };

  /* ---------- Due picker: draft, Apply writes ---------- */
  function dueBody(st) {
    const k = st.kind;
    return '<div class="quick">' +
      [['今天', U.TODAY], ['明天', U.addD(U.TODAY, 1)], ['本周末', U.addD(U.TODAY, 6 - U.mondayIndex(U.TODAY) + 5)], ['下周', U.addD(U.TODAY, 7)]]
        .map(([l, d]) => '<button type="button" data-qd="' + d + '"' + (st.date === d ? ' class="on"' : '') + '>' + l + '</button>').join('') + '</div>' +
      '<div class="pick-seg" style="margin-bottom:12px">' +
        '<button type="button" data-k="date"' + (k === 'date' ? ' class="on"' : '') + '>仅日期</button>' +
        '<button type="button" data-k="datetime"' + (k === 'datetime' ? ' class="on"' : '') + '>日期 + 时间</button>' +
      '</div>' + monthBody({ view: st.view, cursor: st.cursor, sel: st.date, marks: st.marks }) +
      (k === 'datetime' ? '<div class="time-row"><label>截止时刻</label><input class="tinput" type="time" value="' + st.time + '" data-t></div>' : '') +
      '<div class="ok-note">截止是约束，不占时间轴；它不会自动变成计划执行。</div>';
  }
  DS.duePicker = function (current, onApply) {
    const init = current && current.kind !== 'none' ? current : { kind: 'date', date: S.browse || U.TODAY, time: '17:00' };
    const st = { kind: init.kind === 'datetime' ? 'datetime' : 'date', date: init.date || U.TODAY, time: init.time || '17:00', cursor: (init.date || U.TODAY).slice(0, 7), view: 'grid' };
    const paint = () => {
      DS.dialog({
        title: '设置截止',
        width: 384,
        body: dueBody(st),
        foot: '<button class="btn ghost" type="button" data-clear>清除截止</button><div class="sp"></div>' +
          '<button class="btn" type="button" data-c>取消</button><button class="btn primary" type="button" data-ok>应用</button>',
        onMount: (root, close) => {
          root.querySelectorAll('[data-qd]').forEach((b) => b.onclick = () => { st.date = b.dataset.qd; st.cursor = st.date.slice(0, 7); paint(); });
          root.querySelectorAll('[data-k]').forEach((b) => b.onclick = () => { st.kind = b.dataset.k; paint(); });
          root.querySelectorAll('[data-d]').forEach((b) => b.onclick = () => { st.date = b.dataset.d; st.cursor = st.date.slice(0, 7); paint(); });
          root.querySelectorAll('[data-step]').forEach((b) => b.onclick = () => { const d = U.parseISO(st.cursor + '-01'); d.setMonth(d.getMonth() + (+b.dataset.step)); st.cursor = d.getFullYear() + '-' + U.pad(d.getMonth() + 1); paint(); });
          root.querySelectorAll('[data-far]').forEach((b) => b.onclick = () => { st.view = b.dataset.far; paint(); });
          root.querySelectorAll('[data-ym]').forEach((b) => b.onclick = () => { const d = U.parseISO(st.cursor + '-01'); d.setMonth(d.getMonth() + (+b.dataset.ym)); st.cursor = d.getFullYear() + '-' + U.pad(d.getMonth() + 1); paint(); });
          root.querySelectorAll('[data-month]').forEach((b) => b.onclick = () => { st.cursor = b.dataset.month; st.view = 'grid'; paint(); });
          root.querySelectorAll('[data-year]').forEach((b) => b.onclick = () => { st.cursor = b.dataset.year + st.cursor.slice(4); st.view = 'month'; paint(); });
          const t = root.querySelector('[data-t]');
          if (t) t.oninput = () => { st.time = t.value || '17:00'; };
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-clear]').onclick = () => { close(); onApply({ kind: 'none', date: null, time: null }); };
          root.querySelector('[data-ok]').onclick = () => {
            close();
            onApply({ kind: st.kind, date: st.date, time: st.kind === 'datetime' ? st.time : null });
          };
        },
      });
    };
    paint();
  };

  /* ---------- Schedule picker: TaskAllocation only ---------- */
  DS.schedulePicker = function (todo, apply, opts) {
    opts = opts || {};
    const base = opts.date || S.browse || U.TODAY;
    const first = (todo.allocs || [])[0];
    const st = {
      date: base,
      start: opts.start || (first ? first.start : ''),
      end: opts.end || (first ? first.end : ''),
      cursor: base.slice(0, 7), view: 'grid', exact: !!opts.start,
    };
    const dayBusy = (d) => DS.blocksOn(d).map((b) => ({ start: b.start, end: b.end, type: b.type, title: b.title }));
    const paint = () => {
      const busy = dayBusy(st.date);
      const dur = st.start && st.end ? U.durTxt(st.start, st.end) : '';
      DS.dialog({
        title: '计划执行时间',
        width: 392,
        body: monthBody({ view: st.view, cursor: st.cursor, sel: st.date, marks: (d) => DS.hasContent(d) }) +
          '<div class="section-h" style="margin-top:14px"><b>时段</b><span style="font-size:11px;color:var(--muted)">' + U.md(st.date) + ' · 周' + U.wd(st.date) + '</span></div>' +
          '<div class="time-row" style="margin:0 0 6px"><label>开始</label><input class="tinput" type="time" data-s value="' + (st.start || '') + '">' +
          '<span style="color:var(--muted);font-size:11px">至</span><input class="tinput" type="time" data-e value="' + (st.end || '') + '">' +
          (dur ? '<span class="badge plan">' + dur + '</span>' : '') + '</div>' +
          '<div class="quick">' + [['30 分钟', 30], ['1 小时', 60], ['2 小时', 120], ['4 小时', 240]].map(([l, n]) =>
            '<button type="button" data-len="' + n + '">' + l + '</button>').join('') + '</div>' +
          (busy.length ? '<div class="day-slots"><span style="font-size:10px;letter-spacing:.08em">当天已有安排</span>' + busy.map((b) =>
            '<span class="day-slot"><b>' + b.start + '–' + b.end + '</b>' + esc(b.title) + (b.type === 'alloc' ? ' · 计划' : ' · 日程') + '</span>').join('') + '</div>' :
            '<div class="ok-note">' + U.md(st.date) + ' 这天还没有任何日程或计划。</div>') +
          '<div class="ok-note">计划执行决定「什么时候做」，截止决定「最晚什么时候完成」。修改这里不会改 Deadline。</div>',
        foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>应用</button>',
        onMount: (root, close) => {
          const setEnd = (n) => { if (!st.start) st.start = '09:00'; const m = U.mins(st.start) + n; st.end = U.clock(Math.min(1430, m)); paint(); };
          root.querySelectorAll('[data-d]').forEach((b) => b.onclick = () => { st.date = b.dataset.d; st.cursor = st.date.slice(0, 7); paint(); });
          root.querySelectorAll('[data-step]').forEach((b) => b.onclick = () => { const d = U.parseISO(st.cursor + '-01'); d.setMonth(d.getMonth() + (+b.dataset.step)); st.cursor = d.getFullYear() + '-' + U.pad(d.getMonth() + 1); paint(); });
          root.querySelectorAll('[data-far]').forEach((b) => b.onclick = () => { st.view = b.dataset.far; paint(); });
          root.querySelectorAll('[data-ym]').forEach((b) => b.onclick = () => { const d = U.parseISO(st.cursor + '-01'); d.setMonth(d.getMonth() + (+b.dataset.ym)); st.cursor = d.getFullYear() + '-' + U.pad(d.getMonth() + 1); paint(); });
          root.querySelectorAll('[data-month]').forEach((b) => b.onclick = () => { st.cursor = b.dataset.month; st.view = 'grid'; paint(); });
          root.querySelectorAll('[data-year]').forEach((b) => b.onclick = () => { st.cursor = b.dataset.year + st.cursor.slice(4); st.view = 'month'; paint(); });
          root.querySelectorAll('[data-len]').forEach((b) => b.onclick = () => setEnd(+b.dataset.len));
          const s = root.querySelector('[data-s]'), e = root.querySelector('[data-e]');
          if (s) s.oninput = () => { st.start = s.value; const n = st.end ? U.mins(st.end) - U.mins(s.value) : 0; if (n <= 0) st.end = U.clock(U.mins(s.value) + 60); st.exact = true; };
          if (s) s.onchange = () => paint();
          if (e) e.oninput = () => { st.end = e.value; };
          if (e) e.onchange = () => paint();
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-ok]').onclick = () => {
            const start = st.start || '09:00'; const end = st.end || U.clock(U.mins(start) + 60);
            if (U.mins(end) <= U.mins(start)) { const n = root.querySelector('.ov-f'); const hint = root.querySelector('[data-ok]'); hint.disabled = true; n.insertBefore(Object.assign(document.createElement('span'), { textContent: '结束需晚于开始', style: 'font-size:11px;color:var(--err);margin-right:8px' }), hint); return; }
            close();
            apply({ date: st.date, start, end });
          };
        },
      });
    };
    paint();
  };

  /* ---------- Event Time picker: range + all-day ---------- */
  DS.eventTimePicker = function (ev, apply) {
    const sd = ev ? ev.start.slice(0, 10) : S.browse;
    const st = {
      date: sd, endDate: ev && ev.allDay ? ev.end.slice(0, 10) : sd,
      start: ev && !ev.allDay ? ev.start.slice(11, 16) : '09:00',
      end: ev && !ev.allDay ? ev.end.slice(11, 16) : '10:00',
      allDay: !!(ev && ev.allDay), cursor: sd.slice(0, 7), view: 'grid', which: 'start',
    };
    const paint = () => {
      DS.dialog({
        title: '日程时间',
        width: 400,
        body: '<div class="pick-seg" style="margin-bottom:10px"><button type="button" data-ad="0"' + (!st.allDay ? ' class="on"' : '') + '>指定时段</button>' +
          '<button type="button" data-ad="1"' + (st.allDay ? ' class="on"' : '') + '>全天</button></div>' +
          '<div class="quick" style="margin-bottom:8px">' +
            '<button type="button" data-which="start"' + (st.which === 'start' ? ' class="on"' : '') + '>开始日期 · ' + U.md(st.date) + '</button>' +
            (st.allDay ? '<button type="button" data-which="end"' + (st.which === 'end' ? ' class="on"' : '') + '>结束日期 · ' + U.md(st.endDate) + '</button>' : '') +
          '</div>' + monthBody({ view: st.view, cursor: st.cursor, sel: st.which === 'start' ? st.date : st.endDate, marks: null }) +
          (!st.allDay ? '<div class="time-row"><label>开始</label><input class="tinput" type="time" data-s value="' + st.start + '"><span style="color:var(--muted);font-size:11px">至</span><input class="tinput" type="time" data-e value="' + st.end + '"></div>' : '') +
          '<div class="ok-note">' + (st.allDay ? '全天日程会显式保存 isAllDay，不靠 00:00 推断。' : '跨日时段允许结束晚于开始日期；这里只改日程时间。') + '</div>',
        foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>应用</button>',
        onMount: (root, close) => {
          root.querySelectorAll('[data-ad]').forEach((b) => b.onclick = () => { st.allDay = b.dataset.ad === '1'; if (st.allDay) st.endDate = st.date; paint(); });
          root.querySelectorAll('[data-which]').forEach((b) => b.onclick = () => { st.which = b.dataset.which; st.cursor = (st.which === 'start' ? st.date : st.endDate).slice(0, 7); paint(); });
          root.querySelectorAll('[data-d]').forEach((b) => b.onclick = () => {
            if (st.which === 'start') { if (st.endDate < b.dataset.d) st.endDate = b.dataset.d; st.date = b.dataset.d; }
            else { if (b.dataset.d < st.date) st.date = b.dataset.d; st.endDate = b.dataset.d; }
            st.cursor = b.dataset.d.slice(0, 7); paint();
          });
          root.querySelectorAll('[data-step]').forEach((b) => b.onclick = () => { const d = U.parseISO(st.cursor + '-01'); d.setMonth(d.getMonth() + (+b.dataset.step)); st.cursor = d.getFullYear() + '-' + U.pad(d.getMonth() + 1); paint(); });
          root.querySelectorAll('[data-far]').forEach((b) => b.onclick = () => { st.view = b.dataset.far; paint(); });
          root.querySelectorAll('[data-ym]').forEach((b) => b.onclick = () => { const d = U.parseISO(st.cursor + '-01'); d.setMonth(d.getMonth() + (+b.dataset.ym)); st.cursor = d.getFullYear() + '-' + U.pad(d.getMonth() + 1); paint(); });
          root.querySelectorAll('[data-month]').forEach((b) => b.onclick = () => { st.cursor = b.dataset.month; st.view = 'grid'; paint(); });
          root.querySelectorAll('[data-year]').forEach((b) => b.onclick = () => { st.cursor = b.dataset.year + st.cursor.slice(4); st.view = 'month'; paint(); });
          const s = root.querySelector('[data-s]'), e = root.querySelector('[data-e]');
          if (s) s.oninput = () => { st.start = s.value; };
          if (e) e.oninput = () => { st.end = e.value; };
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-ok]').onclick = () => {
            if (!st.allDay && U.mins(st.end) <= U.mins(st.start)) { alert('结束时间需要晚于开始时间'); return; }
            close();
            apply(st.allDay
              ? { allDay: true, start: st.date + 'T00:00', end: st.endDate + 'T23:59', date: st.date, endDate: st.endDate }
              : { allDay: false, start: st.date + 'T' + st.start, end: st.date + 'T' + st.end });
          };
        },
      });
    };
    paint();
  };

  /* ---------- Repeat editor (frequency only, never RRULE) ---------- */
  const REPEAT = {
    todo: [['none', '不重复'], ['daily', '每天'], ['weekly', '每周'], ['monthly', '每月']],
    event: [['none', '不重复'], ['daily', '每天'], ['weekly', '每周'], ['monthly', '每月']],
  };
  DS.repeatPicker = function (current, apply) {
    let val = current || 'none';
    DS.dialog({
      title: '重复',
      width: 348,
      body: '<div class="quick" style="flex-direction:column;align-items:stretch;gap:2px">' + REPEAT.todo.map(([k, l]) =>
        '<button type="button" data-r="' + k + '" style="justify-content:space-between;height:34px;' + (val === k ? 'border-color:var(--ink);background:var(--surf2);font-weight:600' : '') + '">' + l + (val === k ? '<span style="color:var(--accent)">' + I('check', 13) + '</span>' : '') + '</button>').join('') + '</div>' +
        '<div class="ok-note">重复系列的标题、日历、优先级、标签等在这里修改；完成某一次不会影响整个系列。</div>',
      onMount: (root, close) => {
        root.querySelectorAll('[data-r]').forEach((b) => b.onclick = () => { close(); apply(b.dataset.r); });
      },
    });
  };

  /* ---------- Reminder list editor (multiple) ---------- */
  const OFFSETS = [[0, '准时'], [5, '提前 5 分钟'], [15, '提前 15 分钟'], [30, '提前 30 分钟'], [60, '提前 1 小时'], [1440, '提前 1 天']];
  DS.reminderEditor = function (target, apply) {
    const list = (target.reminders || []).slice();
    const paint = () => {
      DS.dialog({
        title: '提醒',
        width: 380,
        body: '<div class="section-h"><b>已有提醒</b><span style="font-size:11px;color:var(--muted)">' + list.length + ' 条</span></div>' +
          (list.length ? list.map((r, i) => '<div class="opt-row"><span style="flex:1">' + (OFFSETS.find((o) => o[0] === r.offset) || [0, '提前 ' + r.offset + ' 分钟'])[1] + ' · 绝对触发</span>' +
            '<button class="chip" type="button" data-del="' + i + '">' + I('x', 11) + '移除</button></div>').join('') :
            '<div class="ok-note" style="margin:0 0 8px">暂无提醒。提醒是绝对触发时间，可有多条。</div>') +
          '<div class="section-h" style="margin-top:14px"><b>添加</b></div><div class="quick">' +
          OFFSETS.map(([n, l]) => '<button type="button" data-add="' + n + '">' + l + '</button>').join('') + '</div>' +
          '<label class="opt-row" style="border-bottom:0"><span style="flex:1;color:var(--muted);font-size:11.5px">自定义分钟数</span>' +
          '<input class="tinput" type="number" min="0" step="5" placeholder="分钟" data-custom style="width:96px"></label>',
        foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>应用</button>',
        onMount: (root, close) => {
          root.querySelectorAll('[data-del]').forEach((b) => b.onclick = () => { list.splice(+b.dataset.del, 1); paint(); });
          root.querySelectorAll('[data-add]').forEach((b) => b.onclick = () => { list.push({ id: DS.uid('r'), offset: +b.dataset.add }); paint(); });
          const cu = root.querySelector('[data-custom]');
          cu.onchange = () => { const n = +cu.value; if (n >= 0 && n <= 10080) { list.push({ id: DS.uid('r'), offset: n }); cu.value = ''; paint(); } };
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-ok]').onclick = () => { close(); apply(list); };
        },
      });
    };
    paint();
  };

  /* ---------- Calendar chooser (lightweight; applies on click) ---------- */
  DS.calendarPicker = function (current, onPick, anchor) {
    const body = '<div style="display:flex;flex-direction:column;gap:2px">' + DS.D.calendars.map((c) =>
      '<button type="button" data-cal="' + c.id + '" style="display:flex;align-items:center;gap:9px;height:38px;padding:0 8px;border-radius:5px;font-size:12.5px' + (c.id === current ? ';background:var(--surf2);font-weight:600' : '') + '">' +
      '<span class="sw2" style="width:16px;height:16px"><i style="background:' + (DS.isDark() ? c.dcolor : c.color) + '"></i></span>' + esc(c.name) +
      (c.id === DS.D.defaultCal ? '<span class="def" style="margin-left:auto">默认</span>' : (c.id === current ? '<span style="margin-left:auto;color:var(--accent)">' + I('check', 12) + '</span>' : '')) +
      '</button>').join('') + '</div>' +
      '<div class="ok-note">这里只改这个对象的归属；默认日历在设置 → 日历里管理。</div>';
    if (anchor && !DS.isMobile()) {
      const r = anchor.getBoundingClientRect();
      DS.popover({ x: r.left - 140, y: r.bottom + 4, width: 250, body, onMount: (root, close) => {
        root.querySelectorAll('[data-cal]').forEach((b) => b.onclick = () => { close(); onPick(b.dataset.cal); });
      } });
    } else {
      DS.dialog({ title: '日历', width: 320, body, onMount: (root, close) => {
        root.querySelectorAll('[data-cal]').forEach((b) => b.onclick = () => { close(); onPick(b.dataset.cal); });
      } });
    }
  };

  /* ---------- Priority (four levels, one tap, never a dead overlay) ---------- */
  DS.setPriority = function (todo, p) { todo.priority = p; DS.persist(); DS.render(); };

  /* ---------- Tag editor (multi, removable with undo) ---------- */
  DS.tagEditor = function (target, apply) {
    if (!target.tags) target.tags = [];
    let q = '';
    const paint = () => {
      const avail = DS.D.tags.filter((t) => !target.tags.includes(t.name) && (!q || t.name.includes(q)));
      const chosen = target.tags.slice();
      DS.dialog({
        title: '标签',
        width: 360,
        body: '<div style="display:flex;flex-wrap:wrap;gap:5px;min-height:30px;margin-bottom:10px">' + (chosen.length ? chosen.map((n) =>
          '<span class="chip" style="height:26px">' + esc(n) + '<button class="x" type="button" data-rm="' + esc(n) + '" aria-label="移除 ' + esc(n) + '">' + I('x', 11) + '</button></span>').join('') :
          '<span style="font-size:11.5px;color:var(--muted)">还没有标签</span>') + '</div>' +
          '<input id="tagq" placeholder="搜索或新建标签…" style="height:34px;width:100%;border:1px solid var(--border);border-radius:6px;padding:0 10px;font-size:12.5px;background:var(--surface)" value="' + esc(q) + '">' +
          '<div style="display:flex;flex-wrap:wrap;gap:5px;margin-top:10px">' +
          avail.map((t) => '<button class="chip" type="button" data-add="' + esc(t.name) + '"><span style="width:7px;height:7px;border-radius:50%;background:' + t.color + ';display:inline-block"></span>' + esc(t.name) + '</button>').join('') +
          (q && !DS.D.tags.some((t) => t.name === q) ? '<button class="chip" type="button" data-new style="border-style:dashed">+ 新建「' + esc(q) + '」</button>' : '') + '</div>' +
          '<div class="ok-note">移除标签即时生效，可从底部提示撤销。</div>',
        foot: '<div class="sp"></div><button class="btn primary" type="button" data-ok>完成</button>',
        onMount: (root, close) => {
          const commit = () => { close(); apply(target.tags.slice()); };
          const inp = root.querySelector('#tagq');
          inp.oninput = () => { q = inp.value.trim(); const pos = inp.selectionStart; paint(); const el = document.querySelector('#tagq'); if (el) { el.focus(); el.setSelectionRange(pos, pos); } };
          root.querySelectorAll('[data-rm]').forEach((b) => b.onclick = () => {
            const name = b.dataset.rm; target.tags = target.tags.filter((n) => n !== name);
            DS.toast('已移除标签「' + name + '」', '撤销', () => { target.tags.push(name); apply(target.tags.slice()); });
            paint();
          });
          root.querySelectorAll('[data-add]').forEach((b) => b.onclick = () => { target.tags.push(b.dataset.add); q = ''; paint(); });
          const nw = root.querySelector('[data-new]');
          if (nw) nw.onclick = () => {
            DS.D.tags.push({ id: DS.uid('tg'), name: q, color: '#5F7183' }); target.tags.push(q); q = ''; DS.persist(); paint();
          };
          root.querySelector('[data-ok]').onclick = commit;
          root.querySelector('.ov-b').addEventListener('click', (e) => { if (e.target === root.querySelector('.ov-b')) {} });
        },
      });
    };
    paint();
  };
})();

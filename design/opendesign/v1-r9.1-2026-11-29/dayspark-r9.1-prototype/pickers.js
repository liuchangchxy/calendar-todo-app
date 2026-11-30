/* DaySpark R9.1 · pickers — four date surfaces with deliberately different contracts.
   Browse: point-click, writes immediately. Due / Schedule / Event Time: drafts,
   only Apply writes. Esc / scrim / swipe / back all mean cancel.
   Times are full local timestamps: 'YYYY-MM-DDTHH:MM' started, end may cross midnight. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  const WD_LABEL = ['一', '二', '三', '四', '五', '六', '日'];

  /* ---------- shared calendar grid with year/month far jump ---------- */
  function monthBody(st) {
    const cur = st.cursor;
    const y = +cur.slice(0, 4), m = +cur.slice(5, 7);
    const first = cur + '-01';
    const start = U.weekStart(first);
    const days = Array.from({ length: 42 }, (_, i) => U.addD(start, i));
    if (st.view === 'month') {
      let h = '<div class="cal-pick"><div class="cp-years"><button type="button" data-fy="-1" aria-label="上一年">' + I('chevL', 14) + '</button><b>' + y + ' 年</b><button type="button" data-fy="1" aria-label="下一年">' + I('chevR', 14) + '</button></div>' +
        '<div class="cp-far" style="grid-template-columns:repeat(4,1fr)">';
      for (let i = 1; i <= 12; i++) h += '<button type="button" data-month="' + y + '-' + U.pad(i) + '" class="' + (m === i ? 'sel' : '') + '">' + i + ' 月</button>';
      return h + '</div></div>';
    }
    if (st.view === 'year') {
      const base = Math.floor(y / 12) * 12;
      let h = '<div class="cal-pick"><div class="cp-years"><button type="button" data-fy="-12" aria-label="上一组">' + I('chevL', 14) + '</button><b>' + base + '–' + (base + 11) + '</b><button type="button" data-fy="12" aria-label="下一组">' + I('chevR', 14) + '</button></div>' +
        '<div class="cp-far" style="grid-template-columns:repeat(4,1fr)">';
      for (let i = 0; i < 12; i++) h += '<button type="button" data-year="' + (base + i) + '" class="' + (base + i === y ? 'sel' : '') + '">' + (base + i) + '</button>';
      return h + '</div></div>';
    }
    let html = '<div class="cal-pick"><div class="cp-head"><button type="button" data-step="-1" aria-label="上个月">' + I('chevL', 13) + '</button>' +
      '<button type="button" class="cp-title" data-far="month">' + y + ' 年 ' + m + ' 月' + I('chevD', 10) + '</button>' +
      '<button type="button" data-step="1" aria-label="下个月">' + I('chevR', 13) + '</button></div>' +
      '<div class="cp-wd">' + WD_LABEL.map((w) => '<span>' + w + '</span>').join('') + '</div><div class="cp-grid">';
    days.forEach((d) => {
      const out = d.slice(0, 7) !== cur;
      const cls = 'cp-cell' + (out ? ' out' : '') + (d === U.TODAY ? ' today' : '') + (st.sel === d ? ' sel' : '') + (st.between && st.between(d) ? ' rm' : '');
      const mk = st.marks && !out && st.marks(d) ? '<span class="d2"></span>' : '';
      html += '<button type="button" class="' + cls + '" data-d="' + d + '" aria-label="' + U.ymd(d) + '">' + (+d.slice(8)) + mk + '</button>';
    });
    return html + '</div></div>';
  }

  /* Bind every month-nav control against a state object + repaint */
  function bindMonth(root, st, repaint) {
    root.querySelectorAll('[data-step]').forEach((b) => b.onclick = () => { st.cursor = U.safeMonth(st.cursor + '-01', +b.dataset.step).slice(0, 7); repaint(); });
    root.querySelectorAll('[data-far]').forEach((b) => b.onclick = () => { st.view = b.dataset.far; repaint(); });
    root.querySelectorAll('[data-fy]').forEach((b) => b.onclick = () => {
      const yy = +st.cursor.slice(0, 4) + (+b.dataset.fy);
      st.cursor = yy + st.cursor.slice(4); repaint();
    });
    root.querySelectorAll('[data-month]').forEach((b) => b.onclick = () => { st.cursor = b.dataset.month; st.view = 'grid'; repaint(); });
    root.querySelectorAll('[data-year]').forEach((b) => b.onclick = () => { st.cursor = b.dataset.year + st.cursor.slice(4); st.view = 'month'; repaint(); });
  }

  /* ---------- Browse picker: only moves the Browse Date ---------- */
  DS.browsePicker = function () {
    const st = { view: 'grid', cursor: S.browse.slice(0, 7), sel: S.browse, marks: (d) => DS.hasContent(d) };
    const paint = () => {
      DS.dialog({
        title: '浏览日期',
        width: 372,
        body: '<div class="quick">' + [['今天', U.TODAY], ['明天', U.addD(U.TODAY, 1)], ['下周', U.addD(U.TODAY, 7)]].map(([l, d]) =>
          '<button type="button" data-q="' + d + '">' + l + '</button>').join('') + '</div>' + monthBody(st),
        foot: '<div class="sp"></div><span class="hint">点日期立即生效 · 只改浏览，不写数据</span>',
        onMount: (root, close) => {
          root.querySelectorAll('[data-d]').forEach((b) => b.onclick = () => { close(); S.browse = b.dataset.d; DS.captureScroll(); DS.render(); });
          root.querySelectorAll('[data-q]').forEach((b) => b.onclick = () => { close(); S.browse = b.dataset.q; DS.captureScroll(); DS.render(); });
          bindMonth(root, st, paint);
        },
      });
    };
    paint();
  };

  /* ---------- Due picker: draft, Apply writes ---------- */
  function quickDates() {
    const today = U.TODAY;
    const mon = U.mondayIndex(today); // 0=Mon
    /* U63: one shared weekend anchor. Saturday of this week; on Sunday the current
       weekend is today (the old formula jumped to next Saturday). */
    const weekend = U.weekendStart(today);
    return [['今天', today], ['明天', U.addD(today, 1)], ['本周末', weekend], ['下周', U.addD(today, 7 - mon)]];
  }
  DS.quickDates = quickDates;

  DS.duePicker = function (current, onApply) {
    const init = current && current.date ? current : { hasTime: false, date: S.browse || U.TODAY, time: null };
    const st = { date: init.date || U.TODAY, time: init.time || '17:00', hasTime: !!init.hasTime,
      cursor: (init.date || U.TODAY).slice(0, 7), view: 'grid', marks: null };
    const paint = () => {
      DS.dialog({
        title: '设置截止',
        width: 384,
        body: '<div class="quick">' + quickDates().map(([l, d]) => '<button type="button" data-qd="' + d + '"' + (st.date === d ? ' class="on"' : '') + '>' + l + '</button>').join('') + '</div>' +
          '<div class="pick-seg">' +
            '<button type="button" data-k="0"' + (!st.hasTime ? ' class="on"' : '') + '>仅日期</button>' +
            '<button type="button" data-k="1"' + (st.hasTime ? ' class="on"' : '') + '>日期 + 时间</button>' +
          '</div>' + monthBody({ view: st.view, cursor: st.cursor, sel: st.date, view2: 0 }) +
          (st.hasTime ? '<div class="time-row"><label>截止时刻</label><input class="tinput" type="time" value="' + st.time + '" data-t><span class="muted-sm">' + esc(U.md(st.date)) + '</span></div>' : '') +
          '<div class="ok-note">截止是约束，不占时间轴；它不会自动变成计划执行。</div>',
        foot: '<button class="btn ghost" type="button" data-clear>清除截止</button><div class="sp"></div>' +
          '<button class="btn" type="button" data-c>取消</button><button class="btn primary" type="button" data-ok>应用</button>',
        onMount: (root, close) => {
          root.querySelectorAll('[data-qd]').forEach((b) => b.onclick = () => { st.date = b.dataset.qd; st.cursor = st.date.slice(0, 7); paint(); });
          root.querySelectorAll('[data-k]').forEach((b) => b.onclick = () => { st.hasTime = b.dataset.k === '1'; paint(); });
          root.querySelectorAll('[data-d]').forEach((b) => b.onclick = () => { st.date = b.dataset.d; st.cursor = st.date.slice(0, 7); paint(); });
          bindMonth(root, st, paint);
          const t = root.querySelector('[data-t]');
          if (t) t.onchange = () => { st.time = t.value || '17:00'; };
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-clear]').onclick = () => { close(); onApply({ hasTime: false, date: null, time: null }); };
          root.querySelector('[data-ok]').onclick = () => {
            close();
            onApply(st.hasTime ? { hasTime: true, date: st.date, time: st.time } : { hasTime: false, date: st.date, time: null });
          };
        },
      });
    };
    paint();
  };

  /* ---------- Schedule picker: TaskAllocation, cross-day ---------- */
  function busyList(date) {
    return DS.blocksOn(date).map((b) => ({ start: b.start, end: b.end, title: b.title, type: b.type }));
  }
  DS.schedulePicker = function (opts, apply) {
    /* opts: {date, endDate, start, end, title, occDate} */
    opts = opts || {};
    const base = opts.date || S.browse || U.TODAY;
    const st = {
      date: base, endDate: opts.endDate || base,
      start: opts.start || '', end: opts.end || '',
      cursor: base.slice(0, 7), view: 'grid', which: 'start',
    };
    /* the end is a full stamp: a 23:00 start defaults to next-day 00:00 rather than
       a 24:00 clock on the same day (R30) */
    const endDefault = () => {
      if (st.end) return { endDate: st.endDate, end: st.end };
      const e0 = U.stampAddMin(U.stamp(st.date, st.start || '09:00'), 60);
      return { endDate: e0.slice(0, 10), end: e0.slice(11, 16) };
    };
    const startStamp = () => U.stamp(st.date, st.start || '09:00');
    const endStamp = () => { const e = endDefault(); return U.stamp(e.endDate, e.end); };
    const paint = (err) => {
      const busy = busyList(st.date);
      const endD = endDefault();
      const cross = endD.endDate !== st.date;
      const d = U.durMin(startStamp(), U.stamp(endD.endDate, endD.end));
      const dur = d > 0 ? (Math.floor(d / 60) ? Math.floor(d / 60) + ' 小时' : '') + (d % 60 ? (Math.floor(d / 60) ? ' ' : '') + d % 60 + ' 分钟' : '') : '';
      const dateBtn = (which, label, value) => '<button type="button" class="datechip' + (st.which === which ? ' on' : '') + '" data-which="' + which + '"><span class="k">' + label + '</span><span class="v">' + esc(U.md(value)) + ' · 周' + U.wd(value) + '</span></button>';
      DS.dialog({
        title: '计划执行时间',
        width: 400,
        body: '<div class="qtop">' + dateBtn('start', '开始', st.date) + dateBtn('end', '结束', endD.endDate) + '</div>' +
          monthBody({ view: st.view, cursor: st.cursor, sel: st.which === 'start' ? st.date : st.endDate }) +
          '<div class="time-row"><label>时刻</label>' +
            '<input class="tinput" type="time" data-s value="' + st.start + '" aria-label="开始时刻">' +
            '<span class="muted-sm">至</span><input class="tinput" type="time" data-e value="' + endDefault().end + '">' +
            (dur ? '<span class="badge plan">' + dur + (cross ? ' · 跨日' : '') + '</span>' : '') + '</div>' +
          '<div class="quick">' + [['30 分钟', 30], ['1 小时', 60], ['2 小时', 120], ['4 小时', 240]].map(([l, n]) =>
            '<button type="button" data-len="' + n + '">' + l + '</button>').join('') + '</div>' +
          (busy.length ? '<div class="day-slots"><span class="lab">当天已有安排</span>' + busy.map((b) =>
            '<span class="day-slot"><b>' + b.start + '–' + b.end + '</b>' + esc(b.title) + ' · ' + (b.type === 'alloc' ? '计划' : '日程') + '</span>').join('') +
            (cross ? '' : '') + '</div>' : '<div class="ok-note">' + esc(U.md(st.date)) + ' 这天还没有任何日程或计划。</div>') +
          (cross ? '<div class="ok-note warn">这段计划会跨到 ' + esc(U.md(st.endDate)) + '，两天都会显示。</div>' : '') +
          (err ? '<div class="field-err" role="alert">' + esc(err) + '</div>' : '') +
          '<div class="ok-note">计划执行决定「什么时候做」，截止决定「最晚什么时候完成」。修改这里不会改 Deadline。</div>',
        foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>应用</button>',
        onMount: (root, close) => {
          root.querySelectorAll('[data-which]').forEach((b) => b.onclick = () => { st.which = b.dataset.which; st.cursor = (st.which === 'start' ? st.date : st.endDate).slice(0, 7); paint(); });
          root.querySelectorAll('[data-d]').forEach((b) => b.onclick = () => {
            const d2 = b.dataset.d;
            if (st.which === 'start') { st.date = d2; if (st.endDate < d2) st.endDate = d2; }
            else { st.endDate = d2; if (d2 < st.date) st.date = d2; }
            st.cursor = d2.slice(0, 7); paint();
          });
          bindMonth(root, st, paint);
          const s = root.querySelector('[data-s]'), e = root.querySelector('[data-e]');
          if (s) s.onchange = () => {
            st.start = s.value; st.which = 'start';
            const a = U.stamp(st.date, st.start), b = U.stamp(st.endDate, st.end);
            if (U.durMin(a, b) <= 0) {
              const e0 = U.stampAddMin(a, 60);
              st.endDate = e0.slice(0, 10); st.end = e0.slice(11, 16);
            }
            paint();
          };
          if (e) e.onchange = () => {
            st.end = e.value; st.which = 'end';
            const a = U.stamp(st.date, st.start || '09:00'), b = U.stamp(st.endDate, st.end);
            if (!st.start) { paint(); return; }
            if (U.durMin(a, b) <= 0) { st.endDate = st.date; paint('结束需要晚于开始；同一天可跨到次日。'); return; }
            paint();
          };
          root.querySelectorAll('[data-len]').forEach((b) => b.onclick = () => {
            const n = +b.dataset.len; if (!st.start) { paint('先选开始时刻，再选时长。'); return; } const base2 = U.stamp(st.date, st.start);
            const ends = U.stampAddMin(base2, n);
            st.endDate = ends.slice(0, 10); st.end = ends.slice(11, 16); paint();
          });
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-ok]').onclick = () => {
            if (!st.start) { paint('先选一个开始时刻：计划需要明确的时间。'); return; }
            const a = U.stamp(st.date, st.start), b = U.stamp(endDefault().endDate, endDefault().end);
            if (U.durMin(a, b) <= 0) { paint('结束需要晚于开始；可以选次日。'); return; }
            close();
            apply({ date: a.slice(0, 10), start: a.slice(11, 16), endDate: b.slice(0, 10), end: b.slice(11, 16) });
          };
        },
      });
    };
    paint();
  };

  /* Repaint a picker without closing/reopening it: nodes stay the same, so a
     click that lands right after a repaint still hits the live handler. */

  /* ---------- Event Time picker: start & end datetime, all-day range ---------- */
  DS.eventTimePicker = function (value, apply, opts) {
    /* value: {allDay, start, end, date} — start/end are full stamps or date-only.
       opts.validate(candidate) returns an error string and keeps the editor open;
       U183 uses it so a zero-instance series is never written. */
    opts = opts || {};
    const v = value || {};
    const sd = v.start ? v.start.slice(0, 10) : (S.browse || U.TODAY);
    const ed = v.end ? v.end.slice(0, 10) : sd;
    const st = {
      allDay: !!v.allDay, date: sd, endDate: ed,
      start: v.start && v.start.length > 10 ? v.start.slice(11, 16) : '09:00',
      end: v.end && v.end.length > 10 ? v.end.slice(11, 16) : '10:00',
      cursor: sd.slice(0, 7), view: 'grid', which: 'start',
    };
    /* U64: one hour after 23:30 is the next day's 00:30. U.clock(1470) clamps to
       "24:00" and would save an impossible same-day end. */
    const autoEnd = (date, start) => {
      const s = U.stampAddMin(U.stamp(date, start), 60);
      return { date: s.slice(0, 10), time: s.slice(11, 16) };
    };
    const paint = (err) => {
      const sStamp = U.stamp(st.date, st.start), eStamp = U.stamp(st.endDate, st.end);
      const d = U.durMin(sStamp, eStamp);
      const dur = !st.allDay && d > 0 ? (Math.floor(d / 60) ? Math.floor(d / 60) + ' 小时' : '') + (d % 60 ? (Math.floor(d / 60) ? ' ' : '') + d % 60 + ' 分钟' : '') : '';
      const chip = (which, label, value) => '<button type="button" class="datechip' + (st.which === which ? ' on' : '') + '" data-which="' + which + '"><span class="k">' + label + '</span><span class="v">' + esc(U.md(value)) + ' 周' + U.wd(value) + '</span></button>';
      DS.dialog({
        title: '日程时间',
        width: 404,
        body: '<div class="pick-seg">' +
            '<button type="button" data-ad="0"' + (!st.allDay ? ' class="on"' : '') + '>指定时段</button>' +
            '<button type="button" data-ad="1"' + (st.allDay ? ' class="on"' : '') + '>全天</button></div>' +
          '<div class="qtop">' + chip('start', '开始', st.date) + chip('end', '结束', st.endDate) + '</div>' +
          monthBody({ view: st.view, cursor: st.cursor, sel: st.which === 'start' ? st.date : st.endDate }) +
          (!st.allDay ? '<div class="time-row"><label>时刻</label>' +
            '<input class="tinput" type="time" data-s value="' + st.start + '">' +
            '<span class="muted-sm">至</span><input class="tinput" type="time" data-e value="' + st.end + '">' +
            (dur ? '<span class="badge plan">' + dur + (st.endDate !== st.date ? ' · 跨日' : '') + '</span>' : '') + '</div>' : '') +
          (err ? '<div class="field-err" role="alert">' + esc(err) + '</div>' : '') +
          '<div class="ok-note">' + (st.allDay ? '全天日程显式保存 isAllDay，不靠 00:00 推断；结束日期包含当天。' : '跨日时段允许结束日期晚于开始日期。') + '</div>',
        foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>应用</button>',
        onMount: (root, close) => {
          root.querySelectorAll('[data-ad]').forEach((b) => b.onclick = () => {
            const ad = b.dataset.ad === '1';
            if (ad !== st.allDay) {
              /* R29: switching a multi-day timed range to all-day keeps both ends;
                 only a same-day range stays same-day */
              if (ad) { if (st.endDate < st.date) st.endDate = st.date; }
              else if (st.endDate === st.date) { const n = autoEnd(st.date, st.start); st.endDate = n.date; st.end = n.time; }
            }
            st.allDay = ad; paint();
          });
          root.querySelectorAll('[data-which]').forEach((b) => b.onclick = () => { st.which = b.dataset.which; st.cursor = (st.which === 'start' ? st.date : st.endDate).slice(0, 7); paint(); });
          root.querySelectorAll('[data-d]').forEach((b) => b.onclick = () => {
            const d2 = b.dataset.d;
            if (st.which === 'start') { st.date = d2; if (st.endDate < d2) st.endDate = d2; }
            else { st.endDate = d2; if (d2 < st.date) st.date = d2; }
            st.cursor = d2.slice(0, 7); paint();
          });
          bindMonth(root, st, paint);
          const s = root.querySelector('[data-s]'), e = root.querySelector('[data-e]');
          if (s) s.onchange = () => {
            st.start = s.value;
            const a = U.stamp(st.date, st.start), b = U.stamp(st.endDate, st.end);
            if (U.durMin(a, b) <= 0) { const n = autoEnd(st.date, st.start); st.endDate = n.date; st.end = n.time; }
            paint();
          };
          if (e) e.onchange = () => { st.end = e.value; paint(); };
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-ok]').onclick = () => {
            if (st.endDate < st.date) { paint('结束日期不能早于开始日期。'); return; }
            const cand = st.allDay
              ? { allDay: true, start: st.date + 'T00:00', end: st.endDate + 'T23:59', endDate: st.endDate }
              : { allDay: false, start: U.stamp(st.date, st.start), end: U.stamp(st.endDate, st.end) };
            if (!st.allDay && U.durMin(cand.start, cand.end) <= 0) { paint('结束时间需要晚于开始时间；可跨到次日。'); return; }
            /* the caller's real business check runs before anything is written */
            const verr = opts.validate ? opts.validate(cand) : '';
            if (verr) { paint(verr); return; }
            if (!st.allDay) {
              /* apply first, then close: a caller repaint must not eat the callback */
              apply(cand);
              setTimeout(close, 0);
            } else {
              close();
              apply(cand);
            }
          };
        },
      });
    };
    paint();
  };

  /* ---------- Repeat editor — real rules, natural language only ---------- */
  const FREQ = [['none', '不重复'], ['daily', '每天'], ['weekly', '每周'], ['monthly', '每月'], ['yearly', '每年']];
  /* U66: only a decimal-free integer inside the field's range may reach the model. */
  const posInt = (v, min, max) => {
    const s = String(v == null ? '' : v).trim();
    if (!/^\d+$/.test(s)) return null;
    const n = +s;
    return n >= min && n <= max ? n : null;
  };
  DS.repeatPicker = function (current, apply, opts) {
    opts = opts || {};
    const baseDate = opts.baseDate || U.TODAY;
    const seedWeekday = U.weekDayIdx(baseDate);
    const st = current
      ? { freq: current.freq, interval: posInt(current.interval, 1, 30) || 1, byWeekday: (current.byWeekday || []).slice(), until: current.until || null, count: current.count ? posInt(current.count, 1, 999) : null }
      : { freq: 'none', interval: 1, byWeekday: [seedWeekday], until: null, count: null };
    const paint = (err) => {
      const wk = st.byWeekday.length ? st.byWeekday : [seedWeekday];
      const body =
        '<div class="rep-list">' + FREQ.map(([k, l]) =>
          '<button type="button" data-r="' + k + '" class="rep-row' + (st.freq === k ? ' on' : '') + '"><span>' + l + '</span>' +
          (st.freq === k ? '<span class="tick">' + I('check', 12) + '</span>' : '') + '</button>').join('') + '</div>' +
        (st.freq !== 'none' ?
          '<div class="rep-row-lite"><label>每</label><input class="tinput num" type="number" min="1" max="30" step="1" value="' + st.interval + '" data-int><label>' +
          ({ daily: '天', weekly: '周', monthly: '个月', yearly: '年' }[st.freq]) + '一次</label></div>' : '') +
        (st.freq === 'weekly' ? '<div class="section-h" style="margin-top:12px"><b>在这些天</b></div><div class="wd-pick">' +
          [1, 2, 3, 4, 5, 6, 7].map((n) => '<button type="button" data-wd="' + n + '" class="' + (wk.includes(n) ? 'on' : '') + '">' + '周' + WD_LABEL[(n + 6) % 7] + '</button>').join('') + '</div>' : '') +
        (st.freq !== 'none' ? '<div class="section-h" style="margin-top:12px"><b>结束</b></div>' +
          '<div class="rep-end"><button type="button" data-end="0" class="' + (!st.until && !st.count ? 'on' : '') + '">永不结束</button>' +
          '<button type="button" data-end="1" class="' + (st.until ? 'on' : '') + '">指定日期</button>' +
          '<button type="button" data-end="2" class="' + (st.count ? 'on' : '') + '">指定次数</button>' +
          (st.until ? '<span class="until">至 ' + esc(U.md(st.until)) + '</span>' : '') + '</div>' +
          (st.until ? '<div style="margin-top:8px"><input type="date" class="tinput" data-until value="' + st.until + '" min="' + baseDate + '"></div>' : '') +
          (st.count ? '<div class="rep-row-lite" style="margin-top:8px"><label>共</label><input class="tinput num" type="number" min="1" max="999" step="1" value="' + st.count + '" data-count><label>次</label></div>' : '') : '') +
        (err ? '<div class="field-err" role="alert">' + esc(err) + '</div>' : '') +
        '<div class="ok-note">重复的标题、日历、优先级、标签属于整个系列；完成某一次只影响那一次。</div>';
      DS.dialog({
        title: '重复',
        width: 360,
        body,
        foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>应用</button>',
        onMount: (root, close) => {
          root.querySelectorAll('[data-r]').forEach((b) => b.onclick = () => {
            st.freq = b.dataset.r;
            if (st.freq === 'none') { st.until = null; st.byWeekday = []; }
            if (st.freq === 'weekly' && !st.byWeekday.length) st.byWeekday = [seedWeekday];
            paint();
          });
          const int = root.querySelector('[data-int]');
          /* U66: validate in place. A decimal or out-of-range value marks the field;
             Apply refuses it below instead of silently writing 2.5 occurrences. */
          if (int) int.oninput = () => {
            const n = posInt(int.value, 1, 30);
            int.classList.toggle('err', n == null);
            if (n != null) st.interval = n;
          };
          root.querySelectorAll('[data-wd]').forEach((b) => b.onclick = () => {
            const n = +b.dataset.wd;
            st.byWeekday = st.byWeekday.includes(n) ? st.byWeekday.filter((x) => x !== n) : st.byWeekday.concat([n]).sort();
            if (!st.byWeekday.length) st.byWeekday = [n];
            paint();
          });
          root.querySelectorAll('[data-end]').forEach((b) => b.onclick = () => {
            const mode = b.dataset.end;
            if (mode === '1') { st.until = st.until || U.addD(baseDate, 30); st.count = null; }
            else if (mode === '2') { st.count = st.count || 10; st.until = null; }
            else { st.until = null; st.count = null; }
            paint();
          });
          const un = root.querySelector('[data-until]');
          if (un) un.onchange = () => { st.until = un.value || null; paint(); };
          const cn = root.querySelector('[data-count]');
          if (cn) cn.oninput = () => {
            const n = posInt(cn.value, 1, 999);
            cn.classList.toggle('err', n == null);
            if (n != null) st.count = n;
          };
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-ok]').onclick = () => {
            if (st.freq === 'none') { close(); apply(null); return; }
            /* U66: read the real fields at Apply. Illegal values keep the dialog open
               with a named reason; the model never receives a fractional interval. */
            const ivEl = root.querySelector('[data-int]');
            const iv = posInt(ivEl ? ivEl.value : st.interval, 1, 30);
            if (iv == null) { paint('重复间隔需要 1–30 的正整数。'); return; }
            let count = null;
            if (st.count != null) {
              const cnEl = root.querySelector('[data-count]');
              count = posInt(cnEl ? cnEl.value : st.count, 1, 999);
              if (count == null) { paint('重复次数需要 1–999 的正整数。'); return; }
            }
            /* U173: the end date is judged against the REAL series start, never
               against today. An end before the start would produce no instance. */
            if (st.until && st.until < baseDate) { paint('结束日期不能早于系列开始 ' + U.md(baseDate) + '。'); return; }
            const nextRep = { freq: st.freq, interval: iv, byWeekday: st.freq === 'weekly' ? st.byWeekday.slice() : [], until: st.until || null, count: count };
            let hasOcc = false;
            DS.walkOccurrences(nextRep, baseDate, st.until || null, () => { hasOcc = true; return false; });
            if (!hasOcc) { paint('按当前规则，从系列开始日之后没有实际实例；请调整重复方式或结束日期。'); return; }
            close();
            apply(nextRep);
          };
        },
      });
    };
    paint();
  };

  /* ---------- Reminder list editor — absolute times, multiple, editable ---------- */
  const PRESETS = [[0, '准时'], [5, '提前 5 分钟'], [15, '提前 15 分钟'], [30, '提前 30 分钟'], [60, '提前 1 小时'], [1440, '提前 1 天']];
  /* anchorStamp: the moment the reminder offsets from (due or event start) */
  DS.reminderEditor = function (anchorStamp, currentList, apply) {
    let list = (currentList || []).map((r) => ({ id: r.id || DS.uid('r'), at: r.at })).filter((r) => r.at);
    /* no invented 09:00 anchor: absolute reminders work without a due; relative
       presets only appear when a real timed anchor exists (F补) */
    const base = anchorStamp || null;
    /* U65: "an hour from now" must be a real timestamp. U.clock clamps 23:30+60 to
       "24:00" and the date stayed today, producing an invalid 24:00 default. */
    const fallbackBase = base || U.stampAddMin(U.stamp(U.TODAY, U.clock(U.nowMin())), 60);
    const paint = () => {
      DS.dialog({
        title: '提醒',
        width: 392,
        body: '<div class="section-h"><b>已有提醒</b><span class="ct">' + list.length + '</span></div>' +
          (list.length ? list.map((r, i) =>
            '<div class="rem-row"><span class="dot"></span><span class="txt"><b>' + esc(U.rel(r.at.slice(0, 10))) + ' ' + r.at.slice(11, 16) + '</b>' +
            '<span>' + esc(U.md(r.at.slice(0, 10))) + ' · 绝对时间</span></span>' +
            '<button class="iconbtn sm" type="button" data-edit="' + i + '" aria-label="修改提醒">' + I('edit', 13) + '</button>' +
            '<button class="iconbtn sm" type="button" data-del="' + i + '" aria-label="删除提醒">' + I('trash', 13) + '</button></div>').join('') :
            '<div class="ok-note ok">还没有提醒。提醒是绝对时间，可以有多个。</div>') +
          '<div class="section-h" style="margin-top:14px"><b>添加</b>' + (base ? '<span class="ct">相对 ' + esc(U.md(base.slice(0, 10))) + ' ' + base.slice(11, 16) + '</span>' : '<span class="ct">绝对时间</span>') + '</div>' +
          (base ? '<div class="quick wrap">' + PRESETS.map(([n, l]) => '<button type="button" data-add="' + n + '">' + l + '</button>').join('') + '</div>' : '<div class="ok-note">这个对象没有定时截止或开始时间，因此只提供绝对提醒；不会伪造相对锚点。</div>') +
          '<div class="rem-custom"><label>自定义绝对时间</label><input type="date" class="tinput" data-ad-date value="' + fallbackBase.slice(0, 10) + '">' +
          '<input type="time" class="tinput" data-ad-time value="' + fallbackBase.slice(11, 16) + '"><button class="btn sm" type="button" data-addabs>添加</button></div>' +
          '<div class="ok-note">修改截止或日程时间不会自动改已有提醒；提醒需要你确认。</div>',
        foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>应用</button>',
        onMount: (root, close) => {
          root.querySelectorAll('[data-del]').forEach((b) => b.onclick = () => { list.splice(+b.dataset.del, 1); paint(); });
          root.querySelectorAll('[data-edit]').forEach((b) => b.onclick = () => {
            const i = +b.dataset.edit; const r = list[i];
            DS.dialog({
              title: '修改提醒',
              width: 340,
              body: '<div class="rem-custom col"><label>时间</label><input type="date" class="tinput" data-e-date value="' + r.at.slice(0, 10) + '">' +
                '<input type="time" class="tinput" data-e-time value="' + r.at.slice(11, 16) + '"></div>',
              foot: '<button class="btn" type="button" data-ec>取消</button><div class="sp"></div><button class="btn primary" type="button" data-eo>保存</button>',
              onMount: (r2, c2) => {
                /* Esc / scrim on this nested editor returns to the reminder list with
                   the other pending edits intact; only cancelling the outer editor
                   discards them (R49) */
                /* Esc, scrim, × and Cancel all land in onClose below: reopen the list
                   with the other pending edits intact instead of ending the editor */
                r2.querySelector('[data-ec]').onclick = () => c2(true);
                r2.querySelector('[data-eo]').onclick = () => {
                  const dd = r2.querySelector('[data-e-date]').value, tt = r2.querySelector('[data-e-time]').value;
                  if (!dd || !tt) return;
                  list[i].at = dd + 'T' + tt; c2(); setTimeout(paint, 0);
                };
              },
              onClose: (cancel) => { if (cancel) setTimeout(() => { if (!S.overlay) paint(); }, 0); },
            });
          });
          root.querySelectorAll('[data-add]').forEach((b) => b.onclick = () => {
            if (!base) return;
            const at = U.stampAddMin(base, -(+b.dataset.add));
            list.push({ id: DS.uid('r'), at });
            paint();
          });
          const ad = root.querySelector('[data-ad-date]'), at = root.querySelector('[data-ad-time]');
          const ab = root.querySelector('[data-addabs]');
          if (ab) ab.onclick = () => {
            const dd = ad.value, tt = at.value;
            if (!dd || !tt) return;
            list.push({ id: DS.uid('r'), at: dd + 'T' + tt });
            paint();
          };
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-ok]').onclick = () => { close(); apply(list.map((r) => ({ id: r.id, at: r.at }))); };
        },
      });
    };
    paint();
  };

  /* ---------- Calendar chooser ---------- */
  DS.calendarPicker = function (current, onPick, anchor) {
    const body = '<div class="cal-list">' + DS.D.calendars.map((c) =>
      '<button type="button" data-cal="' + c.id + '" class="cal-item' + (c.id === current ? ' on' : '') + '">' +
      '<span class="sw2"><i style="background:' + (DS.isDark() ? c.dcolor : c.color) + '"></i></span><span class="n">' + esc(c.name) + '</span>' +
      (c.id === DS.D.defaultCal ? '<span class="def">默认</span>' : (c.id === current ? '<span class="tick">' + I('check', 12) + '</span>' : '')) +
      '</button>').join('') + '</div>' +
      '<div class="ok-note">只改这个对象的归属；默认日历在设置 → 日历中管理。</div>';
    const opts = {
      title: '日历', width: 320, body,
      onMount: (root, close) => { root.querySelectorAll('[data-cal]').forEach((b) => b.onclick = () => { close(); onPick(b.dataset.cal); }); },
    };
    if (anchor && !DS.isMobile()) {
      const r = anchor.getBoundingClientRect();
      DS.popover({ x: r.left - 150, y: r.bottom + 4, width: 260, body, onMount: opts.onMount });
    } else DS.dialog(opts);
  };

  /* ---------- Priority ---------- */
  DS.setPriority = function (todo, p) { todo.priority = p; DS.persist(); DS.render(); };

  /* ---------- Tag editor — draft selection, Apply writes ----------
     U171: the search input is built ONCE. Typing only refreshes the two result
     rows, so focus, caret and an active IME composition survive; compositionend
     refreshes the results again for the committed text. */
  DS.tagEditor = function (currentIds, apply) {
    let chosen = (currentIds || []).slice();
    let q = '';
    let composing = false;
    const chipOf = (id) => '<span class="chip"><span class="sw" style="background:' + DS.tagCol(id) + '"></span>' + esc(DS.tagName(id)) +
      '<button class="x" type="button" data-rm="' + esc(id) + '" aria-label="移除 ' + esc(DS.tagName(id)) + '">' + I('x', 10) + '</button></span>';
    DS.dialog({
      title: '标签',
      width: 372,
      body: '<div class="tagrow" style="padding:0 0 10px" data-chosen></div>' +
        '<label class="srch"><span class="lb">搜索或新建</span><input data-q placeholder="标签名" aria-label="搜索标签"></label>' +
        '<div class="tagrow" style="margin-top:10px" data-avail></div>',
      foot: '<button class="btn" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>应用</button>',
      onMount: (root, close) => {
        const inp = root.querySelector('[data-q]');
        const chosenEl = root.querySelector('[data-chosen]');
        const availEl = root.querySelector('[data-avail]');
        const renderLists = () => {
          chosenEl.innerHTML = chosen.length
            ? chosen.map(chipOf).join('') + '<span class="hint">取消不会改变对象</span>'
            : '<span class="hint">还没有标签</span>';
          const avail = DS.D.tags.filter((t) => !chosen.includes(t.id) && (!q || t.name.includes(q)));
          availEl.innerHTML = avail.map((t) => '<button class="chip pick" type="button" data-add="' + esc(t.id) + '"><span class="sw" style="background:' + t.color + '"></span>' + esc(t.name) + '</button>').join('') +
            (q && !DS.D.tags.some((t) => t.name === q) ? '<button class="chip pick dashed" type="button" data-new>+ 新建「' + esc(q) + '」</button>' : '');
          chosenEl.querySelectorAll('[data-rm]').forEach((b) => b.onclick = () => { chosen = chosen.filter((x) => x !== b.dataset.rm); renderLists(); });
          availEl.querySelectorAll('[data-add]').forEach((b) => b.onclick = () => { chosen.push(b.dataset.add); q = ''; inp.value = ''; renderLists(); });
          const nw = availEl.querySelector('[data-new]');
          if (nw) nw.onclick = () => {
            const t = { id: DS.uid('tg'), name: q, color: '#5F7183' };
            DS.D.tags.push(t); DS.persist(); chosen.push(t.id); q = ''; inp.value = ''; renderLists();
          };
        };
        inp.oninput = () => { q = inp.value.trim(); if (!composing) renderLists(); };
        inp.addEventListener('compositionstart', () => { composing = true; });
        inp.addEventListener('compositionend', () => { composing = false; q = inp.value.trim(); renderLists(); });
        renderLists();
        root.querySelector('[data-c]').onclick = () => close(true);
        root.querySelector('[data-ok]').onclick = () => { close(); apply(chosen.slice()); };
      },
    });
  };

  /* ---------- Attachment editor (draft / direct) ---------- */
  DS.attachEditor = function (editing, target, apply) {
    let list = (editing && target ? target.attach || [] : []).map((f) => ({ ...f }));
    const paint = () => {
      DS.dialog({
        title: '附件',
        width: 392,
        body: (list.length ? list.map((f) =>
          '<div class="att"><div class="fi">' + I('file', 13) + '</div><div class="t"><b>' + esc(f.name) + '</b><span>' + DS.size(f.size) + ' · ' + (f.remote ? '已同步' : '仅本机') + '</span></div>' +
          '<button class="iconbtn sm" type="button" data-open="' + f.id + '" aria-label="打开 ' + esc(f.name) + '">' + I('external', 13) + '</button>' +
          '<button class="iconbtn sm" type="button" data-rm="' + f.id + '" aria-label="移除 ' + esc(f.name) + '">' + I('trash', 13) + '</button></div>').join('') :
          '<div class="ok-note">还没有附件。添加的文件仅在本次会话内可打开。</div>') +
          '<div style="display:flex;gap:6px;margin-top:10px"><button class="btn sm" type="button" data-add>' + I('attach', 12) + '添加文件</button></div>',
        foot: '<button class="btn" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>应用</button>',
        onMount: (root, close) => {
          root.querySelectorAll('[data-open]').forEach((b) => b.onclick = () => DS.openAttachment(b.dataset.open, list));
          root.querySelectorAll('[data-rm]').forEach((b) => b.onclick = () => { list = list.filter((f) => f.id !== b.dataset.rm); paint(); });
          root.querySelector('[data-add]').onclick = () => {
            DS.pickFile(null, (file) => {
              list.push(DS.storeLocalFile(file));
              paint();
            });
          };
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-ok]').onclick = () => { close(); apply(list); };
        },
      });
    };
    paint();
  };
})();

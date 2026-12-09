/* DaySpark R9.1 · composer — one draft for Todo and Event, quick and full share it. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ---------- NLP: only suggestions, never writes ---------- */
  function parseNLP(text, forType, baseDate) {
    let t = String(text || '');
    /* U62/U63: every phrase resolves against one explicit base day. Production uses
       the live today; the acceptance gate can pass a fixed Thursday/Sunday without
       touching the system clock. */
    const base = baseDate || U.TODAY;
    const out = { kind: null, date: null, start: null, end: null, dueTime: null, dateOnly: false, label: '' };
    // amounts like 提醒 15 分钟 earlier
    let m;

    // relative days
    const rel = [
      [/大后天/g, 3], [/后天/g, 2], [/明天|明日/g, 1], [/今天|今日/g, 0],
    ];
    let dayOffset = null;
    rel.forEach(([re, n]) => { if (re.test(t) && dayOffset == null) dayOffset = n; });
    if (dayOffset != null) out.date = U.addD(base, dayOffset);

    if (!out.date) {
      m = t.match(/(\d{1,4})\s*年\s*(\d{1,2})\s*月\s*(\d{1,2})\s*[日号]?/);
      if (m) { out.date = m[1] + '-' + U.pad(+m[2]) + '-' + U.pad(+m[3]); }
    }
    if (!out.date) {
      m = t.match(/(\d{1,2})\s*月\s*(\d{1,2})\s*[日号]/);
      if (m) { const y = base.slice(0, 4); const d = y + '-' + U.pad(+m[1]) + '-' + U.pad(+m[2]); out.date = d < base ? (String(+y + 1) + '-' + U.pad(+m[1]) + '-' + U.pad(+m[2])) : d; }
    }
    if (!out.date) {
      m = t.match(/(\d{1,2})\s*[日号]/);
      if (m) {
        /* U165: don't let JS Date carry "2 月 31 日" into March. If this month
           lacks the day, look for the nearest coming month that really has it. */
        const day = +m[1];
        let d = base.slice(0, 8) + U.pad(day);
        if (!DS.isRealDate(d)) out.dateError = '日期「' + day + ' 日」在 ' + U.md(base) + ' 所在月份不存在';
        else if (d < base) {
          let found = null;
          for (let k = 1; k <= 12; k++) {
            const cand = U.safeMonth(base.slice(0, 7) + '-01', k).slice(0, 8) + U.pad(day);
            if (DS.isRealDate(cand)) { found = cand; break; }
          }
          if (found) out.date = found; else out.dateError = '日期「' + day + ' 日」不存在';
        } else out.date = d;
      }
    }
    if (!out.date) {
      const names = { 一: 1, 二: 2, 三: 3, 四: 4, 五: 5, 六: 6, 日: 0, 天: 0 };
      m = t.match(/(下下|下)?周([一二三四五六日天])/);
      if (m) {
        const target = names[m[2]];
        if (m[1]) {
          /* U62: "下周三" means Wednesday of NEXT week, computed from next Monday's
             week boundary. Adding seven days to "the next Wednesday from today"
             skipped a week whenever that weekday was still ahead this week. */
          const weeks = m[1] === '下下' ? 2 : 1;
          const nextMon = U.addD(base, weeks * 7 - U.mondayIndex(base));
          out.date = U.addD(nextMon, (target + 6) % 7);
        } else {
          let delta = (target - U.parseISO(base).getDay() + 7) % 7;
          if (delta === 0) delta = 7;
          out.date = U.addD(base, delta);
        }
      } else if (/周末/.test(t)) {
        /* U63: "this weekend" is the current week's Saturday; on Sunday the current
           weekend is already today. "下周末" moves that same anchor one week on. */
        const w = U.weekendStart(base);
        out.date = /下+周末/.test(t) ? U.addD(w, 7) : w;
      } else if (/下+周|下周/.test(t)) {
        out.date = U.addD(base, 7 - U.mondayIndex(base));
      }
    }
    /* U165: the resolved calendar date must really exist (leap years included). */
    if (out.date && !DS.isRealDate(out.date)) { out.dateError = '日期「' + out.date + '」不存在'; out.date = null; }
    // times
    const clockM = t.match(/(上午|下午|晚上|中午|早上|傍晚|夜里)?\s*(\d{1,2}|[一二两三四五六七八九十]{1,3})(?:\s*[:：]\s*(\d{1,2})|\s*点(?:\s*(半|[\d一二两三四五六七八九十]{1,2}))?)/);
    const cnNum = (s) => { const m = { 一: 1, 二: 2, 两: 2, 三: 3, 四: 4, 五: 5, 六: 6, 七: 7, 八: 8, 九: 9, 十: 10 }; if (/^\d+$/.test(s)) return +s; if (s === '十') return 10; if (s.length === 2 && s[0] === '十') return 10 + m[s[1]]; if (s.length === 2 && s[1] === '十') return m[s[0]] * 10; if (s.length === 3 && s[1] === '十') return m[s[0]] * 10 + m[s[2]]; return m[s] || 0; };
    if (clockM) {
      let h = cnNum(clockM[2]);
      const min = clockM[3] ? +clockM[3] : clockM[4] === '半' ? 30 : clockM[4] ? cnNum(clockM[4]) : 0;
      const amp = clockM[1];
      if ((amp === '下午' || amp === '晚上' || amp === '傍晚' || amp === '夜里') && h < 12) h += 12;
      /* U164: an impossible clock is never wrapped or clamped into a real time.
         24:00 is a display boundary only, so it is not a persistable start. */
      if (h < 0 || h > 23 || min < 0 || min > 59) {
        out.timeError = '时刻「' + clockM[0].trim() + '」无效；需要在 00:00–23:59 之间';
      } else {
        out.start = U.pad(h) + ':' + U.pad(min);
        out.dateOnly = false;
        out.clockText = clockM[0];
      }
    }
    /* a bare clock reading is not a title: 「下午三点」 left behind after the
       preposition would otherwise become a one-character task name */
    if (out.clockText) t = t.replace(out.clockText, ' ');
    if (!out.date && out.start) out.date = base;

    m = t.match(/提醒\s*我?\s*(?:提前)?\s*(\d{1,3})\s*(分钟|小时)?/);
    if (m) out.remindMin = (+m[1]) * (m[2] === '小时' ? 60 : 1);

    /* U174: a reminder-only request ("给论文提前提醒 30 分钟") keeps its intent;
       it must not fall through to a guessed plan or a fabricated date. */
    if (!out.date && !out.start) {
      if (out.remindMin != null) return out;
      if (out.dateError || out.timeError) return out;
      return null;
    }
    if (out.date && !out.start && !forType) out.kind = 'due-date';
    if (out.date && out.start) out.kind = forType === 'event' ? 'event-time' : 'due-time';
    out.label = (out.date ? U.rel(out.date) : '') + (out.start ? ' ' + out.start + '（约 1 小时）' : '');
    return out;
  }
  DS.parseNLP = parseNLP;

  /* U64: a tapped slot without an explicit end is a real one-hour interval. At
     23:30 that means 00:30 the NEXT day, not a 24:00 clock on the same day. */
  function slotEndStamp(day, slot) {
    const st = (slot && slot.start) || '09:00';
    if (slot && slot.end) {
      return slot.end === '24:00' ? U.stamp(U.addD(day, 1), '00:00') : U.stamp(day, slot.end);
    }
    return U.stampAddMin(U.stamp(day, st), 60);
  }

  /* S30: shift a full interval onto another day, preserving its real length and
     whether it crossed midnight. Returns full stamps, never a spliced pair. */
  function shiftRange(ev, day, slot) {
    if (!day && !slot) return { start: ev.start, end: ev.end };
    const from = ev.start.slice(0, 10);
    const len = Math.max(1, U.durMin(ev.start, ev.end));
    if (slot) {
      const st = slot.start || '09:00';
      const start = U.stamp(day || from, st);
      return { start, end: U.stampAddMin(start, slot.end && slot.end !== '24:00' ? Math.max(1, U.mins(slot.end) - U.mins(st)) : 60) };
    }
    /* keep the same clock and duration on the new day; if it originally crossed
       midnight, the shifted interval still ends on the next day */
    const start = U.stamp(day, ev.start.slice(11, 16));
    return { start, end: U.stampAddMin(start, len) };
  }
  DS.shiftRange = shiftRange;

  /* ---------- draft rendering ---------- */  function chip(label, icon, on, attrs) {
    /* U73: every chip label is plain text. A location such as «A & B <3F>» must be
       displayed, never parsed as markup. */
    return '<button class="chip' + (on ? ' soft' : ' add') + '" type="button" ' + (attrs || '') + '>' + (icon ? I(icon, 11) : '') + esc(label) + '</button>';
  }
  function dueLabel(d) {
    if (!d || !d.date) return null;
    return (U.rel(d.date) === '今天' && d.hasTime ? '' : U.rel(d.date)) + (d.hasTime ? ' ' + d.time : '');
  }
  function draftChips(c) {
    const chips = [];
    if (c.type === 'todo') {
      const due = c.todo.due && c.todo.due.date ? dueLabel(c.todo.due) : null;
      chips.push(chip(due ? '截止 ' + due : '设置截止', 'calendar', !!due, 'data-f="due"'));
      const a = c.todo.alloc;
      chips.push(chip(a ? '安排 ' + (a.date === U.TODAY ? '今天' : U.md(a.date)) + ' ' + a.start : '安排时间', 'squareCheck', !!a, 'data-f="alloc"'));
      chips.push(chip(['无优先级', '低', '中', '高'][c.todo.priority], 'alert', c.todo.priority > 0, 'data-f="priority"'));
      if (c.todo.repeat) chips.push(chip(DS.repLabel(c.todo.repeat), 'repeat', true, 'data-f="repeat"'));
      else chips.push(chip('重复', 'repeat', false, 'data-f="repeat"'));
    } else {
      const e = c.event;
      chips.push(chip((e.allDay ? (U.rel(e.start.slice(0, 10)) + (e.end && e.end.slice(0, 10) !== e.start.slice(0, 10) ? '–' + U.md(e.end.slice(0, 10)) : '') + ' 全天')
        : U.rel(e.start.slice(0, 10)) + ' ' + e.start.slice(11, 16) + '–' + (e.end.slice(0, 10) !== e.start.slice(0, 10) ? U.mdShort(e.end.slice(0, 10)) + ' ' : '') + e.end.slice(11, 16)), 'calendar', true, 'data-f="time"'));
      chips.push(chip(e.loc ? e.loc : '地点', 'pin', !!e.loc, 'data-f="loc"'));
      if (e.repeat) chips.push(chip(DS.repLabel(e.repeat), 'repeat', true, 'data-f="repeat"'));
      else chips.push(chip('重复', 'repeat', false, 'data-f="repeat"'));
    }
    chips.push(chip(c.tags.length ? c.tags.length + ' 个标签' : '标签', 'tag', c.tags.length > 0, 'data-f="tags"'));
    chips.push(chip((c.reminders || []).length ? c.reminders.length + ' 条提醒' : '提醒', 'bell', (c.reminders || []).length > 0, 'data-f="remind"'));
    chips.push(chip((c.attachments || []).length ? c.attachments.length + ' 个附件' : '附件', 'attach', (c.attachments || []).length > 0, 'data-f="attach"'));
    if (c.origin === 'search') chips.push(chip('来自搜索', 'search', true, 'data-noop'));
    return chips.join('');
  }

  function moreRows(c) {
    const rows = [];
    rows.push('<div class="mrow"><span class="k">' + I('calendar', 12) + '日历</span><button class="v link" type="button" data-f="cal">' +
      '<span class="sw" style="background:' + DS.cat(c.cal).col + '"></span>' + esc(DS.calName(c.cal)) + (c.cal === DS.D.defaultCal ? '<span class="def">默认</span>' : '') + I('chevR', 11) + '</button></div>');
    if (c.type === 'todo') {
      rows.push('<div class="mrow"><span class="k">' + I('alert', 12) + '优先级</span><span class="seg-mini">' +
        [['无', 0], ['低', 1], ['中', 2], ['高', 3]].map(([l, n]) => '<button type="button" data-prio="' + n + '"' + (c.todo.priority === n ? ' class="on"' : '') + '>' + l + '</button>').join('') + '</span></div>');
    }
    rows.push('<div class="mrow col"><span class="k">' + I('note', 12) + '备注</span>' +
      '<textarea data-notes placeholder="补充说明…" rows="2">' + esc(c.notes || '') + '</textarea></div>');
    return rows.join('');
  }

  function draftHTML(c, mobile) {
    const isTodo = c.type === 'todo';
    const tags = (c.tags || []).map((id) => '<span class="chip sm"><span class="sw" style="background:' + DS.tagCol(id) + '"></span>' + esc(DS.tagName(id)) + '</span>').join('');
    const cls = mobile ? 'm-cdraft' : 'cdraft';
    return '<div class="' + cls + '" data-draft>' +
      '<div class="cd-top">' +
        '<div class="seg">' +
          '<button type="button" data-t="todo"' + (isTodo ? ' class="on"' : '') + '>待办</button>' +
          '<button type="button" data-t="event"' + (!isTodo ? ' class="on"' : '') + '>日程</button>' +
        '</div>' +
        '<div class="sp"></div>' +
        '<button class="iconbtn sm" type="button" data-more aria-label="' + (c.more ? '收起更多字段' : '展开更多字段') + '">' + (c.more ? I('chevD', 13) : I('dots', 14)) + '</button>' +
        '<button class="iconbtn sm" type="button" data-min aria-label="收起创建器">' + I('chevD', 13) + '</button>' +
        '<button class="x" type="button" data-discard aria-label="放弃草稿">' + I('x', 13) + '</button>' +
      '</div>' +
      '<div class="cd-input"><input data-title placeholder="' + (isTodo ? '要做什么？' : '日程标题') + '" value="' + esc(c.title) + '" aria-label="标题"></div>' +
      (c.nlp ? '<div class="sug" data-sug>' + c.nlp.chips.map((ch) =>
        '<button type="button" data-sug-act="' + ch.key + '">' + esc(ch.label) + '</button>').join('') + '</div>' : '') +
      '<div class="cd-chips">' + (tags || '') + draftChips(c) + '</div>' +
      (c.more ? '<div class="cd-more">' + moreRows(c) + '</div>' : '') +
      '<div class="cd-foot"><span class="hint">' + (isTodo ? 'Enter 创建待办 · 其余字段可稍后补' : 'Enter 创建日程') + '</span>' +
        '<div class="sp"></div>' +
        '<button class="btn sm ghost" type="button" data-cancel>取消</button>' +
        '<button class="btn sm primary" type="button" data-create>' + (isTodo ? '创建待办' : '创建日程') + '</button></div>' +
      '</div>';
  }
  DS.draftHTML = draftHTML;

  /* NLP suggestions for a text */
  function suggestionsFor(c) {
    const nlp = parseNLP(c.title, c.type === 'event' ? 'event' : null);
    /* U164/U165: an illegal clock/date never produces an applicable suggestion. */
    if (!nlp || (!nlp.date && !nlp.start) || nlp.dateError || nlp.timeError) { c.nlp = null; return; }
    nlp.source = c.title; /* S31: chips belong to the text that produced them */
    /* S31: a suggestion must never silently replace a field the user set by hand.
       Every chip that would overwrite a manual field is offered as an explicit
       "replace" action, and only that confirmation writes. */
    const m = c.manual || {};
    if (c.type === 'event') {
      const conflicts = !!(m.time || m.date || m.allDay);
      c.nlp = { data: nlp, chips: [
        { key: 'event-time', label: (conflicts ? '替换为 ' : '设为日程时间 ') + (nlp.date ? U.rel(nlp.date) : '') + (nlp.start ? ' ' + nlp.start : ''), act: 'time', replace: conflicts },
        { key: 'ignore', label: '忽略', act: 'ignore' },
      ] };
      return;
    }
    const dn = !!m.due;
    const an = !!(m.alloc || c.todo.alloc);
    c.nlp = { data: nlp, chips: [
      { key: 'due', label: (dn ? '替换截止为 ' : '设为截止 ') + nlp.label, act: 'due', replace: dn },
      { key: 'alloc', label: (an ? '替换安排为 ' : '安排时间 ') + nlp.label, act: 'alloc', replace: an },
      { key: 'ignore', label: '忽略', act: 'ignore' },
    ] };
  }

  /* ---------- open / close ---------- */
  DS.composerOrigin = () => (S.view === 'calendar' ? 'calendar' : S.view === 'todo' ? 'todo' : 'today');

  DS.openComposer = function (type, origin, opts) {
    opts = opts || {};
    origin = origin || DS.composerOrigin();
    if (opts.editing) {
      /* open in place, keep same draft and switch to edit mode */
      S.composer = opts.draft;
      S.composer.editing = true;
      S.composer.open = true;
      DS.render();
      return;
    }
    const existing = S.composer;
    /* One session draft. Reopening from another workspace shows the same draft
       instead of silently replacing it (B08). Only an explicit "new" action
       (opts.fresh) starts over — and then the user is asked first if a live
       draft would be lost. */
    /* the workspace bar opens a new item on purpose; Search / slot / row actions are
       explicit creations too. Distinguish them from passive navigation. */
    const wantsNew = !!opts.create;
    if (existing && wantsNew && DS.hasDraft()) {
      DS.confirmAction('现有草稿还在？', '当前有一份未提交的草稿。继续新建会把它覆盖；继续编辑草稿则不会丢失任何内容。', '保留草稿，继续编辑', () => DS.reopenComposer(), { danger: false, altLabel: '放弃旧草稿并新建', altFn: () => { DS.dropDraft(); DS.openComposer(type, origin, { ...opts, create: true }); } });
      return;
    }
    if (existing && !opts.fresh && !wantsNew) {
      existing.open = true;
      if (type && existing.type !== type && !existing.title && !DS.hasDraft()) existing.type = type;
      if (opts.title && !existing.title) existing.title = opts.title;
      if (opts.date && existing.type === 'event' && !existing.manual.date) {
        /* a workspace date hint must not overwrite a hand-edited range, and must keep
           the real duration across midnight (S30) */
        const sh = shiftRange(existing.event, opts.date, null);
        existing.event.start = sh.start; existing.event.end = sh.end;
      }
      if (DS.isMobile()) {
        if (S.mobStack.length) S.mobStack = [];
        if (S.mobTab !== existing.origin) S.mobTab = existing.origin;
        DS.openMobileComposer(existing);
      } else {
        if (S.view !== existing.origin) S.view = existing.origin;
        DS.render();
      }
      if (opts.slot) {
        /* the bar/dot continues an existing draft: only a draft that is still empty
           takes the tapped slot. An existing draft's own interval is never
           overwritten by a second write (S26/S29). */
        const day = opts.date || S.browse || U.TODAY;
        const st = opts.slot.start || '09:00';
        const endStamp = slotEndStamp(day, opts.slot);
        const endDate = endStamp.slice(0, 10), en = endStamp.slice(11, 16);
        if (DS.hasDraft(existing)) {
          DS.toast('已保留现有草稿；这段时间没有写入草稿。需要新对象请从「新建」或空槽重新开始。');
        } else {
          existing.event.start = U.stamp(day, st);
          existing.event.end = endStamp;
          existing.todo.alloc = { id: DS.uid('a'), date: day, start: st, end: en, endDate: endDate !== day ? endDate : null };
          existing.manual.time = true;
        }
        if (DS.isMobile()) DS.openMobileComposer(existing); else DS.render();
      }
      return;
    }
    if (existing && opts.fresh && DS.hasDraft()) {
      DS.confirmAction('现有草稿还在？', '当前有一份未提交的草稿。继续新建会把它覆盖。', '放弃旧草稿并新建', () => DS.openComposer(type, origin, { ...opts, fresh: true, keep: true }), { danger: true });
      return;
    }
    /* §6.1: Today/Todo entries default to Todo, Calendar defaults to Event */
    const d = DS.newDraft(type || (origin === 'calendar' ? 'event' : 'todo'), origin, opts);
    /* S30: move the whole interval, keep its real duration and its cross-midnight
       relation — never re-splice two clocks onto the start's day */
    if (opts.date) {
      const sh = shiftRange(d.event, opts.date, null);
      d.event.start = sh.start; d.event.end = sh.end;
    }
    /* a tapped blank hour prefills both ends, so "新建" starts on that slot */
    if (opts.slot) {
      const day = opts.date || S.browse || U.TODAY;
      const st = opts.slot.start || '09:00';
      /* S27/U64: the end is a complete stamp. A last-slot 24:00 becomes next-day
         00:00; a default hour after 23:00 becomes next-day 00:30. */
      const endStamp = slotEndStamp(day, opts.slot);
      const endDate = endStamp.slice(0, 10), en = endStamp.slice(11, 16);
      d.event.start = U.stamp(day, st);
      d.event.end = endStamp;
      d.todo.alloc = { id: DS.uid('a'), date: day, start: st, end: en, endDate: endDate !== day ? endDate : null };
    }
    if (opts.due) d.todo.due = opts.due;
    if (opts.title) d.title = opts.title;
    if (opts.cal) d.cal = opts.cal;
    d.open = true;
    S.composer = d;
    /* The unified composer is owned by its workspace bar. If a caller opens a
       composer for another workspace, go to that workspace so the surface is
       actually visible — never open an invisible draft. */
    if (DS.isMobile()) {
      if (origin === 'calendar' || origin === 'todo' || origin === 'today') {
        if (S.mobStack.length) S.mobStack = [];
        S.mobTab = origin; S.view = origin;
      }
      DS.openMobileComposer(d);
    } else if (origin === 'calendar' || origin === 'todo' || origin === 'today') {
      if (S.view !== origin) { DS.captureScroll(); S.view = origin; }
      DS.render();
    } else {
      DS.render();
    }
    setTimeout(() => { const el = document.querySelector('[data-draft] [data-title]'); if (el) el.focus(); }, 20);
  };

  DS.discardDraft = (silent) => {
    S.composer = null;
    const l = document.getElementById('layer');
    if (l && l.querySelector('.mob, .mdialog')) l.innerHTML = '';
    const wasSearch = !!(S.search && S.search.return);
    DS.render();
    if (wasSearch) { DS.closeComposer({ silent: true }); }
    if (!silent) DS.toast('草稿已放弃');
  };

  DS.closeComposer = (opts) => {
    opts = opts || {};
    const back = () => {
      /* S35: closing a draft that Search opened returns to the real Search state
         (query, selection, scroll, source workspace), keeping the draft */
      if (S.search && S.search.return && !(S.composer && S.composer.editing)) {
        const r = S.search.return;
        S.search.return = null; S.searchReturn = null;
        S.search.q = r.q; S.search.sel = r.sel; S.search.shown = r.shown;
        S.search.pendingScroll = r.scroll;
        S.view = r.origin === 'todo' || r.origin === 'calendar' ? r.origin : S.view;
        if (DS.isMobile()) S.mobTab = r.origin;
        S.search.open = true;
        DS.render();
        return true;
      }
      return false;
    };
    if (!S.composer) { if (DS.isMobile() && DS.clearMobileSheet) DS.clearMobileSheet(); back(); return; }
    if (S.composer.editing) { S.composer = null; if (DS.isMobile() && DS.clearMobileSheet) DS.clearMobileSheet(); DS.render(); return; }
    S.composer.open = false;
    /* the mobile sheet lives in the layer, not in the page tree: clear it explicitly
       so closing never leaves a ghost sheet over the workspace (C07) — the draft
       itself is kept for reopening */
    if (DS.isMobile() && DS.clearMobileSheet) DS.clearMobileSheet();
    if (back()) return;
    DS.render();
    if (!opts.silent && !DS.hasDraft()) { /* nothing typed: let it go quietly */ S.composer = null; DS.render(); }
  };
  /* U169: continuing a draft is a real navigation — the same draft object comes
     back in the workspace it belongs to, on desktop AND mobile, with every field
     intact. Merely flipping `open` left the composer invisible in another view. */
  DS.reopenComposer = () => {
    const c = S.composer;
    if (!c) return;
    c.open = true;
    const ws = ['today', 'todo', 'calendar'].indexOf(c.origin) >= 0 ? c.origin : null;
    if (DS.isMobile()) {
      if (S.mobStack.length) S.mobStack = [];
      if (ws) { S.mobTab = ws; S.view = ws; }
      DS.openMobileComposer(c);
    } else {
      if (ws && S.view !== ws) { DS.captureScroll(); S.view = ws; }
      DS.render();
    }
    setTimeout(() => { const el = document.querySelector('[data-draft] [data-title]'); if (el) el.focus(); }, 15);
  };

  /* ---------- create ---------- */
  function applyCreate(c) {
    if (c._saving) return false;
    if (!c.title.trim()) {
      void c;
      const input = document.querySelector('[data-draft] [data-title]');
      if (input) { input.focus(); input.classList.add('err'); }
      DS.toast('先写一个标题');
      return false;
    }
    c._saving = true;
    if (c.type === 'todo') {
      const t = {
        id: DS.uid('t'), title: c.title.trim(), notes: c.notes || '', cal: c.cal, priority: c.todo.priority || 0,
        tags: c.tags.slice(), due: c.todo.due && c.todo.due.date ? { ...c.todo.due } : { hasTime: false, date: null, time: null },
        repeat: c.todo.repeat || null, allocs: [],
        reminders: (c.reminders || []).slice(), subtasks: [], attach: (c.attachments || []).slice(), done: false,
      };
      if (t.repeat) {
        t.occStart = t.due.date || U.TODAY;
        t.occDone = {};
        /* U197: validate the FINAL anchor (the date the user left in the draft),
           not the rule as it looked when it was configured. A rule with no real
           instance keeps the draft and names the problem. */
        let hasOcc = false;
        DS.walkOccurrences(t.repeat, t.occStart, t.repeat.until || null, () => { hasOcc = true; return false; });
        if (!hasOcc) {
          c._saving = false;
          DS.toast('按当前重复规则，从 ' + U.md(t.occStart) + ' 起没有任何真实实例；请调整截止日期或重复规则后再创建', null, null, { ttl: 7500 });
          return false;
        }
      }
      /* the created object carries the whole plan interval, endDate included (B07).
         S/T03: when the todo is a series, the plan must name the real occurrence it
         serves — its own date if that is an instance, otherwise the series anchor. */
      if (c.todo.alloc && DS.allocValid(c.todo.alloc)) {
        const a = { id: DS.uid('a'), date: c.todo.alloc.date, start: c.todo.alloc.start, end: c.todo.alloc.end };
        if (c.todo.alloc.endDate && c.todo.alloc.endDate !== a.date) a.endDate = c.todo.alloc.endDate;
        /* U130/U197: link the plan to a real instance. The series anchor itself may be
           a weekday the rule excludes, so it is never used as a fake occurrence; if
           no instance exists the draft is kept and the user is told — no silent drop. */
        if (t.repeat) {
          const occ = DS.nearestOcc(t, a.date);
          if (!occ) {
            c._saving = false;
            DS.toast('这段计划（' + U.mdShort(a.date) + '）不在当前重复规则的任何实例上；请调整计划日期或重复规则后再创建', null, null, { ttl: 7500 });
            return false;
          }
          a.occDate = occ;
        }
        t.allocs.push(a);
      }
      DS.D.todos.unshift(t);
      /* a failed write must keep the input and never claim success (B09) */
      if (!DS.persist()) {
        DS.D.todos = DS.D.todos.filter((x) => x.id !== t.id);
        c._saving = false;
        DS.paintDraft(document.getElementById('layer') || document, c);
        DS.toast('本地存储写入失败：草稿已保留，没有创建对象。请检查浏览器存储权限后重试。', null, null, { ttl: 7000 });
        return false;
      }
      DS.dropDraft();
      if (DS.closeMobileComposer) DS.closeMobileComposer();
      DS.render();
      DS.toast('已创建「' + t.title + '」' + (c._planDropped ? '；计划日期不在重复规则内，未绑定实例，创建后可在详情里为某一次安排' : ''), '查看', () => { DS.openDetail('todo', t.id); });
      c._saving = false;
      return true;
    }
    const e = {
      id: DS.uid('e'), title: c.title.trim(), notes: c.notes || '', loc: c.event.loc || '', cal: c.cal, tags: c.tags.slice(),
      start: c.event.start, end: c.event.end, allDay: c.event.allDay, repeat: c.event.repeat || null,
      reminders: (c.reminders || []).slice(), exdates: [], attach: (c.attachments || []).slice(),
    };
    if (e.repeat) e.occStart = e.start.slice(0, 10);
    if (e.allDay) { e.start = e.start.slice(0, 10) + 'T00:00'; e.end = e.end.slice(0, 10) + 'T23:59'; }
    if (!e.allDay && U.durMin(e.start, e.end) <= 0) { c._saving = false; DS.toast('日程结束需要晚于开始'); return false; }
    /* U197: the event's final start date is the rule anchor; a rule that produces
       no instance at all must not be created silently. */
    if (e.repeat) {
      let hasOcc = false;
      DS.walkOccurrences(e.repeat, e.occStart, e.repeat.until || null, () => { hasOcc = true; return false; });
      if (!hasOcc) {
        c._saving = false;
        DS.toast('按当前重复规则，从 ' + U.md(e.occStart) + ' 起没有任何真实实例；请调整开始日期或重复规则后再创建', null, null, { ttl: 7500 });
        return false;
      }
    }
    DS.D.events.push(e);
    if (!DS.persist()) {
      DS.D.events = DS.D.events.filter((x) => x.id !== e.id);
      c._saving = false;
      DS.paintDraft(document.getElementById('layer') || document, c);
      DS.toast('本地存储写入失败：草稿已保留，没有创建对象。请检查浏览器存储权限后重试。', null, null, { ttl: 7000 });
      return false;
    }
    DS.dropDraft();
    if (DS.closeMobileComposer) DS.closeMobileComposer();
    DS.render();
    DS.toast('已创建日程「' + e.title + '」', '查看', () => { DS.openDetail('event', e.id); });
    c._saving = false;
    return true;
  }
  DS.applyCreate = applyCreate;

  /* ---------- bind the draft surface ---------- */
  function bindDraft(root, c, opts) {
    opts = opts || {};
    const q = (sel) => root.querySelector(sel);
    const paint = () => DS.paintDraft(root, c);
    const title = q('[data-title]');
    if (title) {
      title.oninput = () => {
        c.title = title.value;
        suggestionsFor(c);
        /* U49/U50: update the chips only; rebuilding the whole draft would move the
           caret to the end and break an active IME composition. */
        paintSuggestions(root, c);
      };
      title.onkeydown = (e) => {
        /* U74 class: Enter while an IME candidate window is open commits the word,
           not the draft. */
        if (e.isComposing || e.keyCode === 229) return;
        if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); DS.applyCreate(c); }
        if (e.key === 'Escape') { e.preventDefault(); DS.closeComposer(); }
      };
      if (opts.focus) setTimeout(() => title.focus(), 30);
    }
    root.querySelectorAll('[data-t]').forEach((b) => b.onclick = () => {
      if (c.type === b.dataset.t) return;
      c.type = b.dataset.t; suggestionsFor(c); DS.paintDraft(root, c);
    });
    const more = q('[data-more]');
    if (more) more.onclick = () => { c.more = !c.more; DS.paintDraft(root, c); };
    const min = q('[data-min]');
    if (min) min.onclick = () => DS.closeComposer();
    const dis = q('[data-discard]');
    if (dis) dis.onclick = () => {
      if (!DS.hasDraft()) { DS.discardDraft(true); return; }
      DS.confirmAction('放弃草稿？', '当前未提交的内容会被丢弃，关闭创建器后也不会保留。', '放弃草稿', () => DS.discardDraft(true));
    };
    const cancel = q('[data-cancel]');
    if (cancel) cancel.onclick = () => DS.closeComposer();
    const create = q('[data-create]');
    if (create) create.onclick = () => DS.applyCreate(c);

    bindSug(root, c);

    root.querySelectorAll('[data-f]').forEach((b) => b.onclick = () => {
      const f = b.dataset.f;
      if (f === 'due') {
        DS.duePicker(c.todo.due, (v) => { c.todo.due = v; c.manual.due = true; DS.paintDraft(root, c); });
      } else if (f === 'alloc') {
        /* U51: the plan is independent from the deadline. A due date/time is never
           copied in as the plan's start; the default slot follows the workspace
           being browsed unless this draft already has an explicit plan. */
        const base = c.todo.alloc && c.todo.alloc.date ? c.todo.alloc.date : (S.browse || U.TODAY);
        const pre = c.todo.alloc
          ? { date: c.todo.alloc.date, start: c.todo.alloc.start, end: c.todo.alloc.end, endDate: c.todo.alloc.endDate }
          : { date: base, start: '', end: '', slot: false };
        DS.schedulePicker(pre, (v) => {
          c.todo.alloc = { id: DS.uid('a'), date: v.date, start: v.start, end: v.end, endDate: v.endDate };
          c.manual.alloc = true; DS.paintDraft(root, c);
        });
      } else if (f === 'priority') {
        DS.menu(b, [['无', 0], ['低', 1], ['中', 2], ['高', 3]].map(([l, n]) => ({ label: l + (c.todo.priority === n ? ' ✓' : ''), fn: () => { c.todo.priority = n; c.manual.priority = true; DS.paintDraft(root, c); } })), '优先级');
      } else if (f === 'repeat') {
        DS.repeatPicker(c.type === 'todo' ? c.todo.repeat : c.event.repeat, (rep) => {
          if (c.type === 'todo') c.todo.repeat = rep; else c.event.repeat = rep;
          DS.paintDraft(root, c);
        }, { baseDate: c.type === 'todo' ? (c.todo.due && c.todo.due.date ? c.todo.due.date : U.TODAY) : c.event.start.slice(0, 10) });
      } else if (f === 'time') {
        DS.eventTimePicker({ allDay: c.event.allDay, start: c.event.start, end: c.event.end }, (v) => {
          c.event.start = v.start; c.event.end = v.end; c.event.allDay = v.allDay;
          c.manual.time = true; c.manual.date = true; /* a real edit keeps the draft alive (R19) */
          DS.paintDraft(root, c);
        });
      } else if (f === 'loc') {
        DS.textPrompt('地点', c.event.loc || '', (v) => { c.event.loc = v; DS.paintDraft(root, c); }, '例如 3F 会议室');
      } else if (f === 'tags') {
        DS.tagEditor(c.tags, (ids) => { c.tags = ids; DS.paintDraft(root, c); });
      } else if (f === 'remind') {
        const anchor = c.type === 'todo'
          ? (c.todo.due && c.todo.due.date && c.todo.due.hasTime ? U.stamp(c.todo.due.date, c.todo.due.time) : null)
          : c.event.start;
        DS.reminderEditor(anchor, c.reminders, (list) => { c.reminders = list; DS.paintDraft(root, c); });
      } else if (f === 'attach') {
        /* U48: the editor must start from the draft's current attachments. Starting
           empty made Apply silently drop everything that was already attached. */
        DS.attachEditor(true, { attach: c.attachments || [] }, (list) => { c.attachments = list; DS.paintDraft(root, c); });
      } else if (f === 'cal') {
        DS.calendarPicker(c.cal, (id) => { c.cal = id; c.manual.cal = true; DS.paintDraft(root, c); }, b);
      } else if (f === 'notes') {
        /* handled below */
      }
    });
    clamp(root);
    const notes = q('[data-notes]');
    if (notes) notes.oninput = () => { c.notes = notes.value; };
    root.querySelectorAll('[data-prio]').forEach((b) => b.onclick = () => { c.todo.priority = +b.dataset.prio; c.manual.priority = true; DS.paintDraft(root, c); });
  }

  /* U49/U50: typing must never rebuild the input. Only the suggestion chips are
     replaced, in place, so the caret, selection and an active IME composition are
     untouched. */
  function paintSuggestions(root, c) {
    const host = root.querySelector('[data-draft]') || root;
    const old = host.querySelector('[data-sug]');
    const chips = (c.nlp && c.nlp.chips) || [];
    if (!chips.length) { if (old) old.remove(); return; }
    const wrap = document.createElement('div');
    wrap.className = 'sug'; wrap.setAttribute('data-sug', '');
    wrap.innerHTML = chips.map((ch) => '<button type="button" data-sug-act="' + ch.key + '">' + esc(ch.label) + '</button>').join('');
    if (old) old.parentNode.replaceChild(wrap, old);
    else {
      const input = host.querySelector('.cd-input');
      if (input && input.parentNode) input.parentNode.insertBefore(wrap, input.nextSibling);
      else host.appendChild(wrap);
    }
    bindSug(host, c);
  }
  DS.paintSuggestions = paintSuggestions;

  function bindSug(root, c) {
    root.querySelectorAll('[data-sug-act]').forEach((b) => b.onclick = () => {
      const key = b.dataset.sugAct;
      /* S31/S32: a suggestion acts on the text it was computed from. If the title
         changed since that chip was painted, recompute first — never apply a stale
         parse (or replace a manual field the newer text already describes). */
      if (!c.nlp || !c.nlp.data || (c.nlp.source != null && c.nlp.source !== c.title)) suggestionsFor(c);
      const nlp = c.nlp && c.nlp.data;
      if (!nlp) return;
      if (key === 'ignore') { c.nlp = null; DS.paintDraft(root, c); return; }
      const chip = (c.nlp.chips || []).find((x) => x.key === key) || {};
      const apply = () => {
        if (key === 'due') {
          c.todo.due = { hasTime: !!nlp.start, date: nlp.date, time: nlp.start || null };
          c.manual.due = true;
        }
        if (key === 'alloc') {
          /* a recognised date is a hint, not a time: open the picker for the real slot (R50) */
          DS.schedulePicker({ date: nlp.date || S.browse, start: nlp.start || '', end: '' }, (v) => {
            c.todo.alloc = { id: DS.uid('a'), date: v.date, start: v.start, end: v.end, endDate: v.endDate };
            c.manual.alloc = true; DS.paintDraft(root, c);
          });
          c.nlp = null; DS.paintDraft(root, c);
          return;
        }
        if (key === 'time' || key === 'event-time') {
          /* the event chip's own key is 'event-time'; both must reach this write */
          const start = nlp.start || '09:00';
          /* S32: the end is a full stamp, never clock(23:30+60) → "24:00" on the same day */
          c.event.start = U.stamp(nlp.date, start);
          c.event.end = U.stampAddMin(c.event.start, 60);
          c.event.allDay = false;
          c.manual.time = true;
        }
        c.nlp = null; DS.paintDraft(root, c);
      };
      if (chip.replace) {
        DS.confirmAction('替换手动设置？', '「' + b.textContent + '」会覆盖你已经手动设置的时间/截止。', '替换', apply, { danger: false });
        return;
      }
      apply();
    });
  }

  /* Keep a long draft scrollable on narrow screens without jumping */
  function clamp(root) {
    const body = root.querySelector('.ov-b');
    if (body) body.style.overscrollBehavior = 'contain';
  }
  DS.bindDraft = bindDraft;

  /* repaint only the draft DOM so text stays in place */
  DS.paintDraft = function (root, c) {
    const host = root.querySelector('[data-draft]');
    if (!host) { DS.render(); return; }
    const fresh = document.createElement('div');
    fresh.innerHTML = draftHTML(c, host.classList.contains('m-cdraft'));
    const next = fresh.firstElementChild;
    const wasFocused = document.activeElement && document.activeElement.hasAttribute && document.activeElement.hasAttribute('data-title');
    host.parentNode.replaceChild(next, host);
    bindDraft(next.parentNode, c);
    if (wasFocused) { const el = next.querySelector('[data-title]'); if (el) { el.focus(); el.setSelectionRange(el.value.length, el.value.length); } }
  };

  /* ---------- composer bar ---------- */
  DS.composerBar = function (origin) {
    const c = S.composer;
    if (c && c.open !== false && c.origin === origin) return '<div class="cbar">' + draftHTML(c, false) + '</div>';
    const draft = c && c.open === false && DS.hasDraft() && !c.editing;
    return '<div class="cbar"><div class="cbar-in" data-compose="' + origin + '" role="button" tabindex="0" aria-label="打开创建器">' +
      '<span class="plus">' + I('plus', 13) + '</span>' +
      '<span class="ph">' + (draft ? '继续未完成的草稿' : origin === 'calendar' ? '记一件事…… 默认创建日程' : '记一件事……') + '</span>' +
      (draft ? '<span class="draftdot" aria-label="有未完成草稿"></span>' : '<span class="n">N</span>') + '</div></div>';
  };

  DS.mobileComposerBar = function (origin) {
    const c = S.composer;
    if (c && c.open !== false && c.origin === origin) return '';
    const draft = c && c.open === false && DS.hasDraft() && !c.editing;
    return '<div class="m-cbar"><div class="m-cbar-in" data-compose="' + origin + '" role="button" tabindex="0" aria-label="打开创建器">' +
      '<span class="plus">' + I('plus', 14) + '</span><span class="ph">' + (draft ? '继续未完成的草稿' : '记一件事……') + '</span>' +
      (draft ? '<span class="draftdot"></span>' : '') + '</div></div>';
  };

  DS.bindComposerBar = function (root) {
    root.querySelectorAll('[data-compose]').forEach((b) => {
      /* the bar's draft dot already announces a live draft; tapping it continues
         that draft instead of asking whether to throw it away (S26) */
      const continueDraft = !!S.composer && DS.hasDraft();
      b.onclick = () => { if (continueDraft) DS.reopenComposer(); else DS.openComposer(null, b.dataset.compose); };
      b.onkeydown = (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); if (continueDraft) DS.reopenComposer(); else DS.openComposer(null, b.dataset.compose); } };
    });
    const draftEl = root.querySelector('.cdraft, .m-cdraft, [data-draft]');
    if (draftEl && S.composer) { S.composer.open = true; bindDraft(draftEl.parentNode, S.composer); }
  };

  /* ---------- mobile sheet ---------- */
  DS.openMobileComposer = function (c) {
    const mobile = DS.isMobile();
    if (!mobile) { DS.render(); return; }
    DS.paintMobileSheet(c);
  };
  DS.paintMobileSheet = function (c) {
    if (!DS.isMobile()) return;
    const l = document.getElementById('layer');
    l.innerHTML = '';
    const scrim = document.createElement('div');
    scrim.className = 'scrim';
    const host = document.createElement('div');
    host.className = 'msheet-host';
    host.innerHTML = '<div class="msheet m-cdraft-wrap">' + draftHTML(c, true) + '</div>';
    l.appendChild(scrim); l.appendChild(host);
    scrim.onclick = () => { if (c.editing) { S.composer = null; l.innerHTML = ''; DS.render(); } else DS.closeComposer(); };
    const root = host;
    bindDraft(root, c, { focus: false });
    const panel = root.querySelector('.msheet');
    if (panel) panel.style.maxHeight = '92vh';
    /* U170: one listener per open sheet — remove the previous one before adding. */
    if (DS._sheetEsc) { document.removeEventListener('keydown', DS._sheetEsc, true); DS._sheetEsc = null; }
    const closeKeep = () => {
      if (DS._sheetEsc) { document.removeEventListener('keydown', DS._sheetEsc, true); DS._sheetEsc = null; }
      l.innerHTML = ''; S.composer.open = false; DS.render();
    };
    /* Esc closes the sheet (and keeps the draft), matching scrim tap */
    const onEsc = (e) => {
      /* U170: Esc that commits an IME candidate belongs to the input method */
      if (e.isComposing || e.keyCode === 229) return;
      if (e.key !== 'Escape' || document.querySelector('#layer > .ov, #layer > .mdialog')) return;
      if (!document.querySelector('.msheet-host')) return;
      e.preventDefault(); e.stopPropagation();
      closeKeep();
    };
    document.addEventListener('keydown', onEsc, true);
    DS._sheetEsc = onEsc;
    const x = root.querySelector('[data-cancel]'); if (x) x.onclick = closeKeep;
    const min = root.querySelector('[data-min]'); if (min) min.onclick = closeKeep;
    /* U168: NEVER overwrite the handlers bindDraft just bound. A capture listener
       only raises the "bring the sheet back after this picker" flag; the field's
       own click handler still opens the real picker. */
    root.querySelectorAll('[data-f]').forEach((b) => {
      b.addEventListener('click', () => { DS.pendingSheetRestore = true; }, true);
    });
    /* any field that opens a deeper surface: the sheet collapses while that surface is open,
       and comes back with its draft intact (never a stale ghost sheet underneath) */
    root.querySelectorAll('[data-f]').forEach((b) => {
      b.addEventListener('click', () => { setTimeout(() => { if (document.querySelector('#layer > .ov, #layer > .mdialog, #layer > .mmenu')) { host.style.display = 'none'; scrim.style.display = 'none'; } }, 0); }, true);
    });
    /* bindDraft already wired type switching and suggestion actions; do not
       overwrite them with a no-op repaint (that made them look dead on mobile). */
  };
  DS.clearMobileSheet = () => {
    if (!DS.isMobile()) return;
    if (DS._sheetEsc) { document.removeEventListener('keydown', DS._sheetEsc, true); DS._sheetEsc = null; }
    const l = document.getElementById('layer');
    if (l && l.querySelector('.msheet-host')) l.innerHTML = '';
  };
  DS.closeMobileComposer = () => {
    if (!DS.isMobile()) return;
    DS.clearMobileSheet();
    S.composer = null;
  };
})();

/* DaySpark R9.1 · one composer, one draft across three workspaces. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ---------------- NLP: suggestions only, never guesses the type ---------------- */
  const CN_NUM = { 零: 0, 一: 1, 二: 2, 两: 2, 三: 3, 四: 4, 五: 5, 六: 6, 七: 7, 八: 8, 九: 9, 十: 10 };
  function cn2n(s) {
    if (/^\d+$/.test(s)) return +s;
    if (s === '十') return 10;
    if (s.length === 2 && s[0] === '十') return 10 + (CN_NUM[s[1]] || 0);
    if (s.length === 2 && s[1] === '十') return (CN_NUM[s[0]] || 0) * 10;
    let n = 0; for (const c of s) n = n * 10 + (CN_NUM[c] || 0); return n;
  }
  function parseTitle(title, base) {
    let text = title || '';
    let date = null, time = null;
    const dateRules = [
      [/今天|今日/, 0], [/明天|明日/, 1], [/后天/, 2], [/(\d+)月(\d+)[日号]/, 'md'], [/(\d+)[日号]/, 'dom'],
    ];
    for (const [re, v] of dateRules) {
      const m = text.match(re);
      if (!m) continue;
      if (v === 'md') { const y = +base.slice(0, 4); let d = new Date(y, +m[1] - 1, +m[2]); if (d.getMonth() + 1 < +base.slice(5, 7)) d = new Date(y + 1, +m[1] - 1, +m[2]); date = U.isoOf(d); }
      else if (v === 'dom') { let d = new Date(U.parseISO(base).getFullYear(), +base.slice(5, 7) - 1, +m[1]); if (+m[1] < +base.slice(8)) d = new Date(d.getFullYear(), d.getMonth() + 1, +m[1]); date = U.isoOf(d); }
      else date = U.addD(U.TODAY, v);
      text = text.replace(m[0], '');
      break;
    }
    if (!date) {
      const wm = text.match(/(?:下?周|星期)([一二三四五六日天])/);
      if (wm) {
        const target = wm[1] === '日' || wm[1] === '天' ? 0 : '一二三四五六'.indexOf(wm[1]) + 1;
        const cur = U.mondayIndex(U.TODAY); const tgt = target === 0 ? 6 : target - 1;
        let delta = (tgt - cur + 7) % 7; if (delta === 0) delta = 7;
        if (wm[0].startsWith('下')) delta += 7;
        date = U.addD(U.TODAY, delta); text = text.replace(wm[0], '');
      }
    }
    const tm = text.match(/(上午|下午|晚上|中午)?\s*([\d一二两三四五六七八九十]+)(?:[:：点时])(半|[\d一二三四五六七八九十]{1,2}|分钟)?/);
    if (tm) {
      let h = cn2n(tm[2]); const mer = tm[1] || '';
      if ((mer === '下午' || mer === '晚上') && h < 12) h += 12;
      if (mer === '中午' && h < 11) h += 12;
      let mi = 0;
      if (tm[3] === '半') mi = 30;
      else if (tm[3] && tm[3] !== '分钟') mi = cn2n(tm[3]);
      if (h >= 0 && h < 24 && mi < 60) { time = U.clock(h * 60 + mi); text = text.replace(tm[0], ''); }
    } else {
      const t2 = text.match(/(上午|下午|晚上)?\s*([\d一二两三四五六七八九十]{1,2})\s*点/);
      if (t2) {
        let h = cn2n(t2[2]); if ((t2[1] === '下午' || t2[1] === '晚上') && h < 12) h += 12;
        time = U.clock(h * 60); text = text.replace(t2[0], '');
      }
    }
    return { title: text.replace(/\s+/g, ' ').trim() || title, date, time };
  }

  /* ---------------- composer ---------------- */
  DS.openComposer = function (type, origin, pre) {
    const d = DS.newDraft(type, origin);
    if (pre) Object.assign(d, pre);
    S.composer = d;
    DS.render();
    setTimeout(() => { const el = document.getElementById('cmp-input'); if (el) el.focus(); }, 30);
  };
  DS.ensureComposer = function (type, origin) {
    if (!S.composer) {
      S.composer = DS.newDraft(type, origin);
      S.composer.open = false;
    }
    return S.composer;
  };
  DS.closeComposer = function (keep) {
    if (!S.composer) return;
    if (keep === false) S.composer = null;
    else S.composer.open = false;
    DS.render();
  };

  function typeOf(c) { return c.type; }
  function defaultOriginType(origin) { return origin === 'calendar' ? 'event' : 'todo'; }

  function chipRow(c) {
    const isTodo = c.type === 'todo';
    const due = c.todo.due;
    const chips = [];
    if (isTodo) {
      const dueTxt = due.kind === 'none' ? '截止' : due.kind === 'date' ? '截止 ' + U.md(due.date) : '截止 ' + U.md(due.date) + ' ' + due.time;
      chips.push('<button class="chip' + (due.kind !== 'none' ? ' soft' : ' add') + '" type="button" data-f="due">' + I('clock', 11) + dueTxt + '</button>');
      const a = c.todo.alloc;
      chips.push('<button class="chip' + (a ? ' soft' : ' add') + '" type="button" data-f="alloc">' + I('squareCheck', 11) + (a ? '已安排 ' + U.md(a.date) + ' ' + a.start : '安排时间') + '</button>');
      if (c.todo.priority > 0) chips.push('<button class="chip soft" type="button" data-f="prio">优先级 ' + ['无', '低', '中', '高'][c.todo.priority] + '</button>');
    } else {
      const start = c.event.allDay ? null : c.event.start;
      chips.push('<button class="chip soft" type="button" data-f="time">' + I('calendar', 11) + (c.event.allDay ? U.md(c.event.date) + ' 全天' : U.md(c.event.date) + ' ' + start + '–' + c.event.end) + '</button>');
      if (c.event.loc) chips.push('<button class="chip soft" type="button" data-f="loc">' + I('pin', 11) + esc(c.event.loc) + '</button>');
    }
    if (c.cal !== DS.D.defaultCal) chips.push('<button class="chip soft" type="button" data-f="cal"><span style="width:7px;height:7px;border-radius:50%;background:' + DS.cat(c.cal).col + ';display:inline-block"></span>' + esc(DS.calName(c.cal)) + '</button>');
    c.tags.slice(0, 2).forEach((t) => chips.push('<button class="chip soft" type="button" data-f="tags"># ' + esc(t) + '</button>'));
    if (c.todo.repeat && c.type === 'todo' && c.todo.repeat !== 'none') chips.push('<button class="chip soft" type="button" data-f="repeat">重复·' + (c.todo.repeat === 'daily' ? '每天' : c.todo.repeat === 'weekly' ? '每周' : '每月') + '</button>');
    if (c.event.repeat && c.type === 'event' && c.event.repeat !== 'none') chips.push('<button class="chip soft" type="button" data-f="repeat">重复·' + (c.event.repeat === 'daily' ? '每天' : c.event.repeat === 'weekly' ? '每周' : '每月') + '</button>');
    chips.push('<button class="chip add" type="button" data-f="tags">' + I('tag', 11) + '标签</button>');
    chips.push('<button class="chip add" type="button" data-f="cal">日历</button>');
    return chips.join('');
  }

  function suggRow(c) {
    const n = c.nlp;
    if (!n || (!n.date && !n.time)) return '';
    const when = (n.date ? U.rel(n.date) : '') + (n.time ? ' ' + n.time : '') || '识别到时间';
    if (c.type === 'todo') {
      return '<div class="sugg"><span class="lb">' + I('spark', 12) + '识别到「' + esc(when.trim()) + '」</span>' +
        '<span style="font-weight:400">这可能是截止，也可能是计划。</span>' +
        '<button type="button" data-s="due">设为截止</button><button type="button" data-s="alloc">安排时间</button><button type="button" data-s="none">忽略</button></div>';
    }
    return '<div class="sugg"><span class="lb">' + I('spark', 12) + '识别到「' + esc(when.trim()) + '」</span>' +
      '<button type="button" data-s="etime" class="solid">设为日程时间</button><button type="button" data-s="none">忽略</button></div>';
  }

  function draftHTML(c, mobile) {
    const isTodo = c.type === 'todo';
    const title = mobile
      ? '<textarea id="cmp-input" data-title rows="1" placeholder="要做什么？">' + esc(c.title) + '</textarea>'
      : '<input id="cmp-input" data-title placeholder="要做什么？" value="' + esc(c.title) + '">';
    const typeSw = '<div class="type-sw" role="group" aria-label="类型"><button type="button" data-type="todo"' + (isTodo ? ' class="on"' : '') + '>待办</button><button type="button" data-type="event"' + (c.type === 'event' ? ' class="on"' : '') + '>日程</button></div>';
    const more = c.more ? (
      (isTodo ? '<div class="cfields"><button class="chip add" type="button" data-f="repeat">' + I('repeat', 11) + '重复</button>' +
        '<button class="chip add" type="button" data-f="remind">' + I('bell', 11) + '提醒</button>' +
        '<button class="chip add" type="button" data-f="notes">' + I('note', 11) + '备注</button></div>'
        : '<div class="cfields"><button class="chip add" type="button" data-f="repeat">' + I('repeat', 11) + '重复</button>' +
        '<button class="chip add" type="button" data-f="remind">' + I('bell', 11) + '提醒</button>' +
        '<button class="chip add" type="button" data-f="notes">' + I('note', 11) + '备注</button>' +
        '<button class="chip add" type="button" data-f="loc">' + I('pin', 11) + '地点</button></div>') +
      (c.notes !== null || c.notes ? '<div class="cfields" style="padding-top:0"><textarea class="notes" style="min-height:44px;margin:0" data-notes placeholder="备注…">' + esc(c.notes || '') + '</textarea></div>' : '')
    ) : '';

    if (mobile) {
      return '<div class="m-cdraft"><div class="sheet-grip"><span></span></div>' +
        '<div class="m-cdraft-h">' + title + typeSw + '</div>' +
        '<div class="m-cdraft-c">' + chipRow(c) + '</div>' + suggRow(c) + more +
        '<div class="m-cdraft-f"><button class="btn ghost" type="button" data-more>••• 更多</button><div class="sp"></div>' +
        '<button class="btn ghost" type="button" data-discard style="color:var(--faint)">放弃</button>' +
        '<button class="btn" type="button" data-cancel>关闭</button><button class="btn primary" type="button" data-create>创建</button></div></div>';
    }
    return '<div class="cdraft"><div class="cdraft-h">' + title + typeSw + '</div>' +
      '<div class="cfields">' + chipRow(c) + '</div>' + suggRow(c) + more +
      '<div class="cdraft-f"><button class="more" type="button" data-more>••• 更多</button><span class="hint">⌘ ↵ 创建</span><div class="sp"></div>' +
      '<button class="btn ghost" type="button" data-cancel>放弃草稿</button><button class="btn primary" type="button" data-create>创建</button></div></div>';
  }

  /* fields open the same draft's editors; never a second form */
  function fieldAction(c, f, touch) {
    const isTodo = c.type === 'todo';
    if (f === 'due') {
      draftOpenField(c, () => DS.duePicker(c.todo.due, (v) => { c.todo.due = v; c.manual.due = true; DS.draftRefresh(c); }));
    } else if (f === 'alloc') {
      const probe = { id: '_draft', allocs: c.todo.alloc ? [c.todo.alloc] : [] };
      draftOpenField(c, () => DS.schedulePicker(probe, (v) => {
        c.todo.alloc = { id: DS.uid('a'), ...v }; c.manual.alloc = true; DS.draftRefresh(c);
      }, { date: S.browse }));
    } else if (f === 'time') {
      draftOpenField(c, () => DS.eventTimePicker(c.event.start ? { start: c.event.start, end: c.event.end, allDay: c.event.allDay } : null, (v) => {
        c.event.allDay = v.allDay; c.event.date = v.date; c.event.start = v.allDay ? null : v.start.slice(11, 16); c.event.end = v.allDay ? null : v.end.slice(11, 16);
        if (v.allDay) c.event.endDate = v.endDate;
        c.manual.time = true; DS.draftRefresh(c);
      }));
    } else if (f === 'prio') {
      c.todo.priority = (c.todo.priority + 1) % 4; c.manual.prio = true; DS.draftRefresh(c);
    } else if (f === 'cal') {
      draftOpenField(c, () => DS.calendarPicker(c.cal, (id) => { c.cal = id; c.manual.cal = true; DS.draftRefresh(c); }, touch ? null : touch));
    } else if (f === 'tags') {
      const probe = { tags: c.tags };
      draftOpenField(c, () => DS.tagEditor(probe, () => { c.tags = probe.tags; c.manual.tags = true; DS.draftRefresh(c); }));
    } else if (f === 'repeat') {
      draftOpenField(c, () => DS.repeatPicker(isTodo ? c.todo.repeat : c.event.repeat, (v) => { if (isTodo) c.todo.repeat = v; else c.event.repeat = v; DS.draftRefresh(c); }));
    } else if (f === 'remind') {
      const probe = { reminders: [] };
      draftOpenField(c, () => DS.reminderEditor(probe, () => { c.remind = probe.reminders.length ? probe.reminders[0].offset : null; DS.draftRefresh(c); }));
    } else if (f === 'loc') {
      DS.textPrompt('地点', c.event.loc || '', (v) => { c.event.loc = v; DS.render(); setTimeout(() => focusCmp(), 10); }, '例如 3F 会议室');
    } else if (f === 'notes') {
      c.more = true; c.showNotes = true; c.notes = c.notes || ''; DS.render();
      setTimeout(() => { const n = document.querySelector('[data-notes]'); if (n) n.focus(); }, 20);
    }
  }

  function focusCmp() { const el = document.getElementById('cmp-input'); if (el) el.focus(); }
  DS.draftRefresh = function (c) {
    if (document.querySelector('#layer .mob')) { DS.paintMobileSheet(c); return; }
    DS.render();
    setTimeout(focusCmp, 10);
  };
  function draftOpenField(c, fn) {
    if (DS.isMobile() && document.querySelector('#layer .mob')) DS.pendingSheetRestore = true;
    fn();
  }

  function bindDraft(root, c) {
    const input = root.querySelector('[data-title]');
    if (input) {
      input.addEventListener('input', () => {
        c.title = input.value;
        const p = parseTitle(c.title, S.browse || U.TODAY);
        if ((p.date || p.time) && (!c.nlp || c.nlp.raw !== c.title)) {
          c.nlp = { date: p.date, time: p.time, raw: c.title };
          DS.renderDraftOnly();
        }
      });
      input.addEventListener('keydown', (e) => {
        if (e.key === 'Enter' && !e.shiftKey && !DS.isMobile()) { e.preventDefault(); createFromDraft(); }
      });
      if (!DS.isMobile()) setTimeout(() => { input.focus(); const len = input.value.length; input.setSelectionRange(len, len); }, 10);
    }
    const notes = root.querySelector('[data-notes]');
    if (notes) notes.addEventListener('input', () => { c.notes = notes.value; });
    root.querySelectorAll('[data-type]').forEach((b) => b.onclick = () => {
      if (c.type === b.dataset.type) return;
      c.type = b.dataset.type;
      c.more = false;
      DS.draftRefresh(c);
    });
    root.querySelectorAll('[data-f]').forEach((b) => b.onclick = (e) => fieldAction(c, b.dataset.f, e.currentTarget));
    root.querySelectorAll('[data-s]').forEach((b) => b.onclick = () => {
      const k = b.dataset.s; const n = c.nlp || {};
      if (k === 'none') { c.nlp = null; DS.render(); return; }
      if (k === 'due') {
        c.todo.due = { kind: n.time ? 'datetime' : 'date', date: n.date || S.browse, time: n.time || null };
        c.manual.due = true;
      }
      if (k === 'alloc' && n.time) {
        const start = n.time; const end = U.clock(U.mins(start) + 60);
        c.todo.alloc = { id: DS.uid('a'), date: n.date || S.browse, start, end }; c.manual.alloc = true;
      }
      if (k === 'etime') {
        const date = n.date || S.browse; const start = n.time || '09:00';
        c.event.allDay = false; c.event.date = date; c.event.start = start; c.event.end = U.clock(U.mins(start) + 60); c.manual.time = true;
      }
      c.nlp = null; DS.draftRefresh(c);
    });
    root.querySelector('[data-more]').onclick = () => { c.more = !c.more; DS.draftRefresh(c); };
    root.querySelector('[data-cancel]').onclick = () => {
      if (c.title.trim()) {
        DS.confirmAction('放弃草稿？', '这个草稿的内容会丢失。关闭但保留草稿的选择在下次打开时仍在。', '放弃草稿', () => { S.composer = null; }, { danger: true });
      } else { S.composer = null; DS.render(); }
    };
    root.querySelector('[data-create]').onclick = () => createFromDraft();
  }

  /* ---------------- commit ---------------- */
  function createFromDraft() {
    const c = S.composer;
    if (!c) return;
    const title = (c.title || '').trim();
    if (!title) { const el = document.getElementById('cmp-input'); if (el) el.focus(); return; }
    if (c.type === 'todo') {
      const t = {
        id: DS.uid('t'), title, notes: c.notes || '', cal: c.cal, priority: c.todo.priority, tags: c.tags.slice(),
        due: c.todo.due && c.todo.due.kind !== 'none' ? { ...c.todo.due } : { kind: 'none', date: null, time: null },
        repeat: c.todo.repeat || 'none', allocs: c.todo.alloc ? [c.todo.alloc] : [], reminders: c.remind != null ? [{ id: DS.uid('r'), offset: c.remind }] : [],
        subtasks: [], attach: [], done: false,
      };
      DS.D.todos.unshift(t);
      DS.persist();
      S.composer = null;
      DS.render();
      DS.toast('已创建待办「' + title + '」', '撤销', () => { DS.D.todos = DS.D.todos.filter((x) => x.id !== t.id); DS.persist(); DS.render(); });
    } else {
      const e = {
        id: DS.uid('e'), title, notes: c.notes || '', loc: c.event.loc || '', cal: c.cal, tags: c.tags.slice(),
        start: c.event.allDay ? c.event.date + 'T00:00' : c.event.date + 'T' + (c.event.start || '09:00'),
        end: c.event.allDay ? (c.event.endDate || c.event.date) + 'T23:59' : c.event.date + 'T' + (c.event.end || U.clock(U.mins(c.event.start || '09:00') + 60)),
        allDay: c.event.allDay, repeat: c.event.repeat || 'none', reminders: c.remind != null ? [{ id: DS.uid('r'), offset: c.remind }] : [], exdates: [], attach: [],
      };
      DS.D.events.unshift(e);
      DS.persist();
      S.composer = null;
      DS.render();
      DS.toast('已创建日程「' + title + '」', '撤销', () => { DS.D.events = DS.D.events.filter((x) => x.id !== e.id); DS.persist(); DS.render(); });
    }
  }
  DS.createFromDraft = createFromDraft;

  /* ---------------- desktop composer bar ---------------- */
  DS.composerBar = function (origin) {
    const c = S.composer;
    if (c && c.open !== false && (c.origin === origin || origin === 'inline-open')) {
      return '<div class="cbar">' + draftHTML(c, false) + '</div>';
    }
    const ph = origin === 'calendar' ? '记一件事…… 默认创建日程' : '记一件事……';
    return '<div class="cbar"><div class="cbar-in" data-open="' + origin + '" role="button" tabindex="0" aria-label="打开创建器">' +
      '<span class="plus">' + I('plus', 13) + '</span><span style="flex:1;font-size:13px;color:var(--faint)">' + ph + '</span><span class="n">N</span></div></div>';
  };

  DS.renderDraftOnly = function () {
    const c = S.composer;
    if (!c) return;
    const host = document.querySelector('.cbar, .m-cbar');
    if (!host) { DS.render(); return; }
    const wrap = host.querySelector('.cdraft, .m-cdraft');
    if (!wrap) { DS.render(); return; }
    const parent = wrap.parentElement;
    const idx = Array.from(parent.children).indexOf(wrap);
    const tmp = document.createElement('div');
    tmp.innerHTML = draftHTML(c, DS.isMobile());
    const fresh = tmp.firstElementChild;
    parent.replaceChild(fresh, wrap);
    bindDraft(fresh, c);
    const input = fresh.querySelector('[data-title]');
    if (input && document.activeElement !== input) { /* keep typing position */ }
  };

  DS.bindComposerBar = function (root) {
    const c = S.composer;
    root.querySelectorAll('[data-open]').forEach((b) => {
      b.onclick = () => DS.openComposer(defaultOriginType(b.dataset.open), b.dataset.open);
    });
    const draft = root.querySelector('.cdraft, .m-cdraft');
    if (draft && c) { c.open = true; bindDraft(draft, c); }
  };

  /* helpers used by pages */
  DS.composerOrigin = () => (S.view === 'calendar' ? 'calendar' : S.view === 'todo' ? 'todo' : 'today');
  DS.mobileComposerBar = function (origin) {
    return '<div class="m-cbar"><div class="m-cbar-in" data-open="' + origin + '" role="button" tabindex="0" aria-label="打开创建器"><span class="plus">' + I('plus', 14) + '</span>' +
      '<span style="flex:1;font-size:13.5px;color:var(--faint)">记一件事……</span></div></div>';
  };

  DS.paintMobileSheet = function (c) {
    const l = document.getElementById('layer');
    l.innerHTML = '';
    const sc = document.createElement('div'); sc.className = 'scrim';
    const host = document.createElement('div');
    host.style.position = 'fixed'; host.style.inset = '0'; host.style.zIndex = '75'; host.style.display = 'flex'; host.style.alignItems = 'flex-start'; host.style.justifyContent = 'center'; host.style.paddingTop = '3vh';
    const inner = document.createElement('div'); inner.style.width = '100%'; inner.style.maxWidth = '520px'; inner.style.padding = '0 6px';
    inner.innerHTML = '<div class="mob" style="position:relative;left:auto;right:auto;bottom:auto;max-height:94vh;border-radius:14px">' + draftHTML(c, true) + '</div>';
    host.appendChild(inner); l.appendChild(sc); l.appendChild(host);
    const closeKeep = () => { l.innerHTML = ''; if (S.composer) S.composer.open = false; DS.render(); };
    const discard = () => { l.innerHTML = ''; S.composer = null; DS.render(); };
    sc.onclick = closeKeep;
    bindDraft(inner, c);
    inner.querySelector('[data-cancel]').onclick = closeKeep;
    const dc = inner.querySelector('[data-discard]');
    if (dc) dc.onclick = () => {
      if ((c.title || '').trim()) DS.confirmAction('放弃草稿？', '标题和已填字段会丢失。仅关闭会保留草稿。', '放弃草稿', discard);
      else discard();
    };
    inner.querySelector('[data-create]').onclick = () => { l.innerHTML = ''; createFromDraft(); };
    const ta = inner.querySelector('[data-title]');
    if (ta) {
      ta.style.height = 'auto'; ta.style.height = Math.min(100, Math.max(24, ta.scrollHeight)) + 'px';
      ta.addEventListener('input', () => { ta.style.height = 'auto'; ta.style.height = Math.min(100, Math.max(24, ta.scrollHeight)) + 'px'; });
      ta.focus(); const n = ta.value.length; try { ta.setSelectionRange(n, n); } catch (e) {}
    }
  };
  DS.openMobileComposer = function (origin) {
    const d = DS.newDraft(defaultOriginType(origin), origin);
    S.composer = d;
    DS.paintMobileSheet(d);
  };

  /* create helpers used by calendar/other surfaces */
  /* create helpers used by calendar/other surfaces */
  DS.createTodoAt = function (opts) {
    const t = { id: DS.uid('t'), title: opts.title, notes: '', cal: opts.cal || DS.D.defaultCal, priority: opts.priority || 0, tags: [], due: { kind: 'none' }, repeat: 'none', allocs: opts.alloc ? [opts.alloc] : [], reminders: [], subtasks: [], attach: [], done: false };
    DS.D.todos.unshift(t); DS.persist(); DS.render(); return t;
  };
})();

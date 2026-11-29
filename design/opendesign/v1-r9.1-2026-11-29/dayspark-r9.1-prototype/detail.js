/* DaySpark R9.1 · object views — Todo Detail and Event Detail are editors,
   not read-only panels with an Edit button. Every field edits in place.
   Shared helpers are used by desktop panes and mobile sub-pages alike. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ---------------- shared bits ---------------- */
  function dueLine(t, date) {
    const d = t.due;
    if (!d || !d.date) return '<span class="mut">没有截止</span>';
    const over = DS.isOverdue(t, date) && !DS.isDone(t, date);
    const txt = d.hasTime ? U.md(d.date) + ' ' + d.time : U.md(d.date) + ' · 仅日期';
    return '<span class="' + (over ? 'tx-err' : 'tx-warn') + '">' + esc(txt) + '</span>' + (over ? '<span class="tx-err tagtext">已逾期</span>' : '');
  }
  function allocLines(t) {
    const list = (t.allocs || []).slice().sort((a, b) => a.date.localeCompare(b.date) || a.start.localeCompare(b.start));
    return list;
  }
  function attachList(list, opts) {
    opts = opts || {};
    return (list || []).length ? list.map((f) =>
      '<div class="att"><div class="fi">' + I('file', 13) + '</div><div class="t"><b>' + esc(f.name) + '</b><span>' + DS.size(f.size) + ' · ' + (f.remote ? '远端 · 本原型不可下载' : '仅本机 · 本次会话内可打开') + '</span></div>' +
      '<button class="btn sm" type="button" data-openfile="' + f.id + '">打开</button>' +
      (opts.remove ? '<button class="iconbtn sm" type="button" data-rmfile="' + f.id + '" aria-label="移除附件 ' + esc(f.name) + '">' + I('trash', 13) + '</button>' : '') +
      '</div>').join('') : '<div class="ok-note">还没有附件。</div>';
  }
  function scopeBadge(kind, isSeries, date) {
    if (!isSeries) return '';
    return '<span class="badge series">' + I('repeat', 10) + (date ? '本次 · ' + U.mdShort(date) : '系列') + '</span>';
  }
  DS.scopeBadge = scopeBadge;

  /* ---------------- Todo Detail ---------------- */
  DS.todoDetail = function (id, opts) {
    opts = opts || {};
    const t = DS.todo(id);
    if (!t) return null;
    const isSeries = !!t.repeat;
    const occDate = isSeries ? (opts.date || t.occStart || (t.due && t.due.date) || U.TODAY) : null;
    const scopeThis = !!(isSeries && opts.date); /* opened from a specific occurrence */
    const done = DS.isDone(t, occDate || undefined);
    const mobile = !!opts.mobile;
    const isChild = !!t.parentId;
    const parent = isChild ? DS.todo(t.parentId) : null;
    const coach = (label, icon, attrs, on) => '<button class="chip' + (on ? ' soft' : ' add') + '" type="button" ' + attrs + '>' + (icon ? I(icon, 11) : '') + label + '</button>';

    const prio = '<div class="prio" role="group" aria-label="优先级">' + ['无', '低', '中', '高'].map((l, i) =>
      '<button type="button" data-prio="' + i + '"' + (t.priority === i ? ' class="on"' : '') + ' aria-pressed="' + (t.priority === i) + '">' + l + '</button>').join('') + '</div>';

    const tagRow = '<div class="section"><div class="section-h"><b>标签</b><button type="button" data-f="tags">' + ((t.tags && t.tags.length) ? '编辑' : '+ 添加标签') + '</button></div>' +
      '<div class="tagrow">' + ((t.tags && t.tags.length) ? t.tags.map((n) =>
        '<span class="chip"><span class="sw" style="background:' + DS.tagCol(n) + '"></span>' + esc(DS.tagName(n)) +
        '<button class="x" type="button" data-rmtag="' + esc(n) + '" aria-label="移除标签 ' + esc(DS.tagName(n)) + '">' + I('x', 10) + '</button></span>').join('') : '') + '</div></div>';

    /* subtasks are real child todos, with their own detail */
    const children = DS.D.todos.filter((x) => x.parentId === t.id);
    const subs = '<div class="section"><div class="section-h"><b>子任务</b><span class="ct">' + children.filter((c) => c.done).length + '/' + children.length + '</span></div>' +
      (children.length ? '<div class="sub-list">' + children.map((c) =>
        '<div class="sub-row' + (c.done ? ' done' : '') + '"><button class="ck' + (c.done ? ' on' : '') + '" type="button" data-subck="' + c.id + '" aria-label="' + (c.done ? '取消完成 ' : '完成 ') + esc(c.title) + '">' + (c.done ? I('check', 9) : '') + '</button>' +
        '<button class="t" type="button" data-subopen="' + c.id + '">' + esc(c.title) + '</button><span class="w3">子待办 · 继承「' + esc(DS.calName(c.cal)) + '」</span></div>').join('') + '</div>' : '') +
      '<div class="sub-add"><input data-subnew placeholder="添加子任务，回车创建" aria-label="新子任务标题"><button class="btn sm" type="button" data-subadd>添加</button></div>' +
      '<div class="ok-note">子任务是独立的待办；继承父待办的日历，不继承截止、安排、优先级、提醒。</div></div>';

    const allocRow = '<div class="section"><div class="section-h"><b>计划执行</b><button type="button" data-f="alloc">' + ((t.allocs || []).length ? '新增' : '+ 安排时间') + '</button></div>' +
      ((t.allocs || []).length
        ? '<div class="alloc-list">' + allocLines(t).map((a) =>
          '<div class="alloc-row"><button class="t" type="button" data-alloc="' + a.id + '"><b>' + esc(U.md(a.date)) + '</b><span>' + a.start + '–' + a.end + (a.endDate && a.endDate !== a.date ? ' · 次日 ' + esc(U.mdShort(a.endDate)) : '') + '</span></button>' +
          '<span class="dur">' + U.durTxt(a.start, a.end) + (a.endDate && a.endDate !== a.date ? ' · 跨日' : '') + '</span>' +
          '<button class="iconbtn sm" type="button" data-allocrm="' + a.id + '" aria-label="取消这段计划">' + I('x', 13) + '</button></div>').join('') + '</div>'
        : '<div class="ok-note">还没有计划执行时间。安排只影响「什么时候做」，不改截止。</div>') + '</div>';

    const body = '<div class="dp-body">' +
      '<div class="dp-title' + (mobile ? ' padl0' : '') + '"><textarea rows="1" data-title aria-label="待办标题">' + esc(t.title) + '</textarea></div>' +
      '<div class="dp-sub' + (mobile ? ' padl0' : '') + '"><span>' + (isSeries ? (scopeThis ? '本次 · ' + U.md(occDate) : '整个系列') : (t.due && t.due.date ? U.md(t.due.date) : '未排日期')) + '</span>' +
        (isChild && parent ? '<span class="sep">·</span><span>属于「' + esc(parent.title) + '」</span>' : '') + '</div>' +
      '<div class="section"><div class="section-h"><b>时间</b></div>' +
        (isSeries ? '<div class="scopeline"><span class="badge series">' + I('repeat', 10) + '重复待办</span><span>' + esc(DS.repLabel(t.repeat)) + '</span></div>' : '') +
        '<button class="field" type="button" data-f="due"><span class="fk">' + I('calendar', 12) + '截止</span><span class="fv">' + dueLine(t, occDate) + I('chevR', 11) + '</span></button>' +
        '<div class="field"><span class="fk">' + I('squareCheck', 12) + '计划执行</span><span class="fv">' + ((t.allocs || []).length ? '<span>' + (t.allocs || []).length + ' 段</span>' : '<span class="mut">未安排</span>') + '</span></div>' +
        '<button class="field" type="button" data-f="repeat"><span class="fk">' + I('repeat', 12) + '重复</span><span class="fv">' + esc(DS.repLabel(t.repeat)) + I('chevR', 11) + '</span></button>' +
        '<button class="field" type="button" data-f="remind"><span class="fk">' + I('bell', 12) + '提醒</span><span class="fv">' + ((t.reminders || []).length ? t.reminders.length + ' 条 · ' + esc(U.rel(t.reminders[0].at.slice(0, 10))) + ' ' + t.reminders[0].at.slice(11, 16) : '<span class="mut">未设置</span>') + I('chevR', 11) + '</span></button>' +
      '</div>' +
      '<div class="section"><div class="section-h"><b>整理</b></div>' +
        '<button class="field" type="button" data-f="cal"><span class="fk">' + I('folder', 12) + '日历</span><span class="fv"><span class="sw" style="background:' + DS.cat(t.cal).col + '"></span>' + esc(DS.calName(t.cal)) + I('chevR', 11) + '</span></button>' +
        '<div class="field"><span class="fk">' + I('alert', 12) + '优先级</span><span class="fv prio-inline">' + prio + '</span></div>' +
        '<div class="section-h" style="margin-top:10px"><b>标签</b><button type="button" data-f="tags">' + ((t.tags && t.tags.length) ? '编辑' : '+ 添加标签') + '</button></div>' +
        '<div class="tagrow" style="padding-top:2px">' + ((t.tags && t.tags.length) ? t.tags.map((n) =>
          '<span class="chip"><span class="sw" style="background:' + DS.tagCol(n) + '"></span>' + esc(DS.tagName(n)) +
          '<button class="x" type="button" data-rmtag="' + esc(n) + '" aria-label="移除标签 ' + esc(DS.tagName(n)) + '">' + I('x', 10) + '</button></span>').join('') : '<span class="hint">' + '没有标签 · 点右侧添加' + '</span>') + '</div>' +
      '</div>' +
      allocRow +
      '<div class="section"><div class="section-h"><b>内容</b></div>' +
        '<textarea class="notes" data-notes placeholder="写点什么…">' + esc(t.notes || '') + '</textarea>' +
      '</div>' + subs +
      '<div class="section"><div class="section-h"><b>附件</b><button type="button" data-f="attach">' + I('plus', 11) + '添加</button></div>' + attachList(t.attach, { remove: true }) + '</div>' +
      '</div>';

    const note = scopeThis ? '<div class="dp-note info">' + I('repeat', 11) + ' 这是重复待办的「本次」：完成与安排只影响这一次；标题、重复、日历等属于整个系列。<button type="button" data-series class="linkbtn">切到系列</button></div>' : '';
    const foot = '<div class="dp-foot"><button class="btn primary" type="button" data-done>' + (done ? '取消完成' : '完成') + '</button>' +
      '<button class="btn" type="button" data-f="alloc">' + I('squareCheck', 13) + '安排</button><div class="sp"></div>' +
      (scopeThis ? '<span class="scope">完成只作用于 ' + esc(U.mdShort(occDate)) + '</span>' : '') +
      '<button class="iconbtn" type="button" data-menu aria-label="更多动作">' + I('dots', 15) + '</button></div>';

    return { html: headBlock(t, mobile, isSeries, scopeThis, occDate) + body + note + foot, mount: (root, ctx) => mountTodo(root, t, scopeThis ? occDate : null, ctx) };
  };

  function headBlock(t, mobile, isSeries, scopeThis, occDate) {
    return '<div class="dp-head"><span class="kind">待办</span>' + (isSeries ? scopeBadge('todo', true, scopeThis ? occDate : null) : '') +
      '<span class="sp"></span>' +
      (mobile ? '' : '<button class="iconbtn" type="button" aria-label="关闭详情" data-close>' + I('x', 15) + '</button>') + '</div>';
  }

  function mountTodo(root, t, occDate, ctx) {
    const close = (ctx && ctx.close) || (() => {});
    const title = root.querySelector('[data-title]');
    if (title) {
      const autoH = () => { title.style.height = 'auto'; title.style.height = title.scrollHeight + 'px'; };
      autoH();
      title.oninput = () => { t.title = title.value; autoH(); };
      const commitT = () => {
        if (!title.value.trim()) { title.value = t.title || '未命名待办'; return; }
        t.title = title.value.trim();
        if (!DS.persist()) DS.toast('标题已保留在页面，但本地存储写入失败；请检查浏览器存储权限');
      };
      title.onchange = commitT;
      title.onblur = commitT; /* close without blurring still saves (F08) */
    }
    const notes = root.querySelector('[data-notes]');
    if (notes) notes.onchange = () => { t.notes = notes.value; DS.persist(); };

    root.querySelectorAll('[data-done]').forEach((b) => b.onclick = () => {
      if (t.repeat && occDate) completionWithRelease(t, occDate); else DS.completeTodo(t.id, occDate);
    });
    root.querySelectorAll('[data-prio]').forEach((b) => b.onclick = () => {
      t.priority = +b.dataset.prio; DS.persist(); DS.render();
    });
    root.querySelectorAll('[data-f]').forEach((b) => b.onclick = () => {
      const f = b.dataset.f;
      if (f === 'due') {
        if (occDate) { DS.toast('截止属于整个系列；本次只能在系列设置里修改'); return; }
        DS.duePicker(t.due, (v) => { t.due = v; DS.persist(); DS.render(); });
      } else if (f === 'alloc') {
        const base = occDate || (t.due && t.due.date) || S.browse;
        const pre = occDate ? { date: occDate } : {};
        DS.schedulePicker(pre, (v) => {
          DS.addAlloc(t, { date: v.date, start: v.start, end: v.end, endDate: v.endDate, occDate: occDate || null });
          DS.render();
          DS.toast('已安排 ' + U.mdShort(v.date) + ' ' + v.start + '–' + v.end + '（截止未改）', '撤销', () => {
            const last = t.allocs[t.allocs.length - 1];
            if (last) DS.removeAlloc(t, last.id); DS.render();
          });
        });
        void base;
      } else if (f === 'repeat') {
        if (occDate) { DS.toast('重复规则属于整个系列；请在系列设置里修改'); return; }
        DS.repeatPicker(t.repeat, (rep) => {
          t.repeat = rep;
          if (rep) { t.occStart = t.occStart || (t.due && t.due.date) || U.TODAY; t.occDone = t.occDone || {}; }
          else { delete t.occDone; delete t.occStart; }
          DS.persist(); DS.render();
        }, { baseDate: (t.due && t.due.date) || U.TODAY });
      } else if (f === 'remind') {
        const anchor = t.due && t.due.date ? U.stamp(t.due.date, t.due.hasTime ? t.due.time : '09:00') : null;
        if (!anchor) { DS.toast('先给待办设置截止，再添加提醒'); return; }
        DS.reminderEditor(anchor, t.reminders, (list) => { t.reminders = list; DS.persist(); DS.render(); });
      } else if (f === 'cal') {
        if (occDate) { DS.toast('日历属于整个系列；请在系列设置里修改'); return; }
        DS.calendarPicker(t.cal, (id) => { t.cal = id; DS.persist(); DS.render(); }, b);
      } else if (f === 'tags') {
        if (occDate) { DS.toast('标签属于整个系列；请在系列设置里修改'); return; }
        DS.tagEditor(t.tags, (ids) => { t.tags = ids; DS.persist(); DS.render(); });
      } else if (f === 'attach') {
        DS.attachEditor(true, t, (list) => { t.attach = list; DS.persist(); DS.render(); });
      }
    });
    root.querySelectorAll('[data-rmtag]').forEach((b) => b.onclick = () => {
      const id = b.dataset.rmtag; const before = t.tags.slice();
      t.tags = t.tags.filter((x) => x !== id); DS.persist(); DS.render();
      DS.toast('已移除标签「' + DS.tagName(id) + '」', '撤销', () => { t.tags = before; DS.persist(); DS.render(); });
    });
    root.querySelectorAll('[data-openfile]').forEach((b) => b.onclick = () => DS.openAttachment(b.dataset.openfile, t.attach || []));
    root.querySelectorAll('[data-rmfile]').forEach((b) => b.onclick = () => {
      const id = b.dataset.rmfile; const f = (t.attach || []).find((x) => x.id === id); const before = (t.attach || []).slice();
      t.attach = (t.attach || []).filter((x) => x.id !== id); DS.persist(); DS.render();
      if (f) DS.toast('已移除附件「' + f.name + '」', '撤销', () => { t.attach = before; DS.persist(); DS.render(); });
    });
    root.querySelectorAll('[data-alloc]').forEach((b) => b.onclick = () => {
      const a = (t.allocs || []).find((x) => x.id === b.dataset.alloc); if (!a) return;
      DS.schedulePicker({ date: a.date, endDate: a.endDate || a.date, start: a.start, end: a.end }, (v) => {
        const prev = { ...a };
        DS.updateAlloc(t, a.id, { date: v.date, start: v.start, end: v.end, endDate: v.endDate === v.date ? null : v.endDate });
        DS.render();
        DS.toast('计划已更新', '撤销', () => { DS.updateAlloc(t, a.id, prev); DS.render(); });
      });
    });
    root.querySelectorAll('[data-allocrm]').forEach((b) => b.onclick = () => {
      const before = (t.allocs || []).slice(); const idx = before.findIndex((x) => x.id === b.dataset.allocrm);
      const removed = DS.removeAlloc(t, b.dataset.allocrm); DS.render();
      if (removed) DS.toast('已取消这段计划，截止未改', '撤销', () => { DS.restoreAlloc(t, removed.alloc, idx); DS.render(); });
    });
    /* a repeating todo allocates per occurrence: pick a real occurrence date instead of
       silently attaching the plan to the series start (D02/E06) */
    if (t.repeat) {
      root.querySelectorAll('[data-f="alloc"]').forEach((b) => b.onclick = () => {
        const base = occDate || (t.due && t.due.date) || S.browse || U.TODAY;
        const from = base > U.TODAY ? base : U.TODAY;
        const occs = DS.todoOccDates(t, from, U.addD(from, 90));
        DS.dialog({
          title: '这次安排到哪天？', width: 380,
          body: '<div class="ok-note">重复待办的计划执行按实例记录；选择具体的这一次。</div>' +
            '<div class="pick-list">' + (occs.length ? occs.slice(0, 14).map((d) =>
              '<button class="pick-row" type="button" data-occpick="' + d + '"><span class="t">' + U.md(d) + ' · 周' + U.wd(d) + '</span><span class="m">' + (t.occDone && t.occDone[d] ? '已完成这次' : '未完成') + '</span></button>').join('') :
              '<div class="ok-note">这个系列在 90 天内没有可安排的实例。</div>') + '</div>',
          foot: '<div class="sp"></div><button class="btn" type="button" data-c>关闭</button>',
          onMount: (r2, close) => {
            r2.querySelectorAll('[data-occpick]').forEach((btn) => btn.onclick = () => {
              const d = btn.dataset.occpick; close();
              DS.schedulePicker({ date: d }, (v) => {
                DS.addAlloc(t, { date: v.date, start: v.start, end: v.end, endDate: v.endDate, occDate: d });
                DS.render();
                DS.toast('已安排 ' + U.mdShort(d) + ' 这一次', '撤销', () => { const last = t.allocs[t.allocs.length - 1]; if (last) DS.removeAlloc(t, last.id); DS.render(); });
              });
            });
            r2.querySelector('[data-c]').onclick = () => close(true);
          },
        });
      });
    }

    /* subtasks */
    const subck = (id) => { const c = DS.todo(id); if (!c) return; c.done = !c.done; c.doneAt = c.done ? U.TODAY : null; DS.persist(); DS.render(); };
    root.querySelectorAll('[data-subck]').forEach((b) => b.onclick = () => subck(b.dataset.subck));
    root.querySelectorAll('[data-subopen]').forEach((b) => b.onclick = () => DS.openDetail('todo', b.dataset.subopen));
    const newSub = () => {
      const inp = root.querySelector('[data-subnew]'); if (!inp || !inp.value.trim()) return;
      DS.createChild(t, inp.value.trim());
      inp.value = '';
      DS.render();
      DS.toast('已添加子任务「' + t.title + '」的子项', null, null);
    };
    const addBtn = root.querySelector('[data-subadd]'); if (addBtn) addBtn.onclick = newSub;
    const inp = root.querySelector('[data-subnew]');
    if (inp) inp.onkeydown = (e) => { if (e.key === 'Enter') { e.preventDefault(); newSub(); } };

    const ser = root.querySelector('[data-series]');
    if (ser) ser.onclick = () => {
      if (DS.isMobile()) {
        const top = S.mobStack[S.mobStack.length - 1];
        if (top && top.kind === 'todo-detail') top.date = null;
      } else if (S.detail) S.detail.date = null;
      DS.render();
    };
    const menu = root.querySelector('[data-menu]');
    if (menu) menu.onclick = () => {
      const items = [
        { label: '安排到时间', icon: 'squareCheck', fn: () => root.querySelector('[data-f="alloc"]').click() },
        { label: '移到回收站', icon: 'trash', danger: true, fn: () => DS.trashTodo(t.id) },
      ];
      DS.menu(menu, items, t.title);
    };
    const cls = root.querySelector('[data-close]');
    if (cls) cls.onclick = () => close();
  }
  DS.mountTodo = mountTodo;

  /* ---------------- Event Detail ---------------- */
  DS.eventDetail = function (id, opts) {
    opts = opts || {};
    const e = DS.ev(id);
    if (!e) return null;
    const isSeries = !!e.repeat;
    const occDate = opts.date ? opts.date : (isSeries ? (e.occStart || e.start.slice(0, 10)) : e.start.slice(0, 10));
    const scopeThis = !!(isSeries && opts.date); /* opened from a specific occurrence */
    const mobile = !!opts.mobile;
    const readOnlyThis = scopeThis; /* occurrence: title/time/loc read-only per spec */
    const t0 = e.allDay ? null : e.start.slice(11, 16), t1 = e.allDay ? null : e.end.slice(11, 16);
    const endDiff = (e.end.slice(0, 10) !== e.start.slice(0, 10));

    const head = '<div class="dp-head"><span class="kind">日程</span>' + (isSeries ? scopeBadge('event', true, scopeThis ? occDate : null) : '') +
      '<span class="sp"></span>' + (mobile ? '' : '<button class="iconbtn" type="button" aria-label="更多动作" data-menu>' + I('dots', 15) + '</button>' +
      '<button class="iconbtn" type="button" aria-label="关闭详情" data-close>' + I('x', 15) + '</button>') + '</div>';

    const timeTxt = e.allDay
      ? U.md(e.start.slice(0, 10)) + (endDiff ? ' – ' + U.md(e.end.slice(0, 10)) : '') + ' · 全天'
      : U.md(e.start.slice(0, 10)) + ' ' + t0 + '–' + (endDiff ? U.mdShort(e.end.slice(0, 10)) + ' ' : '') + t1;

    const tagRow = '<div class="section-h" style="margin-top:12px"><b>标签</b><button type="button" data-f="tags"' + (readOnlyThis ? ' disabled' : '') + '>' + ((e.tags || []).length ? '编辑' : '+ 添加标签') + '</button></div>' +
      '<div class="tagrow" style="padding-top:2px">' + ((e.tags || []).length ? e.tags.map((n) =>
        '<span class="chip"><span class="sw" style="background:' + DS.tagCol(n) + '"></span>' + esc(DS.tagName(n)) +
        '<button class="x" type="button" data-rmtag="' + esc(n) + '" aria-label="移除标签 ' + esc(DS.tagName(n)) + '"' + (readOnlyThis ? ' disabled' : '') + '>' + I('x', 10) + '</button></span>').join('') : '') + '</div>';

    const body = '<div class="dp-body">' +
      '<div class="dp-title' + (mobile ? ' padl0' : '') + '"><textarea rows="1" data-title aria-label="日程标题"' + (readOnlyThis ? ' readonly' : '') + '>' + esc(e.title) + '</textarea>' +
        (readOnlyThis ? '<span class="lockhint">' + I('lock', 11) + '本次只读</span>' : '') + '</div>' +
      '<div class="dp-sub' + (mobile ? ' padl0' : '') + '"><span>' + esc(U.rel(occDate)) + ' · ' + esc(U.durTxt(t0 || '00:00', t1 || '23:59')) + '</span></div>' +
      '<div class="section"><div class="section-h"><b>时间</b></div>' +
        (isSeries ? '<div class="scopeline"><span class="badge series">' + I('repeat', 10) + esc(DS.repLabel(e.repeat)) + '</span>' + (scopeThis ? '<span>本次日期 ' + esc(U.md(occDate)) + '</span>' : '') + '</div>' : '') +
        '<button class="field" type="button" data-f="time"' + (readOnlyThis ? ' disabled' : '') + '><span class="fk">' + I('calendar', 12) + '开始</span><span class="fv">' + (e.allDay ? U.md(e.start.slice(0, 10)) : U.md(e.start.slice(0, 10)) + ' ' + t0) + (!readOnlyThis ? I('chevR', 11) : '') + '</span></button>' +
        '<button class="field" type="button" data-f="time"' + (readOnlyThis ? ' disabled' : '') + '><span class="fk">' + I('calendar', 12) + '结束</span><span class="fv">' + (e.allDay ? U.md(e.end.slice(0, 10)) : U.md(e.end.slice(0, 10)) + ' ' + t1) + (!readOnlyThis ? I('chevR', 11) : '') + '</span></button>' +
        '<div class="field"><span class="fk">' + I('sun', 12) + '全天</span><span class="fv"><button class="sw' + (e.allDay ? ' on' : '') + '" type="button" data-allday role="switch" aria-checked="' + e.allDay + '" aria-label="全天"' + (readOnlyThis ? ' disabled' : '') + '></button></span></div>' +
        '<button class="field" type="button" data-f="repeat"' + (readOnlyThis ? ' disabled' : '') + '><span class="fk">' + I('repeat', 12) + '重复</span><span class="fv">' + esc(DS.repLabel(e.repeat)) + (!readOnlyThis ? I('chevR', 11) : '') + '</span></button>' +
        '<button class="field" type="button" data-f="remind"><span class="fk">' + I('bell', 12) + '提醒</span><span class="fv">' + ((e.reminders || []).length ? e.reminders.length + ' 条 · ' + esc(U.rel(e.reminders[0].at.slice(0, 10))) + ' ' + e.reminders[0].at.slice(11, 16) : '<span class="mut">未设置</span>') + I('chevR', 11) + '</span></button>' +
      '</div>' +
      '<div class="section"><div class="section-h"><b>整理</b></div>' +
        '<button class="field" type="button" data-f="cal"' + (readOnlyThis ? ' disabled' : '') + '><span class="fk">' + I('folder', 12) + '日历</span><span class="fv"><span class="sw" style="background:' + DS.cat(e.cal).col + '"></span>' + esc(DS.calName(e.cal)) + (!readOnlyThis ? I('chevR', 11) : '') + '</span></button>' +
        '<button class="field" type="button" data-f="loc"' + (readOnlyThis ? ' disabled' : '') + '><span class="fk">' + I('pin', 12) + '地点</span><span class="fv">' + (e.loc ? esc(e.loc) : '<span class="mut">未设置</span>') + (!readOnlyThis ? I('chevR', 11) : '') + '</span></button>' +
        tagRow +
      '</div>' +
      '<div class="section"><div class="section-h"><b>内容</b></div>' +
        '<textarea class="notes" data-notes placeholder="写点什么…">' + esc(e.notes || '') + '</textarea>' +
      '</div>' +
      '<div class="section"><div class="section-h"><b>附件</b><button type="button" data-f="attach"' + (readOnlyThis ? ' disabled' : '') + '>' + I('plus', 11) + '添加</button></div>' +
        ((e.attach || []).length ? attachList(e.attach, { remove: true }) : '<div class="ok-note">还没有附件。</div>') + '</div>' +
      '</div>';

    const note = isSeries ? '<div class="dp-note">' + I('repeat', 11) + (scopeThis
      ? ' 重复日程的本次只支持「删除本次」；标题、时间、地点会影响整个系列。'
      : ' 正在编辑整个系列：下列修改会应用到每一次。') +
      ' <button type="button" class="linkbtn" data-series>' + (scopeThis ? '切到系列设置' : '回到本次') + '</button></div>' : '';
    const foot = '<div class="dp-foot"><button class="btn" type="button" data-f="time"' + (readOnlyThis ? ' disabled' : '') + '>' + I('calendar', 13) + '改时间</button>' +
      (scopeThis ? '<button class="btn" type="button" data-delocc>删除本次</button>' : '') +
      '<div class="sp"></div><span class="scope">' + esc(timeTxt) + '</span></div>';

    return { html: head + body + note + foot, mount: (root, ctx) => mountEvent(root, e, occDate, scopeThis, ctx) };
  };

  function mountEvent(root, e, occDate, scopeThis, ctx) {
    const close = (ctx && ctx.close) || (() => {});
    const readOnly = scopeThis;
    const title = root.querySelector('[data-title]');
    if (title) {
      const autoH = () => { title.style.height = 'auto'; title.style.height = title.scrollHeight + 'px'; };
      autoH();
      if (!readOnly) {
        title.oninput = () => { e.title = title.value; autoH(); };
        const commit = () => {
          if (!title.value.trim()) { title.value = e.title; return; }
          if (e.title !== title.value.trim()) { e.title = title.value.trim(); }
          DS.persist();
        };
        title.onchange = commit;
        /* closing the detail with an un-blurred title must still keep the edit (F08) */
        title.onblur = commit;
      }
    }
    const notes = root.querySelector('[data-notes]');
    if (notes) notes.onchange = () => { e.notes = notes.value; DS.persist(); };
    const ad = root.querySelector('[data-allday]');
    if (ad) ad.onclick = () => {
      if (readOnly) return;
      e.allDay = !e.allDay;
      if (e.allDay) { e.start = e.start.slice(0, 10) + 'T00:00'; e.end = e.end.slice(0, 10) + 'T23:59'; }
      else { const sd = e.start.slice(0, 10), ed = e.end.slice(0, 10); e.start = sd + 'T09:00'; e.end = (ed < sd ? sd : ed) + 'T10:00'; }
      DS.persist(); DS.render();
    };
    root.querySelectorAll('[data-f]').forEach((b) => b.onclick = () => {
      if (b.disabled) return;
      const f = b.dataset.f;
      if (f === 'time') {
        DS.eventTimePicker({ allDay: e.allDay, start: e.start, end: e.end }, (v) => {
          if (scopeThis) {
            DS.confirmAction('修改整个系列？', '这是重复日程。改时间会应用到整个系列，并非只改 ' + U.md(occDate) + ' 这一次。', '修改整个系列', () => {
              e.start = v.start; e.end = v.end; e.allDay = v.allDay; DS.persist(); DS.render();
            }, { danger: false });
          } else { e.start = v.start; e.end = v.end; e.allDay = v.allDay; DS.persist(); DS.render(); }
        });
      } else if (f === 'repeat') {
        DS.repeatPicker(e.repeat, (rep) => {
          e.repeat = rep;
          if (rep) e.occStart = e.occStart || e.start.slice(0, 10);
          DS.persist(); DS.render();
        }, { baseDate: e.start.slice(0, 10) });
      } else if (f === 'remind') {
        DS.reminderEditor(e.start, e.reminders, (list) => { e.reminders = list; DS.persist(); DS.render(); });
      } else if (f === 'cal') {
        DS.calendarPicker(e.cal, (id) => { e.cal = id; DS.persist(); DS.render(); }, b);
      } else if (f === 'loc') {
        DS.textPrompt('地点', e.loc || '', (v) => { e.loc = v; DS.persist(); DS.render(); }, '例如 3F 会议室');
      } else if (f === 'tags') {
        DS.tagEditor(e.tags, (ids) => { e.tags = ids; DS.persist(); DS.render(); });
      } else if (f === 'attach') {
        DS.attachEditor(true, e, (list) => { e.attach = list; DS.persist(); DS.render(); });
      }
    });
    root.querySelectorAll('[data-rmtag]').forEach((b) => b.onclick = () => {
      const id = b.dataset.rmtag; const before = e.tags.slice();
      e.tags = e.tags.filter((x) => x !== id); DS.persist(); DS.render();
      DS.toast('已移除标签「' + DS.tagName(id) + '」', '撤销', () => { e.tags = before; DS.persist(); DS.render(); });
    });
    root.querySelectorAll('[data-openfile]').forEach((b) => b.onclick = () => DS.openAttachment(b.dataset.openfile, e.attach || []));
    root.querySelectorAll('[data-rmfile]').forEach((b) => b.onclick = () => {
      const id = b.dataset.rmfile; const f = (e.attach || []).find((x) => x.id === id); const before = (e.attach || []).slice();
      e.attach = (e.attach || []).filter((x) => x.id !== id); DS.persist(); DS.render();
      if (f) DS.toast('已移除附件「' + f.name + '」', '撤销', () => { e.attach = before; DS.persist(); DS.render(); });
    });
    const delocc = root.querySelector('[data-delocc]');
    if (delocc) delocc.onclick = () => DS.deleteEventOccurrence(e, occDate);
    /* scopeThis is read-only for series fields; the occurrence keeps its own reminder list
       only if the model had occurrences — this prototype has no per-occurrence reminders,
       so the reminder editor writes to the series behind an explicit confirmation (F01) */
    if (readOnly && root.querySelector('[data-f="remind"]')) {
      root.querySelector('[data-f="remind"]').onclick = () => {
        DS.reminderEditor(e.start, e.reminders, (list) => {
          DS.confirmAction('提醒属于整个系列？', 'R9.1 原型里提醒挂在系列上，不区分单次。修改会应用到每一次「' + e.title + '」。', '应用到系列', () => {
            e.reminders = list; DS.persist(); DS.render();
          }, { danger: false });
        });
      };
    }
    const ser = root.querySelector('[data-series]');
    if (ser) ser.onclick = () => {
      if (DS.isMobile()) {
        const top = S.mobStack[S.mobStack.length - 1];
        if (top && top.kind === 'event-detail') top.date = scopeThis ? null : occDate;
      } else if (S.detail) S.detail.date = scopeThis ? null : occDate;
      DS.render();
    };
    const menu = root.querySelector('[data-menu]');
    if (menu) menu.onclick = () => DS.menu(menu, [
      { label: e.repeat ? '删除整个系列' : '移到回收站', icon: 'trash', danger: true, fn: () => DS.trashEvent(e.id) },
    ], '日程');
    const cls = root.querySelector('[data-close]');
    if (cls) cls.onclick = () => close();
  }
  DS.mountEvent = mountEvent;

  /* ---------------- lifecycle: open / close (desktop pane vs mobile page) ---------------- */
  DS.openTodoDetail = (id, date) => {
    if (!DS.todo(id)) { DS.toast('这条待办已不存在'); return; }
    DS.openDetail('todo', id, date || null);
  };
  DS.openEventDetail = (id, date) => {
    if (!DS.ev(id)) { DS.toast('这个日程已不存在'); return; }
    DS.openDetail('event', id, date || null);
  };

  /* ---------------- completion with precise undo ---------------- */
  /* completion for repeating occurrences: only the plans attached to that date are released */
  function completionWithRelease(t, date) {
    const d = date || U.TODAY;
    const was = !!(t.occDone && t.occDone[d]);
    if (was) {
      delete t.occDone[d];
      DS.persist(); DS.render();
      DS.toast('已取消 ' + U.mdShort(d) + ' 的完成');
      return;
    }
    const released = [];
    (t.allocs || []).slice().forEach((a) => {
      const belongs = (a.occDate || a.date) === d;
      if (!belongs) return;
      if (a.date < d && !a.occDate) return;
      const index = t.allocs.findIndex((x) => x.id === a.id);
      if (index >= 0) { released.push({ alloc: { ...a }, index }); t.allocs.splice(index, 1); }
    });
    t.occDone = t.occDone || {}; t.occDone[d] = true;
    DS.markRecentDone(t.id, d, DS.groupOf(t, d));
    DS.persist(); DS.render();
    DS.toast('已完成 ' + U.mdShort(d) + ' 这一次' + (released.length ? '，并释放 ' + released.length + ' 段计划' : ''), '撤销', () => {
      delete t.occDone[d];
      released.slice().sort((a, b) => a.index - b.index).forEach((r) => { t.allocs = t.allocs || []; t.allocs.splice(Math.min(r.index, t.allocs.length), 0, r.alloc); });
      DS.persist(); DS.render();
    });
  }

  DS.completeTodo = function (id, occDate) {
    if (typeof occDate === 'boolean') occDate = null; /* legacy (id, false, date) callers */
    const t = DS.todo(id); if (!t) return;
    const date = occDate || U.TODAY;
    if (t.repeat) {
      t.occDone = t.occDone || {};
      const was = !!t.occDone[date];
      if (!was) DS.markRecentDone(id, date, DS.groupOf(t, date));
      t.occDone[date] = !was;
      DS.persist(); DS.render();
      if (!was) DS.toast('已完成 ' + U.mdShort(date) + ' 这一次', '撤销', () => { delete t.occDone[date]; DS.persist(); DS.render(); });
      else DS.toast('已取消 ' + U.mdShort(date) + ' 的完成', '撤销', () => { t.occDone[date] = true; DS.persist(); DS.render(); });
      return;
    }
    if (t.done) {
      t.done = false; delete t.doneAt;
      DS.persist(); DS.render();
      DS.toast('已取消完成「' + t.title + '」');
      return;
    }
    t.done = true; t.doneAt = U.TODAY;
    /* §8.4: the row stays in place for ~5s, then regroups */
    DS.markRecentDone(id, null, DS.groupOf(t, U.TODAY));
    /* completion releases future allocations; the undo restores exactly those */
    const released = [];
    (t.allocs || []).slice().forEach((a) => {
      if (a.date < U.TODAY) return;
      const index = t.allocs.findIndex((x) => x.id === a.id);
      if (index >= 0) { released.push({ alloc: { ...a }, index }); t.allocs.splice(index, 1); }
    });
    DS.persist(); DS.render();
    DS.toast('已完成「' + t.title + '」' + (released.length ? '，并释放 ' + released.length + ' 段未来计划' : ''), '撤销', () => {
      t.done = false; delete t.doneAt;
      released.slice().sort((a, b) => a.index - b.index).forEach((r) => {
        t.allocs = t.allocs || [];
        t.allocs.splice(Math.min(r.index, t.allocs.length), 0, r.alloc);
      });
      DS.persist(); DS.render();
    });
  };

  /* ---------------- trash ---------------- */
  DS.trashTodo = (id) => {
    const t = DS.todo(id); if (!t) return;
    const item = { id: DS.uid('tr'), kind: 'todo', at: U.TODAY, todo: JSON.parse(JSON.stringify(t)) };
    DS.D.todos = DS.D.todos.filter((x) => x.id !== id);
    DS.D.trash.unshift(item);
    if (S.detail && S.detail.kind === 'todo' && S.detail.id === id) S.detail = null;
    const stack = S.mobStack.filter((p) => !(p.kind === 'todo-detail' && p.id === id));
    S.mobStack = stack;
    DS.persist(); DS.render();
    DS.toast('已移到回收站「' + t.title + '」', '撤销', () => {
      DS.D.trash = DS.D.trash.filter((x) => x.id !== item.id);
      DS.D.todos.unshift(t); DS.persist(); DS.render();
    });
  };
  DS.trashEvent = (id) => {
    const e = DS.ev(id); if (!e) return;
    const item = { id: DS.uid('tr'), kind: 'event', at: U.TODAY, event: JSON.parse(JSON.stringify(e)) };
    DS.D.events = DS.D.events.filter((x) => x.id !== id);
    DS.D.trash.unshift(item);
    if (S.detail && S.detail.kind === 'event' && S.detail.id === id) S.detail = null;
    S.mobStack = S.mobStack.filter((p) => !(p.kind === 'event-detail' && p.id === id));
    DS.persist(); DS.render();
    DS.toast('已移到回收站「' + e.title + '」', '撤销', () => {
      DS.D.trash = DS.D.trash.filter((x) => x.id !== item.id);
      DS.D.events.unshift(e); DS.persist(); DS.render();
    });
  };

  /* ---------------- recurring event: delete this occurrence via EXDATE ---------------- */
  DS.deleteEventOccurrence = function (e, date) {
    if (!e || !e.repeat) { DS.toast('这个日程不是重复日程'); return; }
    const d = date || e.occStart || e.start.slice(0, 10);
    const before = (e.exdates || []).slice();
    e.exdates = before.concat([d]);
    DS.persist(); DS.render();
    if (S.detail && S.detail.kind === 'event' && S.detail.date === d) S.detail = null;
    DS.toast('已删除本次 ' + U.mdShort(d) + '；其他日期保留', '撤销', () => { e.exdates = before; DS.persist(); DS.render(); });
  };

  /* ---------------- child todos ---------------- */
  DS.createChild = function (parent, title) {
    const child = {
      id: DS.uid('t'), title, notes: '', cal: parent.cal, priority: 0, tags: [],
      due: { hasTime: false, date: null, time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [],
      done: false, doneAt: null, parentId: parent.id,
    };
    DS.D.todos.push(child); DS.persist();
    return child;
  };

  /* ---------------- attachments ---------------- */
  DS.storeLocalFile = function (file) {
    const f = { id: DS.uid('f'), name: file.name, size: file.size, remote: false };
    DS.localFiles = DS.localFiles || {};
    DS.localFiles[f.id] = file;
    return f;
  };
  DS.openAttachment = function (fid, list) {
    const f = (list || []).find((x) => x.id === fid); if (!f) return;
    if (f.remote) {
      DS.dialog({
        title: f.name, width: 360,
        body: '<div class="att-fail"><b>远端文件不可用</b><p>R9.1 原型没有后端存储，' + esc(f.name) + ' 只在正式应用里可下载。这里的附件记录会随对象保留。</p></div>',
        foot: '<button class="btn primary" type="button" data-ok>知道了</button>',
        onMount: (root, close) => { root.querySelector('[data-ok]').onclick = () => close(); },
      });
      return;
    }
    const blob = DS.localFiles && DS.localFiles[fid];
    if (!blob) {
      DS.toast('「' + f.name + '」是本地附件记录，原文件只在添加它的那次会话中可用');
      return;
    }
    const url = URL.createObjectURL(blob);
    const w = window.open(url, '_blank');
    if (!w) { const a = document.createElement('a'); a.href = url; a.download = f.name; a.click(); }
    setTimeout(() => URL.revokeObjectURL(url), 60000);
    DS.toast('已打开「' + f.name + '」');
  };

  /* ---------------- pane mounting ---------------- */
  DS.detailPane = function (width) {
    if (!S.detail) return '';
    const built = S.detail.kind === 'todo' ? DS.todoDetail(S.detail.id, { date: S.detail.date }) : DS.eventDetail(S.detail.id, { date: S.detail.date });
    if (!built) return '';
    return '<div class="detail-pane' + (width === 'wide' ? ' wide' : '') + '" data-detail-pane>' + built.html + '</div>';
  };
  DS.mountDetailPane = function (root, onClose) {
    const pane = root.querySelector('[data-detail-pane]');
    if (!pane || !S.detail) return;
    const built = S.detail.kind === 'todo' ? DS.todoDetail(S.detail.id, { date: S.detail.date }) : DS.eventDetail(S.detail.id, { date: S.detail.date });
    if (!built) { S.detail = null; DS.render(); return; }
    built.mount(pane, { close: onClose || (() => DS.closeDetail()) });
  };

  /* ---------------- narrow desktop full detail page (1000–1179) ---------------- */
  DS.detailPage = function (onClose) {
    if (!S.detail) return '';
    /* The page owns its own back control; build without the pane's close button
       so the narrow layout has exactly one close affordance. */
    const built = S.detail.kind === 'todo' ? DS.todoDetail(S.detail.id, { mobile: true, date: S.detail.date }) : DS.eventDetail(S.detail.id, { mobile: true, date: S.detail.date });
    if (!built) { S.detail = null; return ''; }
    return '<div class="page detail-page" data-detail-page>' +
      '<div class="dp-top"><button class="iconbtn" type="button" data-dpback aria-label="返回">' + I('arrowL', 18) + '</button>' +
      '<span class="crumb">' + (S.detail.kind === 'todo' ? '待办' : '日程') + '</span><div class="sp"></div></div>' +
      '<div class="dp-page-scroll" data-page-scroll>' + built.html + '</div></div>';
  };
  DS.mountDetailPage = function (root) {
    const page = root.querySelector('[data-detail-page]');
    if (!page || !S.detail) return;
    const built = S.detail.kind === 'todo' ? DS.todoDetail(S.detail.id, { mobile: true, date: S.detail.date }) : DS.eventDetail(S.detail.id, { mobile: true, date: S.detail.date });
    if (!built) { S.detail = null; DS.render(); return; }
    built.mount(page, { close: () => DS.closeDetail() });
    const back = page.querySelector('[data-dpback]'); if (back) back.onclick = () => DS.closeDetail();
  };
})();

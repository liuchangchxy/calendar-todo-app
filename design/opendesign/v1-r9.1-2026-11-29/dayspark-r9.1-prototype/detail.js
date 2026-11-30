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
  /* S57: for a series opened on a specific occurrence, the due shown here is the
     derived due of that instance (same clock, that day), not the series anchor's
     original date. The rule itself stays in the series settings. */
  function derivedDue(t, date) {
    const d = t.due;
    if (!d || !d.date) return null;
    const day = t.repeat ? (date || null) : null;
    if (!day) return null;
    return { date: day, hasTime: d.hasTime, time: d.time };
  }
  function dueLine(t, date) {
    const d = t.due;
    if (!d || !d.date) return '<span class="mut">没有截止</span>';
    const derived = derivedDue(t, date);
    const shown = derived || d;
    const over = DS.isOverdue(t, date) && !DS.isDone(t, date);
    const txt = shown.hasTime ? U.md(shown.date) + ' ' + shown.time : U.md(shown.date) + ' · 仅日期';
    return '<span class="' + (over ? 'tx-err' : 'tx-warn') + '">' + esc(txt) + '</span>' + (derived ? '<span class="tagtext mut">本次派生</span>' : '') + (over ? '<span class="tx-err tagtext">已逾期</span>' : '');
  }
  function allocLines(t, only) {
    const list = (only || t.allocs || []).slice().sort((a, b) => a.date.localeCompare(b.date) || a.start.localeCompare(b.start));
    return list;
  }
  /* S59: a plan ending on more than one day later is not "次日". Name the real
     relation: 次日 only when the end date is exactly the start's next day. */
  function endLabel(a) {
    const days = DS.allocDates(a).length;
    if (days <= 1) return '';
    if (days === 2) return '次日';
    return days + ' 天后（第 ' + days + ' 天）';
  }
  /* B14/S60: the plan segment the user actually clicked, whatever surface opened it:
     desktop pane (S.detail.allocId) or the mobile page (mobStack top). */
  function allocFocus(id) {
    if (S.detail && S.detail.allocId === id) return true;
    const top = (S.mobStack || [])[S.mobStack.length - 1];
    return !!(top && top.allocId === id);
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
      '<button type="button" data-prio="' + i + '"' + (t.priority === i ? ' class="on"' : '') + ' aria-pressed="' + (t.priority === i) + '"' + (scopeThis ? ' disabled' : '') + '>' + l + '</button>').join('') + '</div>';

    const tagRow = '<div class="section"><div class="section-h"><b>标签</b><button type="button" data-f="tags">' + ((t.tags && t.tags.length) ? '编辑' : '+ 添加标签') + '</button></div>' +
      '<div class="tagrow">' + ((t.tags && t.tags.length) ? t.tags.map((n) =>
        '<span class="chip"><span class="sw" style="background:' + DS.tagCol(n) + '"></span>' + esc(DS.tagName(n)) +
        '<button class="x" type="button" data-rmtag="' + esc(n) + '" aria-label="移除标签 ' + esc(DS.tagName(n)) + '"' + (scopeThis ? ' disabled' : '') + '>' + I('x', 10) + '</button></span>').join('') : '') + '</div></div>';

    /* subtasks are real child todos, with their own detail */
    const children = DS.D.todos.filter((x) => x.parentId === t.id);
    const subs = '<div class="section"><div class="section-h"><b>子任务</b><span class="ct">' + children.filter((c) => DS.isDone(c, U.TODAY)).length + '/' + children.length + '</span></div>' +
      (children.length ? '<div class="sub-list">' + children.map((c) => {
        /* S21: a repeating child has per-occurrence completion; the parent row shows
           today's real state, and its checkbox asks when the instance is not fixed. */
        const cDone = DS.isDone(c, U.TODAY);
        return '<div class="sub-row' + (cDone ? ' done' : '') + '"><button class="ck' + (cDone ? ' on' : '') + '" type="button" data-subck="' + c.id + '" aria-label="' + (cDone ? '取消完成 ' : '完成 ') + esc(c.title) + '">' + (cDone ? I('check', 9) : '') + '</button>' +
          '<button class="t" type="button" data-subopen="' + c.id + '">' + esc(c.title) + '</button><span class="w3">' + (c.repeat ? '重复子待办 · ' + esc(DS.repLabel(c.repeat)) : '子待办') + ' · 继承「' + esc(DS.calName(c.cal)) + '」</span></div>';
      }).join('') + '</div>' : '') +
      '<div class="sub-add"><input data-subnew placeholder="添加子任务，回车创建" aria-label="新子任务标题"><button class="btn sm" type="button" data-subadd>添加</button></div>' +
      '<div class="ok-note">子任务是独立的待办；继承父待办的日历，不继承截止、安排、优先级、提醒。</div></div>';

    const plans = scopeThis ? DS.plansFor(t, occDate) : (t.allocs || []);
    const allocRow = '<div class="section"><div class="section-h"><b>计划执行</b>' + (scopeThis ? '<span class="ct">仅 ' + esc(U.mdShort(occDate)) + ' 这一次</span>' : '') + '<button type="button" data-f="alloc">' + (plans.length ? '新增' : '+ 安排时间') + '</button></div>' +
      (plans.length
        ? '<div class="alloc-list">' + allocLines(t, plans).map((a) =>
          '<div class="alloc-row' + (allocFocus(a.id) ? ' focus' : '') + '"><button class="t" type="button" data-alloc="' + a.id + '"><b>' + esc(U.md(a.date)) + '</b><span>' + a.start + '–' + a.end + (a.endDate && a.endDate !== a.date ? ' · ' + esc(endLabel(a)) + ' ' + esc(U.mdShort(a.endDate)) : '') + '</span></button>' +
          '<span class="dur">' + U.durTxt(a.start, a.end) + (a.endDate && a.endDate !== a.date ? ' · 跨日' : '') + '</span>' +
          '<button class="iconbtn sm" type="button" data-allocrm="' + a.id + '" aria-label="取消这段计划">' + I('x', 13) + '</button></div>').join('') + '</div>'
        : '<div class="ok-note">' + (scopeThis ? '这一次还没有计划执行时间。' : '还没有计划执行时间。') + '安排只影响「什么时候做」，不改截止。</div>') + '</div>';

    const body = '<div class="dp-body">' +
      '<div class="dp-title' + (mobile ? ' padl0' : '') + '"><textarea rows="1" data-title aria-label="待办标题"' + (scopeThis ? ' readonly' : '') + '>' + esc(t.title) + '</textarea>' +
        (scopeThis ? '<span class="lockhint">' + I('lock', 11) + '标题属于整个系列</span>' : '') + '</div>' +
      '<div class="dp-sub' + (mobile ? ' padl0' : '') + '"><span>' + (isSeries ? (scopeThis ? '本次 · ' + U.md(occDate) : '整个系列') : (t.due && t.due.date ? U.md(t.due.date) : '未排日期')) + '</span>' +
        (isChild && parent ? '<span class="sep">·</span><span>属于「' + esc(parent.title) + '」</span>' : '') + '</div>' +
      '<div class="section"><div class="section-h"><b>时间</b></div>' +
        (isSeries ? '<div class="scopeline"><span class="badge series">' + I('repeat', 10) + '重复待办</span><span>' + esc(DS.repLabel(t.repeat)) + '</span></div>' : '') +
        '<button class="field" type="button" data-f="due"><span class="fk">' + I('calendar', 12) + '截止</span><span class="fv">' + dueLine(t, occDate) + I('chevR', 11) + '</span></button>' +
        '<div class="field"><span class="fk">' + I('squareCheck', 12) + '计划执行</span><span class="fv">' + (scopeThis
          ? (plans.length ? '<span>本次 ' + plans.length + ' 段 · 系列共 ' + (t.allocs || []).length + ' 段</span>' : '<span class="mut">本次未安排 · 系列共 ' + (t.allocs || []).length + ' 段</span>')
          : ((t.allocs || []).length ? '<span>' + (t.allocs || []).length + ' 段</span>' : '<span class="mut">未安排</span>')) + '</span></div>' +
        '<button class="field" type="button" data-f="repeat"><span class="fk">' + I('repeat', 12) + '重复</span><span class="fv">' + esc(DS.repLabel(t.repeat)) + I('chevR', 11) + '</span></button>' +
        '<button class="field" type="button" data-f="remind"><span class="fk">' + I('bell', 12) + '提醒</span><span class="fv">' + ((t.reminders || []).length ? t.reminders.length + ' 条 · ' + esc(U.rel(t.reminders[0].at.slice(0, 10))) + ' ' + t.reminders[0].at.slice(11, 16) : '<span class="mut">未设置</span>') + I('chevR', 11) + '</span></button>' +
      '</div>' +
      '<div class="section"><div class="section-h"><b>整理</b></div>' +
        '<button class="field" type="button" data-f="cal"><span class="fk">' + I('folder', 12) + '日历</span><span class="fv"><span class="sw" style="background:' + DS.cat(t.cal).col + '"></span>' + esc(DS.calName(t.cal)) + I('chevR', 11) + '</span></button>' +
        '<div class="field"><span class="fk">' + I('alert', 12) + '优先级</span><span class="fv prio-inline">' + prio + '</span></div>' +
        '<div class="section-h" style="margin-top:10px"><b>标签</b><button type="button" data-f="tags">' + ((t.tags && t.tags.length) ? '编辑' : '+ 添加标签') + '</button></div>' +
        '<div class="tagrow" style="padding-top:2px">' + ((t.tags && t.tags.length) ? t.tags.map((n) =>
          '<span class="chip"><span class="sw" style="background:' + DS.tagCol(n) + '"></span>' + esc(DS.tagName(n)) +
          '<button class="x" type="button" data-rmtag="' + esc(n) + '" aria-label="移除标签 ' + esc(DS.tagName(n)) + '"' + (scopeThis ? ' disabled' : '') + '>' + I('x', 10) + '</button></span>').join('') : '<span class="hint">' + '没有标签 · 点右侧添加' + '</span>') + '</div>' +
      '</div>' +
      allocRow +
      '<div class="section"><div class="section-h"><b>内容</b>' + (scopeThis ? '<span class="ct">整个系列</span>' : '') + '</div>' +
        '<textarea class="notes" data-notes placeholder="写点什么…"' + (scopeThis ? ' readonly' : '') + '>' + esc(t.notes || '') + '</textarea>' +
      '</div>' + subs +
      '<div class="section"><div class="section-h"><b>附件</b><button type="button" data-f="attach">' + I('plus', 11) + '添加</button></div>' + attachList(t.attach, { remove: true }) + '</div>' +
      '</div>';

    const note = scopeThis ? '<div class="dp-note info">' + I('repeat', 11) + ' 这是重复待办的「本次」：完成与安排只影响这一次；标题、备注、优先级、标签、提醒、附件与重复规则属于整个系列。<button type="button" data-series class="linkbtn">切到系列</button></div>' : '';
    /* U122: the series entry has no single completion state — it offers a neutral
       "选择实例" action that then acts on the chosen occurrence; only a concrete
       occurrence shows the real 完成 / 取消完成 state. */
    const foot = '<div class="dp-foot">' + (isSeries && !scopeThis
      ? '<button class="btn primary" type="button" data-done>' + I('repeat', 13) + '选择实例</button>'
      : '<button class="btn primary" type="button" data-done>' + (done ? '取消完成' : '完成') + '</button>') +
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
    const seriesScope = !!(t.repeat && occDate);
    const title = root.querySelector('[data-title]');
    if (title && seriesScope) {
      /* U118: the occurrence view reads the series title; switching to the series
         is the only way to rename it. */
      title.readOnly = true;
      title.onclick = () => DS.toast('标题属于整个系列；请切到系列设置修改');
    } else if (title) {
      const autoH = () => { title.style.height = 'auto'; title.style.height = title.scrollHeight + 'px'; };
      autoH();
      /* S18: typing edits a draft, not the stored title. Only a non-empty committed
         value is written; clearing the field and leaving restores the saved value. */
      const saved = t.title;
      title.oninput = () => { autoH(); };
      const commitT = () => {
        const v = title.value.trim();
        if (!v) {
          title.value = t.title || saved || '未命名待办';
          autoH();
          DS.toast('标题不能为空；已保留原来的标题');
          return;
        }
        if (t.title !== v) {
          t.title = v;
          if (!DS.persist()) DS.toast('标题已保留在页面，但本地存储写入失败；请检查浏览器存储权限');
        }
      };
      title.onchange = commitT;
      title.onblur = commitT; /* close without blurring still saves (F08) */
    }
    const notes = root.querySelector('[data-notes]');
    if (notes && seriesScope) {
      notes.readOnly = true;
      notes.onclick = () => DS.toast('备注属于整个系列；请切到系列设置修改');
    } else if (notes) notes.onchange = () => { t.notes = notes.value; DS.persist(); };

    root.querySelectorAll('[data-done]').forEach((b) => b.onclick = () => {
      /* a series opened from its list entry asks which occurrence; a known instance completes directly */
      if (t.repeat && !occDate) DS.pickOccurrence(t, { title: '完成哪一次？', from: U.TODAY, mode: 'complete' }, (d) => DS.completeTodo(t.id, d, U.TODAY));
      else DS.completeTodo(t.id, occDate || null, occDate || U.TODAY);
    });
    root.querySelectorAll('[data-prio]').forEach((b) => b.onclick = () => {
      if (seriesScope) { DS.toast('优先级属于整个系列；请切到系列设置修改'); return; }
      t.priority = +b.dataset.prio; DS.persist(); DS.render();
    });
    root.querySelectorAll('[data-f]').forEach((b) => b.onclick = () => {
      const f = b.dataset.f;
      if (f === 'due') {
        if (occDate) { DS.toast('截止属于整个系列；本次只能在系列设置里修改'); return; }
        DS.duePicker(t.due, (v) => { t.due = v; DS.persist(); DS.render(); });
      } else if (f === 'alloc') {
        /* one plan, written through the shared path; Undo removes the id we created */
        DS.arrangeViaUI(t, occDate, { date: occDate || (t.due && t.due.date) || S.browse });
      } else if (f === 'repeat') {
        if (occDate) { DS.toast('重复规则属于整个系列；请在系列设置里修改'); return; }
        DS.repeatPicker(t.repeat, (rep) => {
          const wasSeries = !!t.repeat;
          const setOrDrop = (obj, key, val) => { if (val === null || val === undefined) delete obj[key]; else obj[key] = val; };
          /* R11-B/R11-C: ONE complete field set is used for applying, comparing and
             rolling back. done/doneAt/archivedOccDone are part of the same snapshot,
             so a later completion is a real conflict and a refused write restores
             every field the rule change touched. */
          const stateOf = (x) => ({
            repeat: x.repeat ? JSON.parse(JSON.stringify(x.repeat)) : null,
            occStart: x.occStart === undefined ? null : x.occStart,
            occDone: x.occDone === undefined ? null : JSON.parse(JSON.stringify(x.occDone)),
            archived: x.archivedOccDone === undefined ? null : JSON.parse(JSON.stringify(x.archivedOccDone)),
            done: !!x.done,
            doneAt: x.doneAt === undefined ? null : x.doneAt,
            allocs: JSON.parse(JSON.stringify(x.allocs || [])),
          });
          const restoreState = (x, s) => {
            setOrDrop(x, 'repeat', s.repeat ? JSON.parse(JSON.stringify(s.repeat)) : null);
            setOrDrop(x, 'occStart', s.occStart);
            setOrDrop(x, 'occDone', s.occDone ? JSON.parse(JSON.stringify(s.occDone)) : null);
            setOrDrop(x, 'archivedOccDone', s.archived ? JSON.parse(JSON.stringify(s.archived)) : null);
            if (s.done) { x.done = true; setOrDrop(x, 'doneAt', s.doneAt); } else { x.done = false; delete x.doneAt; }
            x.allocs = JSON.parse(JSON.stringify(s.allocs || []));
            /* a plan of a plain todo carries no occurrence key at all (same shape the
               model uses), so restoring one never leaves a null marker behind */
            (x.allocs || []).forEach((a) => { if (a.occDate == null) delete a.occDate; });
          };
          const snap = stateOf(t);
          let written = null;

          const apply = (dropIds) => {
            const wasPlain = !wasSeries;
            t.repeat = rep;
            if (dropIds && dropIds.length) t.allocs = (t.allocs || []).filter((a) => !dropIds.includes(a.id));
            if (rep) {
              t.occStart = t.occStart || (t.due && t.due.date) || U.TODAY;
              if (wasPlain) {
                /* U127: a completed plain todo becomes a series — its completion is
                   moved to the occurrence it actually hit, so the series stays visible
                   on both desktop and mobile instead of disappearing as "done". */
                if (t.done) {
                  const at = t.doneAt || (t.due && t.due.date) || U.TODAY;
                  const occ = DS.nearestOcc(t, at);
                  t.occDone = {};
                  if (occ) t.occDone[occ] = true;
                  t.done = false; delete t.doneAt;
                } else t.occDone = t.occDone || {};
                /* U130/U147: every existing plan is linked to a REAL instance — never
                   to an anchor weekday the rule does not include. A rule that truly
                   has no instance was resolved with the user before this runs. */
                (t.allocs || []).forEach((a) => {
                  const occ = DS.nearestOccFor(rep, t.occStart || (t.due && t.due.date) || U.TODAY, a.date);
                  if (occ) a.occDate = occ; else delete a.occDate;
                });
              } else {
                /* U84/R8-A: valid links stay; a plan whose occurrence vanished is
                   re-bound to its own date when that date is a real instance, and
                   the ones that fit nowhere have already been resolved by the user
                   before this runs. Nothing silently loses its instance. */
                (t.allocs || []).forEach((a) => {
                  if (!a.occDate) return;
                  if (DS.repMatch(rep, t.occStart, a.occDate)) return;
                  if (DS.repMatch(rep, t.occStart, a.date)) a.occDate = a.date;
                  else delete a.occDate;
                });
                t.occDone = t.occDone || t.archivedOccDone || {};
                delete t.archivedOccDone;
              }
            } else if (wasSeries) {
              /* R11: turning a series off must not silently discard history. */
              if (t.occDone && Object.keys(t.occDone).length) t.archivedOccDone = t.occDone;
              delete t.occDone; delete t.occStart;
            }
            /* R8-E: one commit; a refused write restores every field this touched */
            if (!DS.persist()) { restoreState(t, snap); DS.render(); return false; }
            written = stateOf(t);
            DS.render();
            return true;
          };
          const undo = () => {
            if (!written) return;
            /* U153: resolve the live object; a dataset rollback may have replaced it */
            const cur = DS.todo(t.id);
            if (!cur) { DS.toast('撤销没有执行：对象已不在当前数据中'); return; }
            if (JSON.stringify(stateOf(cur)) !== JSON.stringify(written)) { DS.toast('重复规则之后又被修改；撤销会覆盖它，因此不再可用', null, null, { ttl: 6500 }); return; }
            const before = stateOf(cur);
            restoreState(cur, snap);
            if (!DS.persist()) {
              restoreState(cur, before);
              DS.render();
              DS.toast('本地存储写入失败：撤销没有生效，重复规则保持现状', null, null, { ttl: 7000 });
              return;
            }
            DS.render();
          };

          const commit = (dropIds) => {
            if (!apply(dropIds)) {
              DS.toast('本地存储写入失败：重复规则没有修改', null, null, { ttl: 7000 });
              return;
            }
            if (wasSeries && !rep) DS.toast('已关闭重复', '撤销', undo);
            else if (!wasSeries && rep) DS.toast('已开启重复', '撤销', undo);
            else if (wasSeries && rep) DS.toast('重复规则已更新', '撤销', undo);
          };

          if (!wasSeries && rep) {
            /* U147: turning a plain todo into a series uses the same association
               rule. If the new rule has no real instance for an existing plan, the
               plan is named and resolved — never left as an active plan with no
               occurrence behind it. */
            const start = t.occStart || (t.due && t.due.date) || U.TODAY;
            const affected = (t.allocs || []).filter((a) => !DS.nearestOccFor(rep, start, a.date));
            if (affected.length) {
              const names = affected.map((a) => U.mdShort(a.date) + ' ' + a.start).join('、');
              DS.confirmAction(
                '开启重复？',
                '新的规则下，有 ' + affected.length + ' 段计划不属于任何真实实例（' + names + '）。' +
                  '继续会取消这些计划，其余计划会归到最近的这次；也可以先不开启重复，手动调整它们。',
                '取消这些计划并开启重复',
                () => commit(affected.map((a) => a.id)),
                { danger: true, altLabel: '先不开启', altFn: () => {} },
              );
              return;
            }
          }
          if (wasSeries && rep) {
            /* R8-A: identify plans that would have no real instance under the new rule */
            const start = t.occStart || (t.due && t.due.date) || U.TODAY;
            const affected = (t.allocs || []).filter((a) => a.occDate && !DS.repMatch(rep, start, a.occDate) && !DS.repMatch(rep, start, a.date));
            if (affected.length) {
              const names = affected.map((a) => U.mdShort(a.date) + ' ' + a.start).join('、');
              DS.confirmAction(
                '修改重复规则？',
                '新的规则下，有 ' + affected.length + ' 段计划不再属于任何实例（' + names + '）。' +
                  '继续会取消这些计划，并把仍落在真实实例上的计划保留下来；也可以先不改规则，手动调整它们。',
                '取消这些计划并修改规则',
                () => commit(affected.map((a) => a.id)),
                { danger: true, altLabel: '先不改规则', altFn: () => {} },
              );
              return;
            }
          }
          if (wasSeries && !rep && t.occDone && Object.keys(t.occDone).length) {
            DS.confirmAction('关闭重复？', '这个系列有 ' + Object.keys(t.occDone).length + ' 条实例完成记录。关闭重复后它们会从列表里收起；撤销或在系列设置里恢复重复时会重新出现。', '关闭重复', () => commit(null), { danger: true });
          } else {
            commit(null);
          }
        }, { baseDate: (t.due && t.due.date) || U.TODAY });
      } else if (f === 'remind') {
        /* absolute reminders are legal without a due; a relative anchor exists only
           when the due carries a real clock (F补) */
        const anchor = t.due && t.due.date && t.due.hasTime ? U.stamp(t.due.date, t.due.time) : null;
        const openRemind = () => DS.reminderEditor(anchor, t.reminders, (list) => {
          const prev = (t.reminders || []).slice();
          t.reminders = list;
          if (!DS.persist()) { t.reminders = prev; DS.render(); DS.toast('本地存储写入失败：提醒没有更新', null, null, { ttl: 7000 }); return; }
          DS.render();
        });
        if (seriesScope) DS.confirmAction('提醒属于整个系列？', 'R9.1 原型里提醒挂在系列上，不区分单次。修改会应用到每一次「' + t.title + '」。', '应用到系列', openRemind, { danger: false });
        else openRemind();
      } else if (f === 'cal') {
        if (occDate) { DS.toast('日历属于整个系列；请在系列设置里修改'); return; }
        DS.calendarPicker(t.cal, (id) => { t.cal = id; DS.persist(); DS.render(); }, b);
      } else if (f === 'tags') {
        if (occDate) { DS.toast('标签属于整个系列；请在系列设置里修改'); return; }
        DS.tagEditor(t.tags, (ids) => { t.tags = ids; DS.persist(); DS.render(); });
      } else if (f === 'attach') {
        /* U121: viewing is always available; editing attachments is a series write
           and must be confirmed as such from an occurrence. */
        const openAttach = () => DS.attachEditor(true, t, (list) => {
          const prev = (t.attach || []).slice();
          t.attach = list;
          if (!DS.persist()) { t.attach = prev; DS.render(); DS.toast('本地存储写入失败：附件没有更新', null, null, { ttl: 7000 }); return; }
          DS.render();
        });
        if (seriesScope) DS.confirmAction('附件属于整个系列？', '附件挂在系列上，不区分单次。修改会应用到每一次「' + t.title + '」。', '应用到系列', openAttach, { danger: false });
        else openAttach();
      }
    });
    /* S23/S24: Undo reverses exactly this removal. Writing the old whole array back
       would also undo a later removal (or resurrect one added since). */
    root.querySelectorAll('[data-rmtag]').forEach((b) => b.onclick = () => {
      if (seriesScope) { DS.toast('标签属于整个系列；请切到系列设置修改'); return; }
      const id = b.dataset.rmtag;
      /* U190: the shared writer reports the real result; the Undo resolves the
         CURRENT object and only re-adds THIS association. */
      const rec = DS.removeTagOnce(t, id);
      DS.render();
      if (!rec) { DS.toast('本地存储写入失败：标签没有移除，关联保持原样', null, null, { ttl: 7000 }); return; }
      DS.toast('已移除标签「' + DS.tagName(id) + '」', '撤销', () => {
        if (!DS.tag(id)) { DS.toast('这个标签已被删除，无法恢复关联'); return; }
        const cur = DS.todo(t.id);
        if (!cur) { DS.toast('撤销没有执行：待办已不在当前数据中'); return; }
        if (!DS.restoreTagOnce(cur, id)) { DS.toast('本地存储写入失败：标签关联没有恢复', null, null, { ttl: 7000 }); return; }
        DS.render();
      });
    });
    root.querySelectorAll('[data-openfile]').forEach((b) => b.onclick = () => DS.openAttachment(b.dataset.openfile, t.attach || []));
    root.querySelectorAll('[data-rmfile]').forEach((b) => b.onclick = () => {
      if (seriesScope) { DS.toast('附件属于整个系列；请切到系列设置修改'); return; }
      const id = b.dataset.rmfile; const f = (t.attach || []).find((x) => x.id === id);
      const rec = DS.removeAttachOnce(t, id); DS.render();
      if (!rec) { DS.toast('本地存储写入失败：附件没有移除', null, null, { ttl: 7000 }); return; }
      DS.toast('已移除附件「' + f.name + '」', '撤销', () => {
        const cur = DS.todo(t.id);
        if (!cur) { DS.toast('撤销没有执行：待办已不在当前数据中'); return; }
        if (!DS.restoreAttachOnce(cur, rec)) { DS.toast('本地存储写入失败：附件没有恢复', null, null, { ttl: 7000 }); return; }
        DS.render();
      });
    });
    root.querySelectorAll('[data-alloc]').forEach((b) => b.onclick = () => {
      const a = (t.allocs || []).find((x) => x.id === b.dataset.alloc); if (!a) return;
      DS.schedulePicker({ date: a.date, endDate: a.endDate || a.date, start: a.start, end: a.end }, (v) => {
        /* U196: the snapshot names endDate explicitly (null = same day), so an Undo
           after a cross-day edit really clears the newer endDate. */
        const prev = { date: a.date, start: a.start, end: a.end, endDate: a.endDate || null };
        const ok = DS.updateAlloc(t, a.id, { date: v.date, start: v.start, end: v.end, endDate: v.endDate === v.date ? null : v.endDate });
        DS.render();
        if (!ok) { DS.toast('本地存储写入失败：计划没有更新', null, null, { ttl: 7000 }); return; }
        const written = { date: v.date, start: v.start, end: v.end, endDate: v.endDate === v.date ? null : (v.endDate || null) };
        DS.toast('计划已更新', '撤销', () => {
          /* U142: a later move/edit of the same plan makes this Undo unsafe */
          const curT = DS.todo(t.id);
          const curA = DS.allocById(curT, a.id);
          if (!curA) { DS.toast('撤销没有执行：这段计划已不在当前数据中'); return; }
          if (!DS.fieldsMatch(curA, written)) { DS.toast('撤销没有执行：这段计划之后又被修改；当前状态保持不变', null, null, { ttl: 6500 }); return; }
          if (!DS.updateAlloc(curT, a.id, prev)) { DS.toast('撤销未写入：计划保持更新后的时间', null, null, { ttl: 7000 }); return; }
          DS.render();
        });
      });
    });
    root.querySelectorAll('[data-allocrm]').forEach((b) => b.onclick = () => {
      const wasRepeat = !!t.repeat;
      const before = (t.allocs || []).slice(); const idx = before.findIndex((x) => x.id === b.dataset.allocrm);
      const removed = DS.removeAlloc(t, b.dataset.allocrm); DS.render();
      if (!removed) { DS.toast('本地存储写入失败：计划没有取消', null, null, { ttl: 7000 }); return; }
      DS.toast('已取消这段计划，截止未改', '撤销', () => {
        /* U143: never restore a FUTURE plan onto an object that is already done.
           Resolve the live object, check the occurrence and the completion rule.
           U178: a plain→series (or series→plain) change makes the old plan's
           occurrence meaningless; refuse instead of writing an ownerless plan. */
        const curT = DS.todo(t.id);
        if (!curT) { DS.toast('撤销没有执行：待办已不在当前数据中'); return; }
        const a = removed.alloc;
        const occ = a.occDate || null;
        if (!!curT.repeat !== wasRepeat) {
          DS.toast('这段计划的重复状态已经改变；旧的撤销会写入无归属计划，因此不再可用', null, null, { ttl: 6500 });
          return;
        }
        if (curT.repeat && (!occ || !DS.repMatch(curT.repeat, curT.occStart, occ))) { DS.toast('撤销没有执行：这次实例已不属于当前规则'); return; }
        const future = U.absMin(DS.allocStartStamp(a)) > U.absMin(DS.nowStamp());
        const doneNow = curT.repeat ? (occ ? DS.occDone(curT, occ) : false) : !!curT.done;
        if (doneNow && future) { DS.toast('这条待办（这次实例）已完成；撤销不会恢复未来的计划'); return; }
        if (!DS.restoreAlloc(curT, a, idx)) DS.toast('撤销未写入：这段计划保持取消', null, null, { ttl: 7000 });
        DS.render();
      });
    });
    /* subtasks */
    /* subtask rows use the same completion writer and Undo as every other row (R05) */
    /* S21: a repeating sub-task has no fixed instance in the parent's list, so it
       goes through the shared UI entry — which asks for the occurrence instead of
       hitting completeTodo's "unknown instance" rejection. */
    root.querySelectorAll('[data-subck]').forEach((b) => b.onclick = () => {
      const c = DS.todo(b.dataset.subck);
      if (c && c.repeat) {
        /* the parent row knows today's state; a known instance completes directly,
           an unknown one asks (S21) */
        if (DS.repMatch(c.repeat, c.occStart, U.TODAY)) { DS.completeTodo(c.id, U.TODAY); return; }
        DS.completeViaUI(c.id, null); return;
      }
      DS.completeViaUI(b.dataset.subck, null);
    });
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
    if (inp) inp.onkeydown = (e) => {
      /* U87: Enter that selects an IME candidate is not a submit */
      if (e.isComposing || e.keyCode === 229) return;
      if (e.key === 'Enter') { e.preventDefault(); newSub(); }
    };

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
    /* U131: every entry passes the real instance start; if it passed a display day
       (the tail of a cross-midnight occurrence), resolve it here. EXDATE and
       "delete this one" must name the occurrence start, never the display day. */
    const asked = opts.date || null;
    const askedInst = isSeries && asked ? DS.evInstance(e, asked) : null;
    const occDate = askedInst ? askedInst.occStart : (asked || (isSeries ? (e.occStart || e.start.slice(0, 10)) : e.start.slice(0, 10)));
    const scopeThis = !!(isSeries && asked); /* opened from a specific occurrence */
    const mobile = !!opts.mobile;
    const readOnlyThis = scopeThis; /* occurrence: title/time/loc read-only per spec */
    /* the occurrence shows its real instance start/end, never the series anchor (R09) */
    const inst = isSeries && scopeThis ? (askedInst || DS.evInstance(e, occDate)) : null;
    const viewStart = inst ? inst.startStamp : e.start;
    const viewEnd = inst ? inst.endStamp : e.end;
    const t0 = e.allDay ? null : viewStart.slice(11, 16), t1 = e.allDay ? null : viewEnd.slice(11, 16);
    const endDiff = (viewEnd.slice(0, 10) !== viewStart.slice(0, 10));
    const durTxtEv = e.allDay ? '全天' : U.durStampTxt(viewStart, viewEnd);

    const head = '<div class="dp-head"><span class="kind">日程</span>' + (isSeries ? scopeBadge('event', true, scopeThis ? occDate : null) : '') +
      '<span class="sp"></span>' + (mobile ? '' : '<button class="iconbtn" type="button" aria-label="更多动作" data-menu>' + I('dots', 15) + '</button>' +
      '<button class="iconbtn" type="button" aria-label="关闭详情" data-close>' + I('x', 15) + '</button>') + '</div>';

    const timeTxt = e.allDay
      ? U.md(viewStart.slice(0, 10)) + (endDiff ? ' – ' + U.md(viewEnd.slice(0, 10)) : '') + ' · 全天'
      : U.md(viewStart.slice(0, 10)) + ' ' + t0 + '–' + (endDiff ? U.mdShort(viewEnd.slice(0, 10)) + ' ' : '') + t1;

    const tagRow = '<div class="section-h" style="margin-top:12px"><b>标签</b><button type="button" data-f="tags"' + (readOnlyThis ? ' disabled' : '') + '>' + ((e.tags || []).length ? '编辑' : '+ 添加标签') + '</button></div>' +
      '<div class="tagrow" style="padding-top:2px">' + ((e.tags || []).length ? e.tags.map((n) =>
        '<span class="chip"><span class="sw" style="background:' + DS.tagCol(n) + '"></span>' + esc(DS.tagName(n)) +
        '<button class="x" type="button" data-rmtag="' + esc(n) + '" aria-label="移除标签 ' + esc(DS.tagName(n)) + '"' + (readOnlyThis ? ' disabled' : '') + '>' + I('x', 10) + '</button></span>').join('') : '') + '</div>';

    const body = '<div class="dp-body">' +
      '<div class="dp-title' + (mobile ? ' padl0' : '') + '"><textarea rows="1" data-title aria-label="日程标题"' + (readOnlyThis ? ' readonly' : '') + '>' + esc(e.title) + '</textarea>' +
        (readOnlyThis ? '<span class="lockhint">' + I('lock', 11) + '本次只读</span>' : '') + '</div>' +
      '<div class="dp-sub' + (mobile ? ' padl0' : '') + '"><span>' + esc(U.rel(occDate)) + ' · ' + esc(durTxtEv) + '</span></div>' +
      '<div class="section"><div class="section-h"><b>时间</b></div>' +
        (isSeries ? '<div class="scopeline"><span class="badge series">' + I('repeat', 10) + esc(DS.repLabel(e.repeat)) + '</span>' + (scopeThis ? '<span>本次日期 ' + esc(U.md(occDate)) + '</span>' : '') + '</div>' : '') +
        '<button class="field" type="button" data-f="time"' + (readOnlyThis ? ' disabled' : '') + '><span class="fk">' + I('calendar', 12) + '开始</span><span class="fv">' + (e.allDay ? U.md(viewStart.slice(0, 10)) : U.md(viewStart.slice(0, 10)) + ' ' + t0) + (!readOnlyThis ? I('chevR', 11) : '') + '</span></button>' +
        '<button class="field" type="button" data-f="time"' + (readOnlyThis ? ' disabled' : '') + '><span class="fk">' + I('calendar', 12) + '结束</span><span class="fv">' + (e.allDay ? U.md(viewEnd.slice(0, 10)) : U.md(viewEnd.slice(0, 10)) + ' ' + t1) + (!readOnlyThis ? I('chevR', 11) : '') + '</span></button>' +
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
        ((e.attach || []).length ? attachList(e.attach, { remove: !readOnlyThis }) : '<div class="ok-note">还没有附件。</div>') + '</div>' +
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
        /* U85: typing is a draft, not a model write. Clearing the field and leaving
           (blur/close/refresh) restores the last valid title instead of saving "". */
        const saved = e.title;
        title.oninput = () => { autoH(); };
        const commit = () => {
          const v = title.value.trim();
          if (!v) {
            title.value = e.title || saved || '未命名日程';
            autoH();
            DS.toast('标题不能为空；已保留原来的标题');
            return;
          }
          if (e.title !== v) {
            e.title = v;
            if (!DS.persist()) DS.toast('标题已保留在页面，但本地存储写入失败；请检查浏览器存储权限');
          }
        };
        title.onchange = commit;
        /* closing the detail with an un-blurred title must still keep the edit (F08) */
        title.onblur = commit;
      }
    }
    const notes = root.querySelector('[data-notes]');
    if (notes && !readOnly) notes.onchange = () => { e.notes = notes.value; DS.persist(); };
    if (notes && readOnly) {
      /* R08: an occurrence can never write series attributes through this pane */
      notes.readOnly = true;
      notes.onclick = () => { DS.toast('备注属于整个系列；本次只读，请切到系列设置修改'); };
    }
    if (notes && readOnly) {
      notes.readOnly = true;
      notes.onclick = () => { DS.toast('备注属于整个系列；本次只读，请切到系列设置修改'); };
    }
    /* a structural field: staged through the same Event Time picker, so Apply writes
       and Cancel changes nothing (F) */
    /* U182/U183/U184: one time-update path for BOTH the all-day switch and the
       normal time editor. It validates the complete candidate series (anchor,
       rule, UNTIL) before writing, keeps one snapshot for Undo, checks the real
       persist result, and never lets the old Undo overwrite a later edit. */
    const eventTimeCandidate = (v) => {
      const oldD = e.start.slice(0, 10), newD = v.start.slice(0, 10);
      let occStart = e.occStart || null;
      let byWeekday = null;
      if (e.repeat) {
        occStart = (e.occStart === oldD || !e.occStart) ? newD : (e.occStart || newD);
        byWeekday = (e.repeat.byWeekday || []).slice();
        if (e.repeat.freq === 'weekly' && !byWeekday.length) byWeekday = [U.weekDayIdx(newD)];
        let hasOcc = false;
        DS.walkOccurrences(Object.assign({}, e.repeat, { byWeekday }), occStart, e.repeat.until || null, () => { hasOcc = true; return false; });
        if (!hasOcc) {
          return { ok: false, why: '按当前重复规则，这个开始日期之后没有任何真实实例；请调整开始日期、结束日期或重复规则。' };
        }
      }
      return { ok: true, start: v.start, end: v.end, allDay: !!v.allDay, occStart, byWeekday };
    };
    const applyEventTime = (v) => {
      const cand = eventTimeCandidate(v);
      if (!cand.ok) { DS.toast(cand.why, null, null, { ttl: 7500 }); return false; }
      const prev = { start: e.start, end: e.end, allDay: e.allDay, occStart: e.occStart };
      e.start = cand.start; e.end = cand.end; e.allDay = cand.allDay;
      if (e.repeat) {
        e.occStart = cand.occStart;
        if (cand.byWeekday) e.repeat.byWeekday = cand.byWeekday;
      }
      if (DS.DetailOnScopeChange) DS.DetailOnScopeChange(e);
      if (!DS.persist()) {
        e.start = prev.start; e.end = prev.end; e.allDay = prev.allDay; e.occStart = prev.occStart;
        DS.render();
        DS.toast('本地存储写入失败：日程时间没有更新，已恢复原时间。请检查浏览器存储权限后重试。', null, null, { ttl: 7000 });
        return false;
      }
      DS.render();
      const written = { start: cand.start, end: cand.end, allDay: cand.allDay };
      if (e.repeat) { written.occStart = cand.occStart || null; if (cand.byWeekday) written.byWeekday = cand.byWeekday; }
      DS.toast('日程时间已更新', '撤销', () => {
        const cur = DS.ev(e.id);
        if (!cur) { DS.toast('撤销没有执行：日程已不在当前数据中'); return; }
        /* Later edits to the SAME fields are newer work; unrelated fields do not
           block the Undo. */
        const sameTime = cur.start === written.start && cur.end === written.end && !!cur.allDay === !!written.allDay;
        const sameAnchor = !('occStart' in written) || (cur.occStart || null) === written.occStart;
        const sameWeek = !written.byWeekday || JSON.stringify((cur.repeat || {}).byWeekday || []) === JSON.stringify(written.byWeekday);
        if (!sameTime || !sameAnchor || !sameWeek) { DS.toast('撤销没有执行：日程时间之后又被修改；当前状态保持不变', null, null, { ttl: 6500 }); return; }
        const before = { start: cur.start, end: cur.end, allDay: cur.allDay, occStart: cur.occStart, byWeekday: (cur.repeat || {}).byWeekday || null };
        cur.start = prev.start; cur.end = prev.end; cur.allDay = prev.allDay;
        if (cur.repeat) {
          if (prev.occStart === undefined) delete cur.occStart; else cur.occStart = prev.occStart;
          if (before.byWeekday) cur.repeat.byWeekday = before.byWeekday;
        }
        if (!DS.persist()) {
          cur.start = before.start; cur.end = before.end; cur.allDay = before.allDay;
          if (before.occStart === undefined) delete cur.occStart; else cur.occStart = before.occStart;
          if (before.byWeekday && cur.repeat) cur.repeat.byWeekday = before.byWeekday;
          DS.render();
          DS.toast('本地存储写入失败：撤销没有生效，日程保持更新后的时间', null, null, { ttl: 7000 });
          return;
        }
        DS.render();
      });
      return true;
    };
    const ad = root.querySelector('[data-allday]');
    if (ad) ad.onclick = () => {
      if (readOnly) return;
      const sd = e.start.slice(0, 10), ed = e.end.slice(0, 10);
      const next = !e.allDay;
      DS.eventTimePicker({ allDay: next, start: sd + (next ? 'T00:00' : 'T09:00'), end: (ed < sd ? sd : ed) + (next ? 'T23:59' : 'T10:00') }, (v) => {
        applyEventTime(v);
      }, { validate: (v) => { const c = eventTimeCandidate(v); return c.ok ? '' : c.why; } });
    };
    root.querySelectorAll('[data-f]').forEach((b) => b.onclick = () => {
      if (b.disabled) return;
      const f = b.dataset.f;
      if (f === 'time') {
        DS.eventTimePicker({ allDay: e.allDay, start: e.start, end: e.end }, (v) => {
          const applyEv = () => { applyEventTime(v); };
          if (scopeThis) {
            DS.confirmAction('修改整个系列？', '这是重复日程。改时间会应用到整个系列，并非只改 ' + U.md(occDate) + ' 这一次。', '修改整个系列', applyEv, { danger: false });
          } else applyEv();
        }, { validate: (v) => { const c = eventTimeCandidate(v); return c.ok ? '' : c.why; } });
      } else if (f === 'repeat') {
        DS.repeatPicker(e.repeat, (rep) => {
          e.repeat = rep;
          if (rep) {
            e.occStart = e.occStart || e.start.slice(0, 10);
          } else {
            /* U86: turning repeat off must not leave a stale anchor or EXDATEs that
               would silently apply to a future, different rule. A new series starts
               fresh from the event's current start when repeat is enabled again. */
            delete e.occStart;
            e.exdates = [];
          }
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
      const id = b.dataset.rmtag;
      const rec = DS.removeTagOnce(e, id); DS.render();
      if (!rec) { DS.toast('本地存储写入失败：标签没有移除，关联保持原样', null, null, { ttl: 7000 }); return; }
      DS.toast('已移除标签「' + DS.tagName(id) + '」', '撤销', () => {
        if (!DS.tag(id)) { DS.toast('这个标签已被删除，无法恢复关联'); return; }
        const cur = DS.ev(e.id);
        if (!cur) { DS.toast('撤销没有执行：日程已不在当前数据中'); return; }
        if (!DS.restoreTagOnce(cur, id)) { DS.toast('本地存储写入失败：标签关联没有恢复', null, null, { ttl: 7000 }); return; }
        DS.render();
      });
    });
    root.querySelectorAll('[data-openfile]').forEach((b) => b.onclick = () => DS.openAttachment(b.dataset.openfile, e.attach || []));
    root.querySelectorAll('[data-rmfile]').forEach((b) => b.onclick = () => {
      if (readOnly) { DS.toast('附件属于整个系列；本次只读，请切到系列设置修改'); return; }
      const id = b.dataset.rmfile; const f = (e.attach || []).find((x) => x.id === id);
      const rec = DS.removeAttachOnce(e, id); DS.render();
      if (!rec) { DS.toast('本地存储写入失败：附件没有移除', null, null, { ttl: 7000 }); return; }
      DS.toast('已移除附件「' + f.name + '」', '撤销', () => {
        const cur = DS.ev(e.id);
        if (!cur) { DS.toast('撤销没有执行：日程已不在当前数据中'); return; }
        if (!DS.restoreAttachOnce(cur, rec)) { DS.toast('本地存储写入失败：附件没有恢复', null, null, { ttl: 7000 }); return; }
        DS.render();
      });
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
      /* S20: memory of the viewed instance is per object, never one global slot
         that another event could overwrite. */
      S.lastOcc = S.lastOcc || {};
      const keep = scopeThis ? occDate : (S.lastOcc[e.id] || occDate);
      if (scopeThis) S.lastOcc[e.id] = occDate;
      if (DS.isMobile()) {
        const top = S.mobStack[S.mobStack.length - 1];
        if (top && top.kind === 'event-detail') top.date = scopeThis ? null : keep;
      } else if (S.detail) S.detail.date = scopeThis ? null : keep;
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
  /* allocId: the exact plan segment the user clicked — the detail highlights it (B14) */
  DS.openTodoDetail = (id, date, allocId) => {
    if (!DS.todo(id)) { DS.toast('这条待办已不存在'); return; }
    DS.openDetail('todo', id, date || null, allocId || null);
  };
  DS.openEventDetail = (id, date) => {
    if (!DS.ev(id)) { DS.toast('这个日程已不存在'); return; }
    DS.openDetail('event', id, date || null);
  };

  /* completion and arranging live in core.js: every entry calls the same writer */

  /* ---------------- trash ----------------
     A parent todo and its subtree leave and return together; no orphan child is
     ever left behind (R03). Undo restores by identity. */
  DS.trashTodo = (id) => {
    const t = DS.todo(id); if (!t) return;
    const tree = DS.subtree(t);
    const snap = DS.snapshot();
    const item = DS.trashTodoTree(id);
    if (!item) return;
    if (S.detail && S.detail.kind === 'todo' && tree.some((x) => x.id === S.detail.id)) S.detail = null;
    S.mobStack = S.mobStack.filter((p) => !(p.kind === 'todo-detail' && tree.some((x) => x.id === p.id)));
    /* R8-G: a refused write restores the todo and leaves the trash untouched */
    if (!DS.persist()) {
      DS.restoreSnapshot(snap); DS.render();
      DS.toast('本地存储写入失败：没有移到回收站，待办保持原样', null, null, { ttl: 7000 });
      return;
    }
    DS.render();
    DS.toast('已移到回收站「' + t.title + '」' + (tree.length > 1 ? '（含 ' + (tree.length - 1) + ' 个子任务）' : ''), '撤销', () => {
      /* U133/U148: resolve the CURRENT trash entry — tags or other references may
         have been changed since it was created; an old closure must not resurrect
         a removed tag id. */
      const itemNow = DS.D.trash.find((x) => x.id === item.id);
      if (!itemNow || !itemNow.todo) { DS.toast('这个条目已在回收站被永久删除，无法撤销'); return; }
      /* U108: if the parent was deleted afterwards, restoring this child alone would
         create an orphan. Refuse and tell the user the safe order. */
      if (itemNow.todo.parentId && !DS.todo(itemNow.todo.parentId)) {
        DS.toast('父任务也已被删除；先恢复父任务，再恢复这个子任务');
        return;
      }
      /* U109: a calendar deleted in the meantime must not be resurrected as a dead
         reference — fall back to a real calendar and say so. */
      let calId = itemNow.todo.cal;
      if (!DS.cal(calId)) {
        calId = DS.D.defaultCal;
        DS.toast('原日历已删除；已恢复到默认日历「' + DS.calName(calId) + '」');
      }
      const undoSnap = DS.snapshot();
      const n = DS.restoreTodoTree(itemNow, calId);
      DS.D.trash = DS.D.trash.filter((x) => x.id !== item.id);
      if (!DS.persist()) {
        DS.restoreSnapshot(undoSnap); DS.render();
        DS.toast('本地存储写入失败：撤销没有生效，待办保持删除状态', null, null, { ttl: 7000 });
        return;
      }
      DS.render();
      if (n > 1) DS.toast('已恢复「' + t.title + '」及其子任务');
    });
  };
  DS.trashEvent = (id) => {
    const e = DS.ev(id); if (!e) return;
    const snap = DS.snapshot();
    const item = { id: DS.uid('tr'), kind: 'event', at: U.TODAY, event: JSON.parse(JSON.stringify(e)) };
    DS.D.events = DS.D.events.filter((x) => x.id !== id);
    DS.D.trash.unshift(item);
    if (S.detail && S.detail.kind === 'event' && S.detail.id === id) S.detail = null;
    S.mobStack = S.mobStack.filter((p) => !(p.kind === 'event-detail' && p.id === id));
    if (!DS.persist()) {
      DS.restoreSnapshot(snap); DS.render();
      DS.toast('本地存储写入失败：没有移到回收站，日程保持原样', null, null, { ttl: 7000 });
      return;
    }
    DS.render();
    DS.toast('已移到回收站「' + e.title + '」', '撤销', () => {
      /* U148: restore the CURRENT trash entry, not the pre-delete closure. A tag
         deleted after the event was trashed is already stripped from that entry;
         using the old object would bring a dead tag id back. */
      const itemNow = DS.D.trash.find((x) => x.id === item.id);
      if (!itemNow || !itemNow.event) { DS.toast('这个条目已在回收站被永久删除，无法撤销'); return; }
      if (DS.ev(itemNow.event.id)) { DS.toast('这个日程已经存在，不需要再次恢复'); return; }
      const ev = JSON.parse(JSON.stringify(itemNow.event));
      ev.tags = (ev.tags || []).filter((gid) => !!DS.tag(gid));
      const undoSnap = DS.snapshot();
      if (!DS.cal(ev.cal)) {
        ev.cal = DS.D.defaultCal;
        DS.toast('原日历已删除；已恢复到默认日历「' + DS.calName(ev.cal) + '」');
      }
      DS.D.trash = DS.D.trash.filter((x) => x.id !== item.id);
      DS.D.events.unshift(ev);
      if (!DS.persist()) {
        DS.restoreSnapshot(undoSnap); DS.render();
        DS.toast('本地存储写入失败：撤销没有生效，日程保持删除状态', null, null, { ttl: 7000 });
        return;
      }
      DS.render();
    });
  };

  /* ---------------- recurring event: delete this occurrence via EXDATE ---------------- */
  DS.deleteEventOccurrence = function (e, date) {
    if (!e || !e.repeat) { DS.toast('这个日程不是重复日程'); return; }
    /* U131: the caller may hold a display day (the second half of a cross-midnight
       occurrence); the EXDATE must always be the occurrence's own start date. */
    const asked = date || e.occStart || e.start.slice(0, 10);
    const inst = DS.evInstance(e, asked);
    const d = inst ? inst.occStart : asked;
    if (!DS.repMatch(e.repeat, e.occStart || e.start.slice(0, 10), d)) { DS.toast('这一天不是这个系列的实例'); return; }
    const before = (e.exdates || []).slice();
    const added = !before.includes(d);
    if (added) e.exdates = before.concat([d]);
    if (!DS.persist()) {
      e.exdates = before; DS.render();
      DS.toast('本地存储写入失败：没有删除这一次。请检查浏览器存储权限后重试。', null, null, { ttl: 7000 });
      return;
    }
    DS.render();
    if (S.detail && S.detail.kind === 'event' && S.detail.date === d) S.detail = null;
    /* S22: Undo reverses only the exclusion THIS action added. Two consecutive
       deletions each keep their own exclusion; undoing the first must not resurrect
       the second. If the date was already excluded nothing was added, so the Undo
       simply leaves the set as it is. */
    DS.toast('已删除本次 ' + U.mdShort(d) + '；其他日期保留', '撤销', () => {
      if (!added) return;
      /* R11-D: undo against the CURRENT event identity, and check the write result.
         A refused write keeps the EXDATE (and both removed segments) as they are. */
      const cur = DS.ev(e.id);
      if (!cur) { DS.toast('撤销没有执行：这个日程已不在当前数据中'); return; }
      if (!(cur.exdates || []).includes(d)) { DS.toast('撤销没有执行：这次排除已经不在当前日程里'); return; }
      const keep = cur.exdates.slice();
      cur.exdates = cur.exdates.filter((x) => x !== d);
      if (!DS.persist()) {
        cur.exdates = keep; DS.render();
        DS.toast('本地存储写入失败：撤销没有生效，本次仍保持删除状态', null, null, { ttl: 7000 });
        return;
      }
      DS.render();
    });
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

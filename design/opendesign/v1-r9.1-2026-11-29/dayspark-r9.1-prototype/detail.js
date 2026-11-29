/* DaySpark R9.1 · object views — Todo Detail and Event Detail are editors,
   not read-only panels with an Edit button. Every field edits in place. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ---------------- shared bits ---------------- */
  function dueLine(t) {
    const d = t.due;
    if (!d || d.kind === 'none') return '<span class="mut">没有截止</span>';
    const over = d.date < U.TODAY && !DS.isDone(t);
    const txt = d.kind === 'datetime' ? U.md(d.date) + ' ' + d.time : U.md(d.date) + (d.date === U.TODAY ? '（今天）' : '') + ' · 仅日期';
    return '<span style="color:' + (over ? 'var(--err)' : 'var(--warn)') + ';font-weight:600">' + esc(txt) + '</span>' + (over ? '<span style="color:var(--err);font-size:10.5px">已逾期</span>' : '');
  }
  function allocLine(t) {
    const a = DS.activeAllocs(t)[0];
    if (!a) return '<span class="mut">未安排</span>';
    return esc(U.md(a.date) + ' ' + a.start + '–' + a.end) + '<span class="mut"> · ' + U.durTxt(a.start, a.end) + '</span>';
  }
  function repeatTxt(r) { return !r || r === 'none' ? '不重复' : r === 'daily' ? '每天' : r === 'weekly' ? '每周' : '每月'; }
  function scopeBadge(kind, isSeries, date) {
    if (!isSeries) return '';
    return '<span class="badge series" title="重复系列">' + I('repeat', 10) + (date ? '本次 · ' + U.mdShort(date) : '系列') + '</span>';
  }
  DS.scopeBadge = scopeBadge;

  /* ---------------- Todo Detail ---------------- */
  DS.todoDetail = function (id, opts) {
    opts = opts || {};
    const t = DS.todo(id);
    if (!t) return '<div class="empty"><b>这条待办已不存在</b><p>它可能已被恢复或删除。返回列表继续。</p></div>';
    const occDate = opts.date || null; // occurrence identity when opened from a repeated item
    const isSeries = !!(t.repeat && t.repeat !== 'none');
    const done = DS.isDone(t, occDate);
    const mobile = !!opts.mobile;

    const head = '<div class="dp-head"><span class="kind">待办</span>' + (isSeries ? scopeBadge('todo', true, occDate) : '') +
      '<span class="sp"></span>' + (mobile ? '' : '<button class="iconbtn" type="button" aria-label="更多动作" data-menu>' + I('dots', 15) + '</button>') +
      (mobile ? '' : '<button class="iconbtn" type="button" aria-label="关闭详情" data-close>' + I('x', 15) + '</button>') + '</div>';

    const prio = '<div class="prio" role="group" aria-label="优先级">' + ['无', '低', '中', '高'].map((l, i) =>
      '<button type="button" data-p="' + i + '" data-prio="' + i + '"' + (t.priority === i ? ' class="on"' : '') + ' aria-pressed="' + (t.priority === i) + '">' + l + '</button>').join('') + '</div>';

    const tagRow = '<div class="section"><div class="section-h"><b>标签</b><button type="button" data-f="tags">' + (t.tags && t.tags.length ? '编辑' : '+ 添加标签') + '</button></div>' +
      '<div class="tagrow">' + (t.tags && t.tags.length ? t.tags.map((n) => {
        const c = DS.tagCol(n);
        return '<span class="chip" style="height:24px"><span style="width:7px;height:7px;border-radius:50%;background:' + c + ';display:inline-block"></span>' + esc(n) +
          '<button class="x" type="button" data-rmtag="' + esc(n) + '" aria-label="移除标签 ' + esc(n) + '">' + I('x', 10) + '</button></span>';
      }).join('') : '') + '</div></div>';

    const subs = '<div class="section"><div class="section-h"><b>子任务</b><span style="font-size:11px;color:var(--muted)">' + (t.subtasks || []).filter((s) => s.done).length + '/' + (t.subtasks || []).length + '</span></div>' +
      '<div class="sub-list">' + (t.subtasks || []).map((s) =>
        '<div class="sub-row' + (s.done ? ' done' : '') + '"><button class="chk' + (s.done ? ' on' : '') + '" type="button" data-sub="' + s.id + '" aria-label="' + (s.done ? '取消完成 ' : '完成 ') + esc(s.title) + '">' + (s.done ? I('check', 9) : '') + '</button>' +
        '<button class="t" type="button" data-subopen="' + s.id + '" title="打开子任务">' + esc(s.title) + '</button><span class="w3">继承「' + esc(DS.calName(t.cal)) + '」</span></div>').join('') +
      '</div><div class="sub-add"><input data-subnew placeholder="添加子任务，回车创建" aria-label="新子任务标题"><button class="btn" type="button" data-subadd>添加</button></div>' +
      '<div class="ok-note" style="margin-top:4px">子任务继承父待办的日历；截止、安排、优先级、提醒不会自动继承。</div></div>';

    const att = '<div class="section"><div class="section-h"><b>附件</b><button type="button" data-f="attach" style="display:inline-flex;align-items:center;gap:4px">' + I('plus', 11) + '添加</button></div>' +
      ((t.attach || []).length ? (t.attach).map((f) =>
        '<div class="att"><div class="fi">' + I('file', 13) + '</div><div class="t"><b>' + esc(f.name) + '</b><span>' + DS.size(f.size) + ' · ' + (f.remote ? '已同步' : '仅本机') + '</span></div>' +
        '<button class="btn" type="button" data-openfile="' + f.id + '">打开</button></div>').join('') :
        '<div class="ok-note" style="margin-top:2px">还没有附件。</div>') + '</div>';

    const body = '<div class="dp-body">' +
      '<div class="dp-title"><button class="chk' + (done ? ' on' : '') + '" type="button" data-done aria-label="' + (done ? '取消完成' : '完成待办') + '">' + (done ? I('check', 11) : '') + '</button>' +
        '<textarea rows="1" data-title aria-label="待办标题">' + esc(t.title) + '</textarea></div>' +
      '<div class="dp-sub">' + (isSeries ? '<span>' + (occDate ? '本次 ' + U.rel(occDate) : '整个系列') + '</span><span>·</span>' : '') +
        (done ? '<span class="ok" style="color:var(--ok)">已完成</span>' : DS.isOverdue(t) ? '<span class="miss">已逾期</span>' : '<span>进行中</span>') +
        '<span>·</span><span>更新于今天</span></div>' +
      '<div class="section"><div class="section-h"><b>时间</b></div>' +
        '<button class="field" type="button" data-f="due"><span class="fk">' + I('clock', 12) + '截止</span><span class="fv">' + dueLine(t) + I('chevR', 11) + '</span></button>' +
        '<button class="field" type="button" data-f="alloc"><span class="fk">' + I('squareCheck', 12) + '计划执行</span><span class="fv">' + allocLine(t) + I('chevR', 11) + '</span></button>' +
        '<button class="field" type="button" data-f="repeat"><span class="fk">' + I('repeat', 12) + '重复</span><span class="fv">' + repeatTxt(t.repeat) + I('chevR', 11) + '</span></button>' +
        '<button class="field" type="button" data-f="remind"><span class="fk">' + I('bell', 12) + '提醒</span><span class="fv">' + ((t.reminders || []).length ? (t.reminders.length + ' 条 · ' + offsetText(t.reminders[0].offset)) : '<span class="mut">未设置</span>') + I('chevR', 11) + '</span></button>' +
      '</div>' +
      '<div class="section"><div class="section-h"><b>整理</b></div>' +
        '<button class="field" type="button" data-f="cal"><span class="fk">' + I('folder', 12) + '日历</span><span class="fv"><span style="width:8px;height:8px;border-radius:50%;background:' + DS.cat(t.cal).col + ';display:inline-block"></span>' + esc(DS.calName(t.cal)) + I('chevR', 11) + '</span></button>' +
        '<div class="field" style="border-bottom:1px solid var(--line2);display:block;padding:10px 2px"><span class="fk" style="display:block;margin-bottom:6px">优先级</span>' + prio + '</div>' +
      '</div>' + tagRow +
      '<div class="section"><div class="section-h"><b>内容</b></div>' +
        '<textarea class="notes" data-notes placeholder="写点什么…">' + esc(t.notes || '') + '</textarea>' +
      '</div>' + subs + att +
      '</div>';

    const foot = '<div class="dp-foot"><button class="btn primary" type="button" data-done2>' + (done ? '取消完成' : '完成') + '</button>' +
      '<button class="btn" type="button" data-f="alloc">' + I('squareCheck', 13) + '安排</button><div class="sp"></div>' +
      (isSeries && occDate ? '<span class="scope series">完成只作用于 ' + U.mdShort(occDate) + '</span>' : '') + '</div>';

    return {
      html: head + body + (isSeries && occDate ? '<div class="dp-note info">' + I('repeat', 11) + ' 这是重复待办的「本次」：完成、安排只影响这一次；标题、重复、日历等属于整个系列。</div>' : '') + foot,
      mount: (root, ctx) => mountTodo(root, t, occDate, ctx),
    };
  };

  function offsetText(n) { return n === 0 ? '准时' : n % 1440 === 0 ? '提前 ' + n / 1440 + ' 天' : n >= 60 && n % 60 === 0 ? '提前 ' + n / 60 + ' 小时' : '提前 ' + n + ' 分钟'; }
  DS.offsetText = offsetText;

  function mountTodo(root, t, occDate, ctx) {
    const close = ctx.close;
    const title = root.querySelector('[data-title]');
    const autoH = () => { title.style.height = 'auto'; title.style.height = title.scrollHeight + 'px'; };
    if (title) {
      autoH();
      title.addEventListener('input', () => { t.title = title.value; autoH(); });
      title.addEventListener('change', () => { DS.persist(); });
    }
    const notes = root.querySelector('[data-notes]');
    if (notes) notes.addEventListener('change', () => { t.notes = notes.value; DS.persist(); });

    const toggleDone = () => {
      DS.completeTodo(t.id, false, occDate);
      DS.render();
    };
    root.querySelectorAll('[data-done],[data-done2]').forEach((b) => b.onclick = toggleDone);

    root.querySelectorAll('[data-prio]').forEach((b) => b.onclick = () => {
      t.priority = +b.dataset.prio; DS.persist();
      root.querySelectorAll('[data-prio]').forEach((x) => { x.classList.toggle('on', +x.dataset.prio === t.priority); x.setAttribute('aria-pressed', String(+x.dataset.prio === t.priority)); });
      DS.render();
    });
    root.querySelectorAll('[data-f]').forEach((b) => b.onclick = () => {
      const f = b.dataset.f;
      if (f === 'due') DS.duePicker(t.due, (v) => { t.due = v; DS.persist(); DS.render(); });
      else if (f === 'alloc') DS.arrangeTodo(t, occDate ? { date: occDate } : undefined);
      else if (f === 'repeat') DS.repeatPicker(t.repeat, (v) => {
        t.repeat = v;
        if (v !== 'none' && !t.occStart) { t.occStart = t.due && t.due.date ? t.due.date : U.TODAY; t.occDone = t.occDone || {}; }
        DS.persist(); DS.render();
      });
      else if (f === 'remind') DS.reminderEditor(t, (list) => { t.reminders = list; DS.persist(); DS.render(); });
      else if (f === 'cal') DS.calendarPicker(t.cal, (id) => { t.cal = id; DS.persist(); DS.render(); }, b);
      else if (f === 'tags') {
        DS.tagEditor(t, () => { DS.persist(); DS.render(); });
      } else if (f === 'attach') {
        attachFile(t);
      }
    });
    root.querySelectorAll('[data-rmtag]').forEach((b) => b.onclick = () => {
      const n = b.dataset.rmtag; t.tags = t.tags.filter((x) => x !== n); DS.persist(); DS.render();
      DS.toast('已移除标签「' + n + '」', '撤销', () => { t.tags.push(n); DS.persist(); });
    });
    root.querySelectorAll('[data-sub]').forEach((b) => b.onclick = () => {
      const s = t.subtasks.find((x) => x.id === b.dataset.sub); s.done = !s.done; DS.persist(); DS.render();
      if (s.done) DS.toast('子任务「' + s.title + '」已完成', '撤销', () => { s.done = false; DS.persist(); });
    });
    root.querySelectorAll('[data-subopen]').forEach((b) => b.onclick = () => {
      const s = t.subtasks.find((x) => x.id === b.dataset.subopen);
      DS.todoDetailOverlay({ id: t.id, isSub: s });
    });
    const subNew = root.querySelector('[data-subnew]');
    const addSub = () => {
      const v = (subNew.value || '').trim();
      if (!v) return;
      t.subtasks.push({ id: DS.uid('s'), title: v, done: false });
      subNew.value = '';
      DS.persist(); DS.render(); DS.toast('已添加子任务「' + v + '」', '撤销', () => { t.subtasks = t.subtasks.filter((x) => x.title !== v); DS.persist(); });
    };
    if (subNew) subNew.addEventListener('keydown', (e) => { if (e.key === 'Enter') { e.preventDefault(); addSub(); } });
    const subBtn = root.querySelector('[data-subadd]');
    if (subBtn) subBtn.onclick = addSub;

    const menu = root.querySelector('[data-menu]');
    if (menu) menu.onclick = (e) => DS.menu(menu, [
      { label: '复制标题', icon: 'file', fn: () => navigator.clipboard && navigator.clipboard.writeText(t.title) },
      { label: '移到回收站', icon: 'trash', danger: true, fn: () => DS.trashTodo(t.id) },
    ], '待办');
    const cls = root.querySelector('[data-close]');
    if (cls) cls.onclick = () => ctx.close();
  }
  DS.mountTodo = mountTodo;

  function attachFile(target) {
    DS.pickFile('.csv,.txt,.pdf,.png,.jpg,.md', (file) => {
      const f = { id: DS.uid('f'), name: file.name, size: file.size, remote: false };
      DS._files = DS._files || {}; DS._files[f.id] = file;
      target.attach = target.attach || []; target.attach.push(f); DS.persist(); DS.render();
      DS.toast('已添加附件「' + file.name + '」（仅本机，本次会话可打开）');
    });
  }

  /* ---------------- Event Detail ---------------- */
  DS.eventDetail = function (id, opts) {
    opts = opts || {};
    const e = DS.ev(id);
    if (!e) return '<div class="empty"><b>这个日程已不存在</b><p>返回日历继续浏览。</p></div>';
    const occDate = opts.date || e.start.slice(0, 10);
    const isSeries = !!(e.repeat && e.repeat !== 'none');
    const mobile = !!opts.mobile;
    const t0 = e.allDay ? null : e.start.slice(11, 16), t1 = e.allDay ? null : e.end.slice(11, 16);
    const head = '<div class="dp-head"><span class="kind">日程</span>' + (isSeries ? scopeBadge('event', true, occDate) : '') +
      '<span class="sp"></span>' + (mobile ? '' : '<button class="iconbtn" type="button" aria-label="更多动作" data-menu>' + I('dots', 15) + '</button>' +
      '<button class="iconbtn" type="button" aria-label="关闭详情" data-close>' + I('x', 15) + '</button>') + '</div>';

    const timeTxt = e.allDay ? U.md(e.start.slice(0, 10)) + (e.end.slice(0, 10) !== e.start.slice(0, 10) ? ' – ' + U.md(e.end.slice(0, 10)) : '') + ' · 全天' : U.md(e.start.slice(0, 10)) + ' ' + t0 + '–' + t1;

    const body = '<div class="dp-body">' +
      '<div class="dp-title" style="padding-left:0"><textarea rows="1" data-title aria-label="日程标题">' + esc(e.title) + '</textarea></div>' +
      '<div class="dp-sub" style="padding-left:0"><span>' + U.rel(occDate) + ' · ' + U.durTxt(t0 || '00:00', t1 || '23:59') + '</span></div>' +
      '<div class="section"><div class="section-h"><b>时间</b></div>' +
        '<button class="field" type="button" data-f="time"><span class="fk">' + I('calendar', 12) + '开始</span><span class="fv">' + (e.allDay ? U.md(e.start.slice(0, 10)) : U.md(e.start.slice(0, 10)) + ' ' + t0) + I('chevR', 11) + '</span></button>' +
        '<button class="field" type="button" data-f="time"><span class="fk">' + I('calendar', 12) + '结束</span><span class="fv">' + (e.allDay ? U.md(e.end.slice(0, 10)) : U.md(e.end.slice(0, 10)) + ' ' + t1) + I('chevR', 11) + '</span></button>' +
        '<div class="field"><span class="fk">' + I('sun', 12) + '全天</span><span class="fv"><button class="sw' + (e.allDay ? ' on' : '') + '" type="button" data-allday role="switch" aria-checked="' + e.allDay + '" aria-label="全天"></button></span></div>' +
        '<button class="field" type="button" data-f="repeat"><span class="fk">' + I('repeat', 12) + '重复</span><span class="fv">' + repeatTxt(e.repeat) + I('chevR', 11) + '</span></button>' +
        '<button class="field" type="button" data-f="remind"><span class="fk">' + I('bell', 12) + '提醒</span><span class="fv">' + ((e.reminders || []).length ? e.reminders.length + ' 条 · ' + offsetText(e.reminders[0].offset) : '<span class="mut">未设置</span>') + I('chevR', 11) + '</span></button>' +
      '</div>' +
      '<div class="section"><div class="section-h"><b>整理</b></div>' +
        '<button class="field" type="button" data-f="cal"><span class="fk">' + I('folder', 12) + '日历</span><span class="fv"><span style="width:8px;height:8px;border-radius:50%;background:' + DS.cat(e.cal).col + ';display:inline-block"></span>' + esc(DS.calName(e.cal)) + I('chevR', 11) + '</span></button>' +
        '<button class="field" type="button" data-f="loc"><span class="fk">' + I('pin', 12) + '地点</span><span class="fv">' + (e.loc ? esc(e.loc) : '<span class="mut">未设置</span>') + I('chevR', 11) + '</span></button>' +
        '<div class="section-h" style="margin-top:12px"><b>标签</b><button type="button" data-f="tags">' + ((e.tags || []).length ? '编辑' : '+ 添加标签') + '</button></div>' +
        '<div class="tagrow" style="padding-top:2px">' + ((e.tags || []).length ? e.tags.map((n) =>
          '<span class="chip" style="height:24px"><span style="width:7px;height:7px;border-radius:50%;background:' + DS.tagCol(n) + ';display:inline-block"></span>' + esc(n) +
          '<button class="x" type="button" data-rmtag="' + esc(n) + '" aria-label="移除标签 ' + esc(n) + '">' + I('x', 10) + '</button></span>').join('') : '') + '</div>' +
      '</div>' +
      '<div class="section"><div class="section-h"><b>内容</b></div>' +
        '<textarea class="notes" data-notes placeholder="写点什么…">' + esc(e.notes || '') + '</textarea>' +
      '</div>' +
      '<div class="section"><div class="section-h"><b>附件</b><button type="button" data-f="attach" style="display:inline-flex;align-items:center;gap:4px">' + I('plus', 11) + '添加</button></div>' +
        ((e.attach || []).length ? (e.attach).map((f) => '<div class="att"><div class="fi">' + I('file', 13) + '</div><div class="t"><b>' + esc(f.name) + '</b><span>' + DS.size(f.size) + ' · ' + (f.remote ? '已同步' : '仅本机') + '</span></div><button class="btn" type="button" data-openfile="' + f.id + '">打开</button></div>').join('') :
          '<div class="ok-note" style="margin-top:2px">还没有附件。</div>') + '</div>' +
      '</div>';

    const note = isSeries ? '<div class="dp-note">' + I('repeat', 11) + ' 重复日程在 R9.1 只支持「删除本次」。时间、标题、地点会影响整个系列，本次 occurrence 不能单独修改。' +
      ' <button style="text-decoration:underline;font-weight:600;color:var(--warn)" type="button" data-series>切换到系列设置</button></div>' : '';
    const foot = '<div class="dp-foot"><button class="btn" type="button" data-f="time">' + I('calendar', 13) + '改时间</button>' +
      (isSeries ? '<button class="btn" type="button" data-delocc>删除本次</button>' : '') +
      '<div class="sp"></div><span class="scope">' + timeTxt + '</span></div>';
    return { html: head + body + note + foot, mount: (root, ctx) => mountEvent(root, e, occDate, isSeries, ctx) };
  };

  function mountEvent(root, e, occDate, isSeries, ctx) {
    const close = ctx.close;
    const title = root.querySelector('[data-title]');
    if (title) {
      const autoH = () => { title.style.height = 'auto'; title.style.height = title.scrollHeight + 'px'; };
      autoH();
      title.addEventListener('input', () => { e.title = title.value; autoH(); });
      title.addEventListener('change', () => DS.persist());
    }
    const notes = root.querySelector('[data-notes]');
    if (notes) notes.addEventListener('change', () => { e.notes = notes.value; DS.persist(); });
    root.querySelector('[data-allday]').onclick = () => {
      e.allDay = !e.allDay;
      if (e.allDay) { e.start = e.start.slice(0, 10) + 'T00:00'; e.end = e.end.slice(0, 10) + 'T23:59'; }
      else { e.start = e.start.slice(0, 10) + 'T09:00'; e.end = e.end.slice(0, 10) + 'T10:00'; }
      DS.persist(); DS.render();
    };
    root.querySelectorAll('[data-f]').forEach((b) => b.onclick = () => {
      const f = b.dataset.f;
      if (f === 'time') {
        const pick = { start: e.start, end: e.end, allDay: e.allDay };
        DS.eventTimePicker(pick, (v) => {
          if (isSeries) {
            DS.confirmAction('修改整个系列？', '这是重复日程。改时间会应用到整个系列，并非只改今天这一次。', '修改整个系列', () => {
              e.start = v.start; e.end = v.end; e.allDay = v.allDay; DS.persist(); DS.render();
            }, { danger: false });
          } else { e.start = v.start; e.end = v.end; e.allDay = v.allDay; DS.persist(); DS.render(); }
        });
      }
      else if (f === 'repeat') DS.repeatPicker(e.repeat, (v) => {
        e.repeat = v; if (v !== 'none' && !e.occStart) e.occStart = e.start.slice(0, 10); DS.persist(); DS.render();
      });
      else if (f === 'remind') DS.reminderEditor(e, (l) => { e.reminders = l; DS.persist(); DS.render(); });
      else if (f === 'cal') DS.calendarPicker(e.cal, (id) => { e.cal = id; DS.persist(); DS.render(); }, b);
      else if (f === 'loc') {
        DS.textPrompt('地点', e.loc || '', (v) => { e.loc = v; DS.persist(); DS.render(); }, '例如 3F 会议室');
      }
      else if (f === 'tags') DS.tagEditor(e, () => { DS.persist(); DS.render(); });
      else if (f === 'attach') attachFile(e);
    });
    root.querySelectorAll('[data-rmtag]').forEach((b) => b.onclick = () => {
      const n = b.dataset.rmtag; e.tags = e.tags.filter((x) => x !== n); DS.persist(); DS.render();
      DS.toast('已移除标签「' + n + '」', '撤销', () => { e.tags.push(n); DS.persist(); });
    });
    root.querySelectorAll('[data-openfile]').forEach((b) => b.onclick = () => DS.openAttachment(b.dataset.openfile, e.attach || []));
    const delocc = root.querySelector('[data-delocc]');
    if (delocc) delocc.onclick = () => DS.deleteEventOccurrence(e, occDate);
    const ser = root.querySelector('[data-series]');
    if (ser) ser.onclick = () => {
      if (DS.isMobile()) {
        const top = (S.mobileStack || [])[(S.mobileStack || []).length - 1];
        if (top && top.kind === 'event-detail') top.date = null;
        DS.render();
      } else if (S.detail) { S.detail.date = null; DS.render(); }
    };
    const menu = root.querySelector('[data-menu]');
    if (menu) menu.onclick = () => DS.menu(menu, [
      { label: e.repeat !== 'none' ? '删除整个系列' : '移到回收站', icon: 'trash', danger: true, fn: () => DS.trashEvent(e.id) },
    ], '日程');
    const cls = root.querySelector('[data-close]');
    if (cls) cls.onclick = () => ctx.close();
  }
  DS.mountEvent = mountEvent;

  /* ---------------- opening logic (desktop pane vs mobile page) ---------------- */
  DS.openTodoDetail = function (id, date) {
    if (DS.isMobile()) {
      DS.pushMobile({ kind: 'todo-detail', id, date });
      return;
    }
    S.detail = { kind: 'todo', id, date: date || null };
    S.planOpen = false;
    DS.render();
  };
  DS.openEventDetail = function (id, date) {
    if (DS.isMobile()) { DS.pushMobile({ kind: 'event-detail', id, date }); return; }
    S.detail = { kind: 'event', id, date: date || null };
    S.planOpen = false;
    DS.render();
  };
  DS.closeDetail = function () {
    S.detail = null;
    if (S.view === 'calendar') S.planOpen = true;
    if (S.searchReturn && S.searchReturn.open) {
      S.searchReturn.open = false;
      S.search = { open: true, q: S.searchReturn.q || '', sel: S.searchReturn.sel != null ? S.searchReturn.sel : -1, tick: 0, shown: S.searchReturn.shown || 8 };
      DS.render();
      setTimeout(() => {
        const res = document.getElementById('search-res');
        if (res && S.searchReturn.scroll) res.scrollTop = S.searchReturn.scroll;
        const inp = document.getElementById('search-input');
        if (inp) inp.focus();
      }, 30);
      return;
    }
    DS.render();
  };
  DS.detailPane = function (width) {
    if (!S.detail) return '';
    const built = S.detail.kind === 'todo' ? DS.todoDetail(S.detail.id, { date: S.detail.date }) : DS.eventDetail(S.detail.id, { date: S.detail.date });
    if (!built || !built.html) return built || '';
    return '<div class="detail-pane' + (width === 'wide' ? ' wide' : '') + '" data-detail-pane>' + built.html + '</div>';
  };
  DS.mountDetailPane = function (root) {
    const pane = root.querySelector('[data-detail-pane]');
    if (!pane || !S.detail) return;
    const built = S.detail.kind === 'todo' ? DS.todoDetail(S.detail.id, { date: S.detail.date }) : DS.eventDetail(S.detail.id, { date: S.detail.date });
    built.mount(pane, { close: () => DS.closeDetail() });
  };

  /* mobile overlay detail */
  DS.todoDetailOverlay = function (o) {
    const t = DS.todo(o.id);
    if (!t) return;
    const built = DS.todoDetail(o.id, { mobile: true, date: o.date });
    const l = document.getElementById('layer');
    l.innerHTML = '';
    const host = document.createElement('div');
    host.className = 'm-app'; host.style.zIndex = '74'; host.style.background = 'var(--bg)';
    const top = '<div class="m-sub-top">' + '<button class="iconbtn" type="button" data-close aria-label="返回">' + I('arrowL', 19) + '</button>' +
      '<b>待办</b><button class="iconbtn" type="button" data-menu2 aria-label="更多">' + I('dots', 18) + '</button></div>';
    host.innerHTML = top + built.html.replace('<div class="dp-foot">', '<div class="dp-foot" style="position:sticky;bottom:0">');
    host.querySelector('.dp-head').style.display = 'none';
    host.querySelector('.dp-body').style.paddingTop = '0';
    l.appendChild(host);
    const close = () => { l.innerHTML = ''; DS.render(); };
    built.mount(host, { close });
    host.querySelector('[data-close]').onclick = close;
    host.querySelector('[data-menu2]').onclick = (e) => DS.menu(e.currentTarget, [
      { label: '关闭', icon: 'arrowL', fn: close },
      { label: '移到回收站', icon: 'trash', danger: true, fn: () => { close(); DS.trashTodo(t.id); } },
    ], '待办');
  };

  /* ---------------- complete with Undo, restoring future allocations ---------------- */
  DS.completeTodo = function (id, force, occDate) {
    const t = DS.todo(id); if (!t) return;
    const isSeries = !!(t.repeat && t.repeat !== 'none');
    const date = occDate || U.TODAY;
    if (isSeries) {
      t.occDone = t.occDone || {};
      const was = !!t.occDone[date];
      t.occDone[date] = !was;
      DS.persist();
      DS.render();
      if (!was) DS.toast('已完成 ' + U.mdShort(date) + ' 这一次', '撤销', () => { delete t.occDone[date]; DS.persist(); DS.render(); });
      return;
    }
    const wasDone = !!t.done;
    if (wasDone) { t.done = false; delete t.doneAt; DS.persist(); DS.render(); return; }
    t.done = true; t.doneAt = U.TODAY;
    // completion releases future allocations; Undo must restore them
    const future = (t.allocs || []).filter((a) => a.date >= U.TODAY);
    const removed = future.map((a) => ({ ...a }));
    t.allocs = (t.allocs || []).filter((a) => a.date < U.TODAY);
    DS.persist();
    DS.render();
    DS.toast('已完成「' + t.title + '」' + (removed.length ? '，并释放 ' + removed.length + ' 段未来计划' : ''), '撤销', () => {
      t.done = false; delete t.doneAt;
      removed.forEach((a) => t.allocs.push(a));
      DS.persist(); DS.render();
    });
  };

  DS.trashTodo = function (id) {
    const t = DS.todo(id); if (!t) return;
    DS.D.todos = DS.D.todos.filter((x) => x.id !== id);
    DS.D.trash.unshift({ id: DS.uid('tr'), kind: 'todo', at: U.TODAY, todo: t });
    DS.persist(); DS.render();
    DS.toast('已移到回收站「' + t.title + '」', '撤销', () => {
      DS.D.trash = DS.D.trash.filter((x) => x.todo.id !== id);
      DS.D.todos.unshift(t); DS.persist(); DS.render();
    });
  };
  DS.trashEvent = function (id) {
    const e = DS.ev(id); if (!e) return;
    DS.D.events = DS.D.events.filter((x) => x.id !== id);
    DS.D.trash.unshift({ id: DS.uid('tr'), kind: 'event', at: U.TODAY, event: e });
    DS.persist(); DS.render();
    DS.toast('已移到回收站「' + e.title + '」', '撤销', () => {
      DS.D.trash = DS.D.trash.filter((x) => x.event.id !== id); DS.D.events.unshift(e); DS.persist(); DS.render();
    });
  };
  DS.deleteEventOccurrence = function (e, date) {
    e.exdates = e.exdates || [];
    const before = e.exdates.slice();
    e.exdates.push(date); DS.persist(); DS.render();
    DS.toast('已删除 ' + U.mdShort(date) + ' 这一次', '撤销', () => { e.exdates = before; DS.persist(); DS.render(); });
  };

  /* ---------------- arrange (schedule) ---------------- */
  DS.arrangeTodo = function (t, pre) {
    DS.schedulePicker(t, (v) => {
      const a = { id: DS.uid('a'), date: v.date, start: v.start, end: v.end };
      const before = (t.allocs || []).slice();
      t.allocs = (t.repeat && t.repeat !== 'none')
        ? (t.allocs || []).filter((x) => x.date !== a.date)
        : (t.allocs || []).filter((x) => x.date < U.TODAY);
      t.allocs.push(a);
      DS.persist(); DS.render();
      DS.toast('已为「' + t.title + '」安排 ' + U.mdShort(a.date) + ' ' + a.start + '–' + a.end + '（截止未改）', '撤销', () => {
        t.allocs = before; DS.persist(); DS.render();
      });
    }, pre);
  };

  /* ---------------- attachment open ---------------- */
  DS.openAttachment = function (fid, list) {
    const f = list.find((x) => x.id === fid); if (!f) return;
    if (!f.remote) {
      const blob = DS._files && DS._files[fid];
      if (!blob) {
        DS.toast('「' + f.name + '」是本地附件记录，原文件不在本次会话中；请重新添加文件');
        return;
      }
      const url = URL.createObjectURL(blob);
      const w = window.open(url, '_blank');
      if (!w) {
        const a = document.createElement('a');
        a.href = url; a.download = f.name; a.click();
      }
      setTimeout(() => URL.revokeObjectURL(url), 60000);
      DS.toast('已打开「' + f.name + '」');
      return;
    }
    const l = document.getElementById('layer');
    l.innerHTML = '';
    const sc = document.createElement('div'); sc.className = 'scrim';
    const box = document.createElement('div'); box.className = 'ov';
    box.style.width = '300px'; box.style.left = '50%'; box.style.top = '50%'; box.style.transform = 'translate(-50%,-50%)'; box.style.padding = '22px';
    box.style.textAlign = 'center'; box.style.alignItems = 'center';
    box.innerHTML = '<div style="font-size:12.5px;color:var(--ink2)">正在准备「' + esc(f.name) + '」…</div><div style="height:4px;background:var(--surf3);border-radius:2px;width:100%;margin-top:12px;overflow:hidden"><div style="height:100%;width:30%;background:var(--accent);animation:prog 1.4s linear forwards;animation-direction:reverse"></div></div>';
    l.appendChild(sc); l.appendChild(box);
    setTimeout(() => {
      if (!document.body.contains(box)) return;
      l.innerHTML = '';
      DS.toast('无法下载「' + f.name + '」：远端文件暂不可用', '重试', () => { DS.openAttachment(fid, list); });
    }, 1600);
  };

  /* generic file picker (native input, never a fake path prompt) */
  DS.pickFile = function (accept, cb, multiple) {
    const inp = document.createElement('input');
    inp.type = 'file'; inp.accept = accept || '';
    if (multiple) inp.multiple = true;
    inp.style.position = 'fixed'; inp.style.left = '-9999px';
    document.body.appendChild(inp);
    inp.onchange = () => { const f = inp.files && inp.files[0]; if (f) cb(f, inp.files); inp.remove(); };
    inp.click();
  };
})();

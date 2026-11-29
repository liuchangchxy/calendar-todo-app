/* DaySpark R9.1 · Todo — three modes, one shared browse date rail. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  const MODES = [['unscheduled', '未安排'], ['all', '全部'], ['due', '截止']];

  function rail() {
    const n = 7;
    const w = U.railWindow(S.browse, n);
    return '<div class="todo-rail"><div class="rail-top">' +
      '<button class="rail-title" type="button" data-bp><span class="t">' + U.md(S.browse) + '</span><span class="w">周' + U.wd(S.browse) + '</span>' + I('chevD', 11) + '</button>' +
      '<button class="btn sm" type="button" data-today>今天</button>' +
      '<button class="btn sm ghost" type="button" data-filter-btn>' + I('filter', 12) + (S.todoFilter.cal || S.todoFilter.tag ? '筛选（' + (S.todoFilter.cal ? '1' : '') + (S.todoFilter.tag ? '1' : '') + '）' : '筛选') + '</button>' +
      '</div>' +
      '<div class="rail-days">' + w.days.map((d) => {
        const dueN = DS.D.todos.filter((t) => (t.repeat && t.repeat !== 'none' ? DS.occursOn(t, d) : DS.dueDate(t) === d) && !DS.isDone(t, d)).length;
        return '<button class="rd' + (d === S.browse ? ' on' : '') + (d === U.TODAY ? ' is-today' : '') + (dueN ? ' has' : '') + '" type="button" data-day="' + d + '">' +
          '<span class="n">' + (d === U.TODAY ? '今天' : '周' + U.wd(d)) + '</span><span class="d">' + (+d.slice(8)) + '</span><span class="m"></span></button>';
      }).join('') + '</div>' +
      '<div class="rail-note">' + I('info', 11) + '<span>截止替换了旧的「按日期」。点日期只换浏览，不改任何对象。</span></div>' +
      '</div>';
  }

  function filterLine() {
    const f = S.todoFilter;
    if (!f.cal && !f.tag) return '';
    return '<div class="filter-line"><span>筛选：</span>' +
      (f.cal ? '<span class="chip">' + esc(DS.calName(f.cal)) + '<button class="x" type="button" data-clearf="cal">' + I('x', 10) + '</button></span>' : '') +
      (f.tag ? '<span class="chip"># ' + esc(f.tag) + '<button class="x" type="button" data-clearf="tag">' + I('x', 10) + '</button></span>' : '') +
      '<button class="btn sm ghost" type="button" data-clearf="all">清除</button></div>';
  }

  function pass(t) {
    const f = S.todoFilter;
    if (f.cal && t.cal !== f.cal) return false;
    if (f.tag && !(t.tags || []).includes(f.tag)) return false;
    return true;
  }

  function group(label, list, key, opts) {
    if (!list.length) return '';
    const open = (S.todoExp && S.todoExp[key] !== undefined) ? S.todoExp[key] : !!(opts && opts.open);
    return '<button class="grp" type="button" data-tg="' + key + '" aria-expanded="' + open + '">' + I('chevR', 11) + '<span>' + label + '</span><span class="ct">' + list.length + '</span></button>' +
      (open ? list.map((t) => DS.todoRowHTML(t, Object.assign({}, opts, (t.repeat && t.repeat !== 'none' && opts && opts.date) ? { date: opts.date } : {}))).join('') : '');
  }

  function listHTML() {
    const f = S.todoFilter;
    let arr;
    let head = '';
    if (S.todoMode === 'all') {
      arr = DS.D.todos.filter((t) => !t.repeat || t.repeat === 'none' ? !t.done : true).filter(pass);
      const overdue = arr.filter((t) => DS.isOverdue(t));
      const today = arr.filter((t) => DS.isDueToday(t));
      const later = arr.filter((t) => { const d = DS.dueDate(t); return d && d > U.TODAY; });
      const none = arr.filter((t) => !DS.dueDate(t));
      const done = DS.D.todos.filter((t) => (t.repeat ? false : t.done)).filter(pass);
      head = group('逾期', overdue, 'overdue', { open: true }) + group('今天截止', today, 'today', { open: true }) +
        group('之后', later, 'later', { open: true }) + group('无截止', none, 'none', { open: true }) +
        group('已完成', done, 'done', { open: false, done: true });
    } else if (S.todoMode === 'unscheduled') {
      arr = DS.unscheduled().filter(pass);
      const withDue = arr.filter((t) => DS.dueDate(t)).sort((a, b) => a.due.date.localeCompare(b.due.date) || b.priority - a.priority);
      const noDue = arr.filter((t) => !DS.dueDate(t)).sort((a, b) => b.priority - a.priority);
      head = (withDue.length ? '<div class="todo-datehead">有截止但未安排<span class="ct">' + withDue.length + '</span></div>' + withDue.map((t) => DS.todoRowHTML(t)).join('') : '') +
        (noDue.length ? '<div class="todo-datehead">无截止未安排<span class="ct">' + noDue.length + '</span></div>' + noDue.map((t) => DS.todoRowHTML(t)).join('') : '');
    } else {
      const date = S.browse;
      const onDay = (t) => (t.repeat && t.repeat !== 'none' ? DS.occursOn(t, date) : DS.dueDate(t) === date);
      arr = DS.D.todos.filter((t) => onDay(t) && !DS.isDone(t, date)).filter(pass)
        .sort((a, b) => {
          const at = a.due.kind === 'datetime' ? a.due.time : '23:59', bt = b.due.kind === 'datetime' ? b.due.time : '23:59';
          return at === bt ? b.priority - a.priority : at.localeCompare(bt);
        });
      const done = DS.D.todos.filter((t) => onDay(t) && DS.isDone(t, date)).filter(pass);
      const occ = (t) => (t.repeat && t.repeat !== 'none' ? { date } : {});
      head = arr.map((t) => DS.todoRowHTML(t, occ(t))).join('') + (done.length ? group('已完成', done, 'done', { open: false, done: true, date }) : '');
    }
    if (!head) {
      const empty = S.todoMode === 'due'
        ? '<div class="empty"><b>' + U.md(S.browse) + ' 没有截止</b><p>截止只是一个约束，不是每天必须有的事。换一天，或创建一条带截止的待办。</p><button class="btn" type="button" data-empty-new>创建待办</button></div>'
        : S.todoMode === 'unscheduled'
          ? '<div class="empty"><b>全部待办都已安排</b><p>没有可放进时间的未安排项。想更多空间时，可以直接拖动或重排已有计划。</p></div>'
          : '<div class="empty"><b>没有待办</b><p>从下方创建器开始；标题即可，其余字段都可以稍后再填。</p><button class="btn" type="button" data-empty-new>创建待办</button></div>';
      head = empty;
    }
    return head;
  }

  DS.todoDesktop = function () {
    const bp = DS.bp();
    const showDetail = !!S.detail && bp !== 'narrow';
    const showMaster = bp !== 'narrow' && bp !== 'mobile';
    const uns = DS.unscheduled().length;
    const active = DS.D.todos.filter((t) => !t.done || t.repeat).length;
    const tabs = '<div class="todo-tabs" role="tablist">' + MODES.map(([k, l]) =>
      '<button type="button" role="tab" aria-selected="' + (S.todoMode === k) + '"' + (S.todoMode === k ? ' class="on"' : '') + ' data-mode="' + k + '">' + l + '</button>').join('') + '</div>';
    const countTxt = S.todoMode === 'due' ? (U.md(S.browse) + ' 截止') : (active + ' 项未完成');
    const head = '<div class="todo-head">' + tabs + '<span class="todo-count">' + countTxt + '</span><div class="ml">' +
      '<button class="btn sm" type="button" data-filter-btn>' + I('filter', 12) + '筛选</button>' +
      '<button class="btn sm" type="button" data-plan>' + I('squareCheck', 12) + '待安排 ' + uns + '</button>' +
      '</div></div>';

    let main = '';
    if (S.todoMode === 'all' || S.todoMode === 'due') {
      main = rail() + filterLine() + '<div class="todo-inner" data-todo-inner>' + listHTML() + '</div>';
    } else {
      main = filterLine() + '<div class="todo-inner" data-todo-inner>' + listHTML() + '</div>';
    }

    const detail = showDetail ? DS.detailPane(bp === 'xwide' ? 'wide' : '') : '';
    const widthClass = showDetail ? 'master' : 'single';
    const listWidth = showDetail ? 'max-width:640px;' : (bp === 'narrow' ? 'max-width:880px;' : 'max-width:860px;');
    return '<div class="page"><div class="todo-body ' + widthClass + '" style="flex:1;min-height:0;display:flex;justify-content:center">' +
      '<div class="todo-list" data-todo-scroll style="width:100%;' + listWidth + (showDetail ? '' : 'margin:0 auto;') + '">' + head +
      '<div style="flex:1;min-height:0;overflow-y:auto" data-scroll-in>' + main + '</div>' +
      DS.composerBar('todo') + '</div>' + detail + '</div></div>';
  };

  DS.bindTodo = function (root) {
    DS.bindRows(root);
    DS.bindComposerBar(root);
    DS.mountDetailPane(root);
    root.querySelectorAll('[data-mode]').forEach((b) => b.onclick = () => { S.todoMode = b.dataset.mode; S.detail = null; DS.render(); });
    root.querySelectorAll('[data-day]').forEach((b) => b.onclick = () => {
      const d = b.dataset.day;
      if (d !== S.browse) { S.browse = d; if (S.todoMode !== 'due') S.todoMode = 'due'; }
      DS.render();
    });
    root.querySelectorAll('[data-bp]').forEach((b) => b.onclick = () => DS.browsePicker(b));
    root.querySelectorAll('[data-today]').forEach((b) => b.onclick = () => { S.browse = U.TODAY; DS.render(); });
    root.querySelectorAll('[data-filter-btn]').forEach((b) => b.onclick = () => filterSheet(b));
    root.querySelectorAll('[data-clearf]').forEach((b) => b.onclick = () => {
      const k = b.dataset.clearf;
      if (k === 'cal') S.todoFilter.cal = null; else if (k === 'tag') S.todoFilter.tag = null; else S.todoFilter = { cal: null, tag: null };
      DS.render();
    });
    root.querySelectorAll('[data-tg]').forEach((b) => b.onclick = () => {
      S.todoExp = S.todoExp || {}; const k = b.dataset.tg;
      S.todoExp[k] = !((S.todoExp[k] !== undefined) ? S.todoExp[k] : false); DS.render();
    });
    root.querySelectorAll('[data-empty-new]').forEach((b) => b.onclick = () => DS.openComposer('todo', 'todo'));
    root.querySelectorAll('[data-plan]').forEach((b) => b.onclick = () => {
      S.detail = null; S.view = 'calendar'; S.calView = 'week'; S.planOpen = true; DS.render();
    });
  };

  function filterSheet(anchor) {
    const paint = () => {
      const f = S.todoFilter;
      const body = '<div class="section-h"><b>日历</b></div><div class="quick">' +
        '<button type="button" data-fc=""' + (!f.cal ? ' class="on"' : '') + '>全部</button>' +
        DS.D.calendars.map((c) => '<button type="button" data-fc="' + c.id + '"' + (f.cal === c.id ? ' class="on"' : '') + '><span style="width:7px;height:7px;border-radius:50%;background:' + (DS.isDark() ? c.dcolor : c.color) + ';display:inline-block"></span>' + esc(c.name) + '</button>').join('') + '</div>' +
        '<div class="section-h" style="margin-top:14px"><b>标签</b></div><div class="quick">' +
        '<button type="button" data-ft=""' + (!f.tag ? ' class="on"' : '') + '>全部</button>' +
        DS.D.tags.map((t) => '<button type="button" data-ft="' + esc(t.name) + '"' + (f.tag === t.name ? ' class="on"' : '') + '><span style="width:7px;height:7px;border-radius:50%;background:' + t.color + ';display:inline-block"></span>' + esc(t.name) + '</button>').join('') + '</div>' +
        '<div class="ok-note">筛选只作用于当前浏览；它不会改任何待办的日历或标签。</div>';
      if (!DS.isMobile() && anchor) {
        anchor.__open = true;
      }
      const ok = '<div class="sp"></div><button class="btn" type="button" data-c>取消</button><button class="btn primary" type="button" data-ok>应用</button>';
      const opts = {
        title: '筛选待办', width: 380, body, foot: ok,
        onMount: (root, close) => {
          root.querySelectorAll('[data-fc]').forEach((b) => b.onclick = () => { f.cal = b.dataset.fc || null; paint(); });
          root.querySelectorAll('[data-ft]').forEach((b) => b.onclick = () => { f.tag = b.dataset.ft || null; paint(); });
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-ok]').onclick = () => { close(); DS.render(); };
        },
      };
      DS.dialog(opts);
    };
    paint();
  }
  DS.todoFilter = filterSheet;
})();

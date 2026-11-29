/* DaySpark R9.1 · Search, Account & Sync, AI Assistant, mobile overview. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ================= SEARCH ================= */

  DS.openSearch = function () {
    S.search.open = true; S.search.q = ''; S.search.sel = -1; S.search.shown = 8;
    DS.render();
    setTimeout(() => {
      const el = document.getElementById('search-input');
      if (el) el.focus();
    }, 20);
  };
  DS.closeSearch = function (force) {
    S.search.open = false;
    if (!force) S.searchReturn = null;
    DS.render();
  };

  function scoreItem(it, q) {
    const ql = q.toLowerCase();
    const title = it.title.toLowerCase();
    if (title === ql) return 100;
    if (title.startsWith(ql)) return 80;
    if (title.includes(ql)) return 60;
    if (it.tagHit) return 40;
    if (it.calHit) return 35;
    if (it.locHit) return 30;
    if (it.noteHit) return 20;
    return 0;
  }

  DS.searchAll = function (q) {
    const todos = [], events = [];
    const ql = q.toLowerCase();
    DS.D.todos.forEach((t) => {
      if (!q) return;
      let hit = 0, tagHit = false, calHit = false, noteHit = false, locHit = false;
      if ((t.title || '').toLowerCase().includes(ql)) hit = 1;
      if ((t.notes || '').toLowerCase().includes(ql)) noteHit = true;
      if ((t.tags || []).some((x) => x.toLowerCase().includes(ql))) tagHit = true;
      if (DS.calName(t.cal).toLowerCase().includes(ql)) calHit = true;
      if (!hit && !tagHit && !calHit && !noteHit) return;
      todos.push({ kind: 'todo', id: t.id, title: t.title, obj: t, score: scoreItem({ title: t.title, tagHit, calHit, noteHit }, q) + (t.done ? -25 : 0) + (DS.dueDate(t) ? 4 : 0), meta: t });
    });
    DS.D.events.forEach((e) => {
      if (!q) return;
      let hit = (e.title || '').toLowerCase().includes(ql), tagHit = false, calHit = false, noteHit = false, locHit = false;
      if ((e.notes || '').toLowerCase().includes(ql)) noteHit = true;
      if ((e.loc || '').toLowerCase().includes(ql)) locHit = true;
      if ((e.tags || []).some((x) => x.toLowerCase().includes(ql))) tagHit = true;
      if (DS.calName(e.cal).toLowerCase().includes(ql)) calHit = true;
      if (!hit && !tagHit && !calHit && !noteHit && !locHit) return;
      events.push({ kind: 'event', id: e.id, title: e.title, obj: e, score: scoreItem({ title: e.title, tagHit, calHit, noteHit, locHit }, q), meta: e });
    });
    // recency tie-break inside equal scores
    const sortFn = (a, b) => b.score - a.score || ((b.obj.start || b.obj.due || '').toString().localeCompare((a.obj.start || a.obj.due || '').toString()));
    return { todos: todos.sort(sortFn), events: events.sort(sortFn) };
  };

  function searchItemHTML(it, idx) {
    const isT = it.kind === 'todo';
    const o = it.obj;
    const cal = DS.catVitals(o.cal);
    let meta = '';
    if (isT) {
      const d = DS.dueDate(o);
      meta = esc(DS.calName(o.cal)) + (d ? ' · ' + U.mdShort(d) + ' 截止' : '') + (o.tags && o.tags.length ? ' · #' + esc(o.tags[0]) : '');
    } else {
      meta = U.mdShort(o.start.slice(0, 10)) + ' · ' + (o.allDay ? '全天' : o.start.slice(11, 16) + '–' + o.end.slice(11, 16)) + ' · ' + esc(DS.calName(o.cal)) + (o.loc ? ' · ' + esc(o.loc) : '');
    }
    return '<button class="sr-item' + (idx === S.search.sel ? ' on' : '') + '" type="button" data-si="' + idx + '" data-k="' + it.kind + '" data-id="' + it.id + '">' +
      '<span class="ico">' + I(isT ? 'listCheck' : 'calendar', 13) + '</span><span class="txt"><span class="t">' + DS.hl(o.title, S.search.q) + '</span>' +
      '<span class="m"><span class="c" style="background:' + cal.col + '"></span>' + DS.hl(meta, S.search.q) + '</span></span>' +
      '<span class="badge ' + (isT ? 'plan' : '') + '">' + (isT ? (o.done ? '已完成' : '待办') : '日程') + '</span></button>';
  }

  function catVitals(id) { return DS.cat(id); }
  DS.catVitals = catVitals;

  DS.searchEmptyHTML = function () {
    return '<div class="search-res" id="search-res" style="display:flex;flex-direction:column">' +
      '<div class="sr-empty" style="padding:22px 18px 10px"><b style="font-size:13px">搜索待办与日程</b><p>标题、备注、地点、日历名与标签都会命中。输入即搜，不需要按回车。</p></div>' +
      '<div class="sr-group">可以搜</div>' +
      ['待办标题 · 备注', '日程标题 · 备注 · 地点', '日历名 · 标签名'].map((l) => '<div style="padding:4px 18px;font-size:11.5px;color:var(--muted)">' + l + '</div>').join('') +
      '<div class="ok-note" style="padding:14px 18px 0;margin:0">空查询不会出现伪造的「最近搜索」。附件文件名在 R9.1 不参与搜索。</div></div>';
  };

  function resultsHTML() {
    const q = S.search.q.trim();
    if (!q) return DS.searchEmptyHTML();
    return DS.searchResultsHTML(DS.searchAll(q), q);
  }

  DS.searchResultsHTML = function (res, q) {
    const all = res.todos.concat(res.events);
    DS.searchFlat = all;
    const shown = Math.min(all.length, S.search.shown || 8);
    let rows = '';
    let todoHead = false, eventHead = false;
    all.slice(0, shown).forEach((it, idx) => {
      if (it.kind === 'todo' && !todoHead) { rows += '<div class="sr-group">待办 · ' + res.todos.length + '</div>'; todoHead = true; }
      if (it.kind === 'event' && !eventHead) { rows += '<div class="sr-group">日程 · ' + res.events.length + '</div>'; eventHead = true; }
      rows += searchItemHTML(it, idx);
    });
    const rest = all.length - shown;
    if (rest > 0) rows += '<button class="sr-more" type="button" data-more-search>还有 ' + rest + ' 条 · 继续加载</button>';
    if (!rows) {
      rows = '<div class="sr-empty"><b>没有找到「' + esc(q) + '」</b><p>可以创建一个同名对象；类型由你选，不会因为标题像日程就自动建成日程。</p>' +
        '<div class="acts2"><button class="btn primary small" type="button" data-new="todo" style="height:30px">新建待办</button><button class="btn" type="button" data-new="event" style="height:30px">新建日程</button></div></div>';
    }
    return '<div class="search-res" id="search-res" data-res>' + rows + '</div>';
  };

  DS.searchOverlay = function () {
    const mobile = DS.isMobile();
    const body = resultsHTML() + '';
    if (mobile) {
      return '<div class="m-app" style="z-index:72;position:fixed;inset:0;background:var(--bg)"><div class="m-search">' +
        '<div class="m-search-top"><button class="iconbtn" type="button" data-sclose aria-label="关闭搜索">' + I('arrowL', 18) + '</button>' +
        '<div class="m-search-in">' + I('search', 14) + '<input id="search-input" placeholder="搜索待办、日程、标签" value="' + esc(S.search.q) + '"></div></div>' +
        body + '</div></div>';
    }
    return '<div class="search-ov" data-searchov><div class="search-panel">' +
      '<div class="search-in">' + I('search', 16) + '<input id="search-input" placeholder="搜索待办、日程、标签、日历…" value="' + esc(S.search.q) + '"><span class="kbd">Esc</span></div>' +
      body +
      '<div class="search-foot"><span>' + I('arrowR', 10) + ' 打开详情</span><span>Esc 关闭</span><span>⌘K 全局搜索</span><span style="margin-left:auto">' + (S.search.q ? '输入后约 150ms 内更新' : '本地数据') + '</span></div>' +
      '</div></div>';
  };
})();

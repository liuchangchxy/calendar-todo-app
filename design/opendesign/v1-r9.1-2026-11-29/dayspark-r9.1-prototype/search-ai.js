/* DaySpark R9.1 · Search — one debounce layer, relevance tiers, paged results,
   and a return contract that restores query, results, selection and scroll. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ---------- open / close ---------- */
  DS.openSearch = () => {
    if (!S.search.open) {
      DS.captureScroll();
      S.search.origin = DS.isMobile() ? S.mobTab : S.view;
      S.search.fromScroll = S.scroll;
    }
    S.search.open = true; S.search.q = ''; S.search.sel = -1; S.search.shown = 50; S.search.return = null;
    DS.render();
  };
  DS.closeSearch = (keepReturn) => {
    S.search.open = false;
    S.search.sel = -1;
    if (!keepReturn) { S.search.return = null; S.search.q = ''; }
    DS.restoreScroll(S.search.fromScroll || S.scroll);
    DS.render();
  };

  /* Leave search to open a detail; remember everything needed to come back */
  DS.openSearchItem = (item) => {
    const res = document.getElementById('search-res');
    S.search.return = {
      q: S.search.q, sel: S.search.sel, shown: S.search.shown || 50,
      scroll: res ? res.scrollTop : 0, open: true, origin: S.search.origin,
    };
    S.search.open = false;
    if (DS.isMobile()) {
      /* one back returns straight to the same query: the detail sits on its own
         single-level stack, not underneath the workspace root (R14) */
      S.mobStack = [{ kind: item.kind + '-detail', id: item.id, date: item.kind === 'event' ? (item.obj.repeat ? null : item.obj.start.slice(0, 10)) : null, from: null }];
      DS.render();
      return;
    }
    DS.render();
    if (item.kind === 'todo') DS.openDetail('todo', item.id, null);
    else DS.openDetail('event', item.id, item.obj.repeat ? null : item.obj.start.slice(0, 10));
  };

  DS.returnFromSearch = () => {
    const ret = S.search.return;
    if (!ret) return false;
    S.search.return = null;
    S.search.open = true;
    S.search.q = ret.q; S.search.sel = ret.sel; S.search.shown = ret.shown;
    S.search.pendingScroll = ret.scroll;
    DS.render();
    return true;
  };

  /* Search create opens the shared Composer in the source workspace (C06/R16).
     It reuses the live session draft like every other entry — never replaces it. */
  DS.searchCreate = (kind, q) => {
    const origin = S.search.origin || (DS.isMobile() ? S.mobTab : S.view) || 'today';
    const ret = { q, sel: S.search.sel, shown: S.search.shown || 50, scroll: (document.getElementById('search-res') || {}).scrollTop || 0, origin };
    S.search.open = false;
    /* S35: one return record, consumed by closeComposer / discardDraft, so
       cancelling a search-created draft restores the query, selection, scroll
       and source workspace it came from. */
    S.search.return = ret;
    S.searchReturn = ret;
    const work = origin === 'todo' ? 'todo' : origin === 'calendar' ? 'calendar' : 'today';
    if (DS.isMobile()) S.mobTab = work; else S.view = work;
    /* the title is carried in; dates follow context (Calendar = Browse Date) */
    const ctx = kind === 'event' ? { date: origin === 'calendar' ? S.browse : U.TODAY } : {}; /* R15 */
    /* S36: creating from Search is an explicit new object; a live draft of another
       type must go through the same keep/discard confirmation as every other entry */
    DS.openComposer(kind, work, { ...ctx, title: q, create: true });
    setTimeout(() => {
      const el = document.querySelector('[data-draft] [data-title], .m-cdraft [data-title]');
      if (el) { el.focus(); try { el.setSelectionRange(el.value.length, el.value.length); } catch (e) {} }
    }, 20);
  };

  /* ---------- scoring ---------- */
  function hitTier(title, q) {
    const t = (title || '').toLowerCase(), ql = q.toLowerCase();
    if (!ql) return 0;
    if (t === ql) return 5;
    if (t.startsWith(ql)) return 4;
    if (t.includes(ql)) return 3;
    return 0;
  }
  function textHit(text, q) { return q && (text || '').toLowerCase().includes(q.toLowerCase()); }

  DS.searchAll = function (q) {
    const out = { todos: [], events: [] };
    const query = String(q || '').trim();
    if (!query) return out;
    DS.D.todos.forEach((t) => {
      const titleTier = hitTier(t.title, query);
      const tagHit = (t.tags || []).some((id) => textHit(DS.tagName(id), query));
      const calHit = textHit(DS.calName(t.cal), query);
      const noteHit = textHit(t.notes, query);
      /* S37: sub-tasks are searchable by every frozen field — title, notes, tags,
         calendar name — not by title alone */
      if (!titleTier && !tagHit && !calHit && !noteHit) return;
      const score = titleTier * 20 + (tagHit ? 8 : 0) + (calHit ? 7 : 0) + (noteHit ? 4 : 0) + (t.done ? -10 : 0);
      out.todos.push({ kind: 'todo', id: t.id, obj: t, score, rank: t.done ? 1 : 0, when: t.due && t.due.date ? U.stamp(t.due.date, '00:00') : '' });
    });
    DS.D.events.forEach((e) => {
      const titleTier = hitTier(e.title, query);
      const tagHit = (e.tags || []).some((id) => textHit(DS.tagName(id), query));
      const calHit = textHit(DS.calName(e.cal), query);
      const locHit = textHit(e.loc, query);
      const noteHit = textHit(e.notes, query);
      if (!titleTier && !tagHit && !calHit && !locHit && !noteHit) return;
      const score = titleTier * 20 + (tagHit ? 8 : 0) + (calHit ? 7 : 0) + (locHit ? 5 : 0) + (noteHit ? 4 : 0);
      out.events.push({ kind: 'event', id: e.id, obj: e, score, rank: 0, when: e.start });
    });
    const sort = (a, b) => (b.score - a.score) || (a.rank - b.rank) || (b.when || '').localeCompare(a.when || '');
    out.todos.sort(sort); out.events.sort(sort);
    return out;
  };

  /* ---------- rows ---------- */
  function row(it, idx) {
    const isT = it.kind === 'todo';
    const o = it.obj;
    const cal = DS.cat(o.cal);
    let meta, badge;
    if (isT) {
      const d = DS.dueDate(o);
      const rep = o.repeat ? DS.repLabel(o.repeat) : '';
      /* U61: build the meta line as plain text; DS.hl escapes it exactly once.
         Pre-escaping here rendered "A & B" as "A &amp; B" in the result row. */
      meta = DS.calName(o.cal) + (d ? ' · ' + U.mdShort(d) + ' 截止' : '') + (rep ? ' · ' + rep : '');
      badge = o.done ? '已完成' : o.repeat ? '重复待办' : '待办';
    } else {
      meta = U.mdShort(o.start.slice(0, 10)) + ' · ' + (o.allDay ? '全天' : o.start.slice(11, 16) + '–' + o.end.slice(11, 16)) + ' · ' + DS.calName(o.cal) + (o.loc ? ' · ' + o.loc : '');
      badge = o.repeat ? '重复日程' : '日程';
    }
    return '<button class="sr-item' + (idx === S.search.sel ? ' on' : '') + '" type="button" data-si="' + idx + '" data-k="' + it.kind + '" data-id="' + it.id + '"' +
      (it.kind === 'event' && o.repeat ? ' data-occ="' + (o.occStart || o.start.slice(0, 10)) + '"' : '') + '>' +
      '<span class="ico">' + I(isT ? 'listCheck' : 'calendar', 13) + '</span>' +
      '<span class="txt"><span class="t">' + DS.hl(o.title, S.search.q) + '</span>' +
      '<span class="m"><span class="sw" style="background:' + cal.col + '"></span>' + DS.hl(meta, S.search.q) + '</span></span>' +
      '<span class="badge">' + badge + '</span></button>';
  }

  DS.searchEmptyHTML = () => {
    /* U59: an empty query owns an empty result set. The previous flat list must not
       survive behind the empty state — arrow keys and Enter read that array. */
    DS.searchFlat = [];
    S.search.sel = -1;
    return '<div class="search-res" id="search-res"><div class="sr-empty">' +
    '<b>搜索待办与日程</b><p>标题、备注、地点、日历名与标签都会命中；输入即搜，不用按回车。</p></div>' +
    '<div class="sr-group">可以搜</div>' +
    ['待办标题 · 备注', '日程标题 · 备注 · 地点', '日历名 · 标签名'].map((l) => '<div class="sr-hint">' + l + '</div>').join('') +
    '<div class="ok-note">空查询不会出现伪造的「最近搜索」；附件文件名在 R9.1 不参与搜索。新建见下方按钮。</div>' +
    '<div class="sr-create"><button class="btn" type="button" data-new="todo">新建待办</button><button class="btn" type="button" data-new="event">新建日程</button></div></div>';
  };

  DS.searchResultsHTML = (res, q) => {
    /* U199: the two kinds page independently, ~50 rows each. Only the visible rows
       become the keyboard list, so Enter can never open an unpainted result. */
    const cap = S.search.shown || 50;
    const shownTodos = res.todos.slice(0, cap);
    const shownEvents = res.events.slice(0, cap);
    const all = shownTodos.concat(shownEvents);
    DS.searchFlat = all;
    DS.searchTotals = { todos: res.todos.length, events: res.events.length };
    let html = '', todoHead = false, evHead = false;
    all.forEach((it, idx) => {
      if (it.kind === 'todo' && !todoHead) { html += '<div class="sr-group">待办 · ' + res.todos.length + '</div>'; todoHead = true; }
      if (it.kind === 'event' && !evHead) { html += '<div class="sr-group">日程 · ' + res.events.length + '</div>'; evHead = true; }
      html += row(it, idx);
    });
    const left = Math.max(0, res.todos.length - shownTodos.length) + Math.max(0, res.events.length - shownEvents.length);
    if (left) html += '<button class="sr-more" type="button" data-more-search>还有 ' + left + ' 条，继续加载</button>';
    if (!all.length) {
      html = '<div class="sr-empty"><b>没有找到「' + esc(q) + '」</b><p>可以直接创建一个同名对象；类型由你选，不会因为标题像日程就自动建成日程。</p>' +
        '<div class="sr-create"><button class="btn primary" type="button" data-new="todo">新建待办</button><button class="btn" type="button" data-new="event">新建日程</button></div></div>';
    }
    return '<div class="search-res" id="search-res" data-res>' + html + '</div>';
  };

  /* ---------- binding, shared by desktop host and mobile page ---------- */
  function bindSearchHost(root) {
    const inp = root.querySelector('#search-input');
    if (!inp) return;
    inp.value = S.search.q;
    inp.focus();
    try { inp.setSelectionRange(inp.value.length, inp.value.length); } catch (e) {}

    clearTimeout(DS._searchTimer);
    DS._seq = DS._seq || 0;

    const container = () => root.querySelector('.search-panel') || root.querySelector('.m-search') || root;
    const paint = (keepScroll) => {
      const q = S.search.q.trim();
      /* U59: painting the empty state also empties the flat list and selection, so
         no keyboard action can reach an object that is no longer on screen. */
      if (!q) { DS.searchFlat = []; S.search.sel = -1; }
      const c = container();
      const old = c.querySelector('.search-res');
      const keepTop = keepScroll && old ? old.scrollTop : 0;
      const tmp = document.createElement('div');
      tmp.innerHTML = q ? DS.searchResultsHTML(DS.searchAll(q), q) : DS.searchEmptyHTML();
      const fresh = tmp.firstElementChild;
      /* the query these rows were actually painted for (S33/S34) */
      DS.searchPaintedQ = q;
      if (old) c.replaceChild(fresh, old); else c.appendChild(fresh);
      c.querySelectorAll('.search-res').forEach((el, i) => { if (i > 0) el.remove(); });
      if (keepTop) fresh.scrollTop = keepTop;
      if (S.search.pendingScroll != null) { fresh.scrollTop = S.search.pendingScroll; S.search.pendingScroll = null; }
      bindResults(fresh);
      const more = fresh.querySelector('[data-more-search]');
      const loadMore = () => {
        const totals = DS.searchTotals || { todos: 0, events: 0 };
        if ((S.search.shown || 50) >= Math.max(totals.todos, totals.events)) return false;
        S.search.shown = (S.search.shown || 50) + 50;
        paint(true);
        return true;
      };
      if (more) more.onclick = loadMore;
      /* U199: scrolling near the bottom keeps loading, ~50 per kind at a time */
      fresh.addEventListener('scroll', () => {
        if (fresh.scrollTop + fresh.clientHeight < fresh.scrollHeight - 32) return;
        loadMore();
      });
    };

    const bindResults = (scope) => {
      scope.querySelectorAll('[data-si]').forEach((b) => b.onclick = () => {
        /* S33: only act on the current query's live results. A row clicked while a
      new query is still inside its debounce belongs to the query it was drawn from;
      verify both the query generation and the object identity before opening. */
        const qNow = S.search.q.trim();
        if (qNow !== (DS.searchPaintedQ == null ? qNow : DS.searchPaintedQ)) return;
        const it = (DS.searchFlat || [])[+b.dataset.si];
        if (!it || it.id !== b.dataset.id) return;
        DS.openSearchItem(it);
      });
      scope.querySelectorAll('[data-new]').forEach((b) => b.onclick = () => DS.searchCreate(b.dataset.new, S.search.q.trim()));
    };

    inp.addEventListener('input', () => {
      S.search.q = inp.value; S.search.sel = -1; S.search.shown = 50;
      S.search.pendingScroll = null;
      clearTimeout(DS._searchTimer);
      const mySeq = ++DS._seq;
      DS._searchTimer = setTimeout(() => { if (mySeq === DS._seq) paint(); }, 120);
    });

    inp.addEventListener('keydown', (e) => {
      /* U60: during Chinese IME composition Enter/Escape belong to the candidate
         window. Acting here would close search or open a row mid-word. */
      if (e.isComposing || e.keyCode === 229) return;
      if (e.key === 'Escape') { e.preventDefault(); DS.closeSearch(); return; }
      /* S34: keyboard actions only ever see the results of the CURRENT query. If
         the text changed and the debounce has not painted yet, paint synchronously
         first — never select from a stale flat list. */
      const syncFlat = () => {
        const q = S.search.q.trim();
        if (DS.searchPaintedQ !== q) paint(true);
      };
      if (e.key === 'ArrowDown') {
        e.preventDefault(); syncFlat();
        const list = DS.searchFlat || [];
        if (!list.length) { S.search.sel = -1; paintSel(); return; }
        const max = list.length - 1;
        S.search.sel = Math.min(max, S.search.sel + 1); paintSel();
      }
      if (e.key === 'ArrowUp') {
        e.preventDefault(); syncFlat();
        const list = DS.searchFlat || [];
        if (!list.length) { S.search.sel = -1; paintSel(); return; }
        S.search.sel = Math.max(0, S.search.sel - 1); paintSel();
      }
      if (e.key === 'Enter') {
        e.preventDefault();
        clearTimeout(DS._searchTimer);
        /* Enter during a pending debounce must not open a stale result */
        if (!S.search.q.trim()) { DS.searchFlat = []; S.search.sel = -1; paint(); paintSel(); return; }
        const mySeq = ++DS._seq;
        paint();
        if (S.search.sel < 0) return;
        const flat = DS.searchFlat || [];
        const it = flat[S.search.sel];
        if (it) DS.openSearchItem(it);
      }
    });

    const paintSel = () => document.querySelectorAll('[data-si]').forEach((b) => b.classList.toggle('on', +b.dataset.si === S.search.sel));

    /* initial state: honour a restored query, scroll and selection (H01) */
    if (S.search.q.trim()) paint(false);
    else {
      const c = container();
      const old = c.querySelector('.search-res');
      const tmp = document.createElement('div');
      tmp.innerHTML = DS.searchEmptyHTML();
      const fresh = tmp.firstElementChild;
      if (old) c.replaceChild(fresh, old); else c.appendChild(fresh);
      bindResults(fresh);
    }
    paintSel();

    const cls = root.querySelector('[data-sclose]');
    if (cls) cls.onclick = () => DS.closeSearch();
    const ovEl = root.querySelector('[data-searchov]');
    if (ovEl) ovEl.addEventListener('mousedown', (e) => { if (e.target === ovEl) DS.closeSearch(); });
  }
  DS.bindSearch = bindSearchHost;
  DS.bindMobileSearch = bindSearchHost;

  DS.searchOverlay = () => {
    const body = S.search.q.trim() ? DS.searchResultsHTML(DS.searchAll(S.search.q), S.search.q) : DS.searchEmptyHTML();
    if (DS.isMobile()) {
      return '<div class="m-app m-search-page"><div class="m-search">' +
        '<div class="m-search-top"><button class="iconbtn" type="button" data-sclose aria-label="关闭搜索">' + I('arrowL', 18) + '</button>' +
        '<div class="m-search-in">' + I('search', 14) + '<input id="search-input" placeholder="搜索待办、日程、标签" value="' + esc(S.search.q) + '" aria-label="搜索"></div></div>' +
        body + '</div></div>';
    }
    return '<div class="search-ov" data-searchov><div class="search-panel">' +
      '<div class="search-in">' + I('search', 16) + '<input id="search-input" placeholder="搜索待办、日程、标签、日历…" value="' + esc(S.search.q) + '" aria-label="搜索"><span class="kbd">Esc</span></div>' +
      body +
      '<div class="search-foot"><span class="tip">' + I('arrowR', 10) + ' 打开详情</span><span class="tip">Esc 关闭</span><span class="tip">⌘K 全局搜索</span><span class="sp"></span>' +
      '<span class="tip">' + (S.search.q ? '本地数据 · 实时过滤' : '输入即可搜索') + '</span></div></div></div>';
  };
})();

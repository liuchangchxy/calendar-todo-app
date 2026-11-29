/* DaySpark R9.1 · shell, routing, theme, keyboard. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ---------- theme ---------- */
  DS.applyTheme = function () {
    const dark = DS.isDark();
    document.documentElement.dataset.theme = dark ? 'dark' : 'light';
    const acc = DS.ACCENTS.find((a) => a.id === S.accent) || DS.ACCENTS[0];
    document.documentElement.style.setProperty('--accent', dark ? acc.dark : acc.light);
    document.documentElement.style.setProperty('--accent-h', dark ? shade(acc.dark, .1) : shade(acc.light, -.12));
    document.documentElement.style.setProperty('--accent-soft', mix(acc.light, dark ? '#1A1B18' : '#FFFFFF', dark ? .22 : .10));
    document.documentElement.style.setProperty('--accent-ink', dark ? '#1A120D' : '#FFFFFF');
    document.documentElement.style.setProperty('--nav-active', mix(acc.light, dark ? '#131311' : '#FCFCFA', dark ? .22 : .10));
  };
  function shade(hex, t) { return mix(hex, t < 0 ? '#000000' : '#FFFFFF', Math.abs(t)); }
  function mix(a, b, t) {
    const pa = [1, 3, 5].map((i) => parseInt(a.slice(i, i + 2), 16));
    const pb = [1, 3, 5].map((i) => parseInt(b.slice(i, i + 2), 16));
    return '#' + pa.map((v, i) => Math.round(v + (pb[i] - v) * t).toString(16).padStart(2, '0')).join('');
  }

  /* ---------- top bar ---------- */
  function topBar() {
    const inWorkspace = !S.settings.open && !S.accountOpen && !S.aiOpen;
    const navs = [['today', '今天'], ['todo', '待办'], ['calendar', '日历']];
    const acc = S.account;
    return '<div class="top"><div class="brand"><span class="mark">D</span>DaySpark</div>' +
      '<nav class="nav" aria-label="主导航">' + navs.map(([k, l]) =>
        '<button type="button" data-top="' + k + '"' + (inWorkspace && S.view === k ? ' class="on"' : '') + ' aria-current="' + (inWorkspace && S.view === k ? 'page' : 'false') + '">' + l + '</button>').join('') + '</nav>' +
      '<div class="top-act">' +
      '<button class="searchbtn" type="button" data-search>' + I('search', 12) + '搜索<span class="kbd">⌘K</span></button>' +
      (S.aiOn ? '<button class="ai-btn" type="button" data-aipage><span class="spark">' + I('spark', 12) + '</span>AI</button>' : '') +
      '<span class="clock" data-clock>' + U.clock(U.nowMin()) + '</span>' +
      '<span class="syncdot' + (S.account.loggedIn && S.sync.state === 'synced' ? '' : ' off') + '" title="' + (S.account.loggedIn ? esc(S.sync.state === 'synced' ? '已同步' : '同步中') : '仅本机') + '"></span>' +
      '<button class="avatar' + (S.accountOpen ? ' on' : '') + '" type="button" data-account aria-label="账号与同步">' + (acc.loggedIn ? esc((acc.email[0] || 'D').toUpperCase()) : '?') + '</button>' +
      '<button class="iconbtn" type="button" data-theme aria-label="切换深浅主题">' + I(DS.isDark() ? 'sun' : 'moon', 14) + '</button>' +
      '</div></div>';
  }

  /* ---------- desktop workspace ---------- */
  function workspace() {
    if (S.settings.open) return DS.settingsView();
    if (S.accountOpen) return DS.accountView();
    if (S.aiOpen) return DS.aiView();
    if (S.view === 'todo') return DS.todoDesktop();
    if (S.view === 'calendar') return DS.calendarDesktop();
    return DS.todayDesktop();
  }

  function bindWorkspace(root) {
    if (S.settings.open) return DS.bindSettings(root);
    if (S.accountOpen) return DS.bindAccount(root);
    if (S.aiOpen) return DS.bindAI(root);
    if (S.view === 'todo') return DS.bindTodo(root);
    if (S.view === 'calendar') return DS.bindCalendar(root);
    return DS.bindToday(root);
  }

  /* ---------- render ---------- */
  let mountedOnce = false;
  DS.onRender(() => {
    DS.applyTheme();
    document.getElementById('searchhost').innerHTML = '';
    const mobile = DS.isMobile();
    document.body.style.overflow = 'hidden';
    if (mobile) {
      const app = document.getElementById('app');
      app.innerHTML = DS.mobileRoot();
      DS.bindMobileRoot(app);
    } else {
      const app = document.getElementById('app');
      app.innerHTML = topBar() + '<div class="pager">' + workspace() + '</div>';
      DS.bindTop(app);
      bindWorkspace(app);
      document.getElementById('toasts').style.bottom = '26px';
    }
    if (S.search.open) {
      const host = document.getElementById('searchhost');
      host.innerHTML = DS.searchOverlay();
      setTimeout(bindSearchHost, 10);
    }
    mountedOnce = true;
    updateToastPosition();
  });

  function bindSearchHost() {
    const inp = document.getElementById('search-input');
    if (!inp) return;
    const panel = document.querySelector('.search-panel') || document.querySelector('.m-search');
    inp.focus();
    clearTimeout(DS._searchTimer);
    DS._seq = DS._seq || 0;
    const paint = (keepScroll) => {
      const q = S.search.q.trim();
      const res = DS.searchAll(q);
      const container = document.querySelector('.search-panel') || document.querySelector('.m-search');
      if (!container) return;
      const old = container.querySelector('.search-res');
      const keepTop = keepScroll && old ? old.scrollTop : 0;
      const tmp = document.createElement('div');
      tmp.innerHTML = q ? DS.searchResultsHTML(res, q) : DS.searchEmptyHTML();
      const fresh = tmp.firstElementChild;
      if (old) container.replaceChild(fresh, old);
      // new→old→results may leave a second empty-state block
      container.querySelectorAll('.search-res').forEach((el, i) => { if (i > 0) el.remove(); });
      if (keepTop) fresh.scrollTop = keepTop;
      S.searchFlat = res.todos.concat(res.events);
      bindResultClicks();
      const more = fresh.querySelector('[data-more-search]');
      if (more) more.onclick = () => { S.search.shown = (S.search.shown || 8) + 8; paint(true); };
      fresh.addEventListener('scroll', () => {
        if (fresh.scrollTop + fresh.clientHeight < fresh.scrollHeight - 32) return;
        if ((S.search.shown || 8) >= (S.searchFlat || []).length) return;
        S.search.shown = (S.search.shown || 8) + 8;
        paint(true);
      });
    };
    inp.addEventListener('input', () => {
      S.search.q = inp.value; S.search.sel = -1; S.search.shown = 8;
      inp.setAttribute('aria-label', '搜索');
      clearTimeout(DS._searchTimer);
      const mySeq = ++DS._seq;
      DS._searchTimer = setTimeout(() => {
        if (mySeq !== DS._seq) return;
        paint();
      }, 150);
    });
    inp.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') { e.preventDefault(); DS.closeSearch(); return; }
      const flat = S.searchFlat || [];
      const shownMax = Math.min(flat.length, S.search.shown || 8) - 1;
      if (e.key === 'ArrowDown') { e.preventDefault(); S.search.sel = Math.min(shownMax, S.search.sel + 1); paintSel(); }
      if (e.key === 'ArrowUp') { e.preventDefault(); S.search.sel = Math.max(0, S.search.sel - 1); paintSel(); }
      if (e.key === 'Enter') {
        if (S.search.sel >= 0 && S.search.sel <= shownMax && flat[S.search.sel]) { e.preventDefault(); openSearchItem(flat[S.search.sel]); }
        else if (flat.length) { e.preventDefault(); openSearchItem(flat[0]); }
      }
    });
    function paintSel() { document.querySelectorAll('[data-si]').forEach((b) => b.classList.toggle('on', +b.dataset.si === S.search.sel)); }
    const cls = document.querySelector('[data-sclose]');
    if (cls) cls.onclick = () => DS.closeSearch();
    const ovEl = document.querySelector('[data-searchov]');
    if (ovEl) ovEl.addEventListener('mousedown', (e) => { if (e.target === ovEl) DS.closeSearch(); });
    bindResultClicks();
    paintSel();
  }

  function bindResultClicks() {
    document.querySelectorAll('[data-si]').forEach((b) => b.onclick = () => {
      const it = (S.searchFlat || [])[+b.dataset.si]; if (it) openSearchItem(it);
    });
    document.querySelectorAll('[data-new]').forEach((b) => b.onclick = () => {
      const k = b.dataset.new;
      const q = S.search.q.trim();
      S.searchReturn = { q, open: true };
      DS.closeSearch();
      const draft = DS.newDraft(k, 'search');
      draft.title = q; draft.open = true;
      S.searchReturn = { q, open: true };
      if (k === 'event') { draft.event.date = S.browse; draft.event.start = '09:00'; draft.event.end = '10:00'; }
      S.composer = draft;
      DS.render();
      const el = document.getElementById('cmp-input');
      if (el) { el.focus(); const n = el.value.length; try { el.setSelectionRange(n, n); } catch (e) {} }
    });
  }

  function openSearchItem(it) {
    S.searchReturn = { q: S.search.q, scroll: (document.getElementById('search-res') || {}).scrollTop || 0, sel: S.search.sel, shown: S.search.shown || 8, open: true };
    DS.closeSearch(true);
    if (it.kind === 'todo') DS.openTodoDetail(it.id, it.obj.repeat && it.obj.repeat !== 'none' ? U.TODAY : null);
    else DS.openEventDetail(it.id, it.obj.start.slice(0, 10));
  }

  /* ---------- top bar binding ---------- */
  DS.bindTop = function (root) {
    root.querySelectorAll('[data-top]').forEach((b) => b.onclick = () => {
      S.view = b.dataset.top; S.settings.open = false; S.accountOpen = false; S.aiOpen = false; S.detail = null; S.searchReturn = null;
      S.mobileTab = b.dataset.top;
      DS.persist(); DS.render();
    });
    root.querySelectorAll('[data-search]').forEach((b) => b.onclick = () => DS.openSearch());
    root.querySelectorAll('[data-aipage]').forEach((b) => b.onclick = () => {
      S.aiOpen = true; S.settings.open = false; S.accountOpen = false; S.detail = null;
      if (DS.isMobile()) S.mobileStack.push({ kind: 'ai' });
      DS.render();
    });
    root.querySelectorAll('[data-account]').forEach((b) => b.onclick = () => {
      S.accountOpen = true; S.settings.open = false; S.aiOpen = false; S.detail = null;
      if (DS.isMobile()) S.mobileStack.push({ kind: 'account' });
      DS.render();
    });
    root.querySelectorAll('[data-theme]').forEach((b) => b.onclick = () => {
      const dark = DS.isDark();
      S.theme = dark ? 'light' : 'dark';
      DS.applyTheme(); DS.persist(); DS.render();
    });
    startClock();
  };

  let clockTimer = null;
  function startClock() {
    clearInterval(clockTimer);
    clockTimer = setInterval(() => {
      const el = document.querySelector('[data-clock]');
      if (el) el.textContent = U.clock(U.nowMin());
    }, 20000);
  }

  function updateToastPosition() {
    const t = document.getElementById('toasts');
    if (!t) return;
    if (DS.isMobile()) t.style.display = 'none'; else t.style.display = '';
  }

  /* ---------- global keyboard ---------- */
  document.addEventListener('keydown', (e) => {
    const typing = /input|textarea|select/i.test((e.target && e.target.tagName) || '') || (e.target && e.target.isContentEditable);
    const overlayOpen = !!document.querySelector('.scrim') || S.search.open;
    if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
      e.preventDefault();
      if (S.search.open) DS.closeSearch(); else DS.openSearch();
      return;
    }
    if (e.key === 'Escape') {
      if (S.search.open) { DS.closeSearch(); return; }
      if (S.detail) { DS.closeDetail(); return; }
      if (S.overlay) { DS.closeOverlay(); DS.render(); return; }
      if (S.composer && S.composer.open !== false) { S.composer.open = false; DS.render(); return; }
      return;
    }
    if (typing || overlayOpen) return;
    if (e.key === 'n' || e.key === 'N') {
      const origin = S.view === 'calendar' ? 'calendar' : S.view === 'todo' ? 'todo' : 'today';
      if (DS.isMobile()) DS.openMobileComposer(origin); else DS.openComposer(origin === 'calendar' ? 'event' : 'todo', origin);
    }
    if (e.key === 'e' || e.key === 'E') {
      if (DS.isMobile()) return;
      DS.openComposer('event', 'calendar');
    }
  });

  /* ---------- boot ---------- */
  DS.applyTheme();
  DS.render();
  const mq = window.matchMedia ? window.matchMedia('(prefers-color-scheme: dark)') : null;
  if (mq && mq.addEventListener) mq.addEventListener('change', () => { if (S.theme === 'system') DS.render(); });
  window.addEventListener('resize', () => {
    const mode = DS.isMobile() ? 'm' : 'd';
    if (DS._mode !== mode) { DS._mode = mode; DS.render(); }
    else if (!S.search.open && !S.overlay) DS.render();
  });
})();

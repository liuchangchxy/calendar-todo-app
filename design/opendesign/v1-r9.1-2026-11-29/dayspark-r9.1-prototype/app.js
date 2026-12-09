/* DaySpark R9.1 · shell — top bar, routing, theme, search host, clock, keyboard. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ---------- theme ---------- */
  function shade(hex, t) { return mix(hex, t < 0 ? '#000000' : '#FFFFFF', Math.abs(t)); }
  function mix(a, b, t) {
    const pa = [1, 3, 5].map((i) => parseInt(a.slice(i, i + 2), 16));
    const pb = [1, 3, 5].map((i) => parseInt(b.slice(i, i + 2), 16));
    return '#' + pa.map((v, i) => Math.round(v + (pb[i] - v) * t).toString(16).padStart(2, '0')).join('');
  }
  DS.applyTheme = function () {
    const dark = DS.isDark();
    document.documentElement.dataset.theme = dark ? 'dark' : 'light';
    const acc = DS.ACCENTS.find((a) => a.id === S.accent) || DS.ACCENTS[0];
    document.documentElement.style.setProperty('--accent', dark ? acc.dark : acc.light);
    document.documentElement.style.setProperty('--accent-h', shade(dark ? acc.dark : acc.light, dark ? .1 : -.12));
    document.documentElement.style.setProperty('--accent-soft', mix(acc.light, dark ? '#1A1B18' : '#FFFFFF', dark ? .82 : .92));
    document.documentElement.style.setProperty('--accent-ink', dark ? '#1A120D' : '#FFFFFF');
    document.documentElement.style.setProperty('--nav-active', mix(acc.light, dark ? '#131311' : '#FCFCFA', dark ? .78 : .92));
  };

  /* ---------- navigation highlight (frozen rule) ----------
     Only a real workspace surfaces Today/Todo/Calendar highlight. Search, Settings,
     Account and AI are auxiliary surfaces: no workspace stays "selected". */
  DS.navState = function () {
    const aux = S.search.open || S.settings.open || S.accountOpen || S.aiOpen || S.aux;
    return { workspace: aux ? null : S.view, inDetail: !!S.detail, mobileTab: S.mobTab };
  };

  /* ---------- top bar ---------- */
  function topBar() {
    const nav = DS.navState();
    const navs = [['today', '今天'], ['todo', '待办'], ['calendar', '日历']];
    const acc = S.account;
    return '<div class="top"><div class="brand"><span class="mark">D</span>DaySpark</div>' +
      '<nav class="nav" aria-label="主导航">' + navs.map(([k, l]) =>
        '<button type="button" data-top="' + k + '"' + (nav.workspace === k ? ' class="on" aria-current="page"' : ' aria-current="false"') + '>' + l + '</button>').join('') + '</nav>' +
      '<div class="top-act">' +
      '<button class="searchbtn" type="button" data-search aria-label="搜索">' + I('search', 12) + '搜索<span class="kbd">⌘K</span></button>' +
      (S.aiOn ? '<button class="ai-btn" type="button" data-aipage aria-label="AI 助手"><span class="spark">' + I('spark', 12) + '</span>AI</button>' : '') +
      '<span class="clock" data-clock>' + U.clock(U.nowMin()) + '</span>' +
      '<span class="syncdot' + (S.account.loggedIn && S.sync.state === 'synced' ? '' : ' off') + '" title="' + (S.account.loggedIn ? esc(S.sync.state === 'synced' ? '已同步' : '同步中') : '仅本机') + '"></span>' +
      '<button class="avatar' + (S.accountOpen ? ' on' : '') + '" type="button" data-account aria-label="账号与同步">' + (acc.loggedIn ? esc((acc.email[0] || 'D').toUpperCase()) : '?') + '</button>' +
      '<button class="iconbtn" type="button" data-settings aria-label="设置">' + I('settings', 15) + '</button>' +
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
  DS.onRender(() => {
    DS.applyTheme();
    const mobile = DS.isMobile();
    const app = document.getElementById('app');
    const host = document.getElementById('searchhost');
    if (host) host.innerHTML = '';
    document.body.classList.toggle('mode-mobile', mobile);
    if (mobile) {
      app.innerHTML = DS.mobileRoot();
      DS.bindMobileRoot(app);
    } else {
      app.innerHTML = topBar() + '<div class="pager">' + workspace() + '</div>';
      DS.bindTop(app);
      bindWorkspace(app);
    }
    if (S.search.open && !mobile) {
      if (host) {
        host.innerHTML = DS.searchOverlay();
        DS.bindSearch(host);
      }
    }
    refreshClock();
  });

  /* ---------- top bar binding ---------- */
  DS.bindTop = function (root) {
    root.querySelectorAll('[data-top]').forEach((b) => b.onclick = () => {
      const v = b.dataset.top;
      DS.captureScroll();
      S.view = v; S.settings.open = false; S.accountOpen = false; S.aiOpen = false;
      S.aux = null; S.detail = null; S.searchReturn = null;
      if (v === 'todo') S.todoMode = S.todoMode || 'all';
      DS.persist(); DS.restoreScroll(S.scroll); DS.render();
    });
    root.querySelectorAll('[data-search]').forEach((b) => b.onclick = () => DS.openSearch());
    root.querySelectorAll('[data-settings]').forEach((b) => b.onclick = () => DS.openAux('settings'));
    root.querySelectorAll('[data-aipage]').forEach((b) => b.onclick = () => DS.openAux('ai'));
    root.querySelectorAll('[data-account]').forEach((b) => b.onclick = () => DS.openAux('account'));
    root.querySelectorAll('[data-theme]').forEach((b) => b.onclick = () => {
      S.theme = DS.isDark() ? 'light' : 'dark';
      DS.applyTheme(); DS.persist(); DS.render();
    });
  };

  /* ---------- clock / Now refresh / midnight rollover ----------
     B07: the app must not keep a stale Today after midnight, and "now" content
     must refresh rather than freeze at load time. */
  let lastMinute = -1;
  function refreshClock() {
    const txt = U.clock(U.nowMin());
    document.querySelectorAll('[data-clock]').forEach((el) => { if (el.textContent !== txt) el.textContent = txt; });
  }
  DS.refreshNow = refreshClock;

  function dateChanged() {
    const t = U.TODAY;
    if (S.todayKey === t) return false;
    const wasToday = S.browse === S.todayKey;
    S.todayKey = t;
    if (wasToday) S.browse = t;
    if (S.mobRail && S.mobRail <= S.todayKey) S.mobRail = U.addD(t, -1);
    return true;
  }

  function idle() {
    const typing = document.activeElement && /input|textarea|select/i.test(document.activeElement.tagName || '');
    /* U110/U111/U113: on mobile a detail is a page on the stack, not S.detail.
       A midnight or timer repaint must not rebuild a sub-page the user is
       reading/editing — but the root list itself is idle and may repaint. */
    const mobilePage = DS.isMobile() && (S.mobStack || []).some((p) => p && /-detail$/.test(p.kind || ''));
    return !S.search.open && !S.aux && !S.overlay && !S.detail && !mobilePage && !(S.composer && S.composer.open !== false) && !typing;
  }
  DS.isIdle = idle;

  /* R21: current/next items must roll over at the minute boundary, not every five
     minutes — but never re-render under the user's cursor or inside an editor. */
  let lastNowMin = -1;
  function tick() {
    const minute = Math.floor(Date.now() / 60000);
    const rolled = dateChanged();
    if (rolled) {
      /* U57: the date has advanced, but a full re-render would destroy an open
         detail/editor and any uncommitted text in it. Defer the repaint until the
         user is idle; the clock and the date model are already correct. */
      if (idle()) { DS.captureScroll(); DS.restoreScroll(S.scroll); DS.render(); return; }
      S.pendingRollover = true;
      refreshClock();
      return;
    }
    if (S.pendingRollover && idle()) {
      S.pendingRollover = false;
      DS.captureScroll(); DS.restoreScroll(S.scroll); DS.render(); return;
    }
    /* U132: the 5s row sweep was deferred while editing; repaint once it is safe */
    if (S.recentDoneExpired && idle()) {
      S.recentDoneExpired = false;
      S.recentDone = (S.recentDone || []).filter((r) => Date.now() - r.at < DS.RECENT_MS);
      DS.render(); return;
    }
    refreshClock();
    const now = U.nowMin();
    const boundary = now !== lastNowMin && (now % 5 === 0);
    if (boundary && minute !== lastMinute) lastMinute = minute;
    /* roll over when an item starts OR when the running one ends at this minute,
       so the Now card moves to the next item exactly on the boundary */
    const endOf = (a) => {
      if (a.kind === 'event') return a.seg ? a.seg.endMin : (U.mins(a.allDay ? '24:00' : a.ev.end.slice(11, 16)));
      /* U56: use the clipped segment on THIS day. A 23:00–次日01:03 plan ends at
         24:00 here and at 01:03 on the next day; raw clocks alone would look like a
         same-day 01:03 and never roll over. */
      if (a.kind === 'alloc') return a.seg ? a.seg.eMin : (U.mins(a.alloc.end) <= U.mins(a.alloc.start) ? 1440 : U.mins(a.alloc.end));
      return U.mins(a.at);
    };
    const dueForRollover = lastNowMin >= 0 && now !== lastNowMin && idle() &&
      DS.agenda(U.TODAY).some((a) => U.mins(a.at) === now || endOf(a) === now);
    if ((boundary || dueForRollover) && idle()) {
      lastNowMin = now;
      if (DS.isMobile()) { if (S.mobTab === 'today' && !S.mobStack.length) DS.render(); }
      else if (S.view === 'today') { DS.captureScroll(); DS.restoreScroll(S.scroll); DS.render(); }
    } else if (lastNowMin < 0) lastNowMin = now;
  }

  /* ---------- global keyboard ---------- */
  document.addEventListener('keydown', (e) => {
    const typing = /input|textarea|select/i.test((e.target && e.target.tagName) || '') || (e.target && e.target.isContentEditable);
    const overlayOpen = !!document.querySelector('.scrim') || !!S.overlay;
    const composerOpen = !!(S.composer && S.composer.open !== false);
    if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
      e.preventDefault();
      /* U72: an open editor/dialog owns the keyboard. Opening Search underneath it
         would create a hidden interactive layer. */
      if (overlayOpen || composerOpen) return;
      if (S.search.open) DS.closeSearch(); else DS.openSearch();
      return;
    }
    if (e.key === 'Escape') {
      if (e.isComposing || e.keyCode === 229) return;
      if (S.overlay) { DS.closeOverlay(); return; }
      if (S.search.open) { DS.closeSearch(); return; }
      if (DS.isMobile() && S.mobStack.length) { DS.popMobile(); return; }
      if (S.detail) { DS.closeDetail(); return; }
      if (S.settings.open || S.accountOpen || S.aiOpen) { DS.closeAux(); return; }
      if (composerOpen) { DS.closeComposer(); return; }
      return;
    }
    if (typing || overlayOpen || S.search.open || composerOpen) return;
    /* S65: shortcuts act only in a real workspace. Settings / Account / AI are
       auxiliary surfaces — N/E there would create a draft nobody can see. */
    if (S.settings.open || S.accountOpen || S.aiOpen || S.aux) return;
    /* U70: the visible workspace decides. On mobile that is S.mobTab, never the
       desktop S.view left over from before the breakpoint. A deep mobile page or the
       "me" hub has no workspace to create into. */
    if (DS.isMobile()) {
      const top = S.mobStack.length ? S.mobStack[S.mobStack.length - 1] : null;
      if (S.mobTab === 'me' || (top && top.kind !== 'root')) return;
    }
    const tab = DS.isMobile() ? S.mobTab : S.view;
    const origin = tab === 'calendar' ? 'calendar' : tab === 'todo' ? 'todo' : 'today';
    if (e.key === 'n' || e.key === 'N') {
      DS.openComposer(origin === 'calendar' ? 'event' : 'todo', origin);
    }
    if (e.key === 'e' || e.key === 'E') {
      if (DS.isMobile()) return;
      DS.openComposer('event', 'calendar');
    }
  });

  /* ---------- boot ---------- */
  DS._tickOnce = tick; /* test hook: drive the real boundary logic, no duplicate timer */
  DS.onStorageError = () => {
    DS.toast('本地存储写入失败：本次修改只保留在当前页面，刷新会丢失。请检查浏览器存储权限或空间。', null, null, { ttl: 7000 });
  };
  DS.applyTheme();
  DS.render();
  setInterval(tick, 20000);
  const mq = window.matchMedia ? window.matchMedia('(prefers-color-scheme: dark)') : null;
  if (mq && mq.addEventListener) mq.addEventListener('change', () => { if (S.theme === 'system') DS.render(); });
  let lastW = window.innerWidth;
  DS._mode = DS.isMobile() ? 'm' : 'd';
  /* S62/U67/U68/U69: crossing the mobile boundary must carry the current workspace,
     the open object/instance, the closed-detail state and the draft across — in both
     directions. Mobile navigation owns the truth while mobile; desktop navigation
     owns it while desktop. */
  function syncDetailAcrossModes(wasMobile) {
    const nowMobile = DS.isMobile();
    if (wasMobile === nowMobile) return;
    if (nowMobile) {
      const tab = S.view === 'todo' || S.view === 'calendar' ? S.view : 'today';
      S.mobTab = tab;
      S.mobStack = [];
      const detail = S.detail;
      if (detail) {
        S.mobStack.push({ kind: 'root', tab });
        /* U80: the desktop detail carries its whole parent chain in `trail`. Mobile
           navigation is a stack, so every level must be pushed — otherwise a
           parent→child→grandchild chain collapses to one page and Back loses the
           middle levels after a breakpoint round trip. */
        (detail.trail || []).forEach((p) => {
          S.mobStack.push({ kind: p.kind + '-detail', id: p.id, date: p.date || null });
        });
        S.mobStack.push({ kind: detail.kind + '-detail', id: detail.id, date: detail.date || null, allocId: detail.allocId || null });
      }
      if (S.settings.open) S.mobStack.push({ kind: 'settings' });
      else if (S.accountOpen) S.mobStack.push({ kind: 'account' });
      else if (S.aiOpen) S.mobStack.push({ kind: 'ai' });
      /* the mobile stack now owns this navigation; do not leave a desktop copy that
         could revive after the stack is cleared */
      S.detail = null;
    } else {
      const stack = S.mobStack || [];
      const top = stack[stack.length - 1];
      const root = stack[0];
      const details = stack.filter((p) => /-detail$/.test(p.kind));
      const detailTop = details[details.length - 1];
      if (detailTop) {
        S.detail = {
          kind: detailTop.kind.replace('-detail', ''), id: detailTop.id, date: detailTop.date || null,
          allocId: detailTop.allocId || null,
          trail: details.slice(0, -1).map((p) => ({ kind: p.kind.replace('-detail', ''), id: p.id, date: p.date || null })),
          from: { view: (root && root.tab) || S.view, browse: S.browse, todoMode: S.todoMode },
        };
      } else {
        S.detail = null;
      }
      const tab = (root && root.tab) || S.mobTab;
      if (tab === 'today' || tab === 'todo' || tab === 'calendar') S.view = tab;
      /* auxiliary pages: only the one still on top stays open on desktop */
      S.settings.open = !!(top && top.kind === 'settings');
      S.accountOpen = !!(top && top.kind === 'account');
      S.aiOpen = !!(top && top.kind === 'ai');
      S.aux = S.settings.open ? 'settings' : S.accountOpen ? 'account' : S.aiOpen ? 'ai' : null;
      S.mobStack = [];
    }
  }

  function syncSurfaceAcrossModes(wasMobile) {
    const nowMobile = DS.isMobile();
    if (wasMobile === nowMobile) return;
    if (!nowMobile) {
      /* the mobile draft sheet lives in the layer; remove only that surface, never a
         dialog that happens to be open above it */
      const l = document.getElementById('layer');
      const sheet = l && l.querySelector('.msheet-host');
      if (sheet) {
        const sc = sheet.previousElementSibling;
        if (sc && sc.classList.contains('scrim')) sc.remove();
        sheet.remove();
      }
    }
    syncDetailAcrossModes(wasMobile);
    if (S.composer && S.composer.open !== false && S.composer.origin && ['today', 'todo', 'calendar'].indexOf(S.composer.origin) >= 0) {
      if (nowMobile) { S.mobTab = S.composer.origin; S.mobStack = []; }
      else S.view = S.composer.origin;
    }
  }

  window.addEventListener('resize', () => {
    const mode = DS.isMobile() ? 'm' : 'd';
    const w = window.innerWidth;
    if (DS._mode === mode && Math.abs(w - lastW) <= 1) return;
    const wasMobile = DS._mode === 'm';
    lastW = w; DS._mode = mode;
    const crossed = wasMobile !== DS.isMobile();
    if (crossed) syncSurfaceAcrossModes(wasMobile);
    /* U69: a breakpoint crossed while Search/a dialog is open still re-renders the
       page underneath. The layer keeps its surface; Search is re-bound in the new
       mode. Same-mode resizes keep the old restraint. */
    if (crossed || (!S.search.open && !S.overlay)) DS.render();
    if (crossed && DS.isMobile() && S.composer && S.composer.open !== false && !S.overlay && !S.search.open) {
      setTimeout(() => {
        if (DS.isMobile() && S.composer && S.composer.open !== false && !S.overlay) DS.openMobileComposer(S.composer);
      }, 0);
    }
  });
})();

/* DaySpark R9.1 · base UI — icons, surfaces, overlay lifecycle, undo. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;

  /* ---------------- icons (line only, never emoji) ---------------- */
  const P = {
    plus: '<path d="M7 2.6v8.8M2.6 7h8.8"/>',
    x: '<path d="M3.2 3.2l7.6 7.6M10.8 3.2L3.2 10.8"/>',
    check: '<path d="M2.6 7.4l3 3 5.8-6.8"/>',
    chevL: '<path d="M9 2.6L3.8 7.6 9 12.2"/>',
    chevR: '<path d="M5 2.6l5.2 5-5.2 4.6"/>',
    chevD: '<path d="M2.6 5l4.4 4.4L11.4 5"/>',
    arrowL: '<path d="M12 7H2.6M6.4 3.2L2.6 7l3.8 3.8"/>',
    arrowR: '<path d="M2 7h9.4M7.6 3.2L11.4 7l-3.8 3.8"/>',
    search: '<circle cx="6.2" cy="6.2" r="3.6"/><path d="M8.9 8.9l3 3"/>',
    sun: '<circle cx="7" cy="7" r="2.9"/><path d="M7 1.2v1.6M7 11.2v1.6M1.2 7h1.6M11.2 7h1.6M2.9 2.9l1.1 1.1M10 10l1.1 1.1M11.1 2.9L10 4M4 10L2.9 11.1"/>',
    moon: '<path d="M11.6 8.6A4.9 4.9 0 0 1 5.4 2.4a4.9 4.9 0 0 0 6.2 6.2z"/>',
    calendar: '<rect x="2" y="3.2" width="10" height="8.6" rx="1.4"/><path d="M2 5.8h10M4.8 1.8v2.2M9.2 1.8v2.2"/>',
    calendarPlus: '<rect x="2" y="3.2" width="10" height="8.6" rx="1.4"/><path d="M2 5.8h10M4.8 1.8v2.2M9.2 1.8v2.2M7 7.4v3.2M5.4 9h3.2"/>',
    list: '<path d="M3 3.4h8M3 7h8M3 10.6h8"/>',
    listCheck: '<path d="M2.4 3.2h.1M2.4 7h.1M2.4 10.8h.1M5.4 3.2h6.2M5.4 7h6.2M5.4 10.8h6.2"/>',
    user: '<circle cx="7" cy="4.4" r="2.4"/><path d="M2.6 12.2c.5-2.4 2.2-3.6 4.4-3.6s3.9 1.2 4.4 3.6"/>',
    clock: '<circle cx="7" cy="7" r="5"/><path d="M7 4v3.2l2.1 1.4"/>',
    tag: '<path d="M2.4 7.6V3.4c0-.6.4-1 1-1h4.2l4 4a1.2 1.2 0 0 1 0 1.7l-3.4 3.4a1.2 1.2 0 0 1-1.7 0l-4.1-3.9z"/><circle cx="4.9" cy="4.9" r=".8"/>',
    folder: '<path d="M2 4.4c0-.7.5-1.2 1.2-1.2h2.6l1.2 1.4h4.8c.7 0 1.2.5 1.2 1.2v4.6c0 .7-.5 1.2-1.2 1.2H3.2c-.7 0-1.2-.5-1.2-1.2z"/>',
    bell: '<path d="M3.6 9.6V6.4a3.4 3.4 0 0 1 6.8 0v3.2l1 1.4H2.6z"/><path d="M5.8 11.4a1.3 1.3 0 0 0 2.4 0"/>',
    trash: '<path d="M2.6 4h8.8M5 4V2.6h4V4M3.4 4l.6 7.4h6l.6-7.4M5.6 6.4v3.2M8.4 6.4v3.2"/>',
    dots: '<circle cx="3" cy="7" r="1"/><circle cx="7" cy="7" r="1"/><circle cx="11" cy="7" r="1"/>',
    grip: '<path d="M2.6 4h.1M2.6 7h.1M2.6 10h.1M5.6 4h.1M5.6 7h.1M5.6 10h.1"/>',
    attach: '<path d="M9.8 6.6l-3.6 3.6a2.2 2.2 0 0 1-3.1-3.1l4-4a1.6 1.6 0 0 1 2.3 2.3l-3.9 3.9"/>',
    spark: '<path d="M7 1.6l2.5 6.8 3.5 2.1-3.5 2.1L7 12.4 4.5 12.6 1 10.5l2.5-2.1z"/>',
    filter: '<path d="M2.2 3.4h9.6L8 7.6v3.6l-2 1V7.6z"/>',
    arrange: '<rect x="2" y="2.6" width="10" height="8.8" rx="1.4"/><path d="M4.4 5.6h5.2M4.4 8.4h3"/>',
    edit: '<path d="M8.8 2.6l2.6 2.6-6.6 6.6H2.2v-2.6z"/><path d="M7.4 4l2.6 2.6"/>',
    cloud: '<path d="M4.2 10.6h5.6a2.2 2.2 0 0 0 .3-4.4 3.2 3.2 0 0 0-6.1-.5 2.5 2.5 0 0 0 .2 4.9z"/>',
    cloudOff: '<path d="M4.2 10.6h5.6a2.2 2.2 0 0 0 .3-4.4 3.2 3.2 0 0 0-6.1-.5 2.5 2.5 0 0 0 .2 4.9z"/><path d="M9.6 2.4L3 11.6"/>',
    download: '<path d="M7 2v7M4 6.4l3 3 3-3M2.2 11.6h9.6"/>',
    upload: '<path d="M7 9V2M4 4.6l3-3 3 3M2.2 11.6h9.6"/>',
    info: '<circle cx="7" cy="7" r="5"/><path d="M7 6.2v3.4M7 4.3h.1"/>',
    alert: '<path d="M7 1.8l5.4 9.6H1.6z"/><path d="M7 5.6v3M7 9.8h.1"/>',
    file: '<path d="M8.2 1.8H3.4v10.4h7.2V4.4z"/><path d="M8 1.9v2.6h2.6"/>',
    refresh: '<path d="M11.4 7a4.4 4.4 0 1 1-1.4-3.3"/><path d="M11.6 2v2.4h-2.4"/>',
    logout: '<path d="M5.6 3.2H3.2v7.6h2.4M9 4.8l2.2 2.2-2.2 2.2M11 7H6"/>',
    shield: '<path d="M7 1.8l4.4 1.6v3.9c0 2.6-1.8 4.4-4.4 5.2-2.6-.8-4.4-2.6-4.4-5.2V3.4z"/>',
    flip: '<path d="M4 2.6l2.4 4.4H1.6zM10 11.4L7.6 7h4.8z"/>',
    clockPlus: '<circle cx="7" cy="7" r="5"/><path d="M7 4.4v4.2M5 6.5H9"/>',
    bellOff: '<path d="M3.6 9.6V6.4a3.4 3.4 0 0 1 6.8 0v3.2l1 1.4H2.6z"/><path d="M5.8 11.4a1.3 1.3 0 0 0 2.4 0M9.8 2.2L3.4 11.2"/>',
    home: '<path d="M2.4 6.6L7 2.4l4.6 4.2v5.2c0 .4-.3.7-.7.7H3.1c-.4 0-.7-.3-.7-.7z"/><path d="M5.4 12.3V8.2h3.2v4.1"/>',
    settings: '<circle cx="7" cy="7" r="2.1"/><path d="M7 1.6v1.6M7 10.8v1.6M1.6 7h1.6M10.8 7h1.6M3.2 3.2l1.1 1.1M9.7 9.7l1.1 1.1M10.8 3.2L9.7 4.3M4.3 9.7L3.2 10.8"/>',
    layers: '<path d="M7 1.8l5.2 2.4L7 6.6 1.8 4.2zM1.8 7.2L7 9.6l5.2-2.4M1.8 10L7 12.4l5.2-2.4"/>',
    repeat: '<path d="M11.6 6A4.6 4.6 0 0 0 3 4.6M2.4 8a4.6 4.6 0 0 0 8.6 1.4"/><path d="M11.8 2.4v3h-3M2.2 11.6v-3h3"/>',
    pin: '<path d="M7 12.4s3.6-4 3.6-6.6a3.6 3.6 0 0 0-7.2 0c0 2.6 3.6 6.6 3.6 6.6z"/><circle cx="7" cy="5.6" r="1.3"/>',
    note: '<rect x="2.2" y="2.4" width="9.6" height="9.2" rx="1.2"/><path d="M4.4 5.4h4.6M4.4 8h5.8M4.4 10.2h3"/>',
    squareCheck: '<rect x="2.2" y="2.2" width="9.6" height="9.6" rx="1.6"/><path d="M4.6 7.2l1.8 1.8 3.3-3.8"/>',
    external: '<path d="M8 2h4v4M11.6 2.4L6.6 7.4M10 8v3.4a1 1 0 0 1-1 1H3a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1h2.6"/>',
    lock: '<rect x="3.2" y="6.2" width="7.6" height="6" rx="1"/><path d="M5.2 6.2V4.6a1.8 1.8 0 0 1 3.6 0v1.6"/>',
    archive: '<rect x="2" y="2.6" width="10" height="3" rx="1"/><path d="M2.8 5.6v5.4c0 .6.4 1 1 1h6.4c.6 0 1-.4 1-1V5.6M5.4 7.8h3.2"/>',
    grid: '<rect x="2" y="2" width="4.4" height="4.4" rx=".8"/><rect x="7.6" y="2" width="4.4" height="4.4" rx=".8"/><rect x="2" y="7.6" width="4.4" height="4.4" rx=".8"/><rect x="7.6" y="7.6" width="4.4" height="4.4" rx=".8"/>',
    circle: '<circle cx="7" cy="7" r="4.6"/>',
    move: '<path d="M7 1.6v10.8M1.6 7h10.8M7 1.6l-1.6 1.8M7 1.6l1.6 1.8M7 12.4l-1.6-1.8M7 12.4l1.6-1.8M1.6 7l1.8-1.6M1.6 7l1.8 1.6M12.4 7l-1.8-1.6M12.4 7l-1.8 1.6"/>',
  };
  DS.icon = function (name, size) {
    const s = size ? '--s:' + size + 'px' : '';
    return '<svg class="i" viewBox="0 0 14 14" aria-hidden="true" style="' + s + '">' + (P[name] || P.info) + '</svg>';
  };
  const I = DS.icon;

  /* ---------------- text ---------------- */
  DS.esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (m) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[m]));
  DS.hl = (text, q) => {
    const e = DS.esc(text || '');
    if (!q) return e;
    const qe = DS.esc(q);
    const i = e.toLowerCase().indexOf(qe.toLowerCase());
    if (i < 0) return e;
    return e.slice(0, i) + '<span class="match">' + e.slice(i, i + qe.length) + '</span>' + e.slice(i + qe.length);
  };
  DS.size = (b) => (b < 1024 ? b + ' B' : b < 1048576 ? (b / 1024).toFixed(0) + ' KB' : (b / 1048576).toFixed(1) + ' MB');

  /* ---------------- render hooks ---------------- */
  let renderFn = () => {};
  DS.onRender = (fn) => { renderFn = fn; };
  DS.render = () => { renderFn(); };

  /* ---------------- toasts ----------------
     Each toast owns its timer. A newer toast never shortens or closes an older
     Undo window; only its own dismissal removes it. */
  const toasts = [];
  function toastHost() {
    let host = document.getElementById('toasts');
    if (!host) {
      host = document.createElement('div');
      host.id = 'toasts';
      host.className = 'toasts';
      document.body.appendChild(host);
    }
    return host;
  }
  function removeToast(t) {
    clearTimeout(t.timer);
    if (t.el && t.el.parentNode) t.el.parentNode.removeChild(t.el);
    const i = toasts.indexOf(t);
    if (i >= 0) toasts.splice(i, 1);
  }
  DS.closeToast = (all) => { toasts.slice().forEach((t) => { if (all !== false || t.undo == null) removeToast(t); }); };
  DS.clearToasts = () => { toasts.slice().forEach(removeToast); };
  DS.toast = function (msg, actionLabel, actionFn, opts) {
    const host = toastHost();
    const mobile = DS.isMobile();
    const el = document.createElement('div');
    el.className = mobile ? 'm-toast' : 'toast';
    if (mobile) el.setAttribute('role', 'status');
    const act = actionLabel && actionFn
      ? '<button class="undo" type="button" data-act>' + DS.esc(actionLabel) + '</button>'
      : '';
    el.innerHTML = '<span class="msg">' + DS.esc(msg) + '</span>' + act + (act ? '<span class="prog"></span>' : '');
    host.appendChild(el);
    const t = { el, undo: actionFn || null, timer: null };
    if (actionFn) {
      el.querySelector('[data-act]').addEventListener('click', () => {
        removeToast(t);
        actionFn();
      });
    }
    const ttl = (opts && opts.ttl) || (actionFn ? 5000 : 2600);
    t.timer = setTimeout(() => removeToast(t), ttl);
    toasts.push(t);
    /* R48/S25: an actionable toast is never evicted by an unrelated one before its
       own undo window closes. Only plain notices are trimmed when the stack grows;
       with seven live Undos, none of them is silently dropped. */
    const plain = toasts.filter((x) => !x.undo);
    /* S25: seven live Undos must all survive their own window. Actionable toasts
       are never evicted early; only surplus plain notices are trimmed. */
    if (plain.length > 3 && toasts.filter((x) => x.undo).length > 0) {
      let t = plain.length - 3;
      while (t > 0) {
        const victim = toasts.find((x) => !x.undo);
        if (!victim) break;
        removeToast(victim); plain.length -= 1; t -= 1;
      }
    }
    DS.lastUndo = actionFn || null;
    return el;
  };

  DS.confirmAction = function (title, body, confirmLabel, fn, opts) {
    const danger = !opts || opts.danger !== false;
    /* an alternative choice (opts.altLabel / opts.altFn) is a real second button, not
       a label: when both conflict, the user must be able to pick either. */
    return DS.dialog({
      title,
      width: 420,
      body: '<p style="margin:0;font-size:12.5px;line-height:1.7;color:var(--muted)">' + body + '</p>',
      foot: '<button class="btn" type="button" data-c>取消</button>' +
        (opts && opts.altFn ? '<button class="btn" type="button" data-alt>' + DS.esc(opts.altLabel || '另一个选项') + '</button>' : '') +
        '<button class="btn ' + (danger ? 'danger' : 'primary') + '" type="button" data-ok>' + DS.esc(confirmLabel) + '</button>',
      onMount: (root, close) => {
        const cancel = root.querySelector('[data-c]'); if (cancel) cancel.onclick = () => close(true);
        const alt = root.querySelector('[data-alt]'); if (alt) alt.onclick = () => { close(); opts.altFn(); DS.render(); };
        const ok = root.querySelector('[data-ok]'); if (ok) ok.onclick = () => { close(); fn(); DS.render(); };
      },
    });
  };

  /* ---------------- overlay lifecycle ----------------
     One transient surface at a time. Replacing one disposes the previous
     listener set, so Esc never leaks to a stale dialog. */
  let active = null;
  function layerEl() { let l = document.getElementById('layer'); if (!l) { l = document.createElement('div'); l.id = 'layer'; document.body.appendChild(l); } return l; }
  function dispose() {
    if (!active) return;
    const a = active; active = null;
    document.removeEventListener('keydown', a.onKey, true);
    if (a.cleanup) a.cleanup();
    a.element && a.element.parentNode && a.element.parentNode.removeChild(a.element);
    a.scrim && a.scrim.parentNode && a.scrim.parentNode.removeChild(a.scrim);
    const l = layerEl(); if (!l.childElementCount) l.innerHTML = '';
    S.overlay = null;
  }
  /* U71: every close entry point goes through the surface's own close(), so onClose
     (restoring a parent editor, keeping a draft) runs exactly as Esc / scrim do. */
  DS.closeOverlay = () => {
    if (active && active.close) { active.close(true); return; }
    dispose();
  };

  function mountSurface(o) {
    dispose();
    const l = layerEl();
    l.innerHTML = '';
    const scrim = document.createElement('div');
    scrim.className = 'scrim';
    const panel = document.createElement('div');
    panel.className = o.panelClass;
    if (o.style) Object.assign(panel.style, o.style);
    panel.setAttribute('role', 'dialog');
    panel.setAttribute('aria-modal', 'true');
    if (o.title) panel.setAttribute('aria-label', o.title);
    panel.innerHTML = o.html;
    l.appendChild(scrim); l.appendChild(panel);
    let closed = false;
    const close = (cancel) => {
      if (closed) return; closed = true;
      document.removeEventListener('keydown', onKey, true);
      dispose();
      /* a callback that opens another surface must run after this one is gone:
         otherwise the nested mount is disposed as "the previous layer" */
      const follow = () => {
        if (o.onClose) o.onClose(!!cancel);
        if (DS.onOverlayClosed) DS.onOverlayClosed(!!cancel);
      };
      if (o.deferClose) setTimeout(follow, 0); else follow();
    };
    const onKey = (e) => {
      /* U77: Esc/Enter during IME composition belong to the candidate window, not
         to the dialog. Capturing them here would close the editor mid-word. */
      if (e.isComposing || e.keyCode === 229) return;
      if (e.key === 'Escape') {
        e.preventDefault(); e.stopPropagation();
        if (o.blockEsc) return;
        close(true);
        return;
      }
      if (e.key === 'Enter' && (e.metaKey || e.ctrlKey) && o.onMetaEnter) { e.preventDefault(); o.onMetaEnter(close); }
    };
    document.addEventListener('keydown', onKey, true);
    if (!o.blockScrim) scrim.addEventListener('mousedown', () => close(true));
    const x = panel.querySelector('[data-x]');
    if (x) x.addEventListener('click', () => close(true));
    if (o.swipe) {
      let sy = null, dy = 0;
      panel.addEventListener('touchstart', (e) => { if (e.target.closest('input,textarea')) return; sy = e.touches[0].clientY; dy = 0; }, { passive: true });
      panel.addEventListener('touchmove', (e) => {
        if (sy == null) return;
        const body = panel.querySelector('.ov-b');
        if (body && body.scrollTop > 0) { dy = 0; return; }
        dy = Math.max(0, e.touches[0].clientY - sy);
        panel.style.transform = 'translateY(' + dy + 'px)';
      }, { passive: true });
      panel.addEventListener('touchend', () => { if (dy > 90) close(true); else panel.style.transform = ''; sy = null; });
    }
    active = {
      onKey, element: panel, scrim, cleanup: o.cleanup,
      onDismiss: o.onDismiss, close,
    };
    S.overlay = o.tag || true;
    if (o.onMount) o.onMount(panel, (cancel) => close(cancel));
    return panel;
  }

  /**
   * dialog(opts): draft-owning surface. Esc / scrim / swipe = cancel.
   * opts: {title, body, foot, width, height, label, noClose, blockScrim,
   *        onMount(root, close), onClose(cancel), mobileSheet}
   */
  DS.dialog = function (opts) {
    const mobile = DS.isMobile();
    const panelClass = mobile
      ? (opts.mobileSheet === false ? 'mdialog' : 'mob')
      : 'ov';
    const style = {};
    if (!mobile) {
      style.width = (opts.width || 420) + 'px';
      if (opts.height) style.height = opts.height + 'px'; else style.maxHeight = 'min(88vh,760px)';
      style.left = '50%'; style.top = '50%'; style.transform = 'translate(-50%,-50%)';
    }
    const head = opts.title === false ? '' :
      '<div class="ov-h">' + (mobile ? '<div style="width:8px"></div>' : '') +
      '<b>' + DS.esc(opts.title || '') + '</b><div class="sp"></div>' +
      (opts.noClose ? '' : '<button class="x" type="button" data-x aria-label="关闭">' + I('x', 15) + '</button>') + '</div>';
    const html = (mobile && opts.mobileSheet !== false ? '<div class="sheet-grip"><span></span></div>' : '') +
      head + '<div class="ov-b">' + (opts.body || '') + '</div>' + (opts.foot ? '<div class="ov-f">' + opts.foot + '</div>' : '');
    return mountSurface({
      panelClass, style, html, title: opts.title || '', swipe: mobile && opts.mobileSheet !== false,
      blockScrim: opts.blockScrim, cleanup: opts.cleanup, onDismiss: opts.onDismiss,
      onMetaEnter: opts.onMetaEnter, deferClose: opts.deferClose,
      onClose: (cancel) => {
        if (opts.onClose) opts.onClose(cancel);
        if (DS.pendingSheetRestore && S.composer) {
          DS.pendingSheetRestore = false;
          setTimeout(() => { if (S.composer && S.composer.open !== false) DS.paintMobileSheet && DS.paintMobileSheet(S.composer); }, 0);
        }
      },
      onMount: opts.onMount,
    });
  };

  /* light anchored surface (menu, quick pick) — same single-overlay contract */
  DS.popover = function (opts) {
    if (DS.isMobile()) return DS.dialog(opts);
    const style = {
      width: (opts.width || 360) + 'px',
      maxHeight: 'min(86vh,720px)',
      top: Math.max(10, Math.min(opts.y || 90, window.innerHeight - 320)) + 'px',
      left: Math.max(12, Math.min(opts.x || 320, window.innerWidth - (opts.width || 360) - 12)) + 'px',
    };
    return mountSurface({
      panelClass: 'ov', style,
      html: '<div class="ov-b">' + (opts.body || '') + '</div>' + (opts.foot ? '<div class="ov-f">' + opts.foot + '</div>' : ''),
      title: opts.title, onMount: opts.onMount, onClose: opts.onClose, cleanup: opts.cleanup,
    });
  };

  DS.menu = function (anchor, items, title) {
    if (DS.isMobile()) {
      const sheet = document.createElement('div');
      const html = (title ? '<div class="mm-title">' + DS.esc(title) + '</div>' : '') +
        items.map((it, i) => '<button type="button" data-i="' + i + '"' + (it.danger ? ' class="dang"' : '') + '>' + (it.icon ? I(it.icon, 16) : '') + DS.esc(it.label) + '</button>').join('') +
        '<button type="button" data-close class="mm-cancel">取消</button>';
      sheet.className = 'mmenu';
      return mountSurface({
        panelClass: 'mmenu', html,
        onMount: (root, close) => {
          const c = root.querySelector('[data-close]'); if (c) c.onclick = () => close(true);
          root.querySelectorAll('[data-i]').forEach((b) => {
            b.onclick = () => { const it = items[+b.dataset.i]; close(true); if (it && it.fn) { it.fn(); } };
          });
        },
      });
    }
    const r = anchor.getBoundingClientRect();
    return DS.popover({
      x: r.right - 232, y: r.bottom + 6, width: 232, title: title,
      body: '<div class="menu-col">' + items.map((it, i) =>
        '<button type="button" data-i="' + i + '" class="menu-item' + (it.danger ? ' dang' : '') + '">' + (it.icon ? I(it.icon, 13) : '') + DS.esc(it.label) + '</button>').join('') + '</div>',
      onMount: (root, close) => {
        root.querySelectorAll('[data-i]').forEach((b) => {
          b.onclick = () => { const it = items[+b.dataset.i]; close(true); if (it && it.fn) { it.fn(); } };
        });
      },
    });
  };

  /* ---------------- small DOM helpers ---------------- */
  DS.textPrompt = function (title, value, cb, placeholder) {
    let v = value || '';
    DS.dialog({
      title,
      width: 380,
      body: '<label class="tp"><span>内容</span><input data-tp style="height:36px;width:100%;border:1px solid var(--border);border-radius:6px;padding:0 10px;font-size:13px;background:var(--surface)" placeholder="' + DS.esc(placeholder || '') + '" value="' + DS.esc(v) + '"></label>',
      foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>确定</button>',
      onMount: (root, close) => {
        const inp = root.querySelector('[data-tp]');
        inp.focus(); inp.setSelectionRange(inp.value.length, inp.value.length);
        inp.oninput = () => { v = inp.value; };
        inp.onkeydown = (e) => {
          /* U74: IME candidate selection uses Enter too. Only a committed Enter
             submits; the composing Enter belongs to the input method. */
          if (e.isComposing || e.keyCode === 229) return;
          if (e.key === 'Enter') { e.preventDefault(); close(); if (cb) cb(v.trim()); }
        };
        root.querySelector('[data-c]').onclick = () => close(true);
        root.querySelector('[data-ok]').onclick = () => { close(); if (cb) cb(v.trim()); };
      },
    });
  };

  DS.on = (root, sel, ev, fn) => { root.querySelectorAll(sel).forEach((el) => el.addEventListener(ev, fn)); };
  DS.q = (sel) => document.querySelector(sel);

  /* ---------------- file picker ---------------- */
  DS.pickFile = function (accept, cb, multiple) {
    const input = document.createElement('input');
    input.type = 'file';
    if (accept) input.accept = accept;
    if (multiple) input.multiple = true;
    input.style.position = 'fixed'; input.style.left = '-9999px';
    document.body.appendChild(input);
    input.onchange = () => {
      const files = Array.from(input.files || []);
      input.remove();
      if (files.length) cb(multiple ? files : files[0]);
    };
    input.click();
  };

  /* mobile hit targets: 48dp wrappers via CSS; labels kept */
  DS.backBtn = (fn, label) => '<button class="iconbtn" type="button" aria-label="' + DS.esc(label || '返回') + '" data-back>' + I('arrowL', 19) + '</button>';
})();

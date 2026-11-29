/* DaySpark R9.1 · base UI — icons, surfaces, overlay contracts, undo. */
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
  DS.typeLabel = (t) => (t ? '待办' : '');

  /* ---------------- render hooks ---------------- */
  let renderFn = () => {};
  DS.onRender = (fn) => { renderFn = fn; };
  DS.render = () => { renderFn(); };

  /* ---------------- toasts / undo ---------------- */
  let toastEl = null;
  DS.closeToast = () => {
    if (toastEl) { toastEl.remove(); toastEl = null; }
  };
  DS.toast = function (msg, undoLabel, undoFn) {
    DS.closeToast();
    const host = document.getElementById('toasts');
    const div = document.createElement('div');
    div.className = DS.isMobile() ? 'm-toast' : 'toast';
    const undo = undoLabel ? '<button class="undo" type="button" data-undo>撤销</button>' : '';
    div.innerHTML = '<span class="msg">' + DS.esc(msg) + '</span>' + undo + (undoLabel ? '<span class="prog"></span>' : '');
    host.appendChild(div);
    toastEl = div;
    let timer = null;
    const dismiss = () => { clearTimeout(timer); DS.closeToast(); };
    const onUndo = () => { dismiss(); if (undoFn) { undoFn(); DS.render(); } };
    const undoBtn = undoLabel ? div.querySelector('[data-undo]') : null;
    if (undoBtn) undoBtn.addEventListener('click', onUndo);
    timer = setTimeout(dismiss, undoLabel ? 5000 : 2400);
    DS.lastUndo = undoFn || null;
    return div;
  };
  DS.confirmAction = function (title, body, confirmLabel, fn, opts) {
    const danger = !opts || opts.danger !== false;
    const sheet = DS.dialog({
      title: title,
      width: 420,
      body: '<p style="margin:0;font-size:12.5px;line-height:1.7;color:var(--muted)">' + body + '</p>',
      foot: '<button class="btn" data-c>取消</button><button class="btn ' + (danger ? 'danger' : 'primary') + '" data-ok>' + DS.esc(confirmLabel) + '</button>',
      onMount: (root, close) => {
        root.querySelector('[data-c]').onclick = close;
        root.querySelector('[data-ok]').onclick = () => { close(); fn(); DS.render(); };
      },
    });
    return sheet;
  };

  /* ---------------- overlay surfaces ---------------- */
  function layer() { return document.getElementById('layer'); }
  DS.closeOverlay = () => {
    const l = layer();
    l.innerHTML = '';
    S.overlay = null;
    const sc = document.querySelector('.search-ov');
    if (sc) sc.remove();
    if (S.search.open) { S.search.open = false; DS.render(); }
  };

  /**
   * dialog(opts): overlay that owns a draft. Esc / scrim / swipe = cancel.
   * opts: {title, body, foot, width, full, onMount(root, close), onClose, mobileSheet, noClose}
   */
  DS.dialog = function (opts) {
    const l = layer();
    l.innerHTML = '';
    const mobile = DS.isMobile();
    const scrim = document.createElement('div');
    scrim.className = 'scrim';
    const panel = document.createElement('div');
    if (mobile) {
      panel.className = opts.mobileSheet === false ? 'mdialog' : 'mob';
    } else {
      panel.className = 'ov';
      panel.style.width = (opts.width || 420) + 'px';
      const h = opts.height || 0;
      if (h) { panel.style.height = h + 'px'; } else { panel.style.maxHeight = 'min(88vh,760px)'; }
      panel.style.left = '50%';
      panel.style.top = '50%';
      panel.style.transform = 'translate(-50%,-50%)';
    }
    panel.setAttribute('role', 'dialog');
    panel.setAttribute('aria-modal', 'true');
    if (opts.label) panel.setAttribute('aria-label', opts.label);
    const head = opts.title === false ? '' :
      '<div class="ov-h">' + (mobile ? '<div style="width:8px"></div>' : '') +
      '<b>' + DS.esc(opts.title || '') + '</b><div class="sp"></div>' +
      (opts.noClose ? '' : '<button class="x" type="button" data-x aria-label="关闭">' + I('x', 15) + '</button>') + '</div>';
    panel.innerHTML = (mobile && opts.mobileSheet !== false ? '<div class="sheet-grip"><span></span></div>' : '') +
      head + '<div class="ov-b">' + (opts.body || '') + '</div>' + (opts.foot ? '<div class="ov-f">' + opts.foot + '</div>' : '');
    l.appendChild(scrim);
    l.appendChild(panel);
    S.overlay = opts;
    let closed = false;
    const close = (cancel) => {
      if (closed) return; closed = true;
      l.innerHTML = '';
      S.overlay = null;
      document.removeEventListener('keydown', onKey, true);
      if (opts.onClose) opts.onClose(cancel);
      if (DS.pendingSheetRestore && S.composer) {
        DS.pendingSheetRestore = false;
        setTimeout(() => { if (S.composer) DS.paintMobileSheet(S.composer); }, 0);
      }
    };
    const onKey = (e) => {
      if (e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); close(true); return; }
      if (e.key === 'Enter' && e.metaKey && opts.onMetaEnter) { e.preventDefault(); opts.onMetaEnter(close); }
    };
    document.addEventListener('keydown', onKey, true);
    scrim.addEventListener('mousedown', () => { if (!opts.blockScrim) close(true); });
    const x = panel.querySelector('[data-x]');
    if (x) x.addEventListener('click', () => close(true));
    let sy = null, dy = 0;
    if (mobile && opts.mobileSheet !== false) {
      panel.addEventListener('touchstart', (e) => { sy = e.touches[0].clientY; dy = 0; }, { passive: true });
      panel.addEventListener('touchmove', (e) => {
        if (sy == null) return;
        const d = e.touches[0].clientY - sy; const sc = panel.querySelector('.ov-b');
        if (sc && sc.scrollTop > 0) { dy = 0; return; }
        dy = Math.max(0, d); panel.style.transform = 'translateY(' + dy + 'px)';
      }, { passive: true });
      panel.addEventListener('touchend', () => {
        if (dy > 90) close(true); else panel.style.transform = '';
        sy = null;
      });
    }
    if (opts.onMount) opts.onMount(panel, (cancel) => close(cancel));
    return panel;
  };

  /* contextual popover for lightweight picking (Desktop) — mobile falls back to sheet */
  DS.popover = function (opts) {
    if (DS.isMobile()) return DS.dialog(opts);
    const l = layer();
    l.innerHTML = '';
    const scrim = document.createElement('div');
    scrim.className = 'scrim';
    const panel = document.createElement('div');
    panel.className = 'ov';
    panel.style.width = (opts.width || 360) + 'px';
    panel.style.maxHeight = 'min(86vh,720px)';
    panel.style.top = Math.max(10, Math.min(opts.y || 90, window.innerHeight - 460)) + 'px';
    panel.style.left = Math.max(12, Math.min(opts.x || 320, window.innerWidth - (opts.width || 360) - 12)) + 'px';
    panel.innerHTML = '<div class="ov-b">' + (opts.body || '') + '</div>' + (opts.foot ? '<div class="ov-f">' + opts.foot + '</div>' : '');
    l.appendChild(scrim); l.appendChild(panel);
    const close = () => { l.innerHTML = ''; S.overlay = null; document.removeEventListener('keydown', onKey, true); if (opts.onClose) opts.onClose(); };
    const onKey = (e) => { if (e.key === 'Escape') { e.preventDefault(); close(); } };
    document.addEventListener('keydown', onKey, true);
    scrim.addEventListener('mousedown', () => close());
    if (opts.onMount) opts.onMount(panel, close);
    return panel;
  };

  /* one-off menu (⋯) — never stacks a second editor inside */
  DS.menu = function (anchor, items, title) {
    if (DS.isMobile()) {
      S.overlay = { kind: 'menu' };
      const l = layer();
      l.innerHTML = '';
      const sc = document.createElement('div'); sc.className = 'scrim';
      const sheet = document.createElement('div'); sheet.className = 'mmenu';
      sheet.innerHTML = (title ? '<div style="padding:14px 16px 10px;font-size:12px;color:var(--muted);border-bottom:1px solid var(--line2)">' + DS.esc(title) + '</div>' : '') +
        items.map((it, i) => '<button type="button" data-i="' + i + '"' + (it.danger ? ' class="dang"' : '') + '>' + (it.icon ? I(it.icon, 16) : '') + DS.esc(it.label) + '</button>').join('') +
        '<button type="button" data-close style="font-weight:600;justify-content:center">取消</button>';
      sheet.style.paddingBottom = 'calc(env(safe-area-inset-bottom) + 0px)';
      l.appendChild(sc); l.appendChild(sheet);
      const close = () => { l.innerHTML = ''; S.overlay = null; };
      sc.onclick = close;
      sheet.querySelector('[data-close]').onclick = close;
      sheet.querySelectorAll('[data-i]').forEach((b) => {
        b.onclick = () => { close(); const it = items[+b.dataset.i]; if (it.fn) { it.fn(); DS.render(); } };
      });
      return;
    }
    const r = anchor.getBoundingClientRect();
    const pop = DS.popover({ x: r.right - 220, y: r.bottom + 6, width: 220, body: '<div style="display:flex;flex-direction:column;padding:4px 0">' + items.map((it, i) =>
      '<button type="button" data-i="' + i + '" style="height:34px;padding:0 12px;border-radius:5px;font-size:12.5px;display:flex;align-items:center;gap:8px;color:' + (it.danger ? 'var(--err)' : 'var(--ink2)') + '">' + (it.icon ? I(it.icon, 13) : '') + DS.esc(it.label) + '</button>').join('') + '</div>' });
    pop.querySelectorAll('[data-i]').forEach((b) => {
      b.onmouseenter = () => { b.style.background = 'var(--surf2)'; };
      b.onmouseleave = () => { b.style.background = ''; };
      b.onclick = () => { const it = items[+b.dataset.i]; DS.closeOverlay(); if (it.fn) { it.fn(); DS.render(); } };
    });
  };

  /* ---------------- small DOM helpers ---------------- */
  DS.textPrompt = function (title, value, cb, placeholder) {
    let v = value || '';
    DS.dialog({
      title,
      width: 380,
      body: '<input data-tp style="height:36px;width:100%;border:1px solid var(--border);border-radius:6px;padding:0 10px;font-size:13px;background:var(--surface)" placeholder="' + DS.esc(placeholder || '') + '" value="' + DS.esc(v) + '">',
      foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>确定</button>',
      onMount: (root, close) => {
        const inp = root.querySelector('[data-tp]');
        inp.focus(); inp.setSelectionRange(inp.value.length, inp.value.length);
        inp.oninput = () => { v = inp.value; };
        inp.onkeydown = (e) => { if (e.key === 'Enter') { e.preventDefault(); close(); cb(v.trim()); } };
        root.querySelector('[data-c]').onclick = () => close(true);
        root.querySelector('[data-ok]').onclick = () => { close(); cb(v.trim()); };
      },
    });
  };

  DS.on = (root, sel, ev, fn) => { root.querySelectorAll(sel).forEach((el) => el.addEventListener(ev, fn)); };
  DS.q = (sel) => document.querySelector(sel);

  /* mobile hit targets: every icon control gets 44px wrapper via CSS; keep labels */
  DS.backBtn = (fn) => '<button class="iconbtn" type="button" aria-label="返回" data-back style="width:44px;height:44px">' + I('arrowL', 19) + '</button>';
})();

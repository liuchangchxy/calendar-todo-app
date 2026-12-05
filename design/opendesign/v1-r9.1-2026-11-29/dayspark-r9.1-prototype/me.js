/* DaySpark R9.1 · Account & Sync, AI Assistant, and Mobile 我的 hub.
   Account/AI are auxiliary pages, not settings sections; AI is a demo of local
   parsing with an explicit simulation boundary. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ================= ACCOUNT & SYNC ================= */
  const statusTxt = () => ({ synced: '已同步', syncing: '同步中', offline: '离线，本地改动待同步', action: '需要你处理：重新登录' }[S.sync.state] || '已同步');

  function accountInner() {
    const a = S.account;
    if (!a.loggedIn) {
      return '<div class="acc-head"><h1>账号与同步</h1><p>登录后可在设备之间同步。不登录也能完整使用本地功能。</p></div>' +
        '<div class="form">' +
        '<label class="frow"><span class="lbl">服务器</span><input data-f="server" value="' + esc(a.server) + '" autocomplete="off"></label>' +
        '<label class="frow"><span class="lbl">邮箱</span><input data-f="email" type="email" value="' + esc(a.email) + '" autocomplete="username"></label>' +
        '<label class="frow"><span class="lbl">密码</span><input data-f="pw" type="password" value="" placeholder="至少 8 位" autocomplete="current-password"></label>' +
        '<div class="field-err" data-err role="alert" hidden></div></div>' +
        '<div class="form-acts"><button class="btn" type="button" data-register>注册</button><button class="btn primary" type="button" data-login>登录</button></div>' +
        '<div class="ok-note">本地优先：未登录时全部编辑能力仍可用，只是不会同步到其他设备。这里没有真实后端，登录状态只保存在本地。</div>';
    }
    return '<div class="acc-head"><h1>账号与同步</h1><p><span class="acc-badge' + (S.sync.state === 'synced' ? ' ok' : S.sync.state === 'action' ? ' err' : '') + '">' +
      '<span class="syncdot" style="background:' + (S.sync.state === 'synced' ? 'var(--ok)' : S.sync.state === 'action' ? 'var(--err)' : 'var(--warn)') + '"></span>' + statusTxt() + '</span></p></div>' +
      '<div class="kvx sync"><div class="kv"><span class="k">账号</span><span class="v">' + esc(a.email) + '</span></div>' +
      '<div class="kv"><span class="k">服务器</span><span class="v">' + esc(a.server) + '</span><button class="btn sm" type="button" data-srv>更改</button></div>' +
      '<div class="kv"><span class="k">同步状态</span><span class="v">' + statusTxt() + (S.sync.pending ? ' · ' + S.sync.pending + ' 项待上传' : '') + '</span></div>' +
      '<div class="kv"><span class="k">上次同步</span><span class="v">' + esc(S.sync.last) + '</span><button class="btn sm" type="button" data-now>' + I('refresh', 12) + '立即同步</button></div></div>' +
      '<div class="section-h" style="margin-top:18px"><b>设备</b></div>' +
      '<div class="devlist">' +
      '<div class="dev">' + I('lock', 14) + '<span class="t"><b>这台设备</b><span>当前设备 · 最近活跃 ' + esc(S.sync.last) + '</span></span><span class="pill">当前</span></div>' +
      '<div class="dev">' + I('lock', 14) + '<span class="t"><b>iPhone 15</b><span>最近活跃 ' + U.mdShort(U.addD(U.TODAY, -2)) + '</span></span><span class="pill">已连接</span></div>' +
      '</div>' +
      '<div class="ok-note">设备移除需要后端支持；这里不提供看似能点的假按钮。同步是本地演示状态，没有真实网络请求。</div>' +
      '<div class="form-acts" style="margin-top:22px"><button class="btn" type="button" data-logout>' + I('logout', 13) + '退出登录</button><div class="sp"></div></div>';
  }

  DS.accountView = function () {
    const mobile = DS.isMobile();
    const head = mobile
      ? '<div class="m-sub-top"><button class="iconbtn" type="button" data-back aria-label="返回我的">' + I('arrowL', 19) + '</button><b>账号与同步</b><span class="sp"></span></div>'
      : '<div class="aux-top"><button class="iconbtn" type="button" data-back aria-label="返回工作区">' + I('arrowL', 18) + '</button><span>账号与同步</span><div class="sp"></div></div>';
    const body = '<div class="aux-in">' + accountInner() + '</div>';
    if (mobile) return '<div class="m-app"><div class="m-scroll">' + head + body + '</div></div>';
    return '<div class="page aux-page">' + head + body + '</div>';
  };

  DS.bindAccount = function (root) {
    const back = root.querySelector('[data-back]');
    if (back) back.onclick = () => (DS.isMobile() ? DS.popMobile() : DS.closeAux());
    const a = S.account;
    const err = root.querySelector('[data-err]');
    const showErr = (m) => { if (err) { err.textContent = m; err.hidden = false; } };
    const login = (register) => {
      const email = (root.querySelector('[data-f="email"]') || {}).value || '';
      const pw = (root.querySelector('[data-f="pw"]') || {}).value || '';
      /* U55: the server field is editable, so it is part of the login. The account
         page shows the address actually used, not the old default. */
      const srvEl = root.querySelector('[data-f="server"]');
      if (srvEl && srvEl.value.trim()) a.server = srvEl.value.trim();
      if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) { showErr('请输入有效的邮箱地址'); return; }
      if (pw.length < 8) { showErr('密码至少 8 位'); return; }
      a.loggedIn = true; a.email = email; a.pw = '';
      S.sync = { state: 'synced', last: U.TODAY + ' ' + U.clock(U.nowMin()), pending: 0 };
      /* U54: login state is local state and must survive a reload; the password
         itself is never stored. */
      if (!DS.persist()) { DS.toast('本地存储写入失败：登录只在本次页面有效', null, null, { ttl: 7000 }); }
      DS.render();
      DS.toast((register ? '已注册并' : '') + '登录（本地演示，不会连接真实服务器）');
    };
    root.querySelectorAll('[data-login]').forEach((b) => b.onclick = () => login(false));
    root.querySelectorAll('[data-register]').forEach((b) => b.onclick = () => login(true));
    const inp = root.querySelector('[data-f="pw"]');
    if (inp) inp.onkeydown = (e) => { if (e.isComposing || e.keyCode === 229) return; if (e.key === 'Enter') login(false); };
    const srv = root.querySelector('[data-srv]');
    if (srv) srv.onclick = () => DS.textPrompt('服务器地址', a.server, (v) => { if (v) { a.server = v; DS.persist(); DS.render(); } }, 'https://sync.dayspark.app');
    const now = root.querySelector('[data-now]');
    if (now) now.onclick = () => {
      S.sync.state = 'syncing'; DS.render();
      setTimeout(() => { S.sync.state = 'synced'; S.sync.last = U.TODAY + ' ' + U.clock(U.nowMin()); S.sync.pending = 0; DS.persist(); DS.render(); DS.toast('同步完成（本地演示）'); }, 700);
    };
    const out = root.querySelector('[data-logout]');
    if (out) out.onclick = () => DS.confirmAction('退出登录？', '本地数据会保留，但设备间同步会停止。', '退出登录', () => {
      a.loggedIn = false; S.sync.state = 'offline'; DS.persist(); DS.render();
    });
  };

  /* ================= AI ================= */
  function aiInner() {
    const cfg = S.aiCfg || (S.aiCfg = { provider: 'local', base: 'https://api.anthropic.com', key: '', model: 'claude-sonnet-5-5' });
    const feed = S.aiLog || [];
    const rows = feed.length ? feed.map((it, i) =>
      '<div class="ai-item"><span class="q">' + esc(it.q) + '</span>' +
      (it.items || []).map((p) => {
        /* U76: each proposal item shows its own real outcome. A partially applied
           batch must not label failed/skipped entries as applied. */
        const st = p.status === 'failed' ? '<span class="ai-st bad">未写入</span>'
          : p.status === 'skipped' ? '<span class="ai-st skip">跳过</span>'
          : p.status === 'revoked' ? '<span class="ai-st skip">已撤销</span>' : '';
        return '<div class="proposal' + (p.status === 'failed' ? ' failed' : '') + '"><span class="kind">' + esc(p.kindLabel) + '</span><span class="t">' + esc(p.text) + '</span>' + st + '</div>';
      }).join('') +
      (it.undone ? '<span class="ai-st skip">已撤销</span>' : it.applied ? '<span class="ok-tag">' + I('check', 10) + '已应用</span>' : '<span class="ai-st skip">未应用</span>') + '</div>').join('')
      : '<div class="empty small"><b>还没有提案</b><p>输入一句话，例如「明天下午三点写论文，提醒我提前 15 分钟」。所有结果都先进入 Review，确认后才写入。</p></div>';
    return '<div class="acc-head"><h1>AI 助手</h1><p>把自然语言变成可审阅的提案。当前是本地规则解析演示，不调用远端模型。</p></div>' +
      '<div class="ai-box"><label class="srch"><span class="lb">一句话</span><input id="ai-input" placeholder="明天下午三点写论文，提醒我提前 15 分钟" value="' + esc(S.aiDraft || '') + '"></label>' +
      '<div class="form-acts"><button class="btn primary" type="button" data-gen>' + I('spark', 13) + '生成提案</button>' +
      '<button class="btn" type="button" data-cfg>配置</button></div></div>' +
      (S.aiCfgOpen ? '<div class="section"><div class="section-h"><b>模型配置</b></div>' +
        '<label class="frow"><span class="lbl">Provider</span><span class="val">本地解析（内置演示）</span></label>' +
        '<label class="frow"><span class="lbl">Base URL</span><input data-c="base" value="' + esc(cfg.base) + '"></label>' +
        '<label class="frow"><span class="lbl">API Key</span><input type="password" data-c="key" value="' + esc(cfg.key) + '" placeholder="远端模型需要，本演示不使用"></label>' +
        '<label class="frow"><span class="lbl">Model</span><input data-c="model" value="' + esc(cfg.model) + '"></label>' +
        '<div class="ok-note">检测模型与远端调用在原型中不接通；只使用本地解析。保存的 Key 不会离开浏览器。</div>' +
        '<div class="form-acts"><button class="btn" type="button" data-detect>检测模型</button><button class="btn primary" type="button" data-savecfg>保存配置</button></div></div>' : '') +
      '<div class="section"><div class="section-h"><b>提案记录</b><span class="ct">' + feed.length + '</span></div>' + rows + '</div>';
  }

  DS.aiView = function () {
    const mobile = DS.isMobile();
    const head = mobile
      ? '<div class="m-sub-top"><button class="iconbtn" type="button" data-back aria-label="返回我的">' + I('arrowL', 19) + '</button><b>AI 助手</b><span class="sp"></span></div>'
      : '<div class="aux-top"><button class="iconbtn" type="button" data-back aria-label="返回工作区">' + I('arrowL', 18) + '</button><span>AI 助手</span><div class="sp"></div></div>';
    const body = '<div class="aux-in">' + aiInner() + '</div>';
    if (mobile) return '<div class="m-app"><div class="m-scroll">' + head + body + '</div></div>';
    return '<div class="page aux-page">' + head + body + '</div>';
  };

  /* local proposal engine (deterministic, never writes) */
  function propose(text) {
    const t = String(text || '').trim();
    if (!t) return { items: [] };
    const isEvent = /日程|会议|评审|约|活动|聚会|班|会/.test(t);
    const p = DS.parseNLP(t, isEvent ? 'event' : null) || {};
    let title = t
      .replace(/^(创建|新建|安排|添加)?\s*(待办|日程|任务)\s*[:：]?\s*/, '')
      .replace(/(今天|明天|后天|大后天|周末|下周[一二三四五六日天]?|周[一二三四五六日天]|\d+月\d+[日号]|\d+[日号])/g, '');
    if (p.clockText) title = title.replace(p.clockText, ' ');
    title = title
      .replace(/(上午|下午|晚上|中午|早上|傍晚)?\s*[\d一二两三四五六七八九十]+\s*(?:[:：点时]\s*(?:半|[\d一二两三四五六七八九十]*)?|点)/g, '')
      .replace(/提醒我?.*$/g, '')
      .replace(/[，,。；;]/g, ' ')
      .trim();
    const stripped = title;
    title = title.replace(/\s+/g, ' ')
      .replace(/^(给|为|帮)\s*/, '')
      .replace(/(提前|记得|到时)\s*$/, '')
      .trim();
    /* U174: the preposition/verb tail is only noise when a real object follows it.
       A task literally named 「给论文」 must keep its name. */
    if (!title) title = stripped || '未命名事项';
    const locM = t.match(/(?:在\s*)?((?:会议室|办公室|医院|家)(?:\s?[A-Za-z0-9]+)?)/);
    const loc = locM ? locM[1].trim() : null;
    if (loc) title = title.replace(locM[0], ' ').replace(/\s+/g, ' ').trim();
    if (!title) title = '未命名事项';
    const wantEvent = !!(p.start && isEvent);
    const items = [];
    if (wantEvent && p.start) {
      /* U64: a 23:30 proposal ends at the next day's 00:30, never a 24:00 clock. */
      const start = U.stamp(p.date, p.start), end = U.stampAddMin(start, 60);
      items.push({ kind: 'event', kindLabel: '日程',
        text: '创建日程「' + title + '」 ' + U.rel(p.date) + ' ' + p.start + '–' + end.slice(11, 16) + ' · ' + DS.calName(DS.D.defaultCal),
        cal: DS.D.defaultCal, data: { title, start, end, allDay: false, loc, repeat: null } });
    } else if (p.start) {
      items.push({ kind: 'todo', kindLabel: '待办·截止',
        text: '创建待办「' + title + '」 截止 ' + U.rel(p.date) + ' ' + p.start + ' · ' + DS.calName(DS.D.defaultCal),
        cal: DS.D.defaultCal, data: { title, due: { hasTime: true, date: p.date, time: p.start } } });
    } else if (p.date) {
      items.push({ kind: 'todo', kindLabel: '待办·截止',
        text: '创建待办「' + title + '」 截止 ' + U.rel(p.date) + ' · ' + DS.calName(DS.D.defaultCal),
        cal: DS.D.defaultCal, data: { title, due: { hasTime: false, date: p.date, time: null } } });
    }
    /* remind-only request: attach a reminder to an existing task rather than invent one */
    const target = findTarget(title);
    if (p.remindMin && items.length) items[0].remindMin = p.remindMin;
    else if (p.remindMin && target) items.push({ kind: 'remind', kindLabel: '提醒', text: '为「' + target.title + '」加提醒：提前 ' + p.remindMin + ' 分钟',
      forId: target.id, remindMin: p.remindMin });
    if (!items.length) {
      if (p.remindMin != null) items.push({ kind: 'warn', kindLabel: '提醒',
        text: '想为哪条待办提醒？没有找到匹配的待办，也没有可用的定时锚点；相对提醒需要一条带时刻截止的目标，也可以改用绝对时间的提醒。' });
      else if (target) items.push({ kind: 'alloc', kindLabel: '安排',
        text: '为「' + target.title + '」安排到 ' + U.rel(S.browse) + ' 09:00–10:00（不改截止，不动已有计划）',
        cal: target.cal, forId: target.id,
        occDate: target.repeat ? (DS.todoOccDates(target, U.TODAY, U.addD(U.TODAY, 60))[0] || null) : null,
        data: { date: S.browse, start: '09:00', end: '10:00', endDate: S.browse } });
      else items.push({ kind: 'warn', kindLabel: '无法解析', text: '没有找到匹配的待办，也没有识别到日期；请写明日期，或在下方选择目标对象。' });
    }
    return { items };
  }

  /* exact title first, then a single unambiguous partial match; two candidates = ask */
  function findTarget(title) {
    const q = String(title || '').trim();
    if (!q) return null;
    const live = DS.D.todos.filter((x) => !x.parentId);
    const exact = live.filter((x) => x.title === q);
    if (exact.length === 1) return exact[0];
    if (exact.length > 1) return null;
    const part = live.filter((x) => x.title.includes(q) || q.includes(x.title));
    return part.length === 1 ? part[0] : null;
  }
  DS.findProposalTarget = findTarget;

  DS.propose = propose;
  /* the same reviewed commit used by the UI's Apply button (acceptance + tests) */
  DS.applyProposal = applyProposal;

  DS.bindAI = function (root) {
    const back = root.querySelector('[data-back]');
    if (back) back.onclick = () => (DS.isMobile() ? DS.popMobile() : DS.closeAux());
    const inp = root.querySelector('#ai-input');
    const gen = () => {
      const text = (inp && inp.value || '').trim();
      S.aiDraft = text;
      if (!text) return;
      const prop = propose(text);
      review(text, prop);
    };
    const g = root.querySelector('[data-gen]'); if (g) g.onclick = gen;
    if (inp) inp.onkeydown = (e) => {
      /* U78: Enter that commits an IME candidate must not start a proposal */
      if (e.isComposing || e.keyCode === 229) return;
      if (e.key === 'Enter') { e.preventDefault(); gen(); }
    };
    const cfgBtn = root.querySelector('[data-cfg]'); if (cfgBtn) cfgBtn.onclick = () => { S.aiCfgOpen = !S.aiCfgOpen; DS.render(); };
    const det = root.querySelector('[data-detect]');
    if (det) det.onclick = () => DS.toast('原型不连接远端模型；本地解析始终可用');
    const save = root.querySelector('[data-savecfg]');
    if (save) save.onclick = () => {
      const cfg = S.aiCfg;
      root.querySelectorAll('[data-c]').forEach((el) => { cfg[el.dataset.c] = el.value; });
      /* U53: aiCfg is part of the persisted preferences now; report the real result */
      const ok = DS.persist();
      DS.render();
      DS.toast(ok ? '配置已保存（仅本地）' : '本地存储写入失败：配置只在本次页面有效', null, null, ok ? undefined : { ttl: 7000 });
    };
  };

  function review(text, prop) {
    const items = prop.items.slice();
    const paint = () => {
      DS.dialog({
        title: 'Review 提案', width: 500,
        body: '<div class="review-q">' + esc(text) + '</div>' +
          items.map((it, i) => editable(it) ?
            '<div class="review-card' + (it.skip ? ' skipped' : '') + '" data-rv="' + i + '">' +
            '<div class="rv-top"><span class="tag">' + esc(it.kindLabel) + '</span><span class="rv-cal">' + esc(DS.calName(it.cal || DS.D.defaultCal)) + '</span>' +
            '<span class="sp"></span><button class="iconbtn sm" type="button" data-skip="' + i + '" aria-label="' + (it.skip ? '恢复' : '不包括') + '">' + (it.skip ? I('plus', 12) : I('x', 12)) + '</button></div>' +
            (it.kind === 'alloc'
              ? '<label class="rv-f"><span>目标</span><span class="val">' + esc((DS.todo(it.forId) || {}).title || it.text || '') + '</span></label>'
              : '<label class="rv-f"><span>标题</span><input data-field="title" value="' + esc(it.data.title) + '"></label>') +
            (it.kind === 'alloc'
              ? (function () {
                const t = DS.todo(it.forId);
                /* U166: show the complete interval, including a multi-day endDate */
                const range = (it.data.date || '') + ' ' + (it.data.start || '') + '–' +
                  (it.data.endDate && it.data.endDate !== it.data.date ? it.data.endDate + ' ' : '') + (it.data.end || '');
                const timeField = '<label class="rv-f"><span>时间</span><input data-field="alloc" value="' + esc(range) + '"></label>';
                if (!t || !t.repeat) return timeField;
                /* U161: the card shows the instance that is actually selected. The
                   shared picker is the only chooser, so a far instance can never be
                   overwritten by a fixed 730-day dropdown on the next paint. */
                const occLabel = it.occDate ? '已选 ' + U.md(it.occDate) + ' · 周' + U.wd(it.occDate) : '还没有选择这一次';
                return '<div class="rv-f"><span>这一次</span><span class="val">' + esc(occLabel) + '</span></div>' +
                  '<div class="rv-f"><span></span><button class="btn sm" type="button" data-farocc="' + i + '">' + (it.occDate ? '更换日期…' : '选择日期…') + '</button></div>' + timeField;
              })()
              : it.kind === 'event'
              ? '<label class="rv-f"><span>开始</span><input data-field="start" value="' + esc(it.data.start.replace('T', ' ')) + '"></label>' +
                '<label class="rv-f"><span>结束</span><input data-field="end" value="' + esc(it.data.end.replace('T', ' ')) + '"></label>' +
                '<label class="rv-f"><span>地点</span><input data-field="loc" value="' + esc(it.data.loc || '') + '" placeholder="可空"></label>' +
                '<label class="rv-f"><span>日历</span><select data-field="cal">' + DS.D.calendars.map((c) => '<option value="' + c.id + '"' + (c.id === (it.cal || DS.D.defaultCal) ? ' selected' : '') + '>' + esc(c.name) + '</option>').join('') + '</select></label>'
              : '<label class="rv-f"><span>截止</span><input data-field="due" value="' + esc(it.data.due.date ? (it.data.due.hasTime ? (U.rel(it.data.due.date) === '今天' ? '' : U.rel(it.data.due.date)) + ' ' + it.data.due.time : U.md(it.data.due.date)) : '无日期') + '"></label>' +
                '<label class="rv-f"><span>日历</span><select data-field="cal">' + DS.D.calendars.map((c) => '<option value="' + c.id + '"' + (c.id === (it.cal || DS.D.defaultCal) ? ' selected' : '') + '>' + esc(c.name) + '</option>').join('') + '</select></label>') +
            '<label class="rv-f"><span>提醒</span><input data-field="remind" value="' + esc(it.remindMin != null ? '提前 ' + it.remindMin + ' 分钟' : '无') + '"></label>' +
            '<div class="rv-err" data-rv-err role="alert"></div>' +
            '</div>'
            : '<div class="review-item' + (it.skip ? ' skipped' : '') + '">' +
            '<span class="tag">' + esc(it.kindLabel) + '</span><span class="txt">' + esc(it.text) + '</span>' +
            '<button class="iconbtn sm" type="button" data-skip="' + i + '" aria-label="' + (it.skip ? '恢复' : '不包括') + '">' + (it.skip ? I('plus', 12) : I('x', 12)) + '</button></div>').join('') +
          '<div class="ok-note">逐项应用；不会静默写入。日历、时间、提醒可直接改；无法解析的目标不会猜第一条。</div>',
        foot: '<button class="btn" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>应用到应用</button>',
        onMount: (root, close) => {
          root.__rv = items;
          root.querySelectorAll('[data-field]').forEach((el) => el.onchange = () => {
            const i = +el.closest('[data-rv]').dataset.rv;
            if (!validate(root, items[i])) return;
            readCard(items[i], root.querySelector('[data-rv="' + i + '"]'));
            items[i].text = describe(items[i]);
            const out = root.querySelector('[data-rv="' + i + '"] [data-rv-err]');
            if (out) out.textContent = '';
          });
          root.querySelectorAll('[data-skip]').forEach((b) => b.onclick = () => { items[+b.dataset.skip].skip = !items[+b.dataset.skip].skip; paint(); });
          root.querySelectorAll('[data-farocc]').forEach((b) => b.onclick = () => {
            const i = +b.dataset.farocc; const it = items[i]; const t = DS.todo(it.forId);
            if (!t) return;
            /* keep every other field this card already holds before leaving it */
            readCard(it, root.querySelector('[data-rv="' + i + '"]'));
            /* U161: the picker is a nested surface. Both a chosen far instance and a
               cancel return to this same review card; cancel writes nothing. */
            DS.occurrencePicker(t, { title: '安排哪一次？', from: U.TODAY, selected: it.occDate || null, onCancel: () => paint() }, (d) => {
              it.occDate = d; it.text = describe(it); paint();
            });
          });
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-ok]').onclick = () => {
            if (!validate(root, items)) return;
            root.querySelectorAll('[data-rv]').forEach((el) => readCard(items[+el.dataset.rv], el));
            /* U47: close only after the write really landed. On failure the same
               review card (with the user's edits) stays open for a direct retry. */
            if (applyProposal(text, items)) close();
          };
        },
      });
    };
    paint();
  }

  const editable = (it) => it.kind === 'event' || it.kind === 'todo' || it.kind === 'alloc';

  /* U163: the review shows structured values ("YYYY-MM-DD HH:MM"). Those are
     parsed as real values, never through the natural-language parser (which used
     to drop the date and fall back to today). Natural language remains the
     fallback for values the user really types that way. */
  function parseTimeInput(text) {
    const s = String(text == null ? '' : text).trim();
    const st = DS.parseStampInput(s);
    if (st.structured) return st;
    if (!s) return { valid: false, reason: '时间不能为空' };
    const nlp = DS.parseNLP(s, 'event');
    if (!nlp || nlp.dateError || nlp.timeError || !nlp.start) return { valid: false, reason: '时间需要包含日期和具体时刻，例如「2026-12-10 15:00」或「明天 15:00」。' };
    return { valid: true, structured: false, date: nlp.date, time: nlp.start, hasTime: true, nlp };
  }
  function parseDueInput(text) {
    const s = String(text == null ? '' : text).trim();
    if (/无|不/.test(s)) return { valid: true, none: true };
    const st = DS.parseStampInput(s);
    if (st.structured) return st;
    const nlp = DS.parseNLP(s, null);
    if (!nlp || nlp.dateError || nlp.timeError || !nlp.date) return { valid: false, reason: '截止需要包含真实日期，例如「2026-12-10」或「明天 18:00」；无截止请填「无」。' };
    return { valid: true, structured: false, date: nlp.date, time: nlp.start || null, hasTime: !!nlp.start };
  }
  function parseAllocInput(text) {
    const raw = String(text == null ? '' : text).trim();
    if (!raw) return { valid: false, reason: '计划时间不能为空；请填写如「2026-12-01 09:00–10:00」。' };
    /* the visible form is "date start–end" or "date start–endDate end" */
    const m = raw.match(/(\d{4}-\d{2}-\d{2})?\s*(\d{1,2}:\d{2})\s*[–-]\s*(?:(\d{4}-\d{2}-\d{2})\s*)?(\d{1,2}:\d{2})/);
    if (!m) return { valid: false, reason: '计划时间无法解析；请填写如「2026-12-01 09:00–10:00」。' };
    return { valid: true, date: m[1] || null, start: m[2], endDate: m[3] || null, end: m[4] };
  }

  /* read the whole card back into the proposal item: what the user sees is what gets written */
  function readCard(it, card) {
    if (!card) return;
    const v = (f) => { const el = card.querySelector('[data-field="' + f + '"]'); return el ? el.value.trim() : null; };
    /* an allocation card has no title field (the action is aimed at an existing todo);
       the target's own title is shown, not a text input */
    if (it.kind === 'alloc') { const t = DS.todo(it.forId); if (t) it.data.title = t.title; }
    const title = v('title'); if (title != null) it.data.title = title || '未命名事项';
    const cal = v('cal'); if (cal) it.cal = cal;
    const rem = v('remind');
    if (rem != null) {
      const m = rem.match(/(\d{1,4})/);
      it.remindMin = /无|不/.test(rem) || !m ? null : +m[1];
    }
    if (it.kind === 'event') {
      const origStart = it.data.start, origEnd = it.data.end;
      const stTxt = v('start'), enTxt = v('end');
      const stR = parseTimeInput(stTxt);
      const enR = parseTimeInput(enTxt);
      /* U163: compare the visible field against what it showed before this edit.
         Structured values round-trip exactly; natural-language values keep the old
         duration-shift behaviour when only the start moved. */
      const startChanged = stTxt != null && stTxt !== origStart.replace('T', ' ');
      const endChanged = enTxt != null && enTxt !== origEnd.replace('T', ' ');
      if (startChanged && stR.valid) {
        if (stR.structured) it.data.start = U.stamp(stR.date, stR.time);
        else {
          const d = stR.nlp.date || origStart.slice(0, 10);
          it.data.start = U.stamp(d, stR.nlp.start);
        }
      }
      if (endChanged && enR.valid) {
        const e0 = enR.structured ? U.stamp(enR.date, enR.time) : U.stamp(enR.nlp.date || origEnd.slice(0, 10), enR.nlp.start);
        if (U.durMin(it.data.start, e0) > 0) { it.data.end = e0; it.__dur = U.durMin(it.data.start, e0); }
      } else if (startChanged && it.data.start !== origStart) {
        const dur = Math.max(15, U.durMin(origStart, origEnd));
        it.data.end = U.stampAddMin(it.data.start, dur);
        it.__dur = dur;
      }
      it.data.loc = v('loc') || '';
    } else if (it.kind === 'alloc') {
      const occ = v('occ'); if (occ) it.occDate = occ;
      const txt = v('alloc');
      const p = parseAllocInput(txt);
      if (p.valid) {
        const d = p.date || it.data.date || S.browse;
        /* U166: the end date is explicit when shown; otherwise an end earlier than
           the start means the next day, and a later end stays on that date. */
        const endDate = p.endDate || (U.mins(p.end) <= U.mins(p.start) ? U.addD(d, 1) : d);
        it.data.date = d; it.data.start = p.start; it.data.end = p.end; it.data.endDate = endDate;
      }
    } else {
      const due = v('due');
      if (due != null) {
        const p = parseDueInput(due);
        if (p.none) it.data.due = { hasTime: false, date: null, time: null }; /* R43: clear is real */
        else if (p.valid) it.data.due = { hasTime: !!p.hasTime, date: p.date, time: p.hasTime ? p.time : null };
        /* otherwise validation already refused the value */
      }
    }
  }

  function validate(root, scope) {
    const list = Array.isArray(scope) ? scope : [scope];
    const all = root.__rv || [];
    let ok = true;
    list.forEach((it) => {
      if (!editable(it) || it.skip) return;
      const card = all.indexOf(it) >= 0 ? root.querySelector('[data-rv="' + all.indexOf(it) + '"]') : null;
      if (!card) return;
      const err = card.querySelector('[data-rv-err]');
      let msg = '';
      /* R47: judge the value the user currently sees, never the stale proposal title.
         An allocation/reminder card edits an existing object and has no title field. */
      const titleEl = card.querySelector('[data-field="title"]');
      if (titleEl && !String(titleEl.value || '').trim()) msg = '标题不能为空；请填写标题，或点右侧 × 去掉这一项。';
      if (!msg && it.kind === 'event') {
        const st = card.querySelector('[data-field="start"]').value.trim();
        const stR = parseTimeInput(st);
        if (!stR.valid) msg = stR.reason;
        /* U198: a timed event needs a real moment on BOTH ends. Date-only input is
           not silently turned into midnight; only an explicitly all-day event may
           carry a date alone. */
        else if (!stR.hasTime) msg = '定时日程的开始需要具体时刻，例如「2026-12-10 15:00」；只有全天日程可以只写日期。';
        if (!msg) {
          /* U44/U163: judge the NEW start the user typed, never the old proposal. */
          const startStamp = U.stamp(stR.date, stR.time);
          const en = card.querySelector('[data-field="end"]').value.trim();
          const enR = parseTimeInput(en);
          if (!enR.valid) msg = enR.reason;
          else if (!enR.hasTime) msg = '定时日程的结束需要具体时刻，例如「2026-12-10 16:00」。';
          else if (U.durMin(startStamp, U.stamp(enR.date, enR.time)) <= 0) msg = '结束需要晚于开始。';
        }
      }
      if (!msg && it.kind === 'alloc') {
        /* U43/U166/U167: validate the value the user actually sees. A blank or
           unparseable field must block the write — never fall through to the old
           valid time. Date/time legality is checked by the shared plan validator. */
        const raw = card.querySelector('[data-field="alloc"]').value.trim();
        const p = parseAllocInput(raw);
        if (!p.valid) msg = p.reason;
        if (!msg) {
          const d0 = p.date || it.data.date;
          const endDate = p.endDate || (U.mins(p.end) <= U.mins(p.start) ? U.addD(d0, 1) : d0);
          if (!DS.allocValid({ date: d0, start: p.start, end: p.end, endDate })) msg = '计划时间无效：日期或时刻不合法，或结束没有晚于开始。';
        }
        const t0 = DS.todo(it.forId);
        /* U161: the chosen instance must be a real, still-open occurrence of the
           CURRENT rule — a non-empty old occDate is not enough. */
        if (!msg && t0 && t0.repeat && !it.occDate) msg = '这是重复待办，请选择这一次的日期。';
        else if (!msg && t0 && t0.repeat && !DS.repMatch(t0.repeat, t0.occStart, it.occDate)) msg = '选中的日期已不是这个系列的实例；请重新选择这一次。';
        else if (!msg && t0 && t0.repeat && DS.occDone(t0, it.occDate)) msg = '这一次已经完成，不能再安排。';
      }
      if (!msg && it.kind === 'todo') {
        const due = card.querySelector('[data-field="due"]').value.trim();
        const p = parseDueInput(due);
        if (!p.valid) msg = p.reason;
      }
      if (err) err.textContent = msg;
      if (msg) ok = false;
    });
    return ok;
  }

  function describe(it) {
    if (!it.data) return it.text;
    const cal = DS.calName(it.cal || DS.D.defaultCal);
    const rem = it.remindMin != null ? ' · 提前 ' + it.remindMin + ' 分钟提醒' : '';
    if (it.kind === 'event') {
      const cross = it.data.end.slice(0, 10) !== it.data.start.slice(0, 10);
      return '创建日程「' + it.data.title + '」 ' + U.rel(it.data.start.slice(0, 10)) + ' ' + it.data.start.slice(11, 16) + '–' + (cross ? U.mdShort(it.data.end.slice(0, 10)) + ' ' : '') + it.data.end.slice(11, 16) + (it.data.loc ? ' · ' + it.data.loc : '') + ' · ' + cal + rem;
    }
    if (!it.data.due || !it.data.due.date) return '创建待办「' + it.data.title + '」 无截止 · ' + cal + rem;
    return '创建待办「' + it.data.title + '」 截止 ' + U.rel(it.data.due.date) + (it.data.due.hasTime ? ' ' + it.data.due.time : '') + ' · ' + cal + rem;
  }

  function applyProposal(text, items) {
    const changes = [];
    const fails = [];
    /* U76: the log records each item's REAL outcome, not one group flag. */
    const status = new Map();
    items.forEach((it) => { if (it.skip) status.set(it, 'skipped'); });
    /* U58: stage the whole proposal, commit once. A batch never leaves the first
       half on disk while the second half is refused. */
    const before = DS.snapshot();
    DS.beginBatch();
    let landed = true;
    let logEntry = null;
    const aiBefore = S.aiLog;
    const lastBefore = S.lastAppliedAI;
    try {
      items.forEach((it) => {
      if (it.skip) return;
      if (it.kind === 'todo') {
        const t = { id: DS.uid('t'), title: it.data.title, notes: '', cal: it.cal, priority: 0, tags: [],
          due: it.data.due || { hasTime: false, date: null, time: null }, repeat: null, allocs: [], reminders: [], subtasks: [], attach: [], done: false };
        if (it.remindMin != null) {
          /* R43/allocation: a relative reminder needs a real timed anchor; otherwise it is
             reported, not invented at 09:00 */
          if (t.due.date && t.due.hasTime) t.reminders = [{ id: DS.uid('r'), at: U.stampAddMin(U.stamp(t.due.date, t.due.time), -it.remindMin) }];
          else fails.push({ kindLabel: '提醒', text: '「' + it.data.title + '」没有定时截止，相对提醒未写入；可改为绝对提醒。' });
        }
        DS.D.todos.push(t); changes.push({ type: 'todo', obj: t, copy: JSON.parse(JSON.stringify(t)), itemIndex: items.indexOf(it) });
        status.set(it, 'applied');
      } else if (it.kind === 'event') {
        const e = { id: DS.uid('e'), title: it.data.title, notes: '', loc: it.data.loc || '', cal: it.cal, tags: [],
          start: it.data.start, end: it.data.end, allDay: it.data.allDay, repeat: null, reminders: [], exdates: [], attach: [] };
        if (it.remindMin != null) e.reminders = [{ id: DS.uid('r'), at: U.stampAddMin(e.start, -it.remindMin) }];
        DS.D.events.push(e); changes.push({ type: 'event', obj: e, copy: JSON.parse(JSON.stringify(e)), itemIndex: items.indexOf(it) });
        status.set(it, 'applied');
      } else if (it.kind === 'alloc') {
        const target = DS.todo(it.forId);
        if (!target) { fails.push({ kindLabel: it.kindLabel, text: '「' + it.text + '」：目标待办已不存在，未写入。' }); status.set(it, 'failed'); return; }
        /* S45: AI obeys the same completion rule as every other entry — a finished
           plain todo may not gain a plan, exactly like a finished series instance */
        const gate = DS.canArrange(target, target.repeat ? it.occDate : null);
        if (!gate.ok) { fails.push({ kindLabel: it.kindLabel, text: '「' + target.title + '」：' + gate.why + '，未写入。' }); status.set(it, 'failed'); return; }
        /* R45: a repeating todo needs its real occurrence, chosen in review; R46: endDate kept */
        if (target.repeat && !it.occDate) { fails.push({ kindLabel: it.kindLabel, text: '「' + target.title + '」是重复待办；请先在审核里选择这一次的日期，未写入。' }); status.set(it, 'failed'); return; }
        if (target.repeat && DS.occDone(target, it.occDate)) { fails.push({ kindLabel: it.kindLabel, text: '「' + target.title + '」这一次已完成，不能安排。' }); status.set(it, 'failed'); return; }
        const a = DS.addAlloc(target, { date: it.data.date, start: it.data.start, end: it.data.end, endDate: it.data.endDate, occDate: it.occDate || null });
        if (!a) { fails.push({ kindLabel: it.kindLabel, text: '「' + it.text + '」：时间区间无效，未写入。' }); status.set(it, 'failed'); return; }
        changes.push({ type: 'alloc', todoId: target.id, allocId: a.id, copy: JSON.parse(JSON.stringify(a)), itemIndex: items.indexOf(it) });
        status.set(it, 'applied');
      } else if (it.kind === 'remind') {
        const target = DS.todo(it.forId);
        if (!target || !target.due || !target.due.date) { fails.push({ kindLabel: it.kindLabel, text: '「' + it.text + '」：目标待办没有截止时间，无法换算提醒，未写入。' }); status.set(it, 'failed'); return; }
        /* S44: a relative reminder is only meaningful against a real clock. A date-only
           due has no moment — do not invent one at 09:00; report it and offer absolute. */
        if (!target.due.hasTime) { fails.push({ kindLabel: it.kindLabel, text: '「' + target.title + '」的截止只有日期、没有时刻；相对提醒未写入，可改为绝对提醒。' }); status.set(it, 'failed'); return; }
        const base = U.stamp(target.due.date, target.due.time);
        const r = { id: DS.uid('r'), at: U.stampAddMin(base, -it.remindMin) };
        target.reminders = (target.reminders || []).concat([r]);
        changes.push({ type: 'remind', todoId: target.id, remId: r.id, copy: JSON.parse(JSON.stringify(r)), itemIndex: items.indexOf(it) });
        status.set(it, 'applied');
      } else if (it.kind === 'warn') {
        fails.push({ kindLabel: it.kindLabel, text: it.text });
        status.set(it, 'failed');
      }
    });
      /* U75: build the proposal record BEFORE the single commit, so objects and the
         accurate per-item result land in the same storage write.
         U176: the record carries its own stable identity; an Undo of THIS proposal
         must never rewrite the global "most recent" record of another proposal. */
      logEntry = {
        id: DS.uid('ai'),
        q: text,
        items: items.map((x) => ({ kindLabel: x.kindLabel, text: x.text, status: status.get(x) || (x.skip ? 'skipped' : 'failed') })),
        applied: changes.length > 0,
      };
      if (changes.length) {
        S.aiLog = (S.aiLog || []).concat([logEntry]).slice(-8);
        S.lastAppliedAI = { changes, text, logEntry };
      }
    } finally {
      landed = DS.endBatch(changes.length > 0);
    }
    /* S47/U58: the success branch follows the REAL single commit. On refusal the
       exact pre-proposal dataset is restored, so memory and disk cannot disagree. */
    if (changes.length && !landed) {
      DS.restoreSnapshot(before);
      S.aiLog = aiBefore;
      S.lastAppliedAI = lastBefore;
      DS.render();
      /* U47: the caller keeps the review dialog open, so the edited proposal can be
         retried without re-typing or re-generating it. */
      DS.toast('本地存储写入失败：本次提案没有应用（' + changes.length + ' 项已回滚）。请检查浏览器存储权限后重试。', null, null, { ttl: 8000 });
      return false;
    }
    if (!changes.length) {
      S.aiLog = aiBefore;
      S.lastAppliedAI = lastBefore;
      DS.render();
      /* item-by-item honesty: skipped items are named, never counted as applied */
      DS.toast(fails.length ? '提案没有可写入的项：' + fails[0].text : '没有可应用的内容', null, null, { ttl: 6000 });
      return true;
    }
    DS.render();
    const skipped = items.filter((x) => x.skip).length + fails.length;
    const toastMsg = '已应用 ' + changes.length + ' 项提案' + (skipped ? '（跳过 ' + skipped + ' 项）' : '');
    /* U176: this toast owns the proposal record it actually applied. Its Undo must
       resolve that record in the CURRENT history — never another proposal's id. */
    const entryId = logEntry.id;
    DS.toast(toastMsg, '撤销本次', () => {
      /* U46: an AI-created object may have been edited afterwards. Compare against
         the exact copy this proposal wrote — any later title/notes/reminder/attachment
         /plan/child change makes the undo unsafe and it is refused with the reason. */
      const changed = changes.filter((c) => {
        if (c.type === 'todo') {
          const x = DS.todo(c.obj.id);
          if (!x) return false;
          if (JSON.stringify(x) !== JSON.stringify(c.copy)) return true;
          return DS.D.todos.some((y) => y.parentId === c.obj.id);
        }
        if (c.type === 'event') {
          const x = DS.ev(c.obj.id);
          return !!x && JSON.stringify(x) !== JSON.stringify(c.copy);
        }
        if (c.type === 'alloc') {
          const t = DS.todo(c.todoId);
          const a = t && (t.allocs || []).find((x) => x.id === c.allocId);
          return !!a && JSON.stringify(a) !== JSON.stringify(c.copy);
        }
        if (c.type === 'remind') {
          const t = DS.todo(c.todoId);
          const r = t && (t.reminders || []).find((x) => x.id === c.remId);
          return !!r && JSON.stringify(r) !== JSON.stringify(c.copy);
        }
        return false;
      });
      if (changed.length) {
        DS.toast('这次提案创建的内容之后已有后续内容或修改（如子任务、计划）；撤销会覆盖新工作，因此不再可用');
        return;
      }
      /* U79: one batch, one commit. A refused write restores the pre-undo dataset —
         never a half-removed proposal reported as success. */
      const snap = DS.snapshot();
      const logSnap = JSON.parse(JSON.stringify(S.aiLog || []));
      /* U176: resolve THIS proposal's record in the CURRENT history. If the
         retention window already dropped it, no other record may be rewritten. */
      const entry = (S.aiLog || []).find((x) => x && x.id === entryId) || null;
      DS.beginBatch();
      let undoOk = true;
      try {
        changes.forEach((c) => {
          if (c.type === 'todo') DS.D.todos = DS.D.todos.filter((x) => x.id !== c.obj.id);
          else if (c.type === 'event') DS.D.events = DS.D.events.filter((x) => x.id !== c.obj.id);
          else if (c.type === 'alloc') { const tt = DS.todo(c.todoId); if (tt) DS.removeAlloc(tt, c.allocId); }
          else if (c.type === 'remind') { const tt = DS.todo(c.todoId); if (tt) tt.reminders = (tt.reminders || []).filter((r) => r.id !== c.remId); }
        });
        /* R8-H: the proposal history must say what actually happened. Applied items
           this Undo really removed become 已撤销; failed/skipped keep their status.
           Written in the same commit as the objects. */
        if (entry && entry.items) {
          changes.forEach((c) => {
            const row = entry.items[c.itemIndex];
            if (row && row.status === 'applied') row.status = 'revoked';
          });
          entry.undone = entry.items.length > 0 && entry.items.every((x) => x.status === 'revoked' || x.status === 'failed' || x.status === 'skipped');
        }
      } finally {
        undoOk = DS.endBatch(changes.length > 0);
      }
      if (!undoOk) {
        DS.restoreSnapshot(snap);
        S.aiLog = logSnap;
        DS.render();
        DS.toast('本地存储写入失败：本次撤销没有生效，提案内容与记录保持原样', null, null, { ttl: 8000 });
        return;
      }
      DS.render();
      DS.toast(entry ? '已撤销本次提案，记录已标记为已撤销' : '已撤销本次提案（对应记录已不在最近历史中）');
    }, { ttl: 6000 });
    if (fails.length) DS.toast('有 ' + fails.length + ' 项未写入：' + fails[0].text, null, null, { ttl: 7000 });
    return true;
  }

  /* ================= MOBILE 我的 ================= */
  const ME_GROUPS = [
    { cap: '账号与服务', items: [['account', '账号与同步', 'user'], ['ai', 'AI 助手', 'spark']] },
    { cap: '管理', items: [['calendar', '日历', 'calendar'], ['tags', '标签', 'tag'], ['trash', '回收站', 'trash']] },
    { cap: '偏好', items: [['appearance', '外观', 'sun'], ['todo', '待办', 'listCheck'], ['notify', '通知', 'bell']] },
    { cap: '数据与应用', items: [['data', '数据', 'archive'], ['about', '关于', 'info']] },
  ];
  DS.meView = function () {
    const a = S.account;
    const vals = {
      account: a.loggedIn ? a.email : '未登录', ai: S.aiOn ? '已启用' : '已关闭',
      calendar: DS.D.calendars.length + ' 个', tags: DS.D.tags.length + ' 个', trash: DS.D.trash.length + ' 项',
      appearance: ({ system: '跟随系统', dark: '深色', light: '浅色' }[S.theme]) + ' · ' + (DS.ACCENTS.find((x) => x.id === S.accent) || DS.ACCENTS[0]).zh,
      todo: S.showDone ? '显示已完成' : '隐藏已完成', notify: '浏览器通知', data: 'ICS · 备份', about: 'R9.1',
    };
    return '<div class="m-app m-me-wrap"><div class="m-top"><h1>我的</h1></div><div class="m-scroll" data-m-scroll>' +
      '<div class="m-me"><div class="acct" role="group" aria-label="当前账号">' +
      '<span class="av">' + (a.loggedIn ? esc((a.email[0] || 'D').toUpperCase()) : '?') + '</span>' +
      '<span class="t"><b>' + (a.loggedIn ? '本地账号' : '未登录') + '</b><span><span class="syncdot" style="background:' + (S.sync.state === 'synced' ? 'var(--ok)' : 'var(--warn)') + '"></span>' + (a.loggedIn ? esc(a.email) : '登录后可同步') + '</span></span>' +
      '</div>' +
      ME_GROUPS.map((g) => '<div class="grp2"><div class="cap">' + g.cap + '</div>' + g.items.map(([id, label, icon]) =>
        '<button class="ent" type="button" data-me="' + id + '"><span class="i">' + I(icon, 17) + '</span><span class="t">' + label + '</span><span class="v">' + esc(vals[id] || '') + '</span><span class="chev">' + I('chevR', 12) + '</span></button>').join('') + '</div>').join('') +
      '</div><div class="m-note">每个入口进入独立子页；返回后回到这里原来的位置。「通用」不是移动端入口。</div></div>' + DS.mobileDock('me') + '</div>';
  };

  DS.bindMe = function (root) {
    root.querySelectorAll('[data-me]').forEach((b) => b.onclick = () => {
      const k = b.dataset.me;
      if (k === 'account') DS.stackPush({ kind: 'account' });
      else if (k === 'ai') DS.stackPush({ kind: 'ai' });
      else { S.settings = { open: true, section: k, edit: null }; DS.stackPush({ kind: 'settings' }); }
    });
    const sc = root.querySelector('[data-m-scroll]');
    if (sc && S.mobMeScroll != null) { sc.scrollTop = S.mobMeScroll; S.mobMeScroll = null; }
  };
})();

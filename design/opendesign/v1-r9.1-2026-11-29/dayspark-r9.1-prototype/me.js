/* DaySpark R9.1 · Mobile 我的 — auxiliary hub, no Composer. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const I = DS.icon, esc = DS.esc;

  /* ================= ACCOUNT & SYNC ================= */
  DS.accountView = function () {
    const a = S.account;
    const mobile = DS.isMobile();
    const statusTxt = { synced: '已同步', syncing: '同步中', offline: '离线，本地改动待同步', action: '需要你处理：重新登录' }[S.sync.state] || '已同步';
    const syncClass = S.sync.state === 'synced' ? '' : S.sync.state === 'action' ? 'err' : 'off';
    const inner = !a.loggedIn ? (
      '<h1>账号与同步</h1><p class="sub">登录后，待办与日程会在设备之间同步。不登录也能完整使用本地功能。</p>' +
      '<div class="form"><div class="frow"><label>服务器</label><input data-f="server" value="' + esc(a.server) + '"></div>' +
      '<div class="frow"><label>邮箱</label><input data-f="email" type="email" value="' + esc(a.email) + '"></div>' +
      '<div class="frow"><label>密码</label><input data-f="pw" type="password" value="" placeholder="至少 8 位"></div>' +
      '<div class="frow"><span class="err2" data-err style="display:none"></span></div></div>' +
      '<div class="form-acts"><button class="btn" type="button" data-register>注册</button><button class="btn do" type="button" data-login>登录</button></div>' +
      '<div class="ok-note">这是本地优先的应用：未登录时全部编辑能力仍可用，只是不会同步到其他设备。</div>'
    ) : (
      '<h1>账号与同步</h1><p class="sub"><span class="acc-badge' + (syncClass === 'err' ? ' err' : '') + '"><span class="syncdot" style="background:' + (S.sync.state === 'synced' ? 'var(--ok)' : S.sync.state === 'action' ? 'var(--err)' : 'var(--warn)') + '"></span>' + statusTxt + '</span></p>' +
      '<div class="synccard"><div class="sync-row"><span class="k">账号</span><span class="v">' + esc(a.email) + '</span></div>' +
      '<div class="sync-row"><span class="k">服务器</span><span class="v">' + esc(a.server) + '</span><button class="btn" type="button" data-srv>更改</button></div>' +
      '<div class="sync-row"><span class="k">同步状态</span><span class="v">' + statusTxt + (S.sync.pending ? ' · ' + S.sync.pending + ' 项待上传' : '') + '</span></div>' +
      '<div class="sync-row"><span class="k">上次同步</span><span class="v">' + esc(S.sync.last) + '</span><button class="btn" type="button" data-now>' + I('refresh', 12) + '立即同步</button></div></div>' +
      '<div class="section-h" style="margin-top:18px"><b>设备</b><span style="font-size:10.5px;color:var(--muted)">后端尚无 revoke，仅展示信息</span></div>' +
      '<div class="devlist">' +
      '<div class="dev">' + I('lock', 14) + '<span class="t"><b>这台设备 · MacBook Pro</b><span>macOS · 当前设备 · 最近活跃 ' + esc(S.sync.last) + '</span></span><span class="pill">当前</span></div>' +
      '<div class="dev">' + I('lock', 14) + '<span class="t"><b>iPhone 15</b><span>iOS · 最近活跃 11 月 27 日 22:14</span></span><span class="pill">已连接</span></div>' +
      '</div>' +
      '<div class="ok-note">设备移除需要后端支持。这里不提供看似能点的假按钮。</div>' +
      '<div class="form-acts" style="margin-top:22px"><button class="btn" type="button" data-logout style="flex:0;padding:0 16px">' + I('logout', 13) + '退出登录</button><div style="flex:1"></div></div>' +
      '<div class="note" style="margin-top:18px">离线时：创建、编辑、计划执行、完成与本地搜索仍然可用；同步、AI 和仅远端附件受限。恢复连接后队列会自动上传。</div>'
    );
    if (mobile) {
      return '<div class="m-app" style="position:relative;inset:auto;height:100%"><div class="m-sub-top"><button class="iconbtn" type="button" data-back aria-label="返回">' + I('arrowL', 19) + '</button><b>' + (a.loggedIn ? '账号与同步' : '登录') + '</b><span class="sp"></span></div>' +
        '<div class="m-acc-in" style="padding-top:6px"><div class="acc-in" style="padding:14px 0 24px;width:100%">' + inner + '</div></div></div>';
    }
    return '<div class="page"><div class="acc"><div class="acc-in">' + inner + '</div></div></div>';
  };

  DS.bindAccount = function (root) {
    const a = S.account;
    const setErr = (msg) => { const e = root.querySelector('[data-err]'); if (e) { e.textContent = msg; e.style.display = msg ? 'block' : 'none'; } };
    root.querySelectorAll('[data-f]').forEach((inp) => inp.oninput = () => { a[inp.dataset.f] = inp.value; });
    const login = (register) => {
      const email = a.email.trim(); const pw = root.querySelector('[data-f=pw]') ? root.querySelector('[data-f=pw]').value : '';
      if (!/^\S+@\S+\.\S+$/.test(email)) { setErr('邮箱格式不正确'); return; }
      if (pw.length < 8) { setErr('密码至少 8 位'); return; }
      setErr('');
      const btn = root.querySelector('[data-login]') || root.querySelector('[data-register]');
      if (btn) { btn.disabled = true; btn.textContent = register ? '正在注册…' : '正在登录…'; }
      setTimeout(() => {
        a.loggedIn = true; a.pw = pw;
        S.sync = { state: 'syncing', last: DS.U2.TODAY + ' ' + DS.U2.clock(DS.U2.nowMin()), pending: 0, busy: true };
        DS.render();
        setTimeout(() => {
          S.sync = { state: 'synced', last: DS.U2.TODAY + ' ' + DS.U2.clock(DS.U2.nowMin()), pending: 0, busy: false };
          DS.render();
          DS.toast(register ? '账号已创建并登录' : '已登录');
        }, 1100);
      }, 500);
    };
    const l = root.querySelector('[data-login]'); if (l) l.onclick = () => login(false);
    const rg = root.querySelector('[data-register]'); if (rg) rg.onclick = () => login(true);
    const out = root.querySelector('[data-logout]');
    if (out) out.onclick = () => DS.confirmAction('退出登录？', '本地数据保持在本机；退出后不再同步到其他设备。再次登录可继续同步。', '退出登录', () => {
      DS.state.account.loggedIn = false;
      S.sync = { state: 'action', last: S.sync.last, pending: 0, busy: false };
      DS.render();
    });
    const now = root.querySelector('[data-now]');
    if (now) now.onclick = () => {
      if (S.sync.busy) return;
      S.sync = { ...S.sync, state: 'syncing', busy: true }; DS.render();
      setTimeout(() => { S.sync = { state: 'synced', last: DS.U2.TODAY + ' ' + DS.U2.clock(DS.U2.nowMin()), pending: 0, busy: false }; DS.render(); DS.toast('已完成同步'); }, 900);
    };
    const srv = root.querySelector('[data-srv]');
    if (srv) srv.onclick = () => {
      DS.textPrompt('服务器地址', a.server, (v) => { if (v) { a.server = v; DS.render(); } }, 'https://sync.dayspark.app');
    };
    const back = root.querySelector('[data-back]'); if (back) back.onclick = () => {
      S.accountOpen = false; S.meSub = null;
      if (S.mobileStack && S.mobileStack.length) S.mobileStack.pop();
      DS.render();
    };
    const inp = root.querySelector('[data-f=pw]'); if (inp) inp.onkeydown = (e) => { if (e.key === 'Enter') login(false); };
  };

  /* ================= AI ================= */
  DS.aiView = function () {
    const mobile = DS.isMobile();
    const log = S.aiLog;
    const inner = '<div class="' + (mobile ? '' : 'ai-main') + '">' +
      '<div class="ai-head"><div><h1>AI 助手</h1><p>它只产出提案。提案不会写入任何数据，直到你点「应用」。</p></div><div class="sp"></div>' +
      '<button class="btn sm" type="button" data-ai-cfg>' + I('settings', 12) + '配置</button></div>' +
      '<div class="ai-feed" data-aifeed>' + (log.length ? log.map((m, i) => renderMsg(m, i)).join('') :
        '<div class="ai-empty"><b>试一个真实的请求</b>AI 会把它拆成可核对的变更清单——创建待办、创建日程、拆分子任务、安排时间。你逐条审阅后再应用。' +
        '<div class="ex">' + ['明天下午三点写论文，提醒我提前 15 分钟', '把「写论文第三章」安排在周五 15:00–16:30', '创建日程：周四 10:00 设计评审，会议室 A'].map((t) =>
          '<button type="button" data-ex="' + esc(t) + '">' + I('spark', 11) + t + '</button>').join('') + '</div></div>') +
      '</div>' +
      '<div class="ai-bar"><div class="ai-in"><textarea data-ai-in rows="1" placeholder="用中文描述你要做的事…" aria-label="给 AI 的请求"></textarea>' +
      '<button class="send" type="button" data-ai-send aria-label="发送">' + I('arrowR', 14) + '</button></div>' +
      '<div class="ai-note">本地确定性解析，不联网、不调用模型。它证明交互与写入链路，不代表模型能力。</div></div></div>';
    const cfg = S.aiCfgOpen ? aiConfigHTML() : '';
    if (mobile) {
      return '<div class="m-app" style="position:relative;inset:auto;height:100%"><div class="m-sub-top"><button class="iconbtn" type="button" data-back aria-label="返回">' + I('arrowL', 19) + '</button><b>AI 助手</b><span class="sp"></span></div>' +
        '<div class="m-acc" style="position:relative">' + inner.replace('ai-main', '') + '</div>' + cfg + '</div>';
    }
    return '<div class="page"><div class="ai">' + inner + '</div>' + cfg + '</div>';
  };

  function aiConfigHTML() {
    const c = S.aiCfg || (S.aiCfg = { enabled: S.aiOn, provider: 'local', base: 'https://api.anthropic.com', key: '', model: '手动输入', manual: 'claude-sonnet-5-5' });
    c.enabled = S.aiOn;
    return '<div class="ai-config"><div class="ai-config-in">' +
      '<div class="section-h"><b>配置</b><button type="button" data-cfgclose>收起</button></div>' +
      '<button class="field" type="button" data-aien><span class="fk">启用 AI 助手</span><span class="fv"><span class="sw' + (S.aiOn ? ' on' : '') + '"></span></span></button>' +
      (S.aiOn ? '<div style="display:grid;grid-template-columns:1fr 1fr;gap:10px;margin-top:12px">' +
        '<label style="font-size:10.5px;color:var(--muted)">Provider<select data-c="provider" style="display:block;width:100%;height:32px;margin-top:4px;border:1px solid var(--border);border-radius:6px;background:var(--surface);font-size:12px"><option value="local"' + (c.provider === 'local' ? ' selected' : '') + '>本地解析（无模型）</option><option value="openai"' + (c.provider === 'openai' ? ' selected' : '') + '>OpenAI 兼容</option><option value="anthropic"' + (c.provider === 'anthropic' ? ' selected' : '') + '>Anthropic</option></select></label>' +
        '<label style="font-size:10.5px;color:var(--muted)">Base URL<input data-c="base" value="' + esc(c.base) + '" style="display:block;width:100%;height:32px;margin-top:4px;border:1px solid var(--border);border-radius:6px;padding:0 8px;font-size:12px;background:var(--surface)"></label>' +
        '<label style="font-size:10.5px;color:var(--muted)">API Key<input type="password" data-c="key" placeholder="sk-…" value="' + esc(c.key) + '" style="display:block;width:100%;height:32px;margin-top:4px;border:1px solid var(--border);border-radius:6px;padding:0 8px;font-size:12px;background:var(--surface)"></label>' +
        '<label style="font-size:10.5px;color:var(--muted)">Model<input data-c="manual" value="' + esc(c.manual) + '" style="display:block;width:100%;height:32px;margin-top:4px;border:1px solid var(--border);border-radius:6px;padding:0 8px;font-size:12px;background:var(--surface)"></label>' +
        '</div><div style="display:flex;align-items:center;gap:8px;margin-top:12px"><button class="btn sm" type="button" data-detect>检测可用模型</button><span style="font-size:11px;color:var(--muted)" data-det>未检测</span></div>' +
        '<div class="checkrow"><span class="i ok">' + I('check', 12) + '</span><span>本地解析</span><span class="sp"></span><span class="v">可用</span></div>' +
        '<div class="checkrow"><span class="i bad">' + I('x', 12) + '</span><span>远端模型</span><span class="sp"></span><span class="v">需要有效 Key，原型不联网</span></div>' : '') +
      '<div class="hint">关闭后，顶栏与「我的」中的 AI 入口同时消失。写入合同不变：理解 → 提案 → 审阅 → 应用 → 写入。</div>' +
      '</div></div>';
  }

  function renderMsg(m, i) {
    if (m.role === 'user') return '<div class="ai-user"><div class="b">' + esc(m.text) + '</div></div>';
    const p = m.prop;
    if (!p) return '';
    const total = p.items.length;
    return '<div class="ai-out"><div class="lbl">' + I('spark', 12) + '提案 · ' + total + ' 项变更</div>' +
      '<div class="prop"><div class="prop-h"><span class="b">变更清单</span><span class="sp"></span><span class="nb">尚未写入任何数据</span></div>' +
      '<div class="prop-b">' + p.items.map((it, j) => propItem(it, i, j)).join('') + '</div>' +
      '<div class="prop-f"><span class="hint">' + (p.applied ? '已应用 · 可撤销' : '只有「应用」会写入 Domain') + '</span><div class="sp"></div>' +
      (p.applied ? '<button class="btn sm" type="button" data-aiundo="' + i + '">撤销</button>' : '<button class="btn sm" type="button" data-aicancel="' + i + '">取消</button><button class="btn primary sm" type="button" data-ai-apply="' + i + '">应用 ' + total + ' 项</button>') +
      '</div></div></div>';
  }

  function propItem(it, mi, j) {
    const icon = it.kind === 'todo' ? 'listCheck' : it.kind === 'event' ? 'calendar' : it.kind === 'sub' ? 'layers' : 'squareCheck';
    const meta = [];
    if (it.cal) meta.push('<span class="chip"><span style="width:6px;height:6px;border-radius:50%;background:' + DS.cat(it.cal).col + ';display:inline-block"></span>' + esc(DS.calName(it.cal)) + '</span>');
    if (it.due) meta.push('<span class="chip">截止 ' + esc(it.due) + '</span>');
    if (it.when) meta.push('<span class="chip">' + esc(it.when) + '</span>');
    if (it.remind) meta.push('<span class="chip">' + esc(it.remind) + '</span>');
    if (it.forTodo) meta.push('<span class="chip">对象「' + esc(it.forTodo) + '」</span>');
    return '<div class="prop-i"><span class="fi">' + I(icon, 12) + '</span><span class="tx">' + esc(it.text) + '<span class="meta">' + meta.join('') + '</span></span></div>';
  }

  /* deterministic local proposal engine — real parsing, no fake model */
  function propose(text) {
    const t = text.trim();
    const items = [];
    const defaultCal = DS.D.defaultCal;
    // split into clauses on Chinese separators
    const clauses = t.split(/[，,。；;]\s*/).filter(Boolean);

    // nested: "把 X 安排在 ..."
    const arrangeM = t.match(/把\s*「?([^」\"，,]*?)」?\s*(?:安排|放到|放在|排到)\s*(?:在|到)?\s*(.+)$/);
    if (arrangeM) {
      const target = arrangeM[1].trim();
      const rest = arrangeM[2];
      const p = DS.parseWhen(rest);
      const todo = DS.D.todos.find((x) => x.title.includes(target) || target.includes(x.title));
      if (p.date && p.start) {
        items.push({ kind: 'alloc', text: (todo ? '为「' + todo.title + '」' : '为「' + target + '」') + '新增计划执行 ' + DS.U2.rel(p.date) + ' ' + p.start + '–' + p.end + '（不改变截止）', when: DS.U2.rel(p.date) + ' ' + p.start + '–' + p.end, cal: todo ? todo.cal : defaultCal, forTodo: todo ? todo.title : null, data: { date: p.date, start: p.start, end: p.end, match: todo ? todo.id : target } });
      } else if (p.date) {
        items.push({ kind: 'alloc', text: '为「' + target + '」安排到 ' + DS.U2.rel(p.date) + ' 09:00–10:00（不改变截止）', when: DS.U2.rel(p.date) + ' 09:00–10:00', cal: todo ? todo.cal : defaultCal, data: { date: p.date, start: '09:00', end: '10:00', match: todo ? todo.id : target } });
      } else {
        items.push({ kind: 'warn', text: '没能识别出安排的时间，请补充「明天下午三点」这样的时段', meta: [] });
      }
      return { items };
    }

    let hasEvent = /日程|会议|约会|评审|上课|面试/.test(t);
    let hasSub = /拆(成|分|解)|子任务|分解/.test(t);
    const p = DS.parseWhen(t);
    const remindM = t.match(/提前\s*([\d一二三四五六七八九十]+)\s*(分钟|小时|天)/);
    const remind = remindM ? (+remindM[1] || 0) + ' ' + remindM[2] + '前' : null;

    if (hasSub) {
      const parentM = t.match(/把\s*「?([^」\"，,]*?)」?\s*拆/);
      const parent = parentM ? DS.D.todos.find((x) => x.title.includes(parentM[1].trim())) : null;
      const parts = clauses.slice(1).map((c) => c.replace(/^(拆成|分成|分为)/, '').trim()).filter(Boolean);
      const subs = (parts.length ? parts : ['收集资料', '写初稿', '校对']).slice(0, 4);
      subs.forEach((s) => items.push({ kind: 'sub', text: '为' + (parent ? '「' + parent.title + '」' : '目标待办') + ' 添加子任务「' + s + '」', forTodo: parent ? parent.title : null, data: { parent: parent ? parent.id : null, title: s } }));
      return { items };
    }

    // location is pulled out before the title so it does not linger in the name
    const locM = t.match(/(?:在\s*)?((?:会议室|办公室|医院|家)(?:\s?[A-Za-z0-9]+)?)/);
    const loc = locM ? locM[1].replace(/\s+/g, ' ').trim() : null;
    const base = locM ? t.replace(locM[0], ' ') : t;

    // title = text without date words
    let title = base
      .replace(/^(创建|新建|安排|添加)?\s*(待办|日程)\s*[:：]?\s*/, '')
      .replace(/(今天|明天|后天|大后天|周末|下周[一二三四五六日天]?|周[一二三四五六日天]|\d+月\d+[日号]|\d+[日号])/g, '')
      .replace(/(上午|下午|晚上|中午|早上)?\s*[\d一二两三四五六七八九十]+\s*(?:[:：点时]\s*(?:半|[\d一二两三四五六七八九十]*)?|点)/g, '')
      .replace(/提前\s*[\d一二三四五六七八九十]+\s*(分钟|小时|天)/g, '')
      .replace(/提醒我?/g, '')
      .replace(/(创建|新建|安排|添加|记下|记一下)/g, '')
      .replace(/(一个|一条|一下)/g, '')
      .replace(/[，,。；;]/g, ' ')
      .replace(/\s+/g, ' ').trim();
    title = title.replace(/^[在\s，,、:：]+|[\s，,、:：]+$/g, '').replace(/\s+/g, ' ').trim();
    if (!title) title = '未命名事项';

    if (hasEvent && p.date) {
      const start = p.start || '09:00';
      const end = p.end || DS.U2.clock(DS.U2.mins(start) + 60);
      items.push({ kind: 'event', text: '创建日程「' + title + '」 ' + DS.U2.rel(p.date) + ' ' + start + '–' + end, when: DS.U2.rel(p.date) + ' ' + start + '–' + end, cal: defaultCal, remind, data: { title, date: p.date, start, end, loc } });
      if (p.date !== DS.U2.TODAY && /提醒/.test(t)) items.push({ kind: 'event-note', text: '提醒 ' + remind + '（' + esc(defaultCal) + ' 日历）', cal: defaultCal, remind });
    } else if (hasEvent) {
      items.push({ kind: 'warn', text: '识别为日程，但缺少日期时间；请补充「周四 10:00」这样的信息', data: {} });
    } else {
      const due = p.date ? (p.start ? '截止 ' + DS.U2.rel(p.date) + ' ' + p.start : '截止 ' + DS.U2.rel(p.date)) : null;
      items.push({ kind: 'todo', text: '创建待办「' + title + '」' + (due ? ' ' + due : '（无截止）'), due, when: p.date ? DS.U2.rel(p.date) + (p.start ? ' ' + p.start : '') : null, cal: defaultCal, remind: /提醒/.test(t) && p.date ? remind : null,
        data: { title, due: p.date ? { kind: p.start ? 'datetime' : 'date', date: p.date, time: p.start || null } : { kind: 'none' }, remind: /提醒/.test(t) && remindM ? (+remindM[1] * (remindM[2] === '小时' ? 60 : remindM[2] === '天' ? 1440 : 1)) : null } });
      return { items };
    }
    return { items };
  }

  DS.parseWhen = function (s) {
    const p = {};
    const base = DS.U2.TODAY;
    const dateM = s.match(/(今天|明天|后天|大后天)/);
    if (dateM) p.date = DS.U2.addD(base, { 今天: 0, 明天: 1, 后天: 2, 大后天: 3 }[dateM[1]]);
    const mdM = s.match(/(\d{1,2})月(\d{1,2})[日号]/);
    if (mdM) { const y = +base.slice(0, 4); let d = new Date(y, +mdM[1] - 1, +mdM[2]); if (d.getMonth() + 1 < +base.slice(5, 7)) d = new Date(y + 1, +mdM[1] - 1, +mdM[2]); p.date = DS.U2.isoOf(d); }
    const wM = s.match(/(下?周|星期)([一二三四五六日天])/);
    if (wM) {
      const target = wM[2] === '日' || wM[2] === '天' ? 0 : '一二三四五六'.indexOf(wM[2]) + 1;
      const tgt = target === 0 ? 6 : target - 1; const cur = DS.U2.mondayIndex(base);
      let d = (tgt - cur + 7) % 7; if (d === 0) d = 7; if (wM[1].startsWith('下')) d += 7;
      p.date = DS.U2.addD(base, d);
    }
    if (s.includes('周末') && !p.date) { p.date = DS.U2.addD(base, 6 - DS.U2.mondayIndex(base) + 5); }
    const tM = s.match(/(上午|下午|晚上|中午|早上)?\s*([\d一二两三四五六七八九十]{1,2})(?:[:：点时])(半|[\d一二两三四五六七八九十]{1,2})?/);
    if (tM) {
      let h = DS.cn2nNum(tM[2]); if ((tM[1] === '下午' || tM[1] === '晚上') && h < 12) h += 12; if (tM[1] === '中午' && h < 11) h += 12;
      const mi = tM[3] === '半' ? 30 : tM[3] ? DS.cn2nNum(tM[3]) : 0;
      p.start = DS.U2.clock(h * 60 + mi);
    }
    const rangeM = s.match(/([\d]{1,2}:[\d]{2})\s*[–\-~至到]\s*([\d]{1,2}:[\d]{2})/);
    if (rangeM) { p.start = rangeM[1]; p.end = rangeM[2]; }
    if (p.start && !p.end) p.end = DS.U2.clock(DS.U2.mins(p.start) + 60);
    return p;
  };
  DS.cn2nNum = function (s) {
    if (/^\d+$/.test(s)) return +s;
    const M = { 零: 0, 一: 1, 二: 2, 两: 2, 三: 3, 四: 4, 五: 5, 六: 6, 七: 7, 八: 8, 九: 9, 十: 10 };
    if (s === '十') return 10; if (s.length === 2 && s[0] === '十') return 10 + (M[s[1]] || 0); if (s.length === 2 && s[1] === '十') return (M[s[0]] || 0) * 10;
    let n = 0; for (const c of s) n = n * 10 + (M[c] || 0); return n;
  };

  DS.propose = propose;

  /* apply proposals — the only write path */
  function applyProposal(i) {
    const m = S.aiLog[i]; if (!m || !m.prop || m.prop.applied) return;
    const before = JSON.parse(JSON.stringify({ todos: DS.D.todos, events: DS.D.events }));
    const applied = [];
    m.prop.items.forEach((it) => {
      if (it.kind === 'todo' && it.data && it.data.title) {
        const t = { id: DS.uid('t'), title: it.data.title, notes: '', cal: it.cal, priority: 0, tags: [],
          due: it.data.due && it.data.due.kind !== 'none' ? it.data.due : { kind: 'none' }, repeat: 'none', allocs: [], reminders: it.data.remind != null ? [{ id: DS.uid('r'), offset: it.data.remind }] : [], subtasks: [], attach: [], done: false, ai: true };
        DS.D.todos.unshift(t); applied.push(t.id);
      } else if (it.kind === 'event' && it.data && it.data.date) {
        const e = { id: DS.uid('e'), title: it.data.title, notes: '', loc: it.data.loc || '', cal: it.cal, tags: [], start: it.data.date + 'T' + it.data.start, end: it.data.date + 'T' + it.data.end, allDay: false, repeat: 'none', reminders: it.remind ? [{ id: DS.uid('r'), offset: 15 }] : [], exdates: [], attach: [], ai: true };
        DS.D.events.unshift(e); applied.push(e.id);
      } else if (it.kind === 'sub') {
        const parent = it.data.parent ? DS.todo(it.data.parent) : DS.D.todos.find((x) => x.title.includes(it.data.title)) ;
        const p = parent || DS.D.todos[0];
        if (p) { p.subtasks = p.subtasks || []; p.subtasks.push({ id: DS.uid('s'), title: it.data.title, done: false }); applied.push(p.id); }
      } else if (it.kind === 'alloc') {
        const t = DS.todo(it.data.match) || DS.D.todos.find((x) => x.title.includes(it.data.match));
        if (t) { t.allocs = (t.allocs || []).filter((x) => x.date < DS.U2.TODAY); t.allocs.push({ id: DS.uid('a'), date: it.data.date, start: it.data.start, end: it.data.end }); applied.push(t.id); }
      }
    });
    m.prop.applied = true;
    m.prop.snapshot = before;
    DS.persist(); DS.render();
    DS.toast('已应用 ' + applied.length + ' 项变更', '撤销', () => {
      DS.D.todos = m.prop.snapshot.todos; DS.D.events = m.prop.snapshot.events;
      m.prop.applied = false; m.prop.snapshot = null; DS.persist(); DS.render();
    });
  }

  DS.bindAI = function (root) {
    const feed = root.querySelector('[data-aifeed]');
    const scrollEnd = () => { if (feed) feed.scrollTop = feed.scrollHeight; };
    const send = () => {
      const ta = root.querySelector('[data-ai-in]');
      const text = (ta.value || '').trim();
      if (!text) return;
      if (!S.aiOn) return;
      S.aiLog.push({ role: 'user', text });
      const prop = propose(text);
      S.aiLog.push({ role: 'assistant', prop });
      ta.value = '';
      DS.persist(); DS.render();
      setTimeout(scrollEnd, 30);
    };
    const ta = root.querySelector('[data-ai-in]');
    ta.onkeydown = (e) => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); send(); } };
    ta.oninput = () => { ta.style.height = 'auto'; ta.style.height = Math.min(120, ta.scrollHeight) + 'px'; };
    root.querySelector('[data-ai-send]').onclick = send;
    root.querySelectorAll('[data-ex]').forEach((b) => b.onclick = () => { const el = root.querySelector('[data-ai-in]'); if (el) { el.value = b.dataset.ex; el.dispatchEvent(new Event('input')); send(); } });
    root.querySelectorAll('[data-ai-apply]').forEach((b) => b.onclick = () => applyProposal(+b.dataset.aiApply));
    root.querySelectorAll('[data-aicancel]').forEach((b) => b.onclick = () => { S.aiLog[+b.dataset.aicancel].prop = null; DS.persist(); DS.render(); });
    root.querySelectorAll('[data-aiundo]').forEach((b) => b.onclick = () => {
      const m = S.aiLog[+b.dataset.aiundo];
      if (m && m.prop.snapshot) { DS.D.todos = m.prop.snapshot.todos; DS.D.events = m.prop.snapshot.events; m.prop.applied = false; m.prop.snapshot = null; DS.persist(); DS.render(); }
    });
    root.querySelectorAll('[data-aicfg]').forEach((b) => b.onclick = () => { S.aiCfgOpen = !S.aiCfgOpen; DS.render(); });
    root.querySelectorAll('[data-cfgclose]').forEach((b) => b.onclick = () => { S.aiCfgOpen = false; DS.render(); });
    root.querySelectorAll('[data-aien]').forEach((b) => b.onclick = () => { S.aiOn = !S.aiOn; DS.persist(); DS.render(); });
    root.querySelectorAll('[data-c]').forEach((el) => el.oninput = () => {
      const c = S.aiCfg || (S.aiCfg = {}); c[el.dataset.c] = el.value;
    });
    const det = root.querySelector('[data-detect]');
    if (det) det.onclick = () => {
      const lab = root.querySelector('[data-det]'); if (lab) lab.textContent = '检测中…';
      setTimeout(() => { if (lab) lab.textContent = '本地解析可用 · 远端需有效 Key'; }, 600);
    };
    const back = root.querySelector('[data-back]'); if (back) back.onclick = () => {
      S.aiOpen = false; S.meSub = null;
      if (S.mobileStack && S.mobileStack.length) S.mobileStack.pop();
      DS.render();
    };
    setTimeout(scrollEnd, 20);
  };
  /* ================= Mobile 我的 ================= */
  const ME_GROUPS = [
    { cap: '账号与服务', items: [['account', '账号与同步', 'user'], ['ai', 'AI 助手', 'spark']] },
    { cap: '管理', items: [['cal', '日历', 'calendar'], ['tags', '标签', 'tag'], ['trash', '回收站', 'trash']] },
    { cap: '偏好', items: [['appearance', '外观', 'sun'], ['todo', '待办', 'listCheck'], ['notify', '通知', 'bell']] },
    { cap: '数据与应用', items: [['data', '数据', 'archive'], ['about', '关于', 'info']] },
  ];

  DS.meView = function () {
    const a = S.account;
    const accName = DS.ACCENTS.find((x) => x.id === S.accent) || DS.ACCENTS[0];
    const vals = {
      account: a.loggedIn ? a.email : '未登录', ai: S.aiOn ? '已启用' : '已关闭',
      cal: DS.D.calendars.length + ' 个日历', tags: DS.D.tags.length + ' 个标签', trash: DS.D.trash.length + ' 项',
      appearance: (S.theme === 'system' ? '跟随系统' : S.theme === 'dark' ? '深色' : '浅色') + ' · ' + accName.zh,
      todo: S.showDone ? '显示已完成' : '隐藏已完成', notify: '系统通知', data: 'ICS · 备份', about: 'R9.1',
    };
    return '<div class="m-app"><div class="m-top"><h1>我的</h1></div><div class="m-scroll"><div class="m-me">' +
      '<button class="acct" type="button" data-me="account" style="width:100%">' +
      '<span class="av">' + (a.loggedIn ? esc((a.email[0] || 'D').toUpperCase()) : '?') + '</span>' +
      '<span class="t"><b>' + (a.loggedIn ? '本地账号' : '未登录') + '</b><span><span class="syncdot" style="background:' + (S.sync.state === 'synced' ? 'var(--ok)' : 'var(--warn)') + '"></span>' + (a.loggedIn ? esc(a.email) : '登录后可在设备间同步') + '</span></span>' +
      '<span class="chev">' + I('chevR', 12) + '</span></button>' +
      ME_GROUPS.map((g) => '<div class="grp2"><div class="cap">' + g.cap + '</div>' + g.items.map(([id, label, icon]) =>
        '<button class="ent" type="button" data-me="' + id + '"><span class="i">' + I(icon, 17) + '</span><span class="t">' + label + '</span><span class="v">' + esc(vals[id] || '') + '</span><span class="chev">' + I('chevR', 12) + '</span></button>').join('') + '</div>').join('') +
      '</div></div></div>';
  };

  DS.bindMe = function (root) {
    root.querySelectorAll('[data-me]').forEach((b) => b.onclick = () => {
      const k = b.dataset.me;
      if (k === 'account') { S.accountOpen = true; S.mobileStack.push({ kind: 'account' }); }
      else if (k === 'ai') { S.aiOpen = true; S.mobileStack.push({ kind: 'ai' }); }
      else if (k === 'data' || k === 'trash' || k === 'about') { S.settings = { open: true, section: k }; S.mobileStack.push({ kind: 'settings' }); }
      else { S.settings = { open: true, section: k === 'cal' ? 'calendar' : k === 'tags' ? 'tags' : k }; S.mobileStack.push({ kind: 'settings' }); }
      DS.render();
    });
  };
})();

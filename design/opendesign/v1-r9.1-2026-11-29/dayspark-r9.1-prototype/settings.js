/* DaySpark R9.1 · Settings — nine fixed sections, formals management, nothing fake. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  const SECTIONS = [
    { id: 'general', label: '通用', icon: 'settings' },
    { id: 'appearance', label: '外观', icon: 'sun' },
    { id: 'todo', label: '待办', icon: 'listCheck' },
    { id: 'calendar', label: '日历', icon: 'calendar' },
    { id: 'tags', label: '标签', icon: 'tag' },
    { id: 'data', label: '数据', icon: 'archive' },
    { id: 'notify', label: '通知', icon: 'bell' },
    { id: 'trash', label: '回收站', icon: 'trash' },
    { id: 'about', label: '关于', icon: 'info' },
  ];
  DS.SECTIONS = SECTIONS;
  const themeLabel = () => (S.theme === 'system' ? '跟随系统' : S.theme === 'dark' ? '深色' : '浅色');
  const accentObj = () => DS.ACCENTS.find((a) => a.id === S.accent) || DS.ACCENTS[0];
  const langLabel = () => (S.lang === 'zh' ? '简体中文' : S.lang === 'en' ? 'English' : '跟随系统');
  const startupLabel = () => ({ today: '今天', todo: '待办', calendar: '日历' })[S.startup] || '今天';

  /* ---------- sections ---------- */
  function general() {
    return '<div class="set-head"><div><h2>通用</h2><p>六项状态总览与快捷入口。这里不复制第二套控件——每一项都跳到它真正所在的分类。</p></div></div>' +
      '<div class="ovw">' +
      [['主题', themeLabel(), 'appearance'], ['强调色', accentObj().zh, 'appearance'], ['语言', langLabel(), 'appearance'], ['启动页面', startupLabel(), 'appearance'],
      ['默认日历', DS.calName(DS.D.defaultCal), 'calendar'], ['已完成待办', S.showDone ? '显示' : '隐藏', 'todo']].map(([k, v, sec]) =>
        '<button class="ovw-row" type="button" data-goto="' + sec + '"><span class="k">' + k + '</span><span class="v">' + esc(v) + '</span>' + I('chevR', 12) + '</button>').join('') +
      '</div>' +
      '<div class="section"><div class="section-h"><b>当前状态</b></div>' +
      '<div class="page-card" style="margin-top:4px;display:flex;flex-direction:column;gap:7px">' +
      '<div style="display:flex;align-items:center;gap:8px"><span class="syncdot" style="background:var(--ok)"></span><span>同步：' + (S.account.loggedIn ? '已登录 · 最近同步 ' + S.sync.last : '未登录 · 数据只在本机') + '</span></div>' +
      '<div style="display:flex;align-items:center;gap:8px;color:var(--muted)"><span class="syncdot" style="background:var(--ok)"></span><span>AI：' + (S.aiOn ? '已启用（' + (S.aiCfgOpen ? '手动模型' : '本地解析') + '）' : '已关闭，入口隐藏') + '</span></div>' +
      '<div style="display:flex;align-items:center;gap:8px;color:var(--muted)"><span class="syncdot" style="background:var(--warn)"></span><span>数据：' + DS.D.todos.length + ' 条待办 · ' + DS.D.events.length + ' 个日程 · 回收站 ' + DS.D.trash.length + ' 项</span></div>' +
      '</div></div>' +
      '<div class="glyphs">' + [['←', '返回一层', '页面/子页'], ['×', '关闭', '临时表面/Inspector'], ['⌄ ›', '展开收起', '仅分组'], ['⋯', '更多', '低频动作']].map(([g, n, d]) =>
        '<div class="glyph"><div class="g">' + g + '</div><div class="n">' + n + '</div><div class="d">' + d + '</div></div>').join('') + '</div>';
  }

  function appearance() {
    const themes = [['system', '跟随系统'], ['light', '浅色'], ['dark', '深色']];
    return '<div class="set-head"><div><h2>外观</h2><p>主题是三种取值，不是「深色开关」。强调色只换一个强调对，纸面与墨色不动。</p></div></div>' +
      '<div class="themecards">' + themes.map(([k, l]) => {
        const light = k === 'dark' ? false : true;
        return '<button class="thc' + (S.theme === k ? ' on' : '') + '" type="button" data-th="' + k + '"><div class="pv" style="background:' + (k === 'dark' ? '#131311' : k === 'system' ? 'linear-gradient(90deg,#FCFCFA 50%,#131311 50%)' : '#FCFCFA') + '">' +
          '<div class="box" style="background:' + (k === 'light' ? '#FFFFFF' : k === 'dark' ? '#1A1B18' : 'linear-gradient(90deg,#FFFFFF 50%,#1A1B18 50%)') + '"></div></div><span class="lb">' + l + (S.theme === k ? ' ' + I('check', 10) : '') + '</span></button>';
      }).join('') + '</div>' +
      '<div class="section"><div class="section-h"><b>强调色 · 7 套预设</b></div><div class="acents">' + DS.ACCENTS.map((a) =>
        '<button class="ac' + (S.accent === a.id ? ' on' : '') + '" type="button" data-ac="' + a.id + '"><i style="background:' + (DS.isDark() ? a.dark : a.light) + '"></i><span>' + a.zh + '</span></button>').join('') + '</div>' +
      '<div class="note">强调色只出现在「现在」、选中日期和主操作上，全屏不超过两处。</div></div>' +
      '<div class="section"><div class="section-h"><b>语言</b></div>' +
      '<button class="field" type="button" data-lang><span class="fk">界面语言</span><span class="fv">' + langLabel() + I('chevR', 11) + '</span></button></div>' +
      '<div class="section"><div class="section-h"><b>启动页面</b></div><div class="quick">' + [['today', '今天'], ['todo', '待办'], ['calendar', '日历']].map(([k, l]) =>
        '<button type="button" data-start="' + k + '"' + (S.startup === k ? ' class="on"' : '') + '>' + l + '</button>').join('') + '</div>' +
      '<div class="note">启动页面只决定应用打开时落在哪一页；不影响默认日历。</div></div>';
  }

  function todoSec() {
    return '<div class="set-head"><div><h2>待办</h2><p>只暴露真正改变浏览体验的偏好。</p></div></div>' +
      '<button class="field" type="button" data-tgl="showDone"><span class="fk">显示已完成待办</span><span class="fv"><span class="sw' + (S.showDone ? ' on' : '') + '"></span></span></button>' +
      '<div class="note" style="padding:8px 2px 0">完成后原位保留约 5 秒并提供撤销，再回到分组。撤销同时恢复本次刚取消的未来计划执行。</div>' +
      '<div class="section"><div class="section-h"><b>列表密度</b></div>' +
      '<button class="field" type="button" data-lie="meta"><span class="fk">显示行元信息</span><span class="fv"><span class="sw' + (S.todoPref.meta ? ' on' : '') + '"></span></span></button>' +
      '<button class="field" type="button" data-lie="due"><span class="fk">显示截止提示</span><span class="fv"><span class="sw' + (S.todoPref.due ? ' on' : '') + '"></span></span></button></div>' +
      '<div class="section"><div class="section-h"><b>说明</b></div><div class="note">六件事（Six Things）不是 R9.1 的正式能力，也不再宣传。待办的三种模式是「未安排 / 全部 / 截止」。</div></div>';
  }

  function calendars() {
    const colors = DS.D.calendars.length;
    return '<div class="set-head"><div><h2>日历</h2><p>进入就是列表，不做「管理日历 › 再跳一层」。默认日历用于新建对象的归属。</p></div>' +
      '<button class="btn primary" type="button" data-newcal>' + I('plus', 13) + '新建日历</button></div>' +
      '<div class="det-list" style="border:1px solid var(--border);border-radius:7px;overflow:hidden;margin-top:14px;background:var(--surface)">' +
      DS.D.calendars.map((c) => '<div class="colrow" style="padding:0 12px">' +
        '<span class="csw" style="background:' + (DS.isDark() ? c.dcolor : c.color) + '"></span>' +
        '<span class="nm">' + esc(c.name) + '<span class="ty" style="display:block">' + DS.D.todos.filter((t) => t.cal === c.id).length + ' 条待办 · ' + DS.D.events.filter((e) => e.cal === c.id).length + ' 个日程</span></span>' +
        (c.id === DS.D.defaultCal ? '<span class="def">默认</span>' : '<button class="btn sm ghost" type="button" data-setdef="' + c.id + '">设为默认</button>') +
        '<button class="ic" type="button" data-cmenu="' + c.id + '" aria-label="日历动作">' + I('dots', 13) + '</button></div>').join('') + '</div>' +
      '<div class="ok-note">新建对象使用默认日历；删除非空日历时只能「移动内容」或「把内容移入回收站」。不显示 Todo-only 计数。</div>';
  }

  function tags() {
    return '<div class="set-head"><div><h2>标签</h2><p>横向分类，待办与日程都可以关联。</p></div><button class="btn primary" type="button" data-newtag>' + I('plus', 13) + '新建标签</button></div>' +
      '<div class="det-list" style="border:1px solid var(--border);border-radius:7px;overflow:hidden;margin-top:14px;background:var(--surface)">' +
      DS.D.tags.map((t) => {
        const used = DS.D.todos.filter((x) => (x.tags || []).includes(t.name)).length + DS.D.events.filter((x) => (x.tags || []).includes(t.name)).length;
        return '<div class="colrow" style="padding:0 12px;height:46px"><span class="csw" style="background:' + t.color + '"></span><span class="nm">' + esc(t.name) + '<span class="ty" style="display:block">' + used + ' 个对象</span></span>' +
          '<button class="ic" type="button" data-tedit="' + t.id + '" aria-label="编辑标签 ' + esc(t.name) + '">' + I('edit', 13) + '</button>' +
          '<button class="ic" type="button" data-tdel="' + t.id + '" aria-label="删除标签 ' + esc(t.name) + '">' + I('trash', 13) + '</button></div>';
      }).join('') + '</div><div class="ok-note">删除标签只解除它与对象的关系，不删除对象。</div>';
  }

  function data() {
    const backupReady = true;
    return '<div class="set-head"><div><h2>数据</h2><p>四个独立工作流，所以用任务卡而不是四行普通设置。</p></div></div>' +
      '<div class="task-cards">' +
      '<button class="tcard" type="button" data-task="import"><span class="hi">' + I('upload', 15) + '<b>导入 ICS</b></span><p>外部日历互操作：选文件、选目标日历、预览、导入、结果。</p><span class="go2">开始导入 ' + I('arrowR', 11) + '</span></button>' +
      '<button class="tcard" type="button" data-task="export"><span class="hi">' + I('download', 15) + '<b>导出 ICS</b></span><p>把日程与带截止的待办导出为 .ics，供其他日历应用导入。</p><span class="go2">生成 .ics ' + I('arrowR', 11) + '</span></button>' +
      '<button class="tcard" type="button" data-task="backup"><span class="hi">' + I('archive', 15) + '<b>导出 DaySpark Backup</b></span><p>完整迁移：待办、日程、计划执行、标签、日历、附件索引。</p><span class="go2">下载备份 ' + I('arrowR', 11) + '</span></button>' +
      '<button class="tcard" type="button" data-task="restore"><span class="hi">' + I('flip', 15) + '<b>从 Backup 恢复</b></span><p>先验证文件与摘要，再确认覆盖。这不是 Merge。</p><span class="go2">选择备份文件 ' + I('arrowR', 11) + '</span></button>' +
      '</div>' +
      '<div class="backup-line" style="margin-top:14px">' + I('alert', 12) + '<span>备份覆盖：待办 / 日程 / 计划执行 / 任务实例状态 / 标签 / 日历 / 附件索引。恢复前会校验版本与对象数量。</span></div>' +
      '<div class="section"><div class="section-h"><b>上次操作</b></div><div class="note">' + (DS.D.meta.backupAt ? '上次备份：' + esc(DS.D.meta.backupAt) : '本次会话还没有导出备份。') + '</div></div>';
  }

  function notify() {
    const support = { notif: typeof Notification !== 'undefined', permission: typeof Notification !== 'undefined' ? Notification.permission : 'unsupported' };
    return '<div class="set-head"><div><h2>通知</h2><p>这一栏始终存在；内容随平台能力变化，IA 不会因此少一项。</p></div></div>' +
      '<div class="page-card" style="margin-top:12px;display:flex;flex-direction:column;gap:8px">' +
      '<div style="display:flex;align-items:center;gap:8px"><span class="syncdot" style="background:' + (support.notif ? 'var(--ok)' : 'var(--warn)') + '"></span><span>' + (support.notif ? '本平台支持系统通知' : '本平台不支持系统通知，仅在应用内提示') + '</span></div>' +
      '<div style="font-size:11.5px;color:var(--muted);line-height:1.6">权限状态：' + ({ granted: '已允许', denied: '已拒绝', default: '尚未询问', unsupported: '不可用' })[support.permission] + '</div>' +
      (support.notif && support.permission === 'default' ? '<button class="btn sm" type="button" data-perm style="align-self:flex-start">请求权限</button>' : '') +
      '</div>' +
      '<div class="section"><div class="section-h"><b>提醒动作</b></div><div class="note">通知支持：打开、标为完成、稍后提醒。重复对象的通知必须携带 occurrence identity，不能只靠系列 ID。</div></div>' +
      '<div class="section"><div class="section-h"><b>静默</b></div><button class="field" type="button" data-tgl="quiet"><span class="fk">同步提示保持安静</span><span class="fv"><span class="sw' + (S.quiet !== false ? ' on' : '') + '"></span></span></button></div>';
  }

  function trash() {
    const list = DS.D.trash;
    const rows = (kind) => list.filter((x) => x.kind === kind).map((x) => {
      const o = x.todo || x.event;
      return '<div class="tr-row"><span class="ic">' + I(kind === 'todo' ? 'listCheck' : 'calendar', 13) + '</span>' +
        '<span class="t"><b>' + esc(o.title) + '</b><span>' + (kind === 'todo' ? '待办' : '日程' + (o.repeat && o.repeat !== 'none' ? ' · 重复系列' : '')) + ' · ' + esc(DS.calName(o.cal)) + (kind === 'event' ? ' · 原时间 ' + U.mdShort(o.start.slice(0, 10)) : '') + ' · 删除于 ' + U.mdShort(x.at) + '</span></span>' +
        '<span class="tag2">' + (DS.cal(o.cal) ? '日历存在' : '日历已删除') + '</span>' +
        '<span class="b2"><button class="btn" type="button" data-restore="' + x.id + '">恢复</button><button class="btn ghost" type="button" data-pdel="' + x.id + '" style="color:var(--err)">永久删除</button></span></div>';
    }).join('');
    return '<div class="set-head"><div><h2>回收站</h2><p>恢复通常一次点击；只有永久删除与清空需要确认。</p></div>' +
      (list.length ? '<button class="btn danger" type="button" data-emptytrash">清空回收站</button>' : '') + '</div>' +
      '<div class="section"><div class="section-h"><b>待办</b><span style="font-size:11px;color:var(--muted)">' + list.filter((x) => x.kind === 'todo').length + '</span></div>' +
      '<div class="tr-list">' + (rows('todo') || '<div style="padding:12px;font-size:12px;color:var(--muted)">没有待办。</div>') + '</div></div>' +
      '<div class="section"><div class="section-h"><b>日程</b><span style="font-size:11px;color:var(--muted)">' + list.filter((x) => x.kind === 'event').length + '</span></div>' +
      '<div class="tr-list">' + (rows('event') || '<div style="padding:12px;font-size:12px;color:var(--muted)">没有日程。</div>') + '</div></div>' +
      '<div class="ok-note">恢复到一个原日历已删除的对象时，会先要求选择仍存在的日历，再写回。</div>';
  }

  function about() {
    return '<div class="set-head"><div><h2>关于</h2><p>版本、链接与许可都在这一页；查看许可时左栏仍停在「关于」。</p></div></div>' +
      '<div class="ver"><div class="logo">D</div><div class="t"><b>DaySpark</b><span>R9.1 · 2026.11 · 原型版本</span></div><button class="btn sm" type="button" data-check>检查更新</button></div>' +
      '<div class="section" style="padding-top:14px"><div class="section-h"><b>链接</b></div>' +
      '<div class="page-card" style="margin-top:0;display:flex;flex-direction:column;gap:0;padding:0">' +
      [['GitHub', 'https://github.com/liuchangchxy/dayspark'], ['反馈', 'https://github.com/liuchangchxy/dayspark/issues']].map(([n, u]) =>
        '<div style="display:flex;align-items:center;gap:8px;padding:11px 13px;border-bottom:1px solid var(--line2);font-size:12px">' +
        '<span style="flex:1">' + n + '<span style="display:block;font-size:10.5px;color:var(--muted)">' + esc(u) + '</span></span>' +
        '<button class="btn sm" type="button" data-copy="' + u + '">复制</button>' + I('external', 12) + '</div>').join('') + '</div></div>' +
      '<div class="section"><div class="section-h"><b>开源许可</b></div><div class="lic">DaySpark 使用 MIT 许可。第三方字体与图标库的许可条款可在 GitHub 仓库中查看。本原型不加载任何远程字体或 CDN 资源。</div>' +
      '<button class="btn sm" type="button" data-lic style="margin-top:8px">查看许可列表</button></div>' +
      '<div class="note" style="margin-top:16px">规格文档：DaySpark R9.1 最终产品与交互规格（冻结版）。视觉沿用 R9，不做新一版视觉重设计。</div>';
  }

  function body() {
    const id = S.settings.section;
    const map = { general, appearance, todo: todoSec, calendar: calendars, tags, data, notify, trash, about };
    return (map[id] || general)();
  }

  DS.settingsView = function () {
    const mobile = DS.isMobile();
    const id = S.settings.section;
    if (mobile) {
      return '<div class="m-app" style="position:relative;inset:auto;height:100%"><div class="m-sub-top"><button class="iconbtn" type="button" data-back aria-label="返回我的">' + I('arrowL', 19) + '</button><b>设置 · ' + (SECTIONS.find((x) => x.id === id) || SECTIONS[0]).label + '</b><span class="sp"></span></div>' +
        '<div class="m-acc-in" style="padding:12px 16px 24px">' + body() + '</div></div>';
    }
    return '<div class="page"><div class="set-wrap"><div class="set-nav"><div class="cap">设置</div>' +
      SECTIONS.map((s) => '<button type="button" data-sec="' + s.id + '"' + (id === s.id ? ' class="on"' : '') + '>' + I(s.icon, 14) + s.label +
        (s.id === 'trash' && DS.D.trash.length ? '<span class="cnt">' + DS.D.trash.length + '</span>' : '') + '</button>').join('') +
      '</div><div class="set-main"><div class="set-inner">' + body() + '</div></div></div></div>';
  };

  DS.bindSettings = function (root) {
    root.querySelectorAll('[data-sec]').forEach((b) => b.onclick = () => { S.settings.section = b.dataset.sec; DS.render(); });
    root.querySelectorAll('[data-goto]').forEach((b) => b.onclick = () => { S.settings.section = b.dataset.goto; DS.render(); });
    root.querySelectorAll('[data-th]').forEach((b) => b.onclick = () => { S.theme = b.dataset.th; applyTheme(); DS.persist(); DS.render(); });
    root.querySelectorAll('[data-ac]').forEach((b) => b.onclick = () => { S.accent = b.dataset.ac; applyTheme(); DS.persist(); DS.render(); });
    root.querySelectorAll('[data-start]').forEach((b) => b.onclick = () => { S.startup = b.dataset.start; DS.persist(); DS.render(); });
    const lang = root.querySelector('[data-lang]');
    if (lang) lang.onclick = () => {
      const opts = [['system', '跟随系统'], ['zh', '简体中文'], ['en', 'English']];
      DS.dialog({ title: '界面语言', width: 320, body: '<div class="quick" style="flex-direction:column;align-items:stretch">' + opts.map(([k, l]) =>
        '<button type="button" data-l="' + k + '" style="height:36px;justify-content:space-between' + (S.lang === k ? ';border-color:var(--ink);font-weight:600' : '') + '">' + l + (S.lang === k ? I('check', 12) : '') + '</button>').join('') + '</div>' +
        '<div class="ok-note">原型中切换语言只保存偏好；当前界面固定为简体中文。</div>',
        onMount: (r, c) => r.querySelectorAll('[data-l]').forEach((b) => b.onclick = () => {
          S.lang = b.dataset.l; DS.persist(); c(); DS.render();
          if (S.lang === 'en') DS.toast('语言偏好已保存；R9.1 原型界面仍为简体中文', null, null);
        }) });
    };
    root.querySelectorAll('[data-tgl]').forEach((b) => b.onclick = () => {
      S[b.dataset.tgl] = !S[b.dataset.tgl]; applyTheme(); DS.persist(); DS.render();
    });
    root.querySelectorAll('[data-lie]').forEach((b) => b.onclick = () => { const k = b.dataset.lie; S.todoPref[k] = !S.todoPref[k]; DS.persist(); DS.render(); });
    root.querySelectorAll('[data-newcal]').forEach((b) => b.onclick = () => editCalendar(null));
    root.querySelectorAll('[data-cmenu]').forEach((b) => b.onclick = () => {
      const c = DS.cal(b.dataset.cmenu);
      DS.menu(b, [{ label: '重命名 / 改颜色', icon: 'edit', fn: () => editCalendar(c) }, { label: '设为默认', icon: 'check', fn: () => { DS.D.defaultCal = c.id; DS.persist(); DS.render(); } },
      { label: '删除日历', icon: 'trash', danger: true, fn: () => deleteCalendar(c) }], c.name);
    });
    root.querySelectorAll('[data-setdef]').forEach((b) => b.onclick = () => {
    const prev = DS.D.defaultCal;
    DS.D.defaultCal = b.dataset.setdef; DS.persist(); DS.render();
    DS.toast('默认日历已改为「' + DS.calName(b.dataset.setdef) + '」', '撤销', () => { DS.D.defaultCal = prev; DS.persist(); DS.render(); });
  });
    root.querySelectorAll('[data-newtag]').forEach((b) => b.onclick = () => editTag(null));
    root.querySelectorAll('[data-tedit]').forEach((b) => b.onclick = () => editTag(DS.tag(b.dataset.tedit)));
    root.querySelectorAll('[data-tdel]').forEach((b) => b.onclick = () => {
      const t = DS.tag(b.dataset.tdel);
      DS.confirmAction('删除标签「' + t.name + '」？', '只解除它和对象的关联，待办与日程本身不受影响。', '删除标签', () => {
        DS.D.tags = DS.D.tags.filter((x) => x.id !== t.id);
        DS.D.todos.forEach((x) => { x.tags = (x.tags || []).filter((n) => n !== t.name); });
        DS.D.events.forEach((x) => { x.tags = (x.tags || []).filter((n) => n !== t.name); });
        DS.persist(); DS.render();
      });
    });
    root.querySelectorAll('[data-task]').forEach((b) => b.onclick = () => DS.dataFlow(b.dataset.task));
    root.querySelectorAll('[data-restore]').forEach((b) => b.onclick = () => DS.restoreTrash(b.dataset.restore));
    root.querySelectorAll('[data-pdel]').forEach((b) => b.onclick = () => {
      const x = DS.D.trash.find((y) => y.id === b.dataset.pdel);
      DS.confirmAction('永久删除？', '「' + esc((x.todo || x.event).title) + '」会从回收站彻底移除，无法撤销。', '永久删除', () => {
        DS.D.trash = DS.D.trash.filter((y) => y.id !== x.id); DS.persist(); DS.render();
      });
    });
    root.querySelectorAll('[data-emptytrash]').forEach((b) => b.onclick = () => {
      DS.confirmAction('清空回收站？', '共 ' + DS.D.trash.length + ' 项会被永久删除，无法撤销。', '清空回收站', () => {
        DS.D.trash = []; DS.persist(); DS.render();
      });
    });
    root.querySelectorAll('[data-copy]').forEach((b) => b.onclick = () => {
      if (navigator.clipboard) navigator.clipboard.writeText(b.dataset.copy);
      DS.toast('链接已复制');
    });
    const chk = root.querySelector('[data-check]');
    if (chk) chk.onclick = () => {
      DS.toast('当前为最新原型版本 R9.1');
    };
    root.querySelectorAll('[data-lic]').forEach((b) => b.onclick = () => {
      DS.dialog({ title: '开源许可', width: 440, body: '<div class="det-list" style="margin-top:0">' + [
        ['MIT License', 'DaySpark 应用本体', 'ok'], ['System fonts', '系统中文字体回退链（不随原型分发）', 'ok'],
        ['Apache 2.0', 'Flutter 框架与 Dart SDK', 'ok'], ['BSD-3-Clause', 'Flutter 引擎依赖', 'ok']].map(([n, d]) =>
          '<div class="det-li ok"><span class="i">' + I('check', 12) + '</span><span class="tt"><b>' + n + '</b><span>' + d + '</span></span></div>').join('') + '</div>' });
    });
    const fd = root.querySelector('[data-perm]');
    if (fd) fd.onclick = () => { if (typeof Notification !== 'undefined') Notification.requestPermission().then(() => DS.render()); };
    const bk = root.querySelector('[data-back]');
    if (bk) bk.onclick = () => {
      S.settings.open = false; S.meSub = null;
      if (DS.isMobile() && S.mobileStack && S.mobileStack.length) S.mobileStack.pop();
      DS.render();
    };
  };

  /* ---------- editors ---------- */
  const CALCOLORS = ['#5F7183', '#8A7B5F', '#A8481E', '#5E7A64', '#7D6E86', '#7D5416', '#4B6B8A', '#86624A'];
  function editCalendar(c) {
    let name = c ? c.name : '';
    let color = c ? c.color : CALCOLORS[1];
    const paint = () => {
      DS.dialog({
        title: c ? '编辑日历' : '新建日历', width: 380,
        body: '<label style="display:block;font-size:11px;color:var(--muted);margin-bottom:5px">名称</label>' +
          '<input data-n style="height:36px;width:100%;border:1px solid var(--border);border-radius:6px;padding:0 10px;font-size:13px;background:var(--surface)" value="' + esc(name) + '">' +
          '<label style="display:block;font-size:11px;color:var(--muted);margin:14px 0 5px">颜色</label><div class="acents" style="margin:0">' +
          CALCOLORS.map((h) => '<button class="ac' + (h === color ? ' on' : '') + '" type="button" data-cc="' + h + '" style="width:40px"><i style="background:' + h + '"></i></button>').join('') + '</div>' +
          (c ? '' : '<div class="ok-note">新日历创建后出现在列表；默认日历不自动改变。</div>'),
        foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>' + (c ? '保存' : '创建') + '</button>',
        onMount: (r, close) => {
          const inp = r.querySelector('[data-n]'); inp.focus(); inp.setSelectionRange(name.length, name.length);
          inp.oninput = () => { name = inp.value; };
          r.querySelectorAll('[data-cc]').forEach((b) => b.onclick = () => { color = b.dataset.cc; paint(); });
          r.querySelector('[data-c]').onclick = () => close(true);
          r.querySelector('[data-ok]').onclick = () => {
            const n = name.trim(); if (!n) { inp.focus(); return; }
            close();
            if (c) { c.name = n; c.color = color; } else {
              DS.D.calendars.push({ id: DS.uid('cal'), name: n, color, dcolor: color, kind: 'user' });
            }
            DS.persist(); DS.render();
          };
        },
      });
    };
    paint();
  }

  function deleteCalendar(c) {
    const n = DS.D.todos.filter((t) => t.cal === c.id).length + DS.D.events.filter((e) => e.cal === c.id).length;
    if (!n) {
      DS.confirmAction('删除日历「' + c.name + '」？', '这个日历没有内容，删除后不可撤销。', '删除日历', () => {
        DS.D.calendars = DS.D.calendars.filter((x) => x.id !== c.id);
        if (DS.D.defaultCal === c.id) DS.D.defaultCal = DS.D.calendars[0].id;
        DS.persist(); DS.render();
      });
      return;
    }
    let target = DS.D.calendars.find((x) => x.id !== c.id);
    DS.dialog({
      title: '删除「' + c.name + '」', width: 400,
      body: '<p style="margin:0 0 10px;font-size:12.5px;line-height:1.7;color:var(--muted)">这个日历还有 ' + n + ' 个对象。只能二选一：把它们移动到另一个日历，或把日历和内容一起移入回收站。</p>' +
        '<div class="section-h"><b>目标日历</b></div><div class="quick">' + DS.D.calendars.filter((x) => x.id !== c.id).map((x) =>
          '<button type="button" data-t="' + x.id + '"' + (target && target.id === x.id ? ' class="on"' : '') + '>' + esc(x.name) + '</button>').join('') + '</div>' +
        '<div class="ok-note">移动内容不改变对象的截止、时间或标签。</div>',
      foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn danger" type="button" data-trash>连同内容移入回收站</button><button class="btn primary" type="button" data-move>移动内容并删除</button>',
      onMount: (r, close) => {
        r.querySelectorAll('[data-t]').forEach((b) => b.onclick = () => { target = DS.cal(b.dataset.t); paintSel(r); });
        function paintSel(root) { root.querySelectorAll('[data-t]').forEach((x) => x.classList.toggle('on', x.dataset.t === (target && target.id))); }
        r.querySelector('[data-c]').onclick = () => close(true);
        r.querySelector('[data-move]').onclick = () => {
          close();
          DS.D.todos.forEach((t) => { if (t.cal === c.id) t.cal = target.id; });
          DS.D.events.forEach((e) => { if (e.cal === c.id) e.cal = target.id; });
          DS.D.calendars = DS.D.calendars.filter((x) => x.id !== c.id);
          if (DS.D.defaultCal === c.id) DS.D.defaultCal = target.id;
          DS.persist(); DS.render();
          DS.toast('已把 ' + n + ' 个对象移动到「' + target.name + '」并删除日历', '撤销', () => {});
        };
        r.querySelector('[data-trash]').onclick = () => {
          close();
          const moved = [];
          DS.D.todos.filter((t) => t.cal === c.id).forEach((t) => { moved.push(t); });
          const evs = DS.D.events.filter((e) => e.cal === c.id);
          moved.forEach((t) => DS.D.trash.unshift({ id: DS.uid('tr'), kind: 'todo', at: U.TODAY, todo: { ...t, cal: c.id } }));
          evs.forEach((e) => DS.D.trash.unshift({ id: DS.uid('tr'), kind: 'event', at: U.TODAY, event: { ...e, cal: c.id } }));
          DS.D.todos = DS.D.todos.filter((t) => t.cal !== c.id);
          DS.D.events = DS.D.events.filter((e) => e.cal !== c.id);
          DS.D.calendars = DS.D.calendars.filter((x) => x.id !== c.id);
          if (DS.D.defaultCal === c.id) DS.D.defaultCal = DS.D.calendars[0].id;
          DS.persist(); DS.render();
          DS.toast('已把「' + c.name + '」及 ' + (moved.length + evs.length) + ' 个对象移入回收站', '撤销', () => {});
        };
      },
    });
  }

  function editTag(t) {
    let name = t ? t.name : '';
    let color = t ? t.color : CALCOLORS[0];
    const paint = () => {
      DS.dialog({
        title: t ? '编辑标签' : '新建标签', width: 360,
        body: '<label style="display:block;font-size:11px;color:var(--muted);margin-bottom:5px">名称</label>' +
          '<input data-n style="height:36px;width:100%;border:1px solid var(--border);border-radius:6px;padding:0 10px;font-size:13px;background:var(--surface)" value="' + esc(name) + '">' +
          '<label style="display:block;font-size:11px;color:var(--muted);margin:14px 0 5px">颜色</label><div class="acents" style="margin:0">' +
          CALCOLORS.map((h) => '<button class="ac' + (h === color ? ' on' : '') + '" type="button" data-cc="' + h + '" style="width:40px"><i style="background:' + h + '"></i></button>').join('') + '</div>',
        foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>' + (t ? '保存' : '创建') + '</button>',
        onMount: (r, close) => {
          const inp = r.querySelector('[data-n]'); inp.focus();
          inp.oninput = () => { name = inp.value; };
          r.querySelectorAll('[data-cc]').forEach((b) => b.onclick = () => { color = b.dataset.cc; paint(); });
          r.querySelector('[data-c]').onclick = () => close(true);
          r.querySelector('[data-ok]').onclick = () => {
            const n = name.trim(); if (!n) { inp.focus(); return; }
            if (DS.D.tags.some((x) => x.name === n && (!t || x.id !== t.id))) { DS.toast('已有同名标签'); return; }
            close();
            if (t) { const old = t.name; t.name = n; t.color = color; DS.D.todos.forEach((x) => { x.tags = (x.tags || []).map((v) => v === old ? n : v); }); DS.D.events.forEach((x) => { x.tags = (x.tags || []).map((v) => v === old ? n : v); }); }
            else DS.D.tags.push({ id: DS.uid('tg'), name: n, color });
            DS.persist(); DS.render();
          };
        },
      });
    };
    paint();
  }

  /* ---------- trash restore (calendar may be gone) ---------- */
  DS.restoreTrash = function (id) {
    const x = DS.D.trash.find((y) => y.id === id);
    if (!x) return;
    const o = x.todo || x.event;
    const calOk = DS.cal(o.cal);
    const doRestore = (calId) => {
      if (x.kind === 'todo') {
        const t = { ...x.todo, cal: calId };
        DS.D.todos.unshift(t);
      } else {
        const e = { ...x.event, cal: calId };
        DS.D.events.unshift(e);
      }
      DS.D.trash = DS.D.trash.filter((y) => y.id !== id);
      DS.persist(); DS.render();
      DS.toast('已恢复「' + o.title + '」', '撤销', () => {
        if (x.kind === 'todo') DS.D.todos = DS.D.todos.filter((y) => y.id !== o.id);
        else DS.D.events = DS.D.events.filter((y) => y.id !== o.id);
        DS.D.trash.unshift(x); DS.persist(); DS.render();
      });
    };
    if (calOk) { doRestore(o.cal); return; }
    const opts = DS.D.calendars;
    DS.dialog({
      title: '原日历已不存在', width: 380,
      body: '<p style="margin:0 0 10px;font-size:12.5px;line-height:1.7;color:var(--muted)">「' + esc(o.title) + '」原来属于一个已被删除的日历。恢复前必须先选一个仍存在的日历。</p>' +
        '<div class="quick" style="flex-direction:column;align-items:stretch">' + opts.map((c) => '<button type="button" data-rcal="' + c.id + '" style="height:34px;justify-content:flex-start;gap:8px"><span style="width:8px;height:8px;border-radius:50%;background:' + (DS.isDark() ? c.dcolor : c.color) + ';display:inline-block"></span>' + esc(c.name) + (c.id === DS.D.defaultCal ? '<span class="def" style="margin-left:auto">默认</span>' : '') + '</button>').join('') + '</div>',
      onMount: (r, close) => { r.querySelectorAll('[data-rcal]').forEach((b) => b.onclick = () => { close(); doRestore(b.dataset.rcal); }); },
    });
  };
})();

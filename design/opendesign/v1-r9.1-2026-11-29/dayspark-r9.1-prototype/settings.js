/* DaySpark R9.1 · Settings — nine fixed sections; Calendar/Tag edit in content sub-pages. */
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
  const themeLabel = () => ({ system: '跟随系统', dark: '深色', light: '浅色' }[S.theme] || '跟随系统');
  const accentObj = () => DS.ACCENTS.find((a) => a.id === S.accent) || DS.ACCENTS[0];
  const langLabel = () => ({ zh: '简体中文', en: 'English', system: '跟随系统' }[S.lang] || '跟随系统');
  const startupLabel = () => ({ today: '今天', todo: '待办', calendar: '日历' }[S.startup] || '今天');

  /* ---------- general: overview only, links to real controls ---------- */
  function general() {
    return '<div class="set-head"><div><h2>通用</h2><p>六项状态总览与快捷入口；具体控件在各自分类里。</p></div></div>' +
      '<div class="ovw">' +
      [['主题', themeLabel(), 'appearance'], ['强调色', accentObj().zh, 'appearance'], ['界面语言', langLabel(), 'appearance'], ['启动页面', startupLabel(), 'appearance'],
      ['默认日历', DS.calName(DS.D.defaultCal), 'calendar'], ['已完成待办', S.showDone ? '显示' : '隐藏', 'todo']].map(([k, v, sec]) =>
        '<button class="ovw-row" type="button" data-goto="' + sec + '"><span class="k">' + k + '</span><span class="v">' + esc(v) + '</span>' + I('chevR', 12) + '</button>').join('') +
      '</div>' +
      '<div class="section"><div class="section-h"><b>AI 助手</b></div>' +
        '<div class="rowset"><div class="rowset-row"><span class="k">启用 AI 助手</span><button class="sw' + (S.aiOn ? ' on' : '') + '" type="button" role="switch" aria-checked="' + S.aiOn + '" data-ai-on aria-label="启用 AI 助手"></button></div>' +
        '<div class="rowset-row"><span class="k">AI 配置与审核</span><button class="btn sm" type="button" data-ai-open>打开</button></div></div>' +
        '<div class="ok-note">关闭后顶栏不再显示 AI 快捷键；入口仍在这里，随时可以重新启用。</div></div>' +
      '<div class="section"><div class="section-h"><b>数据概览</b></div>' +
      '<div class="stat-strip">' +
      [['待办', DS.D.todos.filter((t) => !t.parentId).length], ['日程', DS.D.events.length], ['日历', DS.D.calendars.length], ['标签', DS.D.tags.length], ['回收站', DS.D.trash.length]].map(([k, v]) =>
        '<div class="stat"><b>' + v + '</b><span>' + k + '</span></div>').join('') + '</div></div>';
  }

  /* ---------- appearance ---------- */
  function appearance() {
    return '<div class="set-head"><div><h2>外观</h2><p>主题、强调色、语言与启动页面。颜色体系沿用 R9。</p></div></div>' +
      '<div class="section"><div class="section-h"><b>主题</b></div><div class="quick">' +
      [['system', '跟随系统'], ['light', '浅色'], ['dark', '深色']].map(([k, l]) =>
        '<button type="button" data-th="' + k + '"' + (S.theme === k ? ' class="on"' : '') + '>' + l + '</button>').join('') + '</div></div>' +
      '<div class="section"><div class="section-h"><b>强调色</b></div><div class="ac-grid">' + DS.ACCENTS.map((a) =>
        '<button type="button" data-ac="' + a.id + '" aria-label="' + esc(a.zh) + '"' + (S.accent === a.id ? ' class="on"' : '') + '><span class="dot" style="background:' + (DS.isDark() ? a.dark : a.light) + '"></span><span>' + esc(a.zh) + '</span></button>').join('') + '</div></div>' +
      '<div class="section"><div class="section-h"><b>界面语言</b></div><div class="quick">' +
      [['system', '跟随系统'], ['zh', '简体中文'], ['en', 'English']].map(([k, l]) =>
        '<button type="button" data-lang="' + k + '"' + (S.lang === k ? ' class="on"' : '') + '>' + l + '</button>').join('') + '</div>' +
      '<div class="ok-note">R9.1 原型界面固定简体中文；选择会保存为偏好。</div></div>' +
      '<div class="section"><div class="section-h"><b>启动页面</b></div><div class="quick">' +
      [['today', '今天'], ['todo', '待办'], ['calendar', '日历']].map(([k, l]) =>
        '<button type="button" data-start="' + k + '"' + (S.startup === k ? ' class="on"' : '') + '>' + l + '</button>').join('') + '</div>' +
      '<div class="ok-note">下次打开应用时落在该页面。</div></div>';
  }

  /* ---------- todo prefs ---------- */
  function todoSec() {
    return '<div class="set-head"><div><h2>待办</h2><p>只保留真正影响日常浏览的偏好。</p></div></div>' +
      '<div class="section"><div class="rowset">' +
      '<div class="rowset-row"><span class="k">显示已完成待办</span><button class="sw' + (S.showDone ? ' on' : '') + '" type="button" role="switch" aria-checked="' + S.showDone + '" data-tgl="showDone"></button></div>' +
      '<div class="rowset-row"><span class="k">列表显示日历名</span><button class="sw' + (S.todoPref.meta ? ' on' : '') + '" type="button" role="switch" aria-checked="' + S.todoPref.meta + '" data-tgl="meta"></button></div>' +
      '<div class="rowset-row"><span class="k">列表显示截止时间</span><button class="sw' + (S.todoPref.due ? ' on' : '') + '" type="button" role="switch" aria-checked="' + S.todoPref.due + '" data-tgl="due"></button></div>' +
      '</div></div>' +
      '<div class="ok-note">隐藏已完成只影响显示；完成与撤销仍然可用。</div>';
  }

  /* ---------- calendars ---------- */
  function calendars() {
    return '<div class="set-head"><div><h2>日历</h2><p>创建、改名、换色、设为默认与删除。默认日历决定新建对象的归属。</p></div></div>' +
      '<div class="set-list">' + DS.D.calendars.map((c) =>
        '<button class="set-row" type="button" data-caledit="' + c.id + '">' +
        '<span class="sw2"><i style="background:' + (DS.isDark() ? c.dcolor : c.color) + '"></i></span>' +
        '<span class="t">' + esc(c.name) + (c.id === DS.D.defaultCal ? '<span class="def">默认</span>' : '') + '</span>' +
        '<span class="n">' + countFor(c.id) + ' 项</span>' + I('chevR', 12) + '</button>').join('') + '</div>' +
      '<button class="btn" type="button" data-calnew style="margin-top:10px">' + I('plus', 12) + '新建日历</button>' +
      '<div class="note">删除非空日历时只能「移动内容」或「连同内容移入回收站」。最后一个日历不能删除。</div>';
  }
  function countFor(id) {
    /* T06: a sub-task may belong to a different calendar than its parent. It is
       still an object of this calendar, so it must be counted — otherwise deleting
       this calendar silently leaves a dangling cal on the child. */
    const t = DS.D.todos.filter((x) => x.cal === id).length;
    const e = DS.D.events.filter((x) => x.cal === id).length;
    return t + e;
  }

  function calendarEdit(id) {
    const c = DS.cal(id); if (!c) return '';
    return '<div class="edit-head"><button class="iconbtn" type="button" data-editback aria-label="返回日历列表">' + I('arrowL', 16) + '</button><b>编辑日历</b></div>' +
      '<div class="section"><label class="srch"><span class="lb">名称</span><input data-cname value="' + esc(c.name) + '" maxlength="24"></label>' +
      '<div class="section-h" style="margin-top:14px"><b>颜色</b></div><div class="sw-swatches">' +
      ['#5F7183', '#8A7B5F', '#A8481E', '#5E7A64', '#7D6E86', '#7D5416', '#85525F', '#3F6B68', '#2D4F7C'].map((col) =>
        '<button type="button" class="swatch' + (col === c.color ? ' on' : '') + '" data-ccol="' + col + '" aria-label="颜色 ' + col + '" style="background:' + col + '"></button>').join('') + '</div>' +
      '<div class="rowset" style="margin-top:16px"><div class="rowset-row"><span class="k">设为默认日历</span>' +
      (c.id === DS.D.defaultCal ? '<span class="def">已是默认</span>' : '<button class="btn sm" type="button" data-cdef>设为默认</button>') + '</div></div></div>' +
      '<div class="section"><div class="section-h"><b>删除</b><span class="ct">' + countFor(c.id) + ' 项</span></div>' +
      '<button class="btn danger" type="button" data-cdel>删除这个日历</button>' +
      '<div class="ok-note">删除时若还有内容，必须选择移动目标或移入回收站。</div></div>';
  }

  /* ---------- tags ---------- */
  function tags() {
    return '<div class="set-head"><div><h2>标签</h2><p>名称与颜色都作用于所有引用它的待办与日程。</p></div></div>' +
      '<div class="set-list">' + DS.D.tags.map((t) =>
        '<button class="set-row" type="button" data-tagedit="' + t.id + '">' +
        '<span class="sw2"><i style="background:' + t.color + '"></i></span><span class="t">' + esc(t.name) + '</span><span class="n">' + countTag(t.id) + ' 项</span>' + I('chevR', 12) + '</button>').join('') + '</div>' +
      (DS.D.tags.length ? '' : '<div class="empty small">还没有标签。新建标签后可在待办与日程里选用。</div>') +
      '<button class="btn" type="button" data-tagnew style="margin-top:10px">' + I('plus', 12) + '新建标签</button>';
  }
  function countTag(id) {
    return DS.D.todos.filter((t) => (t.tags || []).includes(id)).length + DS.D.events.filter((e) => (e.tags || []).includes(id)).length;
  }
  function tagEdit(id) {
    const t = DS.tag(id); if (!t) return '';
    return '<div class="edit-head"><button class="iconbtn" type="button" data-editback aria-label="返回标签列表">' + I('arrowL', 16) + '</button><b>编辑标签</b></div>' +
      '<div class="section"><label class="srch"><span class="lb">名称</span><input data-tname value="' + esc(t.name) + '" maxlength="16"></label>' +
      '<div class="section-h" style="margin-top:14px"><b>颜色</b></div><div class="sw-swatches">' +
      ['#5F7183', '#8A7B5F', '#A8481E', '#5E7A64', '#7D6E86', '#7D5416', '#85525F', '#3F6B68', '#2D4F7C'].map((col) =>
        '<button type="button" class="swatch' + (col === t.color ? ' on' : '') + '" data-tcol="' + col + '" aria-label="颜色 ' + col + '" style="background:' + col + '"></button>').join('') + '</div>' +
      '<div class="ok-note">颜色与名称会同步到引用它的所有对象。</div></div>' +
      '<div class="section"><div class="section-h"><b>删除</b></div><button class="btn danger" type="button" data-tdel>删除标签</button>' +
      '<div class="ok-note">删除只解除关联，不改对象其他字段；可撤销。</div></div>';
  }

  /* ---------- data (delegates to data.js flows) ---------- */
  function data() {
    const tasks = [
      ['import', '导入 ICS', '外部日历互操作', 'upload'],
      ['export', '导出 ICS', '用于其他日历应用', 'download'],
      ['backup', '导出 DaySpark 备份', '完整 JSON 迁移', 'archive'],
      ['restore', '从备份恢复', '校验后替换当前数据', 'refresh'],
    ];
    return '<div class="set-head"><div><h2>数据</h2><p>导入、导出与恢复是四个独立工作流；都走「预览 → 确认 → 结果」。</p></div></div>' +
      '<div class="task-grid">' + tasks.map(([k, t, d, ic]) =>
        '<button class="task-card" type="button" data-task="' + k + '"><span class="ti">' + I(ic, 16) + '</span><span class="t">' + t + '</span><span class="d">' + d + '</span>' + I('chevR', 12) + '</button>').join('') + '</div>' +
      '<div class="section"><div class="section-h"><b>当前数据</b></div><div class="kvx">' +
      [['待办', DS.D.todos.filter((t) => !t.parentId).length], ['日程', DS.D.events.length], ['日历', DS.D.calendars.length], ['标签', DS.D.tags.length], ['回收站', DS.D.trash.length]].map(([k, v]) =>
        '<div class="kv"><span class="k">' + k + '</span><span class="v">' + v + '</span></div>').join('') + '</div>' +
      '<div class="note">备份含待办（含计划执行与重复状态）、日程、日历、标签与回收站；附件二进制与账号令牌不包含，恢复后需重新关联本地文件。</div></div>';
  }

  /* ---------- notifications ---------- */
  function notify() {
    const support = DS.notifySupport();
    return '<div class="set-head"><div><h2>通知</h2><p>平台通知能力；不支持时这一项仍然存在，只是内容不同。</p></div></div>' +
      '<div class="section"><div class="kvx"><div class="kv"><span class="k">平台能力</span><span class="v">' + (support.notif ? '浏览器通知可用' : '当前环境不支持或已拒绝') + '</span></div>' +
      '<div class="kv"><span class="k">权限</span><span class="v">' + ({ granted: '已允许', denied: '已拒绝', default: '尚未询问', unsupported: '不可用' }[support.permission]) + '</span></div></div>' +
      (support.notif && support.permission === 'default' ? '<button class="btn" type="button" data-perm>请求通知权限</button>' : '') +
      '<div class="ok-note">R9.1 原型只演示权限；系统级定时通知、Snooze 与通知栏操作属于原生能力，这里不伪造。</div></div>' +
      '<div class="section"><div class="section-h"><b>提醒</b></div><div class="note">对象里的提醒作为绝对时间保存；原生通知排程在 Flutter 实现中接通。</div></div>';
  }

  /* ---------- trash ---------- */
  function trash() {
    const list = DS.D.trash;
    return '<div class="set-head"><div><h2>回收站</h2><p>分待办与日程；恢复时若原日历已不存在，必须先选择有效日历。</p></div></div>' +
      '<div class="trash-head"><span class="ct">' + list.length + ' 项</span><div class="sp"></div>' +
      (list.length ? '<button class="btn sm danger" type="button" data-empty>清空回收站</button>' : '') + '</div>' +
      (list.length ? '<div class="set-list">' + list.map((x) => {
        const o = x.todo || x.event; const isT = !!x.todo;
        const calMissing = !DS.cal(o.cal);
        return '<div class="trash-row"><span class="kind">' + (isT ? '待办' : '日程') + '</span>' +
          '<button class="t" type="button" data-trv="' + x.id + '"><b>' + esc(o.title) + '</b>' +
          '<span>' + esc(DS.calName(o.cal)) + (isT ? '' : ' · ' + esc(U.md(o.start.slice(0, 10)) + ' ' + o.start.slice(11, 16))) + ' · 删除于 ' + U.mdShort(x.at) + '</span>' +
          (calMissing ? '<span class="warn">原日历已删除</span>' : '') + '</button>' +
          '<button class="btn sm" type="button" data-trr="' + x.id + '">恢复</button>' +
          '<button class="iconbtn sm" type="button" data-trd="' + x.id + '" aria-label="永久删除">' + I('trash', 13) + '</button></div>';
      }).join('') + '</div>' : '<div class="empty"><b>回收站是空的</b><p>删除的待办和日程会出现在这里，可恢复或永久删除。</p></div>');
  }

  /* ---------- about ---------- */
  function about() {
    return '<div class="set-head"><div><h2>关于</h2><p>版本、链接与开源许可。</p></div></div>' +
      '<div class="ver"><div class="logo">D</div><div class="t"><b>DaySpark</b><span>R9.1 · 2026.11 · 交互原型</span></div>' +
      '<button class="btn sm" type="button" data-checkup>检查更新</button></div>' +
      '<div class="section"><div class="section-h"><b>链接</b></div><div class="set-list">' +
      [['GitHub', 'https://github.com/liuchangchxy/dayspark'], ['反馈', 'https://github.com/liuchangchxy/dayspark/issues']].map(([n, u]) =>
        '<div class="set-row static"><span class="t">' + n + '<span class="sub">' + esc(u) + '</span></span>' +
        '<button class="btn sm" type="button" data-copy="' + u + '">复制链接</button>' +
        '<button class="iconbtn sm" type="button" data-openurl="' + u + '" aria-label="在浏览器中打开 ' + n + '">' + I('external', 13) + '</button></div>').join('') + '</div></div>' +
      '<div class="section"><div class="section-h"><b>开源许可</b></div><div class="note">DaySpark 本体 MIT。原型不加载远程字体、CDN 或第三方图标库；系统字体由操作系统提供。</div>' +
      '<button class="btn sm" type="button" data-lic style="margin-top:8px">查看许可列表</button></div>' +
      '<div class="section"><div class="section-h"><b>规格</b></div><div class="note">实现依据《DaySpark R9.1 最终产品交互规格》；视觉沿用 R9，不做新一版视觉重设计。</div></div>';
  }

  function body() {
    const id = S.settings.section;
    if (id === 'calendar' && S.settings.edit) return calendarEdit(S.settings.edit);
    if (id === 'tags' && S.settings.edit) return tagEdit(S.settings.edit);
    const map = { general, appearance, todo: todoSec, calendar: calendars, tags, data, notify, trash, about };
    return (map[id] || general)();
  }

  /* ---------- page shells ---------- */
  DS.settingsView = function () {
    const active = S.settings.section;
    const edit = S.settings.edit;
    return '<div class="page settings-page"><div class="set-wrap">' +
      '<div class="set-nav"><div class="set-nav-h">设置</div>' + SECTIONS.map((s) =>
        '<button type="button" class="set-nav-item' + (s.id === active ? ' on' : '') + '" data-sec="' + s.id + '">' + I(s.icon, 14) + '<span>' + s.label + '</span></button>').join('') +
      '<div class="set-nav-foot"><button class="set-nav-item" type="button" data-settings-back>' + I('arrowL', 14) + '<span>返回工作区</span></button></div></div>' +
      '<div class="set-body" data-settings-scroll><div class="set-inner">' +
      (edit ? '<div class="crumb-back"><button class="linkbtn" type="button" data-editback>' + I('arrowL', 12) + '返回列表</button></div>' : '') +
      body() + '</div></div></div></div>';
  };

  DS.settingsMobile = function () {
    const active = S.settings.section;
    const label = (SECTIONS.find((s) => s.id === active) || SECTIONS[0]).label;
    return '<div class="m-app"><div class="m-sub-top"><button class="iconbtn" type="button" data-back aria-label="返回我的">' + I('arrowL', 19) + '</button>' +
      '<b>' + (S.settings.edit ? '编辑' : label) + '</b><span class="sp"></span></div>' +
      '<div class="m-scroll set-mobile" data-settings-scroll><div class="set-inner-m">' +
      (S.settings.edit ? '<div class="crumb-back"><button class="linkbtn" type="button" data-editback>' + I('arrowL', 12) + '返回列表</button></div>' : '') +
      body() + '</div></div></div>';
  };

  /* ---------- notifications capability ---------- */
  DS.notifySupport = function () {
    const has = typeof Notification !== 'undefined';
    return { notif: has, permission: has ? Notification.permission : 'unsupported' };
  };

  /* ---------- bind ---------- */
  DS.bindSettings = function (root) {
    root.querySelectorAll('[data-sec]').forEach((b) => b.onclick = () => { S.settings.section = b.dataset.sec; S.settings.edit = null; DS.persist(); DS.render(); });
    root.querySelectorAll('[data-goto]').forEach((b) => b.onclick = () => { S.settings.section = b.dataset.goto; S.settings.edit = null; DS.render(); });
    const back = root.querySelector('[data-settings-back]'); if (back) back.onclick = () => DS.closeAux();
    const mback = root.querySelector('[data-back]'); if (mback) mback.onclick = () => { DS.popMobile(); S.mobStack = S.mobStack.filter((p) => p.kind !== 'settings'); S.settings.open = false; S.settings.edit = null; DS.render(); };
    const editBack = root.querySelector('[data-editback]');
    if (editBack) editBack.onclick = () => { S.settings.edit = null; DS.render(); };

    /* appearance */
    root.querySelectorAll('[data-th]').forEach((b) => b.onclick = () => { S.theme = b.dataset.th; DS.persist(); DS.applyTheme(); DS.render(); });
    root.querySelectorAll('[data-ac]').forEach((b) => b.onclick = () => { S.accent = b.dataset.ac; DS.persist(); DS.applyTheme(); DS.render(); });
    root.querySelectorAll('[data-lang]').forEach((b) => b.onclick = () => {
      S.lang = b.dataset.lang; DS.persist(); DS.render();
      if (S.lang === 'en') DS.toast('语言偏好已保存；R9.1 原型界面仍为简体中文');
    });
    root.querySelectorAll('[data-start]').forEach((b) => b.onclick = () => { S.startup = b.dataset.start; DS.persist(); DS.render(); });

    /* todo prefs */
    root.querySelectorAll('[data-tgl]').forEach((b) => b.onclick = () => {
      const k = b.dataset.tgl;
      if (k === 'showDone') S.showDone = !S.showDone;
      else { S.todoPref[k] = !S.todoPref[k]; }
      DS.persist(); DS.render();
    });

    /* calendars */
    root.querySelectorAll('[data-caledit]').forEach((b) => b.onclick = () => { S.settings.edit = b.dataset.caledit; DS.render(); });
    root.querySelectorAll('[data-tagedit]').forEach((b) => b.onclick = () => { S.settings.edit = b.dataset.tagedit; DS.render(); });
    const calNew = root.querySelector('[data-calnew]'); if (calNew) calNew.onclick = () => createCalendar();
    const tagNew = root.querySelector('[data-tagnew]'); if (tagNew) tagNew.onclick = () => createTag();

    const cname = root.querySelector('[data-cname]');
    if (cname) {
      const c = DS.cal(S.settings.edit);
      cname.onchange = () => {
        const v = cname.value.trim(); if (!v) { cname.value = c.name; return; }
        const before = c.name; c.name = v; DS.persist(); DS.render();
        DS.toast('已改名为「' + v + '」', '撤销', () => { c.name = before; DS.persist(); DS.render(); });
      };
      root.querySelectorAll('[data-ccol]').forEach((b) => b.onclick = () => {
        const before = { color: c.color, dcolor: c.dcolor };
        c.color = b.dataset.ccol; c.dcolor = b.dataset.ccol; DS.persist(); DS.render();
        DS.toast('已更新颜色', '撤销', () => { Object.assign(c, before); DS.persist(); DS.render(); });
      });
      const def = root.querySelector('[data-cdef]');
      if (def) def.onclick = () => {
        const before = DS.D.defaultCal;
        DS.D.defaultCal = c.id; DS.persist(); DS.render();
        DS.toast('默认日历已改为「' + c.name + '」', '撤销', () => {
          /* S55: the previous default may have been deleted since; never write a
             non-existent id back */
          if (!DS.cal(before)) { DS.toast('原来的默认日历已被删除，无法恢复'); return; }
          DS.D.defaultCal = before; DS.persist(); DS.render();
        });
      };
      const del = root.querySelector('[data-cdel]'); if (del) del.onclick = () => deleteCalendar(c.id);
    }

    const tname = root.querySelector('[data-tname]');
    if (tname) {
      const t = DS.tag(S.settings.edit);
      tname.onchange = () => {
        const v = tname.value.trim(); if (!v) { tname.value = t.name; return; }
        if (DS.D.tags.some((x) => x.name === v && x.id !== t.id)) { DS.toast('已有同名标签'); tname.value = t.name; return; }
        const before = t.name; t.name = v; DS.persist(); DS.render();
        DS.toast('已改名为「' + v + '」', '撤销', () => { t.name = before; DS.persist(); DS.render(); });
      };
      root.querySelectorAll('[data-tcol]').forEach((b) => b.onclick = () => {
        const before = t.color; t.color = b.dataset.tcol; DS.persist(); DS.render();
        DS.toast('已更新颜色', '撤销', () => { t.color = before; DS.persist(); DS.render(); });
      });
      const del = root.querySelector('[data-tdel]'); if (del) del.onclick = () => deleteTag(t.id);
    }

    /* data tasks */
    root.querySelectorAll('[data-task]').forEach((b) => b.onclick = () => DS.dataFlow(b.dataset.task));

    /* notify */
    const perm = root.querySelector('[data-perm]');
    if (perm) perm.onclick = () => {
      if (typeof Notification === 'undefined') return;
      Notification.requestPermission().then(() => {
        DS.toast(Notification.permission === 'granted' ? '已允许浏览器通知' : '权限未授予');
        DS.render();
      });
    };

    /* trash */
    root.querySelectorAll('[data-trr]').forEach((b) => b.onclick = () => DS.restoreTrash(b.dataset.trr));
    root.querySelectorAll('[data-trd]').forEach((b) => b.onclick = () => {
      const x = DS.D.trash.find((y) => y.id === b.dataset.trd); if (!x) return;
      const o = x.todo || x.event;
      const kids = (x.children || []).length;
      DS.confirmAction('永久删除？', '「' + o.title + '」' + (kids ? '及 ' + kids + ' 个子任务' : '') + '将从回收站彻底移除，不能撤销。', '永久删除', () => {
        /* U152: permanent deletion is one commit; a refused write keeps every entry
           and its order, and never reports success. */
        const prev = DS.D.trash.slice();
        DS.D.trash = DS.D.trash.filter((y) => y.id !== x.id);
        if (!DS.persist()) {
          DS.D.trash = prev; DS.render();
          DS.toast('本地存储写入失败：没有永久删除，回收站保持原样', null, null, { ttl: 7000 });
          return;
        }
        DS.render();
        DS.toast('已永久删除「' + o.title + '」');
      });
    });
    const empty = root.querySelector('[data-empty]');
    if (empty) empty.onclick = () => {
      if (!DS.D.trash.length) return;
      DS.confirmAction('清空回收站？', '回收站里的 ' + DS.D.trash.length + ' 项会被永久删除，不能撤销。', '清空', () => {
        const prev = DS.D.trash.slice();
        DS.D.trash = [];
        if (!DS.persist()) {
          DS.D.trash = prev; DS.render();
          DS.toast('本地存储写入失败：回收站没有清空', null, null, { ttl: 7000 });
          return;
        }
        DS.render(); DS.toast('回收站已清空');
      });
    };
    const trv = root.querySelectorAll('[data-trv]');
    trv.forEach((b) => b.onclick = () => {
      const x = DS.D.trash.find((y) => y.id === b.dataset.trv); if (!x) return;
      const o = x.todo || x.event;
      /* S56: a trashed object is NOT in the live inventory, so a normal Detail would
         say "已不存在". Preview the trashed copy read-only instead — no edit, no
         write, just the facts the user needs before deciding to restore. */
      trashPreview(x, o);
    });

    /* about */
    const chk = root.querySelector('[data-checkup]');
    if (chk) chk.onclick = () => {
      chk.disabled = true;
      setTimeout(() => { chk.disabled = false; DS.toast('原型没有更新服务；当前版本即仓库中的设计分支'); }, 600);
    };
    root.querySelectorAll('[data-copy]').forEach((b) => b.onclick = async () => {
      const url = b.dataset.copy;
      try {
        await navigator.clipboard.writeText(url);
        DS.toast('链接已复制');
      } catch (e) {
        DS.toast('复制失败：浏览器未授权剪贴板');
      }
    });
    root.querySelectorAll('[data-openurl]').forEach((b) => b.onclick = () => {
      window.open(b.dataset.openurl, '_blank', 'noopener');
    });
    const lic = root.querySelector('[data-lic]');
    if (lic) lic.onclick = () => DS.dialog({
      title: '开源许可', width: 440,
      body: '<div class="det-list" style="margin-top:0">' + [
        ['MIT License', 'DaySpark 应用本体'], ['System fonts', '系统中文字体回退链，不随原型分发'],
        ['Apache 2.0', 'Flutter 框架与 Dart SDK（后续实现）'], ['BSD-3-Clause', 'Flutter 引擎依赖（后续实现）']].map(([n, d]) =>
        '<div class="det-li ok"><span class="i">' + I('check', 12) + '</span><span class="tt"><b>' + n + '</b><span>' + d + '</span></span></div>').join('') + '</div>',
    });

    /* S64: AI off hides the top-bar shortcut, so the normal Settings path must still
       reach the configuration and be able to switch it back on. These rows live in
       the General section body, so they have to be bound here, in the real binder. */
    root.querySelectorAll('[data-ai-on]').forEach((b) => { b.onclick = () => {
      S.aiOn = !S.aiOn; DS.persist(); DS.render();
      DS.toast(S.aiOn ? 'AI 助手已启用' : 'AI 助手已关闭');
    }; });
    root.querySelectorAll('[data-ai-open]').forEach((b) => { b.onclick = () => DS.openAux('ai'); });
  };

  /* ---------- calendar CRUD ---------- */
  function createCalendar() {
    const names = DS.D.calendars.map((c) => c.name);
    DS.dialog({
      title: '新建日历', width: 360,
      body: '<label class="srch"><span class="lb">名称</span><input data-n value="" maxlength="24" placeholder="例如 项目 A"></label>' +
        '<div class="section-h" style="margin-top:12px"><b>颜色</b></div><div class="sw-swatches">' +
        ['#5F7183', '#8A7B5F', '#A8481E', '#5E7A64', '#7D6E86', '#7D5416', '#85525F', '#3F6B68', '#2D4F7C'].map((col, i) =>
          '<button type="button" class="swatch' + (i === 0 ? ' on' : '') + '" data-col="' + col + '" style="background:' + col + '"></button>').join('') + '</div>',
      foot: '<button class="btn" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>创建</button>',
      onMount: (root, close) => {
        let col = '#5F7183';
        root.querySelectorAll('[data-col]').forEach((b) => b.onclick = () => {
          col = b.dataset.col;
          root.querySelectorAll('[data-col]').forEach((x) => x.classList.toggle('on', x === b));
        });
        const inp = root.querySelector('[data-n]'); inp.focus();
        const ok = () => {
          const name = inp.value.trim();
          if (!name) { inp.classList.add('err'); return; }
          if (names.includes(name)) { inp.classList.add('err'); DS.toast('已有同名日历'); return; }
          const c = { id: DS.uid('cal'), name, color: col, dcolor: col };
          DS.D.calendars.push(c); DS.persist(); close(); DS.render();
          DS.toast('已创建日历「' + name + '」', '撤销', () => {
            /* S53/S54: an Undo must never break references made after the creation.
               If this calendar became the default or already holds objects, block it
               and explain instead of leaving dangling ids. */
            if (DS.D.calendars.length <= 1) { DS.toast('这是最后一个日历，不能撤销'); return; }
            const used = DS.D.todos.some((x) => x.cal === c.id) || DS.D.events.some((x) => x.cal === c.id)
              || DS.D.trash.some((x) => (x.todo && x.todo.cal === c.id) || (x.event && x.event.cal === c.id));
            if (DS.D.defaultCal === c.id) {
              DS.toast('「' + name + '」现在是默认日历；先换一个默认日历再撤销');
              return;
            }
            if (used) { DS.toast('「' + name + '」里已经有内容；先移动或删除它们再撤销'); return; }
            if (S.settings.edit === c.id) S.settings.edit = null;
            DS.D.calendars = DS.D.calendars.filter((x) => x.id !== c.id); DS.persist(); DS.render();
          });
        };
        root.querySelector('[data-ok]').onclick = ok;
        inp.onkeydown = (e) => { if (e.isComposing || e.keyCode === 229) return; if (e.key === 'Enter') { e.preventDefault(); ok(); } };
        root.querySelector('[data-c]').onclick = () => close(true);
      },
    });
    void names;
  }

  function deleteCalendar(id) {
    const c = DS.cal(id); if (!c) return;
    const isDefault = DS.D.defaultCal === c.id;
    if (DS.D.calendars.length <= 1) { DS.toast('至少保留一个日历，最后一个不能删除'); return; }
    const n = countFor(id);
    const others = DS.D.calendars.filter((x) => x.id !== id);
    /* the replacement default is a real choice, never "whatever is first" (D补) */
    const pickDefault = (then) => {
      if (!isDefault) { then(null); return; }
      DS.dialog({
        title: '新的默认日历', width: 380,
        body: '<p class="p-note">「' + esc(c.name) + '」是默认日历。删除前请选一个接替它的日历；新建对象会归到这里。</p>' +
          '<div class="cal-list">' + others.map((o) => '<button type="button" data-ndef="' + o.id + '" class="cal-item"><span class="sw2"><i style="background:' + (DS.isDark() ? o.dcolor : o.color) + '"></i></span><span class="n">' + esc(o.name) + '</span>' + I('chevR', 12) + '</button>').join('') + '</div>',
        foot: '<button class="btn" type="button" data-c>取消</button>',
        onMount: (r, close) => {
          r.querySelectorAll('[data-ndef]').forEach((b) => b.onclick = () => { close(); then(b.dataset.ndef); });
          r.querySelector('[data-c]').onclick = () => close(true);
        },
      });
    };
    const proceed = (target, newDefault) => {
      /* R11-A: capture the complete dataset AND the draft state BEFORE the first
         business mutation. Restoring after a refused write used to rewind to an
         already-deleted state because the snapshot was taken at the end. */
      const snap = DS.snapshot();
      const draftBefore = S.composer ? JSON.parse(JSON.stringify(S.composer)) : null;
      /* R01: only objects that really belong to this calendar are touched */
      const ownTodos = DS.D.todos.filter((t) => t.cal === id);
      const ownEvents = DS.D.events.filter((e) => e.cal === id);
      const items = [];   /* trash items written */
      const deleted = new Set(); /* ids that already left the live list (avoid double trash) */
      const moved = [];   /* ids whose cal was rewritten */
      const prevDefault = DS.D.defaultCal;
      const descend = (t) => DS.subtree(t);
      if (target === '__trash') {
        /* U88: a top-level object is one whose parent is not itself being trashed.
           That includes a child whose parent lives in ANOTHER calendar — its lower
           levels (even in other calendars) must travel with it, or deleting this
           calendar leaves a dangling parentId. One item per subtree; each subtree
           is removed whole by trashTodoTree. */
        const rootTodo = (t) => !t.parentId || !ownTodos.some((p) => p.id === t.parentId);
        ownTodos.filter(rootTodo).forEach((t) => {
          const item = DS.trashTodoTree(t.id);
          if (item) {
            items.push(item);
            (item.treeIds || [item.todo.id]).forEach((x) => deleted.add('todo:' + x));
          }
        });
        /* every own todo is inside exactly one of those subtrees (or is a root),
           so nothing may be left behind; assert it instead of trashing twice */
        ownTodos.forEach((t) => { if (DS.todo(t.id) && rootTodo(t)) deleted.add('todo:' + t.id); });
        ownEvents.forEach((e) => {
          const item = { id: DS.uid('tr'), kind: 'event', at: U.TODAY, event: JSON.parse(JSON.stringify(e)) };
          DS.D.trash.unshift(item); items.push(item);
        });
        DS.D.events = DS.D.events.filter((e) => e.cal !== id);
      } else if (target) {
        ownTodos.forEach((t) => { t.cal = target; moved.push({ kind: 'todo', id: t.id }); });
        ownEvents.forEach((e) => { e.cal = target; moved.push({ kind: 'event', id: e.id }); });
      } else if (ownTodos.length || ownEvents.length) {
        /* T06 safety net: never remove a calendar while it still owns objects.
           Move them to an existing calendar instead of leaving dead ids. */
        const fallback = (DS.D.calendars.find((x) => x.id !== id) || {}).id;
        if (fallback) {
          ownTodos.forEach((t) => { t.cal = fallback; moved.push({ kind: 'todo', id: t.id }); });
          ownEvents.forEach((e) => { e.cal = fallback; moved.push({ kind: 'event', id: e.id }); });
        }
      }
      DS.D.calendars = DS.D.calendars.filter((x) => x.id !== id);
      if (isDefault) {
        /* the replacement is the one the user picked (or the move target they just
           chose) — never a silent fallback to an undefined id (G06/D补) */
        const nc = newDefault || (target && target !== '__trash' ? target : null) || DS.D.calendars[0].id;
        DS.D.defaultCal = nc;
      }
      const chosenDefault = DS.D.defaultCal;
      /* R8-G/R11-A: the deletion is ONE commit taken against the pre-change snapshot;
         a refused write restores the dataset and the draft exactly, and claims no
         success. Draft repair runs only after the write really landed. */
      const committed = DS.persist();
      if (!committed) {
        DS.restoreSnapshot(snap);
        if (draftBefore) S.composer = draftBefore;
        DS.render();
        DS.toast('本地存储写入失败：没有删除日历，内容与默认日历保持原样。请检查浏览器存储权限后重试。', null, null, { ttl: 8000 });
        return;
      }
      /* S68: any live draft that still names this calendar is repaired now */
      DS.reconcileDraft && DS.reconcileDraft('cal', id);
      if (S.settings.edit === id) S.settings.edit = null;
      DS.render();
      const first = DS.D.calendars[0];
      DS.toast('已删除日历「' + c.name + '」' + (isDefault ? '，默认改为「' + DS.calName(DS.D.defaultCal) + '」' : ''), '撤销', () => {
        /* U133/U187: resolve the CURRENT trash entries by id. A whole-dataset rollback
           replaces the object graph, so the old closure must never be written back,
           and a permanently deleted entry can never be resurrected. */
        const curItems = target === '__trash'
          ? items.map((item) => DS.D.trash.find((x) => x.id === item.id)).filter(Boolean)
          : [];
        if (target === '__trash' && curItems.length !== items.length) {
          DS.toast('其中一些内容已在回收站被永久删除；撤销会恢复一个不完整的日历，因此不再可用');
          return;
        }
        /* U175: before any mutation, collect every object this Undo would restore and
           make sure each parentId resolves to live data or to the same restore set.
           A missing parent means "restore the parent first", never a silent orphan. */
        if (target === '__trash') {
          const treeIds = new Set();
          curItems.forEach((item) => {
            if (!item.todo) return;
            const ids = item.treeIds || [item.todo.id].concat((item.children || []).map((k) => k.id));
            ids.forEach((oid) => treeIds.add(oid));
          });
          const liveIds = new Set(DS.D.todos.map((t) => t.id));
          let missingParent = null;
          curItems.forEach((item) => {
            if (!item.todo) return;
            const nodes = [item.todo].concat(item.children || []);
            nodes.forEach((o) => {
              if (o.parentId && !liveIds.has(o.parentId) && !treeIds.has(o.parentId)) missingParent = missingParent || o;
            });
          });
          if (missingParent) {
            DS.toast('「' + (missingParent.title || '一个子任务') + '」的父任务仍在回收站；先恢复父任务，再撤销这次日历删除', null, null, { ttl: 8000 });
            return;
          }
        }
        const undoSnap = DS.snapshot();
        const undoDraft = S.composer ? JSON.parse(JSON.stringify(S.composer)) : null;
        const fail = () => {
          DS.restoreSnapshot(undoSnap);
          if (undoDraft) S.composer = undoDraft;
          DS.render();
          DS.toast('本地存储写入失败：撤销没有生效，日历保持删除状态', null, null, { ttl: 7000 });
        };
        if (!DS.cal(id)) DS.D.calendars.push(c);
        if (target === '__trash') {
          /* restore parents before the items that depend on them, so no intermediate
             state can contain an orphan child */
          const live = new Set(DS.D.todos.map((t) => t.id));
          const pending = curItems.slice();
          const ordered = [];
          while (pending.length) {
            const i = pending.findIndex((item) => {
              if (!item.todo) return true;
              const pid = item.todo.parentId;
              if (!pid) return true;
              const inAnother = pending.some((x) => x !== item && x.todo && (x.treeIds || [x.todo.id].concat((x.children || []).map((k) => k.id))).includes(pid));
              return !inAnother || live.has(pid);
            });
            if (i < 0) break;
            const item = pending.splice(i, 1)[0];
            ordered.push(item);
            if (item.todo) (item.treeIds || [item.todo.id].concat((item.children || []).map((k) => k.id))).forEach((oid) => live.add(oid));
          }
          ordered.forEach((item) => { DS.D.trash = DS.D.trash.filter((x) => x.id !== item.id); });
          ordered.forEach((item) => {
            if (item.todo) DS.restoreTodoTree(item, id);
            else if (item.event) {
              const ev = JSON.parse(JSON.stringify(item.event));
              ev.cal = id;
              ev.tags = (ev.tags || []).filter((gid) => !!DS.tag(gid)); /* U187: dead tags never come back */
              if (!DS.ev(ev.id)) DS.D.events.push(ev);
            }
          });
        } else if (target) {
          /* U89: only undo what this deletion did. If the user has since moved an
             object to another calendar, keeping that newer choice is the truthful
             behaviour — never silently overwrite it with the deleted calendar. */
          moved.forEach((x) => {
            const o = x.kind === 'todo' ? DS.todo(x.id) : DS.ev(x.id);
            if (o && o.cal === target) o.cal = id;
          });
        }
        /* likewise, do not overwrite a default the user picked after the deletion */
        if (isDefault && DS.D.defaultCal === chosenDefault) DS.D.defaultCal = prevDefault;
        if (!DS.persist()) { fail(); return; }
        DS.render();
        DS.toast('已恢复日历「' + c.name + '」');
      });
      void descend; void first;
    };
    if (!n) {
      if (isDefault) { pickDefault((ndef) => { if (ndef) proceed(null, ndef); }); return; }
      proceed(null); return;
    }
    /* U88 补充要求：确认框必须说明跨日历子任务会随父任务一起进入回收站 */
    const ownIds = new Set(DS.D.todos.filter((t) => t.cal === id).map((t) => t.id));
    const crossKids = DS.D.todos.filter((t) => t.parentId && ownIds.has(t.parentId) && t.cal !== id).length;
    DS.dialog({
      title: '删除「' + c.name + '」', width: 420, deferClose: true,
      body: '<p class="p-note">这个日历里还有 ' + n + ' 项内容。删除日历前先决定如何处理它们。</p>' +
        '<div class="del-choices"><button type="button" data-move><b>移动内容</b><span>' + others.length + ' 个候选日历</span></button>' +
        '<button type="button" data-trash><b>连同内容移入回收站</b><span>可逐项恢复</span></button></div>' +
        (crossKids ? '<div class="ok-note">其中 ' + crossKids + ' 个子任务属于其他日历，但父任务在这里，会随父任务一起移入回收站（撤销时完整恢复原归属）。</div>' : '') +
        '<div class="ok-note">删除会在 5 秒内提供撤销；撤销时日历与里面的内容一起恢复。</div>',
      onMount: (root, close) => {
        root.querySelector('[data-move]').onclick = () => {
          close();
          const chooseTarget = () => DS.dialog({
            title: '移动到哪个日历', width: 380,
            body: '<div class="cal-list">' + others.map((o) => '<button type="button" data-t="' + o.id + '" class="cal-item"><span class="sw2"><i style="background:' + (DS.isDark() ? o.dcolor : o.color) + '"></i></span><span class="n">' + esc(o.name) + '</span>' +
              I('chevR', 12) + '</button>').join('') + '</div>',
            foot: '<button class="btn" type="button" data-c>取消</button>',
            onMount: (r2, c2) => {
              r2.querySelectorAll('[data-t]').forEach((b) => b.onclick = () => { const t = b.dataset.t; c2(); pickDefault((ndef) => { if (isDefault && !ndef) return; proceed(t, ndef); }); });
              r2.querySelector('[data-c]').onclick = () => c2(true);
            },
          });
          chooseTarget();
        };
        root.querySelector('[data-trash]').onclick = () => { close(); DS.confirmAction('连同内容移入回收站？', n + ' 项内容会进入回收站，日历本身被删除。' + (crossKids ? '其中 ' + crossKids + ' 个子任务属于其他日历，会随父任务一起移入。' : ''), '确认', () => pickDefault((ndef) => { if (isDefault && !ndef) return; proceed('__trash', ndef); })); };
      },
    });
  }

  /* ---------- tag CRUD ---------- */
  function createTag() {
    DS.dialog({
      title: '新建标签', width: 360,
      body: '<label class="srch"><span class="lb">名称</span><input data-n placeholder="例如 论文" maxlength="16"></label>' +
        '<div class="section-h" style="margin-top:12px"><b>颜色</b></div><div class="sw-swatches">' +
        ['#5F7183', '#8A7B5F', '#A8481E', '#5E7A64', '#7D6E86', '#7D5416', '#85525F', '#3F6B68', '#2D4F7C'].map((col, i) =>
          '<button type="button" class="swatch' + (i === 0 ? ' on' : '') + '" data-col="' + col + '" style="background:' + col + '"></button>').join('') + '</div>',
      foot: '<button class="btn" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>创建</button>',
      onMount: (root, close) => {
        let col = '#5F7183';
        root.querySelectorAll('[data-col]').forEach((b) => b.onclick = () => { col = b.dataset.col; root.querySelectorAll('[data-col]').forEach((x) => x.classList.toggle('on', x === b)); });
        const inp = root.querySelector('[data-n]'); inp.focus();
        const ok = () => {
          const name = inp.value.trim();
          if (!name) { inp.classList.add('err'); return; }
          if (DS.D.tags.some((t) => t.name === name)) { DS.toast('已有同名标签'); return; }
          const t = { id: DS.uid('tg'), name, color: col };
          DS.D.tags.push(t); DS.persist(); close(); DS.render();
          DS.toast('已创建标签「' + name + '」', '撤销', () => {
            /* S69: if the tag is already in use, removing it would leave invalid
               references. Block the undo and say why — never strand a tag id. */
            const used = DS.D.todos.some((x) => (x.tags || []).includes(t.id)) || DS.D.events.some((x) => (x.tags || []).includes(t.id))
              || DS.D.trash.some((x) => (x.todo && (x.todo.tags || []).includes(t.id)) || (x.event && (x.event.tags || []).includes(t.id)));
            if (used) { DS.toast('「' + name + '」已经被对象使用；先解除引用再撤销'); return; }
            if (S.settings.edit === t.id) S.settings.edit = null;
            DS.D.tags = DS.D.tags.filter((x) => x.id !== t.id); DS.persist(); DS.render();
          });
        };
        root.querySelector('[data-ok]').onclick = ok;
        inp.onkeydown = (e) => { if (e.isComposing || e.keyCode === 229) return; if (e.key === 'Enter') { e.preventDefault(); ok(); } };
        root.querySelector('[data-c]').onclick = () => close(true);
      },
    });
  }

  function deleteTag(id) {
    const t = DS.tag(id); if (!t) return;
    const n = countTag(id);
    DS.confirmAction('删除标签「' + t.name + '」？', n ? '会从 ' + n + ' 个对象上解除这个标签；对象本身不变。' : '这个标签还没有被使用。', '删除标签', () => {
      /* U189: one snapshot before the first mutation; the delete is one commit and
         the draft repair runs only when that commit really landed. */
      const snap = DS.snapshot();
      const draftBefore = S.composer ? JSON.parse(JSON.stringify(S.composer)) : null;
      const affectedT = DS.D.todos.filter((x) => (x.tags || []).includes(id)).map((x) => x.id);
      const affectedE = DS.D.events.filter((x) => (x.tags || []).includes(id)).map((x) => x.id);
      /* trashed copies carry the same tag ids; they must lose the reference too, or a
         restored item re-appears with a ghost tag (G07). Remember object ids only —
         the Undo resolves them against the CURRENT graph. */
      const trashedTodoIds = [];
      const trashedEventIds = [];
      DS.D.trash.forEach((x) => {
        if (x.todo && (x.todo.tags || []).includes(id)) trashedTodoIds.push(x.todo.id);
        if (x.event && (x.event.tags || []).includes(id)) trashedEventIds.push(x.event.id);
        (x.children || []).forEach((c) => { if ((c.tags || []).includes(id)) trashedTodoIds.push(c.id); });
      });
      const strip = (o) => { if (o && (o.tags || []).includes(id)) o.tags = o.tags.filter((y) => y !== id); };
      DS.D.todos.forEach(strip); DS.D.events.forEach(strip);
      DS.D.trash.forEach((x) => { strip(x.todo); strip(x.event); (x.children || []).forEach(strip); });
      DS.D.tags = DS.D.tags.filter((x) => x.id !== id);
      if (!DS.persist()) {
        DS.restoreSnapshot(snap);
        if (draftBefore) S.composer = draftBefore;
        DS.render();
        DS.toast('本地存储写入失败：标签没有删除，关联与草稿保持原样', null, null, { ttl: 7000 });
        return;
      }
      /* S68 repair only after the delete is real */
      DS.reconcileDraft && DS.reconcileDraft('tag', id);
      S.settings.edit = null;
      DS.render();
      DS.toast('已删除标签「' + t.name + '」', '撤销', () => {
        const undoSnap = DS.snapshot();
        const undoDraft = S.composer ? JSON.parse(JSON.stringify(S.composer)) : null;
        if (!DS.D.tags.some((x) => x.id === id)) DS.D.tags.push(JSON.parse(JSON.stringify(t)));
        const add = (o) => {
          if (!o) return; /* permanently deleted object: never resurrect it */
          o.tags = Array.isArray(o.tags) ? o.tags : [];
          if (!o.tags.includes(id)) o.tags.push(id);
        };
        /* U90/U189: resolve each reference against the object's CURRENT identity,
           whether it is live or still inside a trash item. */
        affectedT.concat(trashedTodoIds).forEach((oid) => add(DS.findAnyTodo(oid)));
        affectedE.concat(trashedEventIds).forEach((oid) => add(DS.findAnyEvent(oid)));
        if (!DS.persist()) {
          DS.restoreSnapshot(undoSnap);
          if (undoDraft) S.composer = undoDraft;
          DS.render();
          DS.toast('本地存储写入失败：撤销没有生效，标签保持删除状态', null, null, { ttl: 7000 });
          return;
        }
        DS.render();
      });
    }, { danger: true });
  }

  /* ---------- trash restore with calendar re-selection ---------- */
  /* S06: a restored sub-task must never land with a dangling parentId. If the
     parent is still in the trash we restore it first (or let the user detach the
     child and restore it as a top-level todo) — never a silent orphan. */
  DS.restoreTrash = function (id, opts) {
    opts = opts || {};
    const x = DS.D.trash.find((y) => y.id === id);
    if (!x) return;
    const o = x.todo || x.event;
    /* identity check first: a stale item must not create a second copy (D) */
    if (!o || !DS.trashIdentityOk(x)) { DS.toast('这个对象已经存在，不需要再次恢复'); return; }
    const doRestore = (calId, detach) => {
      /* U185: snapshot BEFORE the first mutation, and restore from a FULL copy
         (root + children). The live trash entry must never be rewritten or
         reordered by a refused restore. */
      const snap = DS.snapshot();
      const draftBefore = S.composer ? JSON.parse(JSON.stringify(S.composer)) : null;
      const copy = JSON.parse(JSON.stringify(x));
      const obj = copy.kind === 'todo' ? copy.todo : copy.event;
      obj.cal = calId;
      if (detach) delete obj.parentId;
      /* U92: remember which todos already existed before this restore, so Undo can
         tell a pre-existing child (or one added later by the user) apart from the
         objects this restore actually inserted. */
      const preIds = new Set(DS.D.todos.map((y) => y.id));
      let inserted;
      if (copy.kind === 'todo') {
        /* children travel with the parent; their own calendar falls back to the
           chosen one only when theirs no longer exists (R02) */
        inserted = DS.restoreTodoTree(copy, calId);
      } else { DS.D.events.unshift(obj); inserted = [obj.id]; }
      DS.D.trash = DS.D.trash.filter((y) => y.id !== id);
      /* R8-G/U185: a refused restore puts the whole dataset back exactly — content,
         order and draft — and claims nothing. */
      if (!DS.persist()) {
        DS.restoreSnapshot(snap);
        if (draftBefore) S.composer = draftBefore;
        DS.render();
        DS.toast('本地存储写入失败：没有恢复，回收站保持原样。请检查浏览器存储权限后重试。', null, null, { ttl: 7000 });
        return;
      }
      DS.render();
      if (opts.quiet) return;
      /* U149/U150: remember exactly what this restore inserted. A later edit or a
         later re-delete makes the old "undo restore" unsafe; it must not discard
         new work or create a second trash entry. */
      const restoredCopies = x.kind === 'todo'
        ? inserted.map((oid) => { const cur = DS.todo(oid); return cur ? JSON.parse(JSON.stringify(cur)) : null; }).filter(Boolean)
        : (DS.ev(obj.id) ? [JSON.parse(JSON.stringify(DS.ev(obj.id)))] : []);
      const n = 1 + (x.children || []).length;
      DS.toast('已恢复「' + obj.title + '」' + (n > 1 ? '及 ' + (x.children || []).length + ' 个子任务' : ''), '撤销', () => {
        const missing = x.kind === 'todo' ? inserted.some((oid) => !DS.todo(oid)) : !DS.ev(obj.id);
        if (missing) { DS.toast('恢复之后对象已被再次删除或移走；旧的撤销不再可用'); return; }
        const changed = restoredCopies.some((copy) => {
          const cur = x.kind === 'todo' ? DS.todo(copy.id) : DS.ev(copy.id);
          return !cur || JSON.stringify(cur) !== JSON.stringify(copy);
        });
        if (changed) { DS.toast('恢复之后对象已有新的编辑或计划；撤销会丢掉这些内容，因此不再可用', null, null, { ttl: 6500 }); return; }
        /* U186: snapshot BEFORE the first business mutation (the detach below), so a
           refused Undo write restores the exact pre-Undo parent links. */
        const undoSnap = DS.snapshot();
        /* U92: removing a restored parent must not orphan a child the user created
           AFTER the restore. A child that already existed before the restore is not
           newer work; it is detached below and survives. */
        if (inserted.length) {
          const newer = DS.D.todos.filter((y) => inserted.includes(y.parentId) && !inserted.includes(y.id) && !preIds.has(y.id));
          if (newer.length) {
            DS.toast('恢复后已经新增了子任务「' + newer[0].title + '」；先处理它，再撤销这次恢复');
            return;
          }
          DS.D.todos.forEach((y) => {
            if (inserted.includes(y.parentId) && !inserted.includes(y.id)) delete y.parentId;
          });
        }
        /* S09: remove exactly what this restore inserted — a child that already
           existed before the restore must survive the undo */
        if (x.kind === 'todo') DS.D.todos = DS.D.todos.filter((y) => !inserted.includes(y.id));
        else DS.D.events = DS.D.events.filter((y) => y.id !== obj.id);
        if (!DS.D.trash.some((y) => y.id === x.id)) DS.D.trash.unshift(x);
        if (!DS.persist()) {
          DS.restoreSnapshot(undoSnap); DS.render();
          DS.toast('本地存储写入失败：撤销没有生效，对象保持恢复状态', null, null, { ttl: 7000 });
          return;
        }
        DS.render();
      });
    };
    const pickCal = (detach) => {
      DS.dialog({
        title: '原日历已不存在', width: 380,
        body: '<p class="p-note">「' + esc(o.title) + '」原来属于一个已被删除的日历。恢复前必须先选一个仍存在的日历。</p>' +
          '<div class="cal-list">' + DS.D.calendars.map((c) => '<button type="button" data-rcal="' + c.id + '" class="cal-item"><span class="sw2"><i style="background:' + (DS.isDark() ? c.dcolor : c.color) + '"></i></span><span class="n">' + esc(c.name) + '</span>' +
            (c.id === DS.D.defaultCal ? '<span class="def">默认</span>' : '') + I('chevR', 12) + '</button>').join('') + '</div>',
        foot: '<button class="btn" type="button" data-c>取消</button>',
        onMount: (root, close) => {
          /* U91: the chosen calendar must not discard an earlier "restore as an
             independent todo" decision — keep detach through the picker. */
          root.querySelectorAll('[data-rcal]').forEach((b) => b.onclick = () => { close(); doRestore(b.dataset.rcal, detach); });
          root.querySelector('[data-c]').onclick = () => close(true);
        },
      });
    };
    const proceed = (detach) => {
      if (DS.cal(o.cal)) { doRestore(o.cal, detach); return; }
      if (opts.auto) { doRestore((DS.D.calendars[0] || {}).id, detach); return; }
      pickCal(detach);
    };
    if (x.kind === 'todo' && o.parentId && !DS.todo(o.parentId)) {
      const holder = DS.D.trash.find((y) => y.todo && (y.todo.id === o.parentId || (y.children || []).some((c) => c.id === o.parentId)));
      if (!holder) {
        DS.dialog({
          title: '父任务不在库存里', width: 400,
          body: '<p class="p-note">「' + esc(o.title) + '」的父任务已被永久删除。恢复成独立待办，还是取消？</p>',
          foot: '<button class="btn" type="button" data-c>取消</button><button class="btn primary" type="button" data-detach>作为独立待办恢复</button>',
          onMount: (root, close) => {
            root.querySelector('[data-c]').onclick = () => close(true);
            root.querySelector('[data-detach]').onclick = () => { close(); proceed(true); };
          },
        });
        return;
      }
      DS.dialog({
        title: '父任务也在回收站', width: 420,
        body: '<p class="p-note">「' + esc(o.title) + '」属于仍在回收站的「' + esc((holder.todo || (holder.children || []).find((c) => c.id === o.parentId) || {}).title || '父任务') + '」。先恢复父任务再恢复它，避免出现没有父级的子任务。</p>',
        foot: '<button class="btn" type="button" data-c>取消</button><button class="btn" type="button" data-detach>作为独立待办恢复</button><button class="btn primary" type="button" data-parent>先恢复父任务</button>',
        onMount: (root, close) => {
          root.querySelector('[data-c]').onclick = () => close(true);
          root.querySelector('[data-detach]').onclick = () => { close(); proceed(true); };
          root.querySelector('[data-parent]').onclick = () => {
            close();
            DS.restoreTrash(holder.id, { auto: true, quiet: true });
            /* the parent is live now; if its calendar was re-picked we already
               used a valid one, so this child can restore on its own calendar
               or fall back to the parent's (S06) */
            DS.restoreTrash(id);
          };
        },
      });
      return;
    }
    proceed(false);
  };

  /* S56: read-only preview of a trashed object. A normal Detail would look in the
     live inventory, find nothing and claim the object does not exist. */
  function trashPreview(x, o) {
    const isT = !!x.todo;
    const rows = [];
    rows.push(['类型', isT ? '待办' : '日程']);
    rows.push(['标题', o.title]);
    rows.push(['原日历', DS.calName(o.cal)]);
    if (isT) {
      /* S56: `due` is a structured value ({date,time,hasTime}), not a timestamp
         string — slicing it threw and the preview never opened. */
      if (o.due && o.due.date) rows.push(['截止', U.md(o.due.date) + (o.due.hasTime && o.due.time ? ' ' + o.due.time : '')]);
      if (o.done) rows.push(['状态', '已完成']);
      if (o.repeat) rows.push(['重复', DS.repLabel(o.repeat)]);
      if (o.notes) rows.push(['备注', o.notes]);
      if ((o.tags || []).length) rows.push(['标签', o.tags.map((id) => (DS.tag(id) || {}).name || '已删除标签').join('、')]);
      if (o.parentId) rows.push(['父任务', (DS.todo(o.parentId) || {}).title || '（已不在库存）']);
      if ((x.children || []).length) rows.push(['子任务', x.children.map((c) => c.title).join('、')]);
    } else {
      rows.push(['时间', U.md(o.start.slice(0, 10)) + ' ' + o.start.slice(11, 16) + '–' + (o.end.slice(0, 10) !== o.start.slice(0, 10) ? U.md(o.end.slice(0, 10)) + ' ' : '') + o.end.slice(11, 16)]);
      if (o.loc) rows.push(['地点', o.loc]);
      if (o.notes) rows.push(['备注', o.notes]);
      if ((o.tags || []).length) rows.push(['标签', o.tags.map((id) => (DS.tag(id) || {}).name || '已删除标签').join('、')]);
    }
    rows.push(['删除于', U.mdShort(x.at)]);
    DS.dialog({
      title: '回收站预览', width: 420,
      body: '<div class="trash-preview">' + rows.map(([k, v]) => '<div class="tp-row"><span class="k">' + esc(k) + '</span><span class="v">' + esc(String(v)) + '</span></div>').join('') + '</div>' +
        '<p class="p-note" style="margin-top:10px">这是只读预览。恢复后才会重新出现在待办与日历里。</p>',
      foot: '<button class="btn" type="button" data-c>关闭</button><button class="btn primary" type="button" data-r>恢复</button>',
      onMount: (root, close) => {
        root.querySelector('[data-c]').onclick = () => close(true);
        root.querySelector('[data-r]').onclick = () => { close(); DS.restoreTrash(x.id); };
      },
    });
  }
})();

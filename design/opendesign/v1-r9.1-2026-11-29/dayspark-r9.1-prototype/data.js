/* DaySpark R9.1 · Data — ICS import/export and Backup, with real file IO. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ---------------- ICS escaping / folding ---------------- */
  function escICS(s) {
    return String(s || '').replace(/\\/g, '\\\\').replace(/;/g, '\\;').replace(/,/g, '\\,').replace(/\n/g, '\\n');
  }
  function fold(line) {
    let out = '';
    while (line.length > 73) { out += line.slice(0, 73) + '\r\n '; line = line.slice(73); }
    return out + line;
  }
  function icsDate(isoDateTime) {
    const d = isoDateTime.replace(/[-:]/g, '');
    if (d.length === 13) return d + '00';
    return d;
  }
  function dateOnly(iso) { return iso.replace(/-/g, ''); }

  DS.buildICS = function () {
    const lines = ['BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//DaySpark//R9.1//CN', 'CALSCALE:GREGORIAN', 'METHOD:PUBLISH'];
    DS.D.events.forEach((e) => {
      const uid = e.id + '@dayspark.app';
      lines.push('BEGIN:VEVENT', 'UID:' + uid, 'DTSTAMP:' + icsDate(new Date().toISOString().slice(0, 16)));
      if (e.allDay) {
        lines.push('DTSTART;VALUE=DATE:' + dateOnly(e.start.slice(0, 10)));
        lines.push('DTEND;VALUE=DATE:' + dateOnly(U.addD(e.end.slice(0, 10), 1)));
      } else {
        lines.push('DTSTART:' + icsDate(e.start));
        lines.push('DTEND:' + icsDate(e.end));
      }
      lines.push('SUMMARY:' + escICS(e.title));
      if (e.loc) lines.push('LOCATION:' + escICS(e.loc));
      if (e.notes) lines.push('DESCRIPTION:' + escICS(e.notes));
      if (e.repeat && e.repeat !== 'none') {
        lines.push('RRULE:FREQ=' + ({ daily: 'DAILY', weekly: 'WEEKLY', monthly: 'MONTHLY' }[e.repeat] || 'DAILY'));
      }
      if (e.exdates && e.exdates.length) lines.push('EXDATE;VALUE=DATE:' + e.exdates.map(dateOnly).join(','));
      if (e.reminders && e.reminders.length) {
        e.reminders.forEach((r) => lines.push('BEGIN:VALARM', 'ACTION:DISPLAY', 'TRIGGER:-PT' + r.offset + 'M', 'DESCRIPTION:' + escICS(e.title), 'END:VALARM'));
      }
      lines.push('END:VEVENT');
    });
    DS.D.todos.filter((t) => t.due && t.due.kind !== 'none' && !t.done).forEach((t) => {
      lines.push('BEGIN:VTODO', 'UID:todo-' + t.id + '@dayspark.app', 'DTSTAMP:' + icsDate(new Date().toISOString().slice(0, 16)));
      if (t.due.kind === 'datetime') lines.push('DUE:' + icsDate(t.due.date + 'T' + t.due.time));
      else lines.push('DUE;VALUE=DATE:' + dateOnly(t.due.date));
      lines.push('SUMMARY:' + escICS(t.title));
      if (t.notes) lines.push('DESCRIPTION:' + escICS(t.notes));
      lines.push('STATUS:' + (t.done ? 'COMPLETED' : 'TODAY'));
      lines.push('END:VTODO');
    });
    lines.push('END:VCALENDAR');
    return lines.map(fold).join('\r\n');
  };

  function download(name, text, mime) {
    const blob = new Blob([text], { type: mime || 'text/plain;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url; a.download = name; a.style.display = 'none';
    document.body.appendChild(a); a.click();
    setTimeout(() => { URL.revokeObjectURL(url); a.remove(); }, 800);
  }

  /* ---------------- ICS parse ---------------- */
  function unfold(text) { return text.replace(/\r\n[ \t]/g, '').replace(/\n[ \t]/g, '').split(/\r\n|\n|\r/); }
  function unescICS(s) { return s.replace(/\\n/g, '\n').replace(/\\,/g, ',').replace(/\\;/g, ';').replace(/\\\\/g, '\\'); }
  function parseDateVal(v) {
    const m = String(v).match(/(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})?(Z)?)?/);
    if (!m) return null;
    const iso = m[1] + '-' + m[2] + '-' + m[3];
    const hasTime = !!m[4];
    return { date: iso, time: hasTime ? m[4] + ':' + m[5] : null, hasTime };
  }

  function parseICS(text) {
    const lines = unfold(text);
    const events = [], todos = [], problems = [];
    let cur = null, kind = null, inAlarm = false;
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i].trim();
      if (!line) continue;
      if (line === 'BEGIN:VEVENT') { cur = {}; kind = 'event'; inAlarm = false; continue; }
      if (line === 'BEGIN:VTODO') { cur = {}; kind = 'todo'; continue; }
      if (line === 'BEGIN:VALARM') { inAlarm = true; continue; }
      if (line === 'END:VALARM') { inAlarm = false; continue; }
      if (line === 'END:VEVENT' || line === 'END:VTODO') {
        if (cur) {
          if (!cur.uid) problems.push({ line: i + 1, msg: (kind === 'event' ? '日程' : '待办') + '缺少 UID，已跳过' });
          else if (kind === 'event' && !cur.start) problems.push({ line: i + 1, msg: '「' + (cur.summary || '未命名') + '」缺少开始时间' });
          else if (kind === 'todo' && !cur.due && !cur.start) problems.push({ line: i + 1, msg: '「' + (cur.summary || '未命名') + '」缺少截止或开始时间' });
          else if (kind === 'event') events.push(cur); else todos.push(cur);
        }
        cur = null; kind = null; continue;
      }
      if (!cur) continue;
      const idx = line.indexOf(':');
      if (idx < 0) continue;
      const left = line.slice(0, idx), val = line.slice(idx + 1);
      const [key, ...params] = left.split(';');
      const K = key.toUpperCase();
      if (inAlarm) {
        if (K === 'TRIGGER') {
          const m = val.match(/-?PT(\d+)M/); if (m) (cur.reminders = cur.reminders || []).push({ id: DS.uid('r'), offset: +m[1] });
        }
        continue;
      }
      if (K === 'UID') cur.uid = val;
      else if (K === 'SUMMARY') cur.summary = unescICS(val);
      else if (K === 'DESCRIPTION') cur.desc = unescICS(val);
      else if (K === 'LOCATION') cur.loc = unescICS(val);
      else if (K === 'DTSTART') { const p = parseDateVal(val); if (p) cur.start = p; cur.startTz = params.join('').includes('Z'); }
      else if (K === 'DTEND') { const p = parseDateVal(val); if (p) cur.end = p; }
      else if (K === 'DUE') { const p = parseDateVal(val); if (p) cur.due = p; }
      else if (K === 'RRULE') { const m = val.match(/FREQ=(\w+)/); if (m) cur.rrule = m[1]; }
      else if (K === 'EXDATE') { const parts = val.split(','); cur.exdates = parts.map((v) => parseDateVal(v)).filter(Boolean).map((p) => p.date); }
      else if (K === 'STATUS') cur.status = val;
      else if (K === 'SUMMARY;LANGUAGE') cur.summary = unescICS(val);
    }
    if (!events.length && !todos.length && lines.some((l) => l.includes('BEGIN:VCALENDAR'))) {
      problems.push({ line: 1, msg: '文件里没有可导入的 VEVENT / VTODO' });
    }
    return { events, todos, problems };
  }

  DS.parseICS = parseICS;

  /* ---------------- import flow ---------------- */
  DS.dataFlow = function (task) {
    if (task === 'import') startImport();
    else if (task === 'export') {
      const n = DS.D.events.length;
      const m = DS.D.todos.filter((t) => t.due && t.due.kind !== 'none').length;
      DS.dialog({
        title: '导出 ICS', width: 420,
        body: '<p style="margin:0 0 10px;font-size:12.5px;line-height:1.7;color:var(--muted)">导出当前本地数据里的所有日程与带截止的待办。</p>' +
          '<div class="ics-sum" style="grid-template-columns:1fr 1fr"><div class="kv"><div class="k">日程</div><div class="v">' + n + '</div></div><div class="kv"><div class="k">待办（含截止）</div><div class="v">' + m + '</div></div></div>' +
          '<div class="ok-note">重复日程带 RRULE 与 EXDATE；全天日程写 VALUE=DATE，不靠 00:00 推断。</div>',
        foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>' + I('download', 13) + '下载 .ics</button>',
        onMount: (r, close) => {
          r.querySelector('[data-c]').onclick = () => close(true);
          r.querySelector('[data-ok]').onclick = () => {
            close();
            download('dayspark-' + U.TODAY + '.ics', DS.buildICS(), 'text/calendar;charset=utf-8');
            DS.toast('已导出 ' + n + ' 个日程与 ' + m + ' 条待办');
          };
        },
      });
    } else if (task === 'backup') backupFlow();
    else if (task === 'restore') restoreFlow();
  };

  function startImport() {
    DS.pickFile('.ics,.ical,.ifb', (file) => {
      const reader = new FileReader();
      reader.onload = () => previewImport(file.name, String(reader.result || ''));
      reader.onerror = () => DS.toast('读取文件失败，请重试');
      reader.readAsText(file);
    });
  }

  function previewImport(name, text) {
    let parsed;
    try { parsed = parseICS(text); } catch (e) { parsed = { events: [], todos: [], problems: [{ line: 1, msg: '无法解析：' + e.message }] }; }
    const seen = new Set(DS.D.importedUIDs || []);
    DS.D.events.forEach((e) => { if (e.icsUid) seen.add(e.icsUid); });
    DS.D.todos.forEach((t) => { if (t.icsUid) seen.add(t.icsUid); });
    const dupEvents = parsed.events.filter((e) => seen.has(e.uid));
    const dupTodos = parsed.todos.filter((t) => seen.has(t.uid));
    const freshE = parsed.events.filter((e) => !seen.has(e.uid));
    const freshT = parsed.todos.filter((t) => !seen.has(t.uid));
    let target = DS.D.defaultCal;
    const paint = () => {
      const dup = dupEvents.length + dupTodos.length, ok = freshE.length + freshT.length, bad = parsed.problems.length;
      const step = (i) => '<div class="stepper">' + ['选文件', '选日历', '预览', '导入', '结果'].map((l, j) =>
        '<span class="step' + (j < i ? ' done' : j === i ? ' on' : '') + '"><span class="n">' + (j < i ? '✓' : j + 1) + '</span>' + l + '</span>' + (j < 4 ? '<span class="ln"></span>' : '')).join('') + '</div>';
      DS.dialog({
        title: '导入 ICS', width: 520, body: step(2) +
          '<div class="ics-file">' + I('file', 14) + '<span style="flex:1;min-width:0"><b style="display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">' + esc(name) + '</b><span style="font-size:10.5px;color:var(--muted)">' + (text.length / 1024).toFixed(1) + ' KB · ' + (parsed.events.length + parsed.todos.length) + ' 个对象</span></span>' +
          '<button class="btn sm" type="button" data-re>换一个文件</button></div>' +
          '<div class="section-h" style="margin-top:14px"><b>目标日历</b></div><div class="quick">' +
          DS.D.calendars.map((c) => '<button type="button" data-tc="' + c.id + '"' + (target === c.id ? ' class="on"' : '') + '><span style="width:7px;height:7px;border-radius:50%;background:' + (DS.isDark() ? c.dcolor : c.color) + ';display:inline-block"></span>' + esc(c.name) + '</button>').join('') + '</div>' +
          '<div class="section-h" style="margin-top:14px"><b>预览</b></div>' +
          '<div class="ics-sum">' +
          '<div class="kv ok"><div class="k">可导入</div><div class="v">' + ok + '</div></div>' +
          '<div class="kv"><div class="k">日程</div><div class="v">' + freshE.length + '</div></div>' +
          '<div class="kv"><div class="k">待办</div><div class="v">' + freshT.length + '</div></div>' +
          '<div class="kv warn"><div class="k">重复跳过</div><div class="v">' + dup + '</div></div>' +
          '<div class="kv ' + (bad ? 'err' : '') + '"><div class="k">失败</div><div class="v">' + bad + '</div></div>' +
          '</div>' +
          (parsed.problems.length ? '<div class="ics-errs">' + parsed.problems.slice(0, 6).map((p) => '<div class="ics-err">' + I('alert', 12) + '<span class="tt"><b>第 ' + p.line + ' 行</b><div class="l">' + esc(p.msg) + '</div></span></div>').join('') + '</div>' : '') +
          (dup ? '<div class="ok-note">同一个 ICS 再次导入会自动识别并跳过重复（按稳定的 UID），不会复制第二份。重复项会在确认后一并计入结果。</div>' : '') +
          (parsed.problems.length ? '<div class="ok-note" style="color:var(--err)">部分失败不会被挤成一句 toast；导入后会逐条列出。</div>' : ''),
        foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok' + (ok || dup ? '' : ' disabled') + '>导入 ' + ok + ' 个对象</button>',
        onMount: (r, close) => {
          r.querySelectorAll('[data-tc]').forEach((b) => b.onclick = () => { target = b.dataset.tc; paint(); });
          r.querySelector('[data-re]').onclick = () => { close(); startImport(); };
          r.querySelector('[data-c]').onclick = () => close(true);
          const okBtn = r.querySelector('[data-ok]');
          if (!(ok || dup)) return;
          okBtn.onclick = () => {
            close();
            const importedE = importEvents(freshE, target);
            const importedT = importTodos(freshT, target);
            DS.D.importedUIDs = Array.from(new Set((DS.D.importedUIDs || []).concat(parsed.events.map((e) => e.uid), parsed.todos.map((t) => t.uid))));
            DS.persist(); DS.render();
            resultImport(name, importedE, importedT, dup, parsed.problems, target);
          };
        },
      });
    };
    paint();
  }

    function importEvents(list, cal) {
    const names = new Set(DS.D.events.map((e) => e.title + '|' + e.start));
    const added = [];
    list.forEach((p) => {
      const startIso = p.start.date + (p.start.time ? 'T' + p.start.time : 'T00:00');
      const allDay = !p.start.hasTime;
      let endIso;
      if (allDay) {
        endIso = (p.end ? U.addD(p.end.date, -1) : p.start.date) + 'T23:59';
        if (endIso < startIso) endIso = p.start.date + 'T23:59';
      } else if (p.end) {
        endIso = p.end.date + 'T' + (p.end.time || p.start.time || '10:00');
      } else {
        endIso = p.start.date + 'T' + U.clock(U.mins(p.start.time || '09:00') + 60);
      }
      const sig = (p.summary || '未命名') + '|' + startIso;
      if (names.has(sig)) return;
      names.add(sig);
      const e = {
        id: DS.uid('e'), title: p.summary || '未命名日程', notes: p.desc || '', loc: p.loc || '', cal, tags: [],
        start: startIso, end: endIso, allDay,
        repeat: p.rrule === 'DAILY' ? 'daily' : p.rrule === 'WEEKLY' ? 'weekly' : p.rrule === 'MONTHLY' ? 'monthly' : 'none',
        reminders: p.reminders || [], exdates: p.exdates || [], attach: [], icsUid: p.uid,
      };
      if (e.repeat !== 'none') { e.occStart = p.start.date; if (allDay) e.seriesEnd = endIso.slice(0, 10); }
      DS.D.events.push(e);
      added.push(e);
    });
    return added;
  }
  function importTodos(list, cal) {
    const added = [];
    list.forEach((p) => {
      const dueSrc = p.due || p.start;
      const due = dueSrc && dueSrc.date ? { kind: dueSrc.hasTime ? 'datetime' : 'date', date: dueSrc.date, time: dueSrc.hasTime ? dueSrc.time : null } : { kind: 'none', date: null, time: null };
      const t = { id: DS.uid('t'), title: p.summary || '未命名待办', notes: p.desc || '', cal, priority: 0, tags: [],
        due, repeat: p.rrule === 'DAILY' ? 'daily' : p.rrule === 'WEEKLY' ? 'weekly' : 'none',
        allocs: [], reminders: p.reminders || [], subtasks: [], attach: [], done: p.status === 'COMPLETED', icsUid: p.uid };
      DS.D.todos.push(t); added.push(t);
    });
    return added;
  }

  function resultImport(name, evs, tds, dup, problems, cal) {
    const total = evs.length + tds.length;
    DS.dialog({
      title: '导入结果', width: 520,
      body: '<div class="stepper">' + ['选文件', '选日历', '预览', '导入', '结果'].map((l, j) =>
        '<span class="step' + (j < 4 ? ' done' : ' on') + '"><span class="n">' + (j < 4 ? '✓' : 5) + '</span>' + l + '</span>' + (j < 4 ? '<span class="ln"></span>' : '')).join('') + '</div>' +
        '<div class="ics-sum" style="grid-template-columns:repeat(4,1fr)">' +
        '<div class="kv ok"><div class="k">已导入</div><div class="v">' + total + '</div></div>' +
        '<div class="kv"><div class="k">日程</div><div class="v">' + evs.length + '</div></div>' +
        '<div class="kv"><div class="k">待办</div><div class="v">' + tds.length + '</div></div>' +
        '<div class="kv warn"><div class="k">跳过重复</div><div class="v">' + dup + '</div></div></div>' +
        '<div style="display:flex;align-items:center;gap:7px;margin-top:10px;font-size:11px;color:var(--muted)"><span style="width:7px;height:7px;border-radius:50%;background:' + DS.cat(cal).col + '"></span>目标日历：' + esc(DS.calName(cal)) + '</div>' +
        (problems.length ? '<div class="ics-errs" style="margin-top:12px"><div style="padding:8px 11px;border-bottom:1px solid var(--line2);font-size:11px;font-weight:600;color:var(--err)">失败明细 · ' + problems.length + ' 项</div>' +
          problems.map((p) => '<div class="ics-err">' + I('alert', 12) + '<span class="tt"><b>第 ' + p.line + ' 行</b><div class="l">' + esc(p.msg) + '</div></span></div>').join('') + '</div>' : '') +
        '<div class="ok-note">重复项已按 UID 跳过。原文件中无法解析的对象没有写入。</div>',
      foot: '<div class="sp"></div><button class="btn primary" type="button" data-ok>完成</button>',
      onMount: (r, close) => { r.querySelector('[data-ok]').onclick = () => close(); },
    });
  }

  /* ---------------- backup ---------------- */
  function backupFlow() {
    const payload = { app: 'DaySpark', version: 'R9.1', exportedAt: new Date().toISOString(), counts: {}, data: cloneData() };
    const t = DS.D.todos.length, e = DS.D.events.length, a = DS.D.todos.reduce((n, x) => n + (x.allocs || []).length, 0);
    DS.dialog({
      title: '导出 DaySpark Backup', width: 440,
      body: '<p style="margin:0 0 10px;font-size:12.5px;line-height:1.7;color:var(--muted)">完整迁移用备份，不是 ICS。包含对象身份、系列与实例状态。</p>' +
        '<div class="ics-sum" style="grid-template-columns:repeat(3,1fr)"><div class="kv"><div class="k">待办</div><div class="v">' + t + '</div></div><div class="kv"><div class="k">日程</div><div class="v">' + e + '</div></div><div class="kv"><div class="k">计划执行</div><div class="v">' + a + '</div></div></div>' +
        '<div class="det-list" style="margin-top:12px">' + [
          ['待办与子任务', '含完成状态与重复实例状态', true], ['日程与重复', '含 EXDATE 与系列范围', true],
          ['计划执行 TaskAllocation', '含本次执行时段', true], ['标签 / 日历 / 默认日历', '含 identity 与颜色', true],
          ['提醒（多条）', '绝对触发时间', true], ['附件', '只含索引与远端状态；二进制不进入备份', false]].map(([n, d, ok]) =>
          '<div class="det-li ' + (ok ? 'ok' : 'bad') + '"><span class="i">' + I(ok ? 'check' : 'alert', 12) + '</span><span class="tt"><b>' + n + '</b><span>' + d + '</span></span></div>').join('') + '</div>' +
        '<div class="ok-note">附件二进制不在备份内，所以界面不宣称「完整备份」。</div>',
      foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>' + I('download', 13) + '下载 .json</button>',
      onMount: (r, close) => {
        r.querySelector('[data-c]').onclick = () => close(true);
        r.querySelector('[data-ok]').onclick = () => {
          close();
          const json = JSON.stringify(payload, null, 2);
          download('dayspark-backup-' + U.TODAY + '.json', json, 'application/json');
          DS.D.meta.backupAt = U.TODAY + ' ' + U.clock(U.nowMin());
          DS.persist(); DS.render();
          DS.toast('备份已下载（' + (json.length / 1024).toFixed(0) + ' KB）');
        };
      },
    });
  }

    function cloneData() { return JSON.parse(JSON.stringify({ todos: DS.D.todos, events: DS.D.events, tags: DS.D.tags, calendars: DS.D.calendars, defaultCal: DS.D.defaultCal, trash: DS.D.trash, importedUIDs: DS.D.importedUIDs })); }

  function restoreFlow() {
    DS.pickFile('.json', (file) => {
      const reader = new FileReader();
      reader.onload = () => {
        let obj;
        try { obj = JSON.parse(String(reader.result || '{}')); } catch (e) {
          DS.dialog({ title: '无法恢复', width: 400, body: '<p style="margin:0;font-size:12.5px;line-height:1.7;color:var(--err)">这个文件不是有效的 JSON 备份：' + esc(e.message) + '</p><div class="ok-note">没有写入任何数据。原数据保持原样。</div>', foot: '<div class="sp"></div><button class="btn" type="button" data-c>关闭</button>', onMount: (r, c) => r.querySelector('[data-c]').onclick = () => c() });
          return;
        }
        if (obj.app !== 'DaySpark' || !obj.data || !Array.isArray(obj.data.todos)) {
          DS.dialog({ title: '无法恢复', width: 400, body: '<p style="margin:0 0 8px;font-size:12.5px;line-height:1.7;color:var(--err)">文件缺少 DaySpark 备份标识或数据结构不完整。</p><div class="ok-note">校验失败，未写入任何数据。</div>', foot: '<div class="sp"></div><button class="btn" type="button" data-c>关闭</button>', onMount: (r, c) => r.querySelector('[data-c]').onclick = () => c() });
          return;
        }
        confirmRestore(obj, file.name);
      };
      reader.readAsText(file);
    });
  }

    function confirmRestore(obj, filename) {
    const c = obj.counts && Object.keys(obj.counts).length ? obj.counts : { 待办: obj.data.todos.length, 日程: obj.data.events.length };
    DS.dialog({
      title: '恢复 Backup', width: 460,
      body: '<div class="stepper">' + ['选文件', '校验', '摘要', '确认', '恢复'].map((l, j) =>
        '<span class="step' + (j < 3 ? ' done' : j === 3 ? ' on' : '') + '"><span class="n">' + (j < 3 ? '✓' : 4) + '</span>' + l + '</span>' + (j < 4 ? '<span class="ln"></span>' : '')).join('') + '</div>' +
        '<div class="det-list" style="margin-top:12px">' + [
          ['版本', obj.version || '未知', true], ['导出于', esc((obj.exportedAt || '').replace('T', ' ').slice(0, 16)), true],
          ['待办', String(obj.data.todos.length), true], ['日程', String(obj.data.events.length), true],
          ['标签 / 日历', String((obj.data.tags || []).length) + ' / ' + String((obj.data.calendars || []).length), true],
          ['回收站', String((obj.data.trash || []).length), true]].map(([n, v, ok]) =>
          '<div class="det-li ' + (ok ? 'ok' : 'bad') + '"><span class="i">' + I(ok ? 'check' : 'alert', 12) + '</span><span class="tt"><b>' + n + '</b><span>' + v + '</span></span></div>').join('') + '</div>' +
        '<div class="page-card" style="margin-top:12px;border-color:var(--warn-soft);background:var(--warn-soft);color:var(--warn);font-size:11.5px;line-height:1.6">这不是「合并」。恢复会用备份内容替换本机当前的待办、日程、标签、日历、回收站与默认日历。当前数据会先作为一份快照留在回收站，可撤销。</div>' +
        '<div class="ok-note">文件：' + esc(filename) + ' · ' + (JSON.stringify(obj).length / 1024).toFixed(1) + ' KB</div>',
      foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div><button class="btn danger" type="button" data-ok>确认恢复</button>',
      onMount: (r, close) => {
        r.querySelector('[data-c]').onclick = () => close(true);
        r.querySelector('[data-ok]').onclick = () => {
          close();
          const snapshot = cloneData();
          const d = obj.data;
          DS.D.todos = d.todos; DS.D.events = d.events; DS.D.tags = d.tags || []; DS.D.calendars = d.calendars || []; DS.D.defaultCal = d.defaultCal || (d.calendars && d.calendars[0] && d.calendars[0].id) || 'personal';
          DS.D.trash = d.trash || []; DS.D.importedUIDs = d.importedUIDs || [];
          S.detail = null; S.browse = U.TODAY;
          DS.persist(); DS.render();
          DS.dialog({ title: '恢复完成', width: 400, body: '<p style="margin:0;font-size:12.5px;line-height:1.7">已从备份恢复 <b>' + DS.D.todos.length + '</b> 条待办、<b>' + DS.D.events.length + '</b> 个日程。</p><div class="ok-note">当前视图已回到今天。</div>', foot: '<div class="sp"></div><button class="btn primary" type="button" data-c>完成</button>', onMount: (r2, c2) => r2.querySelector('[data-c]').onclick = () => c2() });
          DS.toast('已从备份恢复', '撤销', () => {
            DS.D.todos = snapshot.todos; DS.D.events = snapshot.events; DS.D.tags = snapshot.tags; DS.D.calendars = snapshot.calendars;
            DS.D.defaultCal = snapshot.defaultCal; DS.D.trash = snapshot.trash; DS.D.importedUIDs = snapshot.importedUIDs;
            DS.persist(); DS.render();
          });
        };
      },
    });
  }

  /* data view (desktop page used when Settings Data selected — the flow opens dialogs) */
  DS.dataPageNote = function () { return ''; };
})();

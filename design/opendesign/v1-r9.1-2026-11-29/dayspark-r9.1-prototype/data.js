/* DaySpark R9.1 · data — ICS import/export and JSON backup/restore.
   Real file IO; honest about what this prototype cannot do. */
(function () {
  'use strict';
  const DS = window.DS;
  const S = DS.state;
  const U = DS.U;
  const I = DS.icon, esc = DS.esc;

  /* ---------------- ICS helpers ---------------- */
  function escICS(s) { return String(s == null ? '' : s).replace(/\\/g, '\\\\').replace(/;/g, '\\;').replace(/,/g, '\\,').replace(/\r?\n/g, '\\n'); }
  function unescICS(s) { return String(s == null ? '' : s).replace(/\\n/g, '\n').replace(/\\,/g, ',').replace(/\\;/g, ';').replace(/\\\\/g, '\\'); }
  function icsStamp(stamp) { return String(stamp).replace(/[-:]/g, ''); }
  function icsDateOnly(date) { return String(date).replace(/-/g, ''); }
  function icsUtcNow() {
    const d = new Date();
    return d.getUTCFullYear() + U.pad(d.getUTCMonth() + 1) + U.pad(d.getUTCDate()) + 'T' + U.pad(d.getUTCHours()) + U.pad(d.getUTCMinutes()) + U.pad(d.getUTCSeconds()) + 'Z';
  }
  function stableUid(kind, obj) { return obj.icsUid || (kind + '-' + obj.id + '@dayspark'); }
  /* U100: an absolute reminder is a real moment. Export true UTC, not a local wall
     clock with a Z appended; import a Z value back to local wall time. */
  function localStampToUtcIcs(stamp) {
    const s = String(stamp || '');
    const d = new Date(s.length === 16 ? s + ':00' : s);
    if (isNaN(d.getTime())) return icsStamp(s) + '00Z';
    return d.getUTCFullYear() + U.pad(d.getUTCMonth() + 1) + U.pad(d.getUTCDate()) + 'T' +
      U.pad(d.getUTCHours()) + U.pad(d.getUTCMinutes()) + U.pad(d.getUTCSeconds()) + 'Z';
  }
  function utcIcsToLocal(stamp) {
    const m = String(stamp || '').match(/^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})?Z?$/);
    if (!m) return stamp;
    /* the digits are UTC — build the instant in UTC, then read local components */
    const d = new Date(Date.UTC(+m[1], +m[2] - 1, +m[3], +m[4], +m[5], +(m[6] || 0)));
    if (isNaN(d.getTime())) return stamp;
    return d.getFullYear() + '-' + U.pad(d.getMonth() + 1) + '-' + U.pad(d.getDate()) + 'T' + U.pad(d.getHours()) + ':' + U.pad(d.getMinutes());
  }

  /* UTC→local minutes for a given date (no tz database: a fixed standard offset,
     applied to the event's own date rather than to "now") */
  function localShift(dateStr) {
    const d = dateStr ? new Date(dateStr + 'T12:00:00') : new Date();
    if (isNaN(d.getTime())) return -new Date().getTimezoneOffset();
    return -d.getTimezoneOffset();
  }

  /* U191: a UTC monthly/yearly rule whose anchor moves to another local DATE cannot
     be reproduced by this rule model (month lengths/leap years no longer line up).
     Preview marks it unsupported instead of creating a subtly wrong series. */
  function ruleCrossDayUnsupported(o) {
    if (!o || !o.repeat || (o.repeat.freq !== 'monthly' && o.repeat.freq !== 'yearly')) return false;
    let src = null;
    if (o.start && (o.start.utc || (o.end && o.end.utc))) src = o.start;
    else if (!o.start && o.due && o.due.utc) src = o.due;
    if (!src) return false;
    const local = utcIcsToLocal(icsStamp(src.date + 'T' + (src.time || '00:00')) + 'Z');
    return !!local && local.slice(0, 10) !== src.date;
  }
  /* one classification for preview AND the programmatic import entry */
  function reasonsOf(o) {
    const out = [];
    if (o.dup) out.push('UID 已存在');
    if (o.repeat && o.repeat.unsupported && o.repeat.unsupported.length) out.push('不支持的重复规则：' + o.repeat.unsupported.join('、'));
    if (o.repeat && !o.repeat.freq && o.repeat.unsupported && o.repeat.unsupported.length === 0) out.push('无法识别的重复规则');
    if (ruleCrossDayUnsupported(o)) out.push('UTC 跨日的每月/每年重复无法无损转换');
    if (o.tz === 'TZID') out.push('不支持的时区（TZID）');
    if (o.reminderUnsupported) out.push('不支持的提醒触发方式');
    return out;
  }

  /* ---------------- build ICS ---------------- */
  DS.buildICS = function (scope) {
    scope = scope || {};
    const lines = ['BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//DaySpark//R9.1//CN', 'CALSCALE:GREGORIAN', 'METHOD:PUBLISH'];
    const events = scope.events || DS.D.events;
    const todos = scope.todos || DS.D.todos.filter((t) => !t.parentId);
    events.forEach((e) => {
      lines.push('BEGIN:VEVENT', 'UID:' + stableUid('event', e), 'DTSTAMP:' + icsUtcNow());
      if (e.allDay) {
        lines.push('DTSTART;VALUE=DATE:' + icsDateOnly(e.start.slice(0, 10)));
        lines.push('DTEND;VALUE=DATE:' + icsDateOnly(U.addD(e.end.slice(0, 10), 1)));
      } else {
        lines.push('DTSTART:' + icsStamp(e.start) + '00');
        lines.push('DTEND:' + icsStamp(e.end) + '00');
      }
      lines.push('SUMMARY:' + escICS(e.title));
      if (e.loc) lines.push('LOCATION:' + escICS(e.loc));
      if (e.notes) lines.push('DESCRIPTION:' + escICS(e.notes));
      if (e.repeat) lines.push('RRULE:' + rruleOf(e.repeat));
      if ((e.exdates || []).length) {
        const t = e.start.slice(11, 16);
        lines.push((e.allDay ? 'EXDATE;VALUE=DATE:' : 'EXDATE:') + e.exdates.map((d) => e.allDay ? icsDateOnly(d) : icsStamp(d + 'T' + t) + '00').join(','));
      }
      (e.reminders || []).forEach((r) => {
        /* negative = before the start; durMin(anchor, at) keeps the real sign */
        const minsBefore = U.durMin(e.start, r.at);
        /* B18: a reminder after the start is a positive TRIGGER, not a silent drop */
        lines.push('BEGIN:VALARM', 'ACTION:DISPLAY', 'TRIGGER:' + triggerOf(minsBefore), 'DESCRIPTION:' + escICS(e.title), 'END:VALARM');
      });
      lines.push('END:VEVENT');
    });
    todos.forEach((t) => {
      lines.push('BEGIN:VTODO', 'UID:' + stableUid('todo', t), 'DTSTAMP:' + icsUtcNow());
      if (t.due && t.due.date) {
        if (t.due.hasTime) lines.push('DUE:' + icsStamp(t.due.date + 'T' + t.due.time) + '00');
        else lines.push('DUE;VALUE=DATE:' + icsDateOnly(t.due.date));
      }
      if (t.repeat) {
        /* S39: a repeating todo's real anchor is its series start, not the (possibly
           later) due. Export it so a round trip cannot re-anchor the rule. */
        const anchor = t.occStart || (t.due && t.due.date) || U.TODAY;
        lines.push('DTSTART;VALUE=DATE:' + icsDateOnly(anchor));
        lines.push('RRULE:' + rruleOf(t.repeat));
      }
      lines.push('SUMMARY:' + escICS(t.title));
      if (t.notes) lines.push('DESCRIPTION:' + escICS(t.notes));
      /* B10: NEEDS-ACTION is the legal "not done" status; OPEN is not */
      lines.push('STATUS:' + (t.done ? 'COMPLETED' : 'NEEDS-ACTION'));
      if (t.done && t.doneAt) lines.push('COMPLETED:' + icsStamp(t.doneAt + 'T12:00') + '00');
      (t.reminders || []).forEach((r) => {
        /* S43: a reminder is an absolute moment and must keep it. For a series the
           anchor stays the real series start; the reminder's own offset from that
           anchor is exported unchanged, so a round trip cannot silently resnap it to
           "the next due". The anchor is only created when a real moment exists. */
        const anchor = t.repeat && t.occStart ? U.stamp(t.occStart, '00:00')
          : (t.due && t.due.date ? U.stamp(t.due.date, t.due.hasTime ? t.due.time : '00:00') : null);
        /* S38: a todo without any due/anchor can still carry an ABSOLUTE reminder —
           export it as an absolute DATE-TIME trigger rather than dropping it */
        if (!anchor) {
          lines.push('BEGIN:VALARM', 'ACTION:DISPLAY', 'TRIGGER;VALUE=DATE-TIME:' + localStampToUtcIcs(r.at), 'DESCRIPTION:' + escICS(t.title), 'END:VALARM');
          return;
        }
        const minsBefore = U.durMin(anchor, r.at);
        /* B18: absolute reminders (even days out, or after the anchor) are expressed;
           nothing is dropped without saying so */
        lines.push('BEGIN:VALARM', 'ACTION:DISPLAY', 'TRIGGER:' + triggerOf(minsBefore), 'DESCRIPTION:' + escICS(t.title), 'END:VALARM');
      });
      lines.push('END:VTODO');
    });
    lines.push('END:VCALENDAR');
    return lines.join('\r\n') + '\r\n';
  };

  function triggerOf(minsBefore) {
    /* negative = before the anchor, 0 = at the anchor, positive = after it */
    if (minsBefore === 0) return 'PT0S';
    const m = Math.abs(minsBefore);
    return (minsBefore < 0 ? '-' : '') + 'PT' + (m >= 60 ? Math.floor(m / 60) + 'H' : '') + (m % 60 ? (m % 60) + 'M' : '');
  }
  function rruleOf(rep) {
    const parts = ['FREQ=' + ({ daily: 'DAILY', weekly: 'WEEKLY', monthly: 'MONTHLY', yearly: 'YEARLY' }[rep.freq] || 'DAILY')];
    if (rep.interval && rep.interval > 1) parts.push('INTERVAL=' + rep.interval);
    if (rep.freq === 'weekly' && (rep.byWeekday || []).length) parts.push('BYDAY=' + rep.byWeekday.map((n) => ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'][n - 1]).join(','));
    if (rep.until) parts.push('UNTIL=' + icsDateOnly(rep.until));
    if (rep.count) parts.push('COUNT=' + rep.count); /* R12: supported count survives a round trip */
    return parts.join(';');
  }

  /* ---------------- parse ICS ---------------- */
  function unfold(text) { return String(text).replace(/\r\n[ \t]/g, '').replace(/\n[ \t]/g, '').split(/\r\n|\n|\r/); }
  function parseDateVal(v) {
    const m = String(v).match(/(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})?(Z)?)?/);
    if (!m) return null;
    return { date: m[1] + '-' + m[2] + '-' + m[3], time: m[4] ? m[4] + ':' + m[5] : null, hasTime: !!m[4], utc: !!m[7] };
  }
  function parseRRule(v, startDate) {
    const out = { freq: null, interval: 1, byWeekday: [], until: null, unsupported: [] };
    /* U160: repeat counts/intervals are positive integers. A decimal or an
       out-of-range value is a visible unsupported rule, never silently 1 or a
       truncated number. */
    const intVal = (raw, min, max) => {
      const s = String(raw == null ? '' : raw).trim();
      if (!/^\d+$/.test(s)) return null;
      const n = +s;
      return n >= min && n <= max ? n : null;
    };
    v.split(';').forEach((seg) => {
      const [k, val] = seg.split('=');
      const K = (k || '').toUpperCase();
      if (K === 'FREQ') {
        const map = { DAILY: 'daily', WEEKLY: 'weekly', MONTHLY: 'monthly', YEARLY: 'yearly' };
        if (map[(val || '').toUpperCase()]) out.freq = map[val.toUpperCase()]; else out.unsupported.push('FREQ=' + val);
      } else if (K === 'INTERVAL') {
        const n = intVal(val, 1, 30);
        if (n == null) out.unsupported.push('INTERVAL=' + val); else out.interval = n;
      }
      else if (K === 'BYDAY') {
        const map = { MO: 1, TU: 2, WE: 3, TH: 4, FR: 5, SA: 6, SU: 7 };
        out.byWeekday = [];
        /* U98: "1MO" / "-1FR" mean the nth weekday of the month. This prototype's
           rule model cannot express that, so the object is rejected visibly instead
           of silently turning it into a plain "every MO". */
        val.split(',').forEach((tok) => {
          const s = String(tok || '').trim().toUpperCase();
          if (/^[+-]?\d+(MO|TU|WE|TH|FR|SA|SU)$/.test(s)) { out.unsupported.push('BYDAY=' + tok); return; }
          const n = map[s];
          if (n) out.byWeekday.push(n); else out.unsupported.push('BYDAY=' + tok);
        });
      } else if (K === 'UNTIL') { const p = parseDateVal(val); if (p) out.until = p.date; }
      else if (K === 'COUNT') {
        const n = intVal(val, 1, 999);
        if (n == null) out.unsupported.push('COUNT=' + val); else out.count = n;
      }
      else if (K === 'BYDAY' || K === 'INTERVAL' || K === 'FREQ' || K === 'UNTIL' || K === 'COUNT') { /* handled above */ }
      else out.unsupported.push(K + '=' + val); /* R36: any unknown rule part is a visible failure */
    });
    /* U157: this engine's monthly/yearly rules use the anchor's day-of-month and do
       not evaluate BYDAY. A MONTHLY;BYDAY=MO would silently mean "the same date",
       so the combination is rejected instead of misrepresented. */
    if (out.freq && out.freq !== 'weekly' && out.byWeekday.length) out.unsupported.push('BYDAY 仅支持每周重复');
    if (out.freq === 'weekly' && !out.byWeekday.length && startDate) out.byWeekday = [U.weekDayIdx(startDate)];
    /* R37: an unrecognised FREQ keeps its unsupported marker instead of collapsing to "no repeat" */
    return out;
  }

  function parseICS(text) {
    const lines = unfold(text);
    const events = [], todos = [], problems = [];
    let cur = null, kind = null, inAlarm = false;
    lines.forEach((raw, i) => {
      const line = raw.trim();
      if (!line) return;
      if (line === 'BEGIN:VEVENT') { cur = { reminders: [], exdates: [] }; kind = 'event'; inAlarm = false; return; }
      if (line === 'BEGIN:VTODO') { cur = { reminders: [], exdates: [] }; kind = 'todo'; return; }
      if (line === 'BEGIN:VALARM') { inAlarm = true; return; }
      if (line === 'END:VALARM') { inAlarm = false; return; }
      if (line === 'END:VEVENT' || line === 'END:VTODO') {
        if (cur) {
          const label = cur.summary || '未命名';
          if (!cur.uid) problems.push({ line: i + 1, name: label, msg: '缺少 UID，已跳过' });
          else if (kind === 'event' && !cur.start) problems.push({ line: i + 1, name: label, msg: '日程缺少开始时间' });
          else { if (kind === 'event') events.push(cur); else todos.push(cur); }
        }
        cur = null; kind = null; return;
      }
      if (!cur) return;
      const idx = line.indexOf(':');
      if (idx < 0) return;
      const left = line.slice(0, idx), val = line.slice(idx + 1);
      const key = left.split(';')[0].toUpperCase();
      const params = left.split(';').slice(1).join(';').toUpperCase();
      if (inAlarm) {
        if (key === 'TRIGGER') {
          /* S42: a TRIGGER;RELATED=END is measured from the end of the object, which
             this prototype's reminder model does not represent. It is a visible
             per-object failure, never silently converted to a start-relative time. */
          if (params.indexOf('RELATED=END') >= 0) { cur.reminderEnd = true; cur.reminderUnsupported = true; return; }
          const m = val.match(/([-+]?)P(?:([\d.]+)D)?(?:T(?:([\d.]+)H)?(?:([\d.]+)M)?)?/);
          /* S38/S43: an absolute DATE-TIME trigger carries a real moment; keep it
             as an absolute reminder instead of a made-up relative offset */
          const abs = val.match(/^\s*(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})/);
          if (abs) {
            const raw = abs[1] + '-' + abs[2] + '-' + abs[3] + 'T' + abs[4] + ':' + abs[5];
            /* U100: a Z value is UTC; keep the real moment in local wall time */
            const at = /Z\s*$/.test(val) ? utcIcsToLocal(icsStamp(raw) + 'Z') : raw;
            cur.reminders.push({ at });
            cur.tz = (params.indexOf('Z') >= 0 || val.slice(-1) === 'Z') ? 'UTC' : cur.tz;
          }
          else if (val.indexOf('PT0S') >= 0) cur.reminders.push({ minsBefore: 0 });
          else if (m && (m[2] || m[3] || m[4])) {
            /* R38: keep the sign; a positive trigger is after the anchor, not "before" */
            let mins = (+(m[2] || 0)) * 1440 + (+(m[3] || 0)) * 60 + (+(m[4] || 0));
            if (m[1] === '-') mins = -mins;
            cur.reminders.push({ minsBefore: mins });
          } else cur.reminderUnsupported = true; /* absolute DATE-TIME triggers are not supported */
        }
        return;
      }
      if (key === 'UID') cur.uid = val;
      else if (key === 'SUMMARY') cur.summary = unescICS(val);
      else if (key === 'DESCRIPTION') cur.desc = unescICS(val);
      else if (key === 'LOCATION') cur.loc = unescICS(val);
      else if (key === 'DTSTART') { const p = parseDateVal(val); if (p) cur.start = p; if (p && p.utc) cur.tz = 'UTC'; if (params.indexOf('TZID=') >= 0) cur.tz = 'TZID'; }
      else if (key === 'DTEND') { const p = parseDateVal(val); if (p) cur.end = p; if (params.indexOf('TZID=') >= 0) cur.tz = 'TZID'; }
      else if (key === 'DUE') { const p = parseDateVal(val); if (p) cur.due = p; if (params.indexOf('TZID=') >= 0) cur.tz = 'TZID'; }
      /* DTSTART is the todo's start, never a deadline (R40) */
      else if (key === 'RRULE') cur.repeat = parseRRule(val, cur.start ? cur.start.date : (cur.due ? cur.due.date : null));
      else if (key === 'EXDATE') {
        /* U99: keep the moment (and its UTC flag) so import can shift it exactly like
           DTSTART instead of storing an unshifted wall date. */
        cur.exdates = (cur.exdates || []).concat(val.split(',').map((x) => parseDateVal(x)).filter(Boolean)
          .map((p) => ({ date: p.date, time: p.time, utc: p.utc })));
      }
      else if (key === 'STATUS') cur.status = val;
      /* U159: parse the real completion day instead of assuming "today". */
      else if (key === 'COMPLETED') { const p = parseDateVal(val); if (p) cur.completed = p; }
    });
    if (!events.length && !todos.length && lines.some((l) => l.indexOf('BEGIN:VCALENDAR') >= 0)) {
      problems.push({ line: 1, name: '文件', msg: '没有可导入的 VEVENT / VTODO' });
    }
    return { events, todos, problems };
  }
  DS.parseICS = parseICS;

  /* ---------------- import flow ---------------- */
  DS.dataFlow = function (task) {
    if (task === 'import') importFlow();
    else if (task === 'export') exportICS();
    else if (task === 'backup') exportBackup();
    else if (task === 'restore') restoreFlow();
  };

  function importFlow() {
    DS.pickFile('.ics', (file) => {
      const reader = new FileReader();
      reader.onerror = () => DS.toast('读取文件失败；请确认文件仍在本机');
      reader.onload = () => previewImport(file.name, String(reader.result || ''));
      reader.readAsText(file);
    });
  }

  function previewImport(name, text) {
    let parsed;
    try { parsed = parseICS(text); } catch (e) { parsed = { events: [], todos: [], problems: [{ line: 1, name: '文件', msg: '无法解析：' + e.message }] }; }
    let target = DS.D.defaultCal;
    /* every live object already owns a stable UID (`event-<id>@dayspark`), whether or
       not it came from an import; otherwise a re-import of our own export duplicates (I01) */
    const seen = new Set(DS.D.importedUIDs || []);
    DS.D.events.forEach((e) => seen.add(e.icsUid || ('event-' + e.id + '@dayspark')));
    DS.D.todos.forEach((t) => seen.add(t.icsUid || ('todo-' + t.id + '@dayspark')));
    parsed.events.forEach((e) => { if (e.uid) { if (seen.has(e.uid)) e.dup = true; else seen.add(e.uid); } });
    parsed.todos.forEach((t) => { if (t.uid) { if (seen.has(t.uid)) t.dup = true; else seen.add(t.uid); } });
    /* one classification per object, several reasons allowed (R42): duplicate,
       unsupported rule, unsupported zone, unsupported reminder, parse problem */
    parsed.events.concat(parsed.todos).forEach((o) => { o.reasons = reasonsOf(o); });
    const dup = parsed.events.filter((e) => e.dup).length + parsed.todos.filter((t) => t.dup).length;
    const failed = parsed.events.concat(parsed.todos).filter((o) => !o.dup && o.reasons.length);
    const unsupported = failed.length;
    const cleanE = parsed.events.filter((e) => !e.dup && !e.reasons.length);
    const cleanT = parsed.todos.filter((t) => !t.dup && !t.reasons.length);
    const total = parsed.events.length + parsed.todos.length;
    const fail = failed.length + parsed.problems.length;

    const paint = () => DS.dialog({
      title: '导入 ICS', width: 464,
      body: '<div class="fileline">' + I('file', 14) + '<b>' + esc(name) + '</b><span>' + total + ' 个对象</span></div>' +
        '<div class="section-h"><b>导入到日历</b></div>' +
        '<div class="cal-list compact">' + DS.D.calendars.map((c) => '<button type="button" data-t="' + c.id + '" class="cal-item' + (c.id === target ? ' on' : '') + '"><span class="sw2"><i style="background:' + (DS.isDark() ? c.dcolor : c.color) + '"></i></span><span class="n">' + esc(c.name) + '</span>' +
          (c.id === DS.D.defaultCal ? '<span class="def">默认</span>' : '') + (c.id === target ? '<span class="tick">' + I('check', 12) + '</span>' : '') + '</button>').join('') + '</div>' +
        '<div class="section-h" style="margin-top:12px"><b>预览</b></div>' +
        '<div class="imp-stats"><div class="stat"><b>' + parsed.events.length + '</b><span>日程</span></div><div class="stat"><b>' + parsed.todos.length + '</b><span>待办</span></div>' +
        '<div class="stat warn"><b>' + dup + '</b><span>重复</span></div><div class="stat bad"><b>' + fail + '</b><span>失败/跳过</span></div></div>' +
        (dup ? '<div class="ok-note">' + dup + ' 个对象的 UID 已存在，会被跳过，不会生成副本。</div>' : '') +
        (unsupported ? '<div class="ok-note warn">' + unsupported + ' 个对象含原型不支持的重复规则或时区，列为失败，不会静默改义。</div>' : '') +
        (parsed.problems.length || failed.length ? '<div class="preview-issues"><div class="h"><b>问题明细</b><span>' + (parsed.problems.length + failed.length) + '</span></div>' +
          parsed.problems.map((p) => '<div class="issue"><b>' + esc(p.name || '对象') + '</b><span>' + esc(p.msg) + (p.line ? ' · 第 ' + p.line + ' 行' : '') + '</span></div>').join('') +
          failed.map((o) => '<div class="issue"><b>' + esc(o.summary || '未命名') + '</b><span>' + esc(o.reasons.join('；')) + '</span></div>').join('') + '</div>' : ''),
      foot: '<button class="btn ghost" type="button" data-c>取消</button><div class="sp"></div>' +
        '<button class="btn primary" type="button" data-ok' + (cleanE.length + cleanT.length ? '' : ' disabled') + '>导入 ' + (cleanE.length + cleanT.length) + ' 个</button>',
      onMount: (root, close) => {
        root.querySelectorAll('[data-t]').forEach((b) => b.onclick = () => { target = b.dataset.t; paint(); });
        root.querySelector('[data-c]').onclick = () => close(true);
        root.querySelector('[data-ok]').onclick = () => { close(); runImport(name, cleanE, cleanT, target, dup, parsed.problems, total, unsupported, failed); };
      },
    });
    paint();
  }

  function runImport(name, evs, tds, target, dup, problems, total, unsupported, failed) {
    const added = [];
    evs.forEach((p) => {
      /* UTC values must be shown in local time, not stored as if they were local (I02) */
      const shift = p.start.utc || (p.end && p.end.utc) ? localShift(p.start.date) : 0;
      let startIso = p.start.date + (p.start.time ? 'T' + p.start.time : 'T00:00');
      const allDay = !p.start.hasTime;
      let endIso;
      if (allDay) endIso = (p.end ? U.addD(p.end.date, -1) : p.start.date) + 'T23:59';
      else if (p.end) endIso = p.end.date + 'T' + (p.end.time || p.start.time || '10:00');
      /* U102: a missing DTEND means one real hour later. 23:30 + 60 must become the
         next day's 00:30, never a same-day "24:00". */
      else endIso = U.stampAddMin(startIso, 60);
      if (shift) {
        const s2 = U.stampAddMin(startIso, shift);
        const e2 = U.stampAddMin(endIso, shift);
        startIso = s2; endIso = e2;
      }
      if (endIso < startIso) endIso = allDay ? startIso : U.stampAddMin(startIso, 60);
      /* U158: after a UTC→local shift the start date may move by a day. A weekly
         rule's BYDAY must move with it, or Monday-23:30Z becomes a Tuesday-local
         instance still labelled Monday. The end boundary shifts by the same days. */
      const shiftDays = shift ? U.diffD(startIso.slice(0, 10), p.start.date) : 0;
      let evRep = null;
      if (p.repeat && p.repeat.freq) {
        evRep = { freq: p.repeat.freq, interval: p.repeat.interval || 1, byWeekday: (p.repeat.byWeekday || []).slice(), until: p.repeat.until || null, count: p.repeat.count || null };
        if (shiftDays && evRep.freq === 'weekly') {
          const sh = ((shiftDays % 7) + 7) % 7;
          evRep.byWeekday = Array.from(new Set(evRep.byWeekday.map((n) => ((n - 1 + sh) % 7) + 1))).sort((a, b) => a - b);
        }
        if (shiftDays && evRep.until) evRep.until = U.addD(evRep.until, shiftDays);
      }
      /* U99: EXDATEs identify the same excluded instance. When the event is UTC and
         its local date moves, each EXDATE moves by the same offset. */
      const exdates = (p.exdates || []).map((x) => {
        if (typeof x === 'string') return x;
        if (shift && x.time) return U.stampAddMin(U.stamp(x.date, x.time), shift).slice(0, 10);
        return x.date;
      });
      const e = {
        id: DS.uid('e'), title: p.summary || '未命名日程', notes: p.desc || '', loc: p.loc || '', cal: target, tags: [],
        start: startIso, end: endIso, allDay,
        repeat: evRep,
        reminders: (p.reminders || []).map((r) => ({ id: DS.uid('r'), at: r.at || U.stampAddMin(startIso, (r.minsBefore || 0)) })),
        exdates, attach: [], icsUid: p.uid,
      };
      /* S40: after the UTC→local shift, the series anchor is the converted local
         start date, so occurrences and EXDATEs stay in local terms */
      if (e.repeat) e.occStart = startIso.slice(0, 10);
      DS.D.events.push(e);
      added.push({ kind: 'event', obj: e, uid: p.uid });
    });
    tds.forEach((p) => {
      /* R40: only DUE is a deadline; DTSTART alone leaves the todo without one */
      const src = p.due || null;
      const shiftT = src && (src.utc) ? localShift(src.date) : 0; /* R41 */
      let due = src ? { hasTime: !!src.hasTime, date: src.date, time: src.hasTime ? src.time : null } : { hasTime: false, date: null, time: null };
      /* U101: export anchors a non-series reminder at the DUE moment (midnight for a
         date-only due), so import must use the same anchor. */
      let base = src ? U.stamp(src.date, src.hasTime ? src.time : '00:00') : null;
      if (shiftT && base) {
        const b2 = U.stampAddMin(base, shiftT);
        due = { hasTime: !!(src && src.hasTime), date: b2.slice(0, 10), time: src && src.hasTime ? b2.slice(11, 16) : null };
        base = b2;
      }
      /* U104: DTSTART is converted to local terms too. The series anchor and the
         reminder anchor must use this converted date, not the raw UTC date. */
      const startLocal = p.start && p.start.date
        ? (p.start.utc ? U.stampAddMin(U.stamp(p.start.date, p.start.time || '00:00'), localShift(p.start.date)) : U.stamp(p.start.date, p.start.time || '00:00'))
        : null;
      if (!base && startLocal) base = startLocal;
      if (!base) base = U.TODAY + 'T09:00';
      const isRep = !!(p.repeat && p.repeat.freq);
      const anchorLocal = startLocal ? startLocal.slice(0, 10) : null;
      /* U158: a UTC DTSTART that lands on the next local date must move a weekly
         BYDAY (and the end boundary) with it, exactly like the event path. */
      const shiftDaysT = startLocal && p.start ? U.diffD(startLocal.slice(0, 10), p.start.date) : 0;
      let todoRep = null;
      if (isRep) {
        todoRep = { freq: p.repeat.freq, interval: p.repeat.interval || 1, byWeekday: (p.repeat.byWeekday || []).slice(), until: p.repeat.until || null, count: p.repeat.count || null };
        if (shiftDaysT && todoRep.freq === 'weekly') {
          const sh = ((shiftDaysT % 7) + 7) % 7;
          todoRep.byWeekday = Array.from(new Set(todoRep.byWeekday.map((n) => ((n - 1 + sh) % 7) + 1))).sort((a, b) => a - b);
        }
        if (shiftDaysT && todoRep.until) todoRep.until = U.addD(todoRep.until, shiftDaysT);
      }
      /* U159: keep the file's real completion day when it supplies COMPLETED; a
         completed object without that field uses its due date, else today. */
      let doneAt = null;
      if (p.status === 'COMPLETED') {
        if (p.completed && p.completed.date) {
          let cd = p.completed.date;
          if (p.completed.utc) {
            const iso = icsStamp(p.completed.date + (p.completed.time ? 'T' + p.completed.time : 'T00:00')) + 'Z';
            cd = utcIcsToLocal(iso).slice(0, 10);
          }
          doneAt = cd;
        } else doneAt = due.date || U.TODAY;
      }
      /* U101: a repeating todo's export trigger is relative to its series anchor at
         midnight — import against that same anchor, never against DUE. */
      const remBase = isRep && anchorLocal ? U.stamp(anchorLocal, '00:00') : base;
      const t = {
        id: DS.uid('t'), title: p.summary || '未命名待办', notes: p.desc || '', cal: target, priority: 0, tags: [],
        due, repeat: todoRep,
        allocs: [], reminders: (p.reminders || []).map((r) => ({ id: DS.uid('r'), at: r.at || U.stampAddMin(remBase, (r.minsBefore || 0)) })),
        subtasks: [], attach: [], done: p.status === 'COMPLETED', doneAt, icsUid: p.uid,
      };
      if (t.repeat) {
        /* S39: DTSTART is the rule anchor when the file supplies one; the due date is
           only a fallback. A DTSTART that is not an instance is reported, not guessed. */
        t.occStart = anchorLocal || due.date || U.TODAY;
        t.occDone = {};
        if (anchorLocal && !DS.repMatch(t.repeat, anchorLocal, anchorLocal)) { t.anchorNotInstance = anchorLocal; }
      }
      DS.D.todos.push(t);
      added.push({ kind: 'todo', obj: t, uid: p.uid });
    });
    /* record only the UIDs actually written; skipped duplicates/unsupported rows never enter */
    /* U103: the UID record is part of the same commit as the objects. Writing it after
       the successful persist meant an immediate refresh could re-import the file. */
    const prevUIDs = DS.D.importedUIDs || [];
    DS.D.importedUIDs = Array.from(new Set([].concat(prevUIDs, added.map((a) => a.uid).filter(Boolean))));
    /* S48: the import result must follow the real write. On refusal no object and no
       UID record stays behind, and the result says so instead of reporting success. */
    if (!DS.persist()) {
      added.slice().reverse().forEach((a) => {
        if (a.kind === 'event') DS.D.events = DS.D.events.filter((x) => x.id !== a.obj.id);
        else DS.D.todos = DS.D.todos.filter((x) => x.id !== a.obj.id);
      });
      DS.D.importedUIDs = prevUIDs;
      DS.render();
      DS.toast('本地存储写入失败：导入没有保存，' + added.length + ' 个对象已回滚。请检查浏览器存储权限后重试。', null, null, { ttl: 8000 });
      return;
    }
    DS.render();
    resultImport(name, added, dup, problems, total, unsupported, failed);
  }

  function resultImport(name, added, dup, problems, total, unsupported, failed) {
    failed = failed || [];
    const nE = added.filter((a) => a.kind === 'event').length;
    const nT = added.filter((a) => a.kind === 'todo').length;
    const fail = problems.length + (unsupported || 0);
    DS.dialog({
      title: '导入完成', width: 444,
      body: '<div class="fileline">' + I('file', 14) + '<b>' + esc(name) + '</b><span>' + total + ' 个对象</span></div>' +
        '<div class="imp-stats"><div class="stat ok"><b>' + (nE + nT) + '</b><span>已导入</span></div>' +
        '<div class="stat warn"><b>' + dup + '</b><span>跳过重复</span></div>' +
        '<div class="stat bad"><b>' + fail + '</b><span>失败</span></div></div>' +
        ((problems.length || unsupported) ? '<div class="preview-issues"><div class="h"><b>失败明细</b><span>' + fail + '</span></div>' +
          problems.map((p) => '<div class="issue"><b>' + esc(p.name || '对象') + '</b><span>' + esc(p.msg) + '</span></div>').join('') +
          failed.map((o) => '<div class="issue"><b>' + esc(o.summary || '未命名') + '</b><span>' + esc((o.reasons || []).join('；')) + '</span></div>').join('') + '</div>' :
          '<div class="ok-note ok">全部可处理对象都已导入，没有失败项。</div>') +
        '<div class="ok-note">重复判定按稳定 UID；同一文件再次导入不会生成第二份。</div>',
      foot: '<div class="sp"></div><button class="btn primary" type="button" data-ok>完成</button>',
      onMount: (root, close) => { root.querySelector('[data-ok]').onclick = () => close(); },
    });
  }

  /* ---------------- export ICS ---------------- */
  function exportICS() {
    DS.dialog({
      title: '导出 ICS', width: 404,
      body: '<p class="p-note">导出全部日程与待办为 .ics 文件，可在其他日历应用里打开。</p>' +
        '<div class="ok-note">附件与计划执行不包含在 ICS 里；重复规则只导出原型原生支持的类型。</div>',
      foot: '<button class="btn" type="button" data-c>取消</button><div class="sp"></div><button class="btn primary" type="button" data-ok>导出</button>',
      onMount: (root, close) => {
        root.querySelector('[data-c]').onclick = () => close(true);
        root.querySelector('[data-ok]').onclick = () => {
          download('dayspark-' + U.TODAY + '.ics', DS.buildICS(), 'text/calendar;charset=utf-8');
          close();
          DS.toast('已导出 ' + DS.D.events.length + ' 个日程、' + DS.D.todos.filter((t) => !t.parentId).length + ' 条待办');
        };
      },
    });
  }

  /* ---------------- backup ---------------- */
  function exportBackup() {
    const text = JSON.stringify({
      app: 'DaySpark', version: 'R9.1', exportedAt: U.TODAY + 'T' + U.clock(U.nowMin()),
      data: {
        todos: DS.D.todos, events: DS.D.events, calendars: DS.D.calendars, tags: DS.D.tags, trash: DS.D.trash,
        defaultCal: DS.D.defaultCal, importedUIDs: DS.D.importedUIDs,
      },
    }, null, 2);
    download('dayspark-backup-' + U.TODAY + '.json', text, 'application/json');
    DS.toast('已导出备份：' + DS.D.todos.filter((t) => !t.parentId).length + ' 条待办、' + DS.D.events.length + ' 个日程');
  }

  function download(name, text, mime) {
    const blob = new Blob([text], { type: mime || 'text/plain;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url; a.download = name; a.style.display = 'none';
    document.body.appendChild(a); a.click();
    setTimeout(() => { URL.revokeObjectURL(url); a.remove(); }, 900);
  }

  function restoreFlow() {
    DS.pickFile('.json', (file) => {
      const reader = new FileReader();
      reader.onerror = () => DS.toast('读取备份失败；请确认文件仍在本机');
      reader.onload = () => validateBackup(file.name, String(reader.result || ''));
      reader.readAsText(file);
    });
  }

  function validateBackup(name, text) {
    let parsed;
    try { parsed = JSON.parse(text); } catch (e) {
      DS.dialog({ title: '备份文件无效', width: 420, body: '<div class="field-err" role="alert">不是有效的 JSON：' + esc(e.message) + '。当前数据没有被修改。</div>', foot: '<button class="btn primary" type="button" data-ok>知道了</button>', onMount: (r, c) => { r.querySelector('[data-ok]').onclick = () => c(); } });
      return;
    }
    const d = parsed && parsed.data;
    const errs = [];
    if (!parsed || parsed.app !== 'DaySpark') errs.push('缺少 DaySpark 标识');
    if (!d) errs.push('缺少 data 结构');
    else {
      /* U93: field types are checked before ANY deep walk. A malformed `todos`
         object used to reach `.forEach` and throw, leaving the user with a crash
         instead of a clean rejection. */
      const arraysOk = Array.isArray(d.todos) && Array.isArray(d.events) && Array.isArray(d.calendars) && d.calendars.length && Array.isArray(d.tags);
      if (!Array.isArray(d.todos)) errs.push('todos 不是数组');
      if (!Array.isArray(d.events)) errs.push('events 不是数组');
      if (!Array.isArray(d.calendars) || !d.calendars.length) errs.push('缺少 calendars');
      if (!Array.isArray(d.tags)) errs.push('缺少 tags');
      if (d.trash != null && !Array.isArray(d.trash)) errs.push('trash 不是数组');
      if (!d.defaultCal) errs.push('缺少 defaultCal');
      /* U154: every element must be a real object before any deep walk. A null
         todo/event/tag used to reach a property read and throw. */
      const isObj = (x) => !!x && typeof x === 'object' && !Array.isArray(x);
      const listOfObjects = (k) => Array.isArray(d[k]) && d[k].every(isObj);
      const objListsOk = listOfObjects('todos') && listOfObjects('events') && listOfObjects('calendars') && listOfObjects('tags')
        && (d.trash == null || (Array.isArray(d.trash) && d.trash.every(isObj)));
      if (arraysOk && !objListsOk) {
        errs.push('备份包含无效条目：对象列表里必须都是对象（不能是 null 或文本）');
      } else if (arraysOk) {
        /* B10a: the default must point at a real calendar, ids must be unique, and
           parent / tag references must resolve — otherwise the file is rejected
           before anything is written */
        if (!d.calendars.some((c) => c.id === d.defaultCal)) errs.push('defaultCal 不是有效日历');
        const ids = [];
        d.todos.forEach((t) => ids.push({ id: t.id, kind: '待办' }));
        d.events.forEach((e) => ids.push({ id: e.id, kind: '日程' }));
        const seenId = {};
        ids.forEach((x) => { if (!x.id) errs.push(x.kind + '缺少 id'); else if (seenId[x.id]) errs.push('重复的对象 id：' + x.id); else seenId[x.id] = 1; });
        const calIds = new Set(d.calendars.map((c) => c.id));
        const byId = new Map(d.todos.map((t) => [t.id, t]));
        d.todos.forEach((t) => {
          if (t.cal && !calIds.has(t.cal)) errs.push('待办「' + (t.title || t.id) + '」引用了不存在的日历');
          if (t.parentId && !byId.has(t.parentId)) errs.push('子任务「' + (t.title || t.id) + '」的父对象不存在');
          /* U154: internal arrays and records are checked before normalization runs */
          ['tags', 'reminders', 'subtasks', 'allocs', 'attach'].forEach((f) => {
            if (t[f] != null && !Array.isArray(t[f])) errs.push('待办「' + (t.title || t.id) + '」的 ' + f + ' 不是数组');
          });
          if (t.due != null && !isObj(t.due)) errs.push('待办「' + (t.title || t.id) + '」的 due 不是对象');
          if (t.repeat != null && !isObj(t.repeat)) errs.push('待办「' + (t.title || t.id) + '」的 repeat 不是对象');
          (Array.isArray(t.reminders) ? t.reminders : []).forEach((r) => { if (!isObj(r)) errs.push('待办「' + (t.title || t.id) + '」的提醒条目无效'); });
          (Array.isArray(t.allocs) ? t.allocs : []).forEach((a) => { if (!isObj(a)) errs.push('待办「' + (t.title || t.id) + '」的计划条目无效'); });
          (Array.isArray(t.subtasks) ? t.subtasks : []).forEach((s) => { if (!isObj(s)) errs.push('待办「' + (t.title || t.id) + '」的子任务条目无效'); });
          /* U94: a self-parent or a cycle would make every recursive walk (subtree,
             group, render) loop forever. Reject before anything is written. */
          if (t.parentId) {
            const seen = new Set([t.id]);
            let pid = t.parentId, loop = false;
            while (pid) {
              if (seen.has(pid)) { loop = true; break; }
              seen.add(pid);
              const pt = byId.get(pid);
              if (!pt) break;
              pid = pt.parentId || null;
            }
            if (loop) errs.push('子任务「' + (t.title || t.id) + '」的父子关系存在循环');
          }
        });
        d.events.forEach((e) => {
          if (e.cal && !calIds.has(e.cal)) errs.push('日程「' + (e.title || e.id) + '」引用了不存在的日历');
          ['tags', 'reminders', 'attach', 'exdates'].forEach((f) => {
            if (e[f] != null && !Array.isArray(e[f])) errs.push('日程「' + (e.title || e.id) + '」的 ' + f + ' 不是数组');
          });
          if (typeof e.start !== 'string' || !DS.isRealDate(e.start.slice(0, 10))) errs.push('日程「' + (e.title || e.id) + '」的开始时间无效');
          if (e.end != null && typeof e.end !== 'string') errs.push('日程「' + (e.title || e.id) + '」的结束时间无效');
          if (e.repeat != null && !isObj(e.repeat)) errs.push('日程「' + (e.title || e.id) + '」的 repeat 不是对象');
          (Array.isArray(e.reminders) ? e.reminders : []).forEach((r) => { if (!isObj(r)) errs.push('日程「' + (e.title || e.id) + '」的提醒条目无效'); });
        });
        const tagIds = new Set(d.tags.map((g) => g.id));
        d.todos.concat(d.events).forEach((o) => {
          (Array.isArray(o.tags) ? o.tags : []).forEach((g) => { if (!tagIds.has(g)) errs.push('「' + (o.title || o.id) + '」引用了不存在的标签'); });
        });
        /* S08: a trashed object keeps its original calendar reference even after the
           calendar is gone — that is a legal state the product itself produces, and
           restore asks for a new calendar. It must not reject the backup. Live objects
           still have to resolve, and every trash reference to an existing calendar is
           also checked; only a missing calendar on a trash item is tolerated. */
        (Array.isArray(d.trash) ? d.trash : []).forEach((x) => {
          if (!isObj(x)) { errs.push('回收站条目无效'); return; }
          /* U188: stop walking the item as soon as its own shape is invalid — a
             non-array children or a null child used to reach `.some` / `.tags`. */
          if (x.children != null && !Array.isArray(x.children)) { errs.push('回收站条目的 children 不是数组'); return; }
          const kids = Array.isArray(x.children) ? x.children : [];
          if (kids.some((c) => !isObj(c))) { errs.push('回收站条目的子任务无效'); return; }
          const o = x.todo || x.event; if (!o) return;
          if (!isObj(o)) { errs.push('回收站对象无效'); return; }
          [o].concat(kids).forEach((g) => {
            if (Array.isArray(g.tags)) g.tags.forEach((gid) => { if (!tagIds.has(gid)) errs.push('回收站对象「' + (g.title || '未命名') + '」引用了不存在的标签'); });
          });
        });
        /* U155: validate the ids/parents of the NORMALIZED dataset as well. Legacy
           checklist subtasks become real child todos during migration; an id that
           collides with a live object must be rejected, never silently overwrite. */
        if (!errs.length) {
          try {
            const norm = DS.normalize(JSON.parse(JSON.stringify(d)));
            const ids2 = [];
            norm.todos.forEach((t) => ids2.push({ id: t.id, kind: '待办' }));
            norm.events.forEach((e) => ids2.push({ id: e.id, kind: '日程' }));
            const seen2 = {};
            ids2.forEach((x) => {
              if (!x.id) errs.push(x.kind + '归一化后缺少 id');
              else if (seen2[x.id]) errs.push('归一化后出现重复的对象 id：' + x.id + '（旧子任务迁移冲突）');
              else seen2[x.id] = 1;
            });
            const byId2 = new Map(norm.todos.map((t) => [t.id, t]));
            norm.todos.forEach((t) => { if (t.parentId && !byId2.has(t.parentId)) errs.push('归一化后子任务「' + (t.title || t.id) + '」的父对象不存在'); });
          } catch (e) {
            errs.push('备份无法归一化：' + e.message + '。当前数据没有被修改。');
          }
        }
      }
    }
    if (errs.length) {
      DS.dialog({
        title: '备份无法恢复', width: 440,
        body: '<div class="field-err" role="alert">这个文件不是完整的 R9.1 备份。当前数据没有被修改。</div>' +
          '<div class="preview-issues"><div class="h"><b>问题</b><span>' + errs.length + '</span></div>' + errs.map((e) => '<div class="issue"><span>' + esc(e) + '</span></div>').join('') + '</div>',
        foot: '<div class="sp"></div><button class="btn primary" type="button" data-ok>关闭</button>',
        onMount: (r, c) => { r.querySelector('[data-ok]').onclick = () => c(); },
      });
      return;
    }
    const sum = {
      todos: d.todos.filter((t) => !t.parentId).length,
      events: d.events.length, calendars: d.calendars.length, tags: d.tags.length, trash: (d.trash || []).length,
      allocs: d.todos.reduce((n, t) => n + (t.allocs || []).length, 0),
      reminders: d.todos.reduce((n, t) => n + (t.reminders || []).length, 0) + d.events.reduce((n, t) => n + (t.reminders || []).length, 0),
      exportedAt: parsed.exportedAt || '未知',
    };
    DS.dialog({
      title: '恢复备份', width: 460,
      body: '<div class="fileline">' + I('archive', 14) + '<b>' + esc(name) + '</b><span>' + esc(String(sum.exportedAt).replace('T', ' ')) + '</span></div>' +
        '<div class="section-h"><b>这份备份包含</b></div>' +
        '<div class="kvx"><div class="kv"><span class="k">待办</span><span class="v">' + sum.todos + '</span></div>' +
        '<div class="kv"><span class="k">日程</span><span class="v">' + sum.events + '</span></div>' +
        '<div class="kv"><span class="k">计划执行</span><span class="v">' + sum.allocs + ' 段</span></div>' +
        '<div class="kv"><span class="k">提醒</span><span class="v">' + sum.reminders + ' 条</span></div>' +
        '<div class="kv"><span class="k">日历 / 标签</span><span class="v">' + sum.calendars + ' / ' + sum.tags + '</span></div>' +
        '<div class="kv"><span class="k">回收站</span><span class="v">' + sum.trash + '</span></div></div>' +
        '<div class="warn-box">恢复会用这份备份替换当前全部数据。当前数据不会进入回收站；替换前请先导出自己的备份。</div>' +
        '<div class="ok-note">附件二进制不含在备份里；恢复后附件只保留文件名与大小。</div>',
      foot: '<button class="btn" type="button" data-c>取消</button><div class="sp"></div><button class="btn danger" type="button" data-ok>替换当前数据</button>',
      onMount: (root, close) => {
        root.querySelector('[data-c]').onclick = () => close(true);
        root.querySelector('[data-ok]').onclick = () => {
          close();
          DS.confirmAction('确认替换全部数据？', '当前 ' + DS.D.todos.filter((t) => !t.parentId).length + ' 条待办与 ' + DS.D.events.length + ' 个日程会被这份备份覆盖。', '替换', () => {
            const before = DS.snapshot();
            const res = DS.applyData(JSON.parse(JSON.stringify(d)));
            const ok = res && res.ok;
            if (!ok) {
              /* applyData only swaps memory AFTER a successful commit, so the live
                 dataset is already the pre-restore one; just repaint and say so. */
              DS.render();
              DS.toast('本地存储写入失败：备份没有写入，当前数据保持在恢复前的状态。请检查浏览器存储权限或空间后重试。', null, null, { ttl: 8000 });
              return;
            }
            /* S66/S67: this Undo belongs to the dataset it just replaced. It is only
               valid while no later write happened; once anything was added, refused —
               never silently overwritten. It also clears every older Undo/Detail that
               pointed at the previous dataset. */
            /* U156: the Undo is bound to the BUSINESS dataset, not to a revision
               that also advances on page switching. Navigation keeps it valid;
               adding/editing real objects does not. */
            const sigAtRestore = DS.dataSignature();
            DS.clearToasts(false); /* drop Undo callbacks bound to the old dataset (S66) */
            DS.render();
            DS.toast('已恢复备份', '撤销本次恢复', () => {
              if (DS.dataSignature() !== sigAtRestore) {
                DS.toast('恢复之后已经有了新的修改；撤销恢复会覆盖这些修改，因此不再可用', null, null, { ttl: 6500 });
                return;
              }
              /* U95: applyData reports {ok}, not a boolean. Reading the object as a
                 boolean reported success even when the undo write was refused. */
              const back = DS.applyData(before);
              const backOk = !!(back && back.ok);
              DS.render();
              if (!backOk) DS.toast('撤销写入失败：数据仍保持恢复后的版本，本地存储未更新', null, null, { ttl: 7000 });
              else DS.toast('已回到恢复前的数据');
            });
          });
        };
      },
    });
  }
  /* acceptance/test surface: the same validator the file chooser uses */
  DS.validateBackup = (name, text) => validateBackup(name, text);

  /* acceptance/test surface: run the real import pipeline without a file picker.
     Returns the objects actually written, never a fake list. `text` is exactly the
     file content the chooser would hand to previewImport. */
  DS.importICS = function (text) {
    const name = 'test.ics';
    let parsed;
    try { parsed = parseICS(text); } catch (e) { return { events: [], todos: [], eventsBefore: DS.D.events.length, todosBefore: DS.D.todos.length, problems: [{ name: '文件', msg: '无法解析' }] }; }
    const seen = new Set(DS.D.importedUIDs || []);
    DS.D.events.forEach((e) => seen.add(e.icsUid || ('event-' + e.id + '@dayspark')));
    DS.D.todos.forEach((t) => seen.add(t.icsUid || ('todo-' + t.id + '@dayspark')));
    parsed.events.forEach((e) => { if (e.uid) { if (seen.has(e.uid)) e.dup = true; else seen.add(e.uid); } });
    parsed.todos.forEach((t) => { if (t.uid) { if (seen.has(t.uid)) t.dup = true; else seen.add(t.uid); } });
    parsed.events.concat(parsed.todos).forEach((o) => { o.reasons = reasonsOf(o); });
    const cleanE = parsed.events.filter((e) => !e.dup && !e.reasons.length);
    const cleanT = parsed.todos.filter((t) => !t.dup && !t.reasons.length);
    const failed = parsed.events.concat(parsed.todos).filter((o) => !o.dup && o.reasons.length);
    runImport(name, cleanE, cleanT, DS.D.defaultCal, 0, parsed.problems, cleanE.length + cleanT.length + failed.length, failed.length, failed);
    return {
      events: cleanE.length, todos: cleanT.length,
      eventsBefore: DS.D.events.length, todosBefore: DS.D.todos.length,
      problems: parsed.problems, failed,
    };
  };
})();

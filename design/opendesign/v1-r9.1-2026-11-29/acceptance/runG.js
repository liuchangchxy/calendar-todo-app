// G 组验收：ICS 与 Backup（B10/B18/B10a/R36–R42）
const PATH = require('path');
const URL = 'file://' + PATH.resolve(__dirname, '..', 'index.html');
const step = (ms = 320) => new Promise((r) => setTimeout(r, ms));
const log = (...a) => console.log(...a);
const J = (x) => JSON.stringify(x);
module.exports = async (b) => {
  await b.goto(URL);
  await b.eval('localStorage.clear(); location.reload();');
  await step(900);
  const E = (x) => b.eval(x);
  const ovBtn = (sel) => E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); if(!o) return 'no-overlay'; const el=o.querySelector(${JSON.stringify(sel)}); if(!el) return 'no-btn'; el.click(); return 'ok';})()`);
  const ovInfo = () => E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); return o ? { title:(o.querySelector('.ov-h b,.mob-h b')||{}).textContent, text:o.innerText.slice(0,1200) } : null;})()`);
  await E(`DS.state.theme='light'; DS.state.view='settings'; DS.state.settings={open:true,section:'data',edit:null}; DS.persist(); DS.render();`);
  await step(350);

  /* ---------- export first: real file, real content (B10 STATUS, triggers, EXDATE) ---------- */
  const exp = await E(`(function(){
    const e = DS.ev('e5');
    e.exdates = [DS.U.addD(e.occStart, 14)];
    e.reminders = [{ id:'xr1', at: DS.U.TODAY + 'T17:00' }, { id:'xr2', at: DS.U.TODAY + 'T17:45' }]; /* one before, one after */
    const t = DS.todo('t4'); t.done = true; t.doneAt = DS.U.TODAY;
    DS.persist();
    const text = DS.buildICS();
    return text;
  })()`);
  const lines = exp.split('\r\n');
  const pick = (pred) => lines.filter(pred);
  log('B10 EXPORT STATUS', J(pick((l) => l.indexOf('STATUS:') === 0)));
  log('B18 EXPORT TRIGGERS', J(pick((l) => l.indexOf('TRIGGER:') === 0)));
  log('G EXPORT EXDATE', J(pick((l) => l.indexOf('EXDATE') === 0)));
  log('G EXPORT RRULE', J(pick((l) => l.indexOf('RRULE:') === 0).slice(0, 3)));
  log('G EXPORT NEEDS', J(pick((l) => l.indexOf('STATUS:') === 0).length));

  /* ---------- import a real file with supported / unsupported objects ---------- */
  const importFile = async (f) => {
    const p = b.setFile(f);
    await E(`(function(){ const b=document.querySelector('[data-task="import"]'); if(b){ b.click(); return true;} return false; })()`);
    await p;
    await step(900);
  };
  log('G OPEN IMPORT', await importFile(PATH.join(__dirname, 'fixtures', 'g-r91.ics')));
  const preview = await ovInfo();
  log('G PREVIEW', J(preview));
  const previewData = await E(`(function(){
    const o=document.querySelector('.ov');
    const issues = Array.from(o.querySelectorAll('.issue')).map(function(x){return x.innerText.replace(/\\n/g,' | ');});
    const stats = Array.from(o.querySelectorAll('.imp-stats .stat')).map(function(x){return x.innerText.replace(/\\n/g,' ');});
    return { issues: issues, stats: stats, okLabel: (o.querySelector('[data-ok]')||{}).textContent };
  })()`);
  log('R36/R37/R38/R39/R42 PREVIEW', J(previewData));
  await b.shot(PATH.join(__dirname, 'results', 'g-import-preview'));
  /* import to 工作 */
  await E(`(function(){const o=document.querySelector('.ov'); const t=o.querySelector('[data-t="work"]'); if(t) t.click(); return !!t;})()`);
  await step(350);
  await ovBtn('[data-ok]');
  await step(700);
  log('R39/R42 RESULT', J(await ovInfo()));
  const imported = await E(`(function(){
    const todos = DS.D.todos.filter(function(t){return (t.icsUid||'').indexOf('@fixture')>=0;});
    const evs = DS.D.events.filter(function(e){return (e.icsUid||'').indexOf('@fixture')>=0;});
    return {
      todos: todos.map(function(t){return {uid:t.icsUid, title:t.title, due:t.due, repeat:t.repeat, occStart:t.occStart, status:(t.done?'done':'open'), reminders:(t.reminders||[]).map(function(r){return r.at;})};}),
      events: evs.map(function(e){return {uid:e.icsUid, title:e.title, start:e.start, end:e.end, allDay:e.allDay, repeat:e.repeat, reminders:(e.reminders||[]).map(function(r){return r.at;})};}),
    };
  })()`);
  log('G IMPORTED (R38 signed triggers / R40 DTSTART not Due / R41 UTC)', J(imported));
  /* close the result */
  await ovBtn('[data-ok]');
  await step(300);

  /* re-import the same file: duplicates only, no new objects */
  await importFile(PATH.join(__dirname, 'fixtures', 'g-r91.ics'));
  const dupPrev = await ovInfo();
  log('G DUP PREVIEW', J(dupPrev && dupPrev.text.slice(0, 300)));
  const dupData = await E(`(function(){
    const o=document.querySelector('.ov');
    return { stats: Array.from(o.querySelectorAll('.imp-stats .stat')).map(function(x){return x.innerText.replace(/\\n/g,' ');}), okDisabled: !!(o.querySelector('[data-ok]')||{}).disabled };
  })()`);
  log('G DUP DATA', J(dupData));
  await ovBtn('[data-c]');
  await step(300);
  const dupCount = await E(`(function(){
    return { todos: DS.D.todos.filter(function(t){return (t.icsUid||'').indexOf('@fixture')>=0;}).length,
             events: DS.D.events.filter(function(e){return (e.icsUid||'').indexOf('@fixture')>=0;}).length,
             uids: Array.from(new Set(DS.D.importedUIDs||[])).length, raw: (DS.D.importedUIDs||[]).length };
  })()`);
  log('G DUP COUNT', J(dupCount));

  /* ---------- B10a: invalid backups are refused and the data stays identical ---------- */
  const before = await E(`(function(){ const s=DS.snapshot(); return { todos:s.todos.length, events:s.events.length, cals:s.calendars.length, tags:s.tags.length, trash:s.trash.length, defaultCal:s.defaultCal }; })()`);
  log('G DATA BEFORE', J(before));
  for (const f of ['g-bad-default', 'g-bad-dup', 'g-bad-parent', 'g-bad-field', 'g-bad-tag']) {
    const p = b.setFile(PATH.join(__dirname, 'fixtures', f + '.json'));
    await E(`(function(){ DS.state.settings={open:true,section:'data',edit:null}; DS.render(); const b=document.querySelector('[data-task="restore"]'); if(b){b.click();} return true; })()`);
    await p;
    await step(700);
    const dlg = await ovInfo();
    log('B10a REJECT ' + f, J(dlg && { title: dlg.title, text: dlg.text.slice(0, 260) }));
    await ovBtn('[data-ok]');
    await step(250);
  }
  const after = await E(`(function(){ const s=DS.snapshot(); return { todos:s.todos.length, events:s.events.length, cals:s.calendars.length, tags:s.tags.length, trash:s.trash.length, defaultCal:s.defaultCal }; })()`);
  log('B10a DATA AFTER', J(after));
  log('B10a DATA UNCHANGED', J(JSON.stringify(before) === JSON.stringify(after)));

  /* ---------- a valid backup restores ids, parents, plans, occurrences, tags, trash ---------- */
  const pOk = b.setFile(PATH.join(__dirname, 'fixtures', 'g-backup-ok.json'));
  await E(`(function(){ DS.state.settings={open:true,section:'data',edit:null}; DS.render(); const b=document.querySelector('[data-task="restore"]'); if(b){b.click();} return true; })()`);
  await pOk;
  await step(800);
  log('G OK PREVIEW', J(await ovInfo()));
  await ovBtn('[data-ok]');   /* "替换当前数据" */
  await step(400);
  log('G OK CONFIRM', J(await ovInfo()));
  await ovBtn('[data-ok]');   /* final confirm */
  await step(600);
  const restored = await E(`(function(){
    const t1 = DS.todo('bk-t1'), t2 = DS.todo('bk-t2'), t3 = DS.todo('bk-t3'), e1 = DS.ev('bk-e1');
    return {
      t1: t1 && { id:t1.id, title:t1.title, cal:t1.cal, tags:t1.tags, allocs:t1.allocs },
      t2: t2 && { id:t2.id, parent:t2.parentId },
      t3: t3 && { id:t3.id, repeat:t3.repeat, occStart:t3.occStart, occDone:t3.occDone },
      e1: e1 && { id:e1.id, title:e1.title, cal:e1.cal },
      trash: DS.D.trash.map(function(x){return x.id;}),
      tags: DS.D.tags.map(function(x){return x.id;}),
      defaultCal: DS.D.defaultCal,
      counts: { todos:DS.D.todos.length, events:DS.D.events.length },
      toast: Array.from(document.querySelectorAll('.toast .msg')).slice(-1).map(function(x){return x.textContent;})[0],
    };
  })()`);
  log('B10a RESTORED', J(restored));
  /* undo the restore: previous data comes back (same session, real toast button) */
  await E(`(function(){ const t=Array.from(document.querySelectorAll('.toast')); const u=t.length&&t[t.length-1].querySelector('[data-act]'); if(u){u.click(); return 'undo';} return 'none'; })()`);
  await step(400);
  log('G UNDO RESTORE', J(await E(`(function(){ const s=DS.snapshot(); return { todos:s.todos.length, events:s.events.length, ids:s.todos.slice(0,4).map(function(t){return t.id;}) }; })()`)));
  /* redo the restore so the refresh check has the backup data */
  const pAgain = b.setFile(PATH.join(__dirname, 'fixtures', 'g-backup-ok.json'));
  await E(`(function(){ DS.state.settings={open:true,section:'data',edit:null}; DS.render(); const b=document.querySelector('[data-task="restore"]'); if(b) b.click(); return true; })()`);
  await pAgain;
  await step(800);
  await ovBtn('[data-ok]'); await step(300); await ovBtn('[data-ok]'); await step(500);
  /* refresh: the same IDs come back from storage */
  await E(`location.reload()`);
  await step(900);
  log('G RESTORED AFTER REFRESH', J(await E(`(function(){
    return { t1: !!DS.todo('bk-t1'), kid: (DS.todo('bk-t2')||{}).parentId, t3: (DS.todo('bk-t3')||{}).occDone, e1: !!DS.ev('bk-e1'), trash: DS.D.trash.length };
  })()`)));

  /* ---------- R38/import: a positive (after-start) trigger keeps its sign; an
     absolute DATE-TIME trigger is reported, not silently dropped ---------- */
  const inline = await E(`(function(){
    DS.openAux && null;
    const txt = [
      'BEGIN:VCALENDAR','VERSION:2.0',
      'BEGIN:VEVENT','UID:inline-sign@fixture','SUMMARY:符号提醒','DTSTART:20261210T090000','DTEND:20261210T100000',
      'BEGIN:VALARM','ACTION:DISPLAY','TRIGGER:PT20M','DESCRIPTION:after','END:VALARM',
      'BEGIN:VALARM','ACTION:DISPLAY','TRIGGER;VALUE=DATE-TIME:20261210T083000Z','DESCRIPTION:absolute','END:VALARM',
      'END:VEVENT','END:VCALENDAR' ].join(String.fromCharCode(10));
    const p = DS.parseICS(txt);
    const e = p.events[0];
    /* the same reasons the preview shows for one object must carry the reminder flag */
    const reasons = [];
    if (e.repeat && e.repeat.unsupported && e.repeat.unsupported.length) reasons.push('rule');
    if (e.reminderUnsupported) reasons.push('不支持的提醒触发方式');
    return { reminders:e.reminders, unsupported: !!e.reminderUnsupported, reasons: reasons };
  })()`);
  log('R38/R39 INLINE', J(inline));

  /* ---------- a failed write must not claim a successful restore ---------- */
  const pFail = b.setFile(PATH.join(__dirname, 'fixtures', 'g-backup-ok.json'));
  await E(`(function(){
    window.__ord = localStorage.setItem.bind(localStorage);
    localStorage.setItem = function(){ throw new DOMException('QuotaExceededError'); };
    DS.state.settings={open:true,section:'data',edit:null}; DS.render();
    const b=document.querySelector('[data-task="restore"]'); if(b) b.click(); return true;
  })()`);
  await pFail;
  await step(800);
  await ovBtn('[data-ok]'); await step(300);
  await ovBtn('[data-ok]'); await step(500);
  const fail = await E(`(function(){
    const toasts = Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;});
    return { toasts: toasts.slice(-3), t1: !!DS.todo('bk-t1'), stored: (function(){try{ const raw=JSON.parse(window.__ord && localStorage.getItem('ds.r91')||'null'); return !!raw; }catch(e){return null;}})() };
  })()`);
  log('B10a FAIL WRITE', J(fail));
  await E(`(function(){ localStorage.setItem = window.__ord; return true; })()`);

  log('ERRORS', JSON.stringify(b.logs.filter((l) => l.level === 'exception' || l.level === 'error').slice(0, 6)));
};

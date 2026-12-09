// C 组验收：Composer 与持久化（B07/B08/B09/R16/R19/R28/R50/23:00 跨午夜）
const PATH = require('path');
const URL = 'file://' + PATH.resolve(__dirname, '..', 'index.html');
const step = (ms = 300) => new Promise((r) => setTimeout(r, ms));
const log = (...a) => console.log(...a);
const J = (x) => JSON.stringify(x);
module.exports = async (b) => {
  await b.goto(URL);
  await b.eval('localStorage.clear(); location.reload();');
  await step(900);
  const E = (x) => b.eval(x);
  await E(`DS.state.theme='light'; DS.state.view='today'; DS.state.browse=DS.U.TODAY; DS.persist(); DS.render();`);
  const ovBtn = (sel) => E(`(function(){const ov=document.querySelector('.ov')||document.querySelector('.mob')||document.querySelector('.msheet'); if(!ov) return 'no-overlay'; const el=ov.querySelector(${JSON.stringify(sel)}); if(!el) return 'no-btn'; el.click(); return 'ok';})()`);
  const typeIn = (sel, val) => E(`(function(){const el=document.querySelector(${JSON.stringify(sel)}); if(!el) return 'no-input'; el.value=${JSON.stringify(val)}; el.dispatchEvent(new Event('input',{bubbles:true})); el.dispatchEvent(new Event('change',{bubbles:true})); return el.value;})()`);

  /* ---------- B08 / R19: one draft survives workspace switches; a field edit counts ---------- */
  await E(`(function(){ DS.openComposer('todo','today'); return true; })()`);
  await step(250);
  await E(`(function(){const el=document.querySelector('[data-draft] [data-title]'); el.value='草稿标题'; el.dispatchEvent(new Event('input',{bubbles:true})); return el.value;})()`);
  await step(200);
  await E(`(function(){const d=document.querySelector('[data-draft] [data-more]'); if(d) d.click(); return !!d;})()`);
  await step(200);
  await E(`(function(){const d=document.querySelector('[data-draft] [data-f="cal"]'); if(d) d.click(); return !!d;})()`);
  await step(250);
  /* pick another calendar */
  log('B08 CAL PICK', await ovBtn('[data-cal="work"]'));
  await step(300);
  const b08a = await E(`(function(){const c=DS.state.composer; return { title:c && c.title, cal:c && c.cal, def:DS.D.defaultCal, hasDraft:DS.hasDraft() };})()`);
  log('B08 EDIT', J(b08a));
  /* go to Todo, then Calendar, then reopen */
  await E(`DS.go('todo');`); await step(250);
  await E(`DS.go('calendar');`); await step(250);
  const b08b = await E(`(function(){
    const c = DS.state.composer;
    return { keptAcross: !!(c && c.title==='草稿标题' && c.cal!==DS.D.defaultCal), view: DS.state.view, bar: (document.querySelector('[data-compose]')||{}).textContent };
  })()`);
  log('B08 SWITCH', J(b08b));
  /* reopening from the Todo bar shows the same draft (and brings its workspace back) */
  await E(`DS.go('todo');`); await step(250);
  log('B08 TODO BAR', await E(`(function(){const b=document.querySelector('[data-compose="todo"]'); if(!b) return 'no-bar'; b.click(); return 'clicked';})()`));
  await step(300);
  const b08b2 = await E(`(function(){
    const c=DS.state.composer;
    return { view:DS.state.view, title:c&&c.title, cal:c&&c.cal, visible: !!document.querySelector('[data-draft]') };
  })()`);
  log('B08 REOPEN', J(b08b2));
  /* type switch preserves each type's fields */
  await E(`(function(){const b=document.querySelector('[data-draft] [data-t="event"]'); if(b) b.click(); return !!b;})()`);
  await step(250);
  const b08c = await E(`(function(){const c=DS.state.composer; return { type:c.type, start:c.event.start, end:c.event.end, title:c.title };})()`);
  log('B08 TYPE EVENT', J(b08c));
  await E(`(function(){const b=document.querySelector('[data-draft] [data-t="todo"]'); if(b) b.click(); return !!b;})()`);
  await step(250);
  const b08d = await E(`(function(){const c=DS.state.composer; return { type:c.type, title:c.title, cal:c.cal, alloc:c.todo.alloc };})()`);
  log('B08 TYPE BACK', J(b08d));

  /* B08 conflicting create: the workspace "+" asks instead of overwriting */
  await E(`DS.closeComposer();`); await step(250);
  await E(`DS.openComposer('todo','today',{create:true});`); await step(300);
  const b08e = await E(`(function(){
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    return ov ? { title:(ov.querySelector('.ov-h b,.mob-h b')||{}).textContent, body: ov.innerText.slice(0,160), draftStill: !!DS.state.composer } : { noDialog:true, draft: !!DS.state.composer };
  })()`);
  log('B08 CREATE CONFLICT', J(b08e));
  /* pick "keep editing" */
  await E(`(function(){const ov=document.querySelector('.ov')||document.querySelector('.mob'); if(!ov) return 'none'; const b=ov.querySelector('[data-ok]')||ov.querySelector('[data-alt]'); if(b){b.click();} return !!b;})()`);
  await step(300);
  log('B08 KEPT', J(await E(`(function(){const c=DS.state.composer; return { title:c&&c.title, open:c&&c.open };})()`)));

  /* ---------- R16: Search create reuses the live draft and does not replace it ---------- */
  await E(`DS.openSearch();`); await step(300);
  await E(`(function(){const q=document.getElementById('search-q'); if(q){q.value='新想法'; q.dispatchEvent(new Event('input',{bubbles:true}));} return !!q;})()`);
  await step(300);
  const r16a = await E(`(function(){
    const btn = Array.from(document.querySelectorAll('[data-screate]')).map(function(x){return x.outerHTML.slice(0,120);});
    return { buttons: btn, html: (document.getElementById('search-res')||{}).innerText && (document.getElementById('search-res').innerText.slice(0,200)) };
  })()`);
  log('R16 SEARCH', J(r16a));
  log('R16 CREATE', await E(`(function(){
    const b = document.querySelector('[data-new="todo"]') || document.querySelector('[data-new]');
    if(!b) return 'no-create';
    b.click(); return b.dataset.new||'?';
  })()`));
  await step(350);
  const r16b = await E(`(function(){
    const c=DS.state.composer;
    return c ? { title:c.title, origin:c.origin, sameDraft: c.title==='草稿标题'||c.origin==='search', open:c.open, view:DS.state.view, searchOpen:DS.state.search.open } : null;
  })()`);
  log('R16 AFTER', J(r16b));
  await E(`(function(){const c=DS.state.composer; if(c) c.title='草稿标题'; DS.render(); return true;})()`);

  /* ---------- R28: a general allocation must not submit a default 09–10 without a start ---------- */
  await E(`(function(){const c=DS.state.composer; DS.openComposer('todo','today'); const d=document.querySelector('[data-draft] [data-more]'); if(d) d.click(); return true;})()`);
  await step(250);
  await E(`(function(){const f=document.querySelector('[data-draft] [data-f="alloc"]'); if(f) f.click(); return !!f;})()`);
  await step(300);
  const r28 = await E(`(function(){
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    const s=ov&&ov.querySelector('[data-s]');
    return { open:!!ov, start: s ? s.value : 'none', end: ov&&ov.querySelector('[data-e]') ? ov.querySelector('[data-e]').value : 'none' };
  })()`);
  log('R28 OPEN', J(r28));
  await ovBtn('[data-ok]');
  await step(250);
  const r28b = await E(`(function(){
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    return { stillOpen: !!ov, err: ov ? (ov.querySelector('.field-err')||{}).textContent : null, alloc: DS.state.composer && DS.state.composer.todo.alloc };
  })()`);
  log('R28 EMPTY-START', J(r28b));
  /* now pick a real start */
  await E(`(function(){const ov=document.querySelector('.ov')||document.querySelector('.mob'); const s=ov.querySelector('[data-s]'); s.value='15:00'; s.dispatchEvent(new Event('change',{bubbles:true})); return s.value;})()`);
  await step(250);
  await ovBtn('[data-ok]');
  await step(250);
  let counter = 0;
  const closeAll = async () => { for (let i = 0; i < 4; i++) { await E(`(function(){const ov=document.querySelector('.ov')||document.querySelector('.mob'); const c=ov&&(ov.querySelector('[data-c]')||ov.querySelector('[data-x]')); if(c){c.click(); return 'closed';} return 'none';})()`); await step(200); } };
  /* re-render to make sure the picker is closed via close() */
  await step(300);
  const r28c = await E(`(function(){const c=DS.state.composer; return c ? { alloc:c.todo.alloc, hasDraft:DS.hasDraft() } : null;})()`);
  log('R28 START', J(r28c));

  /* ---------- B07: cross-day alloc in the draft keeps endDate ---------- */
  await E(`(function(){const c=DS.state.composer; DS.openComposer('todo','today'); c.title='跨日草稿'; c.todo.alloc={ id:'tmp', date:DS.U.TODAY, start:'23:00', end:'01:00', endDate:DS.U.addD(DS.U.TODAY,1) }; DS.render(); return true;})()`);
  await step(300);
  /*
   * real path: set the same value through the picker so B07 is not asserted on hand-set data
   */
  await E(`(function(){const c=DS.state.composer; c.todo.alloc=null; DS.render(); return true;})()`);
  await step(200);
  await E(`(function(){const d=document.querySelector('[data-draft] [data-more]'); if(d) d.click(); return true;})()`);
  await step(200);
  await E(`(function(){const f=document.querySelector('[data-draft] [data-f="alloc"]'); if(f) f.click(); return true;})()`);
  await step(300);
  await E(`(function(){const ov=document.querySelector('.ov')||document.querySelector('.mob'); const s=ov.querySelector('[data-s]'); s.value='23:00'; s.dispatchEvent(new Event('change',{bubbles:true})); return true;})()`);
  await step(250);
  const b07a = await E(`(function(){
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    return { start: ov.querySelector('[data-s]').value, end: ov.querySelector('[data-e]').value, chips: Array.from(ov.querySelectorAll('.datechip .v')).map(function(x){return x.textContent;}) };
  })()`);
  log('B07 PICKER', J(b07a));
  await ovBtn('[data-ok]');
  await step(300);
  const b07b = await E(`(function(){const c=DS.state.composer; return { alloc:c.todo.alloc, title:c.title };})()`);
  log('B07 DRAFT', J(b07b));
  /* create it through the real button */
  await E(`(function(){const b=document.querySelector('[data-draft] [data-create]'); if(b) b.click(); return !!b;})()`);
  await step(350);
  const b07c = await E(`(function(){
    const t = DS.D.todos.find(function(x){return x.title==='跨日草稿';});
    return t ? { id:t.id, alloc:(t.allocs||[])[0], due:t.due } : { missing:true, n:DS.D.todos.length };
  })()`);
  log('B07 CREATED', J(b07c));
  /* refresh + detail agree */
  await E(`location.reload()`); await step(900);
  const b07d = await E(`(function(){
    const t = DS.D.todos.find(function(x){return x.title==='跨日草稿';});
    return t ? { alloc:(t.allocs||[])[0] } : { missing:true };
  })()`);
  log('B07 AFTER REFRESH', J(b07d));

  /* ---------- B09: a failed write keeps the draft, claims nothing, adds nothing ---------- */
  await E(`(function(){
    window.__origSet = localStorage.setItem.bind(localStorage);
    localStorage.setItem = function(){ throw new DOMException('QuotaExceededError'); };
    return true;
  })()`);
  await E(`(function(){ DS.state.view='today'; DS.openComposer('todo','today',{create:true}); return true; })()`);
  await step(250);
  /* if the conflict dialog is up, keep the draft and continue */
  await E(`(function(){const ov=document.querySelector('.ov'); if(ov){const b=ov.querySelector('[data-ok]'); b&&b.click();} return true;})()`);
  await step(250);
  await E(`(function(){const c=DS.state.composer; if(c) c.title='写入失败测试'; const el=document.querySelector('[data-draft] [data-title]'); if(el){el.value='写入失败测试'; el.dispatchEvent(new Event('input',{bubbles:true}));} return !!c;})()`);
  await step(250);
  const before = await E(`DS.D.todos.length`);
  await E(`(function(){const b=document.querySelector('[data-draft] [data-create]'); if(b) b.click(); return !!b;})()`);
  await step(350);
  const b09 = await E(`(function(){
    const t = DS.D.todos.find(function(x){return x.title==='写入失败测试';});
    const c = DS.state.composer;
    return { created: !!t, totalBefore:${before}, totalNow: DS.D.todos.length, draftTitle: c && c.title, draftOpen: c && c.open, toasts: Array.from(document.querySelectorAll('.toast .msg')).slice(-2).map(function(x){return x.textContent;}) };
  })()`);
  log('B09 FAIL', J(b09));
  /* restore storage and retry once: exactly one object, and the success is real */
  await E(`(function(){ localStorage.setItem = window.__origSet; return true; })()`);
  await E(`(function(){const b=document.querySelector('[data-draft] [data-create]'); if(b) b.click(); return !!b;})()`);
  await step(350);
  const b09b = await E(`(function(){
    const list = DS.D.todos.filter(function(x){return x.title==='写入失败测试';});
    return { count: list.length, ids: list.map(function(x){return x.id;}), draftAfter: DS.state.composer, toasts: Array.from(document.querySelectorAll('.toast .msg')).slice(-2).map(function(x){return x.textContent;}) };
  })()`);
  log('B09 RETRY', J(b09b));
  await E(`location.reload()`); await step(900);
  log('B09 AFTER REFRESH', J(await E(`(function(){const list = DS.D.todos.filter(function(x){return x.title==='写入失败测试';}); return {count:list.length, ids:list.map(function(x){return x.id;})};})()`)));

  /* ---------- R19: only a calendar / time / all-day edit still marks the draft ---------- */
  await E(`DS.state.composer=null; DS.state.view='today'; DS.persist(); DS.render();`);
  await E(`DS.openComposer('event','today',{create:true});`); await step(300);
  const r19 = await E(`(function(){
    const c = DS.state.composer;
    const before = DS.hasDraft();
    return { before: before, cal: c.cal, def: DS.D.defaultCal };
  })()`);
  log('R19 FRESH', J(r19));
  /* no title, no notes: only the Calendar differs, chosen through the real picker */
  const r19cal = await E(`(function(){
    const m=document.querySelector('[data-draft] [data-more]'); if(m) m.click();
    const f=document.querySelector('[data-draft] [data-f="cal"]'); if(!f) return 'no-field';
    f.click();
    const ov=document.querySelector('.ov');
    const target=DS.D.calendars.find(function(x){return x.id!==DS.D.defaultCal;}).id;
    const b=ov && ov.querySelector('[data-cal="'+target+'"]'); if(!b) return 'no-option';
    b.click(); return target;
  })()`);
  log('R19 CAL ONLY', J({ picked:r19cal, hasDraft: await E(`DS.hasDraft()`), cal: await E(`DS.state.composer && DS.state.composer.cal`) }));
  /* time only through the real picker */
  await E(`(function(){const f=document.querySelector('[data-draft] [data-f="time"]'); if(f) f.click(); return !!f;})()`);
  await step(300);
  await E(`(function(){const ov=document.querySelector('.ov')||document.querySelector('.mob'); const s=ov.querySelector('[data-s]'); s.value='07:00'; s.dispatchEvent(new Event('change',{bubbles:true})); const e=ov.querySelector('[data-e]'); e.value='08:00'; e.dispatchEvent(new Event('change',{bubbles:true})); return true;})()`);
  await step(250);
  await ovBtn('[data-ok]');
  await step(300);
  log('R19 TIME ONLY', J(await E(`(function(){const c=DS.state.composer; return { hasDraft:DS.hasDraft(), start:c.event.start, end:c.event.end, manual:c.manual };})()`)));
  /* all-day only through the real Event Time picker (no title, no other field) */
  await E(`(function(){const f=document.querySelector('[data-draft] [data-f="time"]'); if(f) f.click(); return !!f;})()`);
  await step(300);
  await E(`(function(){const ov=document.querySelector('.ov'); ov.querySelector('[data-ad="1"]').click(); return true;})()`);
  await step(200);
  await ovBtn('[data-ok]');
  await step(250);
  log('R19 ALLDAY ONLY', J(await E(`(function(){const c=DS.state.composer; return { hasDraft:DS.hasDraft(), allDay:c.event.allDay, start:c.event.start, end:c.event.end };})()`)));
  await E(`(function(){const c=DS.state.composer; if(c){DS.discardDraft(true);} return true;})()`);

  /* ---------- R50: NLP with a date only opens the picker; Due stays independent ---------- */
  await E(`DS.openComposer('todo','today',{create:true});`); await step(300);
  await E(`(function(){const c=DS.state.composer; c.todo.due={hasTime:false, date:DS.U.addD(DS.U.TODAY,2), time:null}; const el=document.querySelector('[data-draft] [data-title]'); el.value='明天交报告'; el.dispatchEvent(new Event('input',{bubbles:true})); return true;})()`);
  await step(300);
  const r50 = await E(`(function(){
    const c=DS.state.composer; const sug=document.querySelector('[data-draft] [data-sug]');
    return { chips: sug ? Array.from(sug.querySelectorAll('button')).map(function(x){return x.textContent;}) : [], due:c.todo.due, alloc:c.todo.alloc };
  })()`);
  log('R50 SUG', J(r50));
  await E(`(function(){const b=document.querySelector('[data-sug-act="alloc"]'); if(b) b.click(); return !!b;})()`);
  await step(350);
  const r50b = await E(`(function(){
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    return { pickerOpen: !!ov, start: ov ? ov.querySelector('[data-s]').value : 'none', dueNow: DS.state.composer && DS.state.composer.todo.due };
  })()`);
  log('R50 PICKER', J(r50b));
  await ovBtn('[data-ok]');
  await step(250);
  const r50err = await E(`(function(){
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    return { stillOpen:!!ov, err: ov ? (ov.querySelector('.field-err')||{}).textContent : null, alloc: DS.state.composer.todo.alloc };
  })()`);
  log('R50 REFUSED', J(r50err));
  await E(`(function(){const ov=document.querySelector('.ov')||document.querySelector('.mob'); const s=ov.querySelector('[data-s]'); s.value='20:00'; s.dispatchEvent(new Event('change',{bubbles:true})); return true;})()`);
  await step(250);
  await ovBtn('[data-ok]');
  await step(300);
  const r50c = await E(`(function(){
    const c=DS.state.composer;
    return { alloc:c.todo.alloc, due:c.todo.due };
  })()`);
  log('R50 RESULT', J(r50c));
  await E(`DS.discardDraft(true);`);

  log('ERRORS', JSON.stringify(b.logs.filter((l) => l.level === 'exception' || l.level === 'error').slice(0, 6)));
};

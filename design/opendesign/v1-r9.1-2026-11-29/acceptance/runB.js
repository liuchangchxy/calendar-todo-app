// B 组验收：Todo 完成、安排与 occurrence 身份（B03/B04/B05/B06/B12/B14/R05/R06/R07/R22/R23/R31/R32/R45/R46+R10/R11/R26/B17）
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

  /* click helper for real DOM events */
  const click = (sel, idx) => E(`(function(){const els=document.querySelectorAll(${JSON.stringify(sel)}); const el=els[${idx || 0}]; if(!el) return 'missing:'+${JSON.stringify(sel)}; el.click(); return 'ok';})()`);
  const overlayBtn = (sel) => E(`(function(){const ov=document.querySelector('.ov')||document.querySelector('.mob'); if(!ov) return 'no-overlay'; const el=ov.querySelector(${JSON.stringify(sel)}); if(!el) return 'no-btn'; el.click(); return 'ok';})()`);
  const overlayInfo = () => E(`(function(){const ov=document.querySelector('.ov')||document.querySelector('.mob'); if(!ov) return null; return {title:(ov.querySelector('.ov-h b,.mob-h b')||{}).textContent, body:ov.innerText.slice(0,600)};})()`);
  const closeOverlay = () => E(`(function(){const ov=document.querySelector('.ov')||document.querySelector('.mob'); const x=ov&&(ov.querySelector('[data-x]')||ov.querySelector('[data-c]')); if(x){x.click(); return 'closed';} return 'none';})()`);

  /* ============ prepare a controlled repeating todo: weekly Monday, starts 3 weeks ago ============ */
  await E(`(function(){
    const t = DS.todo('t2');
    /* weekly Monday series, anchor = this Monday, no completions yet */
    const monday = (function(){ let d = DS.U.TODAY; for (let i=0;i<7;i++){ if (DS.U.wd(d)==='一') return d; d = DS.U.addD(d,-1);} })();
    t.repeat = { freq:'weekly', interval:1, byWeekday:[1], until:null, count:null };
    t.occStart = monday; t.occDone = {}; t.allocs = [];
    t.due = { hasTime:true, date: DS.U.TODAY, time:'17:00' };
    DS.persist(); DS.render();
    return true;
  })()`);
  const OCC = await E(`(function(){
    const t = DS.todo('t2');
    const occs = DS.todoOccDates(t, DS.U.addD(DS.U.TODAY,-21), DS.U.addD(DS.U.TODAY,21));
    const monday = (function(){ let d=DS.U.TODAY; for(let i=0;i<7;i++){ if(DS.U.wd(d)==='一') return d; d=DS.U.addD(d,-1);} })();
    const tuesday = DS.U.addD(monday, 1);
    return { monday, tuesday, occs: occs.slice(0,4) };
  })()`);
  log('SETUP', J(OCC));
  const MON = OCC.monday, TUE = OCC.tuesday;

  /* ---------- B04 / B14: Desktop Planning drag of a repeating todo asks the occurrence,
     and the tuesday time-block opens the MONDAY instance with the allocation ---------- */
  const b04 = await E(`(function(){
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=${JSON.stringify(TUE)}; DS.state.planOpen=true; DS.persist(); DS.render();
    const row = document.querySelector('[data-planrow="t2"]');
    const col = document.querySelector('[data-gday="'+${JSON.stringify(TUE)}+'"]');
    return { row: !!row, col: !!col, draggable: row && row.getAttribute('draggable') };
  })()`);
  log('B04 SETUP', J(b04));
  /* the drop path uses dataTransfer; drive it the same way the browser does */
  await E(`(function(){
    const row = document.querySelector('[data-planrow="t2"]');
    const col = document.querySelector('[data-gday="'+${JSON.stringify(TUE)}+'"]') || document.querySelector('[data-gday]');
    const dt = new DataTransfer();
    row.dispatchEvent(new DragEvent('dragstart',{bubbles:true,dataTransfer:dt}));
    const r = col.getBoundingClientRect();
    col.dispatchEvent(new DragEvent('drop',{bubbles:true,dataTransfer:dt,clientY:r.top+340,clientX:r.left+30}));
    return { raw: [dt.getData('text/plain')], types: Array.from(dt.types) };
  })()`);
  await step(400);
  const b04a = await E(`(function(){
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    return ov ? { open:true, body: ov.innerText.slice(0,300), picks: Array.from(ov.querySelectorAll('[data-occpick]')).length } : { open:false };
  })()`);
  log('B04 ASK', J(b04a));
  await b.shot('b-b04-occurrence');
  /* choose the Monday occurrence */
  const pickRes = await E(`(function(){
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    if(!ov) return 'no-overlay';
    const b = ov.querySelector('[data-occpick="${MON}"]') || Array.from(ov.querySelectorAll('[data-occpick]'))[0];
    if(!b) return 'no-pick';
    b.click(); return b.dataset.occpick;
  })()`);
  await step(350);
  const b04b = await E(`(function(){
    const t=DS.todo('t2');
    const a=(t.allocs||[])[0];
    return { picked:${JSON.stringify(pickRes)}, allocs:(t.allocs||[]).length, a: a && { id:a.id, date:a.date, start:a.start, end:a.end, occDate:a.occDate||null } };
  })()`);
  log('B04 WRITE', J(b04b));

  /* B14: the time block on TUESDAY opens the MONDAY occurrence detail */
  const b14 = await E(`(function(){
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=${JSON.stringify(TUE)}; DS.persist(); DS.render();
    const blk = Array.from(document.querySelectorAll('[data-td="t2"]')).find(function(x){ return x.dataset.tddate===${JSON.stringify(TUE)}; });
    if(!blk) return { missing:true, blocks:Array.from(document.querySelectorAll('[data-td="t2"]')).map(function(x){return x.dataset.tddate;}) };
    blk.click();
    const d = DS.state.detail;
    return { opened: d && d.kind+':'+d.id+':'+(d.date||'null') };
  })()`);
  await step(320);
  log('B14 OPEN', J(b14));
  const b14b = await E(`(function(){
    const d = DS.state.detail || {};
    const pane = document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const badge = pane && (pane.querySelector('.badge.series')||{}).textContent;
    const sub = pane && (pane.querySelector('.dp-sub')||{}).textContent;
    const allocRows = pane ? Array.from(pane.querySelectorAll('[data-alloc]')).map(function(x){return x.textContent;}) : [];
    return { detailDate: d.date||null, badge: badge, sub: sub, allocRows: allocRows };
  })()`);
  log('B14 DETAIL', J(b14b));
  const b14focus = await E('(function(){' +
    'const t=DS.todo("t2"); t.allocs=[];' +
    'const a=DS.addAlloc(t, { date:"2026-12-01", start:"09:00", end:"10:00", occDate:' + JSON.stringify(MON) + ' });' +
    'const b=DS.addAlloc(t, { date:"2026-12-02", start:"09:00", end:"10:00", occDate:' + JSON.stringify(MON) + ' });' +
    'DS.persist();' +
    'DS.state.view="calendar"; DS.state.calView="day"; DS.state.browse="2026-12-02"; DS.state.detail=null; DS.render();' +
    'const blk=Array.from(document.querySelectorAll("[data-td=t2]")).find(function(x){return x.dataset.alloc===b.id;});' +
    'if(!blk) return { missing:true, blockAllocIds:Array.from(document.querySelectorAll("[data-td=t2]")).map(function(x){return x.dataset.alloc;}), want:b.id };' +
    'blk.click();' +
    'const pane=document.querySelector("[data-detail-pane]")||document.querySelector("[data-detail-page]");' +
    'const focused=Array.from(pane.querySelectorAll(".alloc-row.focus [data-alloc]")).map(function(x){return x.dataset.alloc;});' +
    'const all=Array.from(pane.querySelectorAll("[data-alloc]")).map(function(x){return x.dataset.alloc;});' +
    'return { clicked:b.id, detailAllocId:(DS.state.detail||{}).allocId, focused:focused, all:all };' +
    '})()');
  log('B14 FOCUS', J(b14focus));
  await E(`DS.closeDetail()`); await step(200);
  /* B14 desktop timeline entry (Today) and B14 mobile timeline entry must both carry the real occDate */
  const b14c = await E(`(function(){
    const t = DS.todo('t2'); const a=(t.allocs||[])[0];
    /* plan the Monday occurrence on today so the timeline shows it */
    if (a) { a.date = DS.U.TODAY; a.endDate = null; }
    DS.persist(); DS.state.view='today'; DS.state.detail=null; DS.render();
    const blk=Array.from(document.querySelectorAll('.tl-block.alloc')).find(function(x){return x.dataset.td==='t2';});
    if(!blk) return { missing:true };
    blk.click();
    const d=DS.state.detail;
    return { occAttr: blk.dataset.occ, opened:d && d.kind+':'+d.id+':'+(d.date||'null') };
  })()`);
  log('B14 TODAY BLOCK', J(b14c));
  await E(`DS.closeDetail()`); await step(200);

  /* ---------- B07/R07: known instance arranges directly (no second picker) ---------- */
  const r07 = await E(`(function(){
    DS.openTodoDetail('t2', ${JSON.stringify(MON)});
    return !!(DS.state.detail && DS.state.detail.date);
  })()`);
  await step(320);
  const r07a = await E(`(function(){
    const pane = document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const b = pane && pane.querySelector('[data-f="alloc"]');
    if(!b) return 'no-alloc-btn';
    b.click(); return 'clicked';
  })()`);
  await step(350);
  const r07b = await E(`(function(){
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    return ov ? { title:(ov.querySelector('.ov-h b,.mob-h b')||{}).textContent, hasOccPick: !!(ov.querySelector('[data-occpick]')) } : null;
  })()`);
  log('R07', J(r07b));
  /* apply the schedule picker with a real interval */
  await E(`(function(){const ov=document.querySelector('.ov'); const s=ov.querySelector('[data-s]'); const e=ov.querySelector('[data-e]'); s.value='10:00'; s.dispatchEvent(new Event('change',{bubbles:true})); e.value='11:00'; e.dispatchEvent(new Event('change',{bubbles:true})); return true;})()`);
  await step(250);
  log('R07 APPLY', await overlayBtn('[data-ok]'));
  await step(350);
  const r07c = await E(`(function(){
    const t=DS.todo('t2'); const a=(t.allocs||[]).slice(-1)[0];
    return { allocs:(t.allocs||[]).length, last: a && {date:a.date,start:a.start,end:a.end,occDate:a.occDate||null} };
  })()`);
  log('R07 WRITTEN', J(r07c));

  /* R07 补: add two plans back-to-back, undo the first — the second must survive */
  const r07d = await E(`(function(){
    const t=DS.todo('t2'); t.allocs=[];
    DS.addAlloc(t, { date:'2026-12-01', start:'09:00', end:'10:00', occDate:${JSON.stringify(MON)} });
    DS.addAlloc(t, { date:'2026-12-02', start:'09:00', end:'10:00', occDate:${JSON.stringify(MON)} });
    DS.persist();
    /* real detail add path: undo the first one it created */
    DS.openTodoDetail('t2', ${JSON.stringify(MON)});
    const idsBefore = (t.allocs||[]).map(function(a){return a.id;});
    return { idsBefore:idsBefore };
  })()`);
  log('R07 TWO PLANS', J(r07d));
  await step(320);
  const r07e = await E(`(function(){
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const b=pane && pane.querySelector('[data-f="alloc"]'); if(!b) return 'no-btn';
    b.click();
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    const s=ov.querySelector('[data-s]'), e=ov.querySelector('[data-e]');
    s.value='10:00'; s.dispatchEvent(new Event('change',{bubbles:true}));
    e.value='11:00'; e.dispatchEvent(new Event('change',{bubbles:true}));
    const ok=ov.querySelector('[data-ok]');
    ok.click();
    const t=DS.todo('t2');
    const third=(t.allocs||[]).slice(-1)[0];
    const toast=Array.from(document.querySelectorAll('.toast')); const u=toast.length&&toast[toast.length-1].querySelector('[data-act]');
    if(u) u.click();
    return { thirdId: third && third.id, afterUndo:(t.allocs||[]).map(function(a){return a.date+':'+a.id;}), kept: (t.allocs||[]).length };
  })()`);
  log('R07 UNDO FIRST', J(r07e));
  await E(`DS.closeDetail()`); await step(200);

  /* ---------- B03: completion from the list releases future plans; detail path agrees ---------- */
  const b03a = await E(`(function(){
    /* clear the plans so the assertion is exact */
    const t=DS.todo('t2'); t.occDone={}; t.allocs=[];
    const past = DS.addAlloc(t, { date: ${JSON.stringify(TUE)}, start:'09:00', end:'10:00', occDate:${JSON.stringify(MON)} });
    const future = DS.addAlloc(t, { date: DS.U.addD(DS.U.TODAY, 30), start:'09:00', end:'10:00', occDate:${JSON.stringify(MON)} });
    DS.persist(); DS.render();
    return { past: past.id, future: future.id, n:(t.allocs||[]).length };
  })()`);
  log('B03 SETUP', J(b03a));
  /* complete the MONDAY occurrence from Today's row (list entry) */
  await E(`(function(){ DS.state.view='today'; DS.state.browse=DS.U.TODAY; DS.persist(); DS.render(); return true; })()`);
  await step(250);
  const b03click = await E(`(function(){
    const w = document.querySelector('[data-row="t2"][data-occ="${MON}"]') || document.querySelector('[data-row="t2"]');
    if(!w) return 'no-row';
    const ck = w.querySelector('[data-ck]'); ck.click();
    return { occ: w.dataset.occ||null };
  })()`);
  await step(320);
  const b03b = await E(`(function(){
    const t=DS.todo('t2');
    return { clicked:${JSON.stringify(b03click)}, done: !!(t.occDone && t.occDone[${JSON.stringify(MON)}]), remaining:(t.allocs||[]).map(function(a){return a.date;}), toast: (Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;}).slice(-1)[0]) };
  })()`);
  log('B03 LIST', J(b03b));
  /* undo through the real toast */
  await E(`(function(){const t=Array.from(document.querySelectorAll('.toast')); const u=t.length&&t[t.length-1].querySelector('[data-act]'); if(u) u.click(); return !!u;})()`);
  await step(300);
  const b03c = await E(`(function(){
    const t=DS.todo('t2');
    return { done: !!(t.occDone && t.occDone[${JSON.stringify(MON)}]), allocs:(t.allocs||[]).map(function(a){return a.date+':'+(a.occDate||'')}).slice(0,4) };
  })()`);
  log('B03 UNDO', J(b03c));

  /* ---------- B06: series entry completes a real occurrence (asks first) ---------- */
  await E(`DS.openTodoDetail('t2', null)`); await step(320);
  const b06click = await E(`(function(){
    const pane = document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const b = pane.querySelector('[data-done]'); if(!b) return 'no-done'; b.click(); return 'clicked';
  })()`);
  await step(350);
  const b06 = await E(`(function(){
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    return { click:${JSON.stringify(b06click)}, ask: ov ? { title:(ov.querySelector('.ov-h b,.mob-h b')||{}).textContent, picks:Array.from(ov.querySelectorAll('[data-occpick]')).map(function(x){return x.dataset.occpick;}).slice(0,4) } : null };
  })()`);
  log('B06 ASK', J(b06));
  await E(`(function(){const ov=document.querySelector('.ov')||document.querySelector('.mob'); const any=ov.querySelectorAll('[data-occpick]')[0]; if(any){any.click(); return any.dataset.occpick;} return 'none';})()`);
  await step(350);
  const b06b = await E(`(function(){
    const t=DS.todo('t2'); const k=Object.keys(t.occDone||{});
    return { doneKeys:k, hasToday: !!(t.occDone&&t.occDone[${JSON.stringify(MON)}]), tooNew: !t.occDone[${JSON.stringify(TUE)}] };
  })()`);
  log('B06 DONE', J(b06b));
  await E(`DS.closeDetail()`); await step(200);

  /* ---------- R05: subtask completion goes through the same writer with Undo ---------- */
  const r05 = await E(`(function(){
    const t = DS.todo('t1');
    const kid = DS.D.todos.find(function(x){return x.parentId==='t1';});
    if(!kid) { DS.createChild(t, '子任务示例'); }
    const c = DS.D.todos.find(function(x){return x.parentId==='t1';});
    DS.state.view='today'; DS.state.browse=DS.U.TODAY; DS.openTodoDetail('t1'); DS.render();
    return { kid: c.id, doneBefore: !!c.done };
  })()`);
  await step(320);
  log('R05 SETUP', J(r05));
  const r05click = await E(`(function(){
    const pane = document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const b = pane.querySelector('[data-subck="${r05.kid}"]'); if(!b) return 'no-subck'; b.click(); return 'clicked';
  })()`);
  await step(300);
  const r05b = await E(`(function(){
    const c=DS.todo(${JSON.stringify(r05.kid)});
    return { done:!!c.done, toast: Array.from(document.querySelectorAll('.toast .msg')).slice(-1).map(function(x){return x.textContent;})[0], hasUndo: !!Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]');}).length };
  })()`);
  log('R05 DONE', J(r05b));
  await E(`DS.closeDetail()`); await step(200);

  /* ---------- R23: completing a non-repeating todo keeps today's finished plans ---------- */
  const r23 = await E(`(function(){
    const t = DS.todo('t17'); /* due today, plan 10:00-11:00 today */
    t.done=false; delete t.doneAt;
    const now = DS.U.nowMin();
    const past = { id:'rz1', date: DS.U.TODAY, start: DS.U.clock(Math.max(0, now-180)) , end: DS.U.clock(Math.max(15, now-120)) };
    t.allocs = t.allocs || [];
    return { now: now, todayAllocs: t.allocs.map(function(a){return a.date+' '+a.start+'-'+a.end;}) };
  })()`);
  log('R23 STATE', J(r23));
  const r23b = await E(`(function(){
    const t = DS.todo('t17');
    /* add one history plan that already ended and one future plan */
    const ended = DS.addAlloc(t, { date: DS.U.TODAY, start:'08:00', end:'08:30' });
    const future = DS.addAlloc(t, { date: DS.U.addD(DS.U.TODAY, 1), start:'09:00', end:'10:00' });
    t.allocs = t.allocs.filter(function(a){return a.date !== DS.U.TODAY || a.start !== '10:00';});
    DS.completeTodo('t17', null);
    const rem = t.allocs.map(function(a){return a.id+'@'+a.date;});
    return { endedKept: rem.indexOf(ended.id+'@'+DS.U.TODAY)>=0, futureReleased: rem.indexOf(future.id) < 0 };
  })()`);
  log('R23 COMPLETE', J(r23b));
  await E(`(function(){const t=Array.from(document.querySelectorAll('.toast')); const u=t.length&&t[t.length-1].querySelector('[data-act]'); if(u)u.click(); const x=DS.todo('t17'); x.done=false; delete x.doneAt; DS.persist(); DS.render(); return true;})()`);
  await step(200);

  /* ---------- B12: hiding the calendar that owns the plan does not make it "unarranged" ---------- */
  const b12 = await E(`(function(){
    const t = DS.todo('t2');
    t.allocs=[];
    const a = DS.addAlloc(t, { date: DS.U.addD(DS.U.TODAY,2), start:'14:00', end:'15:00' });
    const cal = t.cal;
    const before = DS.unscheduled().some(function(x){return x.id==='t2';});
    const list = DS.D.calendars.find(function(c){return c.id===cal;});
    const oldHidden = list.hidden;
    list.hidden = true;
    const after = DS.unscheduled().some(function(x){return x.id==='t2';});
    /* the plan must still be a real plan, and the day must still show it */
    const stillPlanned = DS.activeAllocs(t).some(function(x){return x.id===a.id;});
    const visible = DS.allocsOn(DS.U.addD(DS.U.TODAY,2)).some(function(x){return x.alloc.id===a.id;});
    list.hidden = oldHidden;
    DS.persist();
    return { before:before, after:after, stillPlanned:stillPlanned, visible:visible, alloc:a && a.id };
  })()`);
  log('B12', J(b12));

  /* ---------- R22: two consecutive occurrences keep separate in-place "recently done" rows ---------- */
  const r22 = await E(`(function(){
    const t=DS.todo('t22'); t.occDone={}; DS.persist();
    const y = DS.U.addD(DS.U.TODAY,-1), z = DS.U.TODAY;
    DS.completeTodo('t22', y);
    DS.completeTodo('t22', z);
    const rec = (DS.state.recentDone||[]).filter(function(r){return r.id==='t22';}).map(function(r){return r.occ;});
    return { rec: rec, distinct: new Set(rec).size };
  })()`);
  log('R22', J(r22));
  await E(`DS.clearToasts(); (function(){const t=DS.todo('t22'); t.occDone={ [DS.U.TODAY]:true }; DS.persist(); DS.render(); return true;})()`);

  /* ---------- R06: occurrence detail shows only that occurrence's plans ---------- */
  const r06 = await E(`(function(){
    const t=DS.todo('t2'); t.occDone={}; t.allocs=[];
    const aMon = DS.addAlloc(t, { date: DS.U.addD(DS.U.TODAY,3), start:'09:00', end:'10:00', occDate:${JSON.stringify(MON)} });
    const aTue = DS.addAlloc(t, { date: DS.U.addD(DS.U.TODAY,4), start:'11:00', end:'12:00', occDate:${JSON.stringify(TUE)} });
    DS.persist();
    DS.openTodoDetail('t2', ${JSON.stringify(MON)}); DS.render();
    return { mon:aMon.id, tue:aTue.id };
  })()`);
  await step(320);
  const r06b = await E(`(function(){
    const pane = document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const rows = Array.from(pane.querySelectorAll('[data-alloc]')).map(function(x){return x.dataset.alloc;});
    return { rows: rows, onlyMon: rows.length===1 && rows[0]===${JSON.stringify(r06.mon)} };
  })()`);
  log('R06', J(r06b));
  await E(`DS.closeDetail()`); await step(200);

  /* ---------- B05: blank slot arrangement keeps the tapped slot ---------- */
  const b05 = await E(`(function(){
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=DS.U.addD(DS.U.TODAY,5); DS.state.planOpen=true; DS.persist(); DS.render();
    const slot = document.querySelector('[data-slot]');
    return { hasSlot: !!slot, slots: document.querySelectorAll('[data-slot]').length };
  })()`);
  log('B05 SETUP', J(b05));
  /* open the slot menu, pick the third action, then pick todo t8 */
  const b05a = await E(`(function(){
    const slots = Array.from(document.querySelectorAll('[data-slot]'));
    const s = slots.find(function(x){return x.dataset.slot==='10';}) || slots[9] || slots[0];
    s.click();
    const ov=document.querySelector('.ov');
    return { slot: s.dataset.slot, menu: !!ov };
  })()`);
  await step(300);
  log('B05 MENU', J(await overlayInfo().then ? await overlayInfo() : null));
  await E(`(function(){const ov=document.querySelector('.ov'); const b=ov.querySelector('[data-a="pick"]'); if(b)b.click(); return !!b;})()`);
  await step(300);
  const b05pick = await E(`(function(){
    const ov=document.querySelector('.ov'); if(!ov) return 'no-pick-overlay';
    const b = ov.querySelector('[data-pick="t8"]') || ov.querySelector('[data-pick]');
    if(!b) return 'no-rows';
    b.click(); return b.dataset.pick;
  })()`);
  await step(300);
  log('B05 WRITE', J(await E(`(function(){
    const t=DS.todo(${JSON.stringify(b05pick)}); const a=(t.allocs||[]).slice(-1)[0];
    return { pick:${JSON.stringify(b05pick)}, last: a && {date:a.date,start:a.start,end:a.end} };
  })()`)));
  await E(`(function(){DS.clearToasts(); return true;})()`);

  /* ---------- R31/R32: Mobile Planning uses the schedule picker + occurrence ---------- */
  await b.size(390, 844, true);
  await step(400);
  /* the desktop detail opened earlier is translated into the mobile stack by the
     S62 resize sync; leaving it returns to the workspace before exercising Mobile Planning */
  await E(`DS.getS().mobStack=[]; DS.getS().detail=null; DS.render();`);
  await step(400);
  const r31 = await E(`(function(){
    DS.state.view='calendar'; DS.state.mobTab='calendar'; DS.state.mCalView='plan';
    DS.render();
    const rows = document.querySelectorAll('[data-mplan]');
    return { rows: rows.length, html: rows.length ? rows[0].outerHTML.slice(0,200) : null, dbg: { mob: DS.isMobile(), view: DS.state.view, mobTab: DS.state.mobTab, overlay: !!DS.state.overlay, mode: DS._mode, detail: DS.state.detail && (DS.state.detail.kind+':'+DS.state.detail.id+':'+(DS.state.detail.trail||[]).length), hasCal: !!document.querySelector('.m-calbar'), body: document.body.innerText.slice(0,60) } };
  })()`);
  log('R31 SETUP', J(r31));
  /* open the Planning sheet from the weak row; a plain (non-slot) entry must not write 09:00-10:00 by itself */
  await E(`(function(){const w=document.querySelector('[data-mplan]'); if(w) w.click(); return !!document.querySelector('.mob');})()`);
  await step(350);
  const r31b = await E(`(function(){
    const sheet=document.querySelector('.mob')||document.querySelector('.ov');
    if(!sheet) return {open:false};
    const rows=Array.from(sheet.querySelectorAll('[data-pick]')).map(function(x){return x.dataset.pick;});
    return { open:true, rows: rows, sheetTitle:(sheet.querySelector('.mob-h b')||{}).textContent };
  })()`);
  log('R31/R32 SHEET', J(r31b));
  const r31c = await E(`(function(){
    const sheet=document.querySelector('.mob')||document.querySelector('.ov');
    const b=sheet.querySelector('[data-pick="t16"]') || sheet.querySelector('[data-pick]');
    if(!b) return 'no-row';
    b.click(); return b.dataset.pick;
  })()`);
  await step(400);
  const r31d = await E(`(function(){
    const ov=document.querySelector('.mob')||document.querySelector('.ov');
    return { pick:${JSON.stringify(r31c)}, sheet: ov ? ((ov.querySelector('.mob-h b')||ov.querySelector('.ov-h b')||{}).textContent) : null, occRows: ov ? Array.from(ov.querySelectorAll('[data-occpick]')).map(function(x){return x.dataset.occpick;}).slice(0,3) : [] };
  })()`);
  log('R31/R32 PICK', J(r31d));
  await E(`(function(){const s=document.querySelector('.mob')||document.querySelector('.ov'); const b=s&&(s.querySelector('[data-occpick="${MON}"]')||s.querySelector('[data-occpick]')); if(b) b.click(); return !!b;})()`);
  await step(400);
  const r31e = await E(`(function(){
    const ov=document.querySelector('.mob')||document.querySelector('.ov');
    const t=DS.todo('t16');
    return { overlay: ov ? ((ov.querySelector('.mob-h b')||ov.querySelector('.ov-h b')||{}).textContent) : null, allocs:(t.allocs||[]).map(function(a){return a.date+' '+a.start+'-'+a.end+':'+(a.occDate||'')}) };
  })()`);
  log('R31 SCHEDULE', J(r31e));
  await E(`(function(){const ov=document.querySelector('.mob')||document.querySelector('.ov'); const s=ov&&ov.querySelector('[data-s]'); if(!s) return false; s.value='14:00'; s.dispatchEvent(new Event('change',{bubbles:true})); const e=ov.querySelector('[data-e]'); e.value='15:00'; e.dispatchEvent(new Event('change',{bubbles:true})); return true;})()`);
  await step(250);
  log('R31 APPLY', await overlayBtn('[data-ok]'));
  await step(400);
  log('R31/R32 WRITTEN', J(await E(`(function(){
    const t=DS.todo('t16'); const a=(t.allocs||[]).slice(-1)[0];
    return { n:(t.allocs||[]).length, last: a && {date:a.date,start:a.start,end:a.end,occDate:a.occDate||null} };
  })()`)));
  /* Today row "安排" and Calendar Planning "+" both go through the same arrange entry:
     a repeating todo must ask its occurrence in both, and a plain todo must not */
  await b.size(1440, 900, false); await step(350);
  const entries = await E(`(function(){
    const out = {};
    /* Today's due row for a series carries no occurrence (its due is series-level),
       so "安排" must ask which occurrence (R07/B06); the Calendar Planning "+" is
       the same entry and must ask too; a plain todo opens the shared Schedule Picker.
       A known occurrence (Today timeline block, mobile timeline row, detail with a
       date) goes straight to the picker — proven by B14 / R32 / R07 above. */
    const t=DS.todo('t16'); t.allocs=[]; t.occDone={};
    t.repeat = { freq:'daily', interval:1, byWeekday:[], until:null, count:null };
    t.occStart = DS.U.TODAY; t.due = { hasTime:true, date:DS.U.TODAY, time:'23:00' };
    DS.persist();
    DS.state.view='today'; DS.state.detail=null; DS.render();
    const row=Array.from(document.querySelectorAll('[data-row]')).find(function(x){
      const tt=DS.todo(x.dataset.row)||{}; return !!tt.repeat;
    });
    const ar=row && row.querySelector('[data-arrange]');
    out.todayRow = row && row.dataset.row+'@'+(row.dataset.occ||'-');
    if(ar) ar.click();
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    out.todayAsk = !!ov && /哪一次/.test(ov.innerText);
    if(ov){ const c=ov.querySelector('[data-c]')||ov.querySelector('[data-x]'); if(c) c.click(); }
    /* Calendar Planning "+" has no occurrence context, so a repeating todo must ask */
    DS.state.view='calendar'; DS.state.calView='week'; DS.state.planOpen=true; DS.state.detail=null; DS.render();
    const plus=document.querySelector('[data-arrange="t16"]');
    out.calPlus=!!plus;
    if(plus) plus.click();
    const ov2=document.querySelector('.ov');
    out.calAsk=!!ov2 && /哪一次/.test(ov2.innerText);
    if(ov2){ const c=ov2.querySelector('[data-c]')||ov2.querySelector('[data-x]'); if(c) c.click(); }
    /* a plain todo never asks; it opens the same Schedule Picker */
    const p=DS.todo('t2'); p.repeat=null; p.allocs=[]; DS.persist();
    DS.state.view='calendar'; DS.state.calView='week'; DS.state.planOpen=true; DS.render();
    const plus2=document.querySelector('[data-arrange="t2"]');
    out.plainPlus=!!plus2;
    if(plus2) plus2.click();
    const ov3=document.querySelector('.ov');
    out.plainAsk= !!ov3 && /哪一次/.test(ov3.innerText);
    out.plainSchedule= !!ov3 && /计划执行时间/.test(ov3.innerText);
    if(ov3){ const c=ov3.querySelector('[data-c]')||ov3.querySelector('[data-x]'); if(c) c.click(); }
    return out;
  })()`);
  log('R07/R31 ENTRIES', J(entries));
  /* R07/R31 negative: a completed occurrence cannot be arranged from any entry */
  const doneBlock = await E(`(function(){
    const t=DS.todo('t4');
    const occ = DS.todoOccDates(t, DS.U.TODAY, DS.U.addD(DS.U.TODAY, 30))[0];
    t.occDone = t.occDone || {}; t.occDone[occ] = true; DS.persist();
    DS.state.view='calendar'; DS.state.calView='week'; DS.state.planOpen=true; DS.render();
    return { occ: occ };
  })()`);
  await E('DS.openTodoDetail("t4", ' + JSON.stringify(doneBlock.occ) + ')');
  await step(320);
  const doneBlock2 = await E(`(function(){
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const b=pane && pane.querySelector('[data-f="alloc"]');
    if(!b) return { noBtn:true };
    const n0=(DS.todo('t4').allocs||[]).length;
    b.click();
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    const toasts=Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;});
    if(ov){ const c=ov.querySelector('[data-c]')||ov.querySelector('[data-x]'); if(c) c.click(); }
    return { overlayOpened:!!ov, n0:n0, n1:(DS.todo('t4').allocs||[]).length, toast:toasts.slice(-1)[0] };
  })()`);
  log('R07 DONE BLOCKED', J(doneBlock2));
  await E(`DS.closeDetail()`); await step(200);
  /* B04/R32 mobile: a blank mobile slot asks the same questions as desktop —
     what to create or which todo, and then which occurrence */
  await b.size(390, 844, true); await step(400);
  await E(`(function(){
    DS.state.mobTab='calendar'; DS.state.mobCalView='day'; DS.state.browse=DS.U.TODAY; DS.state.mobStack=[]; DS.state.detail=null; DS.render();
    const t=DS.todo('t16'); t.allocs=[]; t.occDone={}; DS.persist(); DS.render();
    return true;
  })()`);
  await step(350);
  const b04m = await E(`(function(){
    const settle = document.querySelector('.m-drop') || document.querySelector('[data-mweak]') || document.querySelector('[data-mplan]');
    if(!settle) return { missing:true };
    settle.click();
    return { clicked: settle.className };
  })()`);
  log('B04 MOBILE MENU', J(b04m));
  await step(350);
  log('B04 MOBILE SHEET', J(await overlayInfo()));
  await E(`(function(){
    const ov=document.querySelector('.mob')||document.querySelector('.ov');
    const row=ov && ov.querySelector('[data-mplanrow="t16"], [data-planrow="t16"], [data-pick="t16"]');
    if(!row) return 'no-row';
    row.click(); return 'row';
  })()`);
  await step(350);
  log('B04 MOBILE OCC ASK', J(await overlayInfo()));
  const b04m2 = await E(`(function(){
    const ov=document.querySelector('.mob')||document.querySelector('.ov');
    const b=ov && ov.querySelector('[data-pick], [data-occpick]');
    if(!b) return 'no-occ-row';
    const v=b.dataset.pick || b.dataset.occpick;
    b.click(); return v;
  })()`);
  log('B04 MOBILE PICKED', J(b04m2));
  await step(300);
  const b04m3 = await E(`(function(){
    /* the slot context survives the occurrence question: the plan lands on the slot time */
    const ov=document.querySelector('.mob')||document.querySelector('.ov');
    const s=ov && ov.querySelector('[data-s]'); const e=ov && ov.querySelector('[data-e]');
    if(!s) return { overlay:(ov && ov.className), body: ov && ov.innerText.slice(0,160) };
    s.value='22:00'; s.dispatchEvent(new Event('change',{bubbles:true}));
    e.value='23:00'; e.dispatchEvent(new Event('change',{bubbles:true}));
    return { schedule:true };
  })()`);
  log('B04 MOBILE SCHEDULE', J(b04m3));
  await E(`(function(){const ov=document.querySelector('.mob')||document.querySelector('.ov'); const ok=ov&&ov.querySelector('[data-ok]'); if(ok) ok.click(); return !!ok;})()`);
  await step(400);
  log('B04 MOBILE WRITTEN', J(await E(`(function(){
    const t=DS.todo('t16'); const a=(t.allocs||[]).slice(-1)[0];
    return { n:(t.allocs||[]).length, last: a && {date:a.date,start:a.start,end:a.end,occDate:a.occDate||null} };
  })()`)));
  /* B05-mobile: a blank slot keeps its time through "挑选已有待办" and the occurrence question */
  const b05m = await E(`(function(){
    const t=DS.todo('t16'); t.allocs=[]; t.occDone={}; DS.persist();
    DS.state.mobTab='calendar'; DS.state.mobCalView='day'; DS.state.browse=DS.U.TODAY; DS.state.mobStack=[]; DS.render();
    const slot=document.querySelector('[data-mslot="22"]'); if(!slot) return { missing:true };
    slot.click(); return { clicked:22 };
  })()`);
  log('B05 MOBILE SLOT', J(b05m));
  await step(300);
  await E(`(function(){const ov=document.querySelector('.ov')||document.querySelector('.mob'); const b=ov&&ov.querySelector('[data-a="pick"]'); if(b) b.click(); return !!b;})()`);
  await step(350);
  await E(`(function(){const ov=document.querySelector('.mob')||document.querySelector('.ov'); const row=ov&&ov.querySelector('[data-mplanrow="t16"], [data-pick="t16"]'); if(row) row.click(); return !!row;})()`);
  await step(350);
  const b05m2 = await E(`(function(){
    const ov=document.querySelector('.mob')||document.querySelector('.ov');
    const b=ov&&(ov.querySelector('[data-pick],[data-occpick]'));
    if(!b) return { overlay: ov&&ov.className, body: ov&&ov.innerText.slice(0,120) };
    const v=b.dataset.pick||b.dataset.occpick;
    b.click(); return { picked:v };
  })()`);
  log('B05 MOBILE OCC', J(b05m2));
  await step(400);
  /* the tapped hour must be the written plan: no second time picker, no 09:00 default */
  const b05m3 = await E(`(function(){
    const t=DS.todo('t16'); const a=(t.allocs||[]).slice(-1)[0];
    const ov=document.querySelector('.ov')||document.querySelector('.mob');
    return { overlayOpen: !!ov, n:(t.allocs||[]).length, last: a && {date:a.date,start:a.start,end:a.end,occDate:a.occDate||null} };
  })()`);
  log('B05 MOBILE WRITTEN', J(b05m3));

  await b.size(1440, 900, false); await step(300);
  /* the mobile timeline row must open the same occurrence detail as desktop */
  const r32m = await E(`(function(){
    DS.state.mobTab='today'; DS.state.mobStack=[]; DS.state.browse=DS.U.TODAY;
    const t=DS.todo('t16'); const a=(t.allocs||[]).slice(-1)[0];
    if (a) { a.date=DS.U.TODAY; a.endDate=null; }
    DS.persist(); DS.render();
    const row=Array.from(document.querySelectorAll('[data-td="t16"]')).find(function(x){return x.className.indexOf('m-tl-row')>=0 && x.className.indexOf('due')<0;});
    if(!row) return { missing:true, rows:Array.from(document.querySelectorAll('[data-td="t16"]')).map(function(x){return x.className;}) };
    row.click();
    const top=DS.state.mobStack[DS.state.mobStack.length-1];
    return { occAttr: row.dataset.occ, top: top && top.kind+':'+top.id+':'+(top.date||'null') };
  })()`);
  log('R32/R14 MOBILE BLOCK', J(r32m));
  await E(`(function(){ while(DS.state.mobStack.length) DS.popMobile(); DS.state.mobTab='todo'; DS.render(); return true; })()`);
  await step(250);
  await E(`DS.clearToasts();`);
  await b.size(1440, 900, false);

  /* ---------- R26: dragging the second segment of a cross-day event is refused ---------- */
  await E(`(function(){
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse='2026-11-30'; DS.state.planOpen=false;
    const e = DS.ev('x3') || { id:'x3', title:'跨夜', cal:'personal', start:'2026-11-29T23:00', end:'2026-11-30T01:00', allDay:false, repeat:null, reminders:[], exdates:[], tags:[], attach:[] };
    if(!DS.ev('x3')) DS.D.events.push(e);
    DS.persist(); DS.render(); return true;
  })()`);
  await step(300);
  const r26 = await E(`(function(){
    const blk = document.querySelector('[data-drag-ev][data-ev="x3"]');
    const col = document.querySelector('[data-gday="2026-11-30"]') || document.querySelector('[data-gday]');
    if(!blk) return { missingBlock:true };
    const dt = new DataTransfer();
    blk.dispatchEvent(new DragEvent('dragstart',{bubbles:true,dataTransfer:dt}));
    const r = col.getBoundingClientRect();
    col.dispatchEvent(new DragEvent('drop',{bubbles:true,dataTransfer:dt,clientY:r.top+600,clientX:r.left+30}));
    const e = DS.ev('x3');
    return { raw: dt.getData('text/plain'), start: e.start, end: e.end, toast: Array.from(document.querySelectorAll('.toast .msg')).slice(-1).map(function(x){return x.textContent;})[0] };
  })()`);
  log('R26', J(r26));

  /* ---------- B17: an older missed occurrence is counted, not truncated ---------- */
  await E(`(function(){
    const t=DS.todo('t4'); /* daily, occStart -14, done up to -2 */
    t.occDone = {}; t.occStart = DS.U.addD(DS.U.TODAY,-40);
    for (let i=40;i>=1;i--) { if(i!==3 && i!==25) t.occDone[DS.U.addD(DS.U.TODAY,-i)] = true; }
    DS.persist(); DS.render(); return true;
  })()`);
  const b17 = await E(`(function(){
    const m = DS.missedOccurrences().find(function(x){return x.todo.id==='t4';});
    return { occStart: DS.todo('t4').occStart, missed: m && m.missed, first: m && m.dates[0], last: m && m.date };
  })()`);
  log('B17', J(b17));

  /* ---------- R10: series start edit resyncs occStart through the real picker ---------- */
  await E(`(function(){ DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=DS.U.TODAY; const e=DS.ev('e5'); e.start=DS.U.TODAY+'T17:30'; e.end=DS.U.TODAY+'T18:00'; e.occStart=DS.U.TODAY; DS.persist(); DS.render(); DS.openEventDetail('e5'); return true; })()`);
  await step(320);
  await E(`(function(){const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]'); const b=pane.querySelector('[data-f="time"]'); b.click(); return true;})()`);
  await step(300);
  const r10 = await E(`(function(){
    const ov=document.querySelector('.ov');
    const chipStart=ov.querySelector('[data-which="start"]');
    chipStart.click();
    const dateBtn = ov.querySelector('[data-d="'+DS.U.addD(DS.U.TODAY,3)+'"]');
    if(!dateBtn) return { noDate:true };
    dateBtn.click();
    return { moved:true };
  })()`);
  await step(300);
  const r10b = await E(`(function(){
    const ov=document.querySelector('.ov');
    const s=ov.querySelector('[data-s]'); s.value='09:00'; s.dispatchEvent(new Event('change',{bubbles:true}));
    const e=ov.querySelector('[data-e]'); e.value='10:00'; e.dispatchEvent(new Event('change',{bubbles:true}));
    return true;
  })()`);
  await step(250);
  log('R10 APPLY', await overlayBtn('[data-ok]'));
  await step(350);
  const r10c = await E(`(function(){
    const e=DS.ev('e5');
    return { start:e.start, occStart:e.occStart, label:DS.repLabel(e.repeat), sameDate: e.start.slice(0,10)===e.occStart };
  })()`);
  log('R10 RESULT', J(r10c));
  /* the following instance keeps its 1h */
  const r10d = await E(`(function(){
    const e=DS.ev('e5');
    const nextOcc = DS.todoOccDates ? DS.todoOccDates({repeat:e.repeat, occStart:e.occStart}, DS.U.addD(e.occStart,1), DS.U.addD(e.occStart,21))[0] : null;
    const seg = nextOcc && DS.eventSegment(e, nextOcc);
    return { nextOcc: nextOcc, seg: seg && (seg.startMin/60)+'h-'+(seg.endMin/60)+'h' };
  })()`);
  log('R10 NEXT', J(r10d));
  await E(`(function(){const e=DS.ev('e5'); DS.clearToasts(); return true;})()`);

  /* ---------- R11: turning repeat off on a series with history ---------- */
  const r11 = await E(`(function(){
    const t=DS.todo('t4'); t.occDone={}; t.occStart=DS.U.addD(DS.U.TODAY,-10);
    for(let i=10;i>=1;i--) t.occDone[DS.U.addD(DS.U.TODAY,-i)]=true;
    DS.persist(); DS.state.view='todo'; DS.state.browse=DS.U.TODAY; DS.openTodoDetail('t4'); DS.render();
    return { history: Object.keys(t.occDone).length };
  })()`);
  await step(320);
  await E(`(function(){const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]'); pane.querySelector('[data-f="repeat"]').click(); return true;})()`);
  await step(300);
  await E(`(function(){const ov=document.querySelector('.ov'); ov.querySelector('[data-r="none"]').click(); return true;})()`);
  await step(200);
  await E(`(function(){const ov=document.querySelector('.ov'); ov.querySelector('[data-ok]').click(); return true;})()`);
  await step(300);
  const r11b = await E(`(function(){
    const ov=document.querySelector('.ov');
    return { confirmOpen: !!ov, confirmText: ov ? ov.innerText.slice(0,240) : null, repeat: !!DS.todo('t4').repeat };
  })()`);
  log('R11 CONFIRM', J(r11b));
  await overlayBtn('[data-ok]');
  await step(350);
  log('R11 RESULT', J(await E(`(function(){const t=DS.todo('t4'); return { repeat:!!t.repeat, occDone: Object.keys(t.occDone||{}).length, archived: Object.keys(t.archivedOccDone||{}).length };})()`)));
  await E(`DS.closeDetail && DS.closeDetail(); DS.clearToasts();`);

  log('ERRORS', JSON.stringify(b.logs.filter((l) => l.level === 'exception' || l.level === 'error').slice(0, 5)));
};

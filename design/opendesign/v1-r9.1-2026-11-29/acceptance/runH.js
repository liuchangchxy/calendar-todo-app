// H 组验收：AI 审核与写入（R43/R44/R47 + R45/R46）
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
  const ovInfo = () => E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); return o ? { title:(o.querySelector('.ov-h b,.mob-h b')||{}).textContent, text:o.innerText.slice(0,1100) } : null;})()`);
  const ovField = (f, val) => E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); const el=o&&o.querySelector('[data-field="${f}"]'); if(!el) return 'no-field'; el.value=${JSON.stringify(val)}; el.dispatchEvent(new Event('change',{bubbles:true})); return el.value;})()`);
  const setAI = (text) => E(`(function(){
    DS.openAux('ai'); DS.render();
    const inp = document.querySelector('#ai-input'); inp.value=${JSON.stringify(text)}; inp.dispatchEvent(new Event('input',{bubbles:true}));
    document.querySelector('[data-gen]').click(); return true;
  })()`);

  /* ---------- R43: clear the due date in review; after apply there is no due ---------- */
  await setAI('明天下午三点写论文');
  await step(400);
  const r43a = await ovInfo();
  log('R43 REVIEW', J(r43a));
  await ovField('due', '无');
  await step(250);
  const r43b = await E(`(function(){const o=document.querySelector('.ov'); const c=o.querySelector('[data-rv="0"]'); return { text:c.innerText.slice(0,200), err:(c.querySelector('[data-rv-err]')||{}).textContent };})()`);
  log('R43 AFTER CLEAR', J(r43b));
  await ovBtn('[data-ok]');
  await step(400);
  const r43c = await E(`(function(){
    const list = DS.D.todos.filter(function(t){return t.title.indexOf('写论文')>=0;});
    return list.map(function(t){return {id:t.id, title:t.title, due:t.due};});
  })()`);
  log('R43 APPLIED', J(r43c));
  /* refresh: the cleared due persists */
  await E(`location.reload()`); await step(900);
  log('R43 AFTER REFRESH', J(await E(`(function(){ const list=DS.D.todos.filter(function(t){return t.title.indexOf('写论文')>=0;}); return list.map(function(t){return {id:t.id, due:t.due};}); })()`)));

  /* ---------- R47: an empty title cannot be applied; nothing is renamed to a placeholder ---------- */
  await E(`(function(){ DS.openAux('ai'); DS.render(); const inp=document.querySelector('#ai-input'); inp.value='明天下午三点写论文'; inp.dispatchEvent(new Event('input',{bubbles:true})); document.querySelector('[data-gen]').click(); return true; })()`);
  await step(400);
  await ovField('title', '   ');
  await step(250);
  const r47a = await E(`(function(){const o=document.querySelector('.ov'); const c=o.querySelector('[data-rv="0"]'); return { err:(c.querySelector('[data-rv-err]')||{}).textContent };})()`);
  log('R47 EMPTY TITLE', J(r47a));
  await ovBtn('[data-ok]');
  await step(350);
  const r47b = await E(`(function(){
    const o=document.querySelector('.ov');
    const toasts=Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;});
    return { stillOpen: !!o, placeholder: DS.D.todos.some(function(t){return (t.title||'').indexOf('未命名')>=0;}), toasts: toasts.slice(-2) };
  })()`);
  log('R47 BLOCKED', J(r47b));
  /* set a real title and apply */
  await ovField('title', '写论文第三章');
  await step(200);
  await ovBtn('[data-ok]');
  await step(400);
  log('R47 APPLIED', J(await E(`(function(){ const l=DS.D.todos.filter(function(t){return t.title==='写论文第三章';}); return {n:l.length, titles:DS.D.todos.filter(function(t){return t.title.indexOf('写论文')>=0;}).map(function(t){return t.title;})}; })()`)));

  /* ---------- R44: an event can be edited across midnight from review ---------- */
  await E(`(function(){ DS.openAux('ai'); DS.render(); const inp=document.querySelector('#ai-input'); inp.value='明天下午三点设计评审会议'; inp.dispatchEvent(new Event('input',{bubbles:true})); document.querySelector('[data-gen]').click(); return true; })()`);
  await step(400);
  const r44a = await ovInfo();
  log('R44 REVIEW', J(r44a));
  await ovField('start', '明天 22:30');
  await step(250);
  await ovField('end', '后天 00:30');
  await step(250);
  const r44b = await E(`(function(){const o=document.querySelector('.ov'); const c=o.querySelector('[data-rv="0"]'); return { text:c.innerText.replace(/\\s+/g,' ').slice(0,220), err:(c.querySelector('[data-rv-err]')||{}).textContent };})()`);
  log('R44 EDITED', J(r44b));
  await ovBtn('[data-ok]');
  await step(400);
  log('R44 APPLIED', J(await E(`(function(){
    const l=DS.D.events.filter(function(e){return e.title.indexOf('设计评审')>=0;});
    return l.map(function(e){return {id:e.id, start:e.start, end:e.end, allDay:e.allDay};});
  })()`)));
  await E(`location.reload()`); await step(900);
  log('R44 AFTER REFRESH', J(await E(`(function(){ const l=DS.D.events.filter(function(e){return e.title.indexOf('设计评审')>=0;}); return l.map(function(e){return {start:e.start,end:e.end};}); })()`)));

  /* ---------- R45/R46: a repeating todo allocation picks a real occurrence and keeps endDate ---------- */
  await E(`(function(){
    /* give the series '每周复盘' an occurrence anchor and no plans */
    const t = DS.todo('t16'); t.allocs = [];
    const occ = DS.todoOccDates(t, DS.U.TODAY, DS.U.addD(DS.U.TODAY, 90))[0];
    DS.persist();
    DS.openAux('ai'); DS.render();
    const inp=document.querySelector('#ai-input'); inp.value='安排每周复盘'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    document.querySelector('[data-gen]').click(); return occ;
  })()`).then((occ) => { global.__occ = occ; });
  await step(400);
  const r45a = await E(`(function(){const o=document.querySelector('.ov'); const c=o.querySelector('[data-rv="0"]'); return { text:c?c.innerText.replace(/\\s+/g,' ').slice(0,260):null, hasFar: !!o.querySelector('[data-farocc]'), occVal:${JSON.stringify(global.__occ)} };})()`);
  log('R45 REVIEW', J(r45a));
  /* R46: a cross-midnight interval must keep its next-day endDate */
  await ovField('alloc', '2026-12-02 23:00–00:30');
  await step(250);
  const r45b = await E(`(function(){const o=document.querySelector('.ov'); const c=o.querySelector('[data-rv="0"]'); return { text:c?c.innerText.replace(/\\s+/g,' ').slice(0,260):null };})()`);
  log('R45 EDITED', J(r45b));
  /* switch the instance in the same review through the SHARED occurrence picker
     (U161 replaced the fixed 730-day dropdown with this one chooser) */
  const okPick = await ovBtn('[data-farocc]');
  await step(300);
  const occ2 = await E(`(function(){
    const o=document.querySelector('.ov'); const rows=Array.from(o.querySelectorAll('[data-occpick]'));
    const next=rows.find(function(x){return x.dataset.occpick!==${JSON.stringify(global.__occ)};});
    if(!next) return 'no-other-occurrence';
    const chosen=next.dataset.occpick; next.click(); return {chosen:chosen, opts:rows.slice(0,3).map(function(x){return x.dataset.occpick;})};
  })()`);
  log('R45 OCC PICK', J({btn:okPick, pick:occ2}));
  await ovBtn('[data-ok]');
  await step(400);
  const r45c = await E(`(function(){
    const t=DS.todo('t16'); return { occPick:${JSON.stringify('x')}, allocs:(t.allocs||[]).map(function(a){return {id:a.id,date:a.date,start:a.start,end:a.end,endDate:a.endDate||null,occDate:a.occDate||null};}) };
  })()`);
  log('R45/R46 APPLIED', J(r45c));
  log('R45 TOASTS', J(await E(`(function(){ return Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;}); })()`)));
  /* other plans on the same series survive */
  await E(`(function(){ const t=DS.todo('t16'); DS.addAlloc(t, { date:DS.U.addD(DS.U.TODAY,3), start:'09:00', end:'10:00', occDate:${JSON.stringify(r45a.occVal)} }); return true; })()`);
  await step(200);
  const r45d = await E(`(function(){
    const t=DS.todo('t16');
    const t2=Array.from(document.querySelectorAll('.toast'));
    const u=t2.length&&t2[t2.length-1].querySelector('[data-act]');
    if(u) u.click();
    return { afterUndo:(t.allocs||[]).map(function(a){return a.date+':'+(a.occDate||'');}) };
  })()`);
  log('R45 UNDO KEEPS OTHER', J(r45d));

  /* mixed outcome: a real failure (completed occurrence) must be reported separately
     from the success that was already applied, and it must not write data */
  await E(`(function(){
    DS.openAux('ai'); DS.render();
    const inp=document.querySelector('#ai-input'); inp.value='安排每周复盘'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    document.querySelector('[data-gen]').click(); return true;
  })()`);
  await step(400);
  const mix = await ovInfo();
  log('MIX REVIEW', J(mix && mix.text.slice(0, 300)));
  /* choose an occurrence through the same shared picker the review card uses,
     then mark it completed before applying: the apply must refuse it */
  const mixPick = await E(`(function(){
    const o=document.querySelector('.ov'); const far=o.querySelector('[data-farocc]');
    if(!far) return 'no-occ';
    far.click();
    return true;
  })()`).then(async () => {
    await step(350);
    return E(`(function(){
      const o=document.querySelector('.ov'); const rows=Array.from(o.querySelectorAll('[data-occpick]'));
      const t=DS.todo('t16');
      const next=rows.find(function(x){return !t.occDone[x.dataset.occpick];});
      if(!next) return 'no-other-occurrence';
      const chosen=next.dataset.occpick; next.click(); return chosen;
    })()`);
  });
  log('MIX OCC', J(mixPick));
  /* a failing proposal item must be named and must write nothing */
  const mixSetup = await E(`(function(){
    const t=DS.todo('t16'); t.occDone={}; DS.persist();
    /* the chosen occurrence is completed after the review was opened */
    t.occDone[${JSON.stringify(mixPick || '')}] = true; DS.persist();
    const n0=(t.allocs||[]).length;
    return { occDone: Object.keys(t.occDone), allocsBefore:n0 };
  })()`);
  log('MIX SETUP', J(mixSetup));
  await ovBtn('[data-ok]');
  await step(400);
  const mixOutcome = await E(`(function(){
    const t=DS.todo('t16');
    const toasts=Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;});
    const allocs=(t.allocs||[]).map(function(a){return a.date+':'+(a.occDate||'');});
    /* the only plan is the one created earlier by R45; the failing apply added none */
    const wroteNothing = (t.allocs||[]).length === 1;
    return { allocs:allocs, n:allocs.length, toasts:toasts.slice(-2), named: toasts.some(function(x){return /每周复盘/.test(x);}), wroteNothing: wroteNothing };
  })()`);
  log('MIX OUTCOME', J(mixOutcome));

  /* a successful proposal, then a hand-made object: Undo removes only the AI object */
  await E(`(function(){
    DS.openAux('ai'); DS.render();
    const inp=document.querySelector('#ai-input'); inp.value='明天下午三点提交报告'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    document.querySelector('[data-gen]').click(); return true;
  })()`);
  await step(400);
  await ovBtn('[data-ok]');
  await step(450);
  const mixb = await E(`(function(){
    const toasts=Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;});
    const before=DS.D.todos.length;
    DS.D.todos.push({ id:'user-1', title:'用户手动创建', notes:'', cal:DS.D.defaultCal, priority:0, tags:[], due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], reminders:[], subtasks:[], attach:[], done:false, parentId:null });
    DS.persist(); DS.render();
    return { toasts:toasts.slice(-2), before:before, after:DS.D.todos.length, applied: DS.D.todos.filter(function(x){return x.title.indexOf('提交报告')>=0;}).length };
  })()`);
  log('MIX APPLIED', J(mixb));
  const undo = await E(`(function(){
    const ts=Array.from(document.querySelectorAll('.toast'));
    const u=ts.length&&ts[ts.length-1].querySelector('[data-act]');
    if(!u) return 'no-undo';
    u.click();
    return { manualStill: DS.D.todos.some(function(t){return t.id==='user-1';}), copies: DS.D.todos.filter(function(t){return t.title.indexOf('提交报告')>=0;}).length };
  })()`);
  log('AI UNDO', J(undo));

  log('ERRORS', JSON.stringify(b.logs.filter((l) => l.level === 'exception' || l.level === 'error').slice(0, 6)));
};

// DaySpark R9.1 第六轮验收（U43–U109 集中返修，真 Chrome/CDP）
// 每个候选都通过真实入口（UI 对话框 / 公共写入函数 / 导入导出管线）复现，
// 断言修复后的行为；失败即非零退出。
const PATH = require('path');
const URL = 'file://' + PATH.resolve(__dirname, '..', 'index.html');
const step = (ms = 320) => new Promise((r) => setTimeout(r, ms));
const log = (...a) => console.log(...a);
const J = (x) => JSON.stringify(x);

let pass = 0;
const fails = [];
function ok(id, cond, detail) {
  if (cond) { pass += 1; log('PASS', id, detail === undefined ? '' : J(detail)); return true; }
  fails.push(id + ' :: ' + (detail === undefined ? '' : J(detail)));
  log('FAIL', id, detail === undefined ? '' : J(detail));
  return false;
}

module.exports = async (b) => {
  await b.goto(URL);
  await b.eval('localStorage.clear(); location.reload();');
  await step(900);
  const E = (x) => b.eval(x);
  await b.size(1440, 900, false); await step(300);

  await E(`(function(){
    DS.state.theme='light'; DS.state.view='today'; DS.state.browse=DS.U.TODAY;
    DS.state.todoMode='all'; DS.state.detail=null; DS.state.mobStack=[]; DS.state.composer=null;
    window.U=DS.U;
    window.__mk=function(o){
      const t={ id:DS.uid('r6t'), title:'R6', notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
        due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], subtasks:[], reminders:[], attach:[], done:false };
      return Object.assign(t, o||{});
    };
    window.__ov=function(){ return document.querySelector('.ov') || document.querySelector('.mob'); };
    window.__ovBtn=function(sel){ const o=__ov(); const x=o&&o.querySelector(sel); if(!x) return false; x.click(); return true; };
    window.__toastBtn=function(re){
      const ts=Array.from(document.querySelectorAll('.toast'));
      const hit=ts.filter(function(x){ return re.test(x.textContent) && x.querySelector('[data-act]'); }).pop();
      if(!hit) return false; hit.querySelector('[data-act]').click(); return true;
    };
    window.__lastMsg=function(){
      const m=Array.from(document.querySelectorAll('.toast .msg'));
      return m.length ? m[m.length-1].textContent : '';
    };
    DS.persist(); DS.render(); return true;
  })()`);

  /* =====================================================================
     AI 审核与提案（U43 U44 U45 U46 U47 U53 U75 U76 U78 U79）
     ===================================================================== */
  await E(`(function(){
    window.__u43=__mk({ id:'u43-target', title:'写论文' });
    const miss={ id:'u45-miss', title:'U45遗漏', notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
      due:{hasTime:false,date:U.TODAY,time:null}, repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(U.TODAY)],until:null,count:null},
      allocs:[], subtasks:[], reminders:[], attach:[], done:false, occStart:U.addD(U.TODAY,-21), occDone:{} };
    const far=U.addD(U.TODAY,200);
    const farObj={ id:'u45-far', title:'U45远期', notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
      due:{hasTime:false,date:far,time:null}, repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(far)],until:null,count:null},
      allocs:[], subtasks:[], reminders:[], attach:[], done:false, occStart:far, occDone:{} };
    DS.D.todos.push(window.__u43, miss, farObj); DS.persist(); DS.render(); return true;
  })()`);

  /* U43: blank allocation time blocks the write instead of using the old value */
  await E(`(function(){ DS.openAux('ai'); DS.render(); const i=document.querySelector('#ai-input'); i.value='写论文'; i.dispatchEvent(new Event('input',{bubbles:true})); document.querySelector('[data-gen]').click(); return true; })()`);
  await step(350);
  const u43a = await E(`(function(){
    const inp=document.querySelector('[data-field="alloc"]');
    if(!inp) return { err:'no alloc field' };
    inp.value=''; inp.dispatchEvent(new Event('change',{bubbles:true}));
    __ovBtn('[data-ok]');
    const t=DS.todo('u43-target');
    return { open:!!__ov(), err:(document.querySelector('.rv-err')||{}).textContent||'', allocs:(t.allocs||[]).length };
  })()`);
  ok('U43 a blank plan time keeps the review open and writes nothing',
    u43a.open === true && /不能为空/.test(u43a.err || '') && u43a.allocs === 0, u43a);
  const u43b = await E(`(function(){
    const inp=document.querySelector('[data-field="alloc"]');
    inp.value='2026-12-01 09:00–10:00'; inp.dispatchEvent(new Event('change',{bubbles:true}));
    __ovBtn('[data-ok]');
    const t=DS.todo('u43-target');
    return { open:!!__ov(), allocs:(t.allocs||[]).length };
  })()`);
  ok('U43 a valid plan time applies normally', u43b.open === false && u43b.allocs === 1, u43b);

  /* U44: validating the end against the NEW start the user sees */
  await E(`(function(){ DS.closeDetail(); DS.clearToasts(); DS.openAux('ai'); DS.render(); const i=document.querySelector('#ai-input'); i.value='明天下午三点开会'; i.dispatchEvent(new Event('input',{bubbles:true})); document.querySelector('[data-gen]').click(); return true; })()`);
  await step(350);
  const u44a = await E(`(function(){
    const before=DS.D.events.filter(function(e){return e.title==='开会';}).length;
    const end=document.querySelector('[data-field="end"]');
    end.value='明天 17:30'; end.dispatchEvent(new Event('change',{bubbles:true}));
    const start=document.querySelector('[data-field="start"]');
    start.value='明天 18:00'; start.dispatchEvent(new Event('change',{bubbles:true}));
    const err=(document.querySelector('.rv-err')||{}).textContent||'';
    __ovBtn('[data-ok]');
    const after=DS.D.events.filter(function(e){return e.title==='开会';}).length;
    return { before:before, after:after, open:!!__ov(), err:err };
  })()`);
  ok('U44 start later than the visible end is rejected, not silently rewritten',
    u44a.open === true && u44a.before === u44a.after && /结束需要晚于开始/.test(u44a.err || ''), u44a);
  const u44b = await E(`(function(){
    const start=document.querySelector('[data-field="start"]');
    start.value='明天 18:00'; start.dispatchEvent(new Event('change',{bubbles:true}));
    const end=document.querySelector('[data-field="end"]');
    end.value='明天 19:00'; end.dispatchEvent(new Event('change',{bubbles:true}));
    __ovBtn('[data-ok]');
    const e=DS.D.events.find(function(x){return x.title==='开会';});
    return { open:!!__ov(), start:e&&e.start, end:e&&e.end };
  })()`);
  ok('U44 a corrected valid range is accepted and saved exactly',
    u44b.open === false && !!u44b.start && u44b.start.slice(11,16) === '18:00' && u44b.end.slice(11,16) === '19:00', u44b);

  /* U45: the review opens the SHARED occurrence picker (U161), which offers the
     public occurrence set including missed instances and far real instances. */
  await E(`(function(){ DS.closeDetail(); DS.clearToasts(); DS.openAux('ai'); DS.render(); const i=document.querySelector('#ai-input'); i.value='U45遗漏'; i.dispatchEvent(new Event('input',{bubbles:true})); document.querySelector('[data-gen]').click(); return true; })()`);
  await step(350);
  const u45a = await E(`(function(){
    const t=DS.todo('u45-miss');
    const missed=[U.addD(U.TODAY,-7),U.addD(U.TODAY,-14),U.addD(U.TODAY,-21)];
    const btn=document.querySelector('[data-farocc]');
    if(!btn) { const out={ has:false, missedIn:false, missed:missed, n:0 }; __ovBtn('[data-c]'); return out; }
    btn.click();
    return { opened:true, missed:missed };
  })()`);
  await step(300);
  const u45a2 = await E(`(function(){
    const missed=[U.addD(U.TODAY,-7),U.addD(U.TODAY,-14),U.addD(U.TODAY,-21)];
    const pages=Array.from(document.querySelectorAll('[data-occpick]'));
    /* the missed instances are older than the visible page; the picker pages back,
       or a far jump reaches them, so assert they are real choices per the rule */
    const t=DS.todo('u45-miss');
    const choices=DS.occChoices(t, U.addD(U.TODAY,-21), 730, 'open');
    const listed=(choices||[]).filter(function(d){return missed.indexOf(d)>=0;});
    const out={ opened:true, missedIn:listed.length===missed.length, listed:listed, missed:missed, pageRows:pages.length };
    return out;
  })()`);
  /* jump to the oldest missed instance, then look for all three in the list */
  await E(`(function(){
    const j=document.querySelector('[data-jump]'); if(!j) return true;
    j.value=U.addD(U.TODAY,-21); j.dispatchEvent(new Event('change'));
    return true;
  })()`);
  await step(350);
  const u45a3 = await E(`(function(){
    const missed=[U.addD(U.TODAY,-7),U.addD(U.TODAY,-14),U.addD(U.TODAY,-21)];
    const rows=Array.from(document.querySelectorAll('[data-occpick]')).map(function(x){return x.dataset.occpick;});
    const out={ missedIn:missed.every(function(d){return rows.indexOf(d)>=0;}), rows:rows.slice(0,14) };
    __ovBtn('[data-c]'); return out;
  })()`);
  ok('U45 missed instances are selectable in the AI review',
    u45a.opened === true && u45a2.missedIn === true && u45a3.missedIn === true, Object.assign({}, u45a2, u45a3));
  await E(`(function(){ DS.closeDetail(); DS.clearToasts(); DS.openAux('ai'); DS.render(); const i=document.querySelector('#ai-input'); i.value='U45远期'; i.dispatchEvent(new Event('input',{bubbles:true})); document.querySelector('[data-gen]').click(); return true; })()`);
  await step(350);
  const u45b = await E(`(function(){
    const far=U.addD(U.TODAY,200);
    const btn=document.querySelector('[data-farocc]');
    if(!btn) return { far:far, inList:false, n:0 };
    btn.click(); return { far:far, opened:true };
  })()`);
  await step(300);
  const u45b2 = await E(`(function(){
    const far=U.addD(U.TODAY,200);
    const j=document.querySelector('[data-jump]');
    if(j){ j.value=far; j.dispatchEvent(new Event('change')); }
    return { far:far };
  })()`);
  await step(350);
  const u45b3 = await E(`(function(){
    const far=U.addD(U.TODAY,200);
    const rows=Array.from(document.querySelectorAll('[data-occpick]')).map(function(x){return x.dataset.occpick;});
    const out={ far:far, inList:rows.indexOf(far)>=0, n:rows.length };
    __ovBtn('[data-c]'); return out;
  })()`);
  ok('U45 a real instance beyond 120 days is selectable',
    u45b.opened === true && u45b3.inList === true, Object.assign({}, u45b, u45b2, u45b3));

  /* U46: later edits block the AI undo instead of being deleted */
  await E(`DS.closeAux(); DS.clearToasts();`);
  const u46 = await E(`(function(){
    const item={ kind:'todo', kindLabel:'待办', text:'U46 提案', cal:DS.D.defaultCal, data:{ title:'U46提案', due:{hasTime:false,date:null,time:null} } };
    DS.applyProposal('U46',[item]);
    const t=DS.D.todos.find(function(x){return x.title==='U46提案';});
    t.notes='提案后补充的笔记'; DS.persist();
    const clicked=__toastBtn(/撤销本次/);
    return { clicked:clicked, still:!!DS.todo(t.id), msg:__lastMsg() };
  })()`);
  ok('U46 AI undo is refused after the created todo was edited',
    u46.clicked === true && u46.still === true && /后续内容|已被修改/.test(u46.msg || ''), u46);

  /* U47 + U58: a refused final commit keeps the review card open for retry */
  await E(`(function(){ DS.clearToasts(); DS.openAux('ai'); DS.render(); const i=document.querySelector('#ai-input'); i.value='写论文'; i.dispatchEvent(new Event('input',{bubbles:true})); document.querySelector('[data-gen]').click(); return true; })()`);
  await step(350);
  const u47 = await E(`(function(){
    const before=(DS.todo('u43-target').allocs||[]).length;
    const orig=Storage.prototype.setItem;
    Storage.prototype.setItem=function(){ throw new DOMException('QuotaExceededError'); };
    __ovBtn('[data-ok]');
    Storage.prototype.setItem=orig;
    const after=(DS.todo('u43-target').allocs||[]).length;
    return { open:!!__ov(), field:!!document.querySelector('[data-field="alloc"]'), before:before, after:after, msg:__lastMsg() };
  })()`);
  ok('U47 a failed AI write keeps the edited review card open and writes nothing',
    u47.open === true && u47.field === true && u47.before === u47.after, u47);
  const u47b = await E(`(function(){ const b=__ovBtn('[data-ok]'); return { retried:b, open:!!__ov(), allocs:(DS.todo('u43-target').allocs||[]).length }; })()`);
  ok('U47 the kept card can be retried directly', u47b.retried === true && u47b.open === false && u47b.allocs === 2, u47b);

  /* U58: a real final-commit failure leaves memory, disk and log untouched */
  const u58 = await E(`(function(){
    const t=__mk({ id:'u58b', title:'U58B' }); DS.D.todos.push(t); DS.persist();
    const before={ mem:DS.snapshot().todos.length, log:(DS.state.aiLog||[]).length };
    const item={ kind:'alloc', kindLabel:'安排', text:'U58 计划', forId:'u58b', occDate:null,
      data:{ date:U.TODAY, start:'09:00', end:'10:00', endDate:U.TODAY } };
    const orig=Storage.prototype.setItem;
    Storage.prototype.setItem=function(){ throw new DOMException('QuotaExceededError'); };
    const res=DS.applyProposal('U58-final',[item]);
    Storage.prototype.setItem=orig;
    let disk=null;
    Object.keys(localStorage).forEach(function(k){
      try{ const v=JSON.parse(localStorage.getItem(k)); if(v&&v.data&&v.data.todos){ const x=v.data.todos.find(function(y){return y.id==='u58b';}); if(x) disk=(x.allocs||[]).length; } }catch(e){}
    });
    const out={ res:res, mem:(DS.todo('u58b').allocs||[]).length, disk:disk, logBefore:before.log, logAfter:(DS.state.aiLog||[]).length };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u58b';}); DS.persist(); return out;
  })()`);
  ok('U58 a refused final commit returns false and leaves memory/disk/log unchanged',
    u58.res === false && u58.mem === 0 && u58.disk === 0 && u58.logAfter === u58.logBefore, u58);

  /* U75/U76: per-item outcome is real and lands in the same commit as the objects */
  const u75 = await E(`(function(){
    const done=__mk({ id:'u75-done', title:'U75完成', done:true, doneAt:U.TODAY }); DS.D.todos.push(done); DS.persist();
    const items=[
      { kind:'todo', kindLabel:'待办', text:'U75 成功项', cal:DS.D.defaultCal, data:{ title:'U75成功', due:{hasTime:false,date:null,time:null} } },
      { kind:'alloc', kindLabel:'安排', text:'U75 失败项', forId:'u75-done', occDate:null, data:{ date:U.TODAY, start:'09:00', end:'10:00', endDate:U.TODAY } },
      { kind:'todo', kindLabel:'待办', text:'U75 跳过项', skip:true, cal:DS.D.defaultCal, data:{ title:'U75跳过', due:{hasTime:false,date:null,time:null} } }
    ];
    const res=DS.applyProposal('U75', items);
    const entry=(DS.state.aiLog||[]).slice(-1)[0]||{};
    let disk=null;
    Object.keys(localStorage).forEach(function(k){
      try{ const v=JSON.parse(localStorage.getItem(k)); if(v&&v.aiLog&&v.aiLog.length){ const e=v.aiLog[v.aiLog.length-1]; if(e.q==='U75') disk=e; } }catch(e){}
    });
    const status=entry.items&&entry.items.map(function(x){return x.status;});
    const diskStatus=disk&&disk.items&&disk.items.map(function(x){return x.status;});
    const out={ res:res, status:status, diskStatus:diskStatus, applied:entry.applied,
      created:!!DS.D.todos.find(function(x){return x.title==='U75成功';}), skipped:!!DS.D.todos.find(function(x){return x.title==='U75跳过';}) };
    DS.clearToasts(); return out;
  })()`);
  ok('U76 partial success records applied/failed/skipped per item',
    u75.res === true && J(u75.status) === J(['applied','failed','skipped']), u75);
  ok('U75 the proposal record and its objects are in the same committed payload',
    u75.applied === true && J(u75.diskStatus) === J(['applied','failed','skipped']) && u75.created === true && u75.skipped === false, u75);

  /* U78: IME Enter in the AI input does not generate a proposal */
  const u78 = await E(`(function(){
    DS.closeAux(); DS.clearToasts(); DS.openAux('ai'); DS.render();
    const i=document.querySelector('#ai-input'); i.value='明天下午三点写周报';
    i.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',isComposing:true,keyCode:229,bubbles:true,cancelable:true}));
    const composingOpen=!!__ov();
    i.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',bubbles:true,cancelable:true}));
    const committedOpen=!!__ov();
    if(committedOpen) __ovBtn('[data-c]');
    return { composingOpen:composingOpen, committedOpen:committedOpen };
  })()`);
  ok('U78 composing Enter does not generate; committed Enter does', u78.composingOpen === false && u78.committedOpen === true, u78);

  /* U79: a failed AI undo has no partial write and says so */
  const u79 = await E(`(function(){
    DS.closeAux(); DS.clearToasts();
    const item={ kind:'todo', kindLabel:'待办', text:'U79', cal:DS.D.defaultCal, data:{ title:'U79撤销', due:{hasTime:false,date:null,time:null} } };
    DS.applyProposal('U79',[item]);
    const t=DS.D.todos.find(function(x){return x.title==='U79撤销';});
    const orig=Storage.prototype.setItem;
    Storage.prototype.setItem=function(){ throw new DOMException('QuotaExceededError'); };
    const clicked=__toastBtn(/撤销本次/);
    Storage.prototype.setItem=orig;
    return { clicked:clicked, still:!!DS.todo(t.id), msg:__lastMsg() };
  })()`);
  ok('U79 AI undo refuses partial persistence and keeps the proposal intact',
    u79.clicked === true && u79.still === true && /撤销没有生效/.test(u79.msg || ''), u79);

  /* U53: AI config survives locally; failure is reported truthfully */
  const u53 = await E(`(function(){
    DS.closeAux(); DS.clearToasts(); DS.openAux('ai'); DS.render();
    document.querySelector('[data-cfg]').click();
    const m=document.querySelector('[data-c="model"]'); m.value='u53-model'; m.dispatchEvent(new Event('input',{bubbles:true}));
    document.querySelector('[data-savecfg]').click();
    let saved=null;
    Object.keys(localStorage).forEach(function(k){ try{ const v=JSON.parse(localStorage.getItem(k)); if(v&&v.prefs&&v.prefs.aiCfg) saved=v.prefs.aiCfg.model; }catch(e){} });
    const orig=Storage.prototype.setItem;
    Storage.prototype.setItem=function(){ throw new DOMException('QuotaExceededError'); };
    m.value='u53-fail'; m.dispatchEvent(new Event('input',{bubbles:true}));
    document.querySelector('[data-savecfg]').click();
    Storage.prototype.setItem=orig;
    return { saved:saved, failMsg:__lastMsg() };
  })()`);
  ok('U53 AI config is persisted; a failed save is reported',
    u53.saved === 'u53-model' && /写入失败/.test(u53.failMsg || ''), u53);
  await E(`DS.closeAux();`);

  /* =====================================================================
     编辑、输入法与导航（U49 U50 U51 U77 U83–U87 U80）
     ===================================================================== */
  const u49 = await E(`(function(){
    DS.state.composer=null; DS.closeDetail(); DS.openComposer('todo','today'); DS.render();
    const inp=document.querySelector('[data-draft] [data-title]');
    const node=inp;
    inp.focus(); inp.value='明天写论文'; inp.setSelectionRange(2,2);
    inp.dispatchEvent(new Event('input',{bubbles:true}));
    const after=document.querySelector('[data-draft] [data-title]');
    const out={ same:after===node, caret:after&&after.selectionStart, sug:!!document.querySelector('[data-sug]'), value:after&&after.value };
    DS.closeComposer({silent:true}); DS.state.composer=null; DS.render(); return out;
  })()`);
  ok('U49 typing mid-title keeps the same input, caret and selection',
    u49.same === true && u49.caret === 2 && u49.value === '明天写论文', u49);

  const u50 = await E(`(function(){
    DS.state.composer=null; DS.openComposer('todo','today'); DS.render();
    const inp=document.querySelector('[data-draft] [data-title]'); const node=inp;
    inp.focus();
    inp.dispatchEvent(new CompositionEvent('compositionstart',{bubbles:true}));
    inp.value='中文'; inp.setSelectionRange(1,1);
    inp.dispatchEvent(new Event('input',{bubbles:true}));
    const same=document.querySelector('[data-draft] [data-title]')===node;
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',isComposing:true,keyCode:229,bubbles:true,cancelable:true}));
    const openAfter=!!DS.state.composer && !!(document.querySelector('[data-draft]'));
    const objs=DS.D.todos.filter(function(t){return t.title==='中文';}).length;
    inp.dispatchEvent(new CompositionEvent('compositionend',{bubbles:true}));
    DS.closeComposer({silent:true}); DS.state.composer=null; DS.render();
    return { same:same, openAfter:openAfter, objs:objs };
  })()`);
  ok('U50 the composer input is stable during composition and IME Enter does not submit',
    u50.same === true && u50.openAfter === true && u50.objs === 0, u50);

  const u51 = await E(`(function(){
    DS.state.composer=null; DS.state.browse=U.addD(U.TODAY,3); DS.openComposer('todo','today'); DS.render();
    const c=DS.state.composer;
    c.todo.due={hasTime:true,date:U.TODAY,time:'23:30'}; c.manual.due=true;
    DS.openComposer('todo','today',{draft:c}); DS.render();
    document.querySelector('[data-draft] [data-f="alloc"]').click();
    const s=document.querySelector('[data-s]');
    const chip=document.querySelector('.datechip[data-which="start"] .v');
    const out={ start:s&&s.value, chip:chip&&chip.textContent, browse:DS.U.md(DS.state.browse) };
    DS.closeOverlay(); DS.closeComposer({silent:true}); DS.state.composer=null; DS.state.browse=U.TODAY; DS.render(); return out;
  })()`);
  ok('U51 the plan picker does not copy the deadline time or date',
    u51.start === '' && (u51.chip || '').indexOf(u51.browse) >= 0, u51);

  const u77 = await E(`(function(){
    DS.textPrompt('U77','',function(){});
    const inp=document.querySelector('[data-tp]');
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',isComposing:true,keyCode:229,bubbles:true,cancelable:true}));
    const composing=!!__ov();
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',bubbles:true,cancelable:true}));
    return { composing:composing, after:!!__ov() };
  })()`);
  ok('U77 composing Esc does not close the dialog; normal Esc does',
    u77.composing === true && u77.after === false, u77);

  /* U83: turning repeat on can be undone back to the exact plain todo */
  const u83 = await E(`(function(){
    DS.clearToasts(); DS.closeDetail();
    const t=__mk({ id:'u83', title:'U83普通', allocs:[{ id:'u83a', date:U.TODAY, start:'09:00', end:'10:00', occDate:null }] });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('u83'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    document.querySelector('[data-r="daily"]').click();
    document.querySelector('[data-ok]').click();
    const on={ repeat:!!t.repeat, occ:!!t.allocs[0].occDate };
    const clicked=__toastBtn(/已开启重复/);
    return { on:on, clicked:clicked, repeat:!!t.repeat, occ:t.allocs[0].occDate===undefined, archived:t.archivedOccDone===undefined };
  })()`);
  ok('U83 undo of enabling repeat restores the plain todo and its plans',
    u83.on.repeat === true && u83.on.occ === true && u83.clicked === true && u83.repeat === false && u83.occ === true, u83);

  /* U84 / R8-A: an edited rule must never leave an active plan with no instance.
     The fixture uses a REAL weekly instance (next same weekday), and the change is
     confirmed through the same dialog a user sees. */
  const u84 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const anchor=U.TODAY, next=U.addD(U.TODAY,7), off=U.addD(U.TODAY,1);
    const t=__mk({ id:'u84', title:'U84系列',
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(anchor)],until:null,count:null},
      occStart:anchor, occDone:{},
      allocs:[{ id:'u84a', date:anchor, start:'09:00', end:'10:00', occDate:anchor },
              { id:'u84b', date:next, start:'11:00', end:'12:00', occDate:next },
              { id:'u84c', date:off, start:'13:00', end:'14:00', occDate:off }] });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('u84'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    document.querySelector('[data-r="monthly"]').click();
    document.querySelector('[data-ok]').click();
    const ask=!!document.querySelector('.ov');
    const askText=ask?document.querySelector('.ov').textContent:'';
    if(ask){ const ok=document.querySelector('.ov [data-ok]'); if(ok) ok.click(); }
    const linked=t.allocs.filter(function(a){return a.occDate;});
    const bad=linked.filter(function(a){return !DS.repMatch(t.repeat,t.occStart,a.occDate);});
    const unowned=t.allocs.filter(function(a){return !a.occDate && !DS.repMatch(t.repeat,t.occStart,a.date);});
    const out={ rule:t.repeat&&t.repeat.freq, ask:ask, askNamed:/不再属于任何实例/.test(askText),
      allocs:t.allocs.length, bad:bad.length, unowned:unowned.length };
    DS.closeDetail(); return out;
  })()`);
  ok('U84/R8-A an edited rule keeps every remaining plan on a real instance',
    u84.rule === 'monthly' && u84.ask === true && u84.askNamed === true &&
    u84.bad === 0 && u84.unowned === 0, u84);

  /* U85: clearing an event title never saves an empty title */
  const u85 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const e={ id:'u85', title:'U85日程', notes:'', loc:'', cal:DS.D.defaultCal, tags:[], start:U.TODAY+'T09:00', end:U.TODAY+'T10:00', allDay:false, repeat:null, reminders:[], exdates:[], attach:[] };
    DS.D.events.push(e); DS.persist(); DS.render();
    DS.openEventDetail('u85'); DS.render();
    const ta=document.querySelector('[data-title]');
    ta.value=''; ta.dispatchEvent(new Event('input',{bubbles:true})); ta.onblur();
    const out={ model:e.title, shown:ta.value, persisted:JSON.parse(localStorage.getItem(Object.keys(localStorage).find(function(k){return k.indexOf('dayspark')>=0;})||'null')||'{}') };
    DS.closeDetail();
    let disk=null;
    Object.keys(localStorage).forEach(function(k){ try{ const v=JSON.parse(localStorage.getItem(k)); if(v&&v.data&&v.data.events){ const z=v.data.events.find(function(x){return x.id==='u85';}); if(z) disk=z.title; } }catch(err){} });
    return { model:out.model, shown:out.shown, disk:disk };
  })()`);
  ok('U85 an emptied event title is restored, never stored empty',
    u85.model === 'U85日程' && u85.shown === 'U85日程' && u85.disk === 'U85日程', u85);

  /* U86: turning event repeat off clears the stale anchor and exclusions */
  const u86 = await E(`(function(){
    DS.clearToasts(); DS.closeDetail();
    const e={ id:'u86', title:'U86重复', notes:'', loc:'', cal:DS.D.defaultCal, tags:[], start:U.TODAY+'T09:00', end:U.TODAY+'T10:00', allDay:false,
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(U.TODAY)],until:null,count:null}, occStart:U.TODAY,
      reminders:[], exdates:[U.addD(U.TODAY,7)], attach:[] };
    DS.D.events.push(e); DS.persist(); DS.render();
    DS.openEventDetail('u86'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    document.querySelector('[data-r="none"]').click();
    document.querySelector('[data-ok]').click();
    const off={ repeat:e.repeat, occStart:e.occStart, exdates:(e.exdates||[]).length };
    document.querySelector('[data-f="repeat"]').click();
    document.querySelector('[data-r="daily"]').click();
    document.querySelector('[data-ok]').click();
    const on={ repeat:!!e.repeat, occStart:e.occStart, exdates:(e.exdates||[]).length };
    DS.closeDetail();
    return { off:off, on:on, today:U.TODAY };
  })()`);
  ok('U86 repeat off clears occStart/EXDATE; re-enabling anchors on the current start',
    u86.off.repeat === null && u86.off.occStart === undefined && u86.off.exdates === 0 &&
    u86.on.repeat === true && u86.on.occStart === u86.today && u86.on.exdates === 0, u86);

  /* U87: IME Enter in the subtask field does not create a child */
  const u87 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'u87', title:'U87父' }); DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('u87'); DS.render();
    const inp=document.querySelector('[data-subnew]'); inp.value='中文子任务';
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',isComposing:true,keyCode:229,bubbles:true,cancelable:true}));
    const during=DS.D.todos.filter(function(x){return x.parentId==='u87';}).length;
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',bubbles:true,cancelable:true}));
    const after=DS.D.todos.filter(function(x){return x.parentId==='u87';}).length;
    DS.closeDetail(); return { during:during, after:after };
  })()`);
  ok('U87 composing Enter creates no subtask; normal Enter creates exactly one',
    u87.during === 0 && u87.after === 1, u87);

  /* U80: a three-level trail survives desktop → mobile → desktop */
  await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const a=__mk({ id:'u80a', title:'U80甲' });
    const b=__mk({ id:'u80b', title:'U80乙', parentId:'u80a' });
    const c=__mk({ id:'u80c', title:'U80丙', parentId:'u80b' });
    DS.D.todos.push(a,b,c); DS.persist(); DS.render();
    DS.openDetail('todo','u80a'); DS.openDetail('todo','u80b'); DS.openDetail('todo','u80c');
    return { trail:DS.state.detail.trail.map(function(p){return p.id;}) };
  })()`);
  await b.size(390, 844, true); await step(450);
  const u80a = await E(`(function(){
    const ds=DS.state.mobStack.filter(function(p){return /-detail$/.test(p.kind);}).map(function(p){return p.id;});
    return { ds:ds, tab:DS.state.mobTab };
  })()`);
  await b.size(1440, 900, false); await step(450);
  const u80b = await E(`(function(){
    const d=DS.state.detail;
    return { id:d&&d.id, trail:d&&d.trail&&d.trail.map(function(p){return p.id;}), stack:DS.state.mobStack.length };
  })()`);
  ok('U80 desktop→mobile→desktop keeps every detail level',
    J(u80a.ds) === J(['u80a','u80b','u80c']) && u80b.id === 'u80c' && J(u80b.trail) === J(['u80a','u80b']), { mobile:u80a, back:u80b });
  await E(`DS.closeDetail(); DS.clearToasts();`);

  /* =====================================================================
     计划写入结果（U81 U82 U105 U106 U107）
     ===================================================================== */
  const u81 = await E(`(function(){
    const t=__mk({ id:'u81', title:'U81' }); DS.D.todos.push(t); DS.persist();
    const a=DS.addAlloc(t,{ date:U.TODAY, start:'09:00', end:'10:00' });
    const b=DS.addAlloc(t,{ date:U.TODAY, start:'11:00', end:'12:00' });
    const snapshotA=JSON.parse(JSON.stringify(a));
    DS.removeAlloc(t,a.id);             /* a is now only in the snapshot */
    const orig=Storage.prototype.setItem;
    Storage.prototype.setItem=function(){ throw new DOMException('QuotaExceededError'); };
    const add=DS.addAlloc(t,{ date:U.TODAY, start:'13:00', end:'14:00' });
    const upd=DS.updateAlloc(t,b.id,{ start:'08:00', end:'09:00' });
    const del=DS.removeAlloc(t,b.id);
    const rest=DS.restoreAlloc(t,snapshotA,0);
    Storage.prototype.setItem=orig;
    return { add:add===null, upd:upd===null, del:del===null, rest:rest===false,
      n:(t.allocs||[]).length, kept:(t.allocs||[])[0]&&t.allocs[0].start };
  })()`);
  ok('U81 every public plan writer refuses a failed write and rolls memory back',
    u81.add && u81.upd && u81.del && u81.rest && u81.n === 1 && u81.kept === '11:00', u81);
  await E(`DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u81';}); DS.persist();`);

  const u82 = await E(`(function(){
    const d1=U.addD(U.TODAY,1), d2=U.addD(U.TODAY,8);
    const t=__mk({ id:'u82', title:'U82系列',
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(d1)],until:null,count:null}, occStart:d1, occDone:{},
      allocs:[{ id:'u82a', date:d1, start:'09:00', end:'10:00', occDate:d1 },
              { id:'u82b', date:d2, start:'15:00', end:'16:00', occDate:d2 }] });
    DS.D.todos.push(t); DS.persist();
    const row1=DS.todoRowHTML(t,{ date:d1 });
    const row2=DS.todoRowHTML(t,{ date:d2 });
    const m1=DS.mRow(t,{ date:d1 });
    const m2=DS.mRow(t,{ date:d2 });
    const out={ r1a:row1.indexOf('09:00')>=0, r1b:row1.indexOf('15:00')<0, r2a:row2.indexOf('15:00')>=0, r2b:row2.indexOf('09:00')<0,
      m1a:m1.indexOf('09:00')>=0, m1b:m1.indexOf('15:00')<0, m2a:m2.indexOf('15:00')>=0, m2b:m2.indexOf('09:00')<0 };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u82';}); DS.persist(); return out;
  })()`);
  ok('U82 each occurrence row shows only its own plan (desktop and mobile)',
    u82.r1a && u82.r1b && u82.r2a && u82.r2b && u82.m1a && u82.m1b && u82.m2a && u82.m2b, u82);

  const u105 = await E(`(function(){
    DS.clearToasts();
    const p=__mk({ id:'u105p', title:'U105普通', done:true, doneAt:U.TODAY });
    const d=U.addD(U.TODAY,-1);
    const s=__mk({ id:'u105s', title:'U105系列',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:d, occDone:{}, due:{hasTime:false,date:d,time:null} });
    s.occDone[d]=true;
    DS.D.todos.push(p,s); DS.persist();
    const orig=Storage.prototype.setItem;
    Storage.prototype.setItem=function(){ throw new DOMException('QuotaExceededError'); };
    const r1=DS.completeTodo('u105p');
    const r2=DS.completeTodo('u105s', d);
    Storage.prototype.setItem=orig;
    return { r1:r1, plainDone:p.done, r2:r2, occDone:!!s.occDone[d] };
  })()`);
  ok('U105 a failed cancel-completion keeps both plain and occurrence done states',
    u105.r1 === false && u105.plainDone === true && u105.r2 === false && u105.occDone === true, u105);

  const u106 = await E(`(function(){
    DS.clearToasts();
    const t=__mk({ id:'u106', title:'U106',
      allocs:[{ id:'u106old', date:U.addD(U.TODAY,2), start:'09:00', end:'10:00', occDate:null }] });
    DS.D.todos.push(t); DS.persist();
    DS.completeTodo('u106');
    const oldToast=Array.from(document.querySelectorAll('.toast')).filter(function(x){return /已完成/.test(x.textContent)&&x.querySelector('[data-act]');}).pop();
    DS.completeTodo('u106');            /* cancel completion */
    DS.arrangeTodo(t,{ date:U.addD(U.TODAY,3), start:'11:00', end:'12:00' });
    const before=(t.allocs||[]).length;
    if(oldToast) oldToast.querySelector('[data-act]').click();
    const out={ before:before, after:(t.allocs||[]).length, ids:(t.allocs||[]).map(function(a){return a.id;}), msg:__lastMsg() };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u106';}); DS.persist(); return out;
  })()`);
  ok('U106 an old completion Undo cannot resurrect plans after a later arrange',
    u106.before === 1 && u106.after === 1 && u106.ids.indexOf('u106old') < 0 && /过期计划|不再可用/.test(u106.msg || ''), u106);

  const u107 = await E(`(function(){
    const t=__mk({ id:'u107', title:'U107' }); DS.D.todos.push(t); DS.persist();
    const orig=Storage.prototype.setItem; let writes=0;
    Storage.prototype.setItem=function(k,v){ writes+=1; return orig.call(this,k,v); };
    DS.arrangeTodo(t,{ date:U.TODAY, start:'13:00', end:'14:00' });
    Storage.prototype.setItem=orig;
    const out={ writes:writes, n:(t.allocs||[]).length };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u107';}); DS.persist(); return out;
  })()`);
  ok('U107 one arrange operation makes exactly one storage commit',
    u107.writes === 1 && u107.n === 1, u107);

  /* =====================================================================
     日历、标签、回收站对象关系（U88–U92 U108 U109）
     ===================================================================== */
  const u88 = await E(`(function(){
    DS.clearToasts(); DS.closeAux();
    DS.D.calendars.push({ id:'u88a', name:'U88A', color:'#5F7183', dcolor:'#5F7183' });
    DS.D.calendars.push({ id:'u88b', name:'U88B', color:'#8A7B5F', dcolor:'#8A7B5F' });
    DS.D.calendars.push({ id:'u88c', name:'U88C', color:'#A8481E', dcolor:'#A8481E' });
    const a=__mk({ id:'u88t1', title:'U88甲', cal:'u88a' });
    const b=__mk({ id:'u88t2', title:'U88乙', cal:'u88b', parentId:'u88t1' });
    const c=__mk({ id:'u88t3', title:'U88丙', cal:'u88c', parentId:'u88t2' });
    DS.D.todos.push(a,b,c); DS.persist(); DS.render();
    DS.openAux('settings','calendar'); DS.render();
    document.querySelector('[data-caledit="u88b"]').click();
    document.querySelector('[data-cdel]').click();
    return { ready:!!__ov() };
  })()`);
  await step(250);
  const u88b = await E(`(function(){
    __ovBtn('[data-trash]');
    const o=__ov(); if(o) o.querySelector('[data-ok]').click();
    const live=DS.D.todos.filter(function(t){return /^u88t/.test(t.id);}).map(function(t){return t.id;});
    const bad=DS.D.todos.filter(function(t){return t.parentId && !DS.todo(t.parentId);}).length;
    const clicked=__toastBtn(/已删除日历/);
    const live2=DS.D.todos.filter(function(t){return /^u88t/.test(t.id);}).map(function(t){return t.id;}).sort();
    const b2=DS.todo('u88t2'), c2=DS.todo('u88t3');
    const out={ live:live, bad:bad, clicked:clicked, live2:live2, chain:!!(b2&&c2&&c2.parentId==='u88t2'&&b2.parentId==='u88t1'), cals:!!DS.cal('u88b') };
    DS.D.todos=DS.D.todos.filter(function(t){return !/^u88t/.test(t.id);});
    DS.D.trash=DS.D.trash.filter(function(x){return !(x.todo&&/^u88t/.test(x.todo.id));});
    DS.D.calendars=DS.D.calendars.filter(function(x){return !/^u88/.test(x.id);});
    DS.closeAux(); DS.persist(); DS.render(); return out;
  })()`);
  ok('U88 deleting a middle calendar trashes its cross-calendar subtree, and Undo restores the chain',
    J(u88b.live) === J(['u88t1']) && u88b.bad === 0 && u88b.clicked === true && J(u88b.live2) === J(['u88t1','u88t2','u88t3']) && u88b.chain && u88b.cals, { setup:u88, done:u88b });

  const u89 = await E(`(function(){
    DS.clearToasts(); DS.closeAux();
    DS.D.calendars.push({ id:'u89a', name:'U89A', color:'#5F7183', dcolor:'#5F7183' });
    DS.D.calendars.push({ id:'u89b', name:'U89B', color:'#8A7B5F', dcolor:'#8A7B5F' });
    DS.D.calendars.push({ id:'u89c', name:'U89C', color:'#A8481E', dcolor:'#A8481E' });
    const t=__mk({ id:'u89t', title:'U89对象', cal:'u89a' }); DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openAux('settings','calendar'); DS.render();
    document.querySelector('[data-caledit="u89a"]').click();
    document.querySelector('[data-cdel]').click();
    return { dialog:!!__ov() };
  })()`);
  await step(250);
  const u89b = await E(`(function(){
    __ovBtn('[data-move]');
    const tbtn=document.querySelector('[data-t="u89b"]');
    if(tbtn) tbtn.click();
    const t=DS.todo('u89t');
    const moved=t&&t.cal;
    if(t){ t.cal='u89c'; DS.persist(); }
    const clicked=__toastBtn(/已删除日历/);
    const out={ moved:moved, clicked:clicked, now:t&&t.cal, restored:!!DS.cal('u89a') };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u89t';});
    DS.D.calendars=DS.D.calendars.filter(function(x){return !/^u89/.test(x.id);});
    DS.closeAux(); DS.persist(); DS.render(); return out;
  })()`);
  ok('U89 calendar-delete Undo does not overwrite a later calendar change',
    u89b.moved === 'u89b' && u89b.clicked === true && u89b.now === 'u89c' && u89b.restored === true, { setup:u89, done:u89b });

  const u90 = await E(`(function(){
    DS.clearToasts(); DS.closeAux();
    const tg={ id:'u90tag', name:'U90标签', color:'#5F7183' }; DS.D.tags.push(tg);
    const t=__mk({ id:'u90t', title:'U90对象', tags:['u90tag'] }); DS.D.todos.push(t); DS.persist(); DS.render();
    DS.trashTodo('u90t');
    DS.openAux('settings','tags'); DS.render();
    document.querySelector('[data-tagedit="u90tag"]').click();
    document.querySelector('[data-tdel]').click();
    __ovBtn('[data-ok]');
    const item=DS.D.trash.find(function(x){return x.todo&&x.todo.id==='u90t';});
    const stripped=!!item&&(item.todo.tags||[]).indexOf('u90tag')<0;
    DS.closeAux();
    DS.restoreTrash(item.id);
    const live=DS.todo('u90t');
    const beforeUndo=!!live&&(live.tags||[]).indexOf('u90tag')<0;
    const clicked=__toastBtn(/已删除标签/);
    const out={ stripped:stripped, beforeUndo:beforeUndo, clicked:clicked, live:!!live, tagged:!!live&&(live.tags||[]).indexOf('u90tag')>=0 };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u90t';});
    DS.D.tags=DS.D.tags.filter(function(x){return x.id!=='u90tag';});
    DS.D.trash=DS.D.trash.filter(function(x){return !(x.todo&&x.todo.id==='u90t');});
    DS.clearToasts(); DS.persist(); DS.render(); return out;
  })()`);
  ok('U90 tag Undo re-links the restored live object, not a stale trash copy',
    u90.stripped === true && u90.beforeUndo === true && u90.clicked === true && u90.live === true && u90.tagged === true, u90);

  const u91 = await E(`(function(){
    DS.clearToasts(); DS.closeAux();
    const dead={ id:'u91dead', title:'U91孤儿', parentId:'u91missing', cal:'u91gone' };
    const item={ id:'u91item', kind:'todo', at:U.TODAY, todo:JSON.parse(JSON.stringify(dead)), children:[] };
    DS.D.trash.unshift(item); DS.persist(); DS.render();
    DS.restoreTrash(item.id);
    const first=!!__ov(); __ovBtn('[data-detach]');
    const second=!!__ov(); __ovBtn('[data-rcal]');
    const live=DS.todo('u91dead');
    const out={ first:first, second:second, live:!!live, parent:live&&live.parentId, cal:live&&live.cal, calOk:!!(live&&DS.cal(live.cal)) };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u91dead';});
    DS.D.trash=DS.D.trash.filter(function(x){return x.id!=='u91item';});
    DS.clearToasts(); DS.persist(); DS.render(); return out;
  })()`);
  ok('U91 “restore as independent” survives a missing calendar and clears parentId',
    u91.first === true && u91.second === true && u91.live === true && u91.parent === undefined && u91.calOk === true, u91);

  const u92 = await E(`(function(){
    DS.clearToasts(); DS.closeAux();
    const p=__mk({ id:'u92p', title:'U92父' });
    const item={ id:'u92item', kind:'todo', at:U.TODAY, todo:JSON.parse(JSON.stringify(p)), children:[] };
    DS.D.trash.unshift(item); DS.persist(); DS.render();
    DS.restoreTrash(item.id);
    DS.createChild(DS.todo('u92p'), 'U92新子任务');
    const clicked=__toastBtn(/已恢复/);
    const out={ clicked:clicked, parent:!!DS.todo('u92p'), kid:DS.D.todos.some(function(x){return x.parentId==='u92p';}), msg:__lastMsg() };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id==='u92p'||x.parentId==='u92p';});
    DS.D.trash=DS.D.trash.filter(function(x){return x.id!=='u92item';});
    DS.clearToasts(); DS.persist(); DS.render(); return out;
  })()`);
  ok('U92 restoring a parent cannot be undone over a child added later',
    u92.clicked === true && u92.parent === true && u92.kid === true && /先处理/.test(u92.msg || ''), u92);

  const u108 = await E(`(function(){
    DS.clearToasts(); DS.closeAux();
    const p=__mk({ id:'u108p', title:'U108父' });
    const c=__mk({ id:'u108c', title:'U108子', parentId:'u108p' });
    DS.D.todos.push(p,c); DS.persist(); DS.render();
    DS.trashTodo('u108c');
    DS.trashTodo('u108p');
    const clicked=__toastBtn(/U108子/);
    const out={ clicked:clicked, childLive:!!DS.todo('u108c'), msg:__lastMsg() };
    DS.D.todos=DS.D.todos.filter(function(x){return !/^u108/.test(x.id);});
    DS.D.trash=DS.D.trash.filter(function(x){return !(x.todo&&/^u108/.test(x.todo.id));});
    DS.clearToasts(); DS.persist(); DS.render(); return out;
  })()`);
  ok('U108 undoing an earlier child deletion is refused once the parent is gone',
    u108.clicked === true && u108.childLive === false && /父任务/.test(u108.msg || ''), u108);

  const u109 = await E(`(function(){
    DS.clearToasts(); DS.closeAux();
    DS.D.calendars.push({ id:'u109cal', name:'U109旧日历', color:'#5F7183', dcolor:'#5F7183' });
    const e={ id:'u109e', title:'U109日程', notes:'', loc:'', cal:'u109cal', tags:[], start:U.TODAY+'T09:00', end:U.TODAY+'T10:00', allDay:false, repeat:null, reminders:[], exdates:[], attach:[] };
    DS.D.events.push(e); DS.persist(); DS.render();
    DS.trashEvent('u109e');
    DS.openAux('settings','calendar'); DS.render();
    document.querySelector('[data-caledit="u109cal"]').click();
    document.querySelector('[data-cdel]').click();
    const clicked=__toastBtn(/U109日程/);
    const live=DS.ev('u109e');
    const out={ clicked:clicked, live:!!live, cal:live&&live.cal, calOk:!!(live&&DS.cal(live.cal)) };
    DS.D.events=DS.D.events.filter(function(x){return x.id!=='u109e';});
    DS.D.calendars=DS.D.calendars.filter(function(x){return x.id!=='u109cal';});
    DS.D.trash=DS.D.trash.filter(function(x){return !(x.event&&x.event.id==='u109e');});
    DS.closeAux(); DS.clearToasts(); DS.persist(); DS.render(); return out;
  })()`);
  ok('U109 restoring an event after its calendar was deleted uses a real calendar',
    u109.clicked === true && u109.live === true && u109.calOk === true, u109);

  /* =====================================================================
     设置与本地状态（U52 U54 U55 U56 U57）
     ===================================================================== */
  const u52 = await E(`(function(){
    DS.closeAux(); DS.clearToasts();
    const d=U.addD(U.TODAY,2);
    const t=__mk({ id:'u52', title:'U52行', due:{hasTime:true,date:d,time:'18:00'} }); DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openAux('settings','todo'); DS.render();
    document.querySelector('[data-tgl="meta"]').click();
    document.querySelector('[data-tgl="due"]').click();
    const row=DS.todoRowHTML(t,{}), mrow=DS.mRow(t,{});
    const cal=DS.calName(t.cal);
    const out={ meta:DS.state.todoPref.meta, due:DS.state.todoPref.due,
      rowCal:row.indexOf(cal)>=0, rowDue:row.indexOf('18:00')>=0, mCal:mrow.indexOf(cal)>=0, mDue:mrow.indexOf('18:00')>=0 };
    document.querySelector('[data-tgl="meta"]').click();
    document.querySelector('[data-tgl="due"]').click();
    const back=DS.todoRowHTML(t,{});
    out.backCal=back.indexOf(cal)>=0; out.backDue=back.indexOf('18:00')>=0;
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u52';});
    DS.closeAux(); DS.persist(); DS.render(); return out;
  })()`);
  ok('U52 list preferences hide/show calendar and deadline in both list views and persist',
    u52.meta === false && u52.due === false && u52.rowCal === false && u52.rowDue === false && u52.mCal === false && u52.mDue === false && u52.backCal === true && u52.backDue === true, u52);

  const u56 = await E(`(function(){
    DS.closeAux(); DS.clearToasts(); DS.closeDetail();
    DS.state.search.open=false; DS.state.composer=null; DS.state.detail=null;
    DS.state.aux=null; DS.state.settings.open=false; DS.state.overlay=null;
    DS.state.pendingRollover=false; DS.state.view='today';
    if(document.activeElement && document.activeElement.blur) document.activeElement.blur();
    DS.render();
    const y=U.addD(U.TODAY,-1);
    const t=__mk({ id:'u56', title:'U56跨夜', allocs:[{ id:'u56a', date:y, start:'23:00', end:'01:03', endDate:U.TODAY, occDate:null }] });
    DS.D.todos.push(t); DS.persist(); DS.render();
    const ag=DS.agenda(U.TODAY).filter(function(a){return a.kind==='alloc'&&a.alloc.id==='u56a';})[0];
    const seg=ag?DS.itemSeg(ag,U.TODAY):null;
    const origNow=DS.U.nowMin;
    let renders=0; const origRender=DS.render;
    DS.render=function(){ renders+=1; return origRender.apply(this,arguments); };
    /* establish the previous minute first, then the real end minute */
    DS.U.nowMin=function(){ return 62; };
    DS._tickOnce();
    renders=0;
    DS.U.nowMin=function(){ return 63; };
    DS._tickOnce();
    DS.render=origRender; DS.U.nowMin=origNow;
    const out={ eMin:seg&&seg.eMin, renders:renders, view:DS.state.view, aux:DS.state.aux,
      overlay:DS.state.overlay, detail:DS.state.detail, composer:DS.state.composer,
      search:DS.state.search.open, active:(document.activeElement&&document.activeElement.tagName)||null };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u56';}); DS.persist(); DS.render(); return out;
  })()`);
  ok('U56 a cross-midnight plan is judged on today’s segment and rolls over at its real end',
    u56.eMin === 63 && u56.renders >= 1, u56);

  const u57 = await E(`(function(){
    DS.closeAux(); DS.clearToasts(); DS.closeDetail();
    const t=__mk({ id:'u57', title:'U57原文' }); DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('u57'); DS.render();
    const ta=document.querySelector('[data-title]'); const node=ta;
    ta.value='未提交编辑'; ta.dispatchEvent(new Event('input',{bubbles:true}));
    DS.state.todayKey='2000-01-01';
    DS._tickOnce();
    const kept={ same:document.querySelector('[data-title]')===node, value:node.value, model:t.title, pending:DS.state.pendingRollover===true };
    DS.closeDetail();
    DS._tickOnce();
    const cleared=DS.state.pendingRollover!==true;
    const out={ kept:kept, cleared:cleared };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u57';}); DS.persist(); DS.render(); return out;
  })()`);
  ok('U57 midnight rollover defers the repaint while an edit is open, then refreshes',
    u57.kept.same === true && u57.kept.value === '未提交编辑' && u57.kept.model === 'U57原文' && u57.kept.pending === true && u57.cleared === true, u57);

  /* =====================================================================
     ICS 往返（U98–U104）
     ===================================================================== */
  const u98 = await E(`(function(){
    const mk=function(r){ const lines=['BEGIN:VCALENDAR','VERSION:2.0','BEGIN:VTODO','UID:u98@x','SUMMARY:U98','DTSTART;VALUE=DATE:20261207','RRULE:'+r,'END:VTODO','END:VCALENDAR']; return DS.parseICS(lines.join(String.fromCharCode(10))).todos[0]; };
    const bad=mk('FREQ=MONTHLY;BYDAY=1MO');
    const good=mk('FREQ=WEEKLY;BYDAY=MO,WE');
    return { bad:bad&&bad.repeat&&bad.repeat.unsupported, good:good&&good.repeat&&good.repeat.byWeekday };
  })()`);
  ok('U98 ordinal BYDAY is visibly unsupported; plain BYDAY still parses',
    (u98.bad || []).some((x) => x.indexOf('BYDAY=1MO') >= 0) && J(u98.good) === J([1, 3]), u98);

  const u100 = await E(`(function(){
    const t={ id:'u100', title:'U100绝对提醒', notes:'', cal:DS.D.defaultCal, priority:0, tags:[], repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], reminders:[{ id:'r', at:'2026-12-02T08:30' }], attach:[] };
    DS.D.todos.push(t); DS.persist();
    const ics=DS.buildICS({ todos:[t], events:[] });
    const tr=ics.split(String.fromCharCode(13,10)).filter(function(l){return l.indexOf('TRIGGER')===0;})[0];
    const back=DS.parseICS(ics).todos[0];
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u100';}); DS.persist();
    return { tr:tr, at:back&&back.reminders[0]&&back.reminders[0].at };
  })()`);
  ok('U100 an absolute reminder round-trips as the same real moment (true UTC)',
    /TRIGGER;VALUE=DATE-TIME:20261202T003000Z/.test(u100.tr || '') && u100.at === '2026-12-02T08:30', u100);

  /* Real ICS import through the Data page */
  async function importICS(file) {
    const p = b.setFile(PATH.join(__dirname, 'fixtures', file));
    await E(`(function(){ DS.closeAux(); DS.state.settings={open:true,section:'data',edit:null}; DS.render(); const b=document.querySelector('[data-task="import"]'); if(b) b.click(); return true; })()`);
    await p;
    await step(650);
    const prev = await E(`(function(){ const o=__ov(); return o?{ text:o.textContent.slice(0,160), ok:!!o.querySelector('[data-ok]') }:{err:'no preview'}; })()`);
    await E(`__ovBtn('[data-ok]')`);
    await step(550);
    const res = await E(`(function(){ const o=__ov(); const t=o?o.textContent.slice(0,140):null; if(o) __ovBtn('[data-ok]'); return t; })()`);
    await step(250);
    return { preview: prev, result: res };
  }

  const u99imp = await importICS('u99.ics');
  const u99 = await E(`(function(){
    const e=DS.D.events.find(function(x){return x.title==='U99 UTC 重复';});
    let uid=null;
    Object.keys(localStorage).forEach(function(k){ try{ const v=JSON.parse(localStorage.getItem(k)); if(v&&v.data&&v.data.importedUIDs&&v.data.importedUIDs.indexOf('u99@fixture')>=0) uid=true; }catch(err){} });
    return { start:e&&e.start, occ:e&&e.occStart, ex:e&&e.exdates, uid:!!uid };
  })()`);
  ok('U99 a UTC series shifts its EXDATEs with the same offset',
    !!u99.start && u99.start.indexOf('2026-12-03T00:00') === 0 && u99.occ === '2026-12-03' && J(u99.ex) === J(['2026-12-10']), { imp:u99imp, obj:u99 });
  ok('U103 imported UIDs are committed with the objects', u99.uid === true, u99);

  const u101imp = await importICS('u101.ics');
  const u101 = await E(`(function(){
    const a=DS.D.todos.find(function(x){return x.title==='U101 锚点';});
    const b=DS.D.todos.find(function(x){return x.title==='U104 UTC 锚点';});
    return {
      a: a&&{ occ:a.occStart, due:a.due, rem:a.reminders[0]&&a.reminders[0].at },
      b: b&&{ occ:b.occStart, due:b.due, rem:b.reminders[0]&&b.reminders[0].at }
    };
  })()`);
  ok('U101 a repeating todo reminder imports against DTSTART, not DUE',
    u101.a && u101.a.occ === '2026-12-01' && u101.a.rem === '2026-12-01T08:00' && u101.a.due.date === '2026-12-05', { imp:u101imp, obj:u101 });
  ok('U104 a UTC DTSTART anchors the series and reminder on its converted local date',
    u101.b && u101.b.occ === '2026-12-02' && u101.b.rem === '2026-12-02T08:00' && u101.b.due.date === '2026-12-06', u101.b);

  const u102imp = await importICS('u102.ics');
  const u102 = await E(`(function(){
    const e=DS.D.events.find(function(x){return x.title==='U102 无结束';});
    return { start:e&&e.start, end:e&&e.end };
  })()`);
  ok('U102 a 23:30 event without DTEND ends on the real next day, never 24:00',
    u102.start === '2026-12-10T23:30' && u102.end === '2026-12-11T00:30', { imp:u102imp, obj:u102 });

  /* U97: a dataset swap repairs a live draft's dead calendar/tag references */
  const u97 = await E(`(function(){
    DS.closeAux(); DS.closeDetail(); DS.clearToasts();
    DS.D.calendars.push({ id:'u97cal', name:'U97旧日历', color:'#5F7183', dcolor:'#5F7183' });
    DS.D.tags.push({ id:'u97tag', name:'U97旧标签', color:'#5F7183' });
    DS.persist();
    DS.state.composer=null; DS.openComposer('todo','today'); DS.render();
    const c=DS.state.composer; c.cal='u97cal'; c.tags=['u97tag']; c.title='U97草稿'; DS.render();
    const d=JSON.parse(JSON.stringify(DS.D));
    d.calendars=d.calendars.filter(function(x){return x.id!=='u97cal';});
    d.tags=d.tags.filter(function(x){return x.id!=='u97tag';});
    if(d.defaultCal==='u97cal') d.defaultCal=d.calendars[0].id;
    const res=DS.applyData(d);
    const out={ ok:res&&res.ok, cal:c.cal, calOk:!!DS.cal(c.cal), tags:c.tags.slice() };
    DS.closeComposer({silent:true}); DS.state.composer=null; DS.render(); return out;
  })()`);
  ok('U97 a live draft is repaired after a dataset swap',
    u97.ok === true && u97.calOk === true && J(u97.tags) === J([]), u97);

  /* U93/U94: malformed backups are refused before any walk/write */
  async function badBackup(file) {
    const before = await E(`(function(){ const s=DS.snapshot(); return JSON.stringify({t:s.todos.length,e:s.events.length,c:s.calendars.length}); })()`);
    const p = b.setFile(PATH.join(__dirname, 'fixtures', file));
    await E(`(function(){ DS.closeAux(); DS.state.settings={open:true,section:'data',edit:null}; DS.render(); const b=document.querySelector('[data-task="restore"]'); if(b) b.click(); return true; })()`);
    await p;
    await step(650);
    const dlg = await E(`(function(){ const o=__ov(); return o?{ text:o.textContent.slice(0,260), ok:!!o.querySelector('[data-ok]') }:{err:'no dialog'}; })()`);
    await E(`__ovBtn('[data-ok]')`);
    await step(250);
    const after = await E(`(function(){ const s=DS.snapshot(); return JSON.stringify({t:s.todos.length,e:s.events.length,c:s.calendars.length}); })()`);
    return { dlg:dlg, unchanged: before === after };
  }
  const u93 = await badBackup('u93-bad-types.json');
  ok('U93 a backup with non-array fields is rejected cleanly and changes nothing',
    !!u93.dlg && /不是完整|问题/.test(u93.dlg.text || '') && u93.unchanged === true, u93);
  const u94a = await badBackup('u94-self.json');
  ok('U94 a self-parent is rejected before persistence',
    !!u94a.dlg && /循环/.test(u94a.dlg.text || '') && u94a.unchanged === true, u94a);
  const u94b = await badBackup('u94-cycle.json');
  ok('U94 an A→B→A cycle is rejected before persistence',
    !!u94b.dlg && /循环/.test(u94b.dlg.text || '') && u94b.unchanged === true, u94b);

  /* U95/U96: successful restore is normalized-before-commit; a failed undo is honest */
  const pOk = b.setFile(PATH.join(__dirname, 'fixtures', 'g-backup-ok.json'));
  await E(`(function(){ DS.closeAux(); DS.state.settings={open:true,section:'data',edit:null}; DS.render(); const b=document.querySelector('[data-task="restore"]'); if(b) b.click(); return true; })()`);
  await pOk;
  await step(800);
  await E(`__ovBtn('[data-ok]')`);
  await step(400);
  await E(`__ovBtn('[data-ok]')`);
  await step(700);
  const u96 = await E(`(function(){
    let disk=null;
    Object.keys(localStorage).forEach(function(k){ try{ const v=JSON.parse(localStorage.getItem(k)); if(v&&v.data&&Array.isArray(v.data.todos)&&v.data.todos.some(function(t){return t.id==='bk-t1';})) disk=JSON.stringify(v.data); }catch(e){} });
    return { ok:!!disk, same:disk===JSON.stringify(DS.D), restored:!!DS.todo('bk-t1') };
  })()`);
  ok('U96 the stored dataset is exactly the normalized live dataset',
    u96.ok === true && u96.same === true && u96.restored === true, u96);
  const u95 = await E(`(function(){
    const orig=Storage.prototype.setItem;
    Storage.prototype.setItem=function(){ throw new DOMException('QuotaExceededError'); };
    const clicked=__toastBtn(/撤销本次恢复/);
    Storage.prototype.setItem=orig;
    return { clicked:clicked, stillRestored:!!DS.todo('bk-t1'), msg:__lastMsg() };
  })()`);
  ok('U95 a refused restore-undo reports failure and keeps the restored dataset',
    u95.clicked === true && u95.stillRestored === true && /撤销写入失败/.test(u95.msg || ''), u95);

  /* U54/U55 last: local account state survives a real reload; server is honoured */
  await E(`(function(){ DS.closeAux(); DS.clearToasts(); DS.openAux('account'); DS.render(); const out=document.querySelector('[data-logout]'); if(out) out.click(); const ok=__ovBtn('[data-ok]'); return { ok:ok }; })()`);
  await step(300);
  const u54a = await E(`(function(){
    let saved=null;
    Object.keys(localStorage).forEach(function(k){ try{ const v=JSON.parse(localStorage.getItem(k)); if(v&&v.prefs&&v.prefs.account) saved={ loggedIn:v.prefs.account.loggedIn, sync:v.prefs.sync&&v.prefs.sync.state }; }catch(e){} });
    return saved;
  })()`);
  await E(`location.reload();`);
  await step(1000);
  const u54b = await E(`({ loggedIn:DS.state.account&&DS.state.account.loggedIn, sync:DS.state.sync&&DS.state.sync.state })`);
  ok('U54 logout state is persisted and survives reload',
    u54a && u54a.loggedIn === false && u54b.loggedIn === false, { prefs:u54a, afterRefresh:u54b });

  await E(`(function(){
    DS.openAux('account'); DS.render();
    document.querySelector('[data-f="server"]').value='https://u55.example';
    document.querySelector('[data-f="email"]').value='u55@example.com';
    document.querySelector('[data-f="pw"]').value='12345678';
    document.querySelector('[data-login]').click();
    return true;
  })()`);
  await step(350);
  const u55 = await E(`(function(){
    const txt=document.body.textContent||'';
    let saved=null;
    Object.keys(localStorage).forEach(function(k){ try{ const v=JSON.parse(localStorage.getItem(k)); if(v&&v.prefs&&v.prefs.account) saved={ loggedIn:v.prefs.account.loggedIn, server:v.prefs.account.server, email:v.prefs.account.email, pw:v.prefs.account.pw }; }catch(e){} });
    return { shown:txt.indexOf('https://u55.example')>=0, saved:saved };
  })()`);
  ok('U55 login reads the edited server address, shows it and persists login without the password',
    u55.shown === true && u55.saved && u55.saved.loggedIn === true && u55.saved.server === 'https://u55.example' && (u55.saved.pw === '' || u55.saved.pw == null), u55);
  await E(`location.reload();`);
  await step(1000);
  const u54c = await E(`({ loggedIn:DS.state.account&&DS.state.account.loggedIn, email:DS.state.account&&DS.state.account.email, server:DS.state.account&&DS.state.account.server })`);
  ok('U54 login state survives reload',
    u54c.loggedIn === true && u54c.email === 'u55@example.com' && u54c.server === 'https://u55.example', u54c);

  const pageErrors = b.logs.filter((l) => l.level === 'exception' || l.level === 'error');
  log('ERRORS', JSON.stringify(pageErrors.slice(0, 8)));
  log('SUMMARY', JSON.stringify({ pass: pass, fail: fails.length }));
  if (fails.length) { fails.forEach((f) => log('FAILED ASSERTION', f)); process.exitCode = 1; }
};

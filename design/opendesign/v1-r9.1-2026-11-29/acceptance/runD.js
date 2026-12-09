// D 组验收：对象关联、删除、恢复与编辑作用域（R01/R02/R03/R04/R08/B15 + 默认日历）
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
  await E(`DS.state.theme='light'; DS.state.view='settings'; DS.state.settings={open:true,section:'calendar',edit:null}; DS.persist(); DS.render();`);
  const click = (sel) => E(`(function(){const el=document.querySelector(${JSON.stringify(sel)}); if(!el) return 'missing'; el.click(); return 'ok';})()`);
  const ovBtn = (sel) => E(`(function(){const ov=document.querySelector('.ov')||document.querySelector('.mob'); if(!ov) return 'no-overlay'; const el=ov.querySelector(${JSON.stringify(sel)}); if(!el) return 'no-btn'; el.click(); return 'ok';})()`);
  const lastToast = () => E(`(function(){const t=Array.from(document.querySelectorAll('.toast')); const m=t.length&&t[t.length-1].querySelector('.msg'); return m?m.textContent:null;})()`);
  const lastUndo = () => E(`(function(){const t=Array.from(document.querySelectorAll('.toast')); const u=t.length&&t[t.length-1].querySelector('[data-act]'); if(u){u.click(); return 'undo';} return 'none';})()`);

  /* ---------- setup calendars A/B with real content via the model + settings UI ---------- */
  const setup = await E(`(function(){
    const A = { id:'calA', name:'日历 A', color:'#5F7183', dcolor:'#5F7183' };
    const B = { id:'calB', name:'日历 B', color:'#A8481E', dcolor:'#A8481E' };
    DS.D.calendars.push(A, B);
    const tag = { id:'tgA', name:'A 标签', color:'#7D5416' };
    DS.D.tags.push(tag);
    const parent = { id:'pA', title:'父待办 A', notes:'父备注', cal:'calA', priority:1, tags:['tgA'], due:{hasTime:false, date:DS.U.TODAY, time:null}, repeat:null,
      allocs:[{ id:'aA1', date:DS.U.TODAY, start:'14:00', end:'15:00' }], reminders:[], subtasks:[], attach:[], done:false };
    const child1 = { id:'cA1', title:'子任务 1', notes:'', cal:'calA', priority:0, tags:[], due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], reminders:[], subtasks:[], attach:[], done:false, parentId:'pA' };
    const child2 = { id:'cA2', title:'子任务 2', notes:'', cal:'calA', priority:0, tags:['tgA'], due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], reminders:[], subtasks:[], attach:[], done:false, parentId:'cA1' };
    const evA = { id:'evA', title:'A 的日程', notes:'', loc:'', cal:'calA', tags:['tgA'], start:DS.U.TODAY+'T16:00', end:DS.U.TODAY+'T17:00', allDay:false, repeat:null, reminders:[], exdates:[], attach:[] };
    const evB = { id:'evB', title:'B 的日程', notes:'', cal:'calB', tags:[], start:DS.U.TODAY+'T18:00', end:DS.U.TODAY+'T19:00', allDay:false, repeat:null, reminders:[], exdates:[], attach:[] };
    DS.D.todos.push(parent, child1, child2);
    DS.D.events.push(evA, evB);
    DS.persist(); DS.render();
    return { todos: DS.D.todos.length, events: DS.D.events.length };
  })()`);
  log('D SETUP', J(setup));
  await E(`DS.state.view='settings'; DS.state.settings={open:true,section:'calendar',edit:null}; DS.persist(); DS.render();`);
  await step(300);
  /* open calendar A edit and delete → move to trash */
  await E(`(function(){const r=document.querySelector('[data-caledit="calA"]'); if(!r) return 'no-row'; r.click(); return 'ok';})()`);
  await step(300);
  log('D EDIT', await click('[data-cdel]'));
  await step(300);
  log('D CHOICE', await ovBtn('[data-trash]'));
  await step(250);
  log('D CONFIRM', await ovBtn('[data-ok]'));
  await step(350);
  const r01 = await E(`(function(){
    const A = DS.cal('calA');
    const inA = DS.D.todos.filter(function(t){return t.cal==='calA';}).length + DS.D.events.filter(function(e){return e.cal==='calA';}).length;
    const B = { todos: DS.D.todos.filter(function(t){return t.cal==='calB';}).map(function(t){return t.id;}), events: DS.D.events.filter(function(e){return e.cal==='calB';}).map(function(e){return e.id;}) };
    /* every trashed/ living object must belong to A exactly once; B never copied */
    const trash = DS.D.trash.map(function(x){ const o=x.todo||x.event; return { id:o&&o.id, title:o&&o.title, cal:o&&o.cal, kids:(x.children||[]).map(function(c){return c.id;}) }; });
    const trashedB = trash.filter(function(x){return x.cal==='calB';});
    const idsInTrash = trash.map(function(x){return x.id;});
    return { calAExists: !!A, remainingInA: inA, B: B, trash: trash, trashedB: trashedB, dupIds: idsInTrash.length - new Set(idsInTrash).size, toast: '${''}' };
  })()`);
  log('R01/R02 DELETE', J(r01));
  log('R01 TOAST', await lastToast());
  /* undo restores everything */
  log('R01 UNDO', await lastUndo());
  await step(400);
  const r01b = await E(`(function(){
    const A = DS.cal('calA');
    const ids = ['pA','cA1','cA2','evA'].map(function(id){
      const t = DS.todo(id), e = DS.ev(id);
      return { id:id, live: !!(t||e), cal:(t?t.cal:e&&e.cal), parent: t?t.parentId||null:null, allocs: t?((t.allocs||[]).length):null, tags: t?(t.tags||[]):(e&&e.tags) };
    });
    return { calA: !!A, ids: ids, dupTodo: DS.D.todos.filter(function(x){return x.id==='pA';}).length, dupEv: DS.D.events.filter(function(x){return x.id==='evA';}).length,
      B: DS.D.todos.filter(function(t){return t.cal==='calB';}).length + DS.D.events.filter(function(e){return e.cal==='calB';}).length,
      trash: DS.D.trash.length };
  })()`);
  log('R01 RESTORED', J(r01b));

  /* ---------- R03: deleting a parent todo takes the whole subtree, no orphan ---------- */
  const r03 = await E(`(function(){
    DS.state.view='settings'; DS.state.settings={open:true,section:'todo',edit:null}; DS.persist(); DS.render();
    DS.trashTodo('pA');
    const kids = DS.D.todos.filter(function(x){return x.parentId==='pA'||x.parentId==='cA1';}).map(function(x){return x.id;});
    const item = DS.D.trash.find(function(x){return x.todo && x.todo.id==='pA';});
    return { orphans: kids, itemKids: item ? (item.children||[]).map(function(c){return c.id;}) : null, toastTitle: !!item };
  })()`);
  log('R03 TRASH', J(r03));
  const r03b = await E(`(function(){
    /* undo via the real toast button */
    const t=Array.from(document.querySelectorAll('.toast'));
    const u=t.length&&t[t.length-1].querySelector('[data-act]'); if(u){u.click();}
    return true;
  })()`);
  await step(400);
  log('R03 UNDO', J(await E(`(function(){
    const ids=['pA','cA1','cA2'].map(function(id){ const t=DS.todo(id); return id+':'+!!t; });
    return { ids:ids, trash:DS.D.trash.length };
  })()`)));
  /* permanent delete mentions children and removes the subtree item */
  const r03c = await E(`(function(){
    DS.trashTodo('pA');
    const item = DS.D.trash.find(function(x){return x.todo && x.todo.id==='pA';});
    DS.state.view='settings'; DS.state.settings={open:true,section:'trash',edit:null}; DS.persist(); DS.render();
    const b = document.querySelector('[data-trd="'+item.id+'"]');
    if(!b) return 'no-perm-btn';
    b.click(); return item.id;
  })()`);
  await step(300);
  const r03d = await E(`(function(){
    const ov=document.querySelector('.ov'); return { open:!!ov, body: ov ? ov.innerText.slice(0,200) : null };
  })()`);
  log('R03 PERM', J(r03d));
  log('R03 PERM OK', await ovBtn('[data-ok]'));
  await step(350);
  log('R03 PERM RESULT', J(await E(`(function(){return { trash:DS.D.trash.length, parent: !!DS.todo('pA'), kids: DS.D.todos.filter(function(x){return x.id==='cA1'||x.id==='cA2';}).length };})()`)));
  /* restore state: put the A tree back for later checks */
  await E(`(function(){
    const tr = DS.D.trash.find(function(x){return x.todo && x.todo.id==='pA';});
    /* it was permanently removed; recreate a fresh subtree for the later tag tests */
    DS.D.todos.push({ id:'pB', title:'父待办 B', notes:'', cal:'calA', priority:1, tags:['tgA'], due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], reminders:[], subtasks:[], attach:[], done:false });
    DS.D.todos.push({ id:'cB1', title:'子 B1', notes:'', cal:'calA', priority:0, tags:['tgA'], due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], reminders:[], subtasks:[], attach:[], done:false, parentId:'pB' });
    DS.D.events.push({ id:'evA2', title:'A2 日程', notes:'', loc:'', cal:'calA', tags:['tgA'], start:DS.U.TODAY+'T20:00', end:DS.U.TODAY+'T21:00', allDay:false, repeat:null, reminders:[], exdates:[], attach:[] });
    DS.persist(); return true;
  })()`);

  /* ---------- R04: deleting a tag cleans live AND trashed copies, restore has no ghost ---------- */
  const r04 = await E(`(function(){
    DS.trashTodo('pB');
    DS.trashEvent('evA2');
    const tagId='tgA';
    DS.state.view='settings'; DS.state.settings={open:true,section:'tags',edit:tagId}; DS.persist(); DS.render();
    const del = document.querySelector('[data-tdel]');
    if(!del) return 'no-del';
    del.click(); return { trash:DS.D.trash.length, tagRefsBefore: DS.D.trash.map(function(x){ const o=x.todo||x.event; return o? (o.tags||[]):[]; }) };
  })()`);
  log('R04 OPEN', J(r04));
  await step(300);
  log('R04 CONFIRM', await ovBtn('[data-ok]'));
  await step(350);
  const r04b = await E(`(function(){
    const refs = DS.D.trash.map(function(x){ const o=x.todo||x.event; return { id:o&&o.id, tags: (o&&o.tags)||[], kids:(x.children||[]).map(function(c){return {id:c.id, tags:c.tags};}) }; });
    return { tag:!!DS.tag('tgA'), refs:refs };
  })()`);
  log('R04 CLEANED', J(r04b));
  /* restore one trashed item and open its detail: no ghost tag */
  const r04c = await E(`(function(){
    DS.state.view='settings'; DS.state.settings={open:true,section:'trash',edit:null}; DS.persist(); DS.render();
    const row = document.querySelector('[data-trr]');
    if(!row) return 'no-row';
    row.click(); return row.dataset.trr;
  })()`);
  await step(350);
  const r04d = await E(`(function(){
    const p = DS.todo('pB')||DS.ev('evA2');
    const kids = DS.D.todos.filter(function(x){return x.parentId==='pB';});
    return { restored: p && p.id, tags: p && (p.tags||[]), kidTags: kids.map(function(k){return k.tags;}), ghostChip: (function(){ const ch=document.querySelectorAll('.chip .sw'); return ch.length; })() };
  })()`);
  log('R04 RESTORED', J(r04d));
  /* undo the tag deletion for the rest of the run */
  log('R04 UNDO', await lastUndo());
  await step(300);

  /* ---------- R08 / B15: occurrence edits never write the series; back-and-forth keeps the date ---------- */
  await E(`(function(){
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=DS.U.TODAY; DS.state.settings.open=false;
    const e=DS.ev('e5'); e.notes='系列备注'; e.attach=[{id:'af1', name:'系列附件.txt', size:10, remote:true}];
    DS.persist(); DS.render();
    const occ = DS.U.addD(DS.U.TODAY, 7);
    DS.openEventDetail('e5', occ); DS.render(); return occ;
  })()`).then((occ) => { globalThis.__occ = occ; });
  const OCCD = await E(`(function(){ const d=DS.state.detail; return d && d.date; })()`);
  await step(300);
  const r08 = await E(`(function(){
    const pane = document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const notes = pane.querySelector('[data-notes]');
    const rm = pane.querySelector('[data-rmfile]');
    return { occDate: DS.state.detail && DS.state.detail.date, notesRO: notes && notes.readOnly, rmDisabled: rm && rm.disabled, rmPresent: !!rm, titleRO: pane.querySelector('[data-title]').readOnly };
  })()`);
  log('R08 LAYOUT', J(r08));
  const r08b = await E(`(function(){
    const pane = document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const notes = pane.querySelector('[data-notes]'); notes.click();
    const e = DS.ev('e5');
    return { notes: e.notes, toast: Array.from(document.querySelectorAll('.toast .msg')).slice(-1).map(function(x){return x.textContent;})[0] };
  })()`);
  log('R08 CLICK NOTES', J(r08b));
  /* click the remove attachment affordance if present, otherwise verify it is absent */
  const r08c = await E(`(function(){
    const pane = document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const rm = pane.querySelector('[data-rmfile]');
    const before = (DS.ev('e5').attach||[]).length;
    if (rm) rm.click();
    const after = (DS.ev('e5').attach||[]).length;
    return { before:before, after:after, changed: before!==after, note: rm ? 'remove-btn-present' : 'no-remove-btn' };
  })()`);
  log('R08 ATTACH', J(r08c));
  /* back to series, then back to this occurrence */
  await click('[data-series]'); await step(300);
  const b15a = await E(`(function(){const d=DS.state.detail; return {scope:d.date};})()`);
  log('B15 SERIES', J(b15a));
  await click('[data-series]'); await step(300);
  const b15b = await E(`(function(){const d=DS.state.detail; return {scope:d.date};})()`);
  log('B15 BACK', J(b15b));
  await E(`DS.closeDetail();`); await step(200);

  /* series scope really writes, and the occurrence remains unchanged */
  await E(`(function(){ DS.openEventDetail('e5', ${JSON.stringify(OCCD)}); return true; })()`);
  await step(300);
  await click('[data-series]'); await step(300);
  await E(`(function(){
    const pane = document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const notes = pane.querySelector('[data-notes]'); notes.value='改过的系列备注'; notes.dispatchEvent(new Event('change',{bubbles:true})); return DS.ev('e5').notes;
  })()`);
  log('SERIES WRITE', await E(`DS.ev('e5').notes`));
  await E(`DS.closeDetail();`); await step(200);

  /* ---------- default calendar deletion asks for a replacement ---------- */
  const dflt = await E(`(function(){
    /* make a fresh calendar the default, then delete it */
    DS.D.calendars.push({ id:'calC', name:'日历 C', color:'#5E7A64', dcolor:'#5E7A64' });
    DS.D.defaultCal = 'calC';
    DS.persist();
    DS.state.view='settings'; DS.state.settings={open:true,section:'calendar',edit:'calC'}; DS.render();
    const del = document.querySelector('[data-cdel]');
    if(!del) return 'no-del';
    del.click(); return 'clicked';
  })()`);
  log('DEFAULT SETUP', J(dflt));
  await step(350);
  const dflt2 = await E(`(function(){
    const ov=document.querySelector('.ov');
    return ov ? { title:(ov.querySelector('.ov-h b')||{}).textContent, body: ov.innerText.slice(0,240), choices: Array.from(ov.querySelectorAll('[data-ndef]')).map(function(x){return x.dataset.ndef;}) } : { noDialog:true, defaultCal: DS.D.defaultCal, calC: !!DS.cal('calC') };
  })()`);
  log('DEFAULT ASK', J(dflt2));
  /* pick work as replacement, then confirm deletion of an empty calendar */
  await ovBtn('[data-ndef="work"]');
  await step(350);
  log('DEFAULT RESULT', J(await E(`(function(){ return { defaultCal: DS.D.defaultCal, calC: !!DS.cal('calC'), toast: Array.from(document.querySelectorAll('.toast .msg')).slice(-1).map(function(x){return x.textContent;})[0] };})()`)));

  log('ERRORS', JSON.stringify(b.logs.filter((l) => l.level === 'exception' || l.level === 'error').slice(0, 6)));
};

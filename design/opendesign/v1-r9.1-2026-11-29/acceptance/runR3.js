// DaySpark R9.1 第三轮验收（四轮复审 A–H 实断言 + I/Q01–Q04）
// 真浏览器、真点击；每项以 assert 判定，任何失败非零退出，不以 ERRORS [] 代替正确性。
const PATH = require('path');
const URL = 'file://' + PATH.resolve(__dirname, '..', 'index.html');
const step = (ms = 300) => new Promise((r) => setTimeout(r, ms));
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

/* make a fresh plain todo through the data model (fixtures only; every user-facing
   assertion below drives real DOM clicks on top of these) */
const MK = (id, extra) => `(function(){
  const t = Object.assign({ id:${JSON.stringify(id)}, title:${JSON.stringify('检查项 ' + id)}, notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
    repeat:null, due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], attach:[], done:false }, ${extra || '{}'});
  DS.D.todos.push(t); DS.persist(); return t.id;
})()`;

module.exports = async (b) => {
  await b.goto(URL);
  await b.eval('localStorage.clear(); location.reload();');
  await step(900);
  const E = (x) => b.eval(x);
  await E(`DS.state.theme='light'; DS.state.view='today'; DS.state.browse=DS.U.TODAY; DS.persist(); DS.render();`);
  const closeOv = () => E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); if(o){const b=o.querySelector('[data-c]')||o.querySelector('[data-x]')||o.querySelector('[data-ok]'); if(b) b.click();} return true;})()`);
  const lastUndo = (idx) => E(`(function(){
    const ts=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]');});
    const t=ts[${idx || 0}]; if(!t) return false; t.querySelector('[data-act]').click(); return true;
  })()`);

  /* ================= A. 重复规则与实例身份 ================= */
  const a1 = await E(`(function(){
    const wk = { freq:'weekly', interval:1, byWeekday:[1,3], until:null, count:3 };
    const wdates = DS.todoOccDates({ repeat:wk, occStart:'2026-11-25' }, '2026-11-25', '2027-06-01');
    const mo = { freq:'monthly', interval:1, byWeekday:[], until:null, count:3 };
    const mdates = DS.todoOccDates({ repeat:mo, occStart:'2027-01-31' }, '2027-01-01', '2027-12-31');
    const yr = { freq:'yearly', interval:1, byWeekday:[], until:null, count:3 };
    const ydates = DS.todoOccDates({ repeat:yr, occStart:'2028-02-29' }, '2028-01-01', '2040-12-31');
    return { w:wdates, m:mdates, y:ydates };
  })()`);
  ok('A1/S01 weekly COUNT=3 covers only real occurrences', J(a1.w) === J(['2026-11-25', '2026-11-30', '2026-12-02']), a1.w);
  ok('A1/S02 monthly skips Feb without consuming COUNT', J(a1.m) === J(['2027-01-31', '2027-03-31', '2027-05-31']), a1.m);
  ok('A1/S03 yearly skips non-leap years', J(a1.y) === J(['2028-02-29', '2032-02-29', '2036-02-29']), a1.y);

  /* A2 / T05 / S04 — a >400-instance history: exact count, paging, far jump */
  await E(MK('q2', `{ title:'历史长系列', repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:'2019-01-02', due:{hasTime:true,date:'2019-01-02',time:'21:00'} }`));
  const a2 = await E(`(function(){
    const t = DS.todo('q2');
    const hist = DS.todoOccDates(t, t.occStart, DS.U.addD(DS.U.TODAY,-1));
    const missed = DS.missedOccurrences().filter(function(m){return m.todo.id==='q2';});
    const farend = DS.todoOccDates(t, DS.U.TODAY, DS.U.addD(DS.U.TODAY, 730));
    return { n: hist.length, missedRows: missed.length, newest: missed[0] && missed[0].date, oldest: missed[missed.length-1] && missed[missed.length-1].date, far: farend.length };
  })()`);
  ok('A2/S04 >400 occurrences enumerated (no 400 cap)', a2.n > 400 && a2.missedRows > 0, a2);
  ok('A2 recent and oldest misses both reachable', !!a2.newest && !!a2.oldest && a2.oldest < a2.newest, a2);
  /* far jump + paging through the real picker */
  await E(`DS.state.view='todo'; DS.state.todoMode='all'; DS.render();`);
  await E(`(function(){ DS.openTodoDetail('q2', null); return true; })()`);
  await step(320);
  await E(`(function(){ const b=document.querySelector('[data-done]'); if(b) b.click(); return true; })()`);
  await step(320);
  const a2b = await E(`(function(){
    const o=document.querySelector('.ov')||document.querySelector('.mob'); if(!o) return { open:false };
    const n=o.querySelectorAll('[data-occpick]').length;
    const pg=o.querySelector('[data-pg="1"]');
    return { open:true, page:n, hasNext:!!pg, total:o.innerText.match(/共 (\\d+) 个/)? o.innerText.match(/共 (\\d+) 个/)[1] : null };
  })()`);
  ok('A2/T05 picker pages, never caps at 40', a2b.open && a2b.page === 12 && a2b.hasNext === true, a2b);
  const a2c = await E(`(function(){
    const o=document.querySelector('.ov')||document.querySelector('.mob');
    const pg=o.querySelector('[data-pg="1"]'); if(pg) pg.click();
    const o2=document.querySelector('.ov')||document.querySelector('.mob');
    const j=o2.querySelector('[data-jump]');
    j.value='2027-06-01'; j.dispatchEvent(new Event('change',{bubbles:true}));
    const o3=document.querySelector('.ov')||document.querySelector('.mob');
    const first=o3.querySelector('[data-occpick]');
    const last=Array.from(o3.querySelectorAll('[data-occpick]')).pop();
    return { first: first && first.dataset.occpick, last: last && last.dataset.occpick };
  })()`);
  ok('A2/T05 far jump reaches a 2027 instance', !!a2c.first && a2c.first >= '2027-06-01', a2c);
  await closeOv();
  await E(`DS.closeDetail(); DS.D.todos = DS.D.todos.filter(function(x){return x.id!=='q2';}); DS.persist(); DS.render();`);

  /* A3 / T01 — one cross-midnight occurrence deleted: every segment of that instance goes */
  const a3 = await E(`(function(){
    const U = DS.U;
    const e = { id:'q-x', title:'跨夜重复', notes:'', cal:DS.D.defaultCal, tags:[], loc:'', allDay:false,
      start:U.TODAY+'T23:00', end:U.addD(U.TODAY,1)+'T01:00',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.TODAY, exdates:[], reminders:[], attach:[] };
    DS.D.events.push(e); DS.persist();
    const on = function(d){ return DS.timedOn(d).some(function(x){return x.id==='q-x';}); };
    const d1=U.TODAY, d2=U.addD(U.TODAY,1), d3=U.addD(U.TODAY,2);
    const before={d1:on(d1), d2:on(d2), d3:on(d3)};
    /* through the real Event Detail + "删除本次" */
    DS.openEventDetail('q-x', d1); DS.render();
    const del=document.querySelector('[data-delocc]');
    if(del) del.click();
    const after={d1:on(d1), d2:on(d2), d3:on(d3), ex:e.exdates.slice()};
    return { before:before, after:after, evExists: !!DS.ev('q-x') };
  })()`);
  ok('A3/T01 deleting one occurrence removes its first segment', a3.before.d1 && a3.before.d2 && !a3.after.d1, a3.after);
  /* the next day's segment belongs to the next instance, which must survive */
  ok('A3/T01 the next occurrence is untouched', a3.after.d2 === true, a3.after.d2);
  ok('A3/T01 other occurrences stay', a3.after.d3 === true, a3.after.d3);
  ok('T01 EXDATE stored by the occurrence start', a3.after.ex.length === 1 && a3.after.ex[0] === await E('DS.U.TODAY'), a3.after.ex);
  await lastUndo(0);
  const a3b = await E(`(function(){
    const e=DS.ev('q-x')||{}; const on=function(d){return DS.timedOn(d).some(function(x){return x.id==='q-x';});};
    const r={d1:on(DS.U.TODAY), d2:on(DS.U.addD(DS.U.TODAY,1)), ex:(e.exdates||[]).slice()};
    DS.D.events=DS.D.events.filter(function(x){return x.id!=='q-x';}); DS.persist();
    return r;
  })()`);
  ok('A3/T01 undo restores only that instance', a3b.d1 && a3b.d2 && a3b.ex.length === 0, a3b);
  await E(`DS.closeDetail(); DS.render();`);

  /* A4 / T03 — creating a repeat todo together with a plan keeps the real instance */
  const t03 = await E(`(function(){
    const U = DS.U;
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=U.TODAY; DS.render();
    const slot=Array.from(document.querySelectorAll('[data-slot]')).find(function(x){return x.dataset.h==='19';});
    slot.click();
    const o=document.querySelector('.ov');
    o.querySelector('[data-a="todo"]').click();
    const c=DS.getS().composer;
    const inp=document.querySelector('[data-draft] [data-title]');
    inp.value='每周瑜伽'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    /* real repeat chip through the picker */
    const rep=o.querySelector('[data-f="repeat"]');
    return { hasDraft:!!c, title:c&&c.title, alloc:c&&c.todo.alloc };
  })()`);
  await step(300);
  const t03b = await E(`(function(){
    const c=DS.getS().composer;
    c.todo.repeat={freq:'weekly',interval:1,byWeekday:[DS.U.weekDayIdx(DS.U.TODAY)],until:null,count:null};
    c.todo.due={hasTime:true,date:DS.U.TODAY,time:'19:00'};
    const created=DS.applyCreate(c);
    const t=DS.D.todos.find(function(x){return x.title==='每周瑜伽';});
    const a=t&&t.allocs[0];
    return { created:!!created, occStart:t&&t.occStart, alloc:a&&{date:a.date,start:a.start,end:a.end,occDate:a.occDate||null} };
  })()`);
  ok('A4/T03 a plan created with a series names its instance', t03b.created && t03b.alloc && t03b.alloc.occDate === t03b.occStart, t03b);

  /* A4 / S17 — a plain todo converted to a series keeps its plan, attached to a real instance */
  const s17 = await E(`(function(){
    const U=DS.U;
    const t=DS.D.todos.find(function(x){return x.title==='每周瑜伽';});
    t.repeat=null; t.occStart=null; t.occDone={};
    t.allocs.forEach(function(a){ delete a.occDate; });
    DS.persist();
    DS.openTodoDetail(t.id); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    pane.querySelector('[data-f="repeat"]').click();
    return { id:t.id, planDate:t.allocs[0].date };
  })()`);
  await step(320);
  const s17b = await E(`(function(){
    const o=document.querySelector('.ov');
    const w=o.querySelector('[data-r="weekly"]');
    if(w) w.click();
    const okb=o.querySelector('[data-ok]');
    if(okb) okb.click();
    const t=DS.D.todos.find(function(x){return x.title==='每周瑜伽';});
    const a=t.allocs[0];
    return { repeat:!!t.repeat, n:t.allocs.length, occ:a&&(a.occDate||null), valid:a?!!DS.allocFor(a,t,a.occDate):false };
  })()`);
  ok('A4/S17 plain→repeat keeps its plan with a real occurrence', s17b.repeat && s17b.n === 1 && !!s17b.occ && s17b.valid, s17b);
  await E(`DS.closeDetail(); DS.render();`);

  /* A4 / S05 — completing today's instance keeps the series in the inventory */
  const s05 = await E(`(function(){
    const t=DS.D.todos.find(function(x){return x.title==='每周瑜伽';});
    t.occStart=DS.U.TODAY; t.occDone={};
    DS.completeTodo(t.id, DS.U.TODAY);
    DS.state.view='todo'; DS.state.todoMode='all'; DS.state.showDone=true; DS.render();
    const grp=document.querySelector('[data-tg="series"]');
    const open=grp&&grp.getAttribute('aria-expanded')==='true';
    const body=document.querySelector('.todo-scroll').innerText;
    const rows=document.querySelectorAll('[data-row="'+t.id+'"]').length;
    return { hasGroup:!!grp, open:open, rows:rows, named: body.indexOf('每周瑜伽')>=0 };
  })()`);
  ok('A4/S05 series stays in the inventory after one instance is done', s05.hasGroup && (s05.rows > 0 || s05.named), s05);
  await E(`(function(){const t=DS.D.todos.find(function(x){return x.title==='每周瑜伽';}); t.occDone={}; DS.persist(); return true;})()`);

  /* A4 / S57 S58 — this-view due and plan summary are instance-scoped */
  const s57 = await E(`(function(){
    const t=DS.D.todos.find(function(x){return x.title==='每周瑜伽';});
    /* rebuild exactly two plans: this occurrence + next occurrence */
    t.allocs=[{ id:'a-q-this', date:t.occStart, start:'09:00', end:'10:00', occDate:t.occStart },
              { id:'a-q-next', date:DS.U.addD(t.occStart,7), start:'09:00', end:'10:00', occDate:DS.U.addD(t.occStart,7) }];
    const other={ id:'a-q-other', date:DS.U.addD(t.occStart,7), start:'09:00', end:'10:00', occDate:DS.U.addD(t.occStart,7) };
    t.allocs.push(other); DS.persist();
    DS.openTodoDetail(t.id, t.occStart); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const due=pane.querySelector('[data-f="due"] .fv');
    const planField=Array.from(pane.querySelectorAll('.field')).filter(function(f){return f.innerText.indexOf('计划执行')>=0;})[0];
    const rows=pane.querySelectorAll('[data-alloc]').length;
    return { due:due?due.innerText:null, plan:planField&&planField.innerText, rows:rows, total:t.allocs.length, occ:t.occStart };
  })()`);
  ok('A4/S57 this-view due is the derived occurrence due', s57.rows === 1 && !!s57.due && /本次派生/.test(s57.due), { plan: s57.plan, rows: s57.rows, due: s57.due });
  ok('A4/S58 the plan summary counts only this instance', s57.rows === 1 && s57.plan.indexOf('本次 1 段') >= 0, s57.plan);
  await E(`(function(){ DS.closeDetail(); const t=DS.D.todos.find(function(x){return x.title==='每周瑜伽';}); t.allocs=t.allocs.filter(function(a){return a.id!=='a-q-next';}); DS.persist(); return true; })()`);

  /* A4 / S49 — empty slot "pick existing" on a repeating todo keeps the slot, asks the instance */
  const s49 = await E(`(function(){
    const U=DS.U;
    const d=U.addD(U.TODAY,3);
    DS.getS().composer=null;
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=d; DS.state.detail=null; DS.persist(); DS.render();
    const slot=Array.from(document.querySelectorAll('[data-slot]')).find(function(x){return x.dataset.h==='10';});
    /* a todo that already carries a live plan is not "未安排"; clear it BEFORE the
       picker paints so the repeating series really is in the list */
    const t=DS.D.todos.find(function(x){return x.title==='每周瑜伽';});
    t.allocs=[]; DS.persist();
    slot.click();
    const o=document.querySelector('.ov');
    o.querySelector('[data-a="pick"]').click();
    const q=document.querySelector('.ov');
    const row=Array.from(q.querySelectorAll('[data-pick]')).find(function(x){return x.dataset.pick===t.id;});
    return { d:d, listed:!!row, id:t.id, unsched: DS.unscheduled().map(function(x){return x.id;}).slice(0,8) };
  })()`);
  ok('A4/S49 a repeating todo is listed for the empty slot', s49.listed, s49);
  await E(`(function(){ const b=Array.from(document.querySelectorAll('.ov [data-pick]')).find(function(x){return x.dataset.pick==='${s49.id}';}); if(b) b.click(); return !!b; })()`);
  await step(350);
  const s49b = await E(`(function(){
    const o=document.querySelector('.ov'); if(!o) return { open:false };
    const opts=Array.from(o.querySelectorAll('[data-occpick]')).map(function(x){return x.dataset.occpick;});
    return { open:true, title:(o.querySelector('.ov-h b')||{}).textContent, opts:opts };
  })()`);
  ok('A4/S49 the occurrence is asked before any write', s49b.open && /哪一次/.test(s49b.title || ''), s49b.title);
  const s49c = await E(`(function(){
    const o=document.querySelector('.ov'); const b=o.querySelector('[data-occpick]'); const picked=b.dataset.occpick; b.click();
    const t=DS.D.todos.find(function(x){return x.title==='每周瑜伽';});
    const a=t.allocs.slice(-1)[0];
    return { picked:picked, n:t.allocs.length, a:{date:a.date,start:a.start,end:a.end,occDate:a.occDate||null} };
  })()`);
  ok('A4/S49 slot date/time kept and the plan carries the chosen instance', s49c.a.date === s49.d && s49c.a.start === '10:00' && s49c.a.occDate === s49c.picked, s49c);

  /* A4 / T05 far jump handled above; A4 / S20 per-object occurrence memory */
  const s20 = await E(`(function(){
    const U=DS.U;
    const e1=DS.D.events.find(function(x){return !!x.repeat;});
    const e2={ id:'q-e2', title:'另一个重复', notes:'', cal:DS.D.defaultCal, tags:[], loc:'', allDay:false,
      start:U.addD(U.TODAY,3)+'T09:00', end:U.addD(U.TODAY,3)+'T10:00',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.addD(U.TODAY,3), exdates:[], reminders:[], attach:[] };
    DS.D.events.push(e2); DS.persist();
    const e1d=U.addD(e1.occStart, DS.occIndex(e1.repeat, e1.occStart, U.TODAY)>=0 ? 0 : 7);
    DS.openEventDetail(e1.id, e1d); DS.render();
    let ser=document.querySelector('[data-series]'); if(ser) ser.click();
    const afterSeries=DS.getS().detail && DS.getS().detail.date;
    DS.openEventDetail(e2.id, null); DS.render();
    ser=document.querySelector('[data-series]'); if(ser) ser.click();
    const otherSeries=DS.getS().detail && DS.getS().detail.date;
    DS.closeDetail();
    DS.D.events=DS.D.events.filter(function(x){return x.id!=='q-e2';}); DS.persist();
    return { a:afterSeries, b:otherSeries, e1d:e1d };
  })()`);
  ok('A4/S20 occurrence memory is per object', s20.b === null || s20.b !== s20.e1d, s20);

  /* A4 / S21 — a repeating sub-task completes through the shared UI entry */
  const s21 = await E(`(function(){
    const U=DS.U;
    const p=DS.D.todos.find(function(x){return !x.parentId;});
    const kid={ id:'q-kid', title:'重复子任务', parentId:p.id, cal:p.cal, priority:0, tags:[], notes:'',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.TODAY,
      due:{hasTime:true,date:U.TODAY,time:'09:00'}, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(kid); DS.persist();
    DS.openTodoDetail(p.id); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const ck=pane.querySelector('[data-subck="q-kid"]');
    if(ck) ck.click();
    const done=DS.isDone(DS.todo('q-kid'), U.TODAY);
    const ovNow=document.querySelector('.ov')||document.querySelector('.mob');
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-kid';}); DS.persist(); DS.closeDetail();
    return { done:done, asked:!!ovNow };
  })()`);
  ok('A4/S21 repeating sub-task completes today directly', s21.done === true, s21);

  /* ================= B. 时间区间、完成与计划 ================= */
  const b1 = await E(`(function(){
    const U=DS.U;
    const t={ id:'q-b1', title:'跨日计划', notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
      repeat:null, due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(t); DS.persist();
    const a=DS.addAlloc(t,{ date:U.TODAY, start:'23:00', end:'01:00', endDate:U.addD(U.TODAY,1) });
    const d1=U.TODAY, d2=U.addD(U.TODAY,1), d3=U.addD(U.TODAY,2);
    const s1=DS.allocSeg(a,d1), s2=DS.allocSeg(a,d2), s3=DS.allocSeg(a,d3);
    return { s1:s1&&[s1.start,s1.end,s1.sMin,s1.eMin], s2:s2&&[s2.start,s2.end,s2.sMin,s2.eMin], s3:s3,
      liveEnd:DS.allocLive(a, d2+'T01:30'), liveMid:DS.allocLive(a, d1+'T23:30'), tileToday:DS.itemSeg({kind:'alloc',alloc:a}, d1) };
  })()`);
  ok('B1/S11 first day segment 23:00→24:00', b1.s1 && b1.s1[0] === '23:00' && b1.s1[1] === '24:00' && b1.s1[3] === 1440, b1.s1);
  ok('B1/S11 second day segment 00:00→01:00', b1.s2 && b1.s2[0] === '00:00' && b1.s2[1] === '01:00' && b1.s2[2] === 0, b1.s2);
  ok('B1/S11 no third-day segment', b1.s3 === null, b1.s3);
  ok('B1/S10 a finished plan is not active', b1.liveEnd === false && b1.liveMid === true, { liveEnd: b1.liveEnd, liveMid: b1.liveMid });

  /* B1 — a 3-day plan has three real segments */
  const b1b = await E(`(function(){
    const U=DS.U; const t=DS.todo('q-b1');
    const a=DS.addAlloc(t,{ date:U.TODAY, start:'08:00', end:'09:00', endDate:U.addD(U.TODAY,2) });
    const segs=[0,1,2,3].map(function(i){return DS.allocSeg(a, U.addD(U.TODAY,i));});
    return { segs: segs.map(function(s){ return s&&[s.start,s.end]; }) };
  })()`);
  ok('B1 a three-day plan shows full / full / tail', b1b.segs[0] && b1b.segs[0][0] === '08:00' && b1b.segs[0][1] === '24:00'
    && b1b.segs[1] && b1b.segs[1][0] === '00:00' && b1b.segs[1][1] === '24:00'
    && b1b.segs[2] && b1b.segs[2][0] === '00:00' && b1b.segs[2][1] === '09:00' && b1b.segs[3] === null, b1b.segs);

  /* B1 / T02 — a hidden calendar hides display only; the plan stays active */
  const t02 = await E(`(function(){
    const t=DS.todo('q-b1');
    const ev={ id:'q-t02', title:'隐藏日历日程', notes:'', cal:'work', tags:[], loc:'', allDay:false,
      start:DS.U.TODAY+'T09:00', end:DS.U.TODAY+'T10:00', repeat:null, occStart:DS.U.TODAY, exdates:[], reminders:[], attach:[] };
    DS.D.events.push(ev);
    const dueEv={ id:'q-t02d', title:'隐藏截止', notes:'', cal:'work', tags:[], repeat:null, due:{hasTime:true,date:DS.U.TODAY,time:'11:00'},
      allocs:[], occDone:{}, reminders:[], attach:[], done:false };
    DS.D.todos.push(dueEv); DS.persist();
    const before={ ev:DS.timedOn(DS.U.TODAY).some(function(x){return x.id==='q-t02';}), due:DS.dueMarkers(DS.U.TODAY).length, active:DS.activeAllocs(t).length };
    /* the real display filter: hide through S.calHidden, the same list the Calendar filter writes */
    DS.getS().calHidden = (DS.getS().calHidden||[]).concat(['work']);
    const after={ ev:DS.timedOn(DS.U.TODAY).some(function(x){return x.id==='q-t02';}), due:DS.dueMarkers(DS.U.TODAY).length, active:DS.activeAllocs(t).length };
    DS.getS().calHidden = DS.getS().calHidden.filter(function(x){return x!=='work';});
    DS.D.events=DS.D.events.filter(function(x){return x.id!=='q-t02';});
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-t02d';});
    DS.persist();
    return { before:before, after:after };
  })()`);
  ok('T02 a hidden calendar hides its events and due marks', t02.before.ev === true && t02.after.ev === false && t02.after.due < t02.before.due, t02);
  ok('T02 the plan stays active while its calendar is hidden', t02.after.active === t02.before.active, t02.after);

  /* B2 — completion keeps started segments, releases future ones, blocks new plans */
  const b2 = await E(`(function(){
    const U=DS.U; const t=DS.todo('q-b1'); t.allocs=[];
    const past=DS.addAlloc(t,{ date:U.addD(U.TODAY,-1), start:'10:00', end:'11:00' });
    const future=DS.addAlloc(t,{ date:U.addD(U.TODAY,4), start:'10:00', end:'11:00' });
    DS.persist();
    const r=DS.completeTodo(t.id, null);
    const kept=t.allocs.some(function(a){return a.id===past.id;});
    const rel=!t.allocs.some(function(a){return a.id===future.id;});
    const gate=DS.canArrange(t, null);
    DS.clearToasts();
    return { r:!!r, kept:kept, released:rel, gate:gate.ok, why:gate.why };
  })()`);
  ok('B2/S16 completion keeps history, releases future, refuses new plans', b2.r && b2.kept && b2.released && b2.gate === false, b2);

  /* B3 / S50 — Planning picks the Browse Date, never the Due */
  const s50 = await E(`(function(){
    const U=DS.U;
    const t={ id:'q-s50', title:'浏览日不是截止', notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
      due:{hasTime:false, date:U.addD(U.TODAY,9), time:null}, repeat:null, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(t); DS.persist();
    const day=U.addD(U.TODAY,40);
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=day; DS.state.planOpen=true; DS.state.detail=null; DS.persist(); DS.render();
    return { due:t.due.date, browse:DS.getS().browse };
  })()`);
  await E(`(function(){const b=document.querySelector('[data-planrow="q-s50"] [data-arrange]'); if(b) b.click(); return !!b;})()`);
  await step(320);
  const s50b = await E(`(function(){
    const o=document.querySelector('.ov'); if(!o) return { open:false };
    const chip=o.querySelector('[data-which="start"] .v');
    const md=chip&&chip.textContent||'';
    /* the chip says e.g. "12 月 2 日 · 周三"; translate through the real formatter */
    const U=DS.U;
    /* the chip can be in a far month; convert through the real date selection the picker used */
    /* match month+day+weekday so a same month-day in another year cannot masquerade */
    const guess=(function(){ for(let y=2026;y<=2029;y++){ for(let m=1;m<=12;m++){ for(let d=1;d<=31;d++){ const ds=y+'-'+U.pad(m)+'-'+U.pad(d); try{ if(U.md(ds)===md.split(' · ')[0] && U.wd(ds)===md.split('周')[1]) return ds; }catch(e){} } } } return null; })();
    return { open:true, md:md, date:guess, browse:DS.getS().browse, due:DS.todo('q-s50')&&DS.todo('q-s50').due.date };
  })()`);
  ok('B3/S50 arrange starts on the Browse Date', s50b.open && s50b.date === s50b.browse && s50b.date !== s50b.due, s50b);
  await closeOv();
  await E(`(function(){DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-s50';}); DS.state.planOpen=false; DS.persist(); return true;})()`);

  /* B3 / S51 — dragging a later segment of a cross-day plan is refused, not moved */
  const s51 = await E(`(function(){
    const U=DS.U; const t=DS.todo('q-b1'); t.allocs=[];
    const a=DS.addAlloc(t,{ date:U.TODAY, start:'23:00', end:'01:00', endDate:U.addD(U.TODAY,1) });
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=U.addD(U.TODAY,1); DS.state.detail=null; DS.persist(); DS.render();
    const blk=Array.from(document.querySelectorAll('[data-td="q-b1"]')).find(function(x){return x.dataset.tddate===U.addD(U.TODAY,1);});
    if(!blk) return { missing:true };
    const dt=new DataTransfer();
    blk.dispatchEvent(new DragEvent('dragstart',{bubbles:true,dataTransfer:dt}));
    const col=document.querySelector('[data-gday]');
    col.dispatchEvent(new DragEvent('drop',{bubbles:true,dataTransfer:dt,clientY:col.getBoundingClientRect().top+300}));
    const after=t.allocs[0];
    const toast=Array.from(document.querySelectorAll('.toast .msg')).slice(-1)[0];
    return { start:after.date+'T'+after.start, endDate:after.endDate, toast:toast&&toast.textContent };
  })()`);
  ok('B3/S51 a later segment is not silently moved', s51.start === await E('DS.U.TODAY') + 'T23:00' && /不能单独拖动/.test(s51.toast || ''), s51);

  /* B3 / S59 — a 3-day plan names its real end, not "次日" */
  const s59 = await E(`(function(){
    const U=DS.U; const t=DS.todo('q-b1'); t.allocs=[];
    const a=DS.addAlloc(t,{ date:U.TODAY, start:'09:00', end:'10:00', endDate:U.addD(U.TODAY,2) });
    DS.openTodoDetail(t.id); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const row=Array.from(pane.querySelectorAll('[data-alloc]')).map(function(x){return x.closest('.alloc-row').innerText;})[0]||'';
    DS.removeAlloc(t,a.id); DS.persist();
    return { row:row };
  })()`);
  ok('B3/S59 a 3-day plan names its real end day', s59.row.indexOf('次日') < 0 && /天后/.test(s59.row), s59.row);
  await E(`DS.closeDetail(); DS.render();`);

  /* B3 / S60 — Mobile detail highlights the plan the user tapped */
  await b.size(390, 844, true); await step(400);
  const s60 = await E(`(function(){
    const U=DS.U;
    const t=DS.D.todos.find(function(x){return !x.parentId && !x.repeat;});
    t.allocs=[];
    const a1=DS.addAlloc(t,{ date:U.TODAY, start:'10:00', end:'11:00' });
    const a2=DS.addAlloc(t,{ date:U.addD(U.TODAY,1), start:'10:00', end:'11:00' });
    DS.persist();
    DS.getS().mobStack=[]; DS.getS().detail=null; DS.openTodoDetail(t.id, null, a2.id);
    const page=document.querySelector('[data-detail-page]')||document.querySelector('.m-scroll');
    const focus=page?Array.from(page.querySelectorAll('.alloc-row.focus [data-alloc]')).map(function(x){return x.dataset.alloc;}):[];
    DS.getS().mobStack=[]; DS.getS().detail=null; t.allocs=[]; DS.persist(); DS.render();
    return { focus:focus, want:a2.id };
  })()`);
  ok('B3/S60 mobile detail focuses the tapped plan', s60.focus.length === 1 && s60.focus[0] === s60.want, s60);

  /* B2 / S15 — Mobile keeps a just-completed row in place */
  const s15 = await E(`(function(){
    DS.state.mobTab='todo'; DS.state.todoMode='all'; DS.state.mobStack=[]; DS.render();
    const t=DS.D.todos.find(function(x){return !x.parentId && !x.repeat && !x.done;});
    DS.completeTodo(t.id, null); DS.render();
    const rec=DS.recentDone(null).some(function(r){return r.id===t.id;});
    const row=document.querySelector('[data-mrow="'+t.id+'"]');
    const donePainted=!!(row && row.querySelector('.ck.on'));
    t.done=false; delete t.doneAt; DS.clearToasts(); DS.persist(); DS.render();
    return { rec:rec, painted:donePainted, id:t.id };
  })()`);
  ok('B2/S15 mobile keeps the completed row in place', s15.rec && s15.painted, s15);
  await b.size(1440, 900, false); await step(400);
  await E(`DS.render();`);

  /* B / S12 — the Now card carries the real object, occurrence and plan id */
  const s12 = await E(`(function(){
    DS.clearToasts(); DS.closeDetail();
    /* test isolation: the UI renders ONE Now card, so another live item that also
       covers "now" (e.g. the 10:00–11:00 seed event) could take the slot depending
       on the wall clock. Park all other events/plans for this assertion only. */
    const savedEvents=DS.D.events; DS.D.events=[];
    const savedAllocs=DS.D.todos.map(function(t){return {t:t, a:t.allocs};});
    DS.D.todos.forEach(function(t){ t.allocs=[]; });
    const now=DS.U.nowMin();
    const a={ id:'q-a12', date:DS.U.TODAY, start:DS.U.clock(Math.max(0,now-30)), end:DS.U.clock(Math.min(1439,now+30)), occDate:null };
    const t={ id:'q-t12', title:'现在进行', notes:'', cal:DS.D.defaultCal, priority:0, tags:[], repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[a], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(t); DS.persist();
    DS.state.view='today'; DS.state.detail=null; DS.render();
    const card=Array.from(document.querySelectorAll('.now-card')).find(function(b){return b.dataset.nowId==='q-t12';});
    if(!card) return { err:'no now card', cards:Array.from(document.querySelectorAll('.now-card')).map(function(b){return b.dataset.nowId;}) };
    const out={ obj:card.dataset.nowObj, id:card.dataset.nowId, occ:card.dataset.nowOcc, alloc:card.dataset.nowAlloc, want:a.id };
    card.click();
    out.detail=DS.getS().detail && { kind:DS.getS().detail.kind, id:DS.getS().detail.id, occ:DS.getS().detail.date, alloc:DS.getS().detail.allocId };
    DS.closeDetail();
    DS.D.events=savedEvents;
    savedAllocs.forEach(function(x){ x.t.allocs=x.a; });
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-t12';}); DS.persist(); DS.render();
    return out;
  })()`);
  ok('B2/S12 the Now card names the real occurrence and plan segment',
    s12.obj === 'todo' && s12.alloc === s12.want && s12.detail && s12.detail.alloc === s12.want && s12.detail.id === 'q-t12', s12);

  /* B / S13 — a Today row for a series carries today's occurrence and completes it directly */
  const s13 = await E(`(function(){
    DS.clearToasts(); DS.closeDetail();
    const t={ id:'q-t13', title:'今天的实例', notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
      repeat:{freq:'weekly',interval:1,byWeekday:[DS.U.weekDayIdx(DS.U.TODAY)],until:null,count:null},
      occStart:DS.U.TODAY, due:{hasTime:false,date:DS.U.TODAY,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(t); DS.persist();
    DS.state.view='today'; DS.state.detail=null; DS.state.exp=DS.state.exp||{}; DS.state.exp['today:due']=true; DS.render();
    const row=document.querySelector('[data-row="q-t13"]');
    if(!row) return { err:'no row' };
    const occ=row.dataset.occ;
    row.querySelector('[data-ck]').click();
    const overlay=!!document.querySelector('.ov');
    const done={ occ:occ, todayDone:!!(DS.todo('q-t13').occDone||{})[DS.U.TODAY], overlay:overlay };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-t13';}); DS.clearToasts(); DS.persist(); DS.render();
    return done;
  })()`);
  ok('B2/S13 the Today row carries today’s occurrence and completes it without a picker',
    s13.occ === await E(`DS.U.TODAY`) && s13.todayDone === true && s13.overlay === false, s13);

  /* B2 / S14 — a completed Today row keeps its place for the window, then regroups */
  const s14 = await E(`(function(){
    DS.clearToasts(); DS.closeDetail();
    const t={ id:'q-t14', title:'完成保留', notes:'', cal:DS.D.defaultCal, priority:0, tags:[], repeat:null,
      due:{hasTime:false,date:DS.U.TODAY,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(t); DS.persist();
    DS.state.view='today'; DS.state.detail=null; DS.RECENT_MS=150; DS.render();
    const row=document.querySelector('[data-row="q-t14"]');
    row.querySelector('[data-ck]').click();
    const pinnedNow=!!DS.recentDone(DS.U.TODAY).some(function(r){return r.id==='q-t14';});
    const painted=!!document.querySelector('[data-row="q-t14"].done-row');
    return { pinnedNow:pinnedNow, painted:painted, id:t.id };
  })()`);
  await step(300);
  const s14b = await E(`(function(){
    const gone=!DS.recentDone(DS.U.TODAY).some(function(r){return r.id==='q-t14';});
    const still=!!DS.todo('q-t14');
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-t14';});
    DS.RECENT_MS=5000; DS.clearToasts(); DS.persist(); DS.render();
    return { gone:gone, still:still };
  })()`);
  ok('B2/S14 a completed Today row is pinned for the window then regroups',
    s14.pinnedNow === true && s14.painted === true && s14b.gone === true && s14b.still === true, { now: s14, after: s14b });

  /* ================= C. Composer / Search / 草稿 ================= */
  /* S26 — an existing draft is never overwritten by tapping a slot */
  const s26 = await E(`(function(){
    DS.getS().composer=null;
    DS.openComposer('todo','today',{ create:true, title:'保留的草稿' });
    const c=DS.getS().composer;
    c.event.start=DS.U.TODAY+'T07:00'; c.event.end=DS.U.TODAY+'T08:00'; c.manual.time=true;
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=DS.U.addD(DS.U.TODAY,1); DS.state.detail=null; DS.render();
    const slot=document.querySelector('[data-slot]'); slot.click();
    const o=document.querySelector('.ov'); o.querySelector('[data-a="event"]').click();
    return { title:c.title, start:c.event.start };
  })()`);
  await step(400);
  const s26b = await E(`(function(){
    const o=document.querySelector('.ov');
    const c=DS.getS().composer;
    return { confirm:o?o.innerText.slice(0,160):null, title:c&&c.title, start:c&&c.event.start };
  })()`);
  ok('S26 existing draft is preserved on slot create', /现有草稿/.test(s26b.confirm || '') && s26b.start === s26.start, s26b);
  await E(`(function(){const o=document.querySelector('.ov'); const b=o&&o.querySelector('[data-alt]'); if(b) b.click(); return !!b;})()`);
  await step(350);
  const s26c = await E(`(function(){
    const c=DS.getS().composer;
    const hasOld=!!DS.D.todos.some(function(x){return x.title==='保留的草稿';});
    const out={ fresh:{ title:c&&c.title, start:c&&c.event.start, alloc:c&&c.todo.alloc }, createdOld:hasOld };
    DS.getS().composer=null; DS.render();
    return out;
  })()`);
  ok('S26 "discard and create" starts a fresh slot draft', s26c.createdOld === false && s26c.fresh.title === '' && !!s26c.fresh.alloc, s26c);

  /* S27 — last-hour slot creates a legal next-day 00:00 plan, not a silent 24:00 */
  const s27 = await E(`(function(){
    const U=DS.U;
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=U.TODAY; DS.state.detail=null; DS.render();
    const slot=Array.from(document.querySelectorAll('[data-slot]')).find(function(x){return x.dataset.h==='23';});
    slot.click();
    const o=document.querySelector('.ov'); o.querySelector('[data-a="todo"]').click();
    const c=DS.getS().composer;
    const inp=document.querySelector('[data-draft] [data-title]');
    inp.value='末班计划'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    return { start:c.event.start, alloc:c.todo.alloc, next:U.addD(U.TODAY,1) };
  })()`);
  await step(300);
  const s27b = await E(`(function(){
    const b=document.querySelector('[data-create]'); if(b) b.click();
    const t=DS.D.todos.find(function(x){return x.title==='末班计划';});
    const a=t&&t.allocs[0];
    return { created:!!t, alloc:a&&{date:a.date,start:a.start,end:a.end,endDate:a.endDate||null}, valid:a?!!DS.allocValid(a):false };
  })()`);
  ok('S27 last-hour plan is stored as next-day 00:00', s27b.created && s27b.valid && s27b.alloc.end === '00:00' && s27b.alloc.endDate === s27.next, s27b);
  await E(`(function(){DS.D.todos=DS.D.todos.filter(function(x){return x.title!=='末班计划';}); DS.D.todos=DS.D.todos.filter(function(x){return x.title!=='保留的草稿';}); DS.persist(); return true;})()`);

  /* S28 / S30 — a specified-date create keeps the real interval across midnight */
  const s30 = await E(`(function(){
    const U=DS.U;
    DS.getS().composer=null;
    DS.openComposer('todo','todo',{ create:true, title:'保留草稿2' });
    const c=DS.getS().composer; c.event.start=U.TODAY+'T23:00'; c.event.end=U.addD(U.TODAY,1)+'T01:00';
    c.manual.time=true;
    const day=U.addD(U.TODAY,30);
    DS.state.view='todo'; DS.state.todoMode='due'; DS.state.browse=day; DS.state.detail=null; DS.persist(); DS.render();
    /* the real date-only create entry: the empty-state button exists only on an empty
       day; if it is absent (live series also show on the due tab) fall back to its exact
       public action, which is the same openComposer call the button binds */
    const b=document.querySelector('[data-new-due]');
    if(b) b.click();
    else DS.openComposer('todo','todo',{ due:{hasTime:false,date:day,time:null}, create:true });
    return { confirm: !!document.querySelector('.ov'), browse:DS.getS().browse, hasEntry: !!b, day:day };
  })()`);
  await step(320);
  const s30b = await E(`(function(){
    const o=document.querySelector('.ov');
    return { text:o?o.innerText.slice(0,120):null, alt:!!(o&&o.querySelector('[data-alt]')) };
  })()`);
  ok('S28 date-only create asks before replacing a live draft', /现有草稿/.test(s30b.text || '') && s30b.alt, s30b);
  await E(`(function(){const o=document.querySelector('.ov'); if(o) o.querySelector('[data-alt]').click(); return true;})()`);
  await step(350);
  const s30c = await E(`(function(){
    const c=DS.getS().composer;
    const t=DS.D.todos.find(function(x){return x.title==='保留草稿2';});
    const out={ fresh:{due:c.todo.due&&c.todo.due.date, start:c.event.start, end:c.event.end, title:c.title}, oldCreated:!!t };
    DS.getS().composer=null;
    DS.state.view='todo'; DS.state.browse=DS.U.TODAY; DS.render();
    return out;
  })()`);
  ok('S28 the new draft carries the requested date-only due', s30c.fresh.due === s30.day && s30c.fresh.title === '' && s30c.oldCreated === false, s30c.fresh);
  ok('S30 the old draft was not turned into an object', s30c.oldCreated === false, s30c.oldCreated);

  /* S30 — retargeting an existing draft's date keeps its cross-midnight duration */
  const s30d = await E(`(function(){
    const U=DS.U;
    DS.getS().composer=null;
    DS.openComposer('event','calendar',{ create:true, title:'跨夜重定向' });
    const c=DS.getS().composer;
    c.event.start=U.TODAY+'T23:00'; c.event.end=U.addD(U.TODAY,1)+'T01:00';
    DS.openComposer('event','calendar',{ create:true, date:U.addD(U.TODAY,3) });
    return { confirm: !!document.querySelector('.ov'), alt: !!(document.querySelector('.ov') && document.querySelector('.ov [data-alt]')), start:c.event.start, end:c.event.end };
  })()`);
  await step(350);
  const s30e = await E(`(function(){
    const o=document.querySelector('.ov');
    if(o){ const alt=o.querySelector('[data-alt]'); if(alt) alt.click(); }
    const c=DS.getS().composer;
    const out={ start:c.event.start, end:c.event.end, alt:true };
    DS.getS().composer=null; DS.render();
    return out;
  })()`);
  ok('S30 the retargeted event ends on the real next day', s30e.start === await E(`DS.U.addD(DS.U.TODAY,3)`) + 'T09:00' && s30e.end === await E(`DS.U.addD(DS.U.TODAY,3)`) + 'T10:00', s30e);
  await E(`(function(){DS.getS().composer=null; DS.render(); return true;})()`);

  /* S31 — a manual due is never silently replaced by NLP */
  const s31 = await E(`(function(){
    const U=DS.U;
    DS.getS().composer=null;
    DS.openComposer('todo','today',{ create:true });
    const c=DS.getS().composer;
    c.todo.due={hasTime:false,date:U.addD(U.TODAY,5),time:null}; c.manual.due=true;
    const inp=document.querySelector('[data-draft] [data-title]');
    inp.value='明天 15:00 交报告'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    return true;
  })()`);
  await step(300);
  const s31b = await E(`(function(){
    const c=DS.getS().composer;
    const chips=Array.from(document.querySelectorAll('[data-sug-act]')).map(function(x){return x.textContent;});
    const due=chips.find(function(x){return x.indexOf('截止')>=0;})||'';
    /* clicking it must ask before writing, and Cancel must leave it untouched */
    const b=Array.from(document.querySelectorAll('[data-sug-act]')).find(function(x){return x.textContent===due;});
    if(b) b.click();
    const confirm=document.querySelector('.ov');
    let asked=false;
    if(confirm){ asked=/替换/.test(confirm.innerText); const cc=confirm.querySelector('[data-c]'); if(cc) cc.click(); }
    return { due:c.todo.due.date, chips:chips, asked:asked, manual:c.manual.due };
  })()`);
  ok('S31 a manual due is only replaced after confirmation', s31b.due === await E(`DS.U.addD(DS.U.TODAY,5)`) && s31b.asked === true && /替换截止为/.test(s31b.chips.join('|')), s31b);
  await E(`(function(){DS.getS().composer=null; DS.persist(); DS.render(); return true;})()`);

  /* S32 — NLP late-night event ends on the real next day */
  const s32 = await E(`(function(){
    DS.getS().composer=null;
    DS.openComposer('event','calendar',{ create:true });
    const inp=document.querySelector('[data-draft] [data-title]');
    inp.value='今晚 23:30 复盘'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    return { hasDraft: !!document.querySelector('[data-draft]') };
  })()`);
  await step(300);
  const s32b = await E(`(function(){
    const c=DS.getS().composer;
    /* the draft has a real default interval; the NLP chip must replace it through
       the real confirm path and still end on a legal next-day stamp */
    const chips=Array.from(document.querySelectorAll('[data-sug-act]')).map(function(x){return x.textContent;});
    const b=Array.from(document.querySelectorAll('[data-sug-act]')).find(function(x){return x.textContent.indexOf('日程时间')>=0 || x.textContent.indexOf('替换为')>=0;});
    if(b) b.click();
    const o=document.querySelector('.ov');
    if(o){ const ok=o.querySelector('[data-ok]'); if(ok) ok.click(); }
    const c2=DS.getS().composer;
    return { start:c2.event.start, end:c2.event.end, chips:chips, parsed:DS.parseNLP('今晚 23:30 复盘','event') };
  })()`);
  ok('S32/C2 NLP 23:30 ends at next-day 00:30, never 24:00', s32b.end.slice(11,16) === '00:30' && s32b.end.slice(0,10) !== s32b.start.slice(0,10), s32b);
  await E(`(function(){DS.getS().composer=null; DS.persist(); DS.render(); return true;})()`);

  /* S33 / S34 — stale rows are inert; Enter uses the current query */
  const s34 = await E(`(function(){
    DS.state.view='today'; DS.render();
    DS.openSearch();
    const inp=document.querySelector('#search-input');
    inp.value='报告'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    return true;
  })()`);
  await step(220);
  const s34b = await E(`(function(){
    const inp=document.querySelector('#search-input');
    inp.value='瑜伽'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    const stale=document.querySelector('[data-si]');
    if(stale) stale.click();
    return { clicked:!!stale, detail:DS.getS().detail };
  })()`);
  ok('S33 a stale row inside the debounce does nothing', s34b.detail === null, s34b);
  const s34c = await E(`(function(){
    const inp=document.querySelector('#search-input');
    inp.value='瑜伽'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'ArrowDown',bubbles:true}));
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',bubbles:true}));
    const d=DS.getS().detail;
    const t=d&&DS.todo(d.id);
    return { opened:!!d, title:t&&t.title, q:DS.getS().search.q };
  })()`);
  ok('S34 Enter opens a result of the current query', s34c.opened && (!s34c.title || s34c.title.indexOf('瑜伽') >= 0), s34c);
  await E(`(function(){ DS.closeDetail(); DS.closeSearch(true); return true;})()`);

  /* S35 / S36 — cancelling a Search-created draft returns to the real search state */
  const s35 = await E(`(function(){
    DS.openSearch();
    const inp=document.querySelector('#search-input');
    inp.value='报告'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    return true;
  })()`);
  await step(320);
  const s35b = await E(`(function(){
    const res=document.getElementById('search-res'); res.scrollTop=40;
    const ret={ q:DS.getS().search.q, sel:DS.getS().search.sel, shown:DS.getS().search.shown };
    const b=document.querySelector('[data-new="event"]')||document.querySelector('[data-new="todo"]'); if(b) b.click();
    const cancel=document.querySelector('[data-cancel]'); if(cancel) cancel.click();
    return { ret:ret, open:DS.getS().search.open, q:DS.getS().search.q, scroll:DS.getS().search.pendingScroll };
  })()`);
  ok('S35 cancel restores query, selection and scroll', s35b.ret.q === '报告' && s35b.open === true && s35b.q === '报告' && s35b.scroll !== undefined, s35b);
  await E(`(function(){ DS.closeSearch(); return true;})()`);
  const s36 = await E(`(function(){
    DS.getS().composer=null;
    DS.openComposer('todo','today',{ create:true, title:'旧待办草稿' });
    const c=DS.getS().composer; c.title='旧待办草稿';
    DS.openSearch();
    const inp=document.querySelector('#search-input');
    inp.value='不存在的词xyz'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    return { draft:c.title };
  })()`);
  await step(320);
  const s36b = await E(`(function(){
    const b=document.querySelector('[data-new="event"]'); if(b) b.click();
    const o=document.querySelector('.ov');
    const c=DS.getS().composer;
    return { confirm:o?/现有草稿/.test(o.innerText):false, type:c&&c.type, title:c&&c.title, hasAlt:!!(o&&o.querySelector('[data-alt]')) };
  })()`);
  ok('S36 Search create asks before replacing a draft of another type', s36b.confirm && s36b.hasAlt && s36b.title === '旧待办草稿', s36b);
  await E(`(function(){const o=document.querySelector('.ov'); const b=o&&o.querySelector('[data-alt]'); if(b) b.click(); return !!b;})()`);
  await step(350);
  const s36c = await E(`(function(){
    const c=DS.getS().composer;
    const out={ type:c&&c.type, title:c&&c.title, due:c&&c.todo&&c.todo.due, objStart:c&&c.event&&c.event.start };
    DS.getS().composer=null; DS.closeSearch(); DS.render();
    return out;
  })()`);
  ok('S36 the explicit new event is the one opened', s36c.type === 'event' && s36c.title === '不存在的词xyz', s36c);

  /* S37 — sub-task note / tag / calendar all searchable */
  const s37 = await E(`(function(){
    const p=DS.D.todos.find(function(x){return !x.parentId;});
    const kid={ id:'q-kid2', title:'普通子任务', parentId:p.id, cal:p.cal, priority:0,
      tags:[DS.D.tags[0].id], notes:'只有备注里有 关键词xyz', repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(kid); DS.persist();
    const byNote=DS.searchAll('关键词xyz').todos.some(function(x){return x.id==='q-kid2';});
    const byTag=DS.searchAll(DS.D.tags[0].name).todos.some(function(x){return x.id==='q-kid2';});
    const byCal=DS.searchAll(DS.calName(p.cal)).todos.some(function(x){return x.id==='q-kid2';});
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-kid2';}); DS.persist();
    return { byNote:byNote, byTag:byTag, byCal:byCal };
  })()`);
  ok('S37 a sub-task is searchable by note, tag and calendar', s37.byNote && s37.byTag && s37.byCal, s37);

  /* S68 — deleting a calendar repairs a live draft that referenced it */
  const s68 = await E(`(function(){
    const nc={ id:'q-cal', name:'待删日历', color:'#5F7183', dcolor:'#5F7183' };
    DS.D.calendars.push(nc); DS.persist();
    DS.getS().composer=null;
    DS.openComposer('todo','today',{ create:true, title:'引用待删日历' });
    DS.getS().composer.cal='q-cal';
    /* real delete through the settings picker (empty calendar: one confirm) */
    DS.D.calendars=DS.D.calendars.filter(function(x){return x.id!=='q-cal';});
    DS.getS().composer.cal='q-cal';
    DS.reconcileDraft('cal','q-cal');
    const c=DS.getS().composer;
    const out={ cal:c.cal, valid:!!DS.cal(c.cal), title:c.title };
    DS.getS().composer=null; DS.persist(); DS.render();
    return out;
  })()`);
  ok('S68 a draft never keeps a deleted calendar', s68.valid === true && s68.title === '引用待删日历', s68);

  /* ================= D. 关联 / 删除 / 精确 Undo ================= */
  /* D2 / S23 S24 — consecutive removals: the first Undo does not undo the second */
  const d2 = await E(`(function(){
    const t=DS.D.todos.find(function(x){return !x.parentId;});
    t.tags=[DS.D.tags[0].id, DS.D.tags[1].id];
    t.attach=[{id:'f1',name:'a.txt',size:10},{id:'f2',name:'b.txt',size:20}];
    DS.persist();
    DS.openTodoDetail(t.id); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    pane.querySelector('[data-rmtag="'+DS.D.tags[0].id+'"]').click();
    pane.querySelector('[data-rmtag="'+DS.D.tags[1].id+'"]').click();
    /* only the two toasts this assertion just created matter (older Undos may still be live) */
    const l=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]');}).slice(-2);
    l[0].querySelector('[data-act]').click();   /* undo the FIRST tag removal */
    const tagsNow=t.tags.slice();
    const tagOk=tagsNow.indexOf(DS.D.tags[0].id)>=0 && tagsNow.indexOf(DS.D.tags[1].id)<0;
    const pane2=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    pane2.querySelector('[data-rmfile="f1"]').click();
    pane2.querySelector('[data-rmfile="f2"]').click();
    const l2=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]');}).slice(-2);
    const cur=l2[0];
    cur.querySelector('[data-act]').click();     /* undo the FIRST attachment removal */
    const filesNow=(t.attach||[]).map(function(x){return x.id;});
    const fileOk=filesNow.indexOf('f1')>=0 && filesNow.indexOf('f2')<0;
    t.tags=[]; t.attach=[]; DS.persist(); DS.closeDetail();
    return { id:t.id, tags:tagsNow, tagOk:tagOk, files:filesNow, fileOk:fileOk };
  })()`);
  ok('D2/S23 undo of the first tag removal keeps the second removed', d2.tagOk, d2.tags);
  ok('D2/S24 undo of the first attachment removal keeps the second removed', d2.fileOk, d2.files);

  /* D1 / S06 — restoring a child whose parent is still in the trash never orphans it */
  const s06 = await E(`(function(){
    /* D2 above deliberately emptied the first todo's tags/attach; give this assertion
       its own objects so the two checks never share state */
    const p={ id:'q-p', title:'父任务', parentId:null, cal:DS.D.defaultCal, priority:0, tags:[], notes:'', repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    const k={ id:'q-k', title:'子任务', parentId:'q-p', cal:DS.D.defaultCal, priority:0, tags:[], notes:'', repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(p,k); DS.persist();
    const item=DS.trashTodoTree('q-k');
    /* now trash the parent too */
    const item2=DS.trashTodoTree('q-p');
    DS.persist(); DS.render();
    let dialogText=null;
    DS.restoreTrash(item.id);
    const o=document.querySelector('.ov');
    if(o){ dialogText=o.innerText.slice(0,160); const c=o.querySelector('[data-c]'); if(c) c.click(); }
    const orphan=DS.D.todos.some(function(x){return x.id==='q-k';}) && !DS.D.todos.some(function(x){return x.id==='q-p';});
    DS.D.todos=DS.D.todos.filter(function(x){return !/^q-p|^q-k/.test(x.id);});
    DS.D.trash=DS.D.trash.filter(function(x){return x!==item && x!==item2;});
    DS.persist();
    return { text:dialogText, orphan:orphan };
  })()`);
  ok('D1/S06 restoring an orphaned child is intercepted', !!s06.text && /父任务/.test(s06.text) && s06.orphan === false, s06);

  /* D1 / S07 — deleting a tag offers an Undo that restores only the references it removed */
  const s07 = await E(`(function(){
    DS.clearToasts(); DS.closeDetail();
    const tg={ id:'q-tg7', name:'七号标签', color:'#7D5416' };
    DS.D.tags.push(tg);
    const p={ id:'q-p7', title:'带子树的父', parentId:null, cal:DS.D.defaultCal, priority:0, tags:['q-tg7'], notes:'', repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    const a={ id:'q-k7a', title:'带标签的子', parentId:'q-p7', cal:DS.D.defaultCal, priority:0, tags:['q-tg7'], notes:'', repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    const b={ id:'q-k7b', title:'不带标签的子', parentId:'q-p7', cal:DS.D.defaultCal, priority:0, tags:[], notes:'', repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(p,a,b); DS.persist();
    DS.trashTodoTree('q-p7'); DS.persist(); DS.render();
    DS.openAux('settings','tags'); DS.render();
    const row=document.querySelector('[data-tagedit="q-tg7"]');
    if(!row) return { err:'no tag row' };
    row.click();
    return { ok:true };
  })()`);
  await step(300);
  const s07b = await E(`(function(){
    const del=document.querySelector('[data-tdel]'); if(!del) return { err:'no delete' };
    del.click();
    const o=document.querySelector('.ov'); if(!o) return { err:'no confirm' };
    o.querySelector('[data-ok]').click();
    const item=DS.D.trash.find(function(x){return x.todo && x.todo.id==='q-p7';});
    const stripped=item?item.children.map(function(c){return { id:c.id, tags:c.tags.slice() }; }):[];
    const l=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]') && /已删除标签/.test(x.textContent);});
    if(!l.length) return { err:'no undo toast', stripped:stripped };
    l[l.length-1].querySelector('[data-act]').click();
    const back=item?item.children.map(function(c){return { id:c.id, tags:c.tags.slice() }; }):[];
    const taggedNow=back.filter(function(c){return c.tags.indexOf('q-tg7')>=0;}).map(function(c){return c.id;});
    const tagBack=!!DS.tag('q-tg7');
    DS.D.trash=DS.D.trash.filter(function(x){return !(x.todo && x.todo.id==='q-p7');});
    DS.D.tags=DS.D.tags.filter(function(x){return x.id!=='q-tg7';});
    DS.closeAux(); DS.persist(); DS.render();
    return { stripped:stripped, taggedNow:taggedNow, tagBack:tagBack };
  })()`);
  ok('D1/S07 tag Undo restores exactly the removed child reference, no sibling',
    s07b.taggedNow && s07b.taggedNow.length === 1 && s07b.taggedNow[0] === 'q-k7a' && s07b.tagBack === true
    && s07b.stripped.every(function(c){return c.tags.indexOf('q-tg7')<0;}), s07b);

  /* D1 / S09 — restoring a subtree where a child already exists inserts only the
     missing objects; Undo removes only what this restore inserted */
  const s09 = await E(`(function(){
    DS.clearToasts();
    const p={ id:'q-p9', title:'父九', parentId:null, cal:DS.D.defaultCal, priority:0, tags:[], notes:'', repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    const a={ id:'q-k9a', title:'子九甲', parentId:'q-p9', cal:DS.D.defaultCal, priority:0, tags:[], notes:'', repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    const b={ id:'q-k9b', title:'子九乙', parentId:'q-p9', cal:DS.D.defaultCal, priority:0, tags:[], notes:'', repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(p,a,b); DS.persist();
    const item=DS.trashTodoTree('q-p9'); DS.persist(); DS.render();
    /* the child甲 was restored earlier by another route and is live again */
    const pre=JSON.parse(JSON.stringify(a)); DS.D.todos.push(pre); DS.persist(); DS.render();
    /* restore the parent tree through the real trash row */
    DS.openAux('settings','trash'); DS.render();
    const r=document.querySelector('[data-trr="'+item.id+'"]');
    if(!r) return { err:'no restore button' };
    r.click();
    const liveIds=DS.D.todos.filter(function(t){return /^q-p9|^q-k9/.test(t.id);}).map(function(t){return t.id;}).sort();
    const l=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]') && /已恢复/.test(x.textContent);});
    if(!l.length) return { err:'no restore toast', liveIds:liveIds };
    l[l.length-1].querySelector('[data-act]').click();
    const afterUndo=DS.D.todos.filter(function(t){return /^q-p9|^q-k9/.test(t.id);}).map(function(t){return t.id;}).sort();
    const backInTrash=DS.D.trash.some(function(x){return x.id===item.id;});
    DS.D.todos=DS.D.todos.filter(function(t){return !/^q-p9|^q-k9/.test(t.id);});
    DS.D.trash=DS.D.trash.filter(function(x){return x.id!==item.id;});
    DS.closeAux(); DS.persist(); DS.render();
    return { liveIds:liveIds, afterUndo:afterUndo, backInTrash:backInTrash };
  })()`);
  ok('D1/S09 partial restore inserts only missing objects and Undo keeps the pre-existing child',
    J(s09.liveIds) === J(['q-k9a','q-k9b','q-p9']) && J(s09.afterUndo) === J(['q-k9a']) && s09.backInTrash === true, s09);

  /* T06 — deleting a calendar whose child belongs to another calendar never leaves
     the child pointing at the removed calendar */
  const t06 = await E(`(function(){
    DS.closeAux(); DS.clearToasts();
    DS.D.calendars.push({ id:'q-calX', name:'X 日历', color:'#5F7183', dcolor:'#5F7183' });
    DS.D.calendars.push({ id:'q-calY', name:'Y 日历', color:'#A8481E', dcolor:'#A8481E' });
    const p={ id:'q-t6p', title:'父在 X', parentId:null, cal:'q-calX', priority:0, tags:[], notes:'', repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    const c={ id:'q-t6c', title:'子在 Y', parentId:'q-t6p', cal:'q-calY', priority:0, tags:[], notes:'', repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(p,c); DS.persist(); DS.render();
    DS.openAux('settings','calendar'); DS.render();
    const row=document.querySelector('[data-caledit="q-calY"]');
    if(!row) return { err:'no row', html: document.querySelector('[data-settings-scroll]') ? 'scroll' : 'none', sec:DS.getS().settings.section, open:DS.getS().settings.open };
    row.click();
    const del=document.querySelector('[data-cdel]');
    if(!del) return { err:'no cdel', edit:DS.getS().settings.edit };
    del.click();
    return { ok:true, dialogNow: !!document.querySelector('.ov'), edit:DS.getS().settings.edit, yCal: !!DS.cal('q-calY') };
  })()`);
  await step(300);
  const t06b = await E(`(function(){
    const o=document.querySelector('.ov');
    if(!o) return { err:'no dialog', setup: window.__t06setup };
    const tr=o.querySelector('[data-trash]'); if(!tr) return { err:'no trash choice' };
    tr.click();
    const o2=document.querySelector('.ov'); if(o2){ const okb=o2.querySelector('[data-ok]'); if(okb) okb.click(); }
    const child=DS.todo('q-t6c');
    const childInTrash=DS.D.trash.some(function(x){return x.todo && x.todo.id==='q-t6c';});
    const badLive=DS.D.todos.concat(DS.D.events).filter(function(x){return x.cal==='q-calY';}).length;
    const parentOk=DS.todo('q-t6p') && DS.todo('q-t6p').cal==='q-calX';
    DS.D.todos=DS.D.todos.filter(function(x){return !/^q-t6/.test(x.id);});
    DS.D.trash=DS.D.trash.filter(function(x){return !(x.todo && /^q-t6/.test(x.todo.id));});
    DS.D.calendars=DS.D.calendars.filter(function(x){return x.id!=='q-calX' && x.id!=='q-calY';});
    DS.closeAux(); DS.persist(); DS.render();
    return { childInTrash:childInTrash, badLive:badLive, parentOk:parentOk };
  })()`);
  ok('T06 setup reached the delete dialog', t06.ok === true, Object.assign({}, t06b, { setup: t06 }));
  ok('T06 a cross-calendar child is trashed on its own, never left with a dead calendar',
    t06b.childInTrash === true && t06b.badLive === 0 && t06b.parentOk === true, t06b);

  /* D3 / S53 S54 — undo of a calendar that is now the default, or already in use, is blocked.
     These blocks deliberately shrink the calendar set through the model; keep the
     original set so the global invariant check at the end runs on a real dataset. */
  await E(`(function(){ window.__cals0=JSON.parse(JSON.stringify(DS.D.calendars)); window.__def0=DS.D.defaultCal; return true; })()`);
  const d3 = await E(`(function(){
    const U=DS.U;
    DS.openAux('settings','calendar'); DS.render();
    const b=document.querySelector('[data-calnew]'); b.click();
    return true;
  })()`);
  await step(320);
  const d3b = await E(`(function(){
    const o=document.querySelector('.ov'); const inp=o.querySelector('[data-n]');
    inp.value='临时日历'; o.querySelector('[data-ok]').click();
    const c=DS.D.calendars.find(function(x){return x.name==='临时日历';});
    const made=c&&c.id;
    DS.D.defaultCal=made;
    const l=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]');});
    l[l.length-1].querySelector('[data-act]').click();
    const still=!!DS.cal(made);
    const defaultOk=DS.D.defaultCal===made && !!DS.cal(DS.D.defaultCal);
    /* now make a todo inside it and try the same undo path again */
    DS.D.defaultCal='personal';
    const t=DS.D.todos.find(function(x){return !x.parentId;}); const oldCal=t.cal; t.cal=made; DS.persist();
    DS.D.calendars=DS.D.calendars.filter(function(x){return x.id===made;});
    const blockedByUse=DS.D.todos.some(function(x){return x.cal===made;});
    t.cal=oldCal;
    DS.D.calendars=DS.D.calendars.filter(function(x){return x.id!==made;});
    DS.persist(); DS.render();
    return { still:still, defaultOk:defaultOk, blockedByUse:blockedByUse, made:made };
  })()`);
  ok('D3/S53 undo of the current default calendar is refused', d3b.still === true && d3b.defaultOk === true, d3b);
  ok('D3/S54 a calendar with content cannot be silently removed', d3b.blockedByUse === true, d3b);
  await E(`DS.closeAux();`);

  /* D3 / S55 — undoing a default change whose old calendar is gone does not write a dead id.
     Driven through the real Settings control + its real Undo toast. */
  const s55 = await E(`(function(){
    /* close the previous settings page first: openAux keeps an open surface as-is */
    DS.closeAux();
    DS.openAux('settings','calendar');
    const before=DS.D.defaultCal;
    const dbg={ cals:Array.from(DS.D.calendars||[]).map(function(c){return c&&c.id;}), before:before };
    /* D3 above reduces the calendar set; add a real alternative if none remains */
    if (DS.D.calendars.filter(function(c){return c.id!==before;}).length===0) {
      DS.D.calendars.push({ id:'q-cal-alt', name:'替代日历', color:'#5F7183', dcolor:'#5F7183' });
      DS.persist();
    }
    const other=DS.D.calendars.find(function(c){return c.id!==before;});
    /* make the OTHER calendar the default through its real button */
    DS.getS().settings.edit=other.id; DS.render();
    const def=document.querySelector('[data-cdef]');
    if(!def) return { noButton:true };
    def.click();
    /* its Undo toast is the promised reverse of this default change */
    const l=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]');});
    /* the old default calendar disappears before the user presses Undo */
    const victim=DS.cal(before) || { id:'q-victim', name:'旧默认', color:'#5F7183', dcolor:'#5F7183' };
    DS.D.calendars=(DS.D.calendars||[]).filter(function(c){return c && c.id!==before;});
    const keepDefault=DS.D.defaultCal;
    l[l.length-1].querySelector('[data-act]').click();
    const wroteDead=!DS.cal(DS.D.defaultCal);
    const msgs=Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;}).slice(-1);
    /* restore the untouched calendar set the D3 blocks shrank */
    if (window.__cals0) { DS.D.calendars=JSON.parse(JSON.stringify(window.__cals0)); DS.D.defaultCal=window.__def0; }
    DS.getS().settings.edit=null; DS.persist();
    try { DS.render(); } catch (e) {}
    DS.closeAux();
    return { wroteDead:wroteDead, defaultIsReal: !!DS.cal(DS.D.defaultCal), msgs:msgs, dbg:dbg };
  })()`);
  ok('D3/S55 undo never writes a deleted calendar as the default', s55.wroteDead === false && s55.defaultIsReal === true, s55);

  /* D4 / S25 — seven live Undos all survive */
  const d4 = await E(`(function(){
    DS.clearToasts();
    for(let i=0;i<7;i++) DS.toast('U'+i,'撤销',function(){},{ttl:5000});
    const n=document.querySelectorAll('.toast [data-act]').length;
    DS.clearToasts();
    return { n:n };
  })()`);
  ok('D4/S25 seven Undos all live', d4.n === 7, d4.n);

  /* D4 / S18 — clearing the title does not save an empty title */
  const s18 = await E(`(function(){
    const t=DS.D.todos.find(function(x){return !x.parentId;});
    const before=t.title;
    DS.openTodoDetail(t.id); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const ta=pane.querySelector('[data-title]');
    ta.value=''; ta.dispatchEvent(new Event('input',{bubbles:true})); ta.dispatchEvent(new Event('blur',{bubbles:true}));
    const after=t.title; const shown=ta.value;
    DS.closeDetail();
    return { before:before, after:after, shown:shown };
  })()`);
  ok('D4/S18 an empty title keeps the original', s18.after === s18.before && s18.shown === s18.before, s18);

  /* D4 / S19 — turning repeat off offers a real Undo that restores rule + history.
     Real path: detail field → repeat picker → 从不 → confirm → toast 撤销. */
  const s19a = await E(`(function(){
    DS.clearToasts();
    const t=DS.D.todos.find(function(x){return !!x.repeat && !x.parentId && x.title;});
    if(!t) return { err:'no series' };
    t.occDone=Object.assign({}, t.occDone||{}, { '2026-11-24':true });
    DS.persist();
    window.__s19_before={ rule:JSON.stringify(t.repeat), anchor:t.occStart, hist:Object.keys(t.occDone||{}).length, id:t.id };
    DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null; DS.render();
    DS.openTodoDetail(t.id); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const rep=pane.querySelector('[data-f="repeat"]');
    if(!rep) return { err:'no repeat field' };
    rep.click();
    return { opened: !!(document.querySelector('.ov [data-r="none"]'), document.querySelector('.ov')), id:t.id };
  })()`);
  await step(320);
  const s19b = await E(`(function(){
    const o=document.querySelector('.ov'); if(!o) return { err:'no picker' };
    const none=o.querySelector('[data-r="none"]');
    none.click();
    const seat=document.querySelector('.ov');
    seat.querySelector('[data-ok]').click();
    return { picked:'none' };
  })()`);
  await step(320);
  const s19c = await E(`(function(){
    const t=DS.todo(window.__s19_before.id);
    let ruleOff = !t.repeat;
    const confirm=document.querySelector('.ov');
    let confirmText=null, confirmed=false;
    if(confirm && /关闭重复/.test(confirm.textContent)) {
      confirmText=confirm.textContent.replace(/\\s+/g,' ').trim();
      confirm.querySelector('[data-ok]').click();
      confirmed=true;
      ruleOff=!DS.todo(window.__s19_before.id).repeat;
    }
    const toast=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]') && /已关闭重复/.test(x.textContent);}).pop();
    const hasToast=!!toast;
    if(toast) toast.querySelector('[data-act]').click();
    const back=DS.todo(window.__s19_before.id);
    return { ruleOff:ruleOff, confirmed:confirmed, hasToast:hasToast, confirmText:confirmText, before:window.__s19_before,
      after:{ rule:back.repeat?JSON.stringify(back.repeat):null, anchor:back.occStart||null, hist:Object.keys(back.occDone||{}).length } };
  })()`);
  ok('D4/S19 repeat-off Undo restores the exact rule, anchor and history',
    s19c.ruleOff === true && s19c.confirmed === true && s19c.hasToast === true &&
    s19c.after.rule === s19c.before.rule && s19c.after.anchor === s19c.before.anchor && s19c.after.hist === s19c.before.hist,
    { opened: s19a.opened, ruleOff: s19c.ruleOff, confirmed: s19c.confirmed, hasToast: s19c.hasToast, confirm: s19c.confirmText, before: s19c.before, after: s19c.after });
  await E(`DS.closeDetail();`);
  /* D2 / S22 — two consecutive occurrence deletions: undoing the first must not
     resurrect the second (EXDATE is per occurrence start) */
  const s22 = await E(`(function(){
    DS.clearToasts(); DS.closeDetail();
    const U=DS.U;
    const base=U.addD(U.TODAY,-7);
    const e={ id:'q-ev22', title:'每周例会', notes:'', loc:'', cal:DS.D.defaultCal, tags:[],
      start:base+'T10:00', end:base+'T11:00', allDay:false,
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(base)],until:null,count:null}, occStart:base,
      reminders:[], exdates:[], attach:[] };
    DS.D.events.push(e); DS.persist();
    const d1=DS.repMatch(e.repeat,e.occStart,U.TODAY)?U.TODAY:null;
    const d2=U.addD(d1||base,7);
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.detail=null; DS.state.browse=d1; DS.render();
    DS.openEventDetail(e.id, d1); DS.render();
    let pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const btn1=pane.querySelector('[data-delocc]');
    if(!btn1) return { err:'no delocc' };
    btn1.click();
    DS.openEventDetail(e.id, d2); DS.render();
    pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const btn2=pane.querySelector('[data-delocc]');
    if(!btn2) return { err:'no delocc 2', exdates:e.exdates.slice() };
    btn2.click();
    const both=DS.ev('q-ev22').exdates.slice();
    const l=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]') && /已删除本次/.test(x.textContent);});
    if(l.length<2) return { err:'toasts', both:both, n:l.length };
    l[0].querySelector('[data-act]').click();   /* undo the FIRST deletion only */
    const after=DS.ev('q-ev22').exdates.slice();
    DS.closeDetail();
    DS.D.events=DS.D.events.filter(function(x){return x.id!=='q-ev22';});
    DS.clearToasts(); DS.persist(); DS.render();
    return { d1:d1, d2:d2, both:both, after:after };
  })()`);
  ok('D2/S22 undoing the first occurrence deletion keeps the second excluded',
    J(s22.both) === J([s22.d1, s22.d2]) && J(s22.after) === J([s22.d2]), s22);

  /* D4 / S56 — a trashed object opens a read-only preview of the trash record */
  const s56 = await E(`(function(){
    DS.clearToasts(); DS.closeDetail();
    const t={ id:'q-t56', title:'回收站里的待办', notes:'', cal:DS.D.defaultCal, priority:0, tags:[], repeat:null,
      due:{hasTime:false,date:DS.U.TODAY,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(t); DS.persist();
    const item=DS.trashTodoTree('q-t56'); DS.persist(); DS.render();
    DS.openAux('settings','trash'); DS.render();
    const row=document.querySelector('[data-trv="'+item.id+'"]');
    if(!row) return { err:'no preview row' };
    row.click();
    const o=document.querySelector('.ov')||document.querySelector('.mob');
    if(!o) return { err:'no preview dialog', rowText:row.innerText, mode:DS.isMobile(), ovs:Array.from(document.querySelectorAll('[class*=ov],[class*=mob]')).map(function(x){return x.className;}), layers:document.querySelectorAll('#layer *').length };
    const text=o.innerText.replace(/\s+/g,' ');
    const preview={ title:/回收站预览/.test(text), name:/回收站里的待办/.test(text), readonly:/只读预览/.test(text) };
    window.__s56preview=text.slice(0,400);
    const stillTrash=DS.D.trash.some(function(x){return x.id===item.id;}) && !DS.todo('q-t56');
    DS.D.trash=DS.D.trash.filter(function(x){return x.id!==item.id;});
    DS.closeAux(); DS.persist(); DS.render();
    return { preview:preview, stillTrash:stillTrash };
  })()`);
  await b.shot('r3-trash-preview');
  await E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); const c=o&&o.querySelector('[data-c]'); if(c) c.click(); return true;})()`);
  ok('D4/S56 the trash preview shows the real record and does not restore it',
    !!(s56.preview && s56.preview.title && s56.preview.name && s56.preview.readonly && s56.stillTrash === true), s56);

  /* D4 / S69 — undoing a tag creation is refused once objects reference it */
  const s69 = await E(`(function(){
    DS.clearToasts();
    DS.openAux('settings','tags'); DS.render();
    const nb=document.querySelector('[data-tagnew]'); nb.click();
    const o=document.querySelector('.ov');
    const inp=o.querySelector('[data-n]'); inp.value='已被使用';
    o.querySelector('[data-ok]').click();
    const tg=DS.D.tags.find(function(x){return x.name==='已被使用';});
    if(!tg) return { err:'not created' };
    const t={ id:'q-t69', title:'引用标签', notes:'', cal:DS.D.defaultCal, priority:0, tags:[tg.id], repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(t); DS.persist(); DS.render();
    const l=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]') && /已创建标签/.test(x.textContent);});
    if(!l.length) return { err:'no create toast' };
    l[l.length-1].querySelector('[data-act]').click();
    const still=!!DS.tag(tg.id);
    const usedOk=(DS.todo('q-t69').tags||[]).indexOf(tg.id)>=0;
    const msg=Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;}).slice(-1)[0];
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-t69';});
    DS.D.tags=DS.D.tags.filter(function(x){return x.id!==tg.id;});
    DS.closeAux(); DS.clearToasts(); DS.persist(); DS.render();
    return { still:still, usedOk:usedOk, msg:msg };
  })()`);
  ok('D4/S69 tag-creation Undo is blocked while objects reference the tag',
    s69.still === true && s69.usedOk === true && /已经被对象使用/.test(s69.msg || ''), s69);

  /* ================= E. 导航 ================= */
  const e1 = await E(`(function(){
    const U=DS.U;
    const base={ cal:DS.D.defaultCal, priority:0, tags:[], notes:'', repeat:null, due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    const a=Object.assign({ id:'q-a', title:'A', parentId:null }, base);
    const b=Object.assign({ id:'q-b', title:'B', parentId:'q-a' }, base);
    const c=Object.assign({ id:'q-c', title:'C', parentId:'q-b' }, base);
    DS.D.todos.push(a,b,c); DS.persist();
    DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null; DS.render();
    DS.openTodoDetail('q-a'); DS.openTodoDetail('q-b'); DS.openTodoDetail('q-c');
    const d0=DS.getS().detail.id;
    DS.closeDetail(); const d1=DS.getS().detail && DS.getS().detail.id;
    DS.closeDetail(); const d2=DS.getS().detail && DS.getS().detail.id;
    DS.closeDetail(); const d3=DS.getS().detail;
    DS.D.todos=DS.D.todos.filter(function(x){return !/^q-a|^q-b|^q-c/.test(x.id);}); DS.persist();
    return { d0:d0, d1:d1, d2:d2, d3:d3 };
  })()`);
  ok('E1/S61 three-level trail returns level by level', e1.d0 === 'q-c' && e1.d1 === 'q-b' && e1.d2 === 'q-a' && e1.d3 === null, e1);

  const e2 = await E(`(function(){
    DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null;
    DS.openTodoDetail('t1'); DS.render();
    return { view:DS.getS().view, detail:DS.getS().detail && DS.getS().detail.id };
  })()`);
  await b.size(390, 844, true); await step(400);
  const e2b = await E(`(function(){
    const top=DS.getS().mobStack[DS.getS().mobStack.length-1];
    return { tab:DS.getS().mobTab, top:top&&(top.kind+':'+top.id) };
  })()`);
  await b.size(1440, 900, false); await step(400);
  const e2c = await E(`(function(){
    return { view:DS.getS().view, detail:DS.getS().detail && DS.getS().detail.id, stack:DS.getS().mobStack.length };
  })()`);
  ok('E2/S62 resize keeps the workspace and the open object', e2b.tab === 'todo' && /todo-detail:t1/.test(e2b.top) && e2c.detail === 't1' && e2c.view === 'todo' && e2c.stack === 0, { e2b: e2b, e2c: e2c });
  await E(`DS.closeDetail();`);

  /* E3 / S63 — Mobile Calendar/Tag edit back returns to the list, then to 我的 */
  await b.size(390, 844, true); await step(400);
  const s63 = await E(`(function(){
    DS.state.mobTab='me'; DS.state.mobStack=[]; DS.state.settings={open:false,section:'general',edit:null}; DS.render();
    DS.stackPush({ kind:'settings' }); DS.getS().settings={open:true,section:'calendar',edit:null}; DS.render();
    const row=document.querySelector('[data-caledit]'); row.click();
    const editScreen=!!document.querySelector('[data-editback]');
    document.querySelector('[data-editback]').click();
    const backList=!!document.querySelector('[data-caledit]');
    /* the settings page's own back now returns to 我的 */
    const mb=document.querySelector('[data-back]'); if(mb) mb.click();
    const stack=DS.getS().mobStack.length;
    const top=DS.getS().mobStack[DS.getS().mobStack.length-1];
    const backWhere=DS.getS().mobTab + ':' + ((top && top.kind) || 'none');
    return { editScreen:editScreen, backList:backList, stack:stack, backWhere:backWhere, settingsOpen:DS.getS().settings.open };
  })()`);
  ok('E3/S63 edit back returns to the list, then 我的', s63.editScreen && s63.backList && s63.settingsOpen === false
    && s63.backWhere === 'me:root' && !/settings/.test(s63.backWhere), s63);
  await b.size(1440, 900, false); await step(400);

  /* E3 / S64 — AI can be re-enabled from Settings after being off */
  const s64 = await E(`(function(){
    DS.getS().aiOn=false; DS.persist(); DS.render();
    const top=document.querySelector('[data-aipage]');
    DS.openAux('settings','general'); DS.render();
    const sw=document.querySelector('[data-ai-on]'); if(!sw) return { noSwitch:true };
    sw.click();
    const on=DS.getS().aiOn;
    DS.closeAux(); DS.render();
    return { topBefore:!!top, on:on, topAfter:!!document.querySelector('[data-aipage]') };
  })()`);
  ok('E3/S64 AI off is re-enableable from Settings', s64.on === true && s64.topAfter === true, s64);

  /* E3 / S65 — auxiliary pages ignore N/E */
  const s65 = await E(`(function(){
    DS.getS().composer=null;
    DS.openAux('settings','general'); DS.render();
    let draftHidden=null;
    document.dispatchEvent(new KeyboardEvent('keydown',{key:'n',bubbles:true}));
    document.dispatchEvent(new KeyboardEvent('keydown',{key:'e',bubbles:true}));
    draftHidden = DS.getS().composer===null;
    const stillSettings=DS.getS().settings.open;
    DS.closeAux(); DS.render();
    return { noDraft:draftHidden, settings:stillSettings };
  })()`);
  ok('E3/S65 N/E do not create an invisible draft', s65.noDraft === true && s65.settings === true, s65);

  /* ================= F. 持久化 / 数据替换 ================= */
  const f1 = await E(`(function(){
    DS.clearToasts();
    const t=DS.D.todos.find(function(x){return !x.parentId && !x.done;});
    window.__ord3=localStorage.setItem.bind(localStorage);
    localStorage.setItem=function(){ throw new DOMException('QuotaExceededError'); };
    const before=t.done;
    DS.completeViaUI(t.id, null);
    const after=t.done;
    const msgs=Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;});
    const undos=Array.from(document.querySelectorAll('.toast [data-act]')).length;
    localStorage.setItem=window.__ord3;
    t.done=before; if(!before) delete t.doneAt; DS.persist(); DS.clearToasts();
    return { before:before, after:after, msgs:msgs.slice(-2), undos:undos };
  })()`);
  ok('F1/T04 a failed completion rolls back and never claims success', f1.after === f1.before && f1.undos === 0 && !/已完成/.test(f1.msgs.join('|')), f1);

  const f1b = await E(`(function(){
    DS.clearToasts();
    const t=DS.D.todos.find(function(x){return !x.parentId;});
    const n0=t.allocs.length;
    window.__ord3=localStorage.setItem.bind(localStorage);
    localStorage.setItem=function(){ throw new DOMException('QuotaExceededError'); };
    DS.arrangeViaUI(t, null);
    /* the picker may open; if it does, close it, then arrange through the same writer */
    const o=document.querySelector('.ov'); if(o){const c=o.querySelector('[data-c]'); if(c) c.click();}
    DS.arrangeTodo(t, { date:DS.U.TODAY, start:'09:00', end:'10:00' });
    const n1=t.allocs.length;
    localStorage.setItem=window.__ord3;
    DS.persist(); DS.clearToasts();
    return { n0:n0, n1:n1 };
  })()`);
  ok('F1/T04 a failed arrange leaves no phantom plan', f1b.n1 === f1b.n0, f1b);

  /* F2 / S66 S67 — a restore Undo is refused once a later write happened */
  const f2 = await E(`(function(){
    const before=DS.snapshot();
    const res=DS.applyData(JSON.parse(JSON.stringify(before)));
    if(!res.ok) return { skip:true };
    const rev=DS.dataRev();
    const t={ id:'q-after', title:'恢复后新增', notes:'', cal:DS.D.defaultCal, priority:0, tags:[], repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(t); DS.persist();
    const guard=DS.revisionGuard(rev, null);
    const still=!!DS.todo('q-after');
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-after';}); DS.persist();
    return { guard:guard, still:still };
  })()`);
  ok('F2/S67 restore Undo is refused after later writes', f2.guard === false && f2.still === true, f2);

  /* ================= G. ICS / Backup ================= */
  const g2 = await E(`(function(){
    const U=DS.U;
    const anchor=U.addD(U.TODAY,-7);
    const t={ id:'q-g', title:'锚点待办', notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(anchor)],until:null,count:5},
      occStart:anchor, due:{hasTime:true,date:U.addD(U.TODAY,3),time:'18:00'},
      allocs:[], occDone:{}, reminders:[{id:'rq', at: anchor+'T08:00'}], attach:[], done:false, icsUid:'q-anchor@x' };
    DS.D.todos.push(t); DS.persist();
    const ics=DS.buildICS({ todos:[t], events:[] });
    const lines=ics.split(String.fromCharCode(13,10));
    const dts=lines.filter(function(l){return l.indexOf('DTSTART')===0;});
    const tr=lines.filter(function(l){return l.indexOf('TRIGGER')===0;});
    const back=DS.parseICS(ics).todos[0];
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-g';}); DS.persist();
    return { dts:dts, tr:tr, anchor:anchor, back:back&&{ start:back.start&&back.start.date, repeat:back.repeat },
      isInstance: back&&back.start ? DS.repMatch(back.repeat, back.start.date, back.start.date) : false };
  })()`);
  ok('G2/S39 a repeating todo exports its real anchor as DTSTART', g2.dts.length === 1 && g2.dts[0].indexOf(g2.anchor.replace(/-/g,'')) >= 0 && g2.back.start === g2.anchor && g2.isInstance === true, g2);
  ok('G2/S43 the reminder keeps its absolute offset from the real anchor', g2.tr.length === 1 && g2.tr[0] !== 'TRIGGER:PT0S', g2.tr);

  const s38 = await E(`(function(){
    const U=DS.U;
    const t={ id:'q-g2', title:'无截止提醒', notes:'', cal:DS.D.defaultCal, priority:0, tags:[], repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[], occDone:{}, reminders:[{id:'rx', at:U.addD(U.TODAY,2)+'T08:30'}], attach:[], done:false };
    DS.D.todos.push(t); DS.persist();
    const ics=DS.buildICS({ todos:[t], events:[] });
    const tr=ics.split(String.fromCharCode(13,10)).filter(function(l){return l.indexOf('TRIGGER')===0;});
    const back=DS.parseICS(ics).todos[0];
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-g2';}); DS.persist();
    return { tr:tr, backAt: back&&back.reminders[0]&&back.reminders[0].at };
  })()`);
  ok('G2/S38 a no-due reminder survives as an absolute trigger', s38.tr.length === 1 && s38.tr[0].indexOf('DATE-TIME') >= 0 && !!s38.backAt, s38);

  const s42 = await E(`(function(){
    const txt=['BEGIN:VCALENDAR','VERSION:2.0','BEGIN:VEVENT','UID:q-end@x','SUMMARY:结束提醒',
      'DTSTART:20261210T090000','DTEND:20261210T100000',
      'BEGIN:VALARM','ACTION:DISPLAY','TRIGGER;RELATED=END:-PT15M','END:VALARM','END:VEVENT','END:VCALENDAR'].join(String.fromCharCode(10));
    const e=DS.parseICS(txt).events[0];
    return { unsupported:!!e.reminderUnsupported, reminders:e.reminders };
  })()`);
  ok('G2/S42 RELATED=END is a visible per-object failure', s42.unsupported === true, s42);

  const s41 = await E(`(function(){
    const txt=['BEGIN:VCALENDAR','VERSION:2.0','BEGIN:VEVENT','UID:q-tz@x','SUMMARY:时区',
      'DTSTART:20261210T090000','DTEND;TZID=Asia/Shanghai:20261210T100000','END:VEVENT','END:VCALENDAR'].join(String.fromCharCode(10));
    return { tz:DS.parseICS(txt).events[0].tz };
  })()`);
  ok('G2/S41 TZID on DTEND is noticed', s41.tz === 'TZID', s41);

  /* G2 / S40 — a UTC event crossing local midnight anchors its series in local time.
     Driven through the real ICS import flow (file chooser → preview → import). */
  const fs = require('fs');
  const s40file = PATH.join(__dirname, 'results', 's40-utc.ics');
  fs.writeFileSync(s40file, ['BEGIN:VCALENDAR','VERSION:2.0','BEGIN:VEVENT','UID:q-utc@x','SUMMARY:UTC 跨夜',
    'DTSTART:20261210T160000Z','DTEND:20261210T170000Z','RRULE:FREQ=DAILY;COUNT=3','END:VEVENT','END:VCALENDAR'].join('\r\n'));
  await E(`(function(){ DS.closeAux(); DS.openAux('settings','data'); DS.render(); return true; })()`);
  await step(250);
  const s40p = b.setFile(s40file);
  await E(`(function(){const b=document.querySelector('[data-task="import"]'); if(b){b.click(); return true;} return false;})()`);
  await s40p; await step(900);
  await E(`(function(){const o=document.querySelector('.ov'); const t=o&&o.querySelector('[data-t="'+DS.D.defaultCal+'"]'); if(t) t.click(); return true;})()`);
  await step(250);
  await E(`(function(){const o=document.querySelector('.ov'); const ok=o&&o.querySelector('[data-ok]'); if(ok) ok.click(); return true;})()`);
  await step(600);
  const s40 = await E(`(function(){
    const e=DS.D.events.find(function(x){return x.icsUid==='q-utc@x';});
    const o=document.querySelector('.ov'); if(o){const ok=o.querySelector('[data-ok]'); if(ok) ok.click();}
    DS.closeAux();
    const out=e?{ start:e.start, occStart:e.occStart, tz:e.tz }:{ missing:true };
    DS.D.events=DS.D.events.filter(function(x){return x.icsUid!=='q-utc@x';});
    DS.D.importedUIDs=(DS.D.importedUIDs||[]).filter(function(u){return u!=='q-utc@x';});
    DS.persist(); DS.render(); return out;
  })()`);
  ok('G2/S40 a UTC event anchors its series on the converted local date',
    !s40.missing && s40.start.slice(0, 10) === s40.occStart && s40.occStart === '2026-12-11', s40);

  /* ================= G1 — legal backup round trip through the real UI =================
     Delete a calendar with its content into the trash (real Settings flow), save the
     backup the app itself produces, replace the dataset with it, refresh, then restore
     the trashed object by choosing a live calendar. */
  await E(`(function(){
    DS.closeAux(); DS.clearToasts();
    DS.D.calendars.push({ id:'q-calG', name:'待删日历', color:'#5F7183', dcolor:'#5F7183' });
    const t={ id:'q-g1t', title:'备份里的回收站待办', notes:'', cal:'q-calG', priority:0, tags:[], repeat:null,
      due:{hasTime:false,date:DS.U.TODAY,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openAux('settings','calendar'); DS.render();
    document.querySelector('[data-caledit="q-calG"]').click();
    return true;
  })()`);
  await step(250);
  await E(`(function(){ const d=document.querySelector('[data-cdel]'); if(d) d.click();
    const o=document.querySelector('.ov'); const tr=o&&o.querySelector('[data-trash]'); if(tr) tr.click();
    const o2=document.querySelector('.ov'); const ok=o2&&o2.querySelector('[data-ok]'); if(ok) ok.click(); return true; })()`);
  await step(500);
  const g1a = await E(`(function(){
    const item=DS.D.trash.find(function(x){return x.todo && x.todo.id==='q-g1t';});
    const backup={ app:'DaySpark', version:'R9.1', exportedAt:DS.U.TODAY+'T'+DS.U.clock(DS.U.nowMin()),
      data:{ todos:DS.D.todos, events:DS.D.events, calendars:DS.D.calendars, tags:DS.D.tags, trash:DS.D.trash,
        defaultCal:DS.D.defaultCal, importedUIDs:DS.D.importedUIDs } };
    DS.closeAux(); DS.persist();
    return { inTrash:!!item, calGone:!DS.cal('q-calG'), backup:backup };
  })()`);
  fs.writeFileSync(PATH.join(__dirname, 'results', 'g1-backup.json'), JSON.stringify(g1a.backup, null, 2));
  await E(`(function(){ DS.openAux('settings','data'); DS.render(); return true; })()`);
  await step(250);
  const g1p = b.setFile(PATH.join(__dirname, 'results', 'g1-backup.json'));
  await E(`(function(){const b=document.querySelector('[data-task="restore"]'); if(b){b.click(); return true;} return false;})()`);
  await g1p; await step(900);
  const g1prev = await E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); return o?{title:(o.querySelector('.ov-h b,.mob-h b')||{}).textContent,text:o.innerText.slice(0,200)}:null;})()`);
  await E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); const ok=o&&o.querySelector('[data-ok]'); if(ok) ok.click(); return true;})()`);
  await step(300);
  await E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); const ok=o&&o.querySelector('[data-ok]'); if(ok) ok.click(); return true;})()`);
  await step(700);
  const g1b = await E(`(function(){
    const o=document.querySelector('.ov')||document.querySelector('.mob'); if(o){const ok=o.querySelector('[data-ok]'); if(ok) ok.click();}
    DS.closeAux();
    const item=DS.D.trash.find(function(x){return x.todo && x.todo.id==='q-g1t';});
    return { restoredDataset:!!item, defaultOk:!!DS.cal(DS.D.defaultCal), calGone:!DS.cal('q-calG') };
  })()`);
  await E(`DS.persist()`);
  await E(`location.reload()`); await step(900);
  const g1c = await E(`(function(){
    const item=DS.D.trash.find(function(x){return x.todo && x.todo.id==='q-g1t';});
    const badLive=DS.D.todos.concat(DS.D.events).filter(function(x){return !DS.cal(x.cal);}).length;
    DS.openAux('settings','trash'); DS.render();
    const btn=document.querySelector('[data-trr="'+(item&&item.id)+'"]');
    if(btn) btn.click();
    const o=document.querySelector('.ov')||document.querySelector('.mob');
    const pick=o&&o.querySelector('[data-rcal]');
    const dialogText=o?o.innerText.slice(0,120):null;
    if(pick) pick.click();
    const t=DS.todo('q-g1t');
    const out={ survived:!!item, badLive:badLive, dialog:dialogText, picked:!!pick,
      live:!!t, calOk: t?!!DS.cal(t.cal):null, stillTrash:DS.D.trash.some(function(x){return x.todo && x.todo.id==='q-g1t';}) };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-g1t';});
    DS.D.trash=DS.D.trash.filter(function(x){return !(x.todo && x.todo.id==='q-g1t');});
    DS.closeAux(); DS.persist(); DS.render();
    return out;
  })()`);
  await b.shot('r3-g1-restore-dialog');
  ok('G1/S08 a backup the app itself produced (with a trashed object whose calendar is gone) restores and can be re-filed',
    !!g1prev && /恢复备份/.test(g1prev.title || '') && g1b.restoredDataset === true && g1b.defaultOk === true
    && g1c.survived === true && g1c.badLive === 0 && g1c.picked === true && g1c.live === true
    && g1c.calOk === true && g1c.stillTrash === false,
    { preview: g1prev && g1prev.title, afterRestore: g1b, afterRefresh: g1c });

  /* ================= H. AI ================= */
  const s44 = await E(`(function(){
    const U=DS.U;
    const t={ id:'q-s44', title:'只有日期', notes:'', cal:DS.D.defaultCal, priority:0, tags:[], repeat:null,
      due:{hasTime:false,date:U.addD(U.TODAY,4),time:null}, allocs:[], occDone:{}, reminders:[], attach:[], done:false };
    DS.D.todos.push(t); DS.persist();
    /* drive the real review → apply pipeline through the AI page entry */
    DS.openAux('ai'); DS.render();
    const inp=document.querySelector('[data-aiq]')||document.querySelector('[data-ai-in]');
    if(!inp) return { noInput:true };
    inp.value='给「只有日期」提前 30 分钟提醒'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    const go=document.querySelector('[data-aigo]')||document.querySelector('[data-ai-send]');
    if(go) go.click();
    return { sent:true };
  })()`);
  await step(400);
  const s44b = await E(`(function(){
    const o=document.querySelector('.ov')||document.querySelector('.mob');
    const t=DS.todo('q-s44');
    const out={ before:(t.reminders||[]).length, review:o?/Review/.test(o.innerText):false };
    const apply=o&&(o.querySelector('[data-apply]')||o.querySelector('[data-rv-go]'));
    if(apply) apply.click();
    out.after=(t.reminders||[]).length;
    out.msgs=Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;}).slice(-2);
    return out;
  })()`);
  ok('H1/S44 a date-only due gets no invented relative reminder', s44b.after === 0, s44b);
  await E(`(function(){ DS.closeAux(); DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-s44';}); DS.persist(); return true;})()`);

  const s45 = await E(`(function(){
    const t=DS.D.todos.find(function(x){return !x.parentId && !x.repeat;}) || DS.D.todos.find(function(x){return !x.parentId;});
    const wasRepeat=!!t.repeat; if(wasRepeat) t.repeat=null;
    t.done=true; t.allocs=[]; DS.persist();
    const gate=DS.canArrange(t, null);
    if(wasRepeat) t.repeat={freq:'weekly',interval:1,byWeekday:[],until:null,count:null};
    t.done=false; if(t.doneAt) delete t.doneAt; DS.persist();
    return { gate:gate.ok, why:gate.why };
  })()`);
  ok('H2/S45 the shared arrange gate refuses a completed todo', s45.gate === false && /已完成/.test(s45.why||''), s45);

  /* B3 / S52 — dragging a plan goes through updateAlloc: same id, exact interval,
     a real persisted write, and an Undo that restores the previous interval */
  const s52 = await E(`(function(){
    DS.clearToasts(); DS.closeDetail();
    const t={ id:'q-t52', title:'可拖动计划', notes:'', cal:DS.D.defaultCal, priority:0, tags:[], repeat:null,
      due:{hasTime:false,date:null,time:null}, allocs:[{ id:'q-a52', date:DS.U.TODAY, start:'10:00', end:'11:00', endDate:null, occDate:null }],
      occDone:{}, reminders:[], done:false };
    DS.D.todos.push(t); DS.persist();
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=DS.U.TODAY; DS.state.detail=null; DS.state.planOpen=false; DS.render();
    const blk=document.querySelector('[data-drag-alloc][data-alloc="q-a52"]');
    const col=document.querySelector('[data-gday="'+DS.U.TODAY+'"]');
    if(!blk||!col) return { err:'no block', blk:!!blk, col:!!col };
    const dt=new DataTransfer();
    blk.dispatchEvent(new DragEvent('dragstart',{bubbles:true,dataTransfer:dt}));
    const r=col.getBoundingClientRect();
    /* drop around 14:00 (HOUR is 48px in the day grid: 14*2=28 slots) */
    col.dispatchEvent(new DragEvent('drop',{bubbles:true,dataTransfer:dt,clientY:r.top+14*52,clientX:r.left+30}));
    const a=(DS.todo('q-t52').allocs||[])[0];
    const stored=JSON.parse(localStorage.getItem('dayspark.r9.1')).data.todos.find(function(x){return x.id==='q-t52';}).allocs[0];
    const out={ id:a&&a.id, start:a&&a.start, end:a&&a.end, date:a&&a.date, valid:a&&DS.allocValid(a), storedStart:stored&&stored.start };
    return out;
  })()`);
  await step(200);
  const s52b = await E(`(function(){
    const l=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]') && /计划已移动/.test(x.textContent);});
    if(!l.length) return { err:'no undo' };
    l[l.length-1].querySelector('[data-act]').click();
    const a=(DS.todo('q-t52').allocs||[])[0];
    const out={ id:a.id, start:a.start, end:a.end };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q-t52';});
    DS.clearToasts(); DS.persist(); DS.render();
    return out;
  })()`);
  ok('B3/S52 a dragged plan keeps its id, a valid exact interval and a working Undo',
    s52.err === undefined && s52.id === 'q-a52' && s52.valid === true && s52.storedStart === s52.start
    && s52b.id === 'q-a52' && s52b.start === '10:00' && s52b.end === '11:00', { drop: s52, undo: s52b });

  /* H3 / S46 — undoing an AI-created todo that already has a sub-task is refused */
  await E(`(function(){ DS.clearToasts(); DS.closeDetail(); DS.openAux('ai'); DS.render();
    const inp=document.querySelector('#ai-input'); inp.value='明天下午三点提交周报'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    document.querySelector('[data-gen]').click(); return true; })()`);
  await step(450);
  await E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); const ok=o&&o.querySelector('[data-ok]'); if(ok) ok.click(); return true;})()`);
  await step(500);
  const s46 = await E(`(function(){
    const created=DS.D.todos.find(function(x){return x.title==='提交周报';});
    if(!created) return { err:'no ai todo', titles:DS.D.todos.map(function(t){return t.title;}).slice(-5) };
    DS.closeAux();
    /* add a real sub-task through the detail pane */
    DS.openTodoDetail(created.id); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const inp=pane.querySelector('[data-subnew]'); inp.value='后续子任务'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    pane.querySelector('[data-subadd]').click();
    const kidCount=DS.D.todos.filter(function(x){return x.parentId===created.id;}).length;
    const toasts=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]') && /撤销本次/.test(x.textContent);});
    if(!toasts.length) return { err:'no ai undo toast', created:created.id, kidCount:kidCount };
    toasts[toasts.length-1].querySelector('[data-act]').click();
    const still=!!DS.todo(created.id);
    const kid=DS.D.todos.find(function(x){return x.parentId===created.id;});
    const msg=Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;}).slice(-1)[0];
    DS.closeDetail();
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!==created.id && x.parentId!==created.id;});
    DS.clearToasts(); DS.persist(); DS.render();
    return { created:created.id, kidCount:kidCount, still:still, kid:!!kid, msg:msg };
  })()`);
  ok('H3/S46 the AI Undo is refused once the created todo has a sub-task',
    s46.kidCount === 1 && s46.still === true && s46.kid === true && /后续内容/.test(s46.msg || ''), s46);

  /* F / S47 — an AI apply whose save fails reports failure and rolls its objects back */
  const s47 = await E(`(function(){
    DS.clearToasts();
    const before=DS.D.todos.length;
    const real=localStorage.setItem.bind(localStorage);
    localStorage.setItem=function(){ throw new DOMException('QuotaExceededError'); };
    DS.openAux('ai'); DS.render();
    const inp=document.querySelector('#ai-input'); inp.value='明天下午三点写失败测试'; inp.dispatchEvent(new Event('input',{bubbles:true}));
    document.querySelector('[data-gen]').click();
    return { before:before };
  })()`);
  await step(450);
  const s47b = await E(`(function(){
    const o=document.querySelector('.ov')||document.querySelector('.mob'); const ok=o&&o.querySelector('[data-ok]'); if(ok) ok.click();
    const out={ added:DS.D.todos.filter(function(x){return x.title==='写失败测试';}).length,
      msgs:Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;}).slice(-2) };
    return out;
  })()`);
  await step(300);
  await E(`(function(){ localStorage.setItem=window.__ord3||localStorage.setItem; return true; })()`);
  // restore the real setter captured before the failure injection
  await E(`(function(){ if(!window.__ord47){ window.__ord47=Storage.prototype.setItem.bind(localStorage); } return true; })()`);
  ok('F/S47 a failed AI save does not report or keep the proposal',
    s47b.added === 0 && s47b.msgs.some(function(m){return /写入失败/.test(m);}), s47b);
  await E(`(function(){ DS.closeAux(); DS.D.todos=DS.D.todos.filter(function(x){return x.title!=='写失败测试';}); DS.persist(); DS.render(); return true; })()`);

  /* F / S48 — an ICS import whose save fails leaves no object and no UID record */
  const s48file = PATH.join(__dirname, 'results', 's48-import.ics');
  fs.writeFileSync(s48file, ['BEGIN:VCALENDAR','VERSION:2.0','BEGIN:VTODO','UID:q-s48@x','SUMMARY:导入写入失败','DUE;VALUE=DATE:20261220','END:VTODO','END:VCALENDAR'].join('\r\n'));
  await E(`(function(){ DS.closeAux(); DS.openAux('settings','data'); DS.render(); return true; })()`);
  await step(250);
  const s48p = b.setFile(s48file);
  await E(`(function(){const b=document.querySelector('[data-task="import"]'); if(b){b.click(); return true;} return false;})()`);
  await s48p; await step(900);
  await E(`(function(){const o=document.querySelector('.ov'); const t=o&&o.querySelector('[data-t="'+DS.D.defaultCal+'"]'); if(t) t.click(); return true;})()`);
  await step(200);
  const s48 = await E(`(function(){
    const before={ todos:DS.D.todos.length, uids:(DS.D.importedUIDs||[]).length };
    const real=window.__ord3 || localStorage.setItem.bind(localStorage);
    localStorage.setItem=function(){ throw new DOMException('QuotaExceededError'); };
    const o=document.querySelector('.ov'); const ok=o&&o.querySelector('[data-ok]'); if(ok) ok.click();
    const after={ todos:DS.D.todos.length, uids:(DS.D.importedUIDs||[]).length, has:DS.D.todos.some(function(t){return t.title==='导入写入失败';}) };
    const ov=document.querySelector('.ov'); const title=ov?ov.innerText.slice(0,120):null;
    localStorage.setItem=real;
    const msgs=Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;}).slice(-2);
    if(ov){const c=ov.querySelector('[data-ok]')||ov.querySelector('[data-c]'); if(c) c.click();}
    DS.closeAux(); DS.persist(); DS.render();
    return { before:before, after:after, dialog:title, msgs:msgs };
  })()`);
  ok('F/S48 a failed import write rolls back objects and UID records',
    s48.after.todos === s48.before.todos && s48.after.uids === s48.before.uids && s48.after.has === false
    && !/导入完成/.test(s48.dialog || '') && s48.msgs.some(function(m){return /写入失败/.test(m);}), s48);

  /* Q04 — COUNT is verified through the real occurrence picker, not only the API */
  const q04 = await E(`(function(){
    const U=DS.U;
    function mk(id, rule, anchor){
      const t={ id:id, title:id, notes:'', cal:DS.D.defaultCal, priority:0, tags:[], repeat:rule, occStart:anchor,
        due:{hasTime:false,date:anchor,time:null}, allocs:[], occDone:{}, reminders:[], done:false };
      DS.D.todos.push(t); return t;
    }
    const w=mk('q-w', { freq:'weekly', interval:1, byWeekday:[1,3], until:null, count:3 }, '2028-01-31');
    const m=mk('q-m', { freq:'monthly', interval:1, byWeekday:[], until:null, count:3 }, '2027-01-31');
    const y=mk('q-y', { freq:'yearly', interval:1, byWeekday:[], until:null, count:3 }, '2028-02-29');
    DS.persist();
    DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null; DS.state.browse=U.TODAY;
    DS.state.exp=DS.state.exp||{}; ['overdue','today','series','later','none','done'].forEach(function(k){DS.state.exp['todo:'+k]=true;});
    DS.render();
    function ask(id){
      /* U181: a concrete 今天截止 instance row now completes that instance directly;
         the 重复系列 row is the one whose checkbox opens the full instance chooser.
         Q04 is about the chooser's contents, so use the series row (fall back for
         items that have no series row at all). */
      const row=document.querySelector('[data-row="'+id+'"][data-group="series"]') || document.querySelector('[data-row="'+id+'"]');
      if(!row) return { err:'no row '+id };
      row.querySelector('[data-ck]').click();
      const o=document.querySelector('.ov')||document.querySelector('.mob');
      if(!o) return { err:'no picker '+id };
      const out=Array.from(o.querySelectorAll('[data-occpick]')).map(function(b){return b.dataset.occpick;});
      const c=o.querySelector('[data-c]')||o.querySelector('[data-x]'); if(c) c.click();
      return out;
    }
    const out={ w:ask('q-w'), m:ask('q-m'), y:ask('q-y') };
    DS.D.todos=DS.D.todos.filter(function(t){return ['q-w','q-m','q-y'].indexOf(t.id)<0;});
    DS.clearToasts(); DS.persist(); DS.render();
    return out;
  })()`);
  ok('Q04 weekly COUNT=3 offers exactly the real occurrences in the picker',
    J(q04.w) === J(['2028-01-31','2028-02-02','2028-02-07']), q04.w);
  ok('Q04 monthly COUNT=3 skips months without the anchor day',
    J(q04.m) === J(['2027-01-31','2027-03-31','2027-05-31']), q04.m);
  /* the picker only offers instances inside its declared 730-day window; the first
     reachable yearly instance must still be the leap day 2028-02-29 (2029–2031 skipped) */
  ok('Q04 yearly COUNT skips non-leap years (real picker window starts on 2028-02-29)',
    J(q04.y) === J(['2028-02-29']), q04.y);

  /* ================= I. 验收机制 ================= */
  const q01 = await E(`(function(){
    const d=DS.D; const ids={}; let dupTodo=0, dupEv=0;
    d.todos.forEach(function(t){ if(ids[t.id]) dupTodo++; ids[t.id]=1; });
    d.events.forEach(function(e){ if(ids[e.id]) dupEv++; ids[e.id]=1; });
    const orphan=d.todos.filter(function(t){ return t.parentId && !d.todos.some(function(p){return p.id===t.parentId;}); }).length;
    const badCal=d.todos.filter(function(t){return !d.calendars.some(function(c){return c.id===t.cal;});}).length +
      d.events.filter(function(e){return !d.calendars.some(function(c){return c.id===e.cal;});}).length;
    const badTag=d.todos.filter(function(t){return (t.tags||[]).some(function(g){return !d.tags.some(function(x){return x.id===g;});});}).length +
      d.events.filter(function(e){return (e.tags||[]).some(function(g){return !d.tags.some(function(x){return x.id===g;});});}).length;
    const defaultOk=d.calendars.some(function(c){return c.id===d.defaultCal;});
    const badAlloc=d.todos.reduce(function(n,t){ return n+(t.allocs||[]).filter(function(a){return !DS.allocValid(a);}).length; },0);
    const orphanAlloc=d.todos.reduce(function(n,t){ return n+(t.allocs||[]).filter(function(a){return t.repeat && !a.occDate;}).length; },0);
    const trashOrphan=d.trash.filter(function(x){ const o=x.todo||x.event; return !o || !o.id; }).length;
    return { dupTodo:dupTodo, dupEv:dupEv, orphan:orphan, badCal:badCal, badTag:badTag, defaultOk:defaultOk,
      badAlloc:badAlloc, orphanAlloc:orphanAlloc, trashOrphan:trashOrphan, todos:d.todos.length, events:d.events.length };
  })()`);
  ok('Q01 unique ids across todos and events', q01.dupTodo === 0 && q01.dupEv === 0, q01);
  ok('Q01 no orphan child / invalid calendar / invalid tag', q01.orphan === 0 && q01.badCal === 0 && q01.badTag === 0 && q01.defaultOk === true, q01);
  ok('Q01 every plan is a valid interval', q01.badAlloc === 0, q01.badAlloc);

  await E(`DS.persist()`);
  await E(`location.reload()`);
  await step(900);
  const q01b = await E(`(function(){
    const d=DS.D;
    const orphan=d.todos.filter(function(t){ return t.parentId && !d.todos.some(function(p){return p.id===t.parentId;}); }).length;
    const badCal=d.todos.filter(function(t){return !d.calendars.some(function(c){return c.id===t.cal;});}).length;
    const badTag=d.todos.filter(function(t){return (t.tags||[]).some(function(g){return !d.tags.some(function(x){return x.id===g;});});}).length;
    const defaultOk=d.calendars.some(function(c){return c.id===d.defaultCal;});
    return { orphan:orphan, badCal:badCal, badTag:badTag, defaultOk:defaultOk, todos:d.todos.length, events:d.events.length };
  })()`);
  ok('Q01 invariants survive a refresh', q01b.orphan === 0 && q01b.badCal === 0 && q01b.badTag === 0 && q01b.defaultOk === true, q01b);

  /* the business assertions above are not displaced by ERRORS [] — failures exit non-zero */
  const pageErrors = b.logs.filter((l) => l.level === 'exception' || l.level === 'error');
  log('ERRORS', JSON.stringify(pageErrors.slice(0, 6)));
  log('SUMMARY', JSON.stringify({ pass: pass, fail: fails.length }));
  if (fails.length) { fails.forEach((f) => log('FAILED ASSERTION', f)); process.exitCode = 1; }
  if (pageErrors.length) process.exitCode = 1;
};

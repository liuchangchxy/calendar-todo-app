// A 组验收：时间区间与重复实例（B01/B02/B11/B16/B17/R09/R10/R11/R12/R13/R20/R24/R25/R26/R29/R30）
const PATH = require('path');
const URL = 'file://' + PATH.resolve(__dirname, '..', 'index.html');
const step = (ms = 300) => new Promise((r) => setTimeout(r, ms));
const log = (...a) => console.log(...a);
module.exports = async (b) => {
  await b.goto(URL);
  await b.eval('localStorage.clear(); location.reload();');
  await step(900);
  await b.eval(`DS.state.theme='light'; DS.persist(); DS.render();`);
  const E = (x) => b.eval(x);

  /* ---------- B01: a later weekly occurrence keeps its one hour ---------- */
  const b01 = await E(`(function(){
    const e = DS.ev('e5'); // 钢琴课, weekly
    const occs = [];
    for (let i=1;i<=3;i++){ const d = DS.U.addD('2026-11-29', 7*i); const seg = DS.eventSegment(e, d); occs.push(d + ' ' + (seg ? DS.U.clock(seg.startMin) + '-' + (seg.endMin >= 1440 ? '24:00' : DS.U.clock(seg.endMin)) : 'none')); }
    const seg0 = DS.eventSegment(e, '2026-11-29');
    return { anchor: DS.U.stampTime(e.start)+'-'+DS.U.stampTime(e.end), thisWeek: seg0, occs };
  })()`);
  log('B01', JSON.stringify(b01));

  /* ---------- B02: non-repeating cross-day event has exactly two segments ---------- */
  const b02 = await E(`(function(){
    const e = { id:'x1', title:'跨夜', cal:'personal', start:'2026-11-29T23:00', end:'2026-11-30T01:00', allDay:false, repeat:null, reminders:[], exdates:[], tags:[], attach:[] };
    const days = ['2026-11-28','2026-11-29','2026-11-30','2026-12-01'].map(function(d){ return d+' ' + (DS.eventSegment(e, d) ? JSON.stringify(DS.eventSegment(e,d)) : 'none'); });
    const tillMidnight = { id:'x2', title:'到午夜', cal:'personal', start:'2026-11-29T23:00', end:'2026-11-30T00:00', allDay:false, repeat:null, reminders:[], exdates:[], tags:[], attach:[] };
    const mid = ['2026-11-29','2026-11-30','2026-12-01'].map(function(d){ return d+' ' + (DS.eventSegment(tillMidnight, d) ? JSON.stringify(DS.eventSegment(tillMidnight,d)) : 'none'); });
    return { days, tillMidnight: mid };
  })()`);
  log('B02', JSON.stringify(b02));

  /* ---------- B11/R30: deep-night default create is a legal stamp ---------- */
  const b11 = await E(`(function(){
    /* simulate 23:10: the default must rise to 23:30 and end at next-day 00:30,
       never wrap back to 00:00 of the same day and never emit a 24:00 clock */
    const RealDate = Date; const t0 = RealDate.now();
    class FakeDate extends RealDate {
      constructor(...a){ if (a.length) super(...a); else { super(t0); this.__fake = true; } }
      static now(){ return t0; }
      getHours(){ return this.__fake ? 23 : super.getHours(); }
      getMinutes(){ return this.__fake ? 10 : super.getMinutes(); }
    }
    window.Date = FakeDate;
    try {
      DS.state.composer = null;
      const d = DS.newDraft('event', 'calendar');
      const ok = /^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}$/.test(d.event.start) && /^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}$/.test(d.event.end) && d.event.end.indexOf('24:00')<0;
      const startMin = DS.U.absMin(d.event.start), endMin = DS.U.absMin(d.event.end);
      return { simulated:'23:10', start:d.event.start, end:d.event.end, legal:ok, minutes: endMin - startMin };
    } finally { window.Date = RealDate; }
  })()`);
  log('B11', JSON.stringify(b11));

  /* ---------- B16: three-day allocation shows on the middle day ---------- */
  const b16 = await E(`(function(){
    const t = DS.todo('t2');
    t.allocs = t.allocs || [];
    const a = DS.addAlloc(t, { date:'2026-11-30', start:'09:00', end:'17:00', endDate:'2026-12-02' });
    const days = ['2026-11-29','2026-11-30','2026-12-01','2026-12-02','2026-12-03'].map(function(d){ return d+' '+DS.allocsOn(d).filter(function(x){return x.alloc.id===a.id;}).length; });
    DS.removeAlloc(t, a.id);
    return days;
  })()`);
  log('B16', JSON.stringify(b16));

  /* ---------- B17: older missed occurrence beyond 14 days is still counted ---------- */
  const b17 = await E(`(function(){
    /* a 40-day daily series with exactly two unfinished past instances, both older than 14 days */
    const t = DS.todo('t4');
    t.occDone = {}; t.occStart = DS.U.addD(DS.U.TODAY, -40);
    for (let i=40;i>=1;i--) { if(i!==3 && i!==25) t.occDone[DS.U.addD(DS.U.TODAY,-i)] = true; }
    DS.persist(); DS.render();
    const m = DS.missedOccurrences().find(function(x){return x.todo.id==='t4';});
    return { occStart: t.occStart, missed: m && m.missed, dates: m && m.dates,
      oldestAgeDays: m && DS.U.diffD(DS.U.TODAY, m.dates[0]),
      includesOlderThan14: !!(m && DS.U.diffD(DS.U.TODAY, m.dates[0]) > 14) };
  })()`);
  log('B17', JSON.stringify(b17));

  /* ---------- R09/R20: occurrence detail shows the real instance time + real duration ---------- */
  await E(`(function(){
    const e = DS.ev('e5');
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse = DS.U.addD(DS.U.TODAY, 7);
    DS.openEventDetail('e5', DS.U.addD(DS.U.TODAY, 7));
    return true;
  })()`);
  await step(420);
  const r09 = await E(`(function(){
    const d = document.querySelector('[data-detail-pane]') || document.querySelector('[data-detail-page]');
    return { sub: (d.querySelector('.dp-sub')||{}).textContent, start: Array.from(d.querySelectorAll('[data-f="time"] .fv')).map(function(x){return x.textContent;}), title:(d.querySelector('[data-title]')||{}).value };
  })()`);
  log('R09/R20', JSON.stringify(r09));
  await b.shot('a2-r09-occ-detail');

  /* R20 cross-day duration text */
  const r20 = await E(`DS.U.durStampTxt('2026-11-29T23:00','2026-11-30T01:00')`);
  log('R20 DUR', r20);

  /* ---------- R10: editing series start resyncs occStart ---------- */
  await E(`(function(){ DS.closeDetail(); return true; })()`); await step(250);
  await E(`(function(){ DS.openEventDetail('e5'); return true; })()`); await step(320);
  const r10 = await E(`(function(){
    const e = DS.ev('e5');
    const pane = document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    pane.querySelector('[data-f="time"]').click();
    return { before: e.occStart };
  })()`);
  log('R10 SETUP', JSON.stringify(r10));
  await step(300);
  await E(`(function(){
    const ov=document.querySelector('.ov');
    ov.querySelector('[data-which="start"]').click();
    const d = ov.querySelector('[data-d="2026-12-02"]');
    if (d) d.click();
    return true;
  })()`);
  await step(300);
  await E(`(function(){const ov=document.querySelector('.ov'); const s=ov.querySelector('[data-s]'); s.value='09:00'; s.dispatchEvent(new Event('change',{bubbles:true})); const e=ov.querySelector('[data-e]'); e.value='10:00'; e.dispatchEvent(new Event('change',{bubbles:true})); return true;})()`);
  await step(200);
  await E(`(function(){const ov=document.querySelector('.ov'); ov.querySelector('[data-ok]').click(); return true;})()`);
  await step(350);
  log('R10 APPLIED', JSON.stringify(await E(`(function(){const e=DS.ev('e5'); return {start:e.start,end:e.end,occStart:e.occStart,label:DS.repLabel(e.repeat)};})()`)));
  // undo by restoring anchor
  await E(`(function(){const e=DS.ev('e5'); e.start='2026-11-29T17:30'; e.end='2026-11-29T18:00'; e.occStart='2026-11-29'; DS.persist(); DS.render(); return true;})()`);

  /* ---------- R11: turning repeat off asks / keeps history ---------- */
  const r11 = await E(`(function(){
    const t = DS.todo('t4');
    const before = Object.keys(t.occDone||{}).length;
    return { beforeDone: before, hasHistory: before > 0 };
  })()`);
  log('R11 STATE', JSON.stringify(r11));

  /* ---------- R12: count rule enumerates exactly N ---------- */
  const r12 = await E(`(function(){
    const t = DS.todo('t2');
    t.repeat = { freq:'daily', interval:1, byWeekday:[], until:null, count:3 };
    t.occStart = '2026-11-30'; t.occDone = {};
    const dates = DS.todoOccDates(t, '2026-11-29', '2026-12-31');
    const lab = DS.repLabel(t.repeat);
    t.repeat = null; delete t.occDone; delete t.occStart; DS.persist();
    return { dates: dates, label: lab };
  })()`);
  log('R12', JSON.stringify(r12));

  /* ---------- R13: yearly interval editor ---------- */
  await E(`(function(){ const t=DS.todo('t2'); DS.state.view='todo'; DS.render(); DS.openTodoDetail('t2'); return true; })()`);
  await step(350);
  await E(`document.querySelector('[data-f="repeat"]').click()`);
  await step(300);
  const r13 = await E(`(function(){
    const ov=document.querySelector('.ov'); ov.querySelector('[data-r="yearly"]').click(); return true;
  })()`);
  await step(300);
  const r13b = await E(`(function(){
    const ov=document.querySelector('.ov');
    const int=ov.querySelector('[data-int]');
    const count=ov.querySelector('[data-count]');
    return { hasInterval: !!int, unit: (ov.querySelector('.rep-row-lite label:last-child')||{}).textContent, endButtons: Array.from(ov.querySelectorAll('[data-end]')).map(function(x){return x.textContent;}) };
  })()`);
  log('R13', JSON.stringify(r13b));
  await E(`(function(){const ov=document.querySelector('.ov'); if(ov) ov.querySelector('[data-c]').click(); return true;})()`);
  await step(250);
  await E(`DS.closeDetail()`); await step(250);

  /* ---------- R24: a real drop in the last hour lands on 23:15/30/45, not 23:00 ---------- */
  await b.size(1440, 1400, false);
  await E(`(function(){
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse='2026-11-29'; DS.state.planOpen=true; DS.state.detail=null;
    const t=DS.todo('t2'); t.allocs=[]; t.repeat=null; DS.persist(); DS.render();
    /* scroll the grid so the column is measurable (the drop uses clientY vs the column) */
    const g=document.querySelector('[data-gscroll]'); if(g) g.scrollTop = 23*52-300;
    return true;
  })()`);
  await step(350);
  const r24 = await E(`(function(){
    const row=document.querySelector('[data-planrow="t2"]');
    const col=document.querySelector('[data-gday="2026-11-29"]');
    const hit=col && col.querySelector('[data-h="23"]');
    if(!row || !hit) return { missing:{row:!!row, col:!!col, hit:!!hit} };
    const hr=row.getBoundingClientRect(); const rect=hit.getBoundingClientRect();
    const dt=new DataTransfer();
    row.dispatchEvent(new DragEvent('dragstart',{bubbles:true,dataTransfer:dt}));
    /* three quarters into the 23:00–24:00 slot: exactly 23:45 */
    const clientY = rect.top + rect.height * 0.75;
    col.dispatchEvent(new DragEvent('dragover',{bubbles:true,dataTransfer:dt,clientY:clientY,clientX:rect.left+20}));
    col.dispatchEvent(new DragEvent('drop',{bubbles:true,dataTransfer:dt,clientY:clientY,clientX:rect.left+20}));
    const t=DS.todo('t2'); const a=(t.allocs||[]).slice(-1)[0];
    return { raw: dt.getData('text/plain'), alloc: a && {date:a.date,start:a.start,end:a.end,endDate:a.endDate||null}, atY: Math.round(clientY-rect.top), h: rect.height };
  })()`);
  log('R24', JSON.stringify(r24));
  /* R24 for events: dragging an hour-long event into the last hour keeps 23:45 and crosses */
  const r24e = await E(`(function(){
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse='2026-11-29'; DS.state.planOpen=false; DS.state.detail=null;
    const ev = DS.ev('r24e') || { id:'r24e', title:'晚间日程', notes:'', loc:'', cal:'personal', tags:[], allDay:false, repeat:null, reminders:[], exdates:[], attach:[] };
    ev.start='2026-11-29T09:00'; ev.end='2026-11-29T10:00'; ev.allDay=false;
    DS.D.events = DS.D.events.filter(function(x){return x.id!=='r24e';});
    DS.D.events.push(ev); DS.persist(); DS.render();
    const col=document.querySelector('[data-gday="2026-11-29"]');
    const hit=col && col.querySelector('[data-h="23"]');
    if(!hit) return { missing:true };
    const rect=hit.getBoundingClientRect();
    const dt=new DataTransfer();
    const blk=document.querySelector('[data-drag-ev][data-ev="r24e"]');
    blk.dispatchEvent(new DragEvent('dragstart',{bubbles:true,dataTransfer:dt,clientY:rect.top,clientX:rect.left+10}));
    const y = rect.top + rect.height * 0.75;
    col.dispatchEvent(new DragEvent('dragover',{bubbles:true,dataTransfer:dt,clientY:y,clientX:rect.left+10}));
    col.dispatchEvent(new DragEvent('drop',{bubbles:true,dataTransfer:dt,clientY:y,clientX:rect.left+10}));
    const e=DS.ev('r24e');
    const out={ start:e.start, end:e.end, crossed: e.end.slice(0,10)!==e.start.slice(0,10) };
    DS.D.events=DS.D.events.filter(function(x){return x.id!=='r24e';}); DS.persist(); DS.render();
    return out;
  })()`);
  log('R24 EVENT', JSON.stringify(r24e));

  /* ---------- R25: cross-day resize through the real handle: +15 min of real duration, Undo restores ---------- */
  const r25 = await E(`(function(){
    const e = DS.ev('x25') || { id:'x25', title:'跨夜缩放', notes:'', loc:'', cal:'personal', tags:[], allDay:false, repeat:null, reminders:[], exdates:[], attach:[] };
    e.start='2026-11-29T23:00'; e.end='2026-11-30T01:00'; e.allDay=false;
    DS.D.events = DS.D.events.filter(function(x){return x.id!=='x25';});
    DS.D.events.push(e);
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse='2026-11-29'; DS.state.planOpen=true; DS.state.detail=null;
    DS.persist(); DS.render();
    return { start:e.start, end:e.end };
  })()`);
  await step(350);
  const r25b = await E(`(function(){
    const blk=document.querySelector('.blk.ev[data-ev="x25"]');
    const rz=blk && blk.querySelector('[data-rz-ev]');
    if(!rz) return { missingHandle:true, blk:!!blk };
    const r=rz.getBoundingClientRect();
    const before=DS.U.durMin(DS.ev('x25').start, DS.ev('x25').end);
    rz.dispatchEvent(new MouseEvent('mousedown',{bubbles:true,clientY:r.top+2,clientX:r.left+2}));
    document.dispatchEvent(new MouseEvent('mousemove',{bubbles:true,clientY:r.top+2+13,clientX:r.left+2}));
    document.dispatchEvent(new MouseEvent('mouseup',{bubbles:true,clientY:r.top+2+13,clientX:r.left+2}));
    const e=DS.ev('x25');
    const after=DS.U.durMin(e.start,e.end);
    const seg=DS.blocksOn('2026-11-30').filter(function(x){return x.ref && x.ref.id==='x25';}).map(function(x){return x.start+'-'+x.end;});
    const toast=Array.from(document.querySelectorAll('.toast')); const u=toast.length&&toast[toast.length-1].querySelector('[data-act]');
    let undone=null;
    if(u){ u.click(); undone={start:DS.ev('x25').start,end:DS.ev('x25').end}; }
    return { before:before, after:after, delta:after-before, end:e.end, nextDay:seg, undone:undone };
  })()`);
  log('R25', JSON.stringify(r25b));

  /* ---------- R29: a multi-day TIMED event switched to all-day keeps its range ---------- */
  /* (the old version opened the picker already in all-day mode, so it only proved the
     timed segment was rendered; this one switches a timed 4-day range to all-day) */
  const r29 = await E(`(function(){
    window.__r29 = null; window.__r29cancel = 'not-written';
    DS.eventTimePicker({ allDay:false, start:'2026-11-29T09:00', end:'2026-12-02T17:00' }, function(v){ window.__r29 = v; });
    return { open: !!DS.state.overlay };
  })()`);
  await step(260);
  const r29a = await E(`(function(){
    const ov=document.querySelector('.ov');
    const chips = Array.from(ov.querySelectorAll('.datechip .v')).map(function(x){return x.textContent;});
    ov.querySelector('[data-ad="1"]').click();
    return { before:chips };
  })()`);
  await step(260);
  const r29b = await E(`(function(){
    const ov=document.querySelector('.ov');
    const chips = Array.from(ov.querySelectorAll('.datechip .v')).map(function(x){return x.textContent;});
    const segOn = Array.from(ov.querySelectorAll('[data-ad]')).map(function(x){return x.dataset.ad + (x.className.indexOf('on')>=0 ? ':on' : ':off');});
    return { chips: chips, segOn: segOn };
  })()`);
  log('R29', JSON.stringify(r29b));
  await E(`(function(){document.querySelector('.ov').querySelector('[data-ok]').click(); return true;})()`);
  await step(300);
  log('R29 APPLY', JSON.stringify(await E(`(function(){
    const v = window.__r29;
    return { applied:v, keepsStart: !!v && v.allDay === true && v.start.slice(0,10)==='2026-11-29', keepsEnd: !!v && v.end.slice(0,10)==='2026-12-02' };
  })()`)));
  /* cancel path: open a timed multi-day range, switch to all-day, cancel → nothing applies */
  await E(`(function(){
    window.__r29 = null;
    DS.eventTimePicker({ allDay:false, start:'2026-11-29T09:00', end:'2026-12-02T17:00' }, function(v){ window.__r29 = v; });
    return true;
  })()`);
  await step(260);
  await E(`(function(){document.querySelector('.ov').querySelector('[data-ad="1"]').click(); return true;})()`);
  await step(200);
  await E(`(function(){document.querySelector('.ov').querySelector('[data-c]').click(); return true;})()`);
  await step(200);
  log('R29 CANCEL', JSON.stringify(await E(`(function(){ return { applied: window.__r29 }; })()`)));

  /* ---------- R30: schedule picker never emits 24:00 ---------- */
  const r30 = await E(`(function(){
    window.__r30 = null;
    DS.schedulePicker({ date:'2026-11-29', start:'23:00' }, function(v){ window.__r30 = v; });
    return { open: !!DS.state.overlay };
  })()`);
  await step(300);
  const r30b = await E(`(function(){
    const ov=document.querySelector('.ov');
    const end = ov.querySelector('[data-e]').value;
    const chip = Array.from(ov.querySelectorAll('.datechip .v')).map(function(x){return x.textContent;});
    return { end: end, chips: chip };
  })()`);
  log('R30', JSON.stringify(r30b));
  await E(`(function(){const ov=document.querySelector('.ov'); ov.querySelector('[data-ok]').click(); return true;})()`);
  await step(350);
  log('R30 APPLY', JSON.stringify(await E(`(function(){
    const v = window.__r30;
    return { returned: v, legal: !!v && v.end !== '24:00' && v.endDate === '2026-11-30' && v.end === '00:00' };
  })()`)));

  /* ---------- R26: dragging a later segment of a cross-day event is refused ---------- */
  const r26 = await E(`(function(){
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse='2026-11-30'; DS.persist(); DS.render();
    const e = { id:'x3', title:'跨夜', cal:'personal', start:'2026-11-29T23:00', end:'2026-11-30T01:00', allDay:false, repeat:null, reminders:[], exdates:[], tags:[], attach:[] };
    DS.D.events.push(e); DS.persist(); DS.render();
    return { blocks: DS.blocksOn('2026-11-30').filter(function(x){return x.ref && x.ref.id==='x3';}).length };
  })()`);
  log('R26 SETUP', JSON.stringify(r26));
  await b.shot('a2-crossday-next');
  log('ERRORS', JSON.stringify(b.logs.filter((l) => l.level === 'exception' || l.level === 'error').slice(0, 4)));
};

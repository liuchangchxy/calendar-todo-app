// DaySpark R9.1 第五轮验收（U48/U58/U59–U74 实断言，真浏览器）
// 每个候选先按真实入口复现，再断言修复后的行为；任何失败非零退出。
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
  await E(`DS.state.theme='light'; DS.state.view='today'; DS.state.browse=DS.U.TODAY; DS.state.todoMode='all'; DS.state.detail=null; DS.state.mobStack=[]; DS.persist(); DS.render();`);

  /* ================= U62 / U63: week boundary + current weekend ================= */
  const dates = await E(`(function(){
    function iso(d){ return d.getFullYear()+'-'+String(d.getMonth()+1).padStart(2,'0')+'-'+String(d.getDate()).padStart(2,'0'); }
    function add(base,n){ const d=new Date(base+'T12:00:00'); d.setDate(d.getDate()+n); return iso(d); }
    function nextMonday(base){ const d=new Date(base+'T12:00:00'); return add(base, ((8-d.getDay())%7)||7); }
    const bases=['2026-11-30','2026-12-01','2026-12-02','2026-12-03','2026-12-04','2026-12-05','2026-12-06'];
    const nextWed=[], weekend=[], nextWeekend=[];
    bases.forEach(function(base){
      nextWed.push({ base:base, got:(DS.parseNLP('下周三',null,base)||{}).date, want: add(nextMonday(base),2) });
      const wd=new Date(base+'T12:00:00').getDay();
      const w= wd===0 ? base : add(base, 6-wd);
      weekend.push({ base:base, got:(DS.parseNLP('本周末',null,base)||{}).date, want:w });
      nextWeekend.push({ base:base, got:(DS.parseNLP('下周末',null,base)||{}).date, want:add(w,7) });
    });
    const thursday=(DS.parseNLP('下周三',null,'2026-11-26')||{}).date;
    const quick=(DS.quickDates().find(function(x){return x[0]==='本周末';})||[])[1];
    return { nextWed:nextWed, weekend:weekend, nextWeekend:nextWeekend, thursday:thursday, quick:quick, weekendToday:DS.U.weekendStart ? DS.U.weekendStart(DS.U.TODAY) : null };
  })()`);
  ok('U62 next Wednesday is next week for all 7 base days', dates.nextWed.every((r) => r.got === r.want), dates.nextWed);
  ok('U62 Thursday 2026-11-26 → 下周三 2026-12-02', dates.thursday === '2026-12-02', dates.thursday);
  ok('U63 本周末 anchors the current week (Sunday = today)', dates.weekend.every((r) => r.got === r.want), dates.weekend);
  ok('U63 下周末 is exactly one week after 本周末', dates.nextWeekend.every((r) => r.got === r.want), dates.nextWeekend);
  ok('U63 quick-pick shares the same weekend anchor', dates.quick === dates.weekendToday, { quick: dates.quick, anchor: dates.weekendToday });

  /* ================= U59: cleared search owns no rows ================= */
  await E(`(function(){
    const t={ id:'u59', title:'U59候选对象', notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
      due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], reminders:[], subtasks:[], attach:[], done:false };
    DS.D.todos.push(t); DS.persist(); DS.render(); return true;
  })()`);
  await E(`document.querySelector('[data-search]').click()`);
  await step(200);
  await E(`(function(){
    const inp=document.querySelector('#search-input');
    const set=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set;
    set.call(inp,'U59候选'); inp.dispatchEvent(new Event('input',{bubbles:true})); return true;
  })()`);
  await step(260);
  const u59pre = await E(`({ rows: document.querySelectorAll('[data-si]').length, flat: (DS.searchFlat||[]).length })`);
  ok('U59 query paints real rows', u59pre.rows >= 1 && u59pre.flat >= 1, u59pre);
  /* select the row, then clear the query: the selection and flat list must reset */
  await E(`(function(){
    const inp=document.querySelector('#search-input');
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'ArrowDown',bubbles:true,cancelable:true}));
    const set=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set;
    set.call(inp,''); inp.dispatchEvent(new Event('input',{bubbles:true})); return true;
  })()`);
  await step(240);
  const u59clear = await E(`(function(){
    const inp=document.querySelector('#search-input');
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'ArrowDown',bubbles:true,cancelable:true}));
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',bubbles:true,cancelable:true}));
    return { open:DS.state.search.open, flat:(DS.searchFlat||[]).length, sel:DS.state.search.sel, detail:DS.state.detail, rows:document.querySelectorAll('[data-si]').length };
  })()`);
  ok('U59 clearing empties flat list and selection', u59clear.flat === 0 && u59clear.sel === -1 && u59clear.rows === 0, u59clear);
  ok('U59 Enter on empty search opens nothing', u59clear.open === true && !u59clear.detail, u59clear);
  /* return to a clean search surface for the next probe (also keeps the RED run
     diagnostic instead of aborting on a missing input) */
  await E(`(function(){ if (DS.state.detail) DS.closeDetail(); if (!DS.state.search.open) DS.openSearch(); return true; })()`);
  await step(220);

  /* ================= U60: IME composition never triggers shortcuts ================= */
  await E(`(function(){
    const inp=document.querySelector('#search-input');
    const set=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set;
    set.call(inp,'U59候选'); inp.dispatchEvent(new Event('input',{bubbles:true})); return true;
  })()`);
  await step(240);
  const u60a = await E(`(function(){
    const inp=document.querySelector('#search-input');
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'ArrowDown',bubbles:true,cancelable:true}));
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',isComposing:true,bubbles:true,cancelable:true}));
    return { open:DS.state.search.open, detail:DS.state.detail, sel:DS.state.search.sel };
  })()`);
  ok('U60 composing Enter does not open a result', u60a.open === true && !u60a.detail, u60a);
  const u60b = await E(`(function(){
    const inp=document.querySelector('#search-input');
    if (!inp) return { open:false, missing:true };
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',isComposing:true,bubbles:true,cancelable:true}));
    return { open:DS.state.search.open };
  })()`);
  ok('U60 composing Escape does not close search', u60b.open === true, u60b);
  const u60c = await E(`(function(){
    const inp=document.querySelector('#search-input');
    if (!inp) return { open:false, detail:null, missing:true };
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',bubbles:true,cancelable:true}));
    return { open:DS.state.search.open, detail:DS.state.detail && DS.state.detail.id };
  })()`);
  ok('U60 committed Enter still opens the selected result', u60c.open === false && u60c.detail === 'u59', u60c);
  await E(`(function(){ DS.closeDetail(); if (DS.state.search.open) DS.closeSearch(); return true; })()`);
  await step(200);

  /* ================= U61: one escape, not two ================= */
  const u61 = await E(`(function(){
    DS.D.events.push({ id:'u61', title:'U61 特殊字符', notes:'', loc:'A&B <3F>', cal:DS.D.defaultCal, tags:[],
      start:DS.U.TODAY+'T15:00', end:DS.U.TODAY+'T16:00', allDay:false, repeat:null, reminders:[], exdates:[], attach:[] });
    DS.persist(); DS.openSearch();
    const inp=document.querySelector('#search-input');
    const set=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set;
    set.call(inp,'A&B'); inp.dispatchEvent(new Event('input',{bubbles:true}));
    return true;
  })()`);
  await step(280);
  const u61r = await E(`(function(){
    const row=Array.from(document.querySelectorAll('[data-si]')).find(function(b){return b.dataset.id==='u61';});
    const m=row?row.querySelector('.m'):null;
    return { row:!!row, text:m?m.textContent:null, html:m?m.innerHTML:null, img:!!(m&&m.querySelector('img')), double:!!(m&&m.innerHTML.indexOf('&amp;amp;')>=0) };
  })()`);
  ok('U61 location renders literally once', !!u61r.row && u61r.text.indexOf('A&B <3F>') >= 0 && u61r.double === false && u61r.img === false, u61r);
  await E(`(function(){ DS.closeSearch(); DS.D.events=DS.D.events.filter(function(e){return e.id!=='u61';}); DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u59';}); DS.persist(); DS.render(); return true; })()`);

  /* ================= U64: 23:30 + 1h = next-day 00:30 ================= */
  await E(`(function(){
    DS.state.composer=null; DS.state.view='calendar'; DS.state.detail=null; DS.persist(); DS.render();
    DS.openComposer('event','calendar'); return true;
  })()`);
  await step(250);
  await E(`document.querySelector('[data-f="time"]').click()`);
  await step(250);
  const u64a = await E(`(function(){
    const s=document.querySelector('[data-s]'), e=document.querySelector('[data-e]');
    s.value='23:30'; s.dispatchEvent(new Event('change',{bubbles:true}));
    const o=document.querySelector('.ov')||document.querySelector('.mob');
    const e2=o.querySelector('[data-e]');
    const chips=Array.from(o.querySelectorAll('.datechip')).map(function(b){return b.textContent.replace(/\\s+/g,' ').trim();});
    return { end:e2.value, chips:chips };
  })()`);
  const tomorrow = await E(`DS.U.addD(DS.U.TODAY,1)`);
  const tomorrowMd = await E(`DS.U.md(DS.U.addD(DS.U.TODAY,1))`);
  ok('U64 end after 23:30 is 00:30 (not 24:00)', u64a.end === '00:30', u64a);
  ok('U64 end date chip moves to the next day', u64a.chips.join(' | ').indexOf(tomorrowMd) >= 0, u64a.chips);
  await E(`document.querySelector('[data-ok]').click()`);
  await step(250);
  const u64b = await E(`({ end: DS.state.composer && DS.state.composer.event.end, expect: DS.U.addD(DS.U.TODAY,1)+'T00:30' })`);
  ok('U64 draft stores a real next-day stamp', u64b.end === u64b.expect, u64b);
  const u64c = await E(`(function(){
    const p=DS.propose('明天晚上11点半开会'); const it=p.items[0];
    return { start:it&&it.data.start, end:it&&it.data.end, next:DS.U.addD(DS.U.TODAY,2) };
  })()`);
  ok('U64 AI proposal also crosses midnight (00:30 next day)', !!u64c.end && u64c.end === u64c.next + 'T00:30', u64c);
  await E(`(function(){ DS.closeComposer({silent:true}); DS.state.composer=null; DS.state.view='today'; DS.render(); return true; })()`);

  /* ================= U65: reminder default at 23:30 ================= */
  const u65 = await E(`(function(){
    const orig=DS.U.nowMin; DS.U.nowMin=function(){return 1410;};
    DS.state.composer=null; DS.state.view='today'; DS.render();
    DS.openComposer('todo','today');
    const chip=document.querySelector('[data-f="remind"]'); chip.click();
    const d=document.querySelector('[data-ad-date]'), t=document.querySelector('[data-ad-time]');
    const out={ date:d&&d.value, time:t&&t.value, wantDate:DS.U.addD(DS.U.TODAY,1) };
    DS.U.nowMin=orig; return out;
  })()`);
  ok('U65 late-night absolute reminder defaults to tomorrow 00:30', u65.date === u65.wantDate && u65.time === '00:30', u65);
  await E(`(function(){ DS.closeOverlay(); DS.closeComposer({silent:true}); DS.state.composer=null; DS.render(); return true; })()`);

  /* ================= U66: fractional repeat values are refused ================= */
  const u66 = await E(`(function(){
    let got=null;
    DS.repeatPicker(null,function(v){got=v;});
    document.querySelector('[data-r="daily"]').click();
    const int=document.querySelector('[data-int]');
    int.value='2.5'; int.dispatchEvent(new Event('input',{bubbles:true}));
    document.querySelector('[data-ok]').click();
    const still=!!document.querySelector('[data-int]');
    const err=document.querySelector('.field-err') ? document.querySelector('.field-err').textContent : '';
    const out={ still:still, err:err, invalidGot:got };
    if (still) {
      const i2=document.querySelector('[data-int]');
      i2.value='3'; i2.dispatchEvent(new Event('input',{bubbles:true}));
      document.querySelector('[data-ok]').click();
      out.validGot=got;
    }
    return out;
  })()`);
  ok('U66 fractional interval keeps the editor open with a reason', u66.still === true && u66.invalidGot === null && /整数/.test(u66.err), u66);
  ok('U66 a valid integer applies exactly', u66.validGot && u66.validGot.interval === 3, u66.validGot);

  /* ================= U67 / U68: workspace and closed detail across breakpoints ================= */
  await b.size(390, 844, true); await step(450);
  await E(`(function(){ DS.state.view='today'; DS.state.mobTab='today'; DS.state.mobStack=[]; DS.state.detail=null; DS.render(); DS.mobileSwitch('calendar'); DS.render(); return true; })()`);
  await b.size(1440, 900, false); await step(450);
  const u67 = await E(`({ view:DS.state.view, tab:DS.state.mobTab, nav:(document.querySelector('[data-top="calendar"]')||{}).className })`);
  ok('U67 mobile tab becomes the desktop workspace after widening', u67.view === 'calendar' && /on/.test(u67.nav || ''), u67);

  await E(`(function(){ DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null; DS.state.mobStack=[]; DS.persist(); DS.render(); DS.openDetail('todo','t1'); return true; })()`);
  await step(250);
  const u68open = await E(`({ detail:DS.state.detail && DS.state.detail.id })`);
  await b.size(390, 844, true); await step(450);
  const u68m = await E(`({ stack:(DS.state.mobStack||[]).map(function(p){return p.kind;}), detail:DS.state.detail })`);
  ok('U68 open desktop detail is carried into mobile', u68open.detail === 't1' && u68m.stack.indexOf('todo-detail') >= 0 && u68m.detail === null, u68m);
  await E(`DS.mobileSwitch('todo'); DS.render();`);
  await b.size(1440, 900, false); await step(450);
  const u68d = await E(`({ detail:DS.state.detail, dom:!!document.querySelector('[data-detail-page]') })`);
  ok('U68 closed mobile detail does not revive on desktop', u68d.detail === null && u68d.dom === false, u68d);

  /* ================= U69: breakpoints with Search / dialog open ================= */
  await b.size(390, 844, true); await step(450);
  await E(`(function(){ DS.state.view='todo'; DS.state.mobTab='todo'; DS.state.mobStack=[]; DS.state.detail=null; DS.render(); DS.openSearch(); return true; })()`);
  await step(250);
  const u69m = await E(`({ mobile:!!document.querySelector('.m-search'), open:DS.state.search.open })`);
  await b.size(1440, 900, false); await step(500);
  const u69d = await E(`({ panel:!!document.querySelector('.search-panel'), mobilePage:!!document.querySelector('.m-search'), bodyMobile:document.body.classList.contains('mode-mobile'), open:DS.state.search.open })`);
  ok('U69 mobile search survives widening as a desktop panel', u69m.mobile === true && u69d.panel === true && u69d.mobilePage === false && u69d.bodyMobile === false, u69d);
  await E(`DS.closeSearch()`);
  await step(250);
  const u69c = await E(`({ view:DS.state.view, search:DS.state.search.open, top:!!document.querySelector('#app .top') })`);
  ok('U69 closing search lands on the visible workspace', u69c.view === 'todo' && u69c.search === false && u69c.top === true, u69c);

  await E(`(function(){ DS.state.view='calendar'; DS.state.mobTab='calendar'; DS.render(); DS.openSearch(); return true; })()`);
  await step(220);
  await b.size(390, 844, true); await step(450);
  const u69b = await E(`({ mobile:!!document.querySelector('.m-search'), open:DS.state.search.open, tab:DS.state.mobTab })`);
  ok('U69 desktop search survives narrowing as a mobile page', u69b.mobile === true && u69b.open === true, u69b);
  await E(`DS.closeSearch()`);
  await step(250);
  const u69bm = await E(`({ tab:DS.state.mobTab, view:DS.state.view })`);
  ok('U69 closing the narrowed search keeps the calendar workspace', u69bm.tab === 'calendar' && u69bm.view === 'calendar', u69bm);

  await E(`DS.textPrompt('U69 overlay','',function(){})`);
  await step(200);
  await b.size(1440, 900, false); await step(450);
  const u69o = await E(`({ panel:!!document.querySelector('#layer .mob, #layer .ov'), bodyMobile:document.body.classList.contains('mode-mobile'), input:!!document.querySelector('[data-tp]') })`);
  ok('U69 an open dialog survives the breakpoint and keeps its input', u69o.panel === true && u69o.bodyMobile === false && u69o.input === true, u69o);
  await E(`DS.closeOverlay()`);
  await step(200);
  const u69oc = await E(`({ panel:!!document.querySelector('#layer .mob, #layer .ov'), scrim:!!document.querySelector('.scrim') })`);
  ok('U69 the dialog still closes cleanly after the breakpoint', u69oc.panel === false && u69oc.scrim === false, u69oc);

  /* ================= U70: shortcuts use the visible mobile workspace ================= */
  await b.size(390, 844, true); await step(450);
  await E(`(function(){ DS.state.view='today'; DS.state.mobTab='todo'; DS.state.mobStack=[]; DS.state.detail=null; DS.state.composer=null; DS.clearMobileSheet(); DS.render(); return true; })()`);
  const u70a = await E(`(function(){
    document.body.dispatchEvent(new KeyboardEvent('keydown',{key:'n',bubbles:true,cancelable:true}));
    return { origin:DS.state.composer&&DS.state.composer.origin, type:DS.state.composer&&DS.state.composer.type };
  })()`);
  ok('U70 N on mobile todo creates in todo, not the stale desktop view', u70a.origin === 'todo' && u70a.type === 'todo', u70a);
  await E(`(function(){ DS.closeComposer({silent:true}); DS.state.composer=null; DS.clearMobileSheet(); DS.state.mobTab='calendar'; DS.render(); return true; })()`);
  const u70b = await E(`(function(){
    document.body.dispatchEvent(new KeyboardEvent('keydown',{key:'n',bubbles:true,cancelable:true}));
    return { origin:DS.state.composer&&DS.state.composer.origin, type:DS.state.composer&&DS.state.composer.type };
  })()`);
  ok('U70 N on mobile calendar creates an event there', u70b.origin === 'calendar' && u70b.type === 'event', u70b);
  await E(`(function(){ DS.closeComposer({silent:true}); DS.state.composer=null; DS.clearMobileSheet(); DS.state.mobTab='todo'; DS.render(); DS.textPrompt('U70 overlay','',function(){}); return true; })()`);
  const u70c = await E(`(function(){
    document.body.dispatchEvent(new KeyboardEvent('keydown',{key:'n',bubbles:true,cancelable:true}));
    return { composer:DS.state.composer, overlay:!!DS.state.overlay };
  })()`);
  ok('U70 N under an open dialog does not create a hidden draft', u70c.composer === null && u70c.overlay === true, u70c);
  await E(`DS.closeOverlay()`);

  /* ================= U71: closeOverlay runs the surface onClose ================= */
  const u71 = await E(`(function(){
    window.__u71=null;
    DS.dialog({title:'U71',body:'<p>x</p>',onClose:function(cancel){window.__u71=cancel;}});
    DS.closeOverlay();
    return { called:window.__u71, scrim:!!document.querySelector('.scrim'), overlay:DS.state.overlay };
  })()`);
  ok('U71 closeOverlay honours onClose(true)', u71.called === true && u71.scrim === false && u71.overlay === null, u71);

  /* ================= U72: Cmd/Ctrl+K respects an open editor ================= */
  const u72 = await E(`(function(){
    DS.textPrompt('U72','',function(){});
    document.dispatchEvent(new KeyboardEvent('keydown',{key:'k',metaKey:true,bubbles:true,cancelable:true}));
    const out={ search:DS.state.search.open, dialog:!!document.querySelector('[data-tp]'), overlay:!!DS.state.overlay };
    DS.closeOverlay();
    document.dispatchEvent(new KeyboardEvent('keydown',{key:'k',metaKey:true,bubbles:true,cancelable:true}));
    out.after=DS.state.search.open;
    return out;
  })()`);
  ok('U72 Cmd+K does not open search behind a dialog', u72.search === false && u72.dialog === true && u72.overlay === true, u72);
  ok('U72 Cmd+K still opens search with no editor', u72.after === true, u72);
  await E(`DS.closeSearch()`);

  /* ================= U73: location is plain text ================= */
  await b.size(1440, 900, false); await step(400);
  await E(`(function(){ DS.state.search.open=false; DS.state.composer=null; DS.state.view='calendar'; DS.state.detail=null; DS.render(); DS.openComposer('event','calendar'); return true; })()`);
  await step(250);
  await E(`document.querySelector('[data-f="loc"]').click()`);
  await step(200);
  await E(`(function(){
    const inp=document.querySelector('[data-tp]');
    const set=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set;
    set.call(inp,'<b>注入</b> & "3F"'); inp.dispatchEvent(new Event('input',{bubbles:true}));
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',bubbles:true,cancelable:true})); return true;
  })()`);
  await step(250);
  const u73 = await E(`(function(){
    const b=document.querySelector('[data-f="loc"]');
    return { text:b&&b.textContent, html:b&&b.innerHTML, bold:!!(b&&b.querySelector('b')), value:DS.state.composer.event.loc };
  })()`);
  ok('U73 composer location renders as literal text', u73.text.indexOf('<b>注入</b> & "3F"') >= 0 && u73.bold === false && u73.html.indexOf('&lt;b&gt;') >= 0, u73);

  /* ================= U74: text prompt ignores composing Enter ================= */
  const u74 = await E(`(function(){
    window.__u74=0;
    DS.textPrompt('U74','',function(v){window.__u74=v;});
    const inp=document.querySelector('[data-tp]');
    const set=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set;
    set.call(inp,'中文'); inp.dispatchEvent(new Event('input',{bubbles:true}));
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',isComposing:true,bubbles:true,cancelable:true}));
    const composing={ open:!!document.querySelector('[data-tp]'), value:window.__u74 };
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',bubbles:true,cancelable:true}));
    return { composing:composing, after:{ open:!!document.querySelector('[data-tp]'), value:window.__u74 } };
  })()`);
  ok('U74 composing Enter does not submit', u74.composing.open === true && u74.composing.value === 0, u74);
  ok('U74 committed Enter submits normally', u74.after.open === false && u74.after.value === '中文', u74.after);
  await E(`(function(){ DS.closeComposer({silent:true}); DS.state.composer=null; DS.render(); return true; })()`);

  /* ================= U48: composer attachments survive reopening ================= */
  await E(`(function(){
    DS.state.composer=null; DS.state.view='today'; DS.state.detail=null; DS.render();
    DS.openComposer('todo','today');
    DS.state.composer.attachments=[{id:'f-u48',name:'证据.txt',size:12}];
    DS.paintDraft(document.getElementById('app'), DS.state.composer);
    return true;
  })()`);
  await step(250);
  await E(`document.querySelector('[data-f="attach"]').click()`);
  await step(220);
  const u48a = await E(`(function(){
    const rows=Array.from(document.querySelectorAll('.att b')).map(function(x){return x.textContent;});
    return { rows:rows };
  })()`);
  ok('U48 attachment editor opens with the existing file', u48a.rows.length === 1 && u48a.rows[0] === '证据.txt', u48a);
  await E(`document.querySelector('[data-ok]').click()`);
  await step(200);
  const u48b = await E(`({ n:(DS.state.composer.attachments||[]).length, name:(DS.state.composer.attachments||[])[0] && DS.state.composer.attachments[0].name })`);
  ok('U48 Apply keeps the existing attachment', u48b.n === 1 && u48b.name === '证据.txt', u48b);
  await E(`(function(){ DS.closeComposer({silent:true}); DS.state.composer=null; DS.render(); return true; })()`);

  /* ================= U58: AI batch lands all or nothing ================= */
  const u58 = await E(`(function(){
    /* the RED baseline has no reviewed batch entry; report that honestly */
    if (!DS.applyProposal) return { missing:true, writes:0, mem:0, disk:null };
    DS.D.todos.push({ id:'u58-target', title:'U58 目标', notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
      due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], reminders:[], subtasks:[], attach:[], done:false });
    DS.persist();
    const items=[
      { kind:'alloc', kindLabel:'安排', text:'第一段', forId:'u58-target', occDate:null,
        data:{ date:DS.U.TODAY, start:'09:00', end:'10:00', endDate:DS.U.TODAY } },
      { kind:'alloc', kindLabel:'安排', text:'第二段', forId:'u58-target', occDate:null,
        data:{ date:DS.U.TODAY, start:'11:00', end:'12:00', endDate:DS.U.TODAY } }
    ];
    /* count real storage commits: a batch must attempt exactly one */
    const origSet=Storage.prototype.setItem; let writes=0;
    Storage.prototype.setItem=function(k,v){ writes+=1; return origSet.call(this,k,v); };
    DS.applyProposal('U58', items);
    Storage.prototype.setItem=origSet;
    const mem=(DS.todo('u58-target').allocs||[]).length;
    let disk=null;
    Object.keys(localStorage).forEach(function(k){
      try { const v=JSON.parse(localStorage.getItem(k)); if (v && v.data && v.data.todos) { const t=v.data.todos.find(function(x){return x.id==='u58-target';}); if (t) disk=(t.allocs||[]).length; } } catch(e){}
    });
    const out={ writes:writes, mem:mem, disk:disk };
    DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u58-target';});
    DS.persist(); DS.render();
    return out;
  })()`);
  ok('U58 batch uses one storage commit', u58.writes === 1, u58);
  ok('U58 memory and disk agree after the batch', u58.mem === u58.disk && u58.mem === 2, u58);

  const pageErrors = b.logs.filter((l) => l.level === 'exception' || l.level === 'error');
  log('ERRORS', JSON.stringify(pageErrors.slice(0, 6)));
  log('SUMMARY', JSON.stringify({ pass: pass, fail: fails.length }));
  if (fails.length) { fails.forEach((f) => log('FAILED ASSERTION', f)); process.exitCode = 1; }
  if (pageErrors.length) process.exitCode = 1;
};

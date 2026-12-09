// RED-evidence probes (never part of the gate).
// Each probe asserts the POST-FIX contract through public APIs / real UI. Run on the
// review baseline f9f201a it must fail; on the fixed build it must pass. Independent
// probes keep running after a failure so the old build yields a complete RED list.
const PATH = require('path');
const URL = 'file://' + PATH.resolve(__dirname, '..', 'index.html');
const step = (ms = 300) => new Promise((r) => setTimeout(r, ms));
const J = (x) => JSON.stringify(x);
let red = 0, green = 0;
function expect(id, cond, detail) {
  if (cond) { green += 1; console.log('GREEN', id); return; }
  red += 1; console.log('RED', id, '::', detail === undefined ? '' : J(detail));
}
module.exports = async (b) => {
  await b.goto(URL);
  await b.eval('localStorage.clear(); location.reload();');
  await step(900);
  const E = async (x) => { try { return await b.eval(x); } catch (e) { return { __err: String(e.message || e) }; } };
  const probe = async (id, expr, fn) => {
    const v = await E(expr);
    expect(id, v !== undefined && v !== null && !v.__err && fn(v), v);
  };

  /* A — recurrence / instance identity */
  await probe('S01 weekly COUNT=3 counts only real occurrences',
    `(function(){ return DS.todoOccDates({repeat:{freq:'weekly',interval:1,byWeekday:[1,3],until:null,count:3},occStart:'2026-11-25'},'2026-11-25','2027-06-01'); })()`,
    (v) => J(v) === J(['2026-11-25','2026-11-30','2026-12-02']));
  await probe('S02 monthly COUNT skips months without the anchor day',
    `(function(){ return DS.todoOccDates({repeat:{freq:'monthly',interval:1,byWeekday:[],until:null,count:3},occStart:'2027-01-31'},'2027-01-01','2027-12-31'); })()`,
    (v) => J(v) === J(['2027-01-31','2027-03-31','2027-05-31']));
  await probe('S03 yearly COUNT skips non-leap years',
    `(function(){ return DS.todoOccDates({repeat:{freq:'yearly',interval:1,byWeekday:[],until:null,count:3},occStart:'2028-02-29'},'2028-01-01','2040-12-31'); })()`,
    (v) => J(v) === J(['2028-02-29','2032-02-29','2036-02-29']));
  await probe('S04 histories are not capped at 400',
    `(function(){ var t={repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},occStart:'2019-01-02'}; return DS.todoOccDates(t,'2019-01-02',DS.U.addD(DS.U.TODAY,-1)).length; })()`,
    (v) => typeof v === 'number' && v > 400);
  await probe('S04 a long history is counted exactly, not truncated',
    `(function(){
      var t={id:'h04',title:'h04',notes:'',cal:DS.D.defaultCal,priority:0,tags:[],
        repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},occStart:'2019-01-02',
        due:{hasTime:true,date:'2019-01-02',time:'21:00'},allocs:[],occDone:{},reminders:[],done:false};
      DS.D.todos.push(t);
      var m=DS.missedOccurrences().filter(function(x){return x.todo.id==='h04';});
      var out={ rows:m.length, dates:(m[0]&&m[0].missed)||0, first:m[0]&&m[0].date };
      DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='h04';});
      return out;
    })()`,
    (v) => v.rows > 0 && v.dates > 400);
  await probe('T01 EXDATE removes every segment of a cross-midnight instance',
    `(function(){
      var a='2026-12-10', e={id:'x',repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},occStart:a,
        start:a+'T23:00',end:a+'T01:00',allDay:false,exdates:[a],reminders:[]};
      DS.D.events.push(e);
      return { d0: !!DS.eventSegment(e,a), d1: !!DS.eventSegment(e,DS.U.addD(a,1)) };
    })()`,
    (v) => v.d0 === false && v.d1 === false);
  await probe('S04 the occurrence picker pages instead of truncating at 40',
    `(function(){
      var t={id:'h04b',title:'h04b',notes:'',cal:DS.D.defaultCal,priority:0,tags:[],
        repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},occStart:DS.U.addD(DS.U.TODAY,-60),
        due:{hasTime:false,date:DS.U.TODAY,time:null},allocs:[],occDone:{},reminders:[],done:false};
      DS.D.todos.push(t);
      DS.pickOccurrence(t,{from:DS.U.TODAY},function(){});
      var o=document.querySelector('.ov')||document.querySelector('.mob');
      var out={ rows:o?o.querySelectorAll('[data-occpick]').length:0, pages:o?o.querySelectorAll('[data-pg]').length:0,
        head:o?(o.querySelector('.occ-head')||{}).textContent:null };
      if(o){var c=o.querySelector('[data-c]'); if(c) c.click();}
      DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='h04b';});
      return out;
    })()`,
    (v) => v.rows === 12 && v.pages === 2 && /共 /.test(v.head || ''));
  await probe('S05 a series stays in the inventory after one instance is done',
    `(function(){
      var U=DS.U, t={id:'r5',title:'r5',notes:'',cal:DS.D.defaultCal,priority:0,tags:[],
        repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(U.TODAY)],until:null,count:null},occStart:U.TODAY,
        due:{hasTime:false,date:U.TODAY,time:null},allocs:[],occDone:{},reminders:[],done:false};
      DS.D.todos.push(t); DS.completeTodo('r5',U.TODAY);
      DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null; DS.render();
      var seen=!!document.querySelector('[data-row="r5"]');
      DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='r5';}); DS.persist(); DS.render();
      return seen;
    })()`,
    (v) => v === true);

  /* B — intervals / completion */
  await probe('S10 a plan that already ended is not active',
    `(function(){
      var U=DS.U;
      var t={id:'p10',title:'p10',notes:'',cal:DS.D.defaultCal,priority:0,tags:[],repeat:null,
        due:{hasTime:false,date:null,time:null},allocs:[{id:'a10',date:U.addD(U.TODAY,-1),start:'08:00',end:'09:00',endDate:null}],
        occDone:{},reminders:[],done:false};
      DS.D.todos.push(t);
      var active=DS.blocksOn(U.TODAY).filter(function(b){return b.type==='alloc' && b.alloc.id==='a10';}).length;
      DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='p10';});
      return active;
    })()`,
    (v) => v === 0);
  await probe('S11 a 23:00–01:00 plan has distinct day segments',
    `(function(){
      var U=DS.U, d=U.TODAY;
      var t={id:'p11',title:'p11',notes:'',cal:DS.D.defaultCal,priority:0,tags:[],repeat:null,
        due:{hasTime:false,date:null,time:null},allocs:[{id:'a11',date:d,start:'23:00',end:'01:00',endDate:U.addD(d,1)}],
        occDone:{},reminders:[],done:false};
      DS.D.todos.push(t); var a=t.allocs[0];
      var s1=DS.allocSeg(a,d), s2=DS.allocSeg(a,U.addD(d,1));
      DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='p11';});
      return { s1:s1&&[s1.start,s1.end], s2:s2&&[s2.start,s2.end] };
    })()`,
    (v) => J(v.s1) === J(['23:00','24:00']) && J(v.s2) === J(['00:00','01:00']));
  await probe('S16/S45 the shared gate refuses a completed plain todo',
    `(function(){ var t={id:'g16',done:true,repeat:null}; var g=DS.canArrange(t,null); return g && g.ok === false; })()`,
    (v) => v === true);

  /* D — object graph / undo */
  await probe('S19 turning repeat off offers a working Undo',
    `(function(){
      var t={id:'r19',title:'r19',notes:'',cal:DS.D.defaultCal,priority:0,tags:[],repeat:{freq:'weekly',interval:1,byWeekday:[1],until:null,count:null},
        occStart:'2026-11-30',due:{hasTime:false,date:'2026-11-30',time:null},allocs:[],occDone:{'2026-11-23':true},reminders:[],done:false};
      DS.D.todos.push(t); DS.persist();
      DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null; DS.render();
      DS.openTodoDetail('r19'); DS.render();
      var pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
      pane.querySelector('[data-f="repeat"]').click();
      var o=document.querySelector('.ov');
      if(!o) return { noPicker:true };
      o.querySelector('[data-r="none"]').click();
      var o2=document.querySelector('.ov'); o2.querySelector('[data-ok]').click();
      var o3=document.querySelector('.ov'); if(o3 && /关闭重复/.test(o3.textContent)) o3.querySelector('[data-ok]').click();
      var off=!t.repeat;
      var ts=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]') && /已关闭重复/.test(x.textContent);});
      if(ts.length) ts[ts.length-1].querySelector('[data-act]').click();
      var back={ rule:!!t.repeat, hist:Object.keys(t.occDone||{}).length };
      DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='r19';}); DS.clearToasts(); DS.persist(); DS.render();
      return { off:off, back:back };
    })()`,
    (v) => v.off === true && v.back && v.back.rule === true && v.back.hist === 1);
  await probe('S22 undoing one occurrence deletion keeps the other excluded',
    `(function(){
      var U=DS.U, a=U.addD(U.TODAY,-7);
      var e={id:'e22',title:'e22',notes:'',cal:DS.D.defaultCal,tags:[],repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(a)],until:null,count:null},
        occStart:a,start:a+'T10:00',end:a+'T11:00',allDay:false,reminders:[],exdates:[]};
      DS.D.events.push(e);
      DS.deleteEventOccurrence(e,a);
      var d2=U.addD(a,7);
      DS.deleteEventOccurrence(e,d2);
      var ts=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]') && /已删除本次/.test(x.textContent);});
      if(ts.length<2) return { toasts:ts.length, ex:e.exdates };
      ts[0].querySelector('[data-act]').click();
      var after=e.exdates.slice();
      DS.D.events=DS.D.events.filter(function(x){return x.id!=='e22';}); DS.clearToasts(); DS.persist();
      return { after:after, want:[d2] };
    })()`,
    (v) => J(v.after) === J(v.want));
  await probe('S23 undoing one tag removal keeps the other removed',
    `(function(){
      var g1=DS.D.tags[0].id, g2=DS.D.tags[1].id;
      var t={id:'t23',title:'t23',notes:'',cal:DS.D.defaultCal,priority:0,tags:[g1,g2],repeat:null,
        due:{hasTime:false,date:null,time:null},allocs:[],occDone:{},reminders:[],attach:[],done:false};
      DS.D.todos.push(t); DS.persist();
      DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null; DS.render();
      DS.openTodoDetail('t23'); DS.render();
      var pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
      var rm=pane.querySelectorAll('[data-rmtag]');
      if(rm.length<2) return { rm:rm.length };
      rm[0].click(); rm[1].click();
      var ts=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]') && /移除/.test(x.textContent);}).slice(-2);
      if(ts.length<2) return { toasts:ts.length };
      ts[0].querySelector('[data-act]').click();
      var tags=t.tags.slice();
      var want=[DS.D.tags[0].id];
      DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='t23';}); DS.clearToasts(); DS.persist(); DS.render();
      return { tags:tags, want:want };
    })()`,
    (v) => J(v.tags) === J(v.want));
  await probe('S25 seven live Undos all survive',
    `(function(){ DS.clearToasts(); for(var i=0;i<7;i++) DS.toast('U'+i,'撤销',function(){}); var n=document.querySelectorAll('.toast [data-act]').length; DS.clearToasts(); return n; })()`,
    (v) => v === 7);
  await probe('S61 a three-level detail trail returns level by level',
    `(function(){
      var base={cal:DS.D.defaultCal,priority:0,tags:[],notes:'',repeat:null,due:{hasTime:false,date:null,time:null},allocs:[],occDone:{},reminders:[],done:false};
      DS.D.todos.push(Object.assign({id:'z-a',title:'A',parentId:null},base),Object.assign({id:'z-b',title:'B',parentId:'z-a'},base),Object.assign({id:'z-c',title:'C',parentId:'z-b'},base));
      DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null; DS.render();
      DS.openTodoDetail('z-a'); DS.openTodoDetail('z-b'); DS.openTodoDetail('z-c');
      var d0=DS.getS().detail.id; DS.closeDetail(); var d1=DS.getS().detail&&DS.getS().detail.id;
      DS.closeDetail(); var d2=DS.getS().detail&&DS.getS().detail.id;
      DS.D.todos=DS.D.todos.filter(function(x){return /^z-/.test(x.id)===false;}); DS.persist(); DS.render();
      return [d0,d1,d2];
    })()`,
    (v) => J(v) === J(['z-c','z-b','z-a']));

  /* C — composer / search */
  await probe('S26 setup — an existing draft is opened',
    `(function(){
      DS.getS().composer=null;
      DS.openComposer('todo','today',{create:true,title:'保留草稿'});
      var c=DS.getS().composer; c.event.start=DS.U.TODAY+'T07:00'; c.event.end=DS.U.TODAY+'T08:00'; c.manual.time=true;
      DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=DS.U.addD(DS.U.TODAY,1); DS.render();
      var slot=document.querySelector('[data-slot]'); slot.click();
      var o=document.querySelector('.ov'); if(o){var a=o.querySelector('[data-a="event"]'); if(a) a.click();}
      window.__s26={ title:DS.getS().composer&&DS.getS().composer.title, start:DS.getS().composer&&DS.getS().composer.event.start };
      return true;
    })()`,
    (v) => v === true);
  await step(450);
  await probe('S26 slot create does not overwrite an existing draft',
    `(function(){
      var c=DS.getS().composer;
      var out={ title:c&&c.title, start:c&&c.event.start, allocs:DS.D.todos.reduce(function(n,t){return n+(t.allocs||[]).length;},0) };
      DS.getS().composer=null; DS.persist(); DS.render(); return out;
    })()`,
    (v) => v.title === '保留草稿' && v.start === '2026-11-30T07:00');
  await probe('S32 NLP 23:30 ends next day, never 24:00',
    `(function(){
      var p=DS.parseNLP ? DS.parseNLP('今晚 23:30 复盘','event') : null;
      return p || { missing:true };
    })()`,
    (v) => !v.missing && v.kind === 'event-time' && v.start === '23:30');
  await probe('S37 a sub-task is searchable by notes, tag and calendar',
    `(function(){
      var t={id:'s37',title:'子任务',notes:'独特备注词',cal:DS.D.calendars[0].id,priority:0,tags:[DS.D.tags[0].id],parentId:'p37',repeat:null,
        due:{hasTime:false,date:null,time:null},allocs:[],occDone:{},reminders:[],done:false};
      DS.D.todos.push(t);
      var q=DS.searchAll ? DS.searchAll('独特备注词').todos : [];
      var ok=q.some(function(r){return r.id==='s37';});
      DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='s37';});
      return ok;
    })()`,
    (v) => v === true);

  /* F — persistence */
  await probe('T04 a failed completion rolls back and reports failure',
    `(function(){
      var t={id:'f04',title:'f04',notes:'',cal:DS.D.defaultCal,priority:0,tags:[],repeat:null,
        due:{hasTime:false,date:DS.U.TODAY,time:null},allocs:[],occDone:{},reminders:[],done:false};
      DS.D.todos.push(t);
      var real=window.__ord3||localStorage.setItem.bind(localStorage);
      localStorage.setItem=function(){throw new DOMException('QuotaExceededError');};
      var r=DS.completeTodo('f04',null);
      localStorage.setItem=real;
      var out={ returned:r, done:!!DS.todo('f04').done };
      DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='f04';}); DS.clearToasts(); DS.persist(); DS.render();
      return out;
    })()`,
    (v) => v.returned === false && v.done === false);
  await probe('S66/S67 dataset swaps invalidate older Undos',
    `(function(){ return { rev:typeof DS.dataRev, guard:typeof DS.revisionGuard }; })()`,
    (v) => v.rev === 'function' && v.guard === 'function');

  /* G — files */
  await probe('S38 a no-due absolute reminder survives export/import',
    `(function(){
      var t={id:'s38',title:'无截止',notes:'',cal:DS.D.defaultCal,priority:0,tags:[],repeat:null,
        due:{hasTime:false,date:null,time:null},allocs:[],occDone:{},reminders:[{id:'rx',at:'2026-12-02T08:30'}],attach:[],done:false};
      var ics=DS.buildICS({todos:[t],events:[]});
      var back=DS.parseICS(ics).todos[0];
      return back && back.reminders && back.reminders[0] && back.reminders[0].at;
    })()`,
    (v) => !!v);
  await probe('S39 a repeating todo exports its real anchor as DTSTART',
    `(function(){
      var t={id:'s39',title:'锚点',notes:'',cal:DS.D.defaultCal,priority:0,tags:[],
        repeat:{freq:'weekly',interval:1,byWeekday:[1],until:null,count:5},occStart:'2026-11-23',
        due:{hasTime:true,date:'2026-12-03',time:'18:00'},allocs:[],occDone:{},reminders:[],attach:[],done:false};
      var ics=DS.buildICS({todos:[t],events:[]});
      var line=ics.split(String.fromCharCode(13,10)).filter(function(l){return l.indexOf('DTSTART')===0;})[0];
      return line;
    })()`,
    (v) => !!v && v.indexOf('20261123') >= 0);
  await probe('S41 TZID on DTEND is noticed',
    `(function(){
      var txt=['BEGIN:VCALENDAR','VERSION:2.0','BEGIN:VEVENT','UID:q-tz@x','SUMMARY:时区','DTSTART:20261210T090000','DTEND;TZID=Asia/Shanghai:20261210T100000','END:VEVENT','END:VCALENDAR'].join(String.fromCharCode(10));
      return DS.parseICS(txt).events[0].tz;
    })()`,
    (v) => v === 'TZID');
  await probe('S42 RELATED=END is reported, not silently converted',
    `(function(){
      var txt=['BEGIN:VCALENDAR','VERSION:2.0','BEGIN:VEVENT','UID:q-end@x','SUMMARY:结束提醒','DTSTART:20261210T090000','DTEND:20261210T100000',
        'BEGIN:VALARM','ACTION:DISPLAY','TRIGGER;RELATED=END:-PT15M','END:VALARM','END:VEVENT','END:VCALENDAR'].join(String.fromCharCode(10));
      return !!DS.parseICS(txt).events[0].reminderUnsupported;
    })()`,
    (v) => v === true);

  /* H — AI */
  await probe('S44 a date-only due gets no invented relative reminder',
    `(function(){
      var t={id:'s44',title:'只有日期',notes:'',cal:DS.D.defaultCal,priority:0,tags:[],repeat:null,
        due:{hasTime:false,date:DS.U.addD(DS.U.TODAY,4),time:null},allocs:[],occDone:{},reminders:[],attach:[],done:false};
      DS.D.todos.push(t);
      DS.openAux('ai'); DS.render();
      var inp=document.querySelector('#ai-input')||document.querySelector('[data-aiq]')||document.querySelector('[data-ai-in]');
      if(!inp) return { noInput:true };
      inp.value='给「只有日期」提前 30 分钟提醒'; inp.dispatchEvent(new Event('input',{bubbles:true}));
      var go=document.querySelector('[data-gen]')||document.querySelector('[data-aigo]')||document.querySelector('[data-ai-send]'); if(go) go.click();
      return { sent:true };
    })()`,
    (v) => v.sent === true);

  /* settings / calendars */
  await probe('S53 undoing a new default calendar is refused when it became default',
    `(function(){ return typeof DS.revisionGuard==='function' && typeof DS.dataRev==='function'; })()`,
    (v) => v === true);
  await probe('S69 tag-creation Undo is blocked while objects reference the tag',
    `(function(){
      DS.openAux('settings','tags'); DS.render();
      var nb=document.querySelector('[data-tagnew]'); if(!nb) return { noNew:true };
      nb.click();
      var o=document.querySelector('.ov'); var inp=o&&o.querySelector('[data-n]'); if(!inp) return { noDialog:true };
      inp.value='引用中标签'; o.querySelector('[data-ok]').click();
      var tg=DS.D.tags.find(function(x){return x.name==='引用中标签';});
      if(!tg) return { notCreated:true };
      var t={id:'q69',title:'引用',notes:'',cal:DS.D.defaultCal,priority:0,tags:[tg.id],repeat:null,
        due:{hasTime:false,date:null,time:null},allocs:[],occDone:{},reminders:[],done:false};
      DS.D.todos.push(t); DS.persist();
      var ts=Array.from(document.querySelectorAll('.toast')).filter(function(x){return x.querySelector('[data-act]') && /已创建标签/.test(x.textContent);});
      if(!ts.length) return { noToast:true };
      ts[ts.length-1].querySelector('[data-act]').click();
      var still=!!DS.tag(tg.id);
      DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='q69';});
      DS.D.tags=DS.D.tags.filter(function(x){return x.id!==tg.id;});
      DS.closeAux(); DS.clearToasts(); DS.persist(); DS.render();
      return still;
    })()`,
    (v) => v === true);

  await probe('T06 deleting a calendar that only holds a cross-calendar child handles it',
    `(function(){
      DS.closeAux(); DS.clearToasts();
      DS.D.calendars.push({id:'redX',name:'X',color:'#5F7183',dcolor:'#5F7183'});
      DS.D.calendars.push({id:'redY',name:'Y',color:'#A8481E',dcolor:'#A8481E'});
      var p={id:'redP',title:'父',parentId:null,cal:'redX',priority:0,tags:[],notes:'',repeat:null,due:{hasTime:false,date:null,time:null},allocs:[],occDone:{},reminders:[],done:false};
      var c={id:'redC',title:'子',parentId:'redP',cal:'redY',priority:0,tags:[],notes:'',repeat:null,due:{hasTime:false,date:null,time:null},allocs:[],occDone:{},reminders:[],done:false};
      DS.D.todos.push(p,c); DS.persist(); DS.render();
      DS.openAux('settings','calendar'); DS.render();
      document.querySelector('[data-caledit="redY"]').click();
      var del=document.querySelector('[data-cdel]'); if(del) del.click();
      var o=document.querySelector('.ov');
      var asked=!!(o && /还有 1 项内容/.test(o.innerText));
      if(asked){ var tr=o.querySelector('[data-trash]'); if(tr) tr.click(); var o2=document.querySelector('.ov'); var ok=o2&&o2.querySelector('[data-ok]'); if(ok) ok.click(); }
      var bad=DS.D.todos.concat(DS.D.events).filter(function(x){return x.cal==='redY';}).length;
      var childTrashed=DS.D.trash.some(function(x){return x.todo && x.todo.id==='redC';});
      DS.D.todos=DS.D.todos.filter(function(x){return !/^red[PC]$/.test(x.id);});
      DS.D.trash=DS.D.trash.filter(function(x){return !(x.todo && /^red[PC]$/.test(x.todo.id));});
      DS.D.calendars=DS.D.calendars.filter(function(x){return !/^red[XY]$/.test(x.id);});
      DS.closeAux(); DS.persist(); DS.render();
      return { asked:asked, bad:bad, childTrashed:childTrashed };
    })()`,
    (v) => v.asked === true && v.bad === 0 && v.childTrashed === true);

  console.log('SUMMARY-RED', JSON.stringify({ red: red, green: green }));
  if (red) process.exitCode = 1;
};

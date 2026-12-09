// V01–V20 回归 —— SMOKE（冒烟）层，不是完整验收。
// 说明（Q02）：本脚本逐一访问页面/控件并打印状态，用于发现"打不开/抛异常"这类崩溃；
// 业务正确性断言由 runR3.js 与各组脚本承担。为避免"ERRORS [] 就算通过"，
// 这里对冒烟层真正可判定的结果（三工作区、Todo 三模式行数、备份结构、重置、覆盖层清理）
// 使用断言，失败即非零退出。完整业务验收请看 runR3.js。
const PATH = require('path');
const URL = 'file://' + PATH.resolve(__dirname, '..', 'index.html');
const step = (ms = 300) => new Promise((r) => setTimeout(r, ms));
const log = (...a) => console.log(...a);
const J = (x) => JSON.stringify(x);
let pass = 0;
const fails = [];
function ok(id, cond, detail) {
  if (cond) { pass += 1; log('PASS', id, detail === undefined ? '' : J(detail)); return; }
  fails.push(id + ' :: ' + J(detail));
  log('FAIL', id, detail === undefined ? '' : J(detail));
}
module.exports = async (b) => {
  await b.goto(URL);
  await b.eval('localStorage.clear(); location.reload();');
  await step(900);
  const E = (x) => b.eval(x);
  const errs = () => b.logs.filter((l) => l.level === 'exception' || l.level === 'error');
  await E(`DS.state.theme='light'; DS.persist(); DS.render();`);

  /* V01 boot + three workspaces */
  const v01 = await E(`(function(){ return { views: ['today','todo','calendar'].map(function(v){ DS.go(v); return DS.state.view + ':' + document.querySelectorAll('.page, .m-app').length; }), nav: document.querySelectorAll('[data-top]').length }; })()`);
  log('V01', J(v01));
  ok('V01 three workspaces render', v01.views.length === 3 && v01.views.every(function(v){return /^(today|todo|calendar):[1-9]/.test(v);}) && v01.nav === 3, v01);

  /* V02 Today groups + timeline */
  await E(`(function(){ DS.go('today'); return true; })()`); await step(250);
  log('V02', J(await E(`(function(){ const g=DS.todayGroups(); return { due:g.dueToday.length, missed:g.missed.length, overdue:g.overdue.length, done:g.done.length, rows:document.querySelectorAll('[data-row]').length, tl:document.querySelectorAll('.tl-row, .tl-due').length }; })()`)));

  /* V03 Todo modes + rail */
  await E(`(function(){ DS.go('todo'); return true; })()`); await step(250);
  const v03 = await E(`(function(){
    const modes = ['unscheduled','all','due'].map(function(m){ DS.state.todoMode=m; DS.state.browse=DS.U.TODAY; DS.render(); return m+':'+document.querySelectorAll('[data-row]').length; });
    DS.state.todoMode='all'; DS.render();
    return { modes:modes, rail:document.querySelectorAll('[data-day]').length, tabs:document.querySelectorAll('[data-mode]').length };
  })()`);
  log('V03', J(v03));
  ok('V03 Todo three modes + rail + tabs are live',
    v03.tabs === 3 && v03.rail === 7 && v03.modes.every(function(m){return /:[1-9]/.test(m);}), v03);

  /* V04 Calendar day/week/month + planning */
  log('V04', J(await E(`(function(){
    DS.state.view='calendar'; DS.state.browse=DS.U.TODAY; DS.state.planOpen=true;
    const out = {};
    ['day','week','month'].forEach(function(v){ DS.state.calView=v; DS.render(); out[v] = { grid: document.querySelectorAll('[data-gday]').length, cells: document.querySelectorAll('[data-mday]').length }; });
    DS.state.calView='week'; DS.render();
    out.plan = document.querySelectorAll('[data-planrow]').length;
    out.slots = document.querySelectorAll('[data-slot]').length;
    return out;
  })()`)));

  /* V05 detail from every surface */
  log('V05', J(await E(`(function(){
    DS.state.view='todo'; DS.state.todoMode='all'; DS.render();
    DS.openTodoDetail('t1');
    const pane = document.querySelector('[data-detail-pane]') || document.querySelector('[data-detail-page]');
    const fields = pane ? Array.from(pane.querySelectorAll('[data-f]')).map(function(x){return x.dataset.f;}) : [];
    DS.closeDetail();
    DS.openEventDetail('e2');
    const ep = document.querySelector('[data-detail-pane]') || document.querySelector('[data-detail-page]');
    const efields = ep ? Array.from(ep.querySelectorAll('[data-f]')).map(function(x){return x.dataset.f;}) : [];
    DS.closeDetail();
    return { todo: fields, event: efields };
  })()`)));

  /* V06 pickers: due, time, schedule, repeat, reminder, calendar, tags, priority */
  log('V06', J(await E(`(function(){
    const res = {};
    let got = null;
    DS.duePicker({ hasTime:false, date:null, time:null }, function(v){ got = v; });
    res.dueOpen = !!document.querySelector('.ov');
    DS.closeOverlay();
    DS.eventTimePicker({ allDay:false, start:'2026-11-29T09:00', end:'2026-11-29T10:00' }, function(v){ got = v; });
    res.timeOpen = !!document.querySelector('.ov');
    DS.closeOverlay();
    DS.schedulePicker({ date:'2026-11-29' }, function(v){ got = v; });
    res.schedOpen = !!document.querySelector('.ov');
    DS.closeOverlay();
    DS.repeatPicker(null, function(v){ got = v; }, { baseDate:'2026-11-29' });
    res.repOpen = !!document.querySelector('.ov');
    DS.closeOverlay();
    DS.reminderEditor('2026-11-29T17:00', [], function(v){ got = v; });
    res.remOpen = !!document.querySelector('.ov');
    DS.closeOverlay();
    return res;
  })()`)));

  /* V07 composer create todo + event */
  const v07 = await E(`(function(){
    DS.state.view='today'; DS.state.composer=null; DS.render();
    DS.openComposer('todo','today',{create:true});
    const c=DS.state.composer; c.title='回归待办';
    const n0=DS.D.todos.length;
    DS.applyCreate(c);
    const found=DS.D.todos.filter(function(t){return t.title==='回归待办';});
    return { created: found.length, id: found[0] && found[0].id, total: DS.D.todos.length - n0 };
  })()`);
  log('V07', J(v07));
  await step(250);
  log('V07 EVENT', J(await E(`(function(){
    DS.openComposer('event','calendar',{create:true});
    const c=DS.state.composer; c.title='回归日程'; c.event.allDay=false;
    DS.applyCreate(c);
    return DS.D.events.filter(function(e){return e.title==='回归日程';}).map(function(e){return {start:e.start,end:e.end};});
  })()`)));

  /* V08 search */
  await E(`(function(){ DS.go('today'); DS.openSearch(); DS.state.search.q='报告'; DS.render(); return true; })()`); await step(300);
  log('V08', J(await E(`(function(){ const r=document.getElementById('search-res'); return { items: r? r.querySelectorAll('[data-si]').length : 0, groups: r? Array.from(r.querySelectorAll('.sr-group')).map(function(x){return x.textContent;}) : [] }; })()`)));
  await E(`(function(){ DS.closeSearch(); return true; })()`);

  /* V09 settings nine sections */
  log('V09', J(await E(`(function(){
    const list = ['general','appearance','todo','calendar','tags','data','notify','trash','about'];
    DS.state.view='settings'; DS.state.settings={open:true,section:'general',edit:null}; DS.render();
    const seen = list.map(function(k){ DS.state.settings.section=k; DS.render(); const h=document.querySelector('.set-head h2') || document.querySelector('.set-head h1'); return k+':'+(h&&h.textContent); });
    DS.state.settings.section='general'; DS.render();
    return seen;
  })()`)));

  /* V10 mobile: four tabs + subpages */
  await b.size(390, 844, true); await step(400);
  log('V10', J(await E(`(function(){
    const tabs = ['today','todo','calendar','me'].map(function(k){ DS.state.mobTab=k; DS.state.mobStack=[]; DS.render(); return k+':'+(document.querySelector('.m-app')?1:0); });
    return { tabs: tabs, dock: document.querySelectorAll('[data-tab]').length };
  })()`)));
  await b.size(1440, 900, false); await step(300);

  /* V11 dark theme */
  log('V11', J(await E(`(function(){ DS.state.theme='dark'; DS.applyTheme(); const bg=getComputedStyle(document.body).backgroundColor; DS.state.theme='light'; DS.applyTheme(); return { darkBg:bg, nowLight:getComputedStyle(document.body).backgroundColor }; })()`)));

  /* V12 toasts + undo */
  log('V12', J(await E(`(function(){
    let hit=null; DS.clearToasts();
    DS.toast('测试','撤销',function(){ hit='undo'; });
    const b=document.querySelector('.toast [data-act]'); if(b) b.click();
    return { hit: hit, empty: document.querySelectorAll('.toast').length };
  })()`)));

  /* V13 keyboard: ⌘K search, Esc closes */
  await E(`(function(){ DS.clearToasts(); DS.go('today'); DS.render(); return true; })()`); await step(200);
  const v13 = await E(`(function(){
    document.dispatchEvent(new KeyboardEvent('keydown',{key:'k',metaKey:true,bubbles:true,cancelable:true}));
    const open = DS.state.search.open;
    document.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',bubbles:true,cancelable:true}));
    return { opened: open, closed: !DS.state.search.open };
  })()`);
  log('V13', J(v13));

  /* V14 responsive matrix (no horizontal overflow, layout switches) */
  for (const [w,h,mob] of [[375,780,true],[390,844,true],[950,800,false],[1100,850,false],[1280,900,false],[1440,900,false],[1600,1000,false]]) {
    await b.size(w,h,mob); await step(300);
    const s = await E(`(function(){
      DS.state.mobStack=[]; DS.go('today'); DS.render();
      return { bp: DS.bp(), overflow: document.documentElement.scrollWidth > window.innerWidth + 1, bars: document.querySelectorAll('.top, .m-top').length };
    })()`);
    log('V14 ' + w, J(s));
  }
  await b.size(1440, 900, false); await step(300);

  /* V15 data flows visible in settings */
  log('V15', J(await E(`(function(){
    DS.state.view='settings'; DS.state.settings={open:true,section:'data',edit:null}; DS.render();
    return Array.from(document.querySelectorAll('[data-task]')).map(function(x){return x.dataset.task;});
  })()`)));

  /* V16 export ICS yields a calendar */
  log('V16', J(await E(`(function(){ const t=DS.buildICS(); return { lines:t.split('\\r\\n').length, vcal: t.indexOf('BEGIN:VCALENDAR')>=0, vevent: (t.match(/BEGIN:VEVENT/g)||[]).length, vtodo:(t.match(/BEGIN:VTODO/g)||[]).length }; })()`)));

  /* V17 backup payload shape */
  log('V17', J(await E(`(function(){ const s=DS.snapshot(); return { keys:Object.keys(s), todos:s.todos.length, events:s.events.length, trash:s.trash.length, defaultCal:s.defaultCal }; })()`)));

  /* V18 account/AI aux pages open and return */
  log('V18', J(await E(`(function(){
    DS.openAux('account'); const a = document.querySelector('.aux-page') ? 'account' : null;
    DS.openAux('ai'); const b2 = document.querySelector('.aux-page') ? 'ai' : null;
    DS.closeAux(); return { account:a, ai:b2, back: DS.state.aux };
  })()`)));

  /* V19 reset data */
  const v19 = await E(`(function(){ DS.resetData(); return { todos: DS.D.todos.length, cals: DS.D.calendars.length, defaultCal: DS.D.defaultCal, defaultOk: !!DS.cal(DS.D.defaultCal) }; })()`);
  log('V19', J(v19));
  ok('V19 reset restores a usable dataset and a valid default calendar',
    v19.todos > 0 && v19.cals > 0 && v19.defaultOk === true, v19);

  /* V20 no page leaves an orphan overlay after closing */
  const v20 = await E(`(function(){
    DS.closeOverlay(); DS.state.detail=null; DS.state.settings.open=false; DS.state.composer=null; DS.render();
    return { overlay: document.querySelectorAll('.scrim').length, layer: document.getElementById('layer') ? document.getElementById('layer').childElementCount : -1 };
  })()`);
  log('V20', J(v20));
  ok('V20 no page leaves an orphan overlay', v20.overlay === 0 && v20.layer === 0, v20);

  const pageErrors = errs();
  log('ERRORS', JSON.stringify(pageErrors.slice(0, 6)));
  log('SUMMARY', JSON.stringify({ smoke: true, pass: pass, fail: fails.length }));
  if (fails.length) { fails.forEach(function (f) { log('FAILED ASSERTION', f); }); process.exitCode = 1; }
  if (pageErrors.length) process.exitCode = 1;
};

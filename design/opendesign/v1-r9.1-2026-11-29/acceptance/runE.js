// E 组验收：Today/Todo/Calendar/导航与响应式（B13/R14/R15/R17/R18/R21/R27/R33/R34/R35）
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
  await E(`DS.state.theme='light'; DS.state.view='today'; DS.state.browse=DS.U.TODAY; DS.state.todoMode='all'; DS.persist(); DS.render();`);

  /* ---------- B13: a same-day timed due that already passed belongs to exactly one group ---------- */
  const b13 = await E(`(function(){
    const t = DS.todo('t1'); /* due today 17:00, timed */
    const now = DS.U.nowMin();
    const groups = DS.todayGroups();
    const inDue = groups.dueToday.some(function(x){return x.id==='t1';});
    const inOverdue = groups.overdue.some(function(x){return x.id==='t1';});
    const inMissed = groups.missed.some(function(x){return x.todo.id==='t1';});
    return { now:now, dueTime:t.due.time, inDue:inDue, inOverdue:inOverdue, inMissed:inMissed, exclusive: (inDue?1:0)+(inOverdue?1:0)+(inMissed?1:0) };
  })()`);
  log('B13', J(b13));
  /* same-day overdue by simulating a past due time: due 00:05 with now later */
  const b13b = await E(`(function(){
    const t = DS.todo('t2'); const prev = JSON.parse(JSON.stringify(t.due));
    t.due = { hasTime:true, date:DS.U.TODAY, time:'00:05' };
    const g = DS.todayGroups();
    const inDue = g.dueToday.some(function(x){return x.id==='t2';});
    const inOverdue = g.overdue.some(function(x){return x.id==='t2';});
    t.due = prev; DS.persist();
    return { inDue:inDue, inOverdue:inOverdue, total:(inDue?1:0)+(inOverdue?1:0) };
  })()`);
  log('B13 SAME-DAY PAST', J(b13b));

  /* ---------- R35: a repeating todo whose raw due is in the past still appears, once ---------- */
  /* Desktop and Mobile must agree on the Todo all-view: one row per series, and one
     row per real occurrence when an occurrence is listed. The previous version counted
     Today rows on desktop and Todo rows on mobile, which is not the same surface. */
  const r35 = await E(`(function(){
    DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null; DS.persist(); DS.render();
    const rows = Array.from(document.querySelectorAll('[data-row]')).map(function(x){return x.dataset.row;});
    const t4count = rows.filter(function(x){return x==='t4';}).length;
    const t16count = rows.filter(function(x){return x==='t16';}).length;
    /* no series may be listed twice in the inventory */
    const counts = {}; rows.forEach(function(x){ counts[x]=(counts[x]||0)+1; });
    const dupIds = Object.keys(counts).filter(function(k){ return counts[k]>1; });
    return { view:'todo', t4:t4count, t16:t16count, rows:rows.length, dupIds:dupIds };
  })()`);
  log('R35 DESKTOP', J(r35));
  /* Today still lists today's real occurrence (missed yesterday is separate, not a dup of today) */
  const r35t = await E(`(function(){
    DS.state.view='today'; DS.state.detail=null; DS.render();
    const rows = Array.from(document.querySelectorAll('[data-row]')).map(function(x){return x.dataset.row+'@'+(x.dataset.occ||'');});
    const t4rows = rows.filter(function(x){return x.indexOf('t4@')===0;});
    return { t4rows:t4rows, t4dups:t4rows.length - new Set(t4rows).size };
  })()`);
  log('R35 TODAY', J(r35t));
  await b.size(390, 844, true); await step(450);
  const r35m = await E(`(function(){
    DS.state.mobTab='todo'; DS.state.todoMode='all'; DS.state.mobStack=[]; DS.render();
    const ids = Array.from(document.querySelectorAll('[data-mrow]')).map(function(x){return x.dataset.mrow;});
    return { rows: ids.length, t4: ids.filter(function(x){return x==='t4';}).length, t16: ids.filter(function(x){return x==='t16';}).length, dup: ids.length - new Set(ids).size, hasBoth: ids.indexOf('t4')>=0 && ids.indexOf('t16')>=0 };
  })()`);
  log('R35 MOBILE', J(r35m));

  /* ---------- R34: month view marks every real due, not just today ---------- */
  const r34 = await E(`(function(){
    /* t9 is due in 6 days and has no plan: the month cell for that day must show a dot */
    const d = DS.U.addD(DS.U.TODAY, 6);
    const marks = DS.dueMarkers(d);
    const markTitle = marks.map(function(m){return m.time+' '+m.todo.title;});
    DS.state.mobTab='calendar'; DS.state.mobCalView='month'; DS.state.browse=DS.U.TODAY; DS.render();
    const cell = document.querySelector('[data-mday="'+d+'"]');
    return { date:d, markers:markTitle, cellDots: cell ? cell.querySelectorAll('.mmc-dots i').length : null, inGrid: !!cell };
  })()`);
  log('R34 MONTH', J(r34));

  /* ---------- R33: the Today timeline entry opens the real today day view ---------- */
  await E(`(function(){ DS.state.mobCalView='day'; DS.state.browse=DS.U.addD(DS.U.TODAY,12); DS.state.mobTab='today'; DS.render(); return true; })()`);
  await step(350);
  await E(`(function(){const b=document.querySelector('[data-mgo-cal]'); if(!b) return false; b.click(); return true;})()`);
  await step(400);
  const r33 = await E(`(function(){
    return { tab:DS.state.mobTab, view:DS.state.mobCalView, browse:DS.state.browse, today:DS.U.TODAY };
  })()`);
  log('R33', J(r33));

  /* ---------- R14: mobile Search → detail → back returns to the same query in one step ---------- */
  await E(`(function(){ DS.state.mobTab='today'; DS.render(); DS.openSearch(); return true; })()`);
  await step(350);
  await E(`(function(){const q=document.getElementById('search-input'); q.value='报告'; q.dispatchEvent(new Event('input',{bubbles:true})); return q.value;})()`);
  await step(350);
  const r14a = await E(`(function(){
    const res = document.getElementById('search-res');
    const items = Array.from(res.querySelectorAll('[data-si]')).map(function(x){return x.dataset.k+':'+x.dataset.id;});
    return { q:DS.state.search.q, items: items.slice(0,3) };
  })()`);
  log('R14 SEARCH', J(r14a));
  await E(`(function(){const r=document.getElementById('search-res'); const it=r.querySelector('[data-si]'); it.click(); return it.dataset.k+':'+it.dataset.id;})()`);
  await step(400);
  const r14b = await E(`(function(){
    return { stack: DS.state.mobStack.map(function(p){return p.kind;}), searchReturn: !!DS.state.search.return, q: DS.state.search.return && DS.state.search.return.q };
  })()`);
  log('R14 OPEN', J(r14b));
  await E(`(function(){const b=document.querySelector('[data-back]'); if(!b) return 'no-back'; b.click(); return 'ok';})()`);
  await step(400);
  const r14c = await E(`(function(){
    return { searchOpen: DS.state.search.open, q: DS.state.search.q, stack: DS.state.mobStack.map(function(p){return p.kind;}) };
  })()`);
  log('R14 BACK', J(r14c));
  await E(`(function(){DS.state.search.open=false; DS.state.search.q=''; DS.render(); return true;})()`);
  await b.size(1440, 900, false); await step(400);

  /* ---------- R17: desktop subtask detail returns to the parent detail, not the list ---------- */
  await E(`(function(){
    const t = DS.todo('t1');
    if (!DS.D.todos.some(function(x){return x.parentId==='t1';})) DS.createChild(t, '论文文献综述');
    DS.state.view='todo'; DS.state.todoMode='all'; DS.state.browse=DS.U.TODAY; DS.persist(); DS.render();
    DS.openTodoDetail('t1'); return true;
  })()`);
  await step(350);
  const r17a = await E(`(function(){ return { open: DS.state.detail && DS.state.detail.id, bp: DS.bp() };})()`);
  log('R17 PARENT', J(r17a));
  log('R17 SUBBTN', await E(`(function(){
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const b=pane && pane.querySelector('[data-subopen]');
    if(!b) return {noSub:true, subs: pane ? pane.querySelectorAll('.sub-row').length : 0, hasSubnew: !!(pane&&pane.querySelector('[data-subnew]'))};
    b.click(); return b.dataset.subopen;
  })()`));
  await step(400);
  const r17b = await E(`(function(){ return { open: DS.state.detail && DS.state.detail.id, parent: DS.state.detail && DS.state.detail.from && DS.state.detail.from.parent };})()`);
  log('R17 CHILD', J(r17b));
  await E(`(function(){ DS.closeDetail(); return true; })()`);
  await step(400);
  const r17c = await E(`(function(){ return { backTo: DS.state.detail && DS.state.detail.id };})()`);
  log('R17 BACK', J(r17c));

  /* ---------- R18: opening and closing the Calendar inspector restores grid AND planning scroll ---------- */
  await E(`(function(){
    DS.closeDetail && DS.closeDetail();
    DS.state.view='calendar'; DS.state.calView='week'; DS.state.planOpen=true; DS.state.browse=DS.U.TODAY; DS.state.detail=null; DS.render();
    /* scroll both surfaces by hand, as a user would */
    const g = document.querySelector('[data-gscroll]'); if (g) g.scrollTop = 260;
    const p = document.querySelector('[data-plan-scroll]'); if (p) p.scrollTop = 120;
    return { grid: g ? g.scrollTop : null, plan: p ? p.scrollTop : null };
  })()`);
  await step(350);
  log('R18 SCROLLED', J(await E(`(function(){const g=document.querySelector('[data-gscroll]'); const p=document.querySelector('[data-plan-scroll]'); return { grid:g?g.scrollTop:null, plan:p?p.scrollTop:null };})()`)));
  /* open an event block → inspector replaces planning; close → both back */
  await E(`(function(){const b=document.querySelector('[data-ev]'); if(!b) return 'no-ev'; b.click(); return 'ok';})()`);
  await step(400);
  const r18a = await E(`(function(){ return { detail: DS.state.detail && DS.state.detail.id, hasPane: !!document.querySelector('[data-detail-pane]'), hasPlan: !!document.querySelector('[data-plan-scroll]'), scrolls:(DS.state.scrolls||[]).map(function(x){return {k:x.key,g:x.snap.grid,p:x.snap.plan};}) };})()`);
  log('R18 OPEN', J(r18a));
  await E(`(function(){ DS.closeDetail(); return true; })()`);
  await step(450);
  const r18b = await E(`(function(){
    const g=document.querySelector('[data-gscroll]'); const p=document.querySelector('[data-plan-scroll]');
    const a=document.querySelector('[data-agscroll]');
    return { grid:g?g.scrollTop:null, plan:p?p.scrollTop:null, agenda:a?a.scrollTop:null, pending: DS.state.pendingScroll, gh:g&&g.scrollHeight, gch:g&&g.clientHeight };
  })()`);
  log('R18/R27 RESTORED', J(r18b));

  /* ---------- R27: the agenda surface has its own captured scroll, restored separately ---------- */
  /* the agenda pane belongs to the Month view; the old block used Week, so it could
     never observe this surface */
  await E(`(function(){
    DS.closeDetail && DS.closeDetail();
    DS.state.view='calendar'; DS.state.calView='month'; DS.state.browse=DS.U.TODAY; DS.state.detail=null; DS.render();
    return true;
  })()`);
  await b.size(1280, 620, false);
  await step(400);
  const r27a = await E(`(function(){
    const a=document.querySelector('[data-agscroll]'); if(!a) return { noAgenda:true };
    a.scrollTop = 200;
    return { scrolled: a.scrollTop, h: a.scrollHeight, ch: a.clientHeight };
  })()`);
  log('R27 AGENDA SCROLLED', J(r27a));
  await E(`(function(){ const row=document.querySelector('.ag-row[data-ev]'); if(row){ row.click(); return 'row'; } const cell=document.querySelector('[data-mday] .mcel'); if(cell){ cell.click(); return 'cell'; } return 'no-entry'; })()`);
  await step(400);
  await E(`(function(){ DS.closeDetail(); return true; })()`);
  await step(500);
  const r27b = await E(`(function(){
    const a=document.querySelector('[data-agscroll]');
    return { agenda:a?a.scrollTop:null, pending: DS.state.pendingScroll, h:a&&a.scrollHeight, ch:a&&a.clientHeight };
  })()`);
  log('R27 AGENDA RESTORED', J(r27b));
  await b.size(1440, 900, false); await step(350);

  /* ---------- R21: crossing the current item's end updates the Now card ---------- */
  /* deterministic fixture: an event that spans the current minute, then the clock
     is moved exactly onto its end. The zero-minute boundary must show "接下来". */
  const r21 = await E(`(function(){
    const now = DS.U.nowMin();
    const startMin = Math.max(0, now - 30);
    const endMin = Math.min(23 * 60, now + 30);
    const mk = function(id, title, a, b){
      return { id:id, title:title, notes:'', loc:'', cal:'work', tags:[],
        start: DS.U.TODAY + 'T' + DS.U.clock(a), end: DS.U.TODAY + 'T' + DS.U.clock(b),
        allDay:false, repeat:null, reminders:[], exdates:[], attach:[] };
    };
    DS.D.events = DS.D.events.filter(function(x){return x.id!=='r21ev' && x.id!=='r21next';});
    /* two deterministic fixtures: the running one ends exactly when the next begins */
    DS.D.events.push(mk('r21ev','R21 当前事项', startMin, endMin));
    DS.D.events.push(mk('r21next','R21 下一事项', endMin, Math.min(23*60+59, endMin + 25)));
    DS.persist(); DS.state.view='today'; DS.state.detail=null; DS.render();
    const card = document.querySelector('[data-now-obj]');
    return { fixture:DS.U.TODAY+'T'+DS.U.clock(startMin)+'–'+DS.U.TODAY+'T'+DS.U.clock(endMin), next:DS.U.TODAY+'T'+DS.U.clock(endMin), nowMin: now, currentCard: card ? card.textContent.replace(/\s+/g,' ').slice(0,80) : null };
  })()`);
  log('R21 SETUP', J(r21));
  const r21c = await E(`(function(){
    const RealDate = Date;
    const t0 = RealDate.now();
    const e = DS.ev('r21ev');
    const now = DS.U.nowMin();
    const endMin = DS.U.mins(e.end.slice(11, 16));
    /* the ticker must roll the Now card on the end boundary itself, not five minutes
       later. Put the clock one minute before, take the baseline, then move exactly
       onto the boundary and tick once. */
    let offset = endMin - now;
    class FakeDate extends RealDate {
      constructor(...a){ if (a.length) super(...a); else super(t0 + offset * 60000); }
      static now(){ return t0 + offset * 60000; }
    }
    window.Date = FakeDate;
    try {
      offset = endMin - now - 1;
      DS._tickOnce();
      const pre = document.querySelector('[data-now-obj]');
      const preText = pre ? pre.textContent.replace(/\s+/g,' ').slice(0,90) : null;
      offset = endMin - now;
      DS._tickOnce();
      const clock = document.querySelector('[data-clock]');
      const card = document.querySelector('[data-now-obj]');
      return { beforeBoundary: preText, movedTo: DS.U.TODAY + ' ' + DS.U.clock(endMin), clock: clock && clock.textContent,
        nowCard: card ? card.textContent.replace(/\s+/g,' ').slice(0,90) : null,
        nextShown: !!card && card.textContent.indexOf('R21 下一事项') >= 0 };
    } finally { window.Date = RealDate; DS.D.events = DS.D.events.filter(function(x){return x.id!=='r21ev' && x.id!=='r21next';}); DS.persist(); DS.render(); }
  })()`);
  log('R21 TICK', J(r21c));

  /* ---------- R15: Search-created Event uses Browse Date only in Calendar ---------- */
  const r15 = await E(`(function(){
    /* from Today: expect today, not browse */
    DS.state.view='today'; DS.state.browse=DS.U.addD(DS.U.TODAY, 4); DS.state.composer=null; DS.state.search.open=true; DS.state.search.origin='today'; DS.state.search.q='会议';
    DS.render();
    DS.searchCreate('event', '会议');
    const c = DS.state.composer;
    return { origin:c.origin, start:c.event.start, today:DS.U.TODAY, browse:DS.U.addD(DS.U.TODAY,4) };
  })()`);
  log('R15 TODAY', J(r15));
  await E(`(function(){ DS.discardDraft(true); DS.state.view='calendar'; DS.state.browse=DS.U.addD(DS.U.TODAY,4); DS.state.search.open=true; DS.state.search.origin='calendar'; DS.state.composer=null; DS.render(); DS.searchCreate('event','会议'); return true; })()`);
  await step(300);
  log('R15 CALENDAR', J(await E(`(function(){const c=DS.state.composer; return { origin:c.origin, start:c.event.start, browse:DS.U.addD(DS.U.TODAY,4) };})()`)));
  await E(`(function(){ DS.discardDraft(true); return true; })()`);

  /* ---------- responsive: the three pages keep their grouping at each width ---------- */
  const sizes = [[375, 780, true], [390, 844, true], [950, 800, false], [1100, 850, false], [1280, 900, false], [1440, 900, false], [1600, 1000, false]];
  for (const [w, h, mob] of sizes) {
    await b.size(w, h, mob); await step(350);
    const snap = await E(`(function(){
      DS.state.view='today'; DS.state.detail=null; DS.render();
      const due = document.querySelectorAll('[data-row]').length;
      const ag = document.querySelectorAll('.tl-row, .m-tl-row, .ag-row').length;
      return { bp:DS.bp(), rows:due, agenda:ag, overflowX: document.documentElement.scrollWidth > window.innerWidth + 1 };
    })()`);
    log('VIEW ' + w, J(snap));
  }
  await b.size(1440, 900, false); await step(300);

  log('ERRORS', JSON.stringify(b.logs.filter((l) => l.level === 'exception' || l.level === 'error').slice(0, 6)));
};

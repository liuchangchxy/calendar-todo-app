// DaySpark R9.1 第八至十轮验收（R8-A–H / U110–U134，真 Chrome/CDP）
// 每个用例都从真实入口进入（详情对话框、共享写入函数、设置页、日历拖拽/缩放），
// 断言修复后的业务结果；失败即非零退出。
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

module.exports = async (b) => {
  await b.goto(URL);
  await b.eval('localStorage.clear(); location.reload();');
  await step(900);
  const E = (x) => b.eval(x);
  await b.size(1440, 900, false); await step(300);

  await E(`(function(){
    DS.state.theme='light'; DS.state.view='today'; DS.state.browse=DS.U.TODAY;
    DS.state.todoMode='all'; DS.state.detail=null; DS.state.mobStack=[]; DS.state.composer=null;
    DS.state.showDone=true;
    window.U=DS.U;
    window.__mk=function(o){
      const t={ id:DS.uid('r7'), title:'R7', notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
        due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], subtasks:[], reminders:[], attach:[], done:false };
      return Object.assign(t, o||{});
    };
    window.__ov=function(){ return document.querySelector('.ov') || document.querySelector('.mob'); };
    window.__ovClick=function(sel){ const o=__ov(); const x=o&&o.querySelector(sel); if(!x) return false; x.click(); return true; };
    window.__toastBtn=function(re){
      const ts=Array.from(document.querySelectorAll('.toast'));
      const hit=ts.filter(function(x){ return re.test(x.textContent) && x.querySelector('[data-act]'); }).pop();
      if(!hit) return false; hit.querySelector('[data-act]').click(); return true;
    };
    window.__lastMsg=function(){
      const m=Array.from(document.querySelectorAll('.toast .msg'));
      return m.length ? m[m.length-1].textContent : '';
    };
    window.__failNext=function(){ window.__origSet=Storage.prototype.setItem; Storage.prototype.setItem=function(){ throw new DOMException('QuotaExceededError'); }; };
    window.__restoreSet=function(){ if(window.__origSet){ Storage.prototype.setItem=window.__origSet; window.__origSet=null; } };
    window.__disk=function(){ try { return JSON.parse(localStorage.getItem('dayspark.r9.1')||'{}'); } catch(e){ return null; } };
    DS.persist(); DS.render(); return true;
  })()`);

  /* ================= R8-A：改重复规则时，失去实例的计划必须先被点名 ================= */
  const r8a = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const anchor=U.TODAY, next=U.addD(U.TODAY,7), off=U.addD(U.TODAY,1);
    const t=__mk({ id:'r8a', title:'R8A系列',
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(anchor)],until:null,count:null},
      occStart:anchor, occDone:{},
      allocs:[{ id:'r8a-a', date:anchor, start:'09:00', end:'10:00', occDate:anchor },
              { id:'r8a-b', date:next, start:'11:00', end:'12:00', occDate:next },
              { id:'r8a-c', date:off, start:'13:00', end:'14:00', occDate:off }] });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('r8a'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    document.querySelector('[data-r="monthly"]').click();
    document.querySelector('[data-ok]').click();
    const ov=__ov(); const text=ov?ov.textContent:'';
    const asked=/不再属于任何实例/.test(text);
    if(ov){ const okb=ov.querySelector('[data-ok]'); if(okb) okb.click(); }
    const bad=t.allocs.filter(function(a){ return a.occDate && !DS.repMatch(t.repeat,t.occStart,a.occDate); });
    const unowned=t.allocs.filter(function(a){ return !a.occDate && !DS.repMatch(t.repeat,t.occStart,a.date); });
    const out={ asked:asked, rule:t.repeat&&t.repeat.freq, ids:t.allocs.map(function(a){return a.id;}),
      bad:bad.length, unowned:unowned.length };
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='r8a';}); DS.persist(); return out;
  })()`);
  ok('R8-A 规则变更先点名失去实例的计划，且不留无归属计划',
    r8a.asked === true && r8a.rule === 'monthly' && r8a.bad === 0 && r8a.unowned === 0 &&
    r8a.ids.indexOf('r8a-a') >= 0 && r8a.ids.indexOf('r8a-c') < 0, r8a);

  const r8a2 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const anchor=U.TODAY, off=U.addD(U.TODAY,1);
    const t=__mk({ id:'r8a2', title:'R8A2系列',
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(anchor)],until:null,count:null},
      occStart:anchor, occDone:{},
      allocs:[{ id:'r8a2-c', date:off, start:'13:00', end:'14:00', occDate:off }] });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('r8a2'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    document.querySelector('[data-r="monthly"]').click();
    document.querySelector('[data-ok]').click();
    const alt=__ovClick('[data-alt]');
    const out={ alt:alt, rule:t.repeat&&t.repeat.freq, allocs:t.allocs.length, same:t.allocs[0]&&t.allocs[0].occDate===off };
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='r8a2';}); DS.persist(); return out;
  })()`);
  ok('R8-A 选择“先不改规则”时不写入任何内容',
    r8a2.alt === true && r8a2.rule === 'weekly' && r8a2.allocs === 1 && r8a2.same === true, r8a2);

  /* ================= R8-B：完成后的撤销若写入失败，必须回滚 ================= */
  const r8b = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'r8b', title:'R8B', allocs:[{ id:'r8b-p', date:U.addD(U.TODAY,2), start:'09:00', end:'10:00', occDate:null }] });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.completeTodo('r8b');
    const doneAfter=t.done, plansAfter=(t.allocs||[]).length;
    __failNext();
    const clicked=__toastBtn(/已完成「R8B」/);
    __restoreSet();
    const disk=__disk(); const dt=disk&&disk.data&&disk.data.todos&&disk.data.todos.find(function(x){return x.id==='r8b';});
    const out={ doneAfter:doneAfter, plansAfter:plansAfter, clicked:clicked, done:t.done, plans:(t.allocs||[]).length,
      diskDone:dt&&dt.done, diskPlans:dt&&(dt.allocs||[]).length, msg:__lastMsg() };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='r8b';}); DS.persist(); return out;
  })()`);
  ok('R8-B 撤销写入被拒时，内存与磁盘都保持已完成状态',
    r8b.doneAfter === true && r8b.plansAfter === 0 && r8b.clicked === true &&
    r8b.done === true && r8b.plans === 0 && r8b.diskDone === true && r8b.diskPlans === 0 &&
    /没有执行|未生效|保持现状/.test(r8b.msg || ''), r8b);

  const r8b2 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const d=U.TODAY, next=U.addD(d,1);
    /* a plan attached to a FUTURE occurrence survives completion of today (only
       plans that have not started are released), so the Undo must restore today's
       completion and leave that plan exactly as it was. */
    const t=__mk({ id:'r8b2', title:'R8B2', repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:d, occDone:{},
      allocs:[{ id:'r8b2-p', date:next, start:'09:00', end:'10:00', occDate:next }] });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.completeTodo('r8b2', d);
    __failNext(); const clicked=__toastBtn(/已完成/); __restoreSet();
    const out={ clicked:clicked, occ:!!t.occDone[d], plans:(t.allocs||[]).length, msg:__lastMsg() };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='r8b2';}); DS.persist(); return out;
  })()`);
  ok('R8-B 重复实例同样回滚',
    r8b2.clicked === true && r8b2.occ === true && r8b2.plans === 1 &&
    /没有执行|未生效|保持现状/.test(r8b2.msg || ''), r8b2);

  /* ================= R8-C：旧撤销不得吞掉更新的安排 ================= */
  const r8c = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'r8c', title:'R8C' });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.completeTodo('r8c');
    const doneToast=Array.from(document.querySelectorAll('.toast')).filter(function(x){return /已完成「R8C」/.test(x.textContent);})[0];
    DS.completeTodo('r8c'); /* 取消完成 */
    DS.arrangeTodo(t, { date:U.addD(U.TODAY,3), start:'11:00', end:'12:00' });
    const before=(t.allocs||[]).length;
    if(doneToast) doneToast.querySelector('[data-act]').click();
    const out={ done:t.done, before:before, after:(t.allocs||[]).length, msg:__lastMsg() };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='r8c';}); DS.persist(); return out;
  })()`);
  ok('R8-C 完成后的旧撤销不会静默删除更新的计划',
    r8c.done === false && r8c.before === 1 && r8c.after === 1 &&
    /不再可用|过期计划|新的计划/.test(r8c.msg || ''), r8c);

  /* ================= R8-D：无关写入不再让局部撤销失效 ================= */
  const r8d = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const a=__mk({ id:'r8d-a', title:'R8D甲', allocs:[{ id:'r8d-p', date:U.addD(U.TODAY,2), start:'09:00', end:'10:00', occDate:null }] });
    const b=__mk({ id:'r8d-b', title:'R8D乙' });
    DS.D.todos.push(a,b); DS.persist(); DS.render();
    DS.completeTodo('r8d-a');
    const released=(a.allocs||[]).length;
    DS.go('todo');
    b.title='R8D乙改'; DS.persist(); DS.render();
    const clicked=__toastBtn(/已完成「R8D甲」/);
    const out={ released:released, clicked:clicked, done:a.done, plans:(a.allocs||[]).length,
      bkept:b.title==='R8D乙改', msg:__lastMsg(), view:DS.state.view };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='r8d-a'&&x.id!=='r8d-b';}); DS.persist(); return out;
  })()`);
  ok('R8-D 切页与编辑其他对象后，局部撤销仍然有效',
    r8d.released === 0 && r8d.clicked === true && r8d.done === false && r8d.plans === 1 &&
    r8d.bkept === true && r8d.view === 'todo', r8d);

  /* ================= R8-E：开启/关闭重复的撤销失败回滚 ================= */
  const r8e = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'r8e', title:'R8E' }); DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('r8e'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    document.querySelector('[data-r="daily"]').click();
    document.querySelector('[data-ok]').click();
    const on={ repeat:!!t.repeat, start:t.occStart||null };
    __failNext(); const clicked=__toastBtn(/已开启重复/); __restoreSet();
    const out={ on:on, clicked:clicked, repeat:!!t.repeat, start:t.occStart||null, msg:__lastMsg() };
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='r8e';}); DS.persist(); return out;
  })()`);
  ok('R8-E 开启重复的撤销失败时，系列保持开启且字段不变',
    r8e.on.repeat === true && r8e.clicked === true && r8e.repeat === true &&
    r8e.start === r8e.on.start && /没有生效|保持现状/.test(r8e.msg || ''), r8e);

  const r8e2 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'r8e2', title:'R8E2',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.TODAY, occDone:{} });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('r8e2'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    document.querySelector('[data-r="none"]').click();
    document.querySelector('[data-ok]').click();
    const off={ repeat:!!t.repeat };
    __failNext(); const clicked=__toastBtn(/已关闭重复/); __restoreSet();
    const out={ off:off, clicked:clicked, repeat:!!t.repeat, msg:__lastMsg() };
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='r8e2';}); DS.persist(); return out;
  })()`);
  ok('R8-E 关闭重复的撤销失败时，系列保持关闭',
    r8e2.off.repeat === false && r8e2.clicked === true && r8e2.repeat === false &&
    /没有生效|保持现状/.test(r8e2.msg || ''), r8e2);

  /* ================= R8-F：拖动/缩放的真实写入结果 ================= */
  const r8f = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const e={ id:'r8f', title:'R8F日程', notes:'', loc:'', cal:DS.D.defaultCal, tags:[],
      start:U.TODAY+'T09:00', end:U.TODAY+'T10:00', allDay:false, repeat:null, reminders:[], exdates:[], attach:[] };
    DS.D.events.push(e); DS.persist();
    DS.state.view='calendar'; DS.state.calView='week'; DS.state.browse=U.TODAY; DS.render();
    const rz=document.querySelector('[data-ev="r8f"] [data-rz-ev]');
    if(!rz) return { missing:true };
    const evt=(ty,y)=>new MouseEvent(ty,{clientY:y,bubbles:true,cancelable:true});
    rz.dispatchEvent(evt('mousedown',200));
    document.dispatchEvent(evt('mousemove',260));
    __failNext(); document.dispatchEvent(evt('mouseup',260)); __restoreSet();
    const out={ missing:false, end:e.end, msg:__lastMsg() };
    DS.D.events=DS.D.events.filter(function(x){return x.id!=='r8f';}); DS.persist(); return out;
  })()`);
  ok('R8-F 日程缩放写入被拒时恢复结束时间，且不报告成功',
    r8f.missing === false && /T10:00$/.test(r8f.end || '') &&
    /没有调整|没有保存|恢复原值/.test(r8f.msg || ''), r8f);

  const r8f2 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'r8f2', title:'R8F计划', allocs:[{ id:'r8f2-a', date:U.TODAY, start:'14:00', end:'15:00', occDate:null }] });
    DS.D.todos.push(t); DS.persist();
    DS.state.view='calendar'; DS.state.calView='week'; DS.state.browse=U.TODAY; DS.render();
    const rz=document.querySelector('[data-alloc="r8f2-a"] [data-rz-alloc]');
    if(!rz) return { missing:true };
    const evt=(ty,y)=>new MouseEvent(ty,{clientY:y,bubbles:true,cancelable:true});
    rz.dispatchEvent(evt('mousedown',200));
    document.dispatchEvent(evt('mousemove',260));
    __failNext(); document.dispatchEvent(evt('mouseup',260)); __restoreSet();
    const a=t.allocs[0];
    const out={ missing:false, end:a.end, msg:__lastMsg() };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='r8f2';}); DS.persist(); return out;
  })()`);
  ok('R8-F 计划缩放写入被拒时恢复结束时间',
    r8f2.missing === false && r8f2.end === '15:00' &&
    /没有调整|没有保存|恢复原值/.test(r8f2.msg || ''), r8f2);

  /* ================= R8-G：恢复/撤销的真实写入结果 ================= */
  const r8g = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'r8g', title:'R8G回收' }); DS.D.todos.push(t); DS.persist(); DS.render();
    DS.trashTodo('r8g'); DS.render();
    const item=DS.D.trash.filter(function(x){return x.todo&&x.todo.id==='r8g';})[0];
    const trashId=item&&item.id;
    DS.openAux('settings','trash'); DS.render();
    const btn=document.querySelector('[data-trr="'+trashId+'"]');
    __failNext(); if(btn) btn.click(); __restoreSet();
    const out={ btn:!!btn, stillTrashed:DS.D.trash.some(function(x){return x.id===trashId;}),
      live:!!DS.todo('r8g'), msg:__lastMsg() };
    DS.closeAux(); DS.D.trash=[]; DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='r8g';}); DS.persist(); return out;
  })()`);
  ok('R8-G 恢复写入被拒时对象留在回收站，不回到列表',
    r8g.btn === true && r8g.stillTrashed === true && r8g.live === false &&
    /没有恢复|保持原样/.test(r8g.msg || ''), r8g);

  const r8g2 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'r8g2', title:'R8G撤销' }); DS.D.todos.push(t); DS.persist(); DS.render();
    DS.trashTodo('r8g2');
    DS.D.trash=[]; DS.persist(); /* 回收站条目被永久删除 */
    const clicked=__toastBtn(/已移到回收站/);
    const out={ clicked:clicked, live:!!DS.todo('r8g2'), msg:__lastMsg() };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='r8g2';}); DS.persist(); return out;
  })()`);
  ok('R8-G/U133 永久删除后的旧撤销不能复活对象',
    r8g2.clicked === true && r8g2.live === false && /永久删除|无法撤销/.test(r8g2.msg || ''), r8g2);

  /* ================= R8-H：AI 撤销同步提案记录 ================= */
  const r8h = await E(`(function(){
    DS.clearToasts();
    const item={ kind:'todo', kindLabel:'新建', text:'R8H 记录', cal:DS.D.defaultCal,
      data:{ title:'R8H任务', due:{hasTime:false,date:null,time:null} } };
    const res=DS.applyProposal('R8H', [item]);
    const entry=DS.state.aiLog[DS.state.aiLog.length-1];
    const created=DS.D.todos.filter(function(x){return x.title==='R8H任务';})[0];
    const clicked=__toastBtn(/撤销本次/);
    const out={ res:res, created:!!created, clicked:clicked, gone:!DS.todo(created&&created.id),
      status:entry&&entry.items[0].status, undone:!!(entry&&entry.undone) };
    const disk=__disk();
    const diskEntry=disk&&disk.aiLog&&disk.aiLog[disk.aiLog.length-1];
    out.diskStatus=diskEntry&&diskEntry.items[0].status;
    DS.D.todos=DS.D.todos.filter(function(x){return x.title!=='R8H任务';}); DS.persist(); return out;
  })()`);
  ok('R8-H AI 撤销在同一次写入里把提案项标为已撤销',
    r8h.res === true && r8h.created === true && r8h.clicked === true && r8h.gone === true &&
    r8h.status === 'revoked' && r8h.undone === true && r8h.diskStatus === 'revoked', r8h);

  /* ================= U110/U111：手机 Today 行携带当天实例 ================= */
  await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'u110', title:'U110重复', due:{hasTime:false,date:U.TODAY,time:null},
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.addD(U.TODAY,-3), occDone:{} });
    DS.D.todos.push(t); DS.persist(); DS.render(); return true;
  })()`);
  await b.size(390, 844, true); await step(450);
  /* mobile keeps per-tab state; land on Today through the real dock, then use the
     real "还有 N 项" control (the hidden extras are not a list) */
  await E(`(function(){ DS.mobileSwitch('today'); DS.state.exp={}; DS.state.showDone=true; DS.render(); return true; })()`);
  await step(350);
  await E(`(function(){ const b=document.querySelector('[data-mexp="due"]'); if(b) b.click(); return true; })()`);
  await step(300);
  const u110b = await E(`(function(){
    const row=document.querySelector('[data-mrow="u110"]');
    const due=Array.from(document.querySelectorAll('.m-sec')).find(function(s){return /今天截止/.test(s.textContent);});
    return { occ: row&&row.dataset.mocc, today:U.TODAY, exists:!!row,
      inDue: !!(due&&due.querySelector('[data-mrow="u110"]')),
      dbg:{ mobTab:DS.state.mobTab, view:DS.state.view, stack:(DS.state.mobStack||[]).length,
        exp:DS.state.exp, dueCount:document.querySelectorAll('[data-mrow]').length,
        secs:Array.from(document.querySelectorAll('.m-sec')).map(function(x){return x.textContent.slice(0,8);}),
        isMobile:DS.isMobile(), main:!!document.querySelector('.m-app') && !document.querySelector('.page') } };
  })()`);
  ok('U110 手机 Today 的重复截止行携带真实实例日期',
    u110b.exists === true && u110b.occ === u110b.today && u110b.inDue === true, u110b);

  /* U111: a series whose TODAY instance has no due clock is not overdue — the
     stored anchor belongs to its first occurrence, not to this day. */
  const u111 = await E(`(function(){
    const t=__mk({ id:'u111', title:'U111无时刻', due:{hasTime:false,date:U.TODAY,time:null},
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(U.TODAY)],until:null,count:null},
      occStart:U.addD(U.TODAY,-21), occDone:{} });
    DS.D.todos.push(t); DS.persist();
    const out={ overdue:DS.isOverdue(t,U.TODAY), dueToday:DS.isDueToday(t) };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u111';}); return out;
  })()`);
  ok('U111 系列当天的实例按它自己这一天的截止判断，不沿用锚点的时刻',
    u111.overdue === false && u111.dueToday === true, u111);

  const u111b = await E(`(function(){
    const t=__mk({ id:'u111b', title:'U111已逾期', due:{hasTime:true,date:U.TODAY,time:'00:00'},
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.TODAY, occDone:{} });
    DS.D.todos.push(t); DS.persist();
    DS.mobileSwitch('today'); DS.state.exp={}; DS.render();
    const m=document.querySelector('[data-mexp="overdue"]'); if(m) m.click();
    const sec=Array.from(document.querySelectorAll('.m-sec')).find(function(x){return /已逾期/.test(x.textContent);});
    const row=sec&&sec.querySelector('[data-mrow="u111b"]');
    const out={ exists:!!row, occ: row&&row.dataset.mocc, today:U.TODAY };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u111b';}); DS.persist(); return out;
  })()`);
  ok('U111 手机 Today 的已逾期重复行同样携带当天实例',
    u111b.exists === true && u111b.occ === u111b.today, u111b);
  await b.size(1440, 900, false); await step(400);

  /* ================= U112：计划完成态按所属实例 ================= */
  const u112 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const d=U.TODAY, next=U.addD(d,1);
    const t=__mk({ id:'u112', title:'U112', repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},
      occStart:d, occDone:{ [d]:true },
      allocs:[{ id:'u112-today', date:d, start:'09:00', end:'10:00', occDate:d },
              { id:'u112-next', date:next, start:'09:00', end:'10:00', occDate:next }] });
    DS.D.todos.push(t); DS.persist();
    const out={ today:DS.planDone(t,t.allocs[0],d), next:DS.planDone(t,t.allocs[1],next),
      rev1:DS.planDone(t,t.allocs[1],d), rev2:DS.planDone(t,t.allocs[0],next) };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u112';}); DS.persist(); return out;
  })()`);
  ok('U112 计划读取它所属实例的完成状态',
    u112.today === true && u112.next === false && u112.rev1 === false && u112.rev2 === true, u112);

  /* ================= U113/U114：手机原位保留与截止页日期 ================= */
  await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'u113', title:'U113原位', due:{hasTime:false,date:U.TODAY,time:null} });
    DS.D.todos.push(t); DS.persist(); DS.render(); return true;
  })()`);
  await b.size(390, 844, true); await step(400);
  await E(`(function(){
    DS.mobileSwitch('today'); DS.state.exp={}; DS.state.showDone=true; DS.render();
    const b=document.querySelector('[data-mexp="due"]'); if(b) b.click();
    const row=document.querySelector('[data-mrow="u113"]'); const ck=row&&row.querySelector('[data-mck]');
    if(ck) ck.click(); return true;
  })()`);
  await step(400);
  const u113b = await E(`(function(){
    const row=document.querySelector('[data-mrow="u113"]');
    return { pinned:!!row, done: !!(row&&/\\bdone\\b/.test(row.className)), group: row&&row.dataset.mgroup };
  })()`);
  ok('U113 手机 Today 完成后的行在原组原位保留',
    u113b.pinned === true && u113b.done === true && u113b.group === 'today', u113b);

  const u114 = await E(`(function(){
    DS.state.mobTab='todo'; DS.state.mobStack=[]; DS.state.todoMode='due';
    const d=U.addD(U.TODAY,2); DS.state.browse=d;
    const t=__mk({ id:'u114', title:'U114截止', due:{hasTime:false,date:d,time:null} });
    DS.D.todos.push(t); DS.persist(); DS.render();
    const row=document.querySelector('[data-mrow="u114"]'); const ck=row&&row.querySelector('[data-mck]'); if(ck) ck.click();
    const after=document.querySelector('[data-mrow="u114"]');
    return { date:d, pinned:!!after, done: !!(after&&/\\bdone\\b/.test(after.className)), count:document.querySelectorAll('[data-mrow="u114"]').length };
  })()`);
  ok('U114 在截止日完成的普通待办留在该日期',
    u114.pinned === true && u114.done === true && u114.count === 1, u114);
  await b.size(1440, 900, false); await step(400);

  /* ================= U115/U116：桌面截止列表的筛选与去重 ================= */
  const u115 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts(); DS.state.view='todo'; DS.state.todoMode='all'; DS.state.browse=U.TODAY;
    DS.state.todoFilter={cal:null,tag:null};
    const other=DS.D.calendars.find(function(c){return c.id!==DS.D.defaultCal;});
    const t=__mk({ id:'u115', title:'U115筛选', cal:other.id });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.completeTodo('u115');
    const pinnedVisible=!!document.querySelector('[data-row="u115"]');
    DS.state.todoFilter={cal:DS.D.defaultCal, tag:null}; DS.render();
    const row=document.querySelector('[data-row="u115"]');
    const out={ pinnedVisible:pinnedVisible, row:!!row };
    DS.state.todoFilter={cal:null,tag:null};
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u115';}); DS.persist(); return out;
  })()`);
  ok('U115 原位保留的完成行不会绕过正在生效的日历筛选',
    u115.pinnedVisible === true && u115.row === false, u115);

  const u116 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts(); DS.state.todoMode='due'; DS.state.browse=U.TODAY;
    const t=__mk({ id:'u116', title:'U116去重', due:{hasTime:false,date:U.TODAY,time:null} });
    DS.D.todos.push(t); DS.persist(); DS.render();
    document.querySelector('[data-row="u116"] [data-ck]').click();
    document.querySelector('[data-row="u116"] [data-ck]').click();
    const rows=document.querySelectorAll('[data-row="u116"]');
    const out={ count:rows.length };
    DS.state.todoMode='all';
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u116';}); DS.persist(); return out;
  })()`);
  ok('U116 完成→取消后同一对象只有一行',
    u116.count === 1, u116);

  /* ================= U117：子任务计数与行一致 ================= */
  const u117 = await E(`(function(){
    DS.closeDetail();
    const p=__mk({ id:'u117p', title:'U117父' });
    const c=__mk({ id:'u117c', title:'U117子', parentId:'u117p',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.TODAY, occDone:{}, done:false });
    DS.D.todos.push(p,c); DS.persist();
    const ctOf=function(){
      const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
      if(!pane) return null;
      const h=Array.from(pane.querySelectorAll('.section-h')).find(function(x){ return /子任务/.test(x.textContent); });
      return h&&h.querySelector('.ct');
    };
    DS.openTodoDetail('u117p'); DS.render();
    const a=ctOf();
    c.occDone[U.TODAY]=true; DS.persist(); DS.render();
    const b=ctOf();
    const out={ before:a&&a.textContent, after:b&&b.textContent };
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u117p'&&x.id!=='u117c';}); DS.persist(); return out;
  })()`);
  ok('U117 子任务计数读取与行相同的按实例状态',
    u117.before === '0/1' && u117.after === '1/1', u117);

  /* ================= U118–U121：单次详情的系列字段 ================= */
  const u118 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const d=U.TODAY;
    const t=__mk({ id:'u118', title:'U118系列', notes:'系列备注', priority:2, tags:[],
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.addD(d,-2), occDone:{} });
    DS.D.todos.push(t); DS.persist();
    DS.openTodoDetail('u118', d); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const out={ titleRO:!!pane.querySelector('[data-title]').readOnly,
      notesRO:!!pane.querySelector('[data-notes]').readOnly,
      prioDis:!!pane.querySelector('[data-prio="3"]').disabled };
    DS.state.detail.date=null; DS.render();
    const p2=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    out.seriesTitleRO=!!p2.querySelector('[data-title]').readOnly;
    out.seriesNotesRO=!!p2.querySelector('[data-notes]').readOnly;
    out.seriesPrioDis=!!p2.querySelector('[data-prio="3"]').disabled;
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u118';}); DS.persist(); return out;
  })()`);
  ok('U118/U119 单次实例只读系列标题/备注/优先级，切到系列后可编辑',
    u118.titleRO === true && u118.notesRO === true && u118.prioDis === true &&
    u118.seriesTitleRO === false && u118.seriesNotesRO === false && u118.seriesPrioDis === false, u118);

  const u120 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.D.tags.push({id:'r7-tag', name:'R7标签', color:'#5E7A64'});
    const d=U.TODAY;
    const t=__mk({ id:'u120', title:'U120系列', tags:['r7-tag'],
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.addD(d,-2), occDone:{} });
    DS.D.todos.push(t); DS.persist();
    DS.openTodoDetail('u120', d); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const x=pane.querySelector('[data-rmtag]');
    const out={ disabled:!!(x&&x.disabled), tags:(t.tags||[]).length };
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(y){return y.id!=='u120';});
    DS.D.tags=DS.D.tags.filter(function(y){return y.id!=='r7-tag';}); DS.persist(); return out;
  })()`);
  ok('U120 单次实例不能静默移除系列标签',
    u120.disabled === true && u120.tags === 1, u120);

  const u121 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const d=U.TODAY;
    const t=__mk({ id:'u121', title:'U121系列',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.addD(d,-2), occDone:{}, reminders:[] });
    DS.D.todos.push(t); DS.persist();
    DS.openTodoDetail('u121', d); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    pane.querySelector('[data-f="remind"]').click();
    const ov=__ov(); const ask=ov?/属于整个系列/.test(ov.textContent):false;
    const closed=__ovClick('[data-c]');
    const out={ ask:ask, closed:closed };
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(y){return y.id!=='u121';}); DS.persist(); return out;
  })()`);
  ok('U121 从单次实例改提醒需显式确认“应用到系列”',
    u121.ask === true && u121.closed === true, u121);

  /* ================= U122：系列入口的完成状态文案 ================= */
  const u122 = await E(`(function(){
    DS.closeDetail();
    const d=U.TODAY;
    const t=__mk({ id:'u122', title:'U122系列', repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},
      occStart:U.addD(d,-2), occDone:{ [U.addD(d,-1)]:true } });
    DS.D.todos.push(t); DS.persist();
    DS.openTodoDetail('u122'); DS.render();
    let p=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const series=(p.querySelector('[data-done]')||{}).textContent||'';
    DS.openTodoDetail('u122', d); DS.render();
    p=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const single=(p.querySelector('[data-done]')||{}).textContent||'';
    const out={ series:series.trim(), single:single.trim() };
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(y){return y.id!=='u122';}); DS.persist(); return out;
  })()`);
  ok('U122 系列入口是中性的“选择实例”，只有实例才显示真实完成状态',
    u122.series.indexOf('选择实例') >= 0 && u122.single.indexOf('完成') >= 0 &&
    u122.single.indexOf('选择实例') < 0, u122);

  /* ================= U123：同日重叠实例可见 ================= */
  const u123 = await E(`(function(){
    const d=U.TODAY;
    const e={ id:'u123', title:'U123重叠', notes:'', loc:'', cal:DS.D.defaultCal, tags:[],
      start:U.addD(d,-1)+'T23:00', end:d+'T01:00', allDay:false,
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.addD(d,-4), reminders:[], exdates:[], attach:[] };
    DS.D.events.push(e); DS.persist();
    const insts=DS.evInstances(e, d);
    const blocks=DS.blocksOn(d).filter(function(x){return x.type==='event'&&x.ref.id==='u123';});
    const tonight=blocks.filter(function(x){return x.occStart===d;}).length;
    const out={ n:insts.length, starts:insts.map(function(x){return x.occStart;}), blocks:blocks.length, tonight:tonight };
    DS.D.events=DS.D.events.filter(function(x){return x.id!=='u123';}); DS.persist(); return out;
  })()`);
  ok('U123 跨两日的每日日程在第二天暴露两个真实实例',
    u123.n === 2 && u123.blocks === 2 && u123.tonight === 1, u123);

  /* ================= U124：Now 使用当日裁剪段 ================= */
  const u124 = await E(`(function(){
    const d=U.TODAY;
    const a={ id:'u124a', date:d, start:'23:00', end:'01:00', endDate:U.addD(d,1) };
    const seg=DS.allocSeg(a,d);
    return { start:seg&&seg.start, end:seg&&seg.end };
  })()`);
  ok('U124 跨夜计划在开始日读作 23:00–24:00',
    u124.start === '23:00' && u124.end === '24:00', u124);

  /* ================= U125：手机详情页阻止定时重绘 ================= */
  await b.size(390, 844, true); await step(400);
  const u125 = await E(`(function(){
    DS.closeDetail(); DS.closeOverlay(); DS.state.mobTab='today'; DS.state.mobStack=[];
    DS.state.search.open=false; DS.state.aux=null; DS.state.settings.open=false; DS.state.composer=null;
    DS.state.overlay=null; DS.render();
    const why=function(){ return { detail:!!DS.state.detail, overlay:!!document.querySelector('.scrim'),
      aux:!!DS.state.aux, composer:!!DS.state.composer, search:!!DS.state.search.open,
      active:(document.activeElement&&document.activeElement.tagName)||'', stack:DS.state.mobStack.length }; };
    const idleBefore=DS.isIdle();
    DS.openTodoDetail('u110', U.TODAY); DS.render();
    const openIdle=DS.isIdle();
    DS.closeDetail();
    const closedIdle=DS.isIdle();
    return { idleBefore:idleBefore, openIdle:openIdle, closedIdle:closedIdle, why:why() };
  })()`);
  ok('U125 打开手机详情时不是空闲态（定时重绘被延后）',
    u125.idleBefore === true && u125.openIdle === false && u125.closedIdle === true, u125);
  await b.size(1440, 900, false); await step(400);

  /* ================= U126：归一化只作用于传入数据集 ================= */
  const u126 = await E(`(function(){
    const d=JSON.parse(JSON.stringify(DS.D));
    d.tags.push({ id:'work-label', name:'Work', color:'#5E7A64' });
    d.todos.push({ id:'u126t', title:'U126', notes:'', cal:d.defaultCal, priority:0, tags:['work-label'],
      due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], subtasks:[], reminders:[], attach:[], done:false });
    const res=DS.applyData(d);
    const t=DS.todo('u126t');
    const kept=!!t&&t.tags[0]==='work-label';
    const tagsAfterFirst=JSON.stringify(DS.D.tags.map(function(x){return x.id;}).sort());
    const live=JSON.stringify(DS.D);
    __failNext();
    const d2=JSON.parse(JSON.stringify(DS.D));
    d2.todos.push({ id:'u126x', title:'X', notes:'', cal:d2.defaultCal, priority:0, tags:['未知标签'],
      due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], subtasks:[], reminders:[], attach:[], done:false });
    const res2=DS.applyData(d2);
    __restoreSet();
    const after=JSON.stringify(DS.D);
    const out={ ok:res&&res.ok, kept:kept, refused:res2&&res2.ok===false, same:live===after,
      tagsSame:tagsAfterFirst===JSON.stringify(DS.D.tags.map(function(x){return x.id;}).sort()) };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u126t';});
    DS.D.tags=DS.D.tags.filter(function(x){return x.id!=='work-label';});
    DS.persist(); return out;
  })()`);
  ok('U126 标签解析使用传入数据集；被拒的整体恢复不碰现有数据',
    u126.ok === true && u126.kept === true && u126.refused === true &&
    u126.same === true && u126.tagsSame === true, u126);

  /* ================= U127：已完成普通待办开启重复后仍可见 ================= */
  const u127 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'u127', title:'U127完成', done:true, doneAt:U.TODAY });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('u127'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    document.querySelector('[data-r="daily"]').click();
    document.querySelector('[data-ok]').click();
    DS.closeDetail();
    DS.state.view='todo'; DS.state.todoMode='all'; DS.render();
    const row=document.querySelector('[data-row="u127"]');
    const out={ repeat:!!t.repeat, done:!!t.done, migrated:!!(t.occDone&&t.occDone[U.TODAY]), visible:!!row };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u127';}); DS.persist(); return out;
  })()`);
  ok('U127 完成的普通待办开启重复后，把完成迁移到实例并保持系列可见',
    u127.repeat === true && u127.done === false && u127.migrated === true && u127.visible === true, u127);

  /* ================= U128：完成可选已完成实例，安排不可 ================= */
  const u128 = await E(`(function(){
    const d=U.TODAY, y=U.addD(d,-1);
    const t=__mk({ id:'u128', title:'U128系列', repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},
      occStart:U.addD(d,-3), occDone:{ [y]:true }, due:{hasTime:false,date:U.addD(d,-3),time:null} });
    DS.D.todos.push(t); DS.persist();
    const complete=DS.occChoices(t,d,30,'complete');
    const arrange=DS.occChoices(t,d,30);
    const out={ doneListed:complete.indexOf(y)>=0, openListed:complete.indexOf(d)>=0, arrangeDone:arrange.indexOf(y)>=0 };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u128';}); DS.persist(); return out;
  })()`);
  ok('U128 完成能到已完成的过去实例，安排不能',
    u128.doneListed === true && u128.openListed === true && u128.arrangeDone === false, u128);

  /* ================= U129：逾期使用真实实例 ================= */
  const u129 = await E(`(function(){
    const d=U.TODAY, tom=U.addD(d,1), wed=U.addD(d,3);
    const t=__mk({ id:'u129', title:'U129重复', due:{hasTime:true,date:U.addD(d,-7),time:'00:00'},
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(d)],until:null,count:null}, occStart:U.addD(d,-7), occDone:{} });
    const p=__mk({ id:'u129p', title:'U129普通', due:{hasTime:true,date:tom,time:'09:00'} });
    DS.D.todos.push(t,p); DS.persist();
    const out={ futureRepeat:DS.isOverdue(t,tom), nonInstance:DS.isOverdue(t,wed),
      futurePlain:DS.isOverdue(p,tom), todayRepeat:DS.isOverdue(t,d) };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u129'&&x.id!=='u129p';}); DS.persist(); return out;
  })()`);
  ok('U129 未来日与非实例日不逾期；当天真实实例可逾期',
    u129.futureRepeat === false && u129.nonInstance === false &&
    u129.futurePlain === false && u129.todayRepeat === true, u129);

  /* ================= U130：计划链接真实实例 ================= */
  const u130 = await E(`(function(){
    const mon=U.weekStart(U.TODAY);
    const wed=U.addD(mon,2);
    const t=__mk({ id:'u130', title:'U130', repeat:{freq:'weekly',interval:1,byWeekday:[3],until:null,count:null}, occStart:mon, occDone:{},
      allocs:[{ id:'u130a', date:mon, start:'09:00', end:'10:00' }] });
    DS.D.todos.push(t); DS.persist();
    const occ=DS.nearestOcc(t, mon);
    const bad=!!occ && !DS.repMatch(t.repeat,t.occStart,occ);
    const out={ occ:occ, wed:wed, bad:bad };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u130';}); DS.persist(); return out;
  })()`);
  ok('U130 非实例星期的计划链接到最近的真实实例',
    u130.occ === u130.wed && u130.bad === false, u130);

  /* ================= U131：跨夜重复日程的 EXDATE 归属 ================= */
  const u131 = await E(`(function(){
    const d=U.TODAY, mon=U.weekStart(d), tue=U.addD(mon,1);
    const e={ id:'u131', title:'U131跨夜', notes:'', loc:'', cal:DS.D.defaultCal, tags:[],
      start:mon+'T23:00', end:tue+'T01:00', allDay:false,
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(mon)],until:null,count:null}, occStart:mon, reminders:[], exdates:[], attach:[] };
    DS.D.events.push(e); DS.persist();
    const identity=DS.evInstance(e, tue).occStart;
    DS.deleteEventOccurrence(e, tue);
    const out={ mon:mon, identity:identity, exdates:(e.exdates||[]).slice(),
      tueGone:!DS.eventSegment(e,tue), monGone:!DS.eventSegment(e,mon), nextAlive:!!DS.eventSegment(e,U.addD(tue,7)) };
    DS.D.events=DS.D.events.filter(function(x){return x.id!=='u131';}); DS.persist(); return out;
  })()`);
  ok('U131 删除跨夜实例的后半段，排除的是它的真实开始日',
    u131.identity === u131.mon && u131.exdates.length === 1 && u131.exdates[0] === u131.mon &&
    u131.tueGone === true && u131.monGone === true && u131.nextAlive === true, u131);

  /* ================= U132：完成窗口定时器不打断编辑 ================= */
  await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const a=__mk({ id:'u132a', title:'U132完成' });
    const b=__mk({ id:'u132b', title:'U132编辑' });
    DS.D.todos.push(a,b); DS.persist(); DS.render();
    DS.completeTodo('u132a');
    DS.openTodoDetail('u132b'); DS.render();
    const inp=document.querySelector('[data-detail-pane] [data-subnew]')||document.querySelector('[data-detail-page] [data-subnew]');
    inp.focus(); inp.value='未提交的子任务'; return true;
  })()`);
  await step(5600);
  const u132 = await E(`(function(){
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const inp=pane&&pane.querySelector('[data-subnew]');
    const out={ value:inp&&inp.value, focused:document.activeElement===inp, detailStill:!!pane };
    DS.closeDetail();
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u132a'&&x.id!=='u132b';}); DS.persist(); return out;
  })()`);
  ok('U132 5 秒完成清扫不会重建编辑器或丢失输入',
    u132.value === '未提交的子任务' && u132.focused === true && u132.detailStill === true, u132);

  /* ================= U133：永久删除日程后的旧撤销 ================= */
  const u133 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const e={ id:'u133', title:'U133日程', notes:'', loc:'', cal:DS.D.defaultCal, tags:[],
      start:U.TODAY+'T09:00', end:U.TODAY+'T10:00', allDay:false, repeat:null, reminders:[], exdates:[], attach:[] };
    DS.D.events.push(e); DS.persist();
    DS.trashEvent('u133');
    DS.D.trash=DS.D.trash.filter(function(x){return !(x.event&&x.event.id==='u133');}); DS.persist();
    const clicked=__toastBtn(/已移到回收站/);
    const out={ clicked:clicked, live:!!DS.ev('u133'), msg:__lastMsg() };
    DS.D.events=DS.D.events.filter(function(x){return x.id!=='u133';}); DS.persist(); return out;
  })()`);
  ok('U133 永久删除后的旧撤销不能复活日程',
    u133.clicked === true && u133.live === false && /永久删除|无法撤销/.test(u133.msg || ''), u133);

  /* ================= U134：显示已完成设置覆盖所有列表 ================= */
  const u134 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'u134', title:'U134完成', done:true, doneAt:U.TODAY,
      due:{hasTime:false,date:U.TODAY,time:null} });
    DS.D.todos.push(t); DS.persist();
    const hasDone=function(){ return Array.from(document.querySelectorAll('.grp')).some(function(b){return /已完成/.test(b.textContent);}); };
    DS.state.view='today'; DS.state.showDone=false; DS.render();
    const todayHasDone=hasDone();
    DS.state.view='todo'; DS.state.todoMode='due'; DS.state.browse=U.TODAY; DS.render();
    const dueHasDone=hasDone();
    DS.state.showDone=true; DS.render();
    const restored=hasDone();
    DS.state.showDone=true;
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='u134';}); DS.persist();
    return { todayHasDone:todayHasDone, dueHasDone:dueHasDone, restored:restored };
  })()`);
  ok('U134 “隐藏已完成”在 Today 与截止列表都生效，并可恢复',
    u134.todayHasDone === false && u134.dueHasDone === false && u134.restored === true, u134);

  /* the gate also requires a real page-error report, not just assertions */
  log('ERRORS', JSON.stringify(b.logs.filter((l) => l.level === 'exception' || l.level === 'error').slice(0, 6)));
  /* ---------------- summary ---------------- */
  log('SUMMARY ' + J({ pass, fail: fails.length }));
  if (fails.length) {
    log('FAILED ASSERTIONS');
    fails.forEach((f) => log('FAILED ASSERTION ' + f));
    process.exitCode = 1;
  }
  await E(`(function(){
    DS.closeDetail(); DS.state.view='today'; DS.state.mobTab='today'; DS.state.mobStack=[];
    DS.state.todoMode='all'; DS.state.showDone=true; DS.state.todoFilter={cal:null,tag:null};
    DS.persist(); DS.render(); return true;
  })()`);
};

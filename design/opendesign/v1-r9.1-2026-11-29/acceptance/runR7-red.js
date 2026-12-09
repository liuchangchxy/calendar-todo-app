// RED evidence on baseline e15488c3 — the same business operations as runR7.js,
// observed through entries that exist in this revision. Each line prints the real
// baseline result; "buggy":true means the defect reproduces. This script is evidence,
// not a gate: it never fakes a failure and never relies on an API merely being absent.
const PATH = require('path');
const URL = 'file://' + PATH.resolve(__dirname, '..', 'index.html');
const step = (ms = 320) => new Promise((r) => setTimeout(r, ms));
const log = (...a) => console.log(...a);
const J = (x) => JSON.stringify(x);

let reproduced = 0, total = 0;
function red(id, buggy, observed) {
  total += 1;
  if (buggy) reproduced += 1;
  log((buggy ? 'RED' : 'GREEN') + ' ' + id + ' ' + J(observed));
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
      const t={ id:DS.uid('red'), title:'RED', notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
        due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], subtasks:[], reminders:[], attach:[], done:false };
      return Object.assign(t, o||{});
    };
    window.__ov=function(){ return document.querySelector('.ov') || document.querySelector('.mob'); };
    window.__toastBtn=function(re){
      const ts=Array.from(document.querySelectorAll('.toast,m-toast'));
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

  /* R8-A：改每周→每月，失去实例的计划被静默改成无归属 */
  const a = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const anchor=U.TODAY, next=U.addD(U.TODAY,7);
    const t=__mk({ id:'red-a', title:'RED-A',
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(anchor)],until:null,count:null},
      occStart:anchor, occDone:{},
      allocs:[{ id:'red-a1', date:anchor, start:'09:00', end:'10:00', occDate:anchor },
              { id:'red-a2', date:next, start:'11:00', end:'12:00', occDate:next }] });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('red-a'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    document.querySelector('[data-r="monthly"]').click();
    document.querySelector('[data-ok]').click();
    const asked=__ov()?/不再属于任何实例/.test(__ov().textContent):false;
    const ov=__ov(); if(ov){ const ok=ov.querySelector('[data-ok]'); if(ok) ok.click(); }
    const unowned=t.allocs.filter(function(x){ return !x.occDate && DS.repMatch(t.repeat,t.occStart,x.date)===false; });
    const out={ asked:asked, rule:t.repeat&&t.repeat.freq, allocs:t.allocs.map(function(x){return {id:x.id,occ:x.occDate||null};}), unowned:unowned.length };
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-a';}); DS.persist(); return out;
  })()`);
  red('R8-A', a.asked === false && a.unowned > 0, a);

  /* R8-B：完成撤销写入失败，内存已回滚但提示未执行（内存与磁盘不一致） */
  const bchk = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'red-b', title:'RED-B', allocs:[{ id:'red-bp', date:U.addD(U.TODAY,2), start:'09:00', end:'10:00', occDate:null }] });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.completeTodo('red-b');
    __failNext(); const clicked=__toastBtn(/已完成「RED-B」/); __restoreSet();
    const disk=__disk(); const dt=disk&&disk.data&&disk.data.todos&&disk.data.todos.find(function(x){return x.id==='red-b';});
    const out={ clicked:clicked, memDone:t.done, memPlans:(t.allocs||[]).length, diskDone:dt&&dt.done, diskPlans:dt&&(dt.allocs||[]).length, msg:__lastMsg() };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-b';}); DS.persist(); return out;
  })()`);
  red('R8-B', bchk.clicked === true && bchk.memDone === false && bchk.diskDone === true, bchk);

  /* R8-C：取消完成的撤销不检查后来安排，也不释放计划 */
  const c = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'red-c', title:'RED-C' });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.completeTodo('red-c');
    DS.completeTodo('red-c');
    const cancelToast=Array.from(document.querySelectorAll('.toast')).filter(function(x){return /已取消完成「RED-C」/.test(x.textContent);})[0];
    DS.arrangeTodo(t,{date:U.addD(U.TODAY,3),start:'11:00',end:'12:00'});
    const plansBefore=(t.allocs||[]).length;
    if(cancelToast) cancelToast.querySelector('[data-act]').click();
    const out={ done:t.done, plansBefore:plansBefore, plansAfter:(t.allocs||[]).length, msg:__lastMsg() };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-c';}); DS.persist(); return out;
  })()`);
  red('R8-C', c.done === true && c.plansAfter === 1, c);

  /* R8-D：切页/编辑其他对象后，完成撤销被全局 revision 拒绝 */
  const d = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const a=__mk({ id:'red-d1', title:'RED-D1', allocs:[{ id:'red-dp', date:U.addD(U.TODAY,2), start:'09:00', end:'10:00', occDate:null }] });
    const b2=__mk({ id:'red-d2', title:'RED-D2' });
    DS.D.todos.push(a,b2); DS.persist(); DS.render();
    DS.completeTodo('red-d1');
    DS.go('todo');
    b2.title='RED-D2改'; DS.persist(); DS.render();
    const clicked=__toastBtn(/已完成「RED-D1」/);
    const out={ clicked:clicked, done:a.done, plans:(a.allocs||[]).length, msg:__lastMsg() };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-d1'&&x.id!=='red-d2';}); DS.persist(); return out;
  })()`);
  red('R8-D', d.clicked === true && d.done === true, d);

  /* R8-E：开启重复的撤销写入失败后内存已被改成非系列，提示却称仍开启 */
  const e = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'red-e', title:'RED-E' });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('red-e'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    document.querySelector('[data-r="daily"]').click();
    document.querySelector('[data-ok]').click();
    __failNext(); const clicked=__toastBtn(/已开启重复/); __restoreSet();
    const disk=__disk(); const dt=disk&&disk.data&&disk.data.todos&&disk.data.todos.find(function(x){return x.id==='red-e';});
    const out={ clicked:clicked, memRepeat:!!t.repeat, memStart:t.occStart||null, diskRepeat:!!(dt&&dt.repeat), msg:__lastMsg() };
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-e';}); DS.persist(); return out;
  })()`);
  red('R8-E', e.clicked === true && e.memRepeat === false && e.diskRepeat === true, e);

  /* R8-F：日程缩放写入失败仍改内存并提示成功 */
  const f = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const ev={ id:'red-f', title:'RED-F', notes:'', loc:'', cal:DS.D.defaultCal, tags:[],
      start:U.TODAY+'T09:00', end:U.TODAY+'T10:00', allDay:false, repeat:null, reminders:[], exdates:[], attach:[] };
    DS.D.events.push(ev); DS.persist();
    DS.state.view='calendar'; DS.state.calView='week'; DS.state.browse=U.TODAY; DS.render();
    const rz=document.querySelector('[data-ev="red-f"] [data-rz-ev]');
    if(!rz) return { missing:true };
    const evt=(ty,y)=>new MouseEvent(ty,{clientY:y,bubbles:true,cancelable:true});
    rz.dispatchEvent(evt('mousedown',200));
    document.dispatchEvent(evt('mousemove',260));
    __failNext(); document.dispatchEvent(evt('mouseup',260)); __restoreSet();
    const out={ missing:false, end:ev.end, msg:__lastMsg() };
    DS.D.events=DS.D.events.filter(function(x){return x.id!=='red-f';}); DS.persist(); return out;
  })()`);
  red('R8-F', f.missing === false && /T11:15$/.test(f.end || '') && /已调整/.test(f.msg || ''), f);

  /* R8-G：回收站恢复写入失败后对象仍回到列表 */
  const g = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'red-g', title:'RED-G' }); DS.D.todos.push(t); DS.persist(); DS.render();
    DS.trashTodo('red-g'); DS.render();
    const item=DS.D.trash.filter(function(x){return x.todo&&x.todo.id==='red-g';})[0];
    DS.openAux('settings','trash'); DS.render();
    const btn=document.querySelector('[data-trr="'+item.id+'"]');
    __failNext(); if(btn) btn.click(); __restoreSet();
    const out={ btn:!!btn, live:!!DS.todo('red-g'), inTrash:DS.D.trash.some(function(x){return x.id===item.id;}), msg:__lastMsg() };
    DS.closeAux(); DS.D.trash=[]; DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-g';}); DS.persist(); return out;
  })()`);
  red('R8-G', g.btn === true && g.live === true, g);

  /* R8-H：AI 撤销后历史仍标记 applied */
  const h = await E(`(function(){
    DS.clearToasts();
    const item={ kind:'todo', kindLabel:'新建', text:'RED-H', cal:DS.D.defaultCal,
      data:{ title:'RED-H任务', due:{hasTime:false,date:null,time:null} } };
    DS.applyProposal('RED-H', [item]);
    const entry=DS.state.aiLog[DS.state.aiLog.length-1];
    const created=DS.D.todos.filter(function(x){return x.title==='RED-H任务';})[0];
    const clicked=__toastBtn(/撤销本次/);
    const out={ created:!!created, clicked:clicked, gone:!DS.todo(created&&created.id), status:entry&&entry.items[0].status };
    DS.D.todos=DS.D.todos.filter(function(x){return x.title!=='RED-H任务';}); DS.persist(); return out;
  })()`);
  red('R8-H', h.clicked === true && h.gone === true && h.status === 'applied', h);

  /* U110/U113/U114：手机 Today/截止行没有实例日期、完成后不原位保留 */
  await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t1=__mk({ id:'red-u110', title:'RED-U110', due:{hasTime:true,date:U.TODAY,time:'23:59'},
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.addD(U.TODAY,-3), occDone:{} });
    const t2=__mk({ id:'red-u113', title:'RED-U113', due:{hasTime:false,date:U.TODAY,time:null} });
    DS.D.todos.push(t1,t2); DS.persist(); DS.render(); return true;
  })()`);
  await b.size(390, 844, true); await step(450);
  await E(`(function(){ DS.mobileSwitch('today'); DS.state.exp={dummy:true}; DS.render(); const m=document.querySelector('[data-mexp="due"]'); if(m) m.click(); return true; })()`);
  await step(300);
  const u110 = await E(`(function(){
    const row=document.querySelector('[data-mrow="red-u110"]');
    return { exists:!!row, mocc: row&&row.dataset.mocc, today:U.TODAY };
  })()`);
  red('U110', u110.exists === true && !u110.mocc, u110);

  const u113 = await E(`(function(){
    const row=document.querySelector('[data-mrow="red-u113"]'); const ck=row&&row.querySelector('[data-mck]'); if(ck) ck.click();
    const after=document.querySelector('[data-mrow="red-u113"]');
    const due=Array.from(document.querySelectorAll('.m-sec')).find(function(s){return /今天截止/.test(s.textContent);});
    return { clicked:!!ck, pinned:!!after, inDue:!!(due&&due.querySelector('[data-mrow="red-u113"]')),
      group: after&&after.dataset.mgroup, done:DS.todo('red-u113').done };
  })()`);
  red('U113', u113.clicked === true && u113.done === true && u113.inDue === false, u113);

  await b.size(1440, 900, false); await step(350);

  /* U115：桌面原位行绕过筛选 */
  const u115 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts(); DS.state.view='todo'; DS.state.todoMode='all'; DS.state.browse=U.TODAY;
    DS.state.todoFilter={cal:null,tag:null};
    const other=DS.D.calendars.find(function(c){return c.id!==DS.D.defaultCal;});
    const t=__mk({ id:'red-u115', title:'RED-U115', cal:other.id });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.completeTodo('red-u115');
    DS.state.todoFilter={cal:DS.D.defaultCal,tag:null}; DS.render();
    const shown=!!document.querySelector('[data-row="red-u115"]');
    DS.state.todoFilter={cal:null,tag:null};
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-u115';}); DS.persist(); return { shown:shown };
  })()`);
  red('U115', u115.shown === true, u115);

  /* U116：完成→取消后同一对象出现两行 */
  const u116 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts(); DS.state.todoMode='due'; DS.state.browse=U.TODAY;
    const t=__mk({ id:'red-u116', title:'RED-U116', due:{hasTime:false,date:U.TODAY,time:null} });
    DS.D.todos.push(t); DS.persist(); DS.render();
    document.querySelector('[data-row="red-u116"] [data-ck]').click();
    document.querySelector('[data-row="red-u116"] [data-ck]').click();
    const n=document.querySelectorAll('[data-row="red-u116"]').length;
    DS.state.todoMode='all';
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-u116';}); DS.persist(); return { rows:n };
  })()`);
  red('U116', u116.rows > 1, u116);

  /* U117：子任务计数读 t.done，和行不一致 */
  const u117 = await E(`(function(){
    DS.closeDetail();
    const p=__mk({ id:'red-u117p', title:'RED-U117父' });
    const ch=__mk({ id:'red-u117c', title:'RED-U117子', parentId:'red-u117p',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.TODAY, occDone:{} });
    DS.D.todos.push(p,ch); DS.persist();
    const ct=function(){ const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
      const h=Array.from(pane.querySelectorAll('.section-h')).find(function(x){return /子任务/.test(x.textContent);}); return h&&h.querySelector('.ct'); };
    DS.openTodoDetail('red-u117p'); DS.render();
    const before=ct();
    ch.occDone[U.TODAY]=true; DS.persist(); DS.render();
    const after=ct();
    const rowDone=DS.isDone(ch,U.TODAY);
    const out={ before:before&&before.textContent, after:after&&after.textContent, rowDone:rowDone };
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-u117p'&&x.id!=='red-u117c';}); DS.persist(); return out;
  })()`);
  red('U117', u117.rowDone === true && u117.after === '0/1', u117);

  /* U118/U120：单次详情直接改系列标题、移除系列标签 */
  const u118 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.D.tags.push({id:'red-tag',name:'RED标签',color:'#5E7A64'});
    const t=__mk({ id:'red-u118', title:'RED-U118', tags:['red-tag'],
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.addD(U.TODAY,-2), occDone:{} });
    DS.D.todos.push(t); DS.persist();
    DS.openTodoDetail('red-u118', U.TODAY); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const title=pane.querySelector('[data-title]');
    const x=pane.querySelector('[data-rmtag]');
    const out={ titleRO:!!title.readOnly, prioDis:!!pane.querySelector('[data-prio="3"]').disabled, rmtagDis:!!(x&&x.disabled) };
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(y){return y.id!=='red-u118';});
    DS.D.tags=DS.D.tags.filter(function(y){return y.id!=='red-tag';}); DS.persist(); return out;
  })()`);
  red('U118/U120', u118.titleRO === false && u118.prioDis === false && u118.rmtagDis === false, u118);

  /* U121：单次详情直接打开系列提醒编辑器，无系列确认 */
  const u121 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'red-u121', title:'RED-U121',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.addD(U.TODAY,-2), occDone:{}, reminders:[] });
    DS.D.todos.push(t); DS.persist();
    DS.openTodoDetail('red-u121', U.TODAY); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    pane.querySelector('[data-f="remind"]').click();
    const ov=__ov(); const ask=ov?/属于整个系列/.test(ov.textContent):false;
    const editor=ov?/已有提醒|添加/.test(ov.textContent):false;
    if(ov){ const c=ov.querySelector('[data-c]'); if(c) c.click(); }
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(y){return y.id!=='red-u121';}); DS.persist();
    return { ask:ask, editor:editor };
  })()`);
  red('U121', u121.ask === false && u121.editor === true, u121);

  /* U122：系列入口按锚点状态显示完成/取消完成，不是中性的选择实例 */
  const u122 = await E(`(function(){
    DS.closeDetail();
    const t=__mk({ id:'red-u122', title:'RED-U122', repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},
      occStart:U.addD(U.TODAY,-2), occDone:{ [U.addD(U.TODAY,-1)]:true } });
    DS.D.todos.push(t); DS.persist();
    DS.openTodoDetail('red-u122'); DS.render();
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const label=((pane.querySelector('[data-done]')||{}).textContent||'').trim();
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(y){return y.id!=='red-u122';}); DS.persist();
    return { label:label };
  })()`);
  red('U122', u122.label.indexOf('选择实例') < 0, u122);

  /* U123：跨两日的每日日程在第二天只暴露一个块 */
  const u123 = await E(`(function(){
    const dt=U.TODAY;
    const ev={ id:'red-u123', title:'RED-U123', notes:'', loc:'', cal:DS.D.defaultCal, tags:[],
      start:U.addD(dt,-1)+'T23:00', end:dt+'T01:00', allDay:false,
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.addD(dt,-4), reminders:[], exdates:[], attach:[] };
    DS.D.events.push(ev); DS.persist();
    const blocks=DS.blocksOn(dt).filter(function(x){return x.type==='event'&&x.ref.id==='red-u123';});
    const out={ blocks:blocks.length, starts:blocks.map(function(x){return x.occStart;}) };
    DS.D.events=DS.D.events.filter(function(x){return x.id!=='red-u123';}); DS.persist(); return out;
  })()`);
  red('U123', u123.blocks === 1, u123);

  /* U126：自定义标签 ID 的引用被破坏；失败恢复会改旧数据集 */
  const u126 = await E(`(function(){
    const d=JSON.parse(JSON.stringify(DS.D));
    d.tags.push({ id:'work-label', name:'Work', color:'#5E7A64' });
    d.todos.push({ id:'red-u126', title:'RED-U126', notes:'', cal:d.defaultCal, priority:0, tags:['work-label'],
      due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], subtasks:[], reminders:[], attach:[], done:false });
    const res=DS.applyData(d);
    const t=DS.todo('red-u126');
    const kept=!!t&&t.tags[0]==='work-label'&&DS.D.tags.some(function(x){return x.id==='work-label';});
    const live=JSON.stringify(DS.D);
    __failNext();
    const d2=JSON.parse(JSON.stringify(DS.D));
    d2.todos.push({ id:'red-u126x', title:'X', notes:'', cal:d2.defaultCal, priority:0, tags:['未知标签'],
      due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], subtasks:[], reminders:[], attach:[], done:false });
    const res2=DS.applyData(d2);
    __restoreSet();
    const out={ ok:res&&res.ok, kept:kept, refused:res2&&res2.ok===false, oldChanged:live!==JSON.stringify(DS.D) };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-u126';});
    DS.D.tags=DS.D.tags.filter(function(x){return x.id!=='work-label';}); DS.persist(); return out;
  })()`);
  red('U126', u126.kept === false || u126.oldChanged === true, u126);

  /* U127：已完成普通待办开启重复后从列表消失 */
  const u127 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'red-u127', title:'RED-U127', done:true, doneAt:U.TODAY });
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('red-u127'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    document.querySelector('[data-r="daily"]').click();
    document.querySelector('[data-ok]').click();
    DS.closeDetail(); DS.state.view='todo'; DS.state.todoMode='all'; DS.render();
    const out={ repeat:!!t.repeat, done:!!t.done, visible:!!document.querySelector('[data-row="red-u127"]') };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-u127';}); DS.persist(); return out;
  })()`);
  red('U127', u127.repeat === true && u127.visible === false, u127);

  /* U128：从系列详情“完成”进入的实例选择器无法到达已完成的昨天 */
  const u128 = await E(`(function(){
    const dt=U.TODAY, y=U.addD(dt,-1);
    const t=__mk({ id:'red-u128', title:'RED-U128', repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},
      occStart:U.addD(dt,-3), occDone:{ [y]:true }, due:{hasTime:false,date:U.addD(dt,-3),time:null} });
    DS.D.todos.push(t); DS.persist();
    DS.openTodoDetail('red-u128'); DS.render();
    document.querySelector('[data-done]').click();
    let ov=__ov();
    const jump=ov&&ov.querySelector('[data-jump]');
    if(jump){ jump.value=y; jump.dispatchEvent(new Event('change',{bubbles:true})); }
    ov=__ov(); /* paint() replaces the panel; re-read the live layer */
    const listed=!!(ov&&ov.querySelector('[data-occpick="'+y+'"]'));
    const out={ jump:!!jump, doneListed:listed };
    if(ov){ const c=ov.querySelector('[data-c]'); if(c) c.click(); }
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-u128';}); DS.persist(); return out;
  })()`);
  red('U128', u128.doneListed === false, u128);

  /* U129：未来日期的重复截止被判为逾期 */
  const u129 = await E(`(function(){
    const dt=U.TODAY, tom=U.addD(dt,1), wed=U.addD(dt,3);
    const t=__mk({ id:'red-u129', title:'RED-U129', due:{hasTime:true,date:U.addD(dt,-7),time:'09:00'},
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(dt)],until:null,count:null}, occStart:U.addD(dt,-7), occDone:{} });
    DS.D.todos.push(t); DS.persist();
    const out={ future:DS.isOverdue(t,tom), nonInstance:DS.isOverdue(t,wed) };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-u129';}); DS.persist(); return out;
  })()`);
  red('U129', u129.future === true, u129);

  /* U131：周二后半段删除把 EXDATE 写成周二，实例并未消失 */
  const u131 = await E(`(function(){
    const dt=U.TODAY, mon=U.weekStart(dt), tue=U.addD(mon,1);
    const ev={ id:'red-u131', title:'RED-U131', notes:'', loc:'', cal:DS.D.defaultCal, tags:[],
      start:mon+'T23:00', end:tue+'T01:00', allDay:false,
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(mon)],until:null,count:null}, occStart:mon, reminders:[], exdates:[], attach:[] };
    DS.D.events.push(ev); DS.persist();
    DS.deleteEventOccurrence(ev,tue);
    const out={ mon:mon, tue:tue, exdates:(ev.exdates||[]).slice(),
      tueStillVisible:!!DS.eventSegment(ev,tue), monStillVisible:!!DS.eventSegment(ev,mon) };
    DS.D.events=DS.D.events.filter(function(x){return x.id!=='red-u131';}); DS.persist(); return out;
  })()`);
  red('U131', u131.exdates[0] === u131.tue && u131.tueStillVisible === true, u131);

  /* U132：完成后的 5 秒清扫无条件重绘，输入内容与焦点丢失 */
  await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const a=__mk({ id:'red-u132a', title:'RED-U132完成' });
    const b2=__mk({ id:'red-u132b', title:'RED-U132编辑' });
    DS.D.todos.push(a,b2); DS.persist(); DS.render();
    DS.completeTodo('red-u132a');
    DS.openTodoDetail('red-u132b'); DS.render();
    const inp=document.querySelector('[data-detail-pane] [data-subnew]')||document.querySelector('[data-detail-page] [data-subnew]');
    inp.focus(); inp.value='未提交的子任务'; return true;
  })()`);
  await step(5600);
  const u132 = await E(`(function(){
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const inp=pane&&pane.querySelector('[data-subnew]');
    const out={ value:inp&&inp.value, focused:document.activeElement===inp };
    DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-u132a'&&x.id!=='red-u132b';}); DS.persist(); return out;
  })()`);
  red('U132', u132.value !== '未提交的子任务' || u132.focused === false, u132);

  /* U133：回收站永久删除后，旧删除撤销仍复活对象 */
  const u133 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'red-u133', title:'RED-U133' }); DS.D.todos.push(t); DS.persist(); DS.render();
    DS.trashTodo('red-u133');
    DS.D.trash=[]; DS.persist();
    const clicked=__toastBtn(/已移到回收站/);
    const out={ clicked:clicked, live:!!DS.todo('red-u133') };
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-u133';}); DS.persist(); return out;
  })()`);
  red('U133', u133.clicked === true && u133.live === true, u133);

  /* U134：关闭“显示已完成”后，桌面 Today 与截止列表仍显示已完成组 */
  const u134 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk({ id:'red-u134', title:'RED-U134', done:true, doneAt:U.TODAY, due:{hasTime:false,date:U.TODAY,time:null} });
    DS.D.todos.push(t); DS.persist();
    const has=function(){ return Array.from(document.querySelectorAll('.grp')).some(function(x){return /已完成/.test(x.textContent);}); };
    DS.state.view='today'; DS.state.showDone=false; DS.render();
    const todayHas=has();
    DS.state.view='todo'; DS.state.todoMode='due'; DS.state.browse=U.TODAY; DS.render();
    const dueHas=has();
    DS.state.showDone=true;
    DS.D.todos=DS.D.todos.filter(function(x){return x.id!=='red-u134';}); DS.persist();
    return { todayHas:todayHas, dueHas:dueHas };
  })()`);
  red('U134', u134.todayHas === true || u134.dueHas === true, u134);

  log('RED SUMMARY ' + J({ reproduced, total }));
};

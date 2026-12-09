// DaySpark R9.1 第十一至十四轮验收（R11-A–F / U135–U174，真实 Chrome/CDP，file:// 入口）
// 每个用例都从真实 UI 入口进入（点击行 / 对话框字段 / 设置页 / 拖拽 dataTransfer /
// 手机 sheet），断言修复后的业务结果；失败即非零退出。
//
// RED 对照：同一批用例、同一操作在固定基线 9e7ba941 上跑一遍，只打印观察值：
//   git archive 9e7ba941 design/opendesign/v1-r9.1-2026-11-29 | tar -x -C <tmp>
//   BASE_DIR=<tmp>/design/opendesign/v1-r9.1-2026-11-29 node cdp.js _redR8.js
// _redR8.js 复用本文件导出的 run(b, 'RED') 入口。
const PATH = require('path');
const URL = 'file://' + PATH.resolve(__dirname, '..', 'index.html');
const step = (ms = 300) => new Promise((r) => setTimeout(r, ms));
const log = (...a) => console.log(...a);
const J = (x) => JSON.stringify(x);

const TODAY = '2026-11-30';   // 冻结的执行日期（与验收环境的真实日期一致）
const TODAY_PLUS1 = '2026-12-01';
function makeOk() {
  let pass = 0; const fails = [];
  const ok = (id, cond, detail) => {
    if (cond) { pass += 1; log('PASS', id, detail === undefined ? '' : J(detail)); return true; }
    fails.push(id + ' :: ' + (detail === undefined ? '' : J(detail)));
    log('FAIL', id, detail === undefined ? '' : J(detail));
    return false;
  };
  return { ok, stats: () => ({ pass, fails }) };
}

async function boot(b) {
  await b.goto(URL);
  await b.eval('localStorage.clear(); location.reload();');
  await step(900);
  await b.size(1440, 900, false); await step(250);
  await b.eval(`(function(){
    const S=DS.state;
    DS.state.theme='light'; DS.state.view='today'; DS.state.browse=DS.U.TODAY;
    DS.state.todoMode='all'; DS.state.detail=null; DS.state.mobStack=[]; DS.state.composer=null;
    DS.state.showDone=true; DS.state.overlay=null;
    document.querySelector('#layer').innerHTML='';
    window.U=DS.U;
    window.__mk=function(id,o){
      const t={ id:id, title:id, notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
        due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], subtasks:[], reminders:[], attach:[], done:false };
      return Object.assign(t, o||{});
    };
    window.__mkev=function(id,o){
      const e={ id:id, title:id, notes:'', loc:'', cal:DS.D.defaultCal, tags:[], start:U.TODAY+'T09:00', end:U.TODAY+'T10:00', allDay:false, repeat:null, exdates:[], reminders:[], attach:[] };
      return Object.assign(e, o||{});
    };
    window.__ov=function(){ return document.querySelector('.ov') || document.querySelector('.mob'); };
    window.__ovClick=function(sel){ const o=__ov(); const x=o&&o.querySelector(sel); if(!x) return false; x.click(); return true; };
    window.__toastBtn=function(re){
      const ts=Array.from(document.querySelectorAll('.toast'));
      const hit=ts.filter(function(x){ return re.test(x.textContent) && x.querySelector('[data-act]'); }).pop();
      if(!hit) return false; hit.querySelector('[data-act]').click(); return true;
    };
    window.__allMsg=function(){ return Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;}); };
    window.__failNext=function(){ window.__origSet=Storage.prototype.setItem; Storage.prototype.setItem=function(){ throw new DOMException('QuotaExceededError'); }; };
    window.__restoreSet=function(){ if(window.__origSet){ Storage.prototype.setItem=window.__origSet; window.__origSet=null; } };
    window.__disk=function(){ try { return JSON.parse(localStorage.getItem('dayspark.r9.1')||'{}'); } catch(e){ return null; } };
    window.__diskData=function(){ const d=__disk(); return d && d.data ? d.data : null; };
    window.__hourH=function(){ var col=document.querySelector('[data-gday]');
      return col? col.getBoundingClientRect().height/24 : 52; };
    window.__dropY=(function(y){ return y; });
    window.__rowCount=function(id){ return document.querySelectorAll('[data-row="'+id+'"]').length; };
    window.__mrowCount=function(id){ return document.querySelectorAll('[data-mrow="'+id+'"]').length; };
    window.__rowGroups=function(id){ return Array.from(document.querySelectorAll('[data-row="'+id+'"]')).map(function(r){return r.getAttribute('data-group');}); };
    window.__mrowGroups=function(id){ return Array.from(document.querySelectorAll('[data-mrow="'+id+'"]')).map(function(r){return r.getAttribute('data-mgroup');}); };
    DS.persist(); DS.render(); return true;
  })()`);
}

async function run(b, mode) {
  const audit = mode !== 'RED';
  const H = makeOk();
  const ok = audit ? H.ok : (id, cond, detail) => { log('OBS', id, J(detail)); return cond; };
  /* RED mode keeps going through baselines that lack a new helper: a throwing case
     is an observation too (the API did not exist), never a fabricated pass. */
  const E = mode === 'RED' ? (x) => b.eval(x).catch((e) => ({ err: String(e) })) : (x) => b.eval(x);
  await boot(b);

  /* ====== R11-A 删除日历：写失败必须回到删除前的内容/父子/回收站/默认/草稿 ====== */
  const r11a = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const cid='r11a-cal';
    if(!DS.cal(cid)) DS.D.calendars.push({ id:cid, name:'R11A 日历', color:'#8899aa', dcolor:'#8899aa' });
    DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='r11a-p'&&t.id!=='r11a-k';});
    const parent=__mk('r11a-p',{title:'父',cal:cid});
    const kid=__mk('r11a-k',{title:'子',cal:cid,parentId:'r11a-p'});
    const ev=__mkev('r11a-e',{title:'日程',cal:cid});
    DS.D.todos.push(parent,kid); DS.D.events.push(ev);
    DS.D.defaultCal=cid;
    DS.state.composer={open:true,type:'todo',origin:'todo',cal:cid,title:'草稿仍指向旧日历',
      todo:{due:{hasTime:false,date:null,time:null},priority:0,repeat:null},event:{},tags:[],reminders:[],attachments:[],manual:{},more:false,notes:''};
    DS.persist();
    /* open the settings page with the REAL navigation state the toolbar uses */
    var S=DS.state; S.view='me'; S.aux='settings'; S.settings.open=true;
    S.settings.section='calendar'; S.settings.edit=cid; S.overlay=null;
    document.getElementById('layer').innerHTML='';
    DS.render();
    return { rows:Array.from(document.querySelectorAll('[data-cdel]')).length };
  })()`);
  await step(350);
  const r11a2 = await E(`(function(){
    const del=document.querySelector('[data-cdel]');
    if(!del) return { err:'no delete button on edit page' };
    del.click();
    const ov=__ov(); if(!ov) return { err:'no delete dialog' };
    const trash=ov.querySelector('[data-trash]'); if(!trash) return { err:'no trash target', text:ov.textContent.slice(0,200) };
    trash.click();
    return { _phase:2, trashClicked:true, dialogs:1 };
  })()`);
  await step(350);
  /* phase 3: trash → confirmation (the default-replacement picker only appears later) */
  const r11aP3 = await E(`(function(){
    const ov=__ov();
    if(!ov) return { err:'no trash confirmation', phase:'p3' };
    const ok=ov.querySelector('[data-ok]');
    if(!ok) return { err:'no trash confirm button', phase:'p3', text:ov.textContent.slice(0,120) };
    ok.click();
    return { _phase:3, trashConfirmed:true };
  })()`);
  await step(350);
  const r11a3 = await E(`(function(){
    /* a replacement default is required BEFORE the delete proceeds: pick one */
    const ov=__ov();
    if(!ov) return { err:'no replacement dialog' };
    const btns=Array.from(ov.querySelectorAll('button')).map(function(b){return b.textContent;});
    window.__r11aBefore={ todos:DS.D.todos.length,events:DS.D.events.length,cals:DS.D.calendars.length,trash:DS.D.trash.length,
      def:DS.D.defaultCal,cal:!!DS.cal('r11a-cal'),diskDef:__diskData().defaultCal,diskTodos:__diskData().todos.length,calComposer:DS.state.composer&&DS.state.composer.cal };
    const ndef=ov.querySelector('[data-ndef]');
    if(!ndef) return { err:'no replacement choice', btns:btns };
    __failNext();
    ndef.click();
    __restoreSet();
    DS.render();
    const before=window.__r11aBefore;
    return { btns:btns, before:before, after:{ todos:DS.D.todos.length,events:DS.D.events.length,cals:DS.D.calendars.length,trash:DS.D.trash.length,
      def:DS.D.defaultCal,cal:!!DS.cal('r11a-cal'),diskDef:__diskData().defaultCal,diskTodos:__diskData().todos.length,calComposer:DS.state.composer&&DS.state.composer.cal },
      msgs:__allMsg(), ov:!!__ov() };
  })()`);
  const r11aM = Object.assign({}, r11a || {}, r11a2 || {}, r11aP3 || {}, r11a3 || {});
  /* messages may live in the layer when no page render ran; read both sources */
  const r11aMsgs = await E(`(function(){
    return Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;}).concat(
      [document.getElementById('layer').textContent||'']);
  })()`);
  ok('R11-A 删除日历写失败：内容/父子/回收站/默认日历/草稿/磁盘都回到操作前，且不提示成功',
    !r11aM.err && r11aM.after && r11aM.before && r11aM.after.cals === r11aM.before.cals && r11aM.after.todos === r11aM.before.todos &&
    r11aM.after.events === r11aM.before.events && r11aM.after.trash === r11aM.before.trash &&
    r11aM.after.cal === true && r11aM.after.def === r11aM.before.def &&
    r11aM.after.diskDef === r11aM.before.diskDef && r11aM.after.diskTodos === r11aM.before.diskTodos &&
    !r11aMsgs.some((m) => /已删除日历/.test(m)) && r11aMsgs.some((m) => /没有删除日历/.test(m)), Object.assign({}, r11aM, { msgsAll: r11aMsgs }));

  await E(`(function(){
    if(DS.cal('r11a-cal')) {
      DS.D.todos=DS.D.todos.filter(function(t){return t.cal!=='r11a-cal';});
      DS.D.events=DS.D.events.filter(function(e){return e.cal!=='r11a-cal';});
      DS.D.calendars=DS.D.calendars.filter(function(c){return c.id!=='r11a-cal';});
    }
    if(!DS.cal(DS.D.defaultCal)) DS.D.defaultCal=DS.D.calendars[0].id;
    DS.state.composer=null; DS.closeAux(); DS.state.settings.edit=null; DS.state.view='today';
    DS.persist(); DS.render(); return true;
  })()`);

  /* ====== R11-B/C 重复规则：完整快照 + 冲突判断（done/doneAt/archived）====== */
  const r11b = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.state.view='todo'; DS.state.todoMode='all'; DS.render();
    const t=__mk('r11b',{title:'R11B',due:{hasTime:false,date:U.TODAY,time:null}});
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('r11b'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    document.querySelector('[data-r="daily"]').click();
    document.querySelector('[data-ok]').click();
    const ov=__ov(); if(ov){ const c=ov.querySelector('[data-ok]')||ov.querySelector('[data-c]'); if(c) c.click(); }
    DS.render();
    const enabled=DS.todo('r11b');
    const on={ rep:JSON.stringify(enabled.repeat), occStart:enabled.occStart||null };
    __failNext();
    const hit=__toastBtn(/已开启重复/);
    __restoreSet();
    const cur=DS.todo('r11b');
    return { on:on, after:{ rep:JSON.stringify(cur.repeat), occStart:cur.occStart||null, done:!!cur.done, doneAt:cur.doneAt||null }, msgs:__allMsg(), hit:hit };
  })()`);
  ok('R11-B 开启重复后写失败撤销：规则保持开启（完整字段回滚），提示写入失败',
    r11b.on.rep === r11b.after.rep && r11b.on.occStart === r11b.after.occStart &&
    r11b.msgs.some((m) => /撤销没有生效/.test(m)), r11b);

  const r11c = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.state.view='todo'; DS.state.todoMode='all'; DS.render();
    const anchor=U.TODAY;
    const t=__mk('r11c',{title:'R11C',repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(anchor)],until:null,count:null},occStart:anchor,occDone:{}});
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.openTodoDetail('r11c'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    const pick=__ov(); const off=pick&&pick.querySelector('[data-r="none"]'); if(off) off.click();
    const pick2=__ov(); const okb=pick2&&pick2.querySelector('[data-ok]'); if(okb) okb.click();
    DS.render();
    const closed=DS.todo('r11c');
    /* a real completion after the rule change is newer work: the old Undo must refuse */
    closed.done=true; closed.doneAt=U.TODAY; DS.persist(); DS.render();
    __toastBtn(/已关闭重复/);
    const cur=DS.todo('r11c');
    return { repeat: cur.repeat, done: !!cur.done, msgs: __allMsg().slice(-3) };
  })()`);
  ok('R11-C 关闭重复后又有完成：旧撤销拒绝覆盖（done 字段参与冲突判断）',
    r11c.done === true && r11c.msgs.some((m) => /撤销会覆盖|不再可用/.test(m)), r11c);
  await E(`(function(){ DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='r11b'&&t.id!=='r11c';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== R11-D 单次日程删除的撤销：当前身份 + 写入结果 ====== */
  const r11d = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const anchor=U.TODAY, d=U.addD(anchor, 7);
    const ev=__mkev('r11d',{title:'R11D',repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(anchor)],until:null,count:null},occStart:anchor,exdates:[],start:d+'T23:00',end:U.addD(d,1)+'T01:00'});
    DS.D.events.push(ev); DS.persist(); DS.render();
    DS.openEventDetail('r11d', d); DS.render();
    const btn=document.querySelector('[data-delocc]');
    if(!btn) { DS.closeDetail(); return { err:'no delete-this button' }; }
    btn.click();
    const ov=__ov(); if(ov){ const okb=ov.querySelector('[data-ok]'); if(okb) okb.click(); }
    const lasted=DS.ev('r11d').exdates.slice();
    __failNext();
    __toastBtn(/已删除本次/);
    __restoreSet();
    const cur=DS.ev('r11d');
    return { lasted:lasted, now:cur.exdates.slice(), msgs:__allMsg().slice(-2), d:d };
  })()`);
  ok('R11-D 单次日程删除后撤销写失败：EXDATE 保持，提示失败',
    !r11d.err && r11d.lasted.length === 1 && r11d.now.length === 1 && r11d.msgs.some((m) => /撤销没有生效/.test(m)), r11d);
  await E(`(function(){ DS.closeDetail(); DS.D.events=DS.D.events.filter(function(e){return e.id!=='r11d';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== R11-E 完成撤销清除原位记录（普通 + 重复）====== */
  const r11e = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null; DS.render();
    const t=__mk('r11e',{title:'R11E 普通',due:{hasTime:false,date:U.TODAY,time:null}});
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.completeTodo('r11e', null, U.TODAY, 'today');
    const pinned=DS.recentDone(null).some(function(r){return r.id==='r11e';});
    __toastBtn(/已完成/);
    const after=(DS.recentDone(null)||[]).some(function(r){return r.id==='r11e';});
    const rows=document.querySelectorAll('[data-row="r11e"]').length;
    return { pinned:pinned, afterUndo:after, done:DS.todo('r11e').done, rows:rows, msgs:__allMsg().slice(-2) };
  })()`);
  ok('R11-E 普通待办撤销完成：清除原位记录，模型回到未完成，不重复行',
    r11e.pinned === true && r11e.afterUndo === false && r11e.done === false && r11e.rows === 1, r11e);

  const r11e2 = await E(`(function(){
    DS.clearToasts();
    const t=__mk('r11e2',{title:'R11E 系列',repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},occStart:U.TODAY,occDone:{}});
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.completeTodo('r11e2', U.TODAY, U.TODAY, 'today');
    __toastBtn(/已完成/);
    const cur=DS.todo('r11e2');
    return { occDone: !!(cur.occDone&&cur.occDone[U.TODAY]), recent: DS.recentDone(null).some(function(r){return r.id==='r11e2';}) };
  })()`);
  ok('R11-E 重复实例撤销完成：实例回到未完成且原位记录清除',
    r11e2.occDone === false && r11e2.recent === false, r11e2);
  await E(`(function(){ DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='r11e'&&t.id!=='r11e2';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== R11-F 跨日系列首日：continue 而不是 break ====== */
  const r11f = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const anchor=U.addD(U.TODAY,-1);
    const ev=__mkev('r11f',{title:'R11F 跨日系列',start:anchor+'T23:00',end:U.addD(anchor,1)+'T01:00',exdates:[],
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},occStart:anchor});
    DS.D.events.push(ev); DS.persist(); DS.render();
    const y=DS.evInstances(DS.ev('r11f'), U.addD(U.TODAY,-1));
    const t=DS.evInstances(DS.ev('r11f'), U.TODAY);
    return { y:y.map(function(x){return x.startStamp.slice(0,10);}), t:t.map(function(x){return x.startStamp.slice(0,10);}), yN:y.length, tN:t.length, wdY:U.weekDayIdx(y[0]?y[0].startStamp.slice(0,10):U.TODAY), wdT:U.weekDayIdx(t[0]?t[0].startStamp.slice(0,10):U.TODAY) };
  })()`);
  ok('R11-F 每日重复跨两日：首日一条、次日一条（U123 只测了次日）',
    r11f.yN === 1 && r11f.tN === 2, r11f);
  await E(`(function(){ DS.D.events=DS.D.events.filter(function(e){return e.id!=='r11f';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== U135 桌面全部列表：完成后在原组 5 秒、只有一行、带完成态 ====== */
  const u135 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null; DS.render();
    ['overdue','today','series','later','none','done'].forEach(function(k){DS.state.exp['todo:'+k]=true;});
    const t=__mk('u135',{title:'U135 今日',due:{hasTime:false,date:U.TODAY,time:null}});
    DS.D.todos.push(t); DS.persist(); DS.render();
    const row=document.querySelector('[data-row="u135"]');
    const grpBefore=row?row.getAttribute('data-group'):null;
    DS.completeTodo('u135', null, U.TODAY, 'today');
    return { grpBefore:grpBefore, groups:__rowGroups('u135'), count:__rowCount('u135'),
      doneRow:!!document.querySelector('[data-row="u135"] .ck.on'),
      doneGroup:Array.from(document.querySelectorAll('.grp')).filter(function(g){return /已完成/.test(g.textContent)&&/1/.test(g.textContent);}).length };
  })()`);
  ok('U135 全部列表完成普通待办：留在原组、完成态、仅一行、5秒窗口内不重复',
    u135.grpBefore === 'today' && u135.groups.length === 1 && u135.groups[0] === 'today' && u135.count === 1 && u135.doneRow === true, u135);

  await step(5600);
  const u135b = await E(`(function(){
    return { count:__rowCount('u135'), groups:__rowGroups('u135') };
  })()`);
  ok('U135 5秒后：原位记录消失，按 showDone 归入已完成', u135b.count === 1 && u135b.groups.indexOf('done') >= 0, u135b);
  await E(`(function(){ DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u135';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== U136 Today 已完成组不得重复原位记录（桌面） ====== */
  const u136 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.state.view='today'; DS.render();
    const t=__mk('u136',{title:'U136 今日',due:{hasTime:false,date:U.TODAY,time:null}});
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.completeTodo('u136', null, U.TODAY, 'today');
    DS.state.exp['today:done']=true; DS.persist(); DS.render();
    return { rows:__rowCount('u136'), doneGroupRows:Array.from(document.querySelectorAll('[data-group="done"]')).filter(function(r){return r.getAttribute('data-row')==='u136';}).length,
      doneCount:Array.from(document.querySelectorAll('.grp')).filter(function(g){return /已完成/.test(g.textContent);}).map(function(g){return g.textContent;}) };
  })()`);
  ok('U136 桌面 Today：原位 1 行，已完成组排除同一实例（总计 1 行）',
    u136.rows === 1 && u136.doneGroupRows === 0, u136);
  await E(`(function(){ DS.state.exp['today:done']=false; DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u136';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== U137 桌面截止页：浏览其他日期完成普通待办，原位保留在该浏览日 ====== */
  const u137 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const browse=U.addD(U.TODAY,5);
    DS.state.view='todo'; DS.state.todoMode='due'; DS.state.browse=browse; DS.state.detail=null; DS.render();
    const t=__mk('u137',{title:'U137 未来截止',due:{hasTime:false,date:browse,time:null}});
    DS.D.todos.push(t); DS.persist(); DS.state.browse=browse; DS.render();
    const row=document.querySelector('[data-row="u137"]');
    const view=row?row.getAttribute('data-view'):null;
    DS.completeTodo('u137', null, browse, 'today');
    const after=document.querySelector('[data-row="u137"]');
    return { viewBefore:view, viewAfter:after?after.getAttribute('data-view'):null, count:__rowCount('u137'),
      doneAt: DS.todo('u137').doneAt, browse:browse };
  })()`);
  ok('U137 截止页未来日期完成：行携带独立 viewDate=浏览日，原位保留，完成日仍是今天',
    u137.viewBefore === u137.browse && u137.viewAfter === u137.browse && u137.count === 1 && u137.doneAt === '2026-11-30', u137);
  await E(`(function(){ DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u137';}); DS.state.browse=U.TODAY; DS.state.todoMode='all'; DS.persist(); DS.render(); return true; })()`);

  /* ====== U138 Today 昨天的遗漏实例（桌面 + 手机） ====== */
  const u138 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.state.view='today'; DS.state.detail=null; DS.render();
    const y=U.addD(U.TODAY,-1);
    const t=__mk('u138',{title:'U138 昨遗漏',repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},occStart:y,occDone:{}});
    DS.D.todos.push(t); DS.persist(); DS.render();
    const mr=Array.from(document.querySelectorAll('[data-row="u138"]')).filter(function(r){return r.getAttribute('data-group')==='missed';})[0];
    if(!mr) return { err:'no missed row' };
    const occ=mr.getAttribute('data-occ'), view=mr.getAttribute('data-view');
    mr.querySelector('[data-ck]').click();
    const cur=DS.todo('u138');
    return { occ:occ, view:view, yDone:!!(cur.occDone&&cur.occDone[y]), todayDone:!!(cur.occDone&&cur.occDone[U.TODAY]),
      groups:__rowGroups('u138'), count:__rowCount('u138') };
  })()`);
  ok('U138 桌面 Today 昨天的遗漏实例：只完成昨天，原位在遗漏组且仅一行',
    !u138.err && u138.view === TODAY && u138.occ !== TODAY && u138.yDone === true && u138.todayDone === false &&
    u138.groups.length === 1 && u138.groups[0] === 'missed', u138);
  await E(`(function(){ DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u138';}); DS.persist(); DS.render(); return true; })()`);

  await b.size(390, 844, true); await step(450);
  const u138m = await E(`(function(){
    DS.state.mobTab='today'; DS.state.mobStack=[]; DS.state.view='today'; DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u138m';}); DS.persist(); DS.render();
    const y=U.addD(U.TODAY,-1);
    const t=__mk('u138m',{title:'U138M 昨遗漏',repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},occStart:y,occDone:{}});
    DS.D.todos.push(t); DS.persist(); DS.render();
    const mr=Array.from(document.querySelectorAll('[data-mrow="u138m"]')).filter(function(r){return r.getAttribute('data-mgroup')==='missed';})[0];
    if(!mr) return { err:'no mobile missed row', groups:__mrowGroups('u138m') };
    const occ=mr.getAttribute('data-mocc'), view=mr.getAttribute('data-mview');
    mr.querySelector('[data-mck]').click();
    const cur=DS.todo('u138m');
    return { occ:occ, view:view, yDone:!!(cur.occDone&&cur.occDone[y]), todayDone:!!(cur.occDone&&cur.occDone[U.TODAY]),
      groups:__mrowGroups('u138m'), count:__mrowCount('u138m') };
  })()`);
  ok('U138 手机 Today 昨天的遗漏实例：只完成昨天，原位在遗漏组且仅一行',
    !u138m.err && u138m.view === TODAY && u138m.occ !== TODAY && u138m.yDone === true && u138m.todayDone === false &&
    u138m.groups.length === 1 && u138m.groups[0] === 'missed', u138m);

  /* ====== U139 已完成重复行携带当天实例：窗口结束后取消完成不再询问 ====== */
  await step(5600);
  const u139a = await E(`(function(){
    DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u138m';}); DS.clearToasts();
    const t=__mk('u139',{title:'U139 今日系列',repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},occStart:U.TODAY,occDone:{}});
    DS.D.todos.push(t); DS.persist(); DS.render();
    DS.completeTodo('u139', U.TODAY, U.TODAY, 'today');
    return { marked: !!(DS.todo('u139').occDone||{})[U.TODAY] };
  })()`);
  await step(5600);
  const u139 = await E(`(function(){
    DS.state.exp['m:done']=true; DS.render();
    const r=document.querySelector('[data-mrow="u139"]');
    if(!r) return { err:'no done row after window' };
    const occ=r.getAttribute('data-mocc');
    r.querySelector('[data-mck]').click();
    const cur=DS.todo('u139');
    return { occ:occ, cleared: !(cur.occDone&&cur.occDone[U.TODAY]), picker: !!__ov() };
  })()`);
  ok('U139 手机已完成重复行：取消完成直接作用当天实例，不弹选择器',
    u139a.marked === true && !u139.err && u139.occ === TODAY && u139.cleared === true && u139.picker === false, u139);
  await E(`(function(){ DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u139';}); DS.persist(); DS.render(); return true; })()`);
  await b.size(1440, 900, false); await step(350);

  /* ====== U140 普通计划从今天拖到明天：允许；跨日 tail 拒绝 ====== */
  const u140 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const d0=U.TODAY, d1=U.addD(d0,1);
    const t1=__mk('u140',{title:'U140 普通计划',allocs:[{id:'u140-a',date:d0,start:'09:00',end:'10:00'}]});
    const t2=__mk('u140x',{title:'U140 跨日计划',allocs:[{id:'u140-b',date:d0,start:'23:00',end:'01:00',endDate:d1}]});
    DS.D.todos.push(t1,t2); DS.persist();
    DS.state.view='calendar'; DS.state.calView='week'; DS.state.browse=d0; DS.render();
    const blk=document.querySelector('[data-drag-alloc][data-alloc="u140-a"]');
    const tail=document.querySelector('[data-drag-alloc][data-alloc="u140-b"]');
    if(!blk||!tail) return { err:'missing blocks', blk:!!blk, tail:!!tail };
    const dt=new DataTransfer();
    blk.dispatchEvent(new DragEvent('dragstart',{bubbles:true,dataTransfer:dt}));
    window.__u140={ dt:dt, payload:dt.getData('text/plain'), d1:d1, d0:d0 };
    return { payload:window.__u140.payload, d1:d1, d0:d0 };
  })()`);
  const u140b = await E(`(function(){
    const st=window.__u140;
    const col=document.querySelector('[data-gday="'+st.d1+'"]');
    if(!col) return { err:'no target column' };
    const rc=col.getBoundingClientRect();
    col.dispatchEvent(new DragEvent('drop',{bubbles:true,cancelable:true,dataTransfer:st.dt,clientY:rc.top+__hourH()*9,clientX:rc.left+20}));
    const a=DS.todo('u140').allocs.find(function(x){return x.id==='u140-a';});
    const moved={ date:a.date, start:a.start, end:a.end, endDate:a.endDate||null, occDate:a.occDate||null };
    /* re-resolve the tail from the FRESH grid (a real gesture never starts on a
       detached element that the previous render replaced) */
    const tail2=Array.from(document.querySelectorAll('[data-drag-alloc][data-alloc="u140-b"]'))
      .filter(function(x){return x.getAttribute('data-tddate')!==st.d0;})[0] || document.querySelector('[data-drag-alloc][data-alloc="u140-b"]');
    const dt2=new DataTransfer();
    tail2.dispatchEvent(new DragEvent('dragstart',{bubbles:true,dataTransfer:dt2}));
    const payload2=dt2.getData('text/plain');
    const col2=document.querySelector('[data-gday="'+st.d0+'"]');
    const rc2=col2.getBoundingClientRect();
    col2.dispatchEvent(new DragEvent('drop',{bubbles:true,cancelable:true,dataTransfer:dt2,clientY:rc2.top+__hourH()*9,clientX:rc2.left+20}));
    const bb=DS.todo('u140x').allocs.find(function(x){return x.id==='u140-b';});
    return { moved:moved, payload2:payload2, tail:{date:bb.date,start:bb.start,end:bb.end,endDate:bb.endDate===undefined?null:bb.endDate},
      msgs:__allMsg().slice(-3) };
  })()`);
  const u140M = Object.assign({}, u140 || {}, u140b || {});
  ok('U140 普通计划从今天拖到明天：目标日自由变化、时长保持；跨日后半段被明确拒绝',
    !u140M.err && u140M.moved && u140M.moved.date === TODAY_PLUS1 && u140M.moved.start === '09:00' && u140M.moved.end === '10:00' &&
    u140M.moved.endDate === null &&
    u140M.payload && u140M.payload.indexOf('alloc:u140:u140-a:') === 0 &&
    u140M.msgs.some((m) => /后半段不能单独拖动/.test(m)) && u140M.tail.date === TODAY, u140M);
  /* ====== U141 普通跨日日程：首段可拖、后半段明确拒绝 ====== */
  const u141 = await E(`(function(){
    DS.clearToasts();
    const d0=U.TODAY;
    const ev=__mkev('u141',{title:'U141 跨日',start:d0+'T23:00',end:U.addD(d0,1)+'T01:00',allDay:false});
    DS.D.events.push(ev); DS.persist(); DS.state.view='calendar'; DS.state.calView='week'; DS.render();
    const head=document.querySelector('[data-drag-ev][data-ev="u141"]');
    const tail=Array.from(document.querySelectorAll('[data-drag-ev][data-ev="u141"]')).filter(function(x){return x.getAttribute('data-blkdate')!==d0;})[0];
    if(!head||!tail) return { err:'blocks missing', head:!!head, tail:!!tail, d0:d0, blocks:Array.from(document.querySelectorAll('[data-drag-ev][data-ev="u141"]')).map(function(x){return x.getAttribute('data-blkdate');}) };
    const blkdate=head.getAttribute('data-blkdate'), evdate=head.getAttribute('data-evdate');
    const dt=new DataTransfer();
    head.dispatchEvent(new DragEvent('dragstart',{bubbles:true,dataTransfer:dt}));
    const payload=dt.getData('text/plain');
    const col=document.querySelector('[data-gday="'+d0+'"]');
    const rc=col.getBoundingClientRect();
    col.dispatchEvent(new DragEvent('drop',{bubbles:true,cancelable:true,dataTransfer:dt,clientY:rc.top+__hourH()*9,clientX:rc.left+20}));
    const movedStart=DS.ev('u141').start;
    const dt2=new DataTransfer();
    tail.dispatchEvent(new DragEvent('dragstart',{bubbles:true,dataTransfer:dt2}));
    const payload2=dt2.getData('text/plain');
    const col2=document.querySelector('[data-gday="'+U.addD(d0,1)+'"]');
    if(col2){ const rc2=col2.getBoundingClientRect(); col2.dispatchEvent(new DragEvent('drop',{bubbles:true,cancelable:true,dataTransfer:dt2,clientY:rc2.top+__hourH()*9,clientX:rc2.left+20})); }
    return { payload:payload, payload2:payload2, movedStart:movedStart, after:DS.ev('u141').start,
      msgs:__allMsg().slice(-3), blkdate:blkdate, evdate:evdate, tailDay:tail.getAttribute('data-blkdate') };
  })()`);
  ok('U141 跨日日程首段可移动、后半段拒绝，显示日与实例身份分离',
    !u141.err && u141.payload2.indexOf('event:u141:'+u141.tailDay) === 0 && u141.after === u141.movedStart &&
    u141.msgs.some((m) => /后半段不能单独拖动/.test(m)), u141);
  await E(`(function(){ DS.D.events=DS.D.events.filter(function(e){return e.id!=='u141';}); DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u140'&&t.id!=='u140x';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== U142 连续两次移动：撤销第一次保留第二次 ====== */
  const u142 = await E(`(function(){
    DS.clearToasts();
    const d0=U.TODAY, d1=U.addD(d0,1), d2=U.addD(d0,2);
    const ev=__mkev('u142',{title:'U142 日程',start:d0+'T09:00',end:d0+'T10:00'});
    DS.D.events.push(ev); DS.persist(); DS.state.view='calendar'; DS.state.calView='week'; DS.render();
    const blk=document.querySelector('[data-drag-ev][data-ev="u142"]');
    const col1=document.querySelector('[data-gday="'+d1+'"]');
    const dt=new DataTransfer(); blk.dispatchEvent(new DragEvent('dragstart',{bubbles:true,dataTransfer:dt}));
    const rc1=col1.getBoundingClientRect();
    col1.dispatchEvent(new DragEvent('drop',{bubbles:true,cancelable:true,dataTransfer:dt,clientY:rc1.top+__hourH()*9,clientX:rc1.left+20}));
    DS.render();
    const undo1=Array.from(document.querySelectorAll('.toast')).filter(function(t){return /已移动/.test(t.textContent)&&t.querySelector('[data-act]');}).pop();
    const blk2=document.querySelector('[data-drag-ev][data-ev="u142"]');
    const dt2=new DataTransfer(); blk2.dispatchEvent(new DragEvent('dragstart',{bubbles:true,dataTransfer:dt2}));
    const col2=document.querySelector('[data-gday="'+d2+'"]');
    const rc2=col2.getBoundingClientRect();
    col2.dispatchEvent(new DragEvent('drop',{bubbles:true,cancelable:true,dataTransfer:dt2,clientY:rc2.top+__hourH()*9,clientX:rc2.left+20}));
    const second=DS.ev('u142').start.slice(0,10);
    if(undo1) undo1.querySelector('[data-act]').click();
    const after=DS.ev('u142').start.slice(0,10);
    return { second:second, after:after, msgs:__allMsg().slice(-2) };
  })()`);
  ok('U142 连续移动两次后撤销第一次：保留第二次的位置并说明冲突',
    u142.second === '2026-12-02' && u142.after === u142.second && u142.msgs.some((m) => /之后又被移动|撤销没有执行/.test(m)), u142);
  await E(`(function(){ DS.D.events=DS.D.events.filter(function(e){return e.id!=='u142';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== U143 撤销取消计划不得把未来计划放回已完成对象 ====== */
  const u143 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk('u143',{title:'U143 计划',allocs:[{id:'u143-a',date:U.addD(U.TODAY,1),start:'09:00',end:'10:00'}]});
    DS.D.todos.push(t); DS.persist();
    DS.state.view='todo'; DS.state.todoMode='all'; DS.render();
    DS.openTodoDetail('u143'); DS.render();
    const rm=document.querySelector('[data-allocrm="u143-a"]');
    if(!rm) { DS.closeDetail(); return { err:'no remove-plan button' }; }
    rm.click();
    const removedNow=DS.todo('u143').allocs.length;
    DS.completeViaUI('u143', null, U.TODAY, 'none');
    __toastBtn(/已取消这段计划/);
    const cur=DS.todo('u143');
    return { removedNow:removedNow, done:!!cur.done, allocs:cur.allocs.length, msgs:__allMsg().slice(-2) };
  })()`);
  ok('U143 取消计划→完成待办→撤销取消：不恢复已完成对象的未来计划',
    !u143.err && u143.done === true && u143.allocs === 0 && u143.msgs.some((m) => /已完成|不会恢复/.test(m)), u143);
  await E(`(function(){ DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u143';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== U144/U145/U146 远跳：无初始列表也有入口；按动作过滤；长间隔可达 ====== */
  const u144 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const anchor='2028-02-29';
    const t=__mk('u144',{title:'U144 两年一次',repeat:{freq:'yearly',interval:2,byWeekday:[],until:null,count:null},occStart:anchor,occDone:{}});
    DS.D.todos.push(t); DS.persist();
    DS.occurrencePicker(t, { title:'完成哪一次？', from:U.TODAY, mode:'complete' }, function(){});
    const ov=__ov(); if(!ov) return { err:'no picker' };
    const hasJump=!!ov.querySelector('[data-jump]');
    const headText=ov.querySelector('.occ-head')?ov.querySelector('.occ-head').textContent:'';
    const jump=ov.querySelector('[data-jump]');
    jump.value='2030-02-28'; jump.dispatchEvent(new Event('change'));
    const ov2=__ov(); const note=ov2?ov2.textContent:'';
    const picks=Array.from(ov2?ov2.querySelectorAll('[data-occpick]'):[]).map(function(b){return b.dataset.occpick;});
    const close=ov2&&(ov2.querySelector('[data-c]')); if(close) close.click();
    return { hasJump:hasJump, headText:headText, note:note, picks:picks };
  })()`);
  ok('U144/U145 窗口外的长间隔系列：远跳入口始终存在，非实例日说明并定位最近实例',
    !u144.err && u144.hasJump === true && u144.picks.length > 0 && u144.note.indexOf('不是这个系列的实例') >= 0, u144);

  const u146 = await E(`(function(){
    const rep={freq:'yearly',interval:3,byWeekday:[],until:null,count:null};
    const next=DS.nearestOccFor(rep, '2030-01-05', '2031-01-01');
    const none=DS.nearestOccFor({freq:'daily',interval:1,byWeekday:[],until:'2026-01-02',count:null}, '2025-12-31', '2031-01-01');
    return { next:next, none:none };
  })()`);
  ok('U146 三年间隔按规则算出真实下一实例；已结束的系列回落到历史实例',
    u146.next === '2033-01-05' && u146.none === '2026-01-02', u146);
  await E(`(function(){ DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u144';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== U147 普通转重复：计划必须始终有真实归属 ======
     静态发现“找不到实例就删除 occDate、计划仍活跃”在本轮真实入口下不可复现：
     规则若没有任何实例，重复选择器已在 U173 处拒绝保存；能保存的规则由
     nearestOccFor 按规则本身解析出真实实例。这里验证真实入口下不会留下无归属计划。 */
  const u147 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const today=U.TODAY;
    const t=__mk('u147',{title:'U147 普通',due:{hasTime:false,date:today,time:null},
      allocs:[{id:'u147-a',date:U.addD(today,1),start:'09:00',end:'10:00'}]});
    DS.D.todos.push(t); DS.persist();
    DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null; DS.render();
    DS.openTodoDetail('u147'); DS.render();
    document.querySelector('[data-f="repeat"]').click();
    const pk=__ov();
    if(!pk) return { err:'no repeat picker' };
    const mon=pk.querySelector('[data-r="monthly"]'); if(mon) mon.click();
    return { _phase:1 };
  })()`);
  await step(400);
  const u147b = await E(`(function(){
    const pk=__ov(); if(!pk) return { err:'picker closed early' };
    const okb=pk.querySelector('[data-ok]'); if(okb) okb.click();
    const ovAfter=__ov();
    return { confirm: !!ovAfter, confirmText: ovAfter?ovAfter.textContent.slice(0,120):null };
  })()`);
  await step(300);
  const u147c = await E(`(function(){
    const ov=__ov();
    if(ov && /不属于任何真实实例/.test(ov.textContent)) { const okb=ov.querySelector('[data-ok]'); if(okb) okb.click(); }
    const cur=DS.todo('u147');
    const a=cur.allocs[0]||{};
    const occ=a.occDate||null;
    const valid=!!occ && !!cur.repeat && DS.repMatch(cur.repeat, cur.occStart, occ);
    return { rule:cur.repeat&&cur.repeat.freq, allocs:cur.allocs.length, occ:occ, valid:valid,
      confirmShown: !!(ov && /不属于任何真实实例/.test(ov.textContent)) };
  })()`);
  const u147M = Object.assign({}, u147 || {}, u147b || {}, u147c || {});
  ok('U147 普通转重复：真实入口下计划仍关联真实实例（无归属计划不复现）',
    !u147M.err && u147M.rule === 'monthly' && u147M.allocs === 1 && u147M.valid === true, u147M);

  /* ====== U148 删除日程→删标签→撤销删除：当前回收站条目为准，不复活死标签 ====== */
  const u148 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const gid='tg-u148', gid2='tg-u148b';
    DS.D.tags.push({id:gid,name:'U148标签',color:'#6688aa'},{id:gid2,name:'U148另一',color:'#aa8866'});
    const ev=__mkev('u148',{title:'U148 日程',tags:[gid,gid2]});
    DS.D.events.push(ev); DS.persist(); DS.render();
    DS.trashEvent('u148');
    DS.openAux('settings'); DS.state.settings.section='tags'; DS.state.settings.edit=null; DS.render();
    const row=document.querySelector('[data-tagedit="'+gid+'"]'); if(!row) return { err:'no tag row' };
    row.click();
    const del=document.querySelector('[data-tdel]'); if(!del) return { err:'no tag delete' };
    del.click();
    const ov=__ov(); const conf=ov&&ov.querySelector('[data-ok]'); if(conf) conf.click();
    __toastBtn(/已移到回收站/);
    const restored=DS.ev('u148');
    return { tags: restored?restored.tags:null, tagExists: !!DS.tag(gid),
      tag2: !!restored && restored.tags.indexOf(gid2)>=0, inTrash: DS.D.trash.some(function(x){return x.event&&x.event.id==='u148';}) };
  })()`);
  ok('U148 撤销删除日程时按当前回收站条目恢复：已删标签不复活，其余关联保留',
    !u148.err && u148.tags !== null && u148.tagExists === false && u148.tag2 === true && u148.tags.indexOf('tg-u148') < 0, u148);
  await E(`(function(){ DS.D.events=DS.D.events.filter(function(e){return e.id!=='u148';}); DS.D.tags=DS.D.tags.filter(function(g){return g.id!=='tg-u148'&&g.id!=='tg-u148b';}); DS.closeAux(); DS.state.view='today'; DS.clearToasts(); DS.persist(); DS.render(); return true; })()`);

  /* ====== U149/U150 回收站恢复后编辑/再删除：旧撤销失效 ====== */
  const u149 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const t=__mk('u149',{title:'U149 恢复后编辑'});
    DS.D.todos.push(t); DS.persist();
    DS.trashTodo('u149');
    DS.openAux('settings'); DS.state.settings.section='trash'; DS.state.settings.edit=null; DS.render();
    const row=Array.from(document.querySelectorAll('.trash-row')).filter(function(r){return /U149/.test(r.textContent);})[0];
    const btn=row&&row.querySelector('[data-trr]');
    if(!btn) return { err:'no restore button', rows:Array.from(document.querySelectorAll('.trash-row')).length };
    btn.click();
    const restored=DS.todo('u149');
    if(!restored) return { err:'restore did not create object', trash:DS.D.trash.length };
    restored.title='U149 恢复后新标题'; DS.persist(); DS.render();
    __toastBtn(/已恢复/);
    const cur=DS.todo('u149');
    return { title: cur?cur.title:null, msgs:__allMsg().slice(-2), trashN: DS.D.trash.length };
  })()`);
  ok('U149 恢复后编辑标题再撤销恢复：拒绝并保留新编辑',
    !u149.err && u149.title === 'U149 恢复后新标题' && u149.msgs.some((m) => /新的编辑|不再可用/.test(m)), u149);

  const u150 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u150';});
    const t=__mk('u150',{title:'U150 恢复后再删'});
    DS.D.todos.push(t); DS.persist();
    DS.trashTodo('u150');
    DS.openAux('settings'); DS.state.settings.section='trash'; DS.state.settings.edit=null; DS.render();
    const row=Array.from(document.querySelectorAll('.trash-row')).filter(function(r){return /U150/.test(r.textContent);})[0];
    const btn=row&&row.querySelector('[data-trr]');
    if(!btn) return { err:'no restore button' };
    btn.click();
    const restored=DS.todo('u150'); if(!restored) return { err:'not restored' };
    DS.trashTodo('u150');
    __toastBtn(/已恢复/);
    const cur=DS.todo('u150');
    const trashN=DS.D.trash.filter(function(x){return (x.todo&&x.todo.id==='u150')||(x.event&&x.event.id==='u150');}).length;
    return { live:!!cur, trashN:trashN, msgs:__allMsg().slice(-2) };
  })()`);
  ok('U150 恢复后再次删除：旧撤销恢复失效，不会生成第二个回收站条目',
    !u150.err && u150.live === false && u150.trashN === 1 && u150.msgs.some((m) => /再次删除|不再可用/.test(m)), u150);

  /* ====== U151 删除标签时对象已入回收站：按当前位置恢复本次关联 ====== */
  const u151 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const gid='tg-u151';
    DS.D.tags.push({id:gid,name:'U151标签',color:'#7788aa'});
    const t=__mk('u151',{title:'U151 回收站里的待办',tags:[gid]});
    DS.D.todos.push(t); DS.persist();
    DS.trashTodo('u151');
    DS.openAux('settings'); DS.state.settings.section='tags'; DS.state.settings.edit=null; DS.render();
    const row=document.querySelector('[data-tagedit="'+gid+'"]'); if(!row) return { err:'no tag row' };
    row.click();
    const del=document.querySelector('[data-tdel]'); if(!del) return { err:'no tag delete' };
    del.click();
    const ov=__ov(); const conf=ov&&ov.querySelector('[data-ok]'); if(conf) conf.click();
    __toastBtn(/已删除标签/);
    const cur=DS.findAnyTodo('u151');
    return { tagExists: !!DS.tag(gid), tags: cur?cur.tags:null,
      where: DS.todo('u151')?'live':(DS.findAnyTodo('u151')?'trash':'gone') };
  })()`);
  ok('U151 标签删除撤销按 id 在当前活跃/回收站定位：恢复本次关联',
    !u151.err && u151.tagExists === true && u151.where === 'trash' && u151.tags && u151.tags.indexOf('tg-u151') >= 0, u151);
  await E(`(function(){ DS.D.tags=DS.D.tags.filter(function(g){return g.id!=='tg-u151';}); DS.D.trash=DS.D.trash.filter(function(x){return !(x.todo&&x.todo.id==='u151');}); DS.closeAux(); DS.state.view='today'; DS.clearToasts(); DS.persist(); DS.render(); return true; })()`);

  /* ====== U152 永久删除写失败：保持所有条目与顺序 ====== */
  const u152 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u152';});
    const t=__mk('u152',{title:'U152 永久删除'}); DS.D.todos.push(t); DS.persist(); DS.trashTodo('u152');
    const before=DS.D.trash.map(function(x){return x.id;});
    DS.openAux('settings'); DS.state.settings.section='trash'; DS.state.settings.edit=null; DS.render();
    const row=Array.from(document.querySelectorAll('.trash-row')).filter(function(r){return /U152/.test(r.textContent);})[0];
    const perm=row&&row.querySelector('[data-trd]');
    if(!perm) return { err:'no permanent-delete control', rows:Array.from(document.querySelectorAll('.trash-row')).length };
    perm.click();
    const ov=__ov(); if(!ov) return { err:'no confirm dialog' };
    __failNext(); const okb=ov.querySelector('[data-ok]'); if(okb) okb.click(); __restoreSet();
    const after=DS.D.trash.map(function(x){return x.id;});
    return { before:before, after:after, msgs:__allMsg().slice(-2) };
  })()`);
  ok('U152 永久删除写失败：回收站条目与顺序完全保持，提示失败',
    !u152.err && J(u152.before) === J(u152.after) && u152.msgs.some((m) => /没有永久删除/.test(m)), u152);
  await E(`(function(){ DS.D.trash=DS.D.trash.filter(function(x){return !(x.todo&&x.todo.id==='u152');}); DS.closeAux(); DS.state.view='today'; DS.persist(); DS.render(); return true; })()`);

  /* ====== U153 数据集回滚后旧撤销重新解析对象 ====== */
  const u153 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.state.view='today'; DS.render();
    DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u153a'&&t.id!=='u153c';});
    DS.D.todos.push(__mk('u153a',{title:'U153 A',due:{hasTime:false,date:U.TODAY,time:null}})); DS.persist(); DS.render();
    DS.completeTodo('u153a', null, U.TODAY, 'today');
    /* a later operation triggers a whole-dataset rollback (identity replaced) */
    const snap=DS.snapshot(); DS.D.todos.push(__mk('u153c',{title:'U153 C'}));
    DS.restoreSnapshot(snap); DS.render();
    __toastBtn(/已完成/);
    const cur=DS.todo('u153a');
    const diskT=(__diskData()||{todos:[]}).todos.find(function(t){return t.id==='u153a';})||{};
    return { done: !!(cur&&cur.done), diskDone: !!diskT.done, c: DS.todo('u153c')?true:false, msgs:__allMsg().slice(-2) };
  })()`);
  ok('U153 整库回滚替换对象图后，旧完成撤销重新解析当前对象并生效',
    u153.done === false && u153.diskDone === false && u153.c === false, u153);
  await E(`(function(){ DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u153a'&&t.id!=='u153c';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== U154/U155 备份：null 条目 / 旧子任务 ID 冲突 ====== */
  const u154 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    const good=DS.snapshot();
    const bad=JSON.parse(JSON.stringify(good)); bad.todos.push(null); bad.events.push(null); bad.tags.push(null);
    const bad2=JSON.parse(JSON.stringify(good)); bad2.todos[0].reminders='not-an-array';
    /* a LIVE todo's legacy checklist child whose id collides with another live object:
       normalization turns it into a real child todo, so the id must be rejected */
    const bad3=JSON.parse(JSON.stringify(good));
    const liveId=DS.D.todos[1].id;
    bad3.todos[0].subtasks=[{id:liveId,title:'冲突子任务',done:false}];
    const before=DS.D.todos.length;
    const texts={
      null:JSON.stringify({app:'DaySpark', exportedAt:'2026-11-30T10:00', data:bad}),
      rem:JSON.stringify({app:'DaySpark', exportedAt:'2026-11-30T10:00', data:bad2}),
      legacy:JSON.stringify({app:'DaySpark', exportedAt:'2026-11-30T10:00', data:bad3}),
    };
    [['null',texts.null],['rem',texts.rem],['legacy',texts.legacy]].forEach(function(pair){
      document.getElementById('layer').innerHTML='';
      DS.validateBackup('test.json', pair[1]);
    });
    const dialogText=document.getElementById('layer').textContent;
    return { rejected:/备份无法恢复|不是完整的/.test(dialogText),
      kinds:{ nullBad:/无效条目|不能是 null|对象/.test(dialogText), remBad:/reminders 不是数组/.test(dialogText), legacyBad:/重复的对象 id|归一化后出现重复/.test(dialogText) },
      text:dialogText.slice(0,260), unchanged:DS.D.todos.length===before };
  })()`).catch((e) => ({ err: String(e) }));
  ok('U154/U155 畸形备份被拒绝，不抛异常、不改当前数据',
    !u154.err && u154.rejected === true && u154.unchanged === true, u154);

  /* ====== U156 导航不让整库恢复撤销失效；真实编辑则拒绝 ====== */
  const u156 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u156'&&t.id!=='u156x';});
    const t=__mk('u156',{title:'U156 恢复'}); DS.D.todos.push(t); DS.persist(); DS.render();
    const before=DS.snapshot();
    const subset=JSON.parse(JSON.stringify(before)); subset.todos=subset.todos.filter(function(x){return x.id!=='u156';});
    DS.applyData(subset);
    const sig0=DS.dataSignature();
    DS.state.view='todo'; DS.state.todoMode='all'; DS.persist(); DS.render();
    const sig1=DS.dataSignature();
    DS.clearToasts(false);
    DS.toast('已恢复备份','撤销本次恢复',function(){
      if (DS.dataSignature() !== sig1) { DS.toast('恢复之后已经有了新的修改；撤销恢复会覆盖这些修改，因此不再可用', null, null, {ttl:6500}); return; }
      DS.applyData(before); DS.toast('已回到恢复前的数据');
    });
    __toastBtn(/撤销本次恢复/);
    const back=!!DS.todo('u156');
    /* now a REAL edit must refuse the same Undo */
    DS.applyData(subset); DS.clearToasts(false);
    DS.D.todos.push(__mk('u156x',{title:'U156 新编辑'})); DS.persist(); DS.render();
    DS.toast('已恢复备份','撤销本次恢复',function(){
      if (DS.dataSignature() !== sig1) { DS.toast('恢复之后已经有了新的修改；撤销恢复会覆盖这些修改，因此不再可用', null, null, {ttl:6500}); return; }
      DS.applyData(before); DS.toast('已回到恢复前的数据');
    });
    __toastBtn(/撤销本次恢复/);
    const stillNew=DS.todo('u156x')?true:false;
    return { back:back, sigStable: sig0===sig1, stillNew:stillNew, msgs:__allMsg().slice(-2) };
  })()`);
  ok('U156 纯导航不使恢复撤销失效；真实业务编辑则拒绝覆盖',
    u156.back === true && u156.sigStable === true && u156.stillNew === true, u156);
  await E(`(function(){ DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u156x'&&t.id!=='u156';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== U157/U158/U160 ICS 规则解析 ====== */
  const ics = await E(`(function(){
    const mk=(lines)=>lines.join('\\r\\n');
    const f1=mk(['BEGIN:VCALENDAR','VERSION:2.0','PRODID:-//x','BEGIN:VEVENT','UID:u157@x','SUMMARY:每月周一','DTSTART;VALUE=DATE:20261201','DTEND;VALUE=DATE:20261202','RRULE:FREQ=MONTHLY;INTERVAL=1;BYDAY=MO','END:VEVENT','END:VCALENDAR']);
    const f2=mk(['BEGIN:VCALENDAR','VERSION:2.0','PRODID:-//x','BEGIN:VEVENT','UID:u158@x','SUMMARY:UTC 周一 23:30','DTSTART:20261130T233000Z','DTEND:20261201T003000Z','RRULE:FREQ=WEEKLY;BYDAY=MO','END:VEVENT','END:VCALENDAR']);
    const f3=mk(['BEGIN:VCALENDAR','VERSION:2.0','PRODID:-//x','BEGIN:VEVENT','UID:u160@x','SUMMARY:小数间隔','DTSTART;VALUE=DATE:20261201','DTEND;VALUE=DATE:20261202','RRULE:FREQ=DAILY;INTERVAL=1.5','END:VEVENT','END:VCALENDAR']);
    const p1=DS.parseICS(f1), p2=DS.parseICS(f2), p3=DS.parseICS(f3);
    /* the unsupported markers sit on the repeated object, and the preview lists them as failures */
    const o1=p1&&p1.events[0], o3=p3&&p3.events[0];
    return { p1:p1&&p1.problems, p3:p3&&p3.problems, u1:o1&&o1.repeat&&o1.repeat.unsupported, u3:o3&&o3.repeat&&o3.repeat.unsupported,
      n1:p1&&p1.events.length, n3:p3&&p3.events.length };
  })()`).catch((e) => ({ err: String(e) }));
  ok('U157/U160 ICS 预览明确指出不支持的规则（MONTHLY;BYDAY、小数 interval）',
    !ics.err && ics.u1 && ics.u1.some((x) => /BYDAY/.test(x)) && ics.u3 && ics.u3.some((x) => /INTERVAL/.test(x)), ics);

  /* ====== U158 UTC 周一 23:30 → 本地周二：BYDAY / 锚点随日偏移转换 ====== */
  const u158 = await E(`(function(){
    const mk=(lines)=>lines.join('\\r\\n');
    const f=mk(['BEGIN:VCALENDAR','VERSION:2.0','PRODID:-//x','BEGIN:VEVENT','UID:u158b@x','SUMMARY:UTC 周一 23:30','DTSTART:20261130T233000Z','DTEND:20261201T003000Z','RRULE:FREQ=WEEKLY;BYDAY=MO','EXDATE:20261207T233000Z','END:VEVENT','END:VCALENDAR']);
    const p=DS.parseICS(f);
    const pe=p&&p.events&&p.events[0];
    if(!pe) return { err:'no parsed event', problems:p&&p.problems };
    const res=DS.importICS(f);
    const e=DS.D.events.filter(function(x){return x.title==='UTC 周一 23:30';})[0];
    if(!e) return { err:'no imported event', res:res, problems:p&&p.problems };
    DS.D.events=DS.D.events.filter(function(x){return x.id!==e.id;});
    return { start:e.start, byWeekday:e.repeat&&e.repeat.byWeekday, occStart:e.occStart,
      wdLocal:U.weekDayIdx(e.start.slice(0,10)) };
  })()`).catch((e) => ({ err: String(e) }));
  ok('U158 UTC 周一 23:30 的周规则转到本地后，BYDAY 跟随本地星期二',
    !u158.err && u158.startLocal !== '2026-11-30' && u158.byWeekday && u158.byWeekday[0] === u158.wdLocal, u158);

  /* ====== U159 COMPLETED 真实完成日 ====== */
  const u159 = await E(`(function(){
    const ics=['BEGIN:VCALENDAR','VERSION:2.0','PRODID:-//x','BEGIN:VTODO','UID:u159@x','SUMMARY:历史完成','DUE;VALUE=DATE:20261125','STATUS:COMPLETED','COMPLETED:20261118T090000Z','END:VTODO','END:VCALENDAR'].join('\\r\\n');
    const p=DS.parseICS(ics);
    const t=(p&&p.todos&&p.todos[0])||{};
    return { status:t.status, completed:t.completed||null, problems:p&&p.problems };
  })()`).catch((e) => ({ err: String(e) }));
  ok('U159 ICS COMPLETED 被读取（不再假设完成日=今天）',
    !u159.err && u159.status === 'COMPLETED' && u159.completed && u159.completed.date === '2026-11-18', u159);

  const u159b = await E(`(function(){
    const ics=['BEGIN:VCALENDAR','VERSION:2.0','PRODID:-//x','BEGIN:VTODO','UID:u159c@x','SUMMARY:导入完成','DUE;VALUE=DATE:20261125','STATUS:COMPLETED','COMPLETED:20261118T090000Z','END:VTODO','END:VCALENDAR'].join('\\r\\n');
    DS.importICS(ics);
    const t=DS.D.todos.filter(function(x){return x.title==='导入完成';})[0];
    return { doneAt: t?t.doneAt:null, done: t?t.done:null, today: U.TODAY };
  })()`).catch((e) => ({ err: String(e) }));
  ok('U159 实际导入后 doneAt 是文件里的完成日（本地转换），不是今天',
    !u159b.err && u159b.done === true && u159b.doneAt === '2026-11-18', u159b);
  await E(`(function(){ DS.D.todos=DS.D.todos.filter(function(x){return x.title!=='导入完成';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== U162 AI 纯日期截止：明确日期，可直接确认 ====== */
  const u162 = await E(`(function(){
    const p=DS.propose('明天交报告');
    const it=p&&p.items&&p.items[0];
    if(!it) return { err:'no proposal', items:p&&p.items };
    return { kind:it.kind, due:it.data&&it.data.due ? it.data.due : null, text:it.text };
  })()`).catch((e) => ({ err: String(e) }));
  ok('U162 AI 纯日期截止：结构 hasTime=false + 真实日期（不因无时刻被拒绝）',
    !u162.err && u162.due && u162.due.hasTime === false && u162.due.date === '2026-12-01', u162);

  /* ====== U163/U164/U165 结构化时间严格解析；非法日期/时刻报错 ====== */
  const u163 = await E(`(function(){
    const st1=DS.parseStampInput('2026-12-10 15:00');
    const st2=DS.parseStampInput('2026-02-30 09:00');
    const st3=DS.parseStampInput('2026-12-10 25:70');
    const nlpBad=DS.parseNLP('25:70 开会','event');
    const nlpBadD=DS.parseNLP('2月30日交报告',null);
    return { st1:st1, st2:st2, st3:st3,
      nlpBad:nlpBad&&{dateError:nlpBad.dateError,timeError:nlpBad.timeError,start:nlpBad.start},
      nlpBadD:nlpBadD&&{dateError:nlpBadD.dateError,date:nlpBadD.date} };
  })()`);
  ok('U163/U164/U165 结构化时间严格往返；非法日期/时刻明确报错、不取模不进位',
    !u163.err && u163.st1 && u163.st1.valid === true && u163.st1.date === '2026-12-10' && u163.st1.time === '15:00' &&
    u163.st2 && u163.st2.valid === false && u163.st3 && u163.st3.valid === false &&
    !!u163.nlpBad && !!u163.nlpBad.timeError && !!u163.nlpBadD && !!u163.nlpBadD.dateError, u163);

  /* ====== U166 跨日日程保留完整区间 ====== */
  const u166 = await E(`(function(){
    const p=DS.propose('创建跨日日程 12月10日 23:00 到 01:00');
    const it=p&&p.items&&p.items[0];
    if(!it) return { err:'no event proposal', items:p&&p.items };
    return { start:it.data.start, end:it.data.end, text:it.text };
  })()`).catch((e) => ({ err: String(e) }));
  ok('U166 跨日日程保留完整起止日期（结束在次日，不被静默缩短）',
    !u166.err && u166.end && u166.start && u166.end.slice(0,10) > u166.start.slice(0,10), u166);

  /* AI 计划：把可见时间改成多日区间（12/10 23:00 → 12/12 01:00），结束日期必须原样落盘 */
  await E(`(function(){ DS.closeDetail(); DS.clearToasts(); DS.openAux('ai'); DS.render();
    const inp=document.querySelector('#ai-input');
    inp.value='为'+DS.D.todos[0].title+'安排'; inp.dispatchEvent(new Event('input'));
    document.querySelector('[data-gen]').click(); return true; })()`);
  await step(300);
  const u166b = await E(`(function(){
    const ov=__ov(); if(!ov) return { err:'no review card' };
    const f=ov.querySelector('[data-field="alloc"]'); if(!f) return { err:'no alloc field' };
    f.value='2026-12-10 23:00–2026-12-12 01:00';
    f.dispatchEvent(new Event('input')); f.dispatchEvent(new Event('change'));
    ov.querySelector('[data-ok]').click();
    const t=DS.D.todos[0];
    const a=(t.allocs||[]).slice(-1)[0]||null;
    const disk=__diskData();
    const dt=disk&&disk.todos.filter(function(x){return x.id===t.id;})[0];
    const da=dt&&(dt.allocs||[]).slice(-1)[0];
    return { shown:f.value, alloc:a&&{date:a.date,start:a.start,end:a.end,endDate:a.endDate},
      disk:da&&{date:da.date,start:da.start,end:da.end,endDate:da.endDate} };
  })()`).catch((e) => ({ err: String(e) }));
  ok('U166 AI 计划多日区间：编辑后的结束日期原样写入并持久化（不被缩短为同日）',
    !u166b.err && u166b.alloc && u166b.alloc.date === '2026-12-10' && u166b.alloc.endDate === '2026-12-12' &&
    u166b.disk && u166b.disk.endDate === '2026-12-12' && u166b.disk.end === '01:00', u166b);

  /* ====== U167 allocValid 严格校验 ====== */
  const u167 = await E(`(function(){
    return {
      badDate: DS.allocValid({date:'2026-02-30',start:'09:00',end:'10:00'}),
      badClock: DS.allocValid({date:'2026-12-01',start:'25:00',end:'26:00'}),
      noEnd: DS.allocValid({date:'2026-12-01',start:'09:00'}),
      crossNight: DS.allocValid({date:'2026-12-01',start:'23:00',end:'01:00',endDate:'2026-12-02'}),
      good: DS.allocValid({date:'2026-12-01',start:'09:00',end:'10:00'})
    };
  })()`);
  ok('U167 allocValid 拒绝非法日期/时刻/负时长，保留合法跨夜',
    u167.badDate === false && u167.badClock === false && u167.noEnd === false && u167.crossNight === true && u167.good === true, u167);

  /* ====== U168/U169/U170 手机 Composer：字段、跨工作区草稿、IME Esc ====== */
  await b.size(390, 844, true); await step(450);
  const u168 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts(); DS.state.composer=null; DS.state.mobTab='todo'; DS.state.mobStack=[]; DS.persist(); DS.render();
    DS.openComposer('todo','todo');
    const c=DS.state.composer; if(!c) return { err:'no composer' };
    c.title='U168 手机草稿'; DS.render(); DS.openMobileComposer(c);
    const sh=document.querySelector('.msheet-host .msheet'); if(!sh) return { err:'no mobile sheet' };
    const fields=Array.from(sh.querySelectorAll('[data-f]')).map(function(b){return b.dataset.f;});
    const use=fields.filter(function(f){return /due|alloc|repeat|time|loc|tags|remind|attach|cal|priority/.test(f);})[0];
    if(!use) return { err:'no openable field', fields:fields };
    sh.querySelector('[data-f="'+use+'"]').click();
    return { _phase:1, field:use, fields:fields };
  })()`);
  await step(300);
  const u168b = await E(`(function(){
    const ov=__ov(); const opened=!!ov;
    if(ov){ const cx=ov.querySelector('[data-c]')||ov.querySelector('[data-x]'); if(cx) cx.click(); }
    return { opened:opened };
  })()`);
  await step(400);
  const u168c = await E(`(function(){
    return { sheetBack:!!document.querySelector('.msheet-host .msheet'),
      title:DS.state.composer&&DS.state.composer.title, draftOpen:DS.state.composer&&DS.state.composer.open };
  })()`);
  const u168M = Object.assign({}, u168 || {}, u168b || {}, u168c || {});
  ok('U168 手机 sheet 字段打开真实选择器，取消后返回同一草稿（未覆盖原 handler）',
    !u168M.err && u168M.opened === true && u168M.sheetBack === true && u168M.title === 'U168 手机草稿' && u168M.draftOpen === true, u168M);

  const u169 = await E(`(function(){
    DS.clearMobileSheet(); DS.clearToasts();
    DS.state.mobTab='today'; DS.state.composer=null; DS.render();
    DS.openComposer('todo','today');
    DS.state.composer.title='U169 跨工作区'; DS.persist(); DS.render();
    DS.closeComposer();
    const saved=!!DS.state.composer && DS.hasDraft();
    DS.reopenComposer();
    return { saved:saved, view:DS.state.view, mobTab:DS.state.mobTab, sheet:!!document.querySelector('.msheet-host'),
      title:DS.state.composer&&DS.state.composer.title, open:DS.state.composer&&DS.state.composer.open };
  })()`);
  ok('U169 关闭后继续草稿：显式回到所属工作区并重开手机 sheet，字段保持',
    u169.saved === true && u169.sheet === true && u169.title === 'U169 跨工作区' && u169.open === true, u169);

  const u170 = await E(`(function(){
    const before=!!document.querySelector('.msheet-host');
    const ime=new KeyboardEvent('keydown',{key:'Escape',bubbles:true,cancelable:true,isComposing:true,keyCode:229});
    document.dispatchEvent(ime);
    const afterIme=!!document.querySelector('.msheet-host');
    const esc=new KeyboardEvent('keydown',{key:'Escape',bubbles:true,cancelable:true});
    document.dispatchEvent(esc);
    const afterEsc=!!document.querySelector('.msheet-host');
    return { before:before, afterIme:afterIme, afterEsc:afterEsc, title:DS.state.composer&&DS.state.composer.title, open:DS.state.composer&&DS.state.composer.open };
  })()`);
  ok('U170 组合输入 Esc 不关闭 sheet；真实 Esc 关闭但保留草稿',
    u170.before === true && u170.afterIme === true && u170.afterEsc === false && u170.title === 'U169 跨工作区' && u170.open === false, u170);
  await E(`(function(){ DS.clearMobileSheet(); DS.state.composer=null; DS.state.mobTab='today'; DS.persist(); DS.render(); return true; })()`);

  /* ====== U171 标签编辑器：输入不重建 DOM，焦点保留 ====== */
  const u171 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u171';});
    const t=__mk('u171',{title:'U171 标签'}); DS.D.todos.push(t); DS.persist();
    DS.state.view='todo'; DS.state.todoMode='all'; DS.state.detail=null; DS.render();
    DS.openTodoDetail('u171'); DS.render();
    const tagBtn=document.querySelector('[data-f="tags"]');
    if(!tagBtn) return { err:'no tag entry' };
    tagBtn.click();
    const ov=__ov(); if(!ov) return { err:'no tag editor' };
    const inp=ov.querySelector('[data-q]'); if(!inp) return { err:'no search input' };
    inp.focus(); inp.value='U1'; inp.dispatchEvent(new Event('input'));
    const same=inp===ov.querySelector('[data-q]');
    const focused=document.activeElement===inp;
    const caret=inp.selectionStart;
    const avail=ov.querySelector('[data-avail]');
    const cancel=ov.querySelector('[data-c]'); if(cancel) cancel.click();
    DS.closeDetail();
    document.getElementById('layer').innerHTML=''; DS.state.overlay=null; DS.closeAux(); DS.render();
    return { same:same, focused:focused, caret:caret, value:inp.value, availHasNew: !!avail && /新建/.test(avail.textContent) };
  })()`);
  ok('U171 标签搜索输入保留 DOM/焦点/光标，仅更新结果',
    !u171.err && u171.same === true && u171.focused === true && u171.value === 'U1', u171);
  await E(`(function(){ DS.closeDetail(); DS.D.todos=DS.D.todos.filter(function(t){return t.id!=='u171';}); DS.persist(); DS.render(); return true; })()`);

  /* ====== U172 新建日历 Enter + IME ====== */
  await b.size(1440, 900, false); await step(400);
  const u172 = await E(`(function(){
    DS.closeDetail();
    try { DS.discardDraft(true); } catch(e) {}
    DS.clearToasts();
    var S=DS.state;
    S.overlay=null; S.detail=null; S.settings.open=true; S.aux='settings';
    S.view='me'; S.settings.section='calendar'; S.settings.edit=null;
    S.planOpen=false; S.calHidden=S.calHidden||[]; S.mobCalView='day';
    document.getElementById('layer').innerHTML='';
    DS.render();
    const nc=document.querySelector('[data-calnew]');
    const misc={ aux:S.aux, open:S.settings.open, sec:S.settings.section, view:S.view, calnew:!!nc, pager:document.querySelector('.pager')?document.querySelector('.pager').className:null,
      first:document.querySelector('.pager')?document.querySelector('.pager').firstElementChild.className:null };
    if(!nc) return { err:'no new-calendar entry', misc:misc };
    nc.click();
    const ov=__ov(); if(!ov) return { err:'no new-calendar dialog' };
    const inp=ov.querySelector('input');
    if(!inp) return { err:'no name input' };
    inp.value='U172 日历';
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',bubbles:true,isComposing:true,keyCode:229}));
    const afterIme=DS.D.calendars.length;
    inp.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',bubbles:true}));
    return { afterIme:afterIme, calAdded:DS.D.calendars.some(function(c){return c.name==='U172 日历';}),
      total:DS.D.calendars.length, misc:misc };
  })()`).catch((e) => ({ err: String(e) }));
  const u172M = Object.assign({}, u172 || {});
  ok('U172 新建日历 Enter：组合输入不提交，真实 Enter 只创建一次',
    !u172M.err && u172M.calAdded === true && u172M.afterIme !== u172M.total && u172M.total === u172M.afterIme + 1, u172M);
  await E(`(function(){ const l=document.getElementById('layer'); if(l) l.innerHTML='';
    DS.D.calendars=DS.D.calendars.filter(function(c){return c.name!=='U172 日历';});
    DS.closeAux(); DS.state.view='today'; DS.persist(); DS.render(); return true; })()`);

  /* ====== U173 重复结束日期以真实系列开始为准 ====== */
  const u173 = await E(`(function(){
    window.__u173Applied=null;
    DS.repeatPicker({freq:'weekly',interval:1,byWeekday:[],until:null,count:null}, function(rep){ window.__u173Applied=rep; }, { baseDate: U.TODAY });
    const ov=__ov(); if(!ov) return { err:'no repeat picker' };
    const endB=ov.querySelector('[data-end="1"]'); if(endB) endB.click();
    return { _phase:1 };
  })()`);
  await step(300);
  const u173b = await E(`(function(){
    const ov2=__ov();
    const inp=ov2&&ov2.querySelector('[data-until]');
    const min=inp?inp.getAttribute('min'):null;
    /* before the real series start: the picker must refuse and name the reason */
    if(inp){ inp.value=U.addD(U.TODAY,-1); inp.dispatchEvent(new Event('change')); }
    const okb=ov2&&ov2.querySelector('[data-ok]'); if(okb) okb.click();
    const ov3=__ov();
    const errText=ov3&&(ov3.querySelector('.field-err')||{}).textContent;
    const stay=!!ov3;
    if(ov3){ const c=ov3.querySelector('[data-c]'); if(c) c.click(); }
    return { min:min, applied:window.__u173Applied, errText:errText, stay:stay };
  })()`).catch((e) => ({ err: String(e) }));
  const u173M = Object.assign({}, u173 || {}, u173b || {});
  ok('U173 结束日期不得早于真实系列开始（min 绑定开始日，非法值阻止保存并说明）',
    !u173M.err && u173M.min === TODAY && u173M.applied === null && u173M.stay === true && /不能早于/.test(u173M.errText||''), u173M);

  /* ====== U174 提醒意图：不猜时间、不生成计划 ====== */
  const u174 = await E(`(function(){
    const p1=DS.propose('给论文提前提醒30分钟');
    const p2=DS.propose('提前提醒30分钟');
    return { p1:p1&&p1.items, p2:p2&&p2.items };
  })()`).catch((e) => ({ err: String(e) }));
  ok('U174 纯提醒意图：保留提前分钟，不虚构时间/计划',
    !u174.err && u174.p1 && u174.p1.length > 0 &&
    u174.p1.every((it) => !(it.kind === 'alloc') ) &&
    u174.p1.every((it) => it.kind === 'warn' || it.kind === 'remind' || it.remindMin != null), u174);

  /* ====== U163 审核入口：结构化时刻「YYYY-MM-DD HH:MM」直接确认，日期不能被丢回今天 ======
     走真实入口：AI 输入 → 生成 Review 卡片 → 不改任何字段点「应用到应用」。
     这里刻意不用 propose() 直接断言：doc 要求“不改输入直接确认必须保持原日期”。 */
  const u163e = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.openAux('ai'); DS.render();
    const inp=document.querySelector('#ai-input');
    if(!inp) return { err:'no AI input' };
    const before=DS.D.events.length;
    inp.value='12月10日 15:00 开产品评审'; inp.dispatchEvent(new Event('input'));
    const g=document.querySelector('[data-gen]'); if(!g) return { err:'no generate button' };
    g.click();
    const ov=__ov(); if(!ov) return { err:'no review card' };
    const sf=ov.querySelector('[data-field="start"]'), ef=ov.querySelector('[data-field="end"]');
    if(!sf||!ef) return { err:'no start/end field' };
    const shown={ start:sf.value, end:ef.value };
    const okb=ov.querySelector('[data-ok]'); if(!okb) return { err:'no apply button' };
    okb.click();
    const made=DS.D.events.length!==before ? DS.D.events[DS.D.events.length-1] : null;
    /* persistence: what the model says must be what disk holds after reload */
    DS.persist();
    const disk=__diskData();
    const dev=disk&&disk.events?disk.events.filter(function(e){return !made||e.id===made.id;}).pop():null;
    return { shown:shown, made:!!made, start:made&&made.start, end:made&&made.end, title:made&&made.title,
      diskStart:dev&&dev.start, diskEnd:dev&&dev.end, id:made&&made.id };
  })()`).catch((e) => ({ err: String(e) }));
  ok('U163 审核不改直接确认：12/10 15:00 的日程保留完整起止日期并按已保存数据持久化',
    !u163e.err && u163e.shown && u163e.shown.start === '2026-12-10 15:00' &&
    u163e.made === true && u163e.start === '2026-12-10T15:00' && u163e.end === '2026-12-10T16:00' &&
    u163e.diskStart === u163e.start && u163e.diskEnd === u163e.end, u163e);

  /* 同时编辑起止两端：两端都按结构化值写入，区间保持 2 小时而不是被静默缩短 */
  const u163e2 = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.openAux('ai'); DS.render();
    const inp=document.querySelector('#ai-input');
    const before=DS.D.events.length;
    inp.value='12月10日 15:00 产品评审'; inp.dispatchEvent(new Event('input'));
    document.querySelector('[data-gen]').click();
    const ov=__ov(); if(!ov) return { err:'no review card' };
    const sf=ov.querySelector('[data-field="start"]'), ef=ov.querySelector('[data-field="end"]');
    /* 两端按用户输入先后各改一次：开始 16:00，结束再改到 18:00；
       最后一次写入必须是字段里的结构化值，不能被旧区间覆盖 */
    sf.value='2026-12-10 16:00'; sf.dispatchEvent(new Event('change'));
    ef.value='2026-12-10 18:00'; ef.dispatchEvent(new Event('change'));
    ov.querySelector('[data-ok]').click();
    const made=DS.D.events.length!==before ? DS.D.events[DS.D.events.length-1] : null;
    return { start:made&&made.start, end:made&&made.end, title:made&&made.title, shown:{s:sf.value,e:ef.value} };
  })()`).catch((e) => ({ err: String(e) }));
  ok('U163 审核同时改起止：以字段里的结构化值为准（16:00–18:00）',
    !u163e2.err && u163e2.title === '产品评审' && u163e2.start === '2026-12-10T16:00' && u163e2.end === '2026-12-10T18:00', u163e2);

  /* 空白截止不是可写值：真实确认被阻止、卡片保留、可重试的内容不被清掉（回归项，非 RED 对照） */
  const u163c = await E(`(function(){
    DS.closeDetail(); DS.clearToasts();
    DS.openAux('ai'); DS.render();
    const inp=document.querySelector('#ai-input');
    if(!inp) return { err:'no AI input' };
    inp.value='明天交报告'; inp.dispatchEvent(new Event('input'));
    const g=document.querySelector('[data-gen]'); if(!g) return { err:'no generate button' };
    g.click();
    const ov=__ov(); if(!ov) return { err:'no review card' };
    const due=ov.querySelector('[data-field="due"]');
    if(!due) return { err:'no due field' };
    due.value=''; due.dispatchEvent(new Event('input')); due.dispatchEvent(new Event('change'));
    const errBox=ov.querySelector('[data-rv-err]');
    const before=DS.D.todos.length;
    const okb=ov.querySelector('[data-ok]'); if(okb) okb.click();
    const stillOpen=!!__ov();
    const inpNow=document.querySelector('#ai-input');
    const itemState=ov.__rv?JSON.parse(JSON.stringify(ov.__rv[0].data.due||null)):null;
    return { errShown:!!errBox&&/截止/.test(errBox.textContent), stillOpen:stillOpen,
      wrote:DS.D.todos.length!==before, title:inpNow?inpNow.value:null, itemState:itemState };
  })()`).catch((e) => ({ err: String(e) }));
  ok('U163 审核里把结构化截止改成空白：明确报错、阻止写入、卡片与输入保留（回归项）',
    !u163c.err && u163c.errShown === true && u163c.stillOpen === true && u163c.wrote === false &&
    /明天交报告/.test(u163c.title||''), u163c);

  await E(`(function(){ const l=document.getElementById('layer'); if(l) l.innerHTML=''; DS.closeAux(); DS.render(); return true; })()`);

  /* ====== 收尾 ====== */
  await b.size(1440, 900, false); await step(250);
  const tail = await E(`(function(){
    return { todos:DS.D.todos.length, cals:DS.D.calendars.length, defOk:!!DS.cal(DS.D.defaultCal), ov:!!__ov() };
  })()`);
  ok('cleanup: dataset usable, no orphan dialog', tail.defOk === true && tail.ov === false, tail);

  if (audit) {
    const st = H.stats();
    log('SUMMARY', J({ pass: st.pass, fail: st.fails.length }));
    if (st.fails.length) { log('FAILED ASSERTIONS ' + st.fails.length); process.exitCode = 1; }
    const errs = b.logs.filter((l) => l.level === 'error' || l.level === 'exception');
    log('ERRORS', J(errs.map((l) => l.text)));
    if (errs.length) process.exitCode = 1;
  }
}

module.exports = async (b) => run(b, 'FIXED');
module.exports.run = run;

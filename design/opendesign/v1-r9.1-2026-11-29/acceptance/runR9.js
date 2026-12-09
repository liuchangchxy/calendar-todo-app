// DaySpark R9.1 第十五至十八轮验收（U161 / U175–U200，真实 Chrome/CDP，file:// 入口）
// 每个用例从真实入口进入（行复选框、对话框字段、设置页、文件导入、拖拽/空槽、AI 审核卡），
// 断言修复后的业务结果；失败即非零退出。日期全部基于 U.TODAY 计算，不写死某一天。
const PATH = require('path');
const FIX = (n) => PATH.resolve(__dirname, 'fixtures', n);
const URL = 'file://' + PATH.resolve(__dirname, '..', 'index.html');
const step = (ms = 300) => new Promise((r) => setTimeout(r, ms));
const log = (...a) => console.log(...a);
const J = (x) => JSON.stringify(x);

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
    const S=DS.state; window.S=S; window.U=DS.U;
    S.theme='light'; S.view='today'; S.browse=U.TODAY; S.todoMode='all'; S.detail=null;
    S.mobStack=[]; S.composer=null; S.showDone=true; S.overlay=null; S.exp={};
    document.querySelector('#layer').innerHTML='';
    window.__mk=function(id,o){
      const t={ id:id, title:id, notes:'', cal:DS.D.defaultCal, priority:0, tags:[],
        due:{hasTime:false,date:null,time:null}, repeat:null, allocs:[], subtasks:[], reminders:[], attach:[], done:false };
      return Object.assign(t,o||{});
    };
    window.__mkev=function(id,o){
      const e={ id:id, title:id, notes:'', loc:'', cal:DS.D.defaultCal, tags:[], start:U.TODAY+'T09:00', end:U.TODAY+'T10:00',
        allDay:false, repeat:null, exdates:[], reminders:[], attach:[] };
      return Object.assign(e,o||{});
    };
    window.__ov=function(){ return document.querySelector('.ov') || document.querySelector('.mob'); };
    window.__ovBtn=function(sel){ const o=__ov(); const x=o&&o.querySelector(sel); if(!x) return false; x.click(); return true; };
    window.__toastBtn=function(re){
      const ts=Array.from(document.querySelectorAll('.toast'));
      const hit=ts.filter(function(x){ return re.test(x.textContent) && x.querySelector('[data-act]'); }).pop();
      if(!hit) return false; hit.querySelector('[data-act]').click(); return true;
    };
    window.__toastBtnFirst=function(re){
      const ts=Array.from(document.querySelectorAll('.toast'));
      const hit=ts.filter(function(x){ return re.test(x.textContent) && x.querySelector('[data-act]'); })[0];
      if(!hit) return false; hit.querySelector('[data-act]').click(); return true;
    };
    window.__allMsg=function(){ return Array.from(document.querySelectorAll('.toast .msg')).map(function(x){return x.textContent;}); };
    window.__failNext=function(){ window.__origSet=Storage.prototype.setItem; Storage.prototype.setItem=function(){ throw new DOMException('QuotaExceededError'); }; };
    window.__restoreSet=function(){ if(window.__origSet){ Storage.prototype.setItem=window.__origSet; window.__origSet=null; } };
    window.__disk=function(){ try { return JSON.parse(localStorage.getItem('dayspark.r9.1')||'{}'); } catch(e){ return null; } };
    window.__diskData=function(){ const d=__disk(); return d && d.data ? d.data : null; };
    window.__rowCount=function(id){ return document.querySelectorAll('[data-row="'+id+'"]').length; };
    window.__rowGroups=function(id){ return Array.from(document.querySelectorAll('[data-row="'+id+'"]')).map(function(r){return r.getAttribute('data-group');}); };
    /* Q04: the concrete instance row in 今天截止/已逾期 completes directly (U181);
       use the neutral 重复系列 row when the test needs the full instance chooser. */
    window.__seriesRow=function(id){
      return document.querySelector('[data-row="'+id+'"][data-group="series"]') ||
        document.querySelector('[data-row="'+id+'"]');
    };
    window.__mrowCount=function(id){ return document.querySelectorAll('[data-mrow="'+id+'"]').length; };
    window.__reset=function(){
      document.getElementById('layer').innerHTML='';
      S.overlay=null; S.detail=null; S.mobStack=[]; S.composer=null; S.search.open=false;
      S.search.return=null; S.aux=null; S.settings.open=false; S.accountOpen=false; S.aiOpen=false;
      S.mobTab='today'; S.view='today'; S.calView='month'; S.mobCalView='month'; S.browse=U.TODAY;
      S.todoMode='all'; S.showDone=true; S.exp={}; S.calHidden=[];
      DS.clearToasts();
    };
    DS.persist(); DS.render(); return true;
  })()`);
}

async function run(b) {
  const H = makeOk(); const ok = H.ok;
  await boot(b);

  /* ================= U181 系列行完成图标与动作一致 ================= */
  const u181 = await b.eval(`(function(){
    __reset();
    const t=__mk('r9u181',{ title:'R9U181',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},
      occStart:U.addD(U.TODAY,-1), due:{hasTime:false,date:U.addD(U.TODAY,-1),time:null}, occDone:{} });
    t.occDone[U.TODAY]=true;
    DS.D.todos.push(t); DS.persist();
    S.view='todo'; S.todoMode='all'; DS.render();
    const row=document.querySelector('[data-row="r9u181"][data-group="series"]');
    const ck=row&&row.querySelector('[data-ck]');
    return { row:!!row, done: row?row.classList.contains('done-row'):null,
      label: ck?ck.getAttribute('aria-label'):null, checked: ck?ck.classList.contains('on'):null };
  })()`);
  ok('U181 系列级行不显示整体完成态，动作是选择实例', u181.row && u181.done === false && u181.checked === false && /选择要完成的实例/.test(u181.label || ''), u181);
  const u181b = await b.eval(`(function(){
    document.querySelector('[data-row="r9u181"][data-group="series"] [data-ck]').click();
    return { picker:!!__ov(), text:__ov()?__ov().textContent.slice(0,40):'' };
  })()`);
  ok('U181 点击系列行打开实例选择器，不直接标记系列完成', u181b.picker === true && /完成哪一次/.test(u181b.text), u181b);
  await b.eval(`(function(){ const o=__ov(); const c=o&&o.querySelector('[data-c]'); if(c)c.click(); return true; })()`);
  const u181c = await b.eval(`(function(){
    const t=__mk('r9u181b',{ title:'R9U181B',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},
      occStart:U.addD(U.TODAY,-2), due:{hasTime:false,date:U.TODAY,time:null}, occDone:{} });
    DS.D.todos.push(t); DS.persist();
    S.view='todo'; S.todoMode='due'; S.browse=U.TODAY; DS.render();
    const row=document.querySelector('[data-row="r9u181b"][data-occ="'+U.TODAY+'"]');
    if(!row) return { err:'no concrete today row' };
    row.querySelector('[data-ck]').click();
    return { done:DS.isDone(DS.todo('r9u181b'), U.TODAY), picker:!!__ov() };
  })()`);
  ok('U181 今天截止的具体实例仍直接完成/切换，不弹选择器', u181c.done === true && u181c.picker === false, u181c);

  /* ================= U179/U180 原位保留不替换另一实例、系列只一行 ================= */
  const u179 = await b.eval(`(function(){
    __reset();
    DS.D.todos = DS.D.todos.filter(function(x){ return x.id!=='r9u181' && x.id!=='r9u181b'; });
    const y=U.addD(U.TODAY,-1);
    const t=__mk('r9u179',{ title:'R9U179',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},
      occStart:U.addD(U.TODAY,-2), due:{hasTime:false,date:U.addD(U.TODAY,-2),time:null}, occDone:{} });
    DS.D.todos.push(t); DS.persist();
    S.view='today'; S.showDone=true; DS.render();
    const row=document.querySelector('[data-row="r9u179"][data-occ="'+y+'"][data-group="missed"]');
    if(!row) return { err:'no missed row' };
    row.querySelector('[data-ck]').click();
    const completedY=!!DS.todo('r9u179').occDone[y];
    S.view='todo'; S.todoMode='due'; S.browse=U.TODAY; DS.render();
    const todayRow=document.querySelector('[data-row="r9u179"][data-occ="'+U.TODAY+'"]');
    const yRow=document.querySelector('[data-row="r9u179"][data-occ="'+y+'"]');
    return { completedY:completedY, todayRow:!!todayRow, todayDone: todayRow?todayRow.classList.contains('done-row'):null,
      yPinned:!!yRow, y, today:U.TODAY };
  })()`);
  ok('U179 完成昨天的遗漏实例后，今天的截止页仍显示今天未完成实例', u179.completedY === true && u179.todayRow === true && u179.todayDone === false && u179.yPinned === false, u179);
  const u180 = await b.eval(`(function(){
    const row=document.querySelector('[data-row="r9u179"][data-occ="'+U.TODAY+'"]');
    if(!row) return { err:'today row missing' };
    row.querySelector('[data-ck]').click();
    S.todoMode='all'; DS.render();
    return { count:__rowCount('r9u179'), groups:__rowGroups('r9u179'), todayDone:DS.isDone(DS.todo('r9u179'), U.TODAY) };
  })()`);
  ok('U180 全部列表同一系列只有一行，今天实例状态正确', u180.count === 1 && u180.groups.length === 1 && u180.todayDone === true, u180);

  await b.size(390, 844, true); await step(400);
  const u179m = await b.eval(`(function(){
    __reset();
    DS.D.todos = DS.D.todos.filter(function(x){ return x.id!=='r9u179'; });
    const y=U.addD(U.TODAY,-1);
    const t=__mk('r9u179m',{ title:'R9U179M',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},
      occStart:U.addD(U.TODAY,-2), due:{hasTime:false,date:U.addD(U.TODAY,-2),time:null}, occDone:{} });
    DS.D.todos.push(t); DS.persist();
    S.mobTab='today'; S.mobStack=[]; S.view='today'; DS.render();
    const row=document.querySelector('[data-mrow="r9u179m"][data-mocc="'+y+'"]');
    if(!row) return { err:'no mobile missed row' };
    row.querySelector('[data-mck]').click();
    S.mobTab='todo'; S.todoMode='due'; S.browse=U.TODAY; S.mobStack=[]; DS.render();
    const todayRow=document.querySelector('[data-mrow="r9u179m"][data-mocc="'+U.TODAY+'"]');
    const yRow=document.querySelector('[data-mrow="r9u179m"][data-mocc="'+y+'"]');
    return { completedY:!!DS.todo('r9u179m').occDone[y], todayRow:!!todayRow,
      todayDone: todayRow?todayRow.classList.contains('done'):null, yPinned:!!yRow };
  })()`);
  ok('U179 手机同步：昨天的原位完成不替换今天实例', u179m.completedY === true && u179m.todayRow === true && u179m.todayDone === false && u179m.yPinned === false, u179m);
  await b.size(1440, 900, false); await step(350);

  /* ================= U161 AI 远期实例完整路径 ================= */
  const u161a = await b.eval(`(function(){
    __reset();
    const t=__mk('r9u161',{ title:'R9U161系列',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null},
      occStart:U.TODAY, due:{hasTime:false,date:U.TODAY,time:null}, occDone:{} });
    DS.D.todos.push(t); DS.persist();
    DS.openAux('ai');
    const inp=document.querySelector('#ai-input'); inp.value='为R9U161系列安排';
    inp.dispatchEvent(new Event('input')); document.querySelector('[data-gen]').click();
    const card=__ov()&&__ov().querySelector('[data-rv]');
    return { card:!!card, far:!!(card&&card.querySelector('[data-farocc]')), selectGone:!(card&&card.querySelector('[data-field="occ"]')) };
  })()`);
  ok('U161 审核卡使用公共选择器入口，不再用固定下拉覆盖选择', u161a.card === true && u161a.far === true && u161a.selectGone === true, u161a);
  const u161b = await b.eval(`(function(){
    const card=__ov().querySelector('[data-rv]');
    card.querySelector('[data-farocc]').click();
    return { picker:!!__ov(), jump:!!(__ov()&&__ov().querySelector('[data-jump]')) };
  })()`);
  ok('U161 点「选择日期」进入公共实例选择器', u161b.picker === true && u161b.jump === true, u161b);
  const u161c = await b.eval(`(function(){
    const far=U.addD(U.TODAY,800);
    const inp=__ov().querySelector('[data-jump]'); inp.value=far; inp.dispatchEvent(new Event('change'));
    return { far:far };
  })()`);
  await step(300);
  const u161d = await b.eval(`(function(){
    const far=U.addD(U.TODAY,800);
    const btn=__ov().querySelector('[data-occpick="'+far+'"]');
    if(!btn) return { err:'far instance not listed', text:__ov().textContent.slice(0,140) };
    btn.click(); return { far:far };
  })()`);
  await step(300);
  const u161e = await b.eval(`(function(){
    const far=U.addD(U.TODAY,800);
    const card=__ov()&&__ov().querySelector('[data-rv]');
    return { back:!!card, showsFar: card?card.textContent.indexOf(U.md(far))>=0:false, selectGone:!(card&&card.querySelector('[data-field="occ"]')) };
  })()`);
  ok('U161 选中 730 天外实例后返回审核卡并保留该实例', u161e.back === true && u161e.showsFar === true && u161e.selectGone === true, u161e);
  const u161f = await b.eval(`(function(){
    const far=U.addD(U.TODAY,800);
    __ov().querySelector('[data-ok]').click();
    const t=DS.todo('r9u161'); const a=(t.allocs||[]).slice(-1)[0]||null;
    const d=__diskData(); const dt=d&&d.todos.filter(function(x){return x.id==='r9u161';})[0];
    const da=dt&&(dt.allocs||[]).slice(-1)[0];
    return { far:far, occ:a&&a.occDate, disk:da&&da.occDate, allocs:(t.allocs||[]).length };
  })()`);
  ok('U161 应用后 Allocation.occDate 精确等于远期实例并落盘', u161f.occ === u161f.far && u161f.disk === u161f.far, u161f);

  const u161g = await b.eval(`(function(){
    DS.clearToasts(); S.aiOpen=true; S.aux='ai'; DS.render();
    const inp=document.querySelector('#ai-input'); inp.value='为R9U161系列安排';
    inp.dispatchEvent(new Event('input')); document.querySelector('[data-gen]').click();
    return { card:!!(__ov()&&__ov().querySelector('[data-rv]')) };
  })()`);
  await step(250);
  const u161h = await b.eval(`(function(){
    const card=__ov()&&__ov().querySelector('[data-rv]'); if(!card) return { err:'no card' };
    const before=card.querySelector('[data-field="alloc"]').value;
    card.querySelector('[data-farocc]').click();
    return { before:before, picker:!!__ov() };
  })()`);
  const u161i = await b.eval(`(function(){
    const o=__ov(); const c=o&&o.querySelector('[data-c]'); if(c) c.click();
    return true;
  })()`);
  await step(300);
  const u161j = await b.eval(`(function(){
    const card=__ov()&&__ov().querySelector('[data-rv]');
    return { back:!!card, alloc: card&&card.querySelector('[data-field="alloc"]')?card.querySelector('[data-field="alloc"]').value:null,
      allocs:(DS.todo('r9u161').allocs||[]).length };
  })()`);
  ok('U161 取消选择器后恢复原审核卡与未提交字段，且不写入', u161j.back === true && u161j.alloc === u161h.before && u161j.allocs === u161f.allocs, u161j);
  const u161k = await b.eval(`(function(){
    const far=U.addD(U.TODAY,801);
    const card=__ov().querySelector('[data-rv]'); card.querySelector('[data-farocc]').click();
    const inp=__ov().querySelector('[data-jump]'); inp.value=far; inp.dispatchEvent(new Event('change'));
    return { far:far };
  })()`);
  await step(300);
  const u161l = await b.eval(`(function(){
    const far=U.addD(U.TODAY,801);
    const btn=__ov().querySelector('[data-occpick="'+far+'"]'); if(!btn) return { err:'no far pick' };
    btn.click(); return { far:far };
  })()`);
  await step(300);
  const u161m = await b.eval(`(function(){
    const far=U.addD(U.TODAY,801);
    const t=DS.todo('r9u161'); t.occDone= t.occDone||{}; t.occDone[far]=true; DS.persist();
    const before=(t.allocs||[]).length;
    __ov().querySelector('[data-ok]').click();
    const card=__ov()&&__ov().querySelector('[data-rv]');
    return { stayed:!!card, err: card?card.querySelector('[data-rv-err]').textContent:'',
      allocs:(DS.todo('r9u161').allocs||[]).length, before:before, far:far };
  })()`);
  ok('U161 已完成实例不能通过旧 occDate 直接安排', u161m.stayed === true && /已经完成/.test(u161m.err) && u161m.allocs === u161m.before, u161m);
  await b.eval(`(function(){ const c=__ov()&&__ov().querySelector('[data-c]'); if(c)c.click(); return true; })()`);

  /* ================= U198 + U162（§8 证据） ================= */
  const u198a = await b.eval(`(function(){
    __reset(); DS.openAux('ai');
    const inp=document.querySelector('#ai-input'); inp.value='创建日程 明天下午三点评审';
    inp.dispatchEvent(new Event('input')); document.querySelector('[data-gen]').click();
    const card=__ov()&&__ov().querySelector('[data-rv]');
    return { card:!!card, start: card&&card.querySelector('[data-field="start"]')?card.querySelector('[data-field="start"]').value:null };
  })()`);
  await step(250);
  const u198b = await b.eval(`(function(){
    const card=__ov().querySelector('[data-rv]');
    const st=card.querySelector('[data-field="start"]'); st.value='2026-12-10';
    st.dispatchEvent(new Event('change'));
    const before=DS.D.events.length;
    __ov().querySelector('[data-ok]').click();
    const ov=__ov();
    return { stayed:!!ov, err: ov?ov.querySelector('[data-rv-err]').textContent:'', events:DS.D.events.length, before:before };
  })()`);
  ok('U198 定时日程只有日期时明确拒绝，不补午夜、不提交、卡片保留', u198b.stayed === true && /具体时刻/.test(u198b.err) && u198b.events === u198b.before, u198b);
  const u198c = await b.eval(`(function(){
    const card=__ov().querySelector('[data-rv]');
    card.querySelector('[data-field="start"]').value='2026-12-10 15:00';
    card.querySelector('[data-field="start"]').dispatchEvent(new Event('change'));
    card.querySelector('[data-field="end"]').value='2026-12-10 16:00';
    card.querySelector('[data-field="end"]').dispatchEvent(new Event('change'));
    const before=DS.D.events.length;
    __ov().querySelector('[data-ok]').click();
    const e=DS.D.events[DS.D.events.length-1];
    return { added:DS.D.events.length===before+1, start:e&&e.start, end:e&&e.end, ov:!!__ov() };
  })()`);
  ok('U198 补齐合法时刻后正常创建', u198c.added === true && u198c.start === '2026-12-10T15:00' && u198c.end === '2026-12-10T16:00', u198c);
  const u162 = await b.eval(`(function(){
    DS.clearToasts(); S.aiOpen=true; S.aux='ai'; DS.render();
    const inp=document.querySelector('#ai-input'); inp.value='明天交报告';
    inp.dispatchEvent(new Event('input')); document.querySelector('[data-gen]').click();
    return { card:!!(__ov()&&__ov().querySelector('[data-rv]')) };
  })()`);
  await step(250);
  const u162b = await b.eval(`(function(){
    const before=DS.D.todos.length;
    __ov().querySelector('[data-ok]').click();
    const t=DS.D.todos[DS.D.todos.length-1];
    const d=__diskData(); const dt=d&&d.todos.filter(function(x){return x.id===t.id;})[0];
    return { added:DS.D.todos.length===before+1, due:t&&t.due, disk:dt&&dt.due, tomorrow:U.addD(U.TODAY,1), ov:!!__ov() };
  })()`);
  ok('U162 AI 纯日期截止应用后 hasTime=false、date=明天、time=null 并落盘',
    u162b.added === true && u162b.due && u162b.due.hasTime === false && u162b.due.date === u162b.tomorrow && u162b.due.time == null &&
    u162b.disk && u162b.disk.hasTime === false && u162b.disk.date === u162b.tomorrow, u162b);

  /* ================= U177 新建计划的旧撤销 ================= */
  const u177 = await b.eval(`(function(){
    __reset();
    const t=__mk('r9u177',{title:'R9U177'}); DS.D.todos.push(t); DS.persist();
    DS.arrangeTodo(t,{date:U.TODAY,start:'09:00',end:'10:00'});
    const a=t.allocs[0];
    DS.updateAlloc(t,a.id,{start:'11:00',end:'12:00'});
    const clicked=__toastBtnFirst(/已为「R9U177」安排/);
    const after=DS.todo('r9u177');
    return { clicked:clicked, allocs:after.allocs.length, start:after.allocs[0]&&after.allocs[0].start, msgs:__allMsg() };
  })()`);
  ok('U177 计划被改时段后旧撤销被拒绝，保留后续修改', u177.clicked === true && u177.allocs === 1 && u177.start === '11:00' && u177.msgs.some(function(m){return /撤销没有执行/.test(m);}), u177);
  const u177b = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const t=__mk('r9u177b',{title:'R9U177B'}); DS.D.todos.push(t); DS.persist();
    DS.arrangeTodo(t,{date:U.TODAY,start:'09:00',end:'10:00'});
    __toastBtnFirst(/已为「R9U177B」安排/);
    return { allocs:DS.todo('r9u177b').allocs.length };
  })()`);
  ok('U177 未编辑的计划仍可正常撤销', u177b.allocs === 0, u177b);
  const u177c = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const t=__mk('r9u177c',{title:'R9U177C'}); DS.D.todos.push(t); DS.persist();
    DS.arrangeTodo(t,{date:U.TODAY,start:'09:00',end:'10:00'});
    __failNext(); __toastBtnFirst(/已为「R9U177C」安排/); __restoreSet();
    return { allocs:DS.todo('r9u177c').allocs.length, msgs:__allMsg() };
  })()`);
  ok('U177 撤销写入失败时计划保留且如实提示', u177c.allocs === 1 && u177c.msgs.some(function(m){return /撤销没有执行：本地存储写入失败/.test(m);}), u177c);

  /* ================= U178 普通计划撤销 vs 开启重复 ================= */
  const u178 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const t=__mk('r9u178',{title:'R9U178',allocs:[{id:'r9u178a',date:U.TODAY,start:'09:00',end:'10:00'}]});
    DS.D.todos.push(t); DS.persist();
    S.view='todo'; S.todoMode='all';
    S.detail={kind:'todo',id:'r9u178',date:null,allocId:null,trail:[],from:{view:'todo',browse:U.TODAY,todoMode:'all'}};
    DS.render();
    const rm=document.querySelector('[data-allocrm="r9u178a"]'); if(!rm) return { err:'no allocrm' };
    rm.click();
    const removed=t.allocs.length===0;
    const rep=document.querySelector('[data-f="repeat"]'); if(!rep) return { err:'no repeat field', removed:removed };
    rep.click();
    return { _phase:1, removed:removed };
  })()`);
  await step(250);
  const u178b = await b.eval(`(function(){
    const ov=__ov(); if(!ov) return { err:'no repeat picker' };
    ov.querySelector('[data-r="weekly"]').click();
    return { _phase:2 };
  })()`);
  await step(200);
  const u178c = await b.eval(`(function(){
    __ov().querySelector('[data-ok]').click();
    return { repeat:!!DS.todo('r9u178').repeat };
  })()`);
  await step(250);
  const u178d = await b.eval(`(function(){
    __toastBtnFirst(/已取消这段计划/);
    const t=DS.todo('r9u178');
    return { repeat:!!t.repeat, allocs:(t.allocs||[]).length, msgs:__allMsg() };
  })()`);
  ok('U178 普通→重复后旧撤销拒绝恢复无归属计划', u178c.repeat === true && u178d.allocs === 0 && u178d.msgs.some(function(m){return /重复状态已经改变/.test(m);}), Object.assign({}, u178, u178b, u178c, u178d));

  /* ================= U182/U183/U184 时间编辑统一路径 ================= */
  const u182 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const e=__mkev('r9u182',{ title:'R9U182',
      start:U.TODAY+'T09:00', end:U.TODAY+'T10:00',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.TODAY });
    DS.D.events.push(e); DS.persist();
    S.view='calendar'; S.calView='week';
    S.detail={kind:'event',id:'r9u182',date:null,trail:[],from:{view:'calendar',browse:U.TODAY,todoMode:'all'}};
    DS.render();
    document.querySelector('[data-allday]').click();
    return { picker:!!__ov() };
  })()`);
  await step(300);
  const u182b = await b.eval(`(function(){
    const nd=U.addD(U.TODAY,3);
    const cell=__ov().querySelector('[data-d="'+nd+'"]'); if(!cell) return { err:'date cell absent', nd:nd };
    cell.click();
    __ov().querySelector('[data-ok]').click();
    const e=DS.ev('r9u182');
    return { nd:nd, allDay:e.allDay, start:e.start, occStart:e.occStart, match:DS.repMatch(e.repeat,e.occStart,nd) };
  })()`);
  ok('U182 全天开关改开始日期后系列锚点同步，实例与开始日期一致', u182b.allDay === true && u182b.start.slice(0,10) === u182b.nd && u182b.occStart === u182b.nd && u182b.match === true, u182b);
  const u182c = await b.eval(`(function(){
    const nd=U.addD(U.TODAY,4);
    const f=document.querySelector('[data-f="time"]'); f.click();
    const cell=__ov().querySelector('[data-d="'+nd+'"]'); if(!cell) return { err:'date cell absent', nd:nd };
    cell.click(); __ov().querySelector('[data-ok]').click();
    const e=DS.ev('r9u182');
    return { nd:nd, occStart:e.occStart, allDay:e.allDay, match:DS.repMatch(e.repeat,e.occStart,nd) };
  })()`);
  ok('U182 普通改时间入口得到一致的锚点结果', u182c.occStart === u182c.nd && u182c.match === true, u182c);

  const u183 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const e=__mkev('r9u183',{ title:'R9U183',
      start:U.TODAY+'T09:00', end:U.TODAY+'T10:00',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:U.addD(U.TODAY,1),count:null}, occStart:U.TODAY });
    DS.D.events.push(e); DS.persist();
    S.view='calendar'; S.calView='week';
    S.detail={kind:'event',id:'r9u183',date:null,trail:[],from:{view:'calendar',browse:U.TODAY,todoMode:'all'}};
    DS.render();
    document.querySelector('[data-f="time"]').click();
    return { picker:!!__ov() };
  })()`);
  await step(300);
  const u183b = await b.eval(`(function(){
    const nd=U.addD(U.TODAY,3);
    const cell=__ov().querySelector('[data-d="'+nd+'"]'); if(!cell) return { err:'date cell absent' };
    cell.click();
    __ov().querySelector('[data-ok]').click();
    const ov=__ov();
    const e=DS.ev('r9u183');
    return { stayed:!!ov, err: ov?ov.querySelector('[data-field-err]')?ov.querySelector('[data-field-err]').textContent:ov.textContent:'' , start:e.start, today:U.TODAY };
  })()`);
  ok('U183 改到 UNTIL 之后不产生零实例系列：拒绝并保留编辑界面', u183b.stayed === true && /没有任何真实实例/.test(u183b.err) && u183b.start === u183b.today+'T09:00', u183b);
  const u183c = await b.eval(`(function(){
    const nd=U.addD(U.TODAY,1);
    const cell=__ov().querySelector('[data-d="'+nd+'"]'); if(!cell) return { err:'date cell absent' };
    cell.click(); __ov().querySelector('[data-ok]').click();
    return { nd:nd };
  })()`);
  await step(350);
  const u183d = await b.eval(`(function(){
    const e=DS.ev('r9u183');
    return { start:e.start, occStart:e.occStart, ov:!!__ov() };
  })()`);
  ok('U183 修正到有效日期后可保存', u183d.start.slice(0,10) === u183c.nd && u183d.occStart === u183c.nd && u183d.ov === false, u183d);

  const u184 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const e=__mkev('r9u184',{ title:'R9U184',
      start:U.TODAY+'T09:00', end:U.TODAY+'T10:00',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.TODAY });
    DS.D.events.push(e); DS.persist();
    S.view='calendar'; S.calView='week';
    S.detail={kind:'event',id:'r9u184',date:null,trail:[],from:{view:'calendar',browse:U.TODAY,todoMode:'all'}};
    DS.render();
    document.querySelector('[data-allday]').click();
    return { picker:!!__ov() };
  })()`);
  await step(300);
  await b.eval(`(function(){ __ov().querySelector('[data-ok]').click(); return true; })()`);
  await step(350);
  const u184b = await b.eval(`(function(){
    const nd=U.addD(U.TODAY,2);
    document.querySelector('[data-f="time"]').click();
    const cell=__ov().querySelector('[data-d="'+nd+'"]'); if(!cell) return { err:'date cell absent' };
    cell.click(); __ov().querySelector('[data-ok]').click();
    return { nd:nd, start:DS.ev('r9u184').start };
  })()`);
  await step(300);
  const u184c = await b.eval(`(function(){
    __toastBtnFirst(/日程时间已更新/);
    const e=DS.ev('r9u184');
    return { start:e.start, nd:U.addD(U.TODAY,2), msgs:__allMsg() };
  })()`);
  ok('U184 全天切换的旧撤销不覆盖后来的时间编辑', u184c.start.slice(0,10) === u184c.nd && u184c.msgs.some(function(m){return /撤销没有执行/.test(m);}), u184c);
  const u184d = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const e=__mkev('r9u184b',{ title:'R9U184B',
      start:U.TODAY+'T09:00', end:U.TODAY+'T10:00',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.TODAY });
    DS.D.events.push(e); DS.persist();
    S.view='calendar'; S.calView='week';
    S.detail={kind:'event',id:'r9u184b',date:null,trail:[],from:{view:'calendar',browse:U.TODAY,todoMode:'all'}};
    DS.render();
    document.querySelector('[data-allday]').click();
    return { picker:!!__ov() };
  })()`);
  await step(300);
  await b.eval(`(function(){ __ov().querySelector('[data-ok]').click(); return true; })()`);
  await step(300);
  const u184e = await b.eval(`(function(){
    __toastBtnFirst(/日程时间已更新/);
    const e=DS.ev('r9u184b');
    return { allDay:e.allDay, start:e.start, today:U.TODAY, msgs:__allMsg() };
  })()`);
  ok('U184 没有冲突的撤销恢复完整时间/全天/锚点', u184e.allDay === false && u184e.start === u184e.today+'T09:00', u184e);
  const u184f = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const e=__mkev('r9u184c',{ title:'R9U184C',
      start:U.TODAY+'T09:00', end:U.TODAY+'T10:00',
      repeat:{freq:'daily',interval:1,byWeekday:[],until:null,count:null}, occStart:U.TODAY });
    DS.D.events.push(e); DS.persist();
    S.view='calendar'; S.calView='week';
    S.detail={kind:'event',id:'r9u184c',date:null,trail:[],from:{view:'calendar',browse:U.TODAY,todoMode:'all'}};
    DS.render();
    document.querySelector('[data-allday]').click();
    return { picker:!!__ov() };
  })()`);
  await step(300);
  await b.eval(`(function(){ __ov().querySelector('[data-ok]').click(); return true; })()`);
  await step(300);
  const u184g = await b.eval(`(function(){
    __failNext(); __toastBtnFirst(/日程时间已更新/); __restoreSet();
    const e=DS.ev('r9u184c');
    return { allDay:e.allDay, msgs:__allMsg() };
  })()`);
  ok('U184 撤销写入失败时保持更新后的状态并如实提示', u184g.allDay === true && u184g.msgs.some(function(m){return /撤销没有生效/.test(m);}), u184g);

  /* ================= U192 最后一小时空槽安排已有待办 ================= */
  const u192 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const t=__mk('r9u192',{title:'R9U192'}); DS.D.todos.push(t); DS.persist();
    S.view='calendar'; S.calView='week'; S.browse=U.TODAY; S.planOpen=false; DS.render();
    const slot=document.querySelector('[data-slot="'+U.TODAY+'"][data-h="23"]');
    if(!slot) return { err:'no 23 slot' };
    slot.click();
    const pick=__ov()&&__ov().querySelector('[data-a="pick"]'); if(!pick) return { err:'no pick action' };
    pick.click(); return { open:true };
  })()`);
  await step(300);
  const u192b = await b.eval(`(function(){
    const btn=__ov()&&__ov().querySelector('[data-pick="r9u192"]'); if(!btn) return { err:'pick list missing' };
    btn.click();
    const t=DS.todo('r9u192'); const a=t.allocs[0];
    const d=__diskData(); const dt=d&&d.todos.filter(function(x){return x.id==='r9u192';})[0];
    const da=dt&&dt.allocs[0];
    return { alloc:a&&{date:a.date,start:a.start,end:a.end,endDate:a.endDate},
      disk:da&&{date:da.date,start:da.start,end:da.end,endDate:da.endDate}, next:U.addD(U.TODAY,1), today:U.TODAY };
  })()`);
  ok('U192 桌面最后一小时空槽写入 23:00–次日00:00 的完整区间', u192b.alloc && u192b.alloc.date === u192b.today && u192b.alloc.start === '23:00' && u192b.alloc.end === '00:00' && u192b.alloc.endDate === u192b.next && u192b.disk && u192b.disk.endDate === u192b.next, u192b);

  await b.size(390, 844, true); await step(400);
  const u192m = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const t=__mk('r9u192m',{title:'R9U192M'}); DS.D.todos.push(t); DS.persist();
    S.mobTab='calendar'; S.mobCalView='day'; S.browse=U.TODAY; S.mobStack=[]; DS.render();
    const slot=document.querySelector('[data-mslot="23"]'); if(!slot) return { err:'no mobile 23 slot' };
    slot.click();
    const pick=__ov()&&__ov().querySelector('[data-a="pick"]'); if(!pick) return { err:'no pick' };
    pick.click(); return { open:true };
  })()`);
  await step(300);
  const u192n = await b.eval(`(function(){
    const btn=__ov()&&__ov().querySelector('[data-pick="r9u192m"]'); if(!btn) return { err:'no mobile pick row' };
    btn.click();
    const a=(DS.todo('r9u192m').allocs||[])[0];
    return { alloc:a&&{date:a.date,start:a.start,end:a.end,endDate:a.endDate}, next:U.addD(U.TODAY,1), today:U.TODAY };
  })()`);
  ok('U192 手机最后一小时空槽同样写入完整跨日区间', u192n.alloc && u192n.alloc.start === '23:00' && u192n.alloc.end === '00:00' && u192n.alloc.endDate === u192n.next, u192n);
  await b.size(1440, 900, false); await step(350);

  /* ================= U195 跨日 Agenda 分段显示 ================= */
  const u195 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const t=__mk('r9u195',{title:'R9U195'}); DS.D.todos.push(t); DS.persist();
    DS.arrangeTodo(t,{date:U.TODAY,start:'23:00',end:'01:00',endDate:U.addD(U.TODAY,1)});
    const t3=__mk('r9u195b',{title:'R9U195B'}); DS.D.todos.push(t3); DS.persist();
    DS.arrangeTodo(t3,{date:U.TODAY,start:'22:00',end:'01:00',endDate:U.addD(U.TODAY,2)});
    S.view='calendar'; S.calView='month'; S.browse=U.TODAY; DS.render();
    const row1=document.querySelector('[data-td="r9u195"]'); const txt1=row1?row1.textContent:'';
    S.browse=U.addD(U.TODAY,1); DS.render();
    const row2=document.querySelector('[data-td="r9u195"]'); const txt2=row2?row2.textContent:'';
    const mid=document.querySelector('[data-td="r9u195b"]'); const txtMid=mid?mid.textContent:'';
    S.browse=U.TODAY; DS.render();
    return { d1:txt1, d2:txt2, mid:txtMid };
  })()`);
  ok('U195 桌面 Month Agenda：首日 23:00–24:00、次日 00:00–01:00、三天中段全天准确',
    /23:00–24:00/.test(u195.d1) && /00:00–01:00/.test(u195.d2) && /00:00–24:00/.test(u195.mid), u195);
  await b.size(390, 844, true); await step(400);
  const u195m = await b.eval(`(function(){
    S.mobTab='calendar'; S.mobCalView='day'; S.browse=U.TODAY; S.mobStack=[]; DS.render();
    const r1=document.querySelector('[data-td="r9u195"]'); const t1=r1?r1.textContent:'';
    S.browse=U.addD(U.TODAY,1); DS.render();
    const r2=document.querySelector('[data-td="r9u195"]'); const t2=r2?r2.textContent:'';
    return { d1:t1, d2:t2 };
  })()`);
  ok('U195 手机时间轴同样使用当日裁剪段', /23:00–24:00/.test(u195m.d1) && /00:00–01:00/.test(u195m.d2), u195m);
  await b.size(1440, 900, false); await step(350);

  /* ================= U196 跨日编辑撤销清掉 endDate ================= */
  const u196 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const t=__mk('r9u196',{title:'R9U196',allocs:[{id:'r9u196a',date:U.TODAY,start:'09:00',end:'10:00'}]});
    DS.D.todos.push(t); DS.persist();
    S.view='calendar'; S.calView='week';
    S.detail={kind:'todo',id:'r9u196',date:null,allocId:null,trail:[],from:{view:'calendar',browse:U.TODAY,todoMode:'all'}};
    DS.render();
    const row=document.querySelector('[data-detail-pane] [data-alloc="r9u196a"]');
    if(!row) return { err:'alloc row missing' };
    row.click();
    return { picker:!!__ov() };
  })()`);
  await step(300);
  const u196a = await b.eval(`(function(){
    const ov=__ov(); if(!ov) return { err:'no picker' };
    const cells=Array.from(ov.querySelectorAll('[data-d]'));
    return { n:cells.length, hasToday:!!ov.querySelector('[data-d="'+U.TODAY+'"]'),
      hasEnd:!!ov.querySelector('[data-which="end"]'), text:ov.textContent.slice(0,120) };
  })()`);
  ok('U196 打开计划执行时间选择器', u196a.hasEnd === true, u196a);
  await b.eval(`(function(){
    __ov().querySelector('[data-which="end"]').click();
    const nd=U.addD(U.TODAY,1);
    const cell=__ov().querySelector('[data-d="'+nd+'"]'); if(cell) cell.click();
    __ov().querySelector('[data-ok]').click();
    return true;
  })()`);
  await step(300);
  const u196b = await b.eval(`(function(){
    const a=DS.allocById(DS.todo('r9u196'),'r9u196a');
    return { endDate:a&&a.endDate, next:U.addD(U.TODAY,1), start:a&&a.start, end:a&&a.end };
  })()`);
  ok('U196 计划改为跨日后 endDate 写入', u196b.endDate === u196b.next, u196b);
  const u196c = await b.eval(`(function(){
    __toastBtnFirst(/计划已更新/);
    const a=DS.allocById(DS.todo('r9u196'),'r9u196a');
    const d=__diskData(); const dt=d&&d.todos.filter(function(x){return x.id==='r9u196';})[0];
    const da=dt&&dt.allocs.filter(function(x){return x.id==='r9u196a';})[0];
    return { endDate:a&&a.endDate, diskEnd:da&&da.endDate, date:a&&a.date, start:a&&a.start, end:a&&a.end, today:U.TODAY };
  })()`);
  ok('U196 撤销跨日编辑后结束日期真正清除（内存与磁盘）', u196c.date === u196c.today && u196c.start === '09:00' && u196c.end === '10:00' && (u196c.endDate == null) && (u196c.diskEnd == null), u196c);
  const u196d = await b.eval(`(function(){
    const t=DS.todo('r9u196');
    DS.updateAlloc(t,'r9u196a',{endDate:U.addD(U.TODAY,1)});
    const afterMove=DS.allocById(t,'r9u196a').endDate;
    const row=document.querySelector('[data-detail-pane] [data-alloc="r9u196a"]');
    row.click();
    return { afterMove:afterMove, picker:!!__ov() };
  })()`);
  await step(250);
  const u196e = await b.eval(`(function(){
    __ov().querySelector('[data-which="end"]').click();
    const cell=__ov().querySelector('[data-d="'+U.TODAY+'"]'); if(cell) cell.click();
    __ov().querySelector('[data-ok]').click();
    const a=DS.allocById(DS.todo('r9u196'),'r9u196a');
    return { sameDayEnd:a&&a.endDate };
  })()`);
  await step(250);
  const u196f = await b.eval(`(function(){
    __toastBtnFirst(/计划已更新/);
    const a=DS.allocById(DS.todo('r9u196'),'r9u196a');
    return { endDate:a&&a.endDate, next:U.addD(U.TODAY,1), date:a&&a.date, today:U.TODAY };
  })()`);
  ok('U196 反向跨日→当天→撤销恢复跨日 endDate', u196f.date === u196f.today && u196f.endDate === u196f.next, Object.assign({}, u196d, u196e, u196f));

  /* ================= U197 Composer 最终提交校验 ================= */
  const u197 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    S.view='todo'; DS.render(); DS.openComposer('todo','todo',{create:true});
    const c=S.composer; c.title='R9U197'; DS.paintDraft(document.getElementById('layer')||document, c);
    const rep=document.querySelector('[data-draft] [data-f="repeat"]'); if(!rep) return { err:'no repeat chip' };
    rep.click(); return { open:!!__ov() };
  })()`);
  await step(250);
  const u197b = await b.eval(`(function(){
    __ov().querySelector('[data-r="weekly"]').click();
    return { _phase:1 };
  })()`);
  await step(200);
  const u197c = await b.eval(`(function(){
    __ov().querySelector('[data-end="1"]').click();
    const un=__ov().querySelector('[data-until]');
    if(un){ un.value=U.addD(U.TODAY,2); un.dispatchEvent(new Event('change')); }
    return { until:un?un.value:null };
  })()`);
  await step(200);
  await b.eval(`(function(){ __ov().querySelector('[data-ok]').click(); return true; })()`);
  await step(300);
  await b.eval(`(function(){ document.querySelector('[data-draft] [data-f="due"]').click(); return true; })()`);
  await step(250);
  await b.eval(`(function(){
    const d=U.addD(U.TODAY,5);
    const cell=__ov().querySelector('[data-d="'+d+'"]'); if(cell) cell.click();
    __ov().querySelector('[data-ok]').click(); return true;
  })()`);
  await step(250);
  const u197d = await b.eval(`(function(){
    const root=document.querySelector('[data-draft]'); if(!root) return { err:'no draft root' };
    const btn=root.querySelector('[data-create]'); if(!btn) return { err:'no create' };
    const before=DS.D.todos.filter(function(x){return x.title==='R9U197';}).length;
    btn.click();
    return { before:before, after:DS.D.todos.filter(function(x){return x.title==='R9U197';}).length,
      draft:!!S.composer && S.composer.title, msgs:__allMsg() };
  })()`);
  ok('U197 最终日期超出 UNTIL 时创建被拒绝，草稿保留并说明', u197d.before === 0 && u197d.after === 0 && u197d.draft === 'R9U197' && u197d.msgs.some(function(m){return /没有任何真实实例/.test(m);}), u197d);
  const u197e = await b.eval(`(function(){
    document.querySelector('[data-draft] [data-f="due"]').click();
    return { ok:!!__ov() };
  })()`);
  await step(250);
  await b.eval(`(function(){
    /* weekly rule seeded on Monday 11-30 with UNTIL 12-02: today itself is a real
       instance, so the corrected draft must create. */
    const d=U.TODAY;
    const cell=__ov().querySelector('[data-d="'+d+'"]'); if(cell) cell.click();
    __ov().querySelector('[data-ok]').click(); return true;
  })()`);
  await step(250);
  const u197f = await b.eval(`(function(){
    document.querySelector('[data-draft] [data-create]').click();
    return { made:DS.D.todos.filter(function(x){return x.title==='R9U197';}).length };
  })()`);
  ok('U197 调整到有效日期后正常创建', u197f.made === 1, u197f);

  const u197g = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    S.view='calendar'; DS.render(); DS.openComposer('event','calendar',{create:true});
    const c=S.composer; c.title='R9U197E'; DS.paintDraft(document.getElementById('layer')||document, c);
    document.querySelector('[data-draft] [data-f="repeat"]').click(); return { ok:!!__ov() };
  })()`);
  await step(250);
  await b.eval(`(function(){ __ov().querySelector('[data-r="weekly"]').click(); return true; })()`);
  await step(200);
  await b.eval(`(function(){
    __ov().querySelector('[data-end="1"]').click();
    const un=__ov().querySelector('[data-until]');
    if(un){ un.value=U.addD(U.TODAY,2); un.dispatchEvent(new Event('change')); }
    return true;
  })()`);
  await step(200);
  await b.eval(`(function(){ __ov().querySelector('[data-ok]').click(); return true; })()`);
  await step(300);
  await b.eval(`(function(){ document.querySelector('[data-draft] [data-f="time"]').click(); return true; })()`);
  await step(250);
  await b.eval(`(function(){
    const d=U.addD(U.TODAY,5);
    const cell=__ov().querySelector('[data-d="'+d+'"]'); if(cell) cell.click();
    __ov().querySelector('[data-ok]').click(); return true;
  })()`);
  await step(250);
  const u197h = await b.eval(`(function(){
    document.querySelector('[data-draft] [data-create]').click();
    return { made:DS.D.events.filter(function(x){return x.title==='R9U197E';}).length, draft:!!S.composer && S.composer.title, msgs:__allMsg() };
  })()`);
  ok('U197 日程同样在最终开始日期无效时拒绝创建', u197h.made === 0 && u197h.draft === 'R9U197E' && u197h.msgs.some(function(m){return /没有任何真实实例/.test(m);}), u197h);
  await b.eval(`(function(){ if(S.composer) DS.dropDraft(); S.view='today'; DS.render(); return true; })()`);

  /* ================= U193 待安排分组完整 ================= */
  const wdTomorrow = await b.eval(`(function(){ return U.weekDayIdx(U.addD(U.TODAY,1)); })()`);
  const u193 = await b.eval(`(function(){
    __reset();
    const t=__mk('r9u193',{ title:'R9U193',
      repeat:{freq:'weekly',interval:1,byWeekday:[U.weekDayIdx(U.addD(U.TODAY,1))],until:null,count:null},
      occStart:U.addD(U.TODAY,-10), due:{hasTime:false,date:U.addD(U.TODAY,-10),time:null}, occDone:{} });
    DS.D.todos.push(t); DS.persist();
    S.view='calendar'; S.calView='week'; S.browse=U.TODAY; S.planOpen=true; DS.render();
    const row=document.querySelector('[data-planrow="r9u193"]');
    const cap=Array.from(document.querySelectorAll('.plan-cap')).map(function(x){return x.textContent;});
    const cnt=document.querySelector('.plan-h .ct');
    const rows=document.querySelectorAll('[data-planrow]').length;
    return { row:!!row, caps:cap, count:cnt?+cnt.textContent:null, rows:rows, group:DS.planGroup(t) };
  })()`);
  ok('U193 有可安排实例的重复系列进入唯一分组，计划计数与行数一致',
    u193.row === true && u193.group === 'series' && u193.caps.indexOf('重复系列') >= 0 && u193.count === u193.rows, u193);
  const u193b = await b.eval(`(function(){
    document.querySelector('[data-slot="'+U.TODAY+'"][data-h="10"]').click();
    const pick=__ov()&&__ov().querySelector('[data-a="pick"]');
    if(!pick) return { err:'no pick action' };
    pick.click();
    return { listed:!!(__ov()&&__ov().querySelector('[data-pick="r9u193"]')) };
  })()`);
  ok('U193 桌面空槽挑选包含该系列', u193b.listed === true, u193b);
  await b.eval(`(function(){ const c=__ov()&&__ov().querySelector('[data-c]'); if(c)c.click(); return true; })()`);
  const u193c = await b.eval(`(function(){
    const pq=document.querySelector('[data-plan-q]');
    if(pq){ pq.value='R9U193'; pq.dispatchEvent(new Event('input')); }
    return { row:!!document.querySelector('[data-planrow="r9u193"]') };
  })()`);
  ok('U193 计划搜索不丢对象', u193c.row === true, u193c);

  /* ================= U194 Month 日期格包含全天日程 ================= */
  const u194 = await b.eval(`(function(){
    __reset();
    /* U182/U184 left daily-repeat events behind; drop them so this date's cell
       contains exactly the all-day instance under test. */
    DS.D.events = DS.D.events.filter(function(e){ return e.id!=='r9u182' && e.id!=='r9u183' && e.id!=='r9u184' && e.id!=='r9u184b' && e.id!=='r9u184c'; });
    const d=U.addD(U.TODAY,20);
    const e=__mkev('r9u194',{title:'R9U194',allDay:true,start:d+'T00:00',end:d+'T23:59'});
    DS.D.events.push(e); DS.persist();
    S.view='calendar'; S.calView='month'; S.browse=d; S.calHidden=[]; DS.render();
    const cell=document.querySelector('[data-mday="'+d+'"]');
    const pill=cell&&cell.querySelector('[data-ev="r9u194"]');
    return { d:d, pill:!!pill, alldays:DS.allDayInstancesOn(d).map(function(x){return x.ev.id;}) };
  })()`);
  ok('U194 桌面 Month 日期格显示真实全天日程', u194.pill === true, u194);
  await b.size(390, 844, true); await step(400);
  const u194m = await b.eval(`(function(){
    const d=U.addD(U.TODAY,20);
    S.mobTab='calendar'; S.mobCalView='month'; S.browse=d; S.mobStack=[]; S.calHidden=[]; DS.render();
    const cell=document.querySelector('[data-mday="'+d+'"]');
    const dots=cell?cell.querySelectorAll('.mmc-dots i').length:0;
    /* hide the calendar that owns the all-day instance, not the default one */
    S.calHidden=[DS.ev('r9u194').cal]; DS.render();
    const cell2=document.querySelector('[data-mday="'+d+'"]');
    const dots2=cell2?cell2.querySelectorAll('.mmc-dots i').length:0;
    S.calHidden=[]; DS.render();
    return { dots:dots, hidden:dots2 };
  })()`);
  ok('U194 手机 Month 圆点包含全天实例，隐藏日历后消失', u194m.dots >= 1 && u194m.hidden < u194m.dots, u194m);
  await b.size(1440, 900, false); await step(300);

  /* ================= U200 手机 Month 点击不自动进入 Day ================= */
  await b.size(390, 844, true); await step(400);
  const u200 = await b.eval(`(function(){
    __reset(); S.mobTab='calendar'; S.mobCalView='month'; S.browse=U.TODAY; S.mobStack=[]; DS.render();
    const c1=document.querySelector('[data-mday="'+U.TODAY+'"]'); c1.click(); c1.click();
    const a={ view:S.mobCalView, browse:S.browse, today:U.TODAY };
    const other=U.addD(U.TODAY,1);
    document.querySelector('[data-mday="'+other+'"]').click();
    const b={ view:S.mobCalView, browse:S.browse, other:other };
    document.querySelector('[data-mdayview]').click();
    const c={ view:S.mobCalView };
    return { a:a, b:b, c:c };
  })()`);
  ok('U200 手机 Month 连续点同一/不同日期都只更新选择，日视图按钮才进入 Day',
    u200.a.view === 'month' && u200.a.browse === u200.a.today && u200.b.view === 'month' && u200.b.browse === u200.b.other && u200.c.view === 'day', u200);
  await b.size(1440, 900, false); await step(300);

  /* ================= U175 日历删除撤销不产生孤立子任务 ================= */
  const u175a = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    DS.D.calendars.push({id:'r9calA',name:'R9A',color:'#5F7183',dcolor:'#9DB6CB'});
    DS.D.calendars.push({id:'r9calB',name:'R9B',color:'#8A7B5F',dcolor:'#C9B48C'});
    DS.D.defaultCal='personal';
    DS.D.todos.push(__mk('r9u175p',{title:'R9U175 父',cal:'r9calA'}));
    DS.D.todos.push(__mk('r9u175c',{title:'R9U175 子',cal:'r9calB',parentId:'r9u175p'}));
    DS.persist();
    S.view='me'; S.aux='settings'; S.settings.open=true; S.settings.section='calendar'; S.settings.edit='r9calB';
    S.overlay=null; document.getElementById('layer').innerHTML='';
    DS.render();
    const del=document.querySelector('[data-cdel]'); if(!del) return { err:'no cdel' };
    del.click();
    return { open:!!__ov() };
  })()`);
  await step(250);
  await b.eval(`(function(){ __ov().querySelector('[data-trash]').click(); return true; })()`);
  await step(250);
  const u175b = await b.eval(`(function(){
    __ov().querySelector('[data-ok]').click();
    const kidItem=DS.D.trash.filter(function(x){return x.todo && x.todo.id==='r9u175c';})[0];
    DS.trashTodo('r9u175p');
    const parentItem=DS.D.trash.filter(function(x){return x.todo && x.todo.id==='r9u175p';})[0];
    const clicked=__toastBtnFirst(/已删除日历/);
    const t=DS.todo('r9u175c');
    return { kidItem:kidItem&&kidItem.id, parentItem:parentItem&&parentItem.id, clicked:clicked,
      childLive:!!t, calB:!!DS.cal('r9calB'), msgs:__allMsg(),
      kidStillTrashed:!!DS.D.trash.filter(function(x){return x.id===(kidItem&&kidItem.id);})[0] };
  })()`);
  ok('U175 父任务缺失时拒绝日历删除撤销，不产生孤立子任务',
    !!u175a.open && u175b.clicked === true && u175b.childLive === false && u175b.calB === false && u175b.kidStillTrashed === true &&
    u175b.msgs.some(function(m){return /父任务仍在回收站/.test(m);}), Object.assign({}, u175a, u175b));
  /* Second scenario: the parent is restored BEFORE the calendar Undo is used. The
     same Undo (still live) must then restore the calendar and the child, with the
     parent link resolving. Fresh ids keep this independent of the first case. */
  await b.eval(`(function(){
    __reset(); DS.clearToasts();
    DS.D.calendars.push({id:'r9calC',name:'R9C',color:'#5F7183',dcolor:'#9DB6CB'});
    DS.D.defaultCal='personal';
    DS.D.todos.push(__mk('r9u175f',{title:'R9U175 父B',cal:'personal'}));
    DS.D.todos.push(__mk('r9u175g',{title:'R9U175 子B',cal:'r9calC',parentId:'r9u175f'}));
    DS.persist();
    S.view='me'; S.aux='settings'; S.settings.open=true; S.settings.section='calendar'; S.settings.edit='r9calC';
    S.overlay=null; document.getElementById('layer').innerHTML=''; DS.render();
    document.querySelector('[data-cdel]').click(); return true;
  })()`);
  await step(250);
  await b.eval(`(function(){ __ov().querySelector('[data-trash]').click(); return true; })()`);
  await step(250);
  const u175c = await b.eval(`(function(){
    __ov().querySelector('[data-ok]').click();
    const kidItem=DS.D.trash.filter(function(x){return x.todo && x.todo.id==='r9u175g';})[0];
    DS.trashTodo('r9u175f');
    return { kidItem:kidItem&&kidItem.id, childTrashed:!!kidItem,
      calGone:!DS.cal('r9calC'), undoLives:Array.from(document.querySelectorAll('.toast')).some(function(x){return /已删除日历/.test(x.textContent)&&x.querySelector('[data-act]');}) };
  })()`);
  await b.eval(`(function(){
    S.settings.open=true; S.settings.section='trash'; S.overlay=null; document.getElementById('layer').innerHTML=''; DS.render(); return true;
  })()`);
  await step(250);
  const u175d = await b.eval(`(function(){
    const rows=Array.from(document.querySelectorAll('[data-trr]'));
    const row=rows.filter(function(x){return /R9U175 父B/.test(x.parentNode.textContent);})[0];
    if(!row) return { err:'no parent trash row' };
    row.click();
    return { restored:!!DS.todo('r9u175f'), stillTrashed:!!DS.D.trash.filter(function(x){return x.todo&&x.todo.id==='r9u175f';})[0] };
  })()`);
  await step(300);
  const u175e2 = await b.eval(`(function(){
    const toast=Array.from(document.querySelectorAll('.toast')).filter(function(x){return /已删除日历/.test(x.textContent)&&x.querySelector('[data-act]');}).pop();
    if(toast) toast.querySelector('[data-act]').click();
    const kid=DS.todo('r9u175g');
    return { clicked:!!toast, calC:!!DS.cal('r9calC'), kid:!!kid, parentOk: kid?!!DS.todo(kid.parentId):false, msgs:__allMsg() };
  })()`);
  ok('U175 父任务恢复后，同一撤销正常恢复日历与完整父子链',
    u175c.childTrashed === true && u175c.calGone === true && u175c.undoLives === true &&
    u175d.restored === true && u175e2.clicked === true && u175e2.calC === true && u175e2.kid === true && u175e2.parentOk === true,
    Object.assign({}, u175c, u175d, u175e2));

  /* ================= U185/U186 回收站恢复的快照与副本 ================= */
  const u185 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const root=__mk('r9u185',{title:'R9U185',cal:'r9gone'});
    root.tags=['tg1'];
    const kid=__mk('r9u185k',{title:'R9U185子',cal:'r9gone2',parentId:'r9u185'});
    const item={id:'r9u185tr',kind:'todo',at:U.TODAY,todo:root,children:[kid],treeIds:['r9u185','r9u185k']};
    DS.D.trash.push(item); DS.persist();
    const beforeIds=DS.D.trash.map(function(x){return x.id;});
    const before=JSON.stringify(DS.D.trash);
    const liveBefore=DS.D.todos.length;
    __failNext(); DS.restoreTrash('r9u185tr',{auto:true}); __restoreSet();
    const afterIds=DS.D.trash.map(function(x){return x.id;});
    const after=JSON.stringify(DS.D.trash);
    return { beforeIds:beforeIds, afterIds:afterIds, same:before===after, liveSame:DS.D.todos.length===liveBefore,
      calChild:(DS.D.trash.filter(function(x){return x.id==='r9u185tr';})[0]||{}).children, msgs:__allMsg() };
  })()`);
  ok('U185 恢复失败不修改回收站条目内容与顺序', JSON.stringify(u185.beforeIds) === JSON.stringify(u185.afterIds) && u185.same === true && u185.liveSame === true && u185.msgs.some(function(m){return /没有恢复/.test(m);}), u185);

  const u186 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const root=__mk('r9u186',{title:'R9U186'});
    const item={id:'r9u186tr',kind:'todo',at:U.TODAY,todo:root,children:[],treeIds:['r9u186']};
    DS.D.trash.push(item);
    const child=__mk('r9u186c',{title:'R9U186子',parentId:'r9u186'});
    DS.D.todos.push(child); DS.persist();
    DS.restoreTrash('r9u186tr',{auto:true});
    const restored=!!DS.todo('r9u186');
    __failNext(); __toastBtnFirst(/已恢复「R9U186」/); __restoreSet();
    const c=DS.todo('r9u186c');
    return { restored:restored, parent:!!DS.todo('r9u186'), parentId:c&&c.parentId,
      trash:!!DS.D.trash.filter(function(x){return x.id==='r9u186tr';})[0], msgs:__allMsg() };
  })()`);
  ok('U186 撤销写失败时父子关联完整还原到撤销前', u186.restored === true && u186.parent === true && u186.parentId === 'r9u186' && u186.trash === false && u186.msgs.some(function(m){return /撤销没有生效/.test(m);}), u186);

  /* ================= U187 日历撤销按当前条目恢复，失效标签不复活 ================= */
  const u187a = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    DS.D.tags.push({id:'r9tg1',name:'R9T1',color:'#5F7183'});
    DS.D.tags.push({id:'r9tg2',name:'R9T2',color:'#8A7B5F'});
    DS.D.calendars.push({id:'r9calU',name:'R9U',color:'#A8481E',dcolor:'#DB8E6A'});
    DS.D.defaultCal='personal';
    DS.D.events.push(__mkev('r9u187e',{title:'R9U187',cal:'r9calU',tags:['r9tg1','r9tg2']}));
    DS.persist();
    S.view='me'; S.aux='settings'; S.settings.open=true; S.settings.section='calendar'; S.settings.edit='r9calU';
    S.overlay=null; document.getElementById('layer').innerHTML='';
    DS.render();
    document.querySelector('[data-cdel]').click();
    return { open:!!__ov() };
  })()`);
  await step(250);
  await b.eval(`(function(){ __ov().querySelector('[data-trash]').click(); return true; })()`);
  await step(250);
  const u187b = await b.eval(`(function(){
    __ov().querySelector('[data-ok]').click();
    /* a recoverable whole-dataset rollback replaces the object graph */
    DS.applyData(JSON.parse(JSON.stringify(DS.D)));
    S.view='me'; S.settings.open=true; S.settings.section='tags'; S.settings.edit='r9tg2';
    S.overlay=null; document.getElementById('layer').innerHTML='';
    DS.render();
    const del=document.querySelector('[data-tdel]'); if(!del) return { err:'no tdel', cal:!!DS.cal('r9calU') };
    del.click(); return { open:!!__ov(), cal:!!DS.cal('r9calU') };
  })()`);
  await step(250);
  const u187c = await b.eval(`(function(){
    __ov().querySelector('[data-ok]').click();
    const tagGone=!DS.D.tags.filter(function(x){return x.id==='r9tg2';})[0];
    __toastBtnFirst(/已删除日历/);
    const e=DS.ev('r9u187e');
    return { tagGone:tagGone, cal:!!DS.cal('r9calU'), ev:!!e, tags:e?e.tags:null, msgs:__allMsg() };
  })()`);
  ok('U187 数据集回滚后仍按当前回收站恢复；已删标签不复活，其他标签保留',
    u187c.tagGone === true && u187c.cal === true && u187c.ev === true && u187c.tags && u187c.tags.indexOf('r9tg1') >= 0 && u187c.tags.indexOf('r9tg2') < 0, Object.assign({}, u187a, u187b, u187c));

  /* ================= U188 备份校验遇到无效结构干净拒绝 ================= */
  const badBackups = [
    ['children 为对象', FIX('u188-children-object.json')],
    ['children 为字符串', FIX('u188-children-string.json')],
    ['children 含 null', FIX('u188-children-null.json')],
  ];
  for (let i = 0; i < badBackups.length; i++) {
    const [label, file] = badBackups[i];
    await b.eval(`(function(){
      __reset(); DS.clearToasts();
      S.view='me'; S.aux='settings'; S.settings.open=true; S.settings.section='data';
      S.overlay=null; document.getElementById('layer').innerHTML='';
      DS.render();
      window.__r9before=JSON.stringify(DS.D);
      return true;
    })()`);
    const chooser = b.setFile(file, 5000);
    await b.eval(`(function(){ document.querySelector('[data-task="restore"]').click(); return true; })()`);
    await chooser;
    await step(400);
    const r = await b.eval(`(function(){
      const ov=__ov(); const txt=ov?ov.textContent:'';
      return { open:!!ov, rejected:/备份无法恢复|不是完整的 R9.1 备份/.test(txt), text:txt.slice(0,90),
        unchanged:JSON.stringify(DS.D)===window.__r9before };
    })()`);
    ok('U188 备份 ' + label + ' 被干净拒绝、无 JS 异常、数据不变', r.open === true && r.rejected === true && r.unchanged === true, r);
    await b.eval(`(function(){ const o=__ov(); const x=o&&o.querySelector('[data-ok]'); if(x)x.click(); return true; })()`);
    await step(150);
  }

  /* ================= U191 UTC 月/年跨日重复跳过 ================= */
  const u191 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    S.view='me'; S.aux='settings'; S.settings.open=true; S.settings.section='data';
    S.overlay=null; document.getElementById('layer').innerHTML='';
    DS.render();
    return { beforeE:DS.D.events.length, beforeT:DS.D.todos.length };
  })()`);
  const u191file = b.setFile(FIX('u191.ics'), 5000);
  await b.eval(`(function(){ document.querySelector('[data-task="import"]').click(); return true; })()`);
  await u191file;
  await step(450);
  const u191b = await b.eval(`(function(){
    const ov=__ov(); const txt=ov?ov.textContent:'';
    return { open:!!ov, hasReason:/UTC 跨日的每月\\/每年重复无法无损转换/.test(txt), text:txt.slice(0,220),
      importBtn:!!(ov&&ov.querySelector('[data-ok]')) };
  })()`);
  await b.eval(`(function(){ const b=__ov()&&__ov().querySelector('[data-ok]'); if(b)b.click(); return true; })()`);
  await step(450);
  const u191c = await b.eval(`(function(){
    const made=DS.D.events.filter(function(e){return e.icsUid&&e.icsUid.indexOf('u191-')===0;});
    const t=DS.D.todos.filter(function(t){return t.icsUid&&t.icsUid.indexOf('u191-')===0;});
    const ov=__ov&&__ov();
    return { e:made.map(function(e){return e.icsUid;}), t:t.map(function(t){return t.icsUid;}),
      monthly:made.filter(function(e){return e.repeat&&e.repeat.freq==='monthly'&&e.icsUid==='u191-monthly-utc';}).length,
      yearly:made.filter(function(e){return e.icsUid==='u191-yearly-utc';}).length };
  })()`);
  ok('U191 预览明确跳过 UTC 跨日月/年规则，合法规则仍导入且计数准确',
    u191b.hasReason === true && u191b.importBtn === true &&
    u191c.e.length === 2 && u191c.t.length === 1 && u191c.monthly === 0 && u191c.yearly === 0, Object.assign({}, u191b, u191c));

  /* ================= U189/U190 标签/附件保存结果与撤销 ================= */
  const u189 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    DS.D.tags.push({id:'r9tagu',name:'R9TAGU',color:'#5F7183'});
    const t=__mk('r9u189',{title:'R9U189',tags:['r9tagu']});
    DS.D.todos.push(t); DS.persist();
    S.view='todo'; S.settings.open=true; S.aux='settings'; S.settings.section='tags'; S.settings.edit='r9tagu';
    S.overlay=null; document.getElementById('layer').innerHTML='';
    DS.render();
    document.querySelector('[data-tdel]').click();
    return { open:!!__ov() };
  })()`);
  await step(250);
  const u189b = await b.eval(`(function(){
    __failNext(); __ov().querySelector('[data-ok]').click(); __restoreSet();
    return { tag:!!DS.tag('r9tagu'), tags:(DS.todo('r9u189').tags||[]).slice(), msgs:__allMsg() };
  })()`);
  ok('U189 标签删除写失败：标签、关联、提示均正确', u189b.tag === true && u189b.tags.indexOf('r9tagu') >= 0 && u189b.msgs.some(function(m){return /标签没有删除/.test(m);}), u189b);
  const u189c = await b.eval(`(function(){
    DS.clearToasts();
    S.settings.section='tags'; S.settings.edit='r9tagu'; DS.render();
    document.querySelector('[data-tdel]').click();
    return true;
  })()`);
  await step(200);
  const u189d = await b.eval(`(function(){
    __ov().querySelector('[data-ok]').click();
    const gone=!DS.tag('r9tagu');
    __failNext(); __toastBtnFirst(/已删除标签/); __restoreSet();
    return { gone:gone, stillGone:!DS.tag('r9tagu'), tags:(DS.todo('r9u189').tags||[]).slice(), msgs:__allMsg() };
  })()`);
  ok('U189 标签撤销写失败时保持删除状态', u189d.gone === true && u189d.stillGone === true && u189d.tags.indexOf('r9tagu') < 0 && u189d.msgs.some(function(m){return /撤销没有生效/.test(m);}), u189d);
  const u189e = await b.eval(`(function(){
    DS.D.tags.push({id:'r9tagv',name:'R9TAGV',color:'#8A7B5F'});
    const t=DS.todo('r9u189'); t.tags=['r9tagv']; DS.persist();
    __toastBtnFirst(/已删除标签/); /* the old failed undo window is gone; this is a no-op check */
    S.settings.section='tags'; S.settings.edit='r9tagv'; DS.render();
    document.querySelector('[data-tdel]').click();
    return { open:!!__ov() };
  })()`);
  await step(200);
  const u189f = await b.eval(`(function(){
    __ov().querySelector('[data-ok]').click();
    __toastBtnFirst(/已删除标签/);
    const t=DS.todo('r9u189');
    return { restored:!!DS.tag('r9tagv'), tags:(t.tags||[]).slice() };
  })()`);
  ok('U189 正常撤销只恢复本次移除的标签关联', u189f.restored === true && u189f.tags.indexOf('r9tagv') >= 0, Object.assign({}, u189e, u189f));

  const u190 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    DS.D.tags.push({id:'r9tgx',name:'R9X',color:'#5F7183'});
    DS.D.tags.push({id:'r9tgy',name:'R9Y',color:'#8A7B5F'});
    const t=__mk('r9u190',{title:'R9U190',tags:['r9tgx','r9tgy'],attach:[{id:'r9f1',name:'a.txt',size:10},{id:'r9f2',name:'b.txt',size:20}]});
    DS.D.todos.push(t); DS.persist();
    S.view='todo'; S.todoMode='all';
    S.detail={kind:'todo',id:'r9u190',date:null,allocId:null,trail:[],from:{view:'todo',browse:U.TODAY,todoMode:'all'}};
    DS.render();
    __failNext();
    const btn=document.querySelector('[data-rmtag="r9tgx"]');
    if(!btn) return { err:'no rmtag' };
    btn.click(); __restoreSet();
    return { tags:(DS.todo('r9u190').tags||[]).slice(), msgs:__allMsg() };
  })()`);
  ok('U190 移除标签写失败：关联保持且如实提示', u190.tags && u190.tags.indexOf('r9tgx') >= 0 && u190.msgs.some(function(m){return /标签没有移除/.test(m);}), u190);
  const u190b = await b.eval(`(function(){
    DS.clearToasts();
    document.querySelector('[data-rmtag="r9tgx"]').click();
    const afterRemove=(DS.todo('r9u190').tags||[]).slice();
    /* a tag added after the removal must survive the Undo */
    DS.todo('r9u190').tags.push('r9tgy2new');
    DS.persist();
    __toastBtnFirst(/已移除标签/);
    return { afterRemove:afterRemove, tags:(DS.todo('r9u190').tags||[]).slice() };
  })()`);
  ok('U190 移除标签成功后可撤销，且不覆盖之后新增的关联',
    u190b.afterRemove.indexOf('r9tgx') < 0 && u190b.tags.indexOf('r9tgx') >= 0 && u190b.tags.indexOf('r9tgy2new') >= 0, u190b);
  const u190c = await b.eval(`(function(){
    DS.clearToasts();
    __failNext();
    const btn=document.querySelector('[data-rmfile="r9f1"]');
    if(!btn) return { err:'no rmfile' };
    btn.click(); __restoreSet();
    return { n:(DS.todo('r9u190').attach||[]).length, msgs:__allMsg() };
  })()`);
  ok('U190 移除附件写失败：附件保持且如实提示', u190c.n === 2 && u190c.msgs.some(function(m){return /附件没有移除/.test(m);}), u190c);
  const u190d = await b.eval(`(function(){
    DS.clearToasts();
    document.querySelector('[data-rmfile="r9f1"]').click();
    const n1=(DS.todo('r9u190').attach||[]).length;
    __toastBtnFirst(/已移除附件/);
    const n2=(DS.todo('r9u190').attach||[]).length;
    return { n1:n1, n2:n2 };
  })()`);
  ok('U190 移除附件成功后可撤销恢复同一附件', u190d.n1 === 1 && u190d.n2 === 2, u190d);

  /* ================= U176 两份提案的撤销互不干扰 ================= */
  const u176 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    const applyOne=function(q){
      S.aiOpen=true; S.aux='ai'; DS.render();
      const inp=document.querySelector('#ai-input'); inp.value=q; inp.dispatchEvent(new Event('input'));
      document.querySelector('[data-gen]').click();
      return true;
    };
    window.__r9apply1=applyOne;
    return { ok:true };
  })()`);
  await b.eval(`(function(){ __r9apply1('明天写A报告'); return true; })()`);
  await step(250);
  const u176a = await b.eval(`(function(){
    const ov=__ov(); if(!ov) return { err:'no review A' };
    ov.querySelector('[data-ok]').click();
    return { a:DS.D.todos.filter(function(x){return x.title==='写A报告';}).length, log:(S.aiLog||[]).map(function(x){return x.id;}) };
  })()`);
  await b.eval(`(function(){ __r9apply1('后天写B报告'); return true; })()`);
  await step(250);
  const u176b = await b.eval(`(function(){
    const ov=__ov(); if(!ov) return { err:'no review B' };
    ov.querySelector('[data-ok]').click();
    const log=S.aiLog||[];
    return { a:DS.D.todos.filter(function(x){return x.title==='写A报告';}).length,
      b:DS.D.todos.filter(function(x){return x.title==='写B报告';}).length,
      ids:log.map(function(x){return x.id;}), states:log.map(function(x){return (x.items||[]).map(function(i){return i.status;}).join(',');}) };
  })()`);
  const u176c = await b.eval(`(function(){
    /* the FIRST applied toast belongs to A; its Undo must not touch B */
    const ts=Array.from(document.querySelectorAll('.toast')).filter(function(x){return /已应用/.test(x.textContent)&&x.querySelector('[data-act]');});
    const u=ts.length?ts[0].querySelector('[data-act]'):null;
    if(u) u.click();
    const log=S.aiLog||[];
    return { clicked:!!u, n:ts.length,
      a:DS.D.todos.filter(function(x){return x.title==='写A报告';}).length,
      b:DS.D.todos.filter(function(x){return x.title==='写B报告';}).length,
      states:log.map(function(x){return (x.items||[]).map(function(i){return i.status;}).join(',');}) };
  })()`);
  await step(150);
  const u176d = await b.eval(`(function(){
    return { a:DS.D.todos.filter(function(x){return x.title==='写A报告';}).length,
      b:DS.D.todos.filter(function(x){return x.title==='写B报告';}).length,
      states:(S.aiLog||[]).map(function(x){return (x.items||[]).map(function(i){return i.status;}).join(',');}) };
  })()`);
  ok('U176 撤销第一份提案只改它自己的对象与历史，第二份完全不变',
    u176b.a === 1 && u176b.b === 1 && u176c.clicked === true && u176d.a === 0 && u176d.b === 1 &&
    u176d.states.some(function(s){return s.indexOf('revoked')>=0;}) && u176d.states.filter(function(s){return s.indexOf('applied')>=0;}).length >= 1, Object.assign({}, u176b, u176c, u176d));

  /* ================= U199 搜索两类各 50 条 + 滚动加载 ================= */
  const u199 = await b.eval(`(function(){
    __reset(); DS.clearToasts();
    for(let i=0;i<60;i++) DS.D.todos.push(__mk('r9s-t'+i,{title:'R9S 待办 '+i}));
    for(let i=0;i<60;i++) DS.D.events.push(__mkev('r9s-e'+i,{title:'R9S 日程 '+i}));
    DS.persist();
    S.search.open=true; S.search.q=''; S.search.sel=-1; S.search.shown=50; S.search.return=null;
    DS.render();
    const inp=document.querySelector('#search-input'); inp.value='R9S'; inp.dispatchEvent(new Event('input'));
    return true;
  })()`);
  await step(350);
  const u199a = await b.eval(`(function(){
    return { rows:document.querySelectorAll('[data-si]').length, flat:(DS.searchFlat||[]).length,
      totals:DS.searchTotals, more:!!document.querySelector('[data-more-search]') };
  })()`);
  ok('U199 搜索初始每类约 50 条，共 100 条', u199a.rows === 100 && u199a.flat === 100 && u199a.totals && u199a.totals.todos === 60 && u199a.totals.events === 60 && u199a.more === true, u199a);
  const u199b = await b.eval(`(function(){
    const res=document.getElementById('search-res');
    res.scrollTop=res.scrollHeight; res.dispatchEvent(new Event('scroll'));
    return true;
  })()`);
  await step(350);
  const u199c = await b.eval(`(function(){ return { rows:document.querySelectorAll('[data-si]').length, flat:(DS.searchFlat||[]).length }; })()`);
  ok('U199 滚动近底自动继续加载，无重复遗漏', u199c.rows === 120 && u199c.flat === 120, u199c);
  const u199d = await b.eval(`(function(){
    const first=document.querySelector('[data-si="0"]');
    const before=S.search.shown;
    if(first) first.click();
    return { before:before, base:(S.search.return||{}).shown, detail:!!S.detail, open:S.search.open };
  })()`);
  await step(400);
  const u199e = await b.eval(`(function(){
    DS.returnFromSearch();
    return { open:S.search.open, q:S.search.q, shown:S.search.shown, rows:document.querySelectorAll('[data-si]').length };
  })()`);
  ok('U199 打开详情再返回保留 query / 加载范围 / 结果', u199d.detail === true && u199e.open === true && u199e.q === 'R9S' && u199e.shown === u199d.base && u199e.rows === u199c.rows, Object.assign({}, u199d, u199e));
  const u199f = await b.eval(`(function(){
    const inp=document.querySelector('#search-input'); inp.value='R9S 待办'; inp.dispatchEvent(new Event('input'));
    return { open:S.search.open, hasInput:!!inp };
  })()`);
  await step(350);
  const u199g = await b.eval(`(function(){
    const rows=document.querySelectorAll('[data-si]').length;
    return { rows:rows, flat:(DS.searchFlat||[]).length, shown:S.search.shown };
  })()`);
  ok('U199 快速切换查询只显示当前查询结果，旧结果不残留', u199g.rows === 50 && u199g.flat === 50 && u199g.shown === 50, u199g);
  /* a third query with fewer hits must also discard the previous 60, not merge them */
  await b.eval(`(function(){
    const inp=document.querySelector('#search-input'); inp.value='R9S 待办 3'; inp.dispatchEvent(new Event('input'));
    return true;
  })()`);
  await step(350);
  const u199h = await b.eval(`(function(){
    const rows=document.querySelectorAll('[data-si]').length;
    return { rows:rows, flat:(DS.searchFlat||[]).length, totals:DS.searchTotals };
  })()`);
  ok('U199 查询变窄后结果立即收窄，旧结果不残留', u199h.rows === 11 && u199h.flat === 11 && u199h.totals && u199h.totals.todos === 11, u199h);
  await b.eval(`(function(){ DS.closeSearch(); return true; })()`);

  /* ================= U168 手机 Composer 字段逐个返回同一草稿 ================= */
  await b.size(390, 844, true); await step(400);
  const fields = ['due','repeat','tags','remind','attach'];
  const seen = [];
  for (const f of fields) {
    const opened = await b.eval(`(function(){
      __reset(); DS.clearToasts();
      S.mobTab='todo'; S.mobStack=[]; DS.render();
      DS.openComposer('todo','todo'); const c=S.composer; c.title='R9U168'; c.todo.due={hasTime:false,date:U.TODAY,time:null};
      DS.render(); DS.openMobileComposer(c);
      const sh=document.querySelector('.msheet-host .msheet'); if(!sh) return { err:'no sheet' };
      const b=sh.querySelector('[data-f="${f}"]'); if(!b) return { err:'no field ${f}' };
      b.click();
      return { opened:!!__ov() };
    })()`);
    await step(300);
    await b.eval(`(function(){
      const o=__ov(); if(!o) return true;
      const c=o.querySelector('[data-c]')||o.querySelector('[data-x]'); if(c)c.click(); else { const sc=document.querySelector('.scrim'); if(sc) sc.dispatchEvent(new MouseEvent('mousedown',{bubbles:true})); }
      return true;
    })()`);
    await step(350);
    const back = await b.eval(`(function(){
      return { sheet:!!document.querySelector('.msheet-host .msheet'),
        title:S.composer&&S.composer.title, due:S.composer&&S.composer.todo&&S.composer.todo.due&&S.composer.todo.due.date };
    })()`);
    seen.push({ f, opened: opened.opened, sheet: back.sheet, title: back.title });
    if (!(opened.opened && back.sheet && back.title === 'R9U168')) {
      ok('U168 手机字段 ' + f + ' 取消后返回同一草稿', false, Object.assign({}, opened, back));
      continue;
    }
    ok('U168 手机字段 ' + f + ' 取消后返回同一草稿', true, { field: f });
  }
  await b.eval(`(function(){
    /* representative apply: tags change keeps the rest of the draft */
    const c=S.composer; if(!c) return true;
    const sh=document.querySelector('.msheet-host .msheet'); if(!sh) return true;
    const b=sh.querySelector('[data-f="tags"]'); if(!b) return true;
    b.click(); return true;
  })()`);
  await step(300);
  const u168apply = await b.eval(`(function(){
    const ov=__ov(); if(!ov) return { err:'no tag editor' };
    const add=ov.querySelector('[data-add]'); if(add) add.click();
    const ok=ov.querySelector('[data-ok]'); if(ok) ok.click();
    const c=S.composer;
    return { title:c&&c.title, tags:c?c.tags.slice():null, due:c&&c.todo.due&&c.todo.due.date };
  })()`);
  ok('U168 代表性应用标签后其余草稿字段保留', u168apply.title === 'R9U168' && u168apply.due && u168apply.tags && u168apply.tags.length >= 1, u168apply);
  await b.eval(`(function(){ if(S.composer) DS.dropDraft(); DS.clearMobileSheet&&DS.clearMobileSheet(); S.mobTab='today'; S.mobStack=[]; DS.render(); return true; })()`);
  await b.size(1440, 900, false); await step(300);

  /* ================= 收尾 ================= */
  const tail = await b.eval(`(function(){
    __reset(); return { defOk:!!DS.cal(DS.D.defaultCal), ov:!!__ov() };
  })()`);
  ok('cleanup: dataset usable, no orphan dialog', tail.defOk === true && tail.ov === false, tail);

  const st = H.stats();
  log('SUMMARY', J({ pass: st.pass, fail: st.fails.length }));
  if (st.fails.length) { log('FAILED ASSERTIONS', st.fails.length); process.exitCode = 1; }
  const errs = b.logs.filter((l) => l.level === 'error' || l.level === 'exception');
  log('ERRORS', J(errs.map((l) => l.text)));
  if (errs.length) process.exitCode = 1;
}

module.exports = run;

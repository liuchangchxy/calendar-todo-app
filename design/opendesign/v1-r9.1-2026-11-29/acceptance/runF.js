// F 组验收：提醒、临时层与 Undo（R48/R49 + 无 Due 绝对提醒 + 全天切换暂存）
const PATH = require('path');
const URL = 'file://' + PATH.resolve(__dirname, '..', 'index.html');
const step = (ms = 300) => new Promise((r) => setTimeout(r, ms));
const log = (...a) => console.log(...a);
const J = (x) => JSON.stringify(x);
module.exports = async (b) => {
  await b.goto(URL);
  await b.eval('localStorage.clear(); location.reload();');
  await step(900);
  const E = (x) => b.eval(x);
  const ov = () => E(`(function(){return document.querySelector('.ov')||document.querySelector('.mob');})()`);
  const ovBtn = (sel) => E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); if(!o) return 'no-overlay'; const el=o.querySelector(${JSON.stringify(sel)}); if(!el) return 'no-btn'; el.click(); return 'ok';})()`);
  const ovType = (sel, val, ev) => E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); const el=o&&o.querySelector(${JSON.stringify(sel)}); if(!el) return 'no-input'; el.value=${JSON.stringify(val)}; el.dispatchEvent(new Event(${JSON.stringify(ev || 'change')},{bubbles:true})); return el.value;})()`);

  /* ---------- F补: no-Due todo gets absolute reminders only; date-only due invents no relative anchor ---------- */
  await E(`DS.state.view='todo'; DS.state.todoMode='all'; DS.state.browse=DS.U.TODAY; DS.state.composer=null; DS.openTodoDetail('t10'); DS.render();`);
  await step(350);
  await E(`(function(){const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]'); pane.querySelector('[data-f="remind"]').click(); return true;})()`);
  await step(350);
  const f1 = await E(`(function(){
    const o=document.querySelector('.ov')||document.querySelector('.mob');
    return { title:(o.querySelector('.ov-h b,.mob-h b')||{}).textContent, presets: o.querySelectorAll('[data-add]').length, body: o.innerText.slice(0,260) };
  })()`);
  log('F NODUE', J(f1));
  /* add an absolute reminder */
  await ovType('[data-ad-date]', '2026-12-24', 'change');
  await ovType('[data-ad-time]', '09:00', 'change');
  await ovBtn('[data-addabs]');
  await step(250);
  const f1b = await E(`(function(){
    const o=document.querySelector('.ov')||document.querySelector('.mob');
    return { rows: o.querySelectorAll('.rem-row').length, text: Array.from(o.querySelectorAll('.rem-row .txt')).map(function(x){return x.textContent;}) };
  })()`);
  log('F ABS ADDED', J(f1b));
  await ovBtn('[data-ok]');
  await step(350);
  log('F ABS SAVED', J(await E(`(function(){const t=DS.todo('t10'); return { reminders:(t.reminders||[]).map(function(r){return r.at;}), due:t.due };})()`)));
  await E(`(function(){ DS.closeDetail(); return true; })()`);

  /* date-only due → still no relative presets */
  await E(`(function(){ DS.openTodoDetail('t3'); DS.render(); return true; })()`);
  await step(350);
  await E(`(function(){const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]'); pane.querySelector('[data-f="remind"]').click(); return true;})()`);
  await step(350);
  log('F DATEONLY', J(await E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); return { presets:o.querySelectorAll('[data-add]').length, note:o.innerText.indexOf('不会伪造相对锚点')>=0 };})()`)));
  await ovBtn('[data-c]');
  await step(250);
  await E(`(function(){ DS.closeDetail(); return true; })()`);

  /* ---------- R49: editing one reminder then Esc keeps the other pending edit ---------- */
  await E(`(function(){
    const t = DS.todo('t2');
    t.reminders = [{ id:'rq1', at:DS.U.TODAY+'T08:00' }, { id:'rq2', at:DS.U.TODAY+'T09:00' }];
    t.due = { hasTime:true, date:DS.U.TODAY, time:'17:00' };
    DS.persist(); DS.state.view='todo'; DS.state.todoMode='all'; DS.state.browse=DS.U.TODAY;
    DS.openTodoDetail('t2'); DS.render(); return true;
  })()`);
  await step(350);
  await E(`(function(){const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]'); pane.querySelector('[data-f="remind"]').click(); return true;})()`);
  await step(350);
  /* delete one (a pending change), then edit the other and press Esc */
  await E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); const d=o.querySelector('[data-del="1"]'); if(d) d.click(); return !!d;})()`);
  await step(300);
  const r49a = await E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); return { rows:o.querySelectorAll('.rem-row').length, hasCustomDate: !!o.querySelector('[data-ad-date]') };})()`);
  log('R49 AFTER DEL', J(r49a));
  await E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); const e=o.querySelector('[data-edit="0"]'); if(e) e.click(); return !!e;})()`);
  await step(350);
  const r49b = await E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); return { nestedTitle:(o.querySelector('.ov-h b,.mob-h b')||{}).textContent, hasTime: !!o.querySelector('[data-e-time]') };})()`);
  log('R49 NESTED', J(r49b));
  /* Esc on the nested editor */
  await b.eval(`new Promise(function(r){ document.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',bubbles:true,cancelable:true})); setTimeout(r, 60); })`);
  await step(400);
  const r49c = await E(`(function(){
    const o=document.querySelector('.ov')||document.querySelector('.mob');
    const t=DS.todo('t2');
    return o ? { title:(o.querySelector('.ov-h b,.mob-h b')||{}).textContent, rows:o.querySelectorAll('.rem-row').length, savedReminders:(t.reminders||[]).length } : { noOverlay:true, savedReminders:(t.reminders||[]).length };
  })()`);
  log('R49 ESC', J(r49c));
  /* the list kept the pending deletion (1 row), and the data is untouched */
  await ovBtn('[data-ok]');
  await step(350);
  log('R49 APPLY', J(await E(`(function(){const t=DS.todo('t2'); return { reminders:(t.reminders||[]).map(function(r){return r.at;}) };})()`)));
  /* cancel the whole picker: data unchanged */
  await E(`(function(){
    const t=DS.todo('t2'); const before=(t.reminders||[]).map(function(r){return r.at;});
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    pane.querySelector('[data-f="remind"]').click(); return before;
  })()`);
  await step(350);
  await E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); o.querySelector('[data-del="0"]').click(); return true;})()`);
  await step(250);
  await ovBtn('[data-c]');
  await step(300);
  log('R49 FULL CANCEL', J(await E(`(function(){const t=DS.todo('t2'); return { reminders:(t.reminders||[]).map(function(r){return r.at;}) };})()`)));
  await E(`(function(){ DS.closeDetail(); return true; })()`);

  /* ---------- R48: four actionable toasts survive four plain ones ---------- */
  const r48 = await E(`(function(){
    DS.clearToasts();
    const undos = [];
    for (let i=0;i<4;i++) {
      (function(i){ DS.toast('可撤销操作 ' + i, '撤销 ' + i, function(){ window.__undoHit = i; }); undos.push(i); })(i);
    }
    const afterUndo = document.querySelectorAll('.toast [data-act]').length;
    for (let i=0;i<6;i++) DS.toast('普通提示 ' + i);
    const finalUndo = document.querySelectorAll('.toast [data-act]').length;
    const texts = Array.from(document.querySelectorAll('.toast')).map(function(x){return x.textContent.replace('撤销','')});
    return { undoAfterFour: afterUndo, undoAfterPlain: finalUndo, total: document.querySelectorAll('.toast').length, texts: texts };
  })()`);
  log('R48', J(r48));
  /* click the first surviving undo: it must undo its own object, not a stale one */
  const r48b = await E(`(function(){
    const b=Array.from(document.querySelectorAll('.toast [data-act]')).find(function(x){return x.textContent.indexOf('撤销 0')>=0;}) || document.querySelector('.toast [data-act]');
    if(!b) return 'no-undo';
    const label=b.textContent; b.click(); return { label:label, hit: window.__undoHit };
  })()`);
  log('R48 UNDO', J(r48b));
  await E(`DS.clearToasts();`);

  /* ---------- F: all-day switch stages through the picker; cancel writes nothing ---------- */
  await E(`(function(){
    DS.state.view='calendar'; DS.state.calView='day'; DS.state.browse=DS.U.TODAY;
    const e = DS.ev('e2');
    DS.openEventDetail('e2'); DS.render();
    return { before:{ start:e.start, end:e.end, allDay:e.allDay } };
  })()`);
  await step(350);
  const ad = await E(`(function(){
    const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]');
    const sw=pane.querySelector('[data-allday]'); if(!sw) return 'no-switch'; sw.click(); return 'clicked';
  })()`);
  await step(350);
  const ad2 = await E(`(function(){
    const e=DS.ev('e2'); const o=document.querySelector('.ov')||document.querySelector('.mob');
    return { pickerOpen:!!o, title:o && (o.querySelector('.ov-h b,.mob-h b')||{}).textContent, e:{start:e.start,end:e.end,allDay:e.allDay}, staged: o ? Array.from(o.querySelectorAll('[data-ad]')).map(function(x){return x.textContent;}) : [] };
  })()`);
  log('F ALLDAY STAGED', J(ad2));
  await ovBtn('[data-c]');
  await step(300);
  log('F ALLDAY CANCEL', J(await E(`(function(){const e=DS.ev('e2'); return { start:e.start, end:e.end, allDay:e.allDay };})()`)));
  /* apply: it writes, and Undo restores */
  await E(`(function(){const pane=document.querySelector('[data-detail-pane]')||document.querySelector('[data-detail-page]'); pane.querySelector('[data-allday]').click(); return true;})()`);
  await step(350);
  await E(`(function(){const o=document.querySelector('.ov')||document.querySelector('.mob'); const b=Array.from(o.querySelectorAll('[data-ad]')).find(function(x){return x.textContent.indexOf('全天')>=0;}); if(b) b.click(); return !!b;})()`);
  await step(250);
  await ovBtn('[data-ok]');
  await step(350);
  const ad3 = await E(`(function(){const e=DS.ev('e2'); return { start:e.start, end:e.end, allDay:e.allDay, toast: Array.from(document.querySelectorAll('.toast .msg')).slice(-1).map(function(x){return x.textContent;})[0] };})()`);
  log('F ALLDAY APPLY', J(ad3));
  await E(`(function(){const t=Array.from(document.querySelectorAll('.toast')); const u=t.length&&t[t.length-1].querySelector('[data-act]'); if(u) u.click(); return true;})()`);
  await step(300);
  log('F ALLDAY UNDO', J(await E(`(function(){const e=DS.ev('e2'); return { start:e.start, end:e.end, allDay:e.allDay };})()`)));
  await E(`(function(){ DS.closeDetail(); DS.clearToasts(); return true; })()`);

  /* ---------- mobile: closing the sheet closes the layer, not the page ---------- */
  await b.size(390, 844, true); await step(400);
  await E(`(function(){ DS.state.mobTab='today'; DS.render(); return true;})()`);
  await E(`(function(){ const b=document.querySelector('[data-compose="today"]'); if(b) b.click(); return !!b; })()`);
  await step(400);
  const m1 = await E(`(function(){ return { sheet: !!document.querySelector('.msheet-host'), page: !!document.querySelector('.m-app'), layer: document.getElementById('layer').childElementCount }; })()`);
  log('MOBILE SHEET', J(m1));
  await E(`(function(){ const x=document.querySelector('.msheet [data-cancel]'); if(x) x.click(); return !!x; })()`);
  await step(350);
  const m2 = await E(`(function(){ return { sheet: !!document.querySelector('.msheet-host'), page: !!document.querySelector('.m-app'), draft: DS.state.composer && DS.state.composer.open }; })()`);
  log('MOBILE CLOSE', J(m2));
  await b.size(1440, 900, false); await step(300);

  log('ERRORS', JSON.stringify(b.logs.filter((l) => l.level === 'exception' || l.level === 'error').slice(0, 6)));
};

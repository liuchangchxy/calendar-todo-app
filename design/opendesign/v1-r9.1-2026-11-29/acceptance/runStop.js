// 停止条件复核：本轮关键操作前后没有新增数据损失 / 错误对象写入（真实浏览器）
const PATH = require('path');
const URL = 'file://' + PATH.resolve(__dirname, '..', 'index.html');
const step = (ms = 320) => new Promise((r) => setTimeout(r, ms));
const log = (...a) => console.log(...a);
module.exports = async (b) => {
  await b.goto(URL); await b.eval('localStorage.clear(); location.reload();'); await step(900);
  const E = (x) => b.eval(x);
  await E(`DS.state.theme='light'; DS.persist(); DS.render();`);
  const shape = () => E(`(function(){
    const s = DS.D;
    const ids = s.todos.map(function(t){return t.id;});
    const evIds = s.events.map(function(e){return e.id;});
    return { todos:s.todos.length, events:s.events.length, dupTodo: ids.length-new Set(ids).size, dupEv: evIds.length-new Set(evIds).size,
      orphan: s.todos.filter(function(t){return t.parentId && !s.todos.some(function(x){return x.id===t.parentId;});}).length,
      badCal: s.todos.filter(function(t){return !s.calendars.some(function(c){return c.id===t.cal;});}).length + s.events.filter(function(e){return !s.calendars.some(function(c){return c.id===e.cal;});}).length };
  })()`);
  log('SHAPE START', JSON.stringify(await shape()));
  /* create, complete, undo, delete+undo across the shared writers */
  const flow = await E(`(function(){
    DS.state.view='todo'; DS.state.todoMode='all'; DS.render();
    const before = DS.D.todos.length;
    DS.openComposer('todo','todo',{create:true});
    const c = DS.state.composer;
    const el = document.querySelector('[data-draft] [data-title]');
    el.value='停止条件复核'; el.dispatchEvent(new Event('input',{bubbles:true}));
    const b = document.querySelector('[data-draft] [data-create]'); if(b) b.click();
    const made = DS.D.todos.filter(function(t){return t.title==='停止条件复核';});
    const t = made[0];
    if(!t) return { created:false };
    DS.completeTodo(t.id, null);
    const done = DS.isDone(t, null);
    const tc = Array.from(document.querySelectorAll('.toast')); const u=tc.length&&tc[tc.length-1].querySelector('[data-act]');
    if(u) u.click();
    const afterUndo = !DS.isDone(t, null);
    DS.trashTodo(t.id);
    const trashed = DS.D.trash.some(function(x){return x.todo && x.todo.id===t.id;});
    const t2 = Array.from(document.querySelectorAll('.toast')); const u2=t2.length&&t2[t2.length-1].querySelector('[data-act]');
    if(u2) u2.click();
    const restored = DS.todo(t.id);
    return { created:true, id:t.id, done:done, afterUndo:afterUndo, trashed:trashed, restored: !!restored, count: DS.D.todos.length, before:before };
  })()`);
  log('STOP FLOW', JSON.stringify(flow));
  log('SHAPE END', JSON.stringify(await shape()));
  await E(`location.reload()`); await step(900);
  log('SHAPE REFRESH', JSON.stringify(await shape()));
  log('ERRORS', JSON.stringify(b.logs.filter((l) => l.level === 'exception' || l.level === 'error').slice(0, 6)));
};

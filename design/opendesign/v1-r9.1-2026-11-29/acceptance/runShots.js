// 视觉回归截图：三个主工作区在 1440 / 1100 / 390 下与首轮一致的 R9 方向
const PATH = require('path');
const URL = 'file://' + PATH.resolve(__dirname, '..', 'index.html');
const step = (ms = 350) => new Promise((r) => setTimeout(r, ms));
module.exports = async (b) => {
  await b.goto(URL); await b.eval('localStorage.clear(); location.reload();'); await step(900);
  const E = (x) => b.eval(x);
  await E(`DS.state.theme='light'; DS.persist(); DS.render();`);
  await b.shot('final-today-1440');
  await E(`(function(){ DS.state.view='todo'; DS.state.todoMode='all'; DS.render(); return true;})()`); await step(300);
  await b.shot('final-todo-1440');
  await E(`(function(){ DS.state.view='calendar'; DS.state.calView='week'; DS.state.planOpen=true; DS.render(); return true;})()`); await step(300);
  await b.shot('final-calendar-1440');
  await b.size(390, 844, true); await step(400);
  await E(`(function(){ DS.state.mobTab='today'; DS.state.mobStack=[]; DS.render(); return true;})()`); await step(300);
  await b.shot('final-today-390');
  await E(`(function(){ DS.state.mobTab='todo'; DS.state.todoMode='all'; DS.render(); return true;})()`); await step(300);
  await b.shot('final-todo-390');
  await b.size(1100, 850, false); await step(350);
  await E(`(function(){ DS.state.view='calendar'; DS.state.calView='week'; DS.state.planOpen=true; DS.state.detail=null; DS.render(); return true;})()`); await step(300);
  await b.shot('final-calendar-1100');
  console.log('SHOTS', JSON.stringify(b.logs.filter((l) => l.level === 'exception')));
};

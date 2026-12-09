// minimal CDP driver: node cdp.js <scriptfile>
const { spawn } = require('child_process');
const fs = require('fs');
const path = require('path');
/* Chrome location: override with CHROME_BIN; the default is macOS.
   Requires Node >= 22 for the built-in fetch / WebSocket (no npm install). */
const CHROME = process.env.CHROME_BIN || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const PORT = 9333 + (process.pid % 200);
async function main(){
  const userDir = path.join(require('os').tmpdir(), 'dayspark-accept-profile-' + process.pid);
  const dlDir = path.join(require('os').tmpdir(), 'dayspark-accept-dl-' + process.pid);
  const proc = spawn(CHROME, ['--headless=new','--disable-gpu','--no-first-run','--no-default-browser-check',
    '--remote-debugging-port='+PORT,'--user-data-dir='+userDir,'--window-size=1440,900','about:blank'], {stdio:['ignore','ignore','pipe']});
  let wsUrl = null;
  for (let i=0;i<100;i++){
    try { const r = await fetch('http://127.0.0.1:'+PORT+'/json/version'); const j = await r.json(); wsUrl = j.webSocketDebuggerUrl; break; } catch(e){ await new Promise(r=>setTimeout(r,150)); }
  }
  if(!wsUrl) throw new Error('no devtools');
  const ws = new WebSocket(wsUrl);
  await new Promise((res,rej)=>{ws.onopen=res;ws.onerror=rej;});
  let id=0; const pending=new Map(); const events=[];
  ws.onmessage=(m)=>{ const d=JSON.parse(m.data); if(d.id&&pending.has(d.id)){ const p=pending.get(d.id); pending.delete(d.id); d.error?p.rej(new Error(JSON.stringify(d.error))):p.res(d.result);} else if(d.method){ events.push(d); } };
  const send=(method,params={},sessionId)=>new Promise((res,rej)=>{ const i=++id; pending.set(i,{res,rej}); ws.send(JSON.stringify({id:i,method,params,sessionId})); });
  const {targetId} = await send('Target.createTarget',{url:'about:blank'});
  const {sessionId} = await send('Target.attachToTarget',{targetId,flatten:true});
  const S=(m,p={})=>send(m,p,sessionId);
  await S('Page.enable'); await S('Runtime.enable'); await S('Log.enable');
  /* downloads (ICS/backup exports) land in a throwaway dir, never in the committed results */
  try { await S('Page.setDownloadBehavior',{behavior:'allow', downloadPath: dlDir}); } catch(e){}
  try { await S('Page.setInterceptFileChooserDialog',{enabled:true}); } catch(e){}
  let chooserWaiter = null;
  ws.addEventListener('message', (m)=>{ const d=JSON.parse(m.data); if(d.method==='Page.fileChooserOpened'){ const p=d.params; if(chooserWaiter){ const w=chooserWaiter; chooserWaiter=null; S('DOM.setFileInputFiles',{files:w, backendNodeId:p.backendNodeId}).then(()=>w.resolve&&w.resolve()).catch(w.reject); } } }); await S('Emulation.setDeviceMetricsOverride',{width:1440,height:900,deviceScaleFactor:1,mobile:false});
  const logs=[];
  ws.addEventListener('message',(m)=>{ const d=JSON.parse(m.data); if(d.method==='Log.entryAdded') logs.push(d.params.entry); if(d.method==='Runtime.exceptionThrown') logs.push({level:'exception',text:JSON.stringify(d.params.exceptionDetails)}); if(d.method==='Runtime.consoleAPICalled') logs.push({level:d.params.type,text:d.params.args.map(a=>a.value||a.description).join(' ')});});
  const api = {
    async goto(url){ await S('Page.navigate',{url}); await new Promise(r=>setTimeout(r,900)); },
    async eval(expr){ const r = await S('Runtime.evaluate',{expression:expr,returnByValue:true,awaitPromise:true,userGesture:true}); if(r.exceptionDetails) throw new Error(r.exceptionDetails.exception?r.exceptionDetails.exception.description:JSON.stringify(r.exceptionDetails)); return r.result.value; },
    async setFile(path, waitMs){
      return new Promise((res,rej)=>{ chooserWaiter = Object.assign([path], {resolve:res, reject:rej}); setTimeout(()=>{ if(chooserWaiter){chooserWaiter=null; rej(new Error('no file chooser event'));} }, waitMs||3000); });
    },
    async shot(name){
      const dir = path.join(__dirname, 'results');
      fs.mkdirSync(dir, { recursive: true });
      const file = path.isAbsolute(name) ? name + '.png' : path.join(dir, name + '.png');
      const r = await S('Page.captureScreenshot',{format:'png',captureBeyondViewport:false});
      fs.writeFileSync(file, Buffer.from(r.data,'base64'));
      return file;
    },
    async size(w,h,mobile){ await S('Emulation.setDeviceMetricsOverride',{width:w,height:h,deviceScaleFactor:1,mobile:!!mobile}); },
    logs,
    async close(){ try{ws.close();}catch(e){}; proc.kill('SIGKILL'); try{ fs.rmSync(userDir, { recursive: true, force: true }); }catch(e){} }
  };
  const script = require(path.resolve(process.argv[2]));
  try { await script(api); } catch(e){ console.error('SCRIPT ERROR', e); process.exitCode=1; } finally { if(process.argv[3]!=='--keep') await api.close(); }
}
main().catch(e=>{console.error(e);process.exit(1);});

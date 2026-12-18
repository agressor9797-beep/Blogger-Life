"""Run from the root of the project. Set CHROMIUM to a system executable if needed."""
from functools import partial
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
import os
from pathlib import Path
from threading import Thread
from playwright.sync_api import sync_playwright

server = ThreadingHTTPServer(("127.0.0.1", 0), partial(SimpleHTTPRequestHandler, directory="www"))
Thread(target=server.serve_forever, daemon=True).start()
errors = []
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.getenv("CHROMIUM"),
                                 args=["--enable-unsafe-swiftshader", "--disable-dev-shm-usage"])
    page = browser.new_page(viewport={"width": 960, "height": 540})
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)
    page.on('console',lambda m:print(m.text[:1800],flush=True) if m.type in ('warning','error') else None)
    page.on('pageerror',lambda m:print('ERROR',m,flush=True))
    page.add_init_script("""let queue=[],clock=10000;window.requestAnimationFrame=f=>queue.push(f);
    window.step=(t,n=1)=>{for(let i=0;i<n;i++){clock+=1000/14;t!==null&&(clock=t*1000);let q=queue;queue=[];q.forEach(f=>f(clock))}}
    """)
    page.goto(f"http://127.0.0.1:{server.server_port}/")
    def ready():
        page.wait_for_function("document.querySelector('#view').dataset.ready==='1'",polling=75,timeout=30000)
    ready()
    def click(*args):
        for k in args:
            page.evaluate("k=>document.querySelector('[data-do=\"'+k+'\"]').click()",k)
        ready()
    import base64
    session=page.context.new_cdp_session(page)
    folder=Path("build/film")
    folder.mkdir(exist_ok=True)
    actions={
       11:['tab:2'],24:['hair:3'],33:['cut:8'],39:['left','left','left','left'],
       57:['right','right','right','right','cut:1'],65:['tab:0'],
       91:['tab:4'],101:['top:8'],109:['color:1'],120:['style:1'],128:['bottom:5'],
       138:['style:2'],145:['shoe:7'],155:['style:3'],160:['chain:1'],167:['glasses:1'],
       176:['tab:1','facePage:1'],186:['makeup:2','mood:2'],198:['tattoo:2'],
       210:['makeup:0','tattoo:0','tab:0'],
       220:['sex:1'],
       233:['tab:2','hair:1','cut:15'],247:['tab:3'],275:['tab:1','beard:2'],292:['start']
    }
    for i in range(310):
        if i in actions:
            click(*actions[i])
            print(i,actions[i],flush=True)
        if 253<=i<=268:
            page.evaluate("""v=>{for(let k of ['shoulders','muscle']){
              const e=document.querySelector('[data-key='+k+']')
              e.value=v;e.dispatchEvent(new Event('input'))}}""",45+(i-253)*3)
        page.evaluate("step(null,1)")
        data=session.send('Page.captureScreenshot',{'format':'jpeg','quality':94,'fromSurface':True})
        (folder/f'{i:04d}.jpg').write_bytes(base64.b64decode(data['data']))
    browser.close()
    assert not errors,errors

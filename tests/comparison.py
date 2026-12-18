"""Render identical gestures with the same clock, viewport and looks in two builds."""
import os,sys,base64,json
from functools import partial
from pathlib import Path
from http.server import ThreadingHTTPServer,SimpleHTTPRequestHandler
from threading import Thread
from playwright.sync_api import sync_playwright
baseline='--before' in sys.argv
movie='--movie' in sys.argv
out=Path('build/before' if baseline else 'build/after')
out.mkdir(exist_ok=True,parents=True)
root='build/baseline/www' if baseline else 'www'
server=ThreadingHTTPServer(('127.0.0.1',0),partial(SimpleHTTPRequestHandler,directory=root))
Thread(target=server.serve_forever,daemon=True).start()
errors=[]
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path=os.getenv('CHROMIUM'),args=['--enable-unsafe-swiftshader','--disable-dev-shm-usage'])
    page=browser.new_page(viewport=dict(width=960 if movie else 1280,height=540 if movie else 720))
    page.on('pageerror',lambda e: errors.append(str(e)))
    page.on('console',lambda m:errors.append(m.text) if m.type=='error' else None)
    page.add_init_script("""let queue=[],clock=10000;window.requestAnimationFrame=f=>queue.push(f);
    window.step=()=>{clock+=1000/12;let q=queue;queue=[];q.forEach(f=>f(clock))}
    localStorage.setItem('look-v1',JSON.stringify({sex:0,cut:8,hair:2,eye:3,top:2,color:0,mood:2,shoe:7}));
    localStorage.setItem('graphics-v1','high')""")
    page.goto(f"http://127.0.0.1:{server.server_port}/")
    session=page.context.new_cdp_session(page)
    def click(*args):
        for k in args:
            page.evaluate("k=>document.querySelector('[data-do=\"'+k+'\"]').click()",k)
        page.wait_for_function("document.querySelector('#view').dataset.ready==='1'",polling=80,timeout=45000)
    def capture(name):
        data=session.send('Page.captureScreenshot',dict(format='jpeg',quality=97,fromSurface=True))
        (out/(name+'.jpg')).write_bytes(base64.b64decode(data['data']))
        if errors: raise RuntimeError(str(errors)[:2000])
    click()
    if movie:
        actions={0:['tab:1'],14:['tab:4'],26:['left','left'],41:['left','left'],52:['right','right','right','right'],
                 77:['tab:2','cut:1'],87:['right','right','right'],100:['tab:4','style:2'],
                 115:['tab:0','sex:1','eye:4','tab:2','cut:15','hair:1','tab:1','facePage:1','beard:2'],
                 138:['tab:4','style:0','top:0','color:6'],163:['right']}
        for i in range(178):
            if i in actions:click(*actions[i])
            page.evaluate('step()')
            capture('%04d'%i)
    else:
        def snap(name,*keys):
            click(*keys)
            for i in range(6):page.evaluate('step()')
            capture(name)
        snap('face','tab:1')
        snap('hood','tab:4')
        snap('side','left','left')
        snap('back','left','left')
        snap('shoe','style:2')
        snap('sweater','style:0','top:0','color:6')
        snap('hair','tab:2','cut:1')
        snap('man','tab:0','sex:1','eye:4','tab:2','cut:15','hair:1','tab:1','facePage:1','beard:2')
        snap('jacket','tab:4','top:2','color:1')
        snap('shirt','top:3','color:2')
    browser.close()
    assert not errors,errors
    print('OK')

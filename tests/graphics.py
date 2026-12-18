"""Mobile viewport and rendering-profile regression test, using software WebGL."""
from functools import partial
from http.server import ThreadingHTTPServer,SimpleHTTPRequestHandler
import os
from pathlib import Path
from threading import Thread
from playwright.sync_api import sync_playwright
server=ThreadingHTTPServer(('127.0.0.1',0),partial(SimpleHTTPRequestHandler,directory='www'))
Thread(target=server.serve_forever,daemon=True).start()
errors=[]
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path=os.getenv('CHROMIUM'),args=['--enable-unsafe-swiftshader','--disable-dev-shm-usage'])
    page=browser.new_page(viewport=dict(width=800,height=360), device_scale_factor=2.5,has_touch=True,is_mobile=True)
    page.on('pageerror',lambda e: errors.append(str(e)))
    page.on('console',lambda m:errors.append(m.text) if m.type=='error' else None)
    page.add_init_script("""let queue=[],clock=10000;window.requestAnimationFrame=f=>queue.push(f);
    window.step=()=>{clock+=1000/25;let q=queue;queue=[];q.forEach(f=>f(clock))}""")
    page.goto(f"http://127.0.0.1:{server.server_port}/")
    def ready():
        page.wait_for_function("document.querySelector('#view').dataset.ready==='1'",polling=80,timeout=45000)
    def click(k):
        page.evaluate("k=>document.querySelector('[data-do=\"'+k+'\"]').click()",k)
        ready()
    ready()
    click('graphics')
    assert page.get_attribute('.quality .on','data-do')=='quality:medium'
    sizes=[]
    for name in ['medium','low','high','medium']:
        click('quality:'+name)
        page.evaluate('step()')
        size=page.evaluate("()=>[view.width,view.height]")
        sizes.append(size)
        assert page.evaluate('document.querySelector(".quality").scrollHeight<=document.querySelector(".quality").clientHeight+1')
        page.screenshot(path=f'build/quality-{name}.png',scale='css')
        print(name,size,flush=True)
    assert sizes[1][0]<sizes[0][0]<sizes[2][0]
    click('quality:low')
    click('done')
    click('tab:2')
    click('cut:8')
    page.reload()
    ready()
    click('graphics')
    assert page.get_attribute('.quality .on','data-do')=='quality:low'
    assert page.evaluate("JSON.parse(localStorage.getItem('look-v1')).cut===8")
    page.evaluate('step()')
    browser.close()
    assert not errors,errors
    print('OK')

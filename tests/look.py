"""Run from the root of the project. Set CHROMIUM to a system executable if needed."""
from functools import partial
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
import os
from pathlib import Path
from threading import Thread
from playwright.sync_api import sync_playwright

shots = Path("build/screens")
shots.mkdir(parents=True, exist_ok=True)
server = ThreadingHTTPServer(("127.0.0.1", 0), partial(SimpleHTTPRequestHandler, directory="www"))
Thread(target=server.serve_forever, daemon=True).start()
errors = []
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.getenv("CHROMIUM"),
                                 args=["--enable-unsafe-swiftshader", "--disable-dev-shm-usage"])
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)
    page.on('console',lambda m:print(m.text[:1800],flush=True) if m.type in ('warning','error') else None)
    page.on('pageerror',lambda m:print('ERROR',m,flush=True))
    page.add_init_script("""let queue=[],clock=10000;window.requestAnimationFrame=f=>queue.push(f);
    window.step=(t,n=1)=>{for(let i=0;i<n;i++){clock+=100;t!==null&&(clock=t*1000);let q=queue;queue=[];q.forEach(f=>f(clock))}}
    """)
    page.goto(f"http://127.0.0.1:{server.server_port}/")
    def ready():
        page.wait_for_function("document.querySelector('#view').dataset.ready==='1'",polling=75,timeout=30000)
    ready()
    def click(*args):
        for k in args:
            page.evaluate("k=>document.querySelector('[data-do=\"'+k+'\"]').click()",k)
        ready()
    def snap(k,n=4):
        page.evaluate("n=>step(null,n)",n)
        print(k,page.evaluate("document.querySelector('.fields')?.scrollHeight-document.querySelector('.fields')?.clientHeight"),flush=True)
        page.screenshot(path=str(shots/(k+'.png')))
    def slider(k,v):
        page.eval_on_selector(f'input[data-key="{k}"]',"""(e,v)=>{e.value=v;e.dispatchEvent(new Event('input'))}""",v)
        page.evaluate("step(null,1)")
        ready()

    def saved():
        return page.evaluate("JSON.parse(localStorage.getItem('look-v1'))")
    snap('studio',2)
    click('eye:3','tab:2','cut:1','hair:2')
    snap('woman-hair',6)
    click('cut:8','tab:4','top:2','color:6','tab:2','left','left','left','left')
    snap('braid-back',6)
    click('cut:14','hair:1','tab:4','top:8','color:1','style:3','chain:1','glasses:1','earrings:1','tab:1','facePage:1','makeup:2','tattoo:2','mood:2')
    snap('woman-detail',6)
    click('tab:4','style:0')
    snap('wardrobe',5)
    click('style:1','bottom:5','style:2','shoe:7')
    snap('shoes',5)
    click('style:3','watch:1','glasses:0','earrings:0','tab:1','makeup:0','tattoo:0','mood:1','tab:0','sex:1')
    click('eye:1','tab:2','cut:15','tab:1','beard:2')
    snap('man-detail',6)
    click('tab:4','style:3','hat:1','hatStyle:1')
    snap('accessories',6)
    click('hat:0','style:0','top:6','color:6','tab:3')
    slider('shoulders',85)
    slider('waist',40)
    slider('hips',55)
    slider('muscle',87)
    snap('body',4)
    state=saved()
    assert state['shoulders']==85 and state['top']==6 and state['cut']==15
    page.reload()
    ready()
    assert state==saved()
    assert page.input_value('#name')=='Марк'
    click('tab:3')
    assert page.input_value('input[data-key=hips]')=='55'
    click('tab:4','style:0')
    assert page.locator('[data-do="top:6"]').evaluate("e=>e.classList.contains('on')")
    click('start')
    assert page.inner_text('.summary h1')=='Марк'
    click('edit')
    for w,h in [(640,360),(800,360),(1024,768)]:
        page.set_viewport_size(dict(width=w,height=h))
        for k in ['tab:0','tab:1','facePage:1','tab:2','tab:3','tab:4','style:1','style:2','style:3','hat:1','hat:0']:
            click(k)
            overflow=page.evaluate("""()=>{let e=document.querySelector('.fields');return [e.scrollWidth-e.clientWidth,e.scrollHeight-e.clientHeight,document.querySelector('.go').getBoundingClientRect().bottom>innerHeight]}""")
            assert overflow[0]<=1 and not overflow[2],(w,k,overflow)
            if overflow[1]>1:print('vertical scroll',w,k,overflow)
    click('random')
    page.evaluate('step(null,2)')
    browser.close()
    assert not errors,errors
    print('OK')

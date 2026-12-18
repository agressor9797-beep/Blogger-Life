from pathlib import Path
from playwright.sync_api import sync_playwright

root = Path("www").resolve()
errors = []
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium", args=["--enable-unsafe-swiftshader"])
    page = browser.new_page(viewport={"width": 1280, "height": 576}, has_touch=True)
    page.route("https://studio.test/**", lambda route: route.fulfill(path=root / route.request.url.split("/")[-1]))
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("console", lambda m: errors.append(m.text) if m.type=="error" else None)
    def click(action):
        page.locator(f'[data-do="{action}"]').evaluate("e=>e.click()")
    def ready():
        page.wait_for_selector('#view[data-ready="1"]', timeout=15000)
    page.add_init_script("""let queue=[],clock=10000;window.requestAnimationFrame=f=>queue.push(f);window.step=()=>{clock+=120;queue.splice(0).forEach(f=>f(clock))}""")
    Path("build").mkdir(exist_ok=True)

    page.add_init_script("""if(!localStorage.getItem('look-v1'))localStorage.setItem('look-v1',JSON.stringify({height:88,weight:16,muscle:0,shoulders:50,waist:3,hips:0,mood:2}))""")
    page.goto("https://studio.test/index.html")
    ready()
    click("midnight:1")
    ready()
    click("tab:2")
    def set_value(key, value):
        page.locator(f'input[data-key="{key}"]').evaluate(
            "(e,v)=>{e.value=v;e.dispatchEvent(new Event('input',{bubbles:true}))}",value)
    def snap(name):
        page.evaluate('step()')
        ready()
        page.evaluate("for(let i=0;i<5;i++)step()")
        page.screenshot(path=f"build/locks-{name}.png")
        assert not errors, errors
    snap("plain")
    click("tips:7")
    for key,value in dict(ombre=75,lockLength=95,lockDensity=88,lockVolume=85,roots=65).items():
        set_value(key,value)
    snap("violet")
    page.reload()
    ready()
    click("tab:2")
    saved=page.evaluate("JSON.parse(localStorage.getItem('look-v1'))")
    assert [saved[k] for k in ['tips','ombre','lockLength','lockDensity','lockVolume','roots']]==[7,75,95,88,85,65]
    click("tips:3")
    set_value("lockLength",5)
    set_value("lockVolume",10)
    set_value("lockDensity",25)
    snap("copper")
    browser.close()

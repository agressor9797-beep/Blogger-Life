from pathlib import Path
from playwright.sync_api import sync_playwright

root = Path("www").resolve()
errors = []
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium", args=["--enable-unsafe-swiftshader"])
    page = browser.new_page(viewport={"width": 800, "height": 360}, has_touch=True)
    page.route("https://studio.test/**", lambda route: route.fulfill(path=root / route.request.url.split("/")[-1]))
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("console", lambda m: errors.append(m.text) if m.type=="error" else None)
    def click(action):
        page.locator(f'[data-do="{action}"]').evaluate("e=>e.click()")
    def ready():
        page.wait_for_selector('#view[data-ready="1"]', timeout=15000)
    page.add_init_script("""let queue=[],clock=10000;window.requestAnimationFrame=f=>queue.push(f);window.step=()=>{clock+=50;queue.splice(0).forEach(f=>f(clock))}""")
    Path("build").mkdir(exist_ok=True)
    page.add_init_script("""localStorage.setItem('look-v1',JSON.stringify({height:88,weight:16,muscle:0,shoulders:50,waist:3,hips:0,mood:0}))""")
    page.goto("https://studio.test/index.html")
    ready()
    click("midnight:1")
    ready()
    click("tab:1")
    frames = Path('build/expression')
    frames.mkdir(exist_ok=True)
    page.evaluate("for(let i=0;i<10;i++)step()")
    for frame in range(80):
        page.evaluate("step()")
        page.screenshot(path=str(frames/f'{frame:03}.png'),clip=dict(x=74,y=0,width=320,height=360))
        assert not errors, errors
    browser.close()

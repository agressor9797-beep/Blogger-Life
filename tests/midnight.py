from pathlib import Path
from playwright.sync_api import sync_playwright

root = Path("www").resolve()
errors = []
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium", args=["--enable-unsafe-swiftshader"])
    page = browser.new_page(viewport={"width": 844, "height": 390}, has_touch=True)
    page.route("https://studio.test/**", lambda route: route.fulfill(path=root / route.request.url.split("/")[-1]))
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("console", lambda m: errors.append(m.text) if m.type=="error" else None)
    def click(action):
        page.locator(f'[data-do="{action}"]').evaluate("e=>e.click()")
    def ready():
        page.wait_for_selector('#view[data-ready="1"]', timeout=15000)
    page.add_init_script("""let queue=[],clock=10000;window.requestAnimationFrame=f=>queue.push(f);window.step=()=>{clock+=120;queue.splice(0).forEach(f=>f(clock))}""")
    Path("build").mkdir(exist_ok=True)
    page.goto("https://studio.test/index.html")
    ready()
    click("portraitMode:1")
    ready()
    click("portraitMode:0")
    ready()
    click("midnight:1")
    ready()
    def snap(name):
        page.evaluate("for(let i=0;i<6;i++)step()")
        page.screenshot(path=f"build/night-{name}.png")
        assert not errors,errors
    snap("full")
    click("tab:1")
    snap("face")
    click("tab:4")
    snap("front")
    click("right")
    snap("turn")
    page.reload()
    ready()
    assert page.evaluate("JSON.parse(localStorage.getItem('look-v1')).midnight")==1
    assert page.evaluate("JSON.parse(localStorage.getItem('look-v1')).portraitMode")==1
    click("tab:4")
    click("top:1")
    ready()
    assert page.evaluate("JSON.parse(localStorage.getItem('look-v1')).midnight")==0
    snap("shirt")
    browser.close()

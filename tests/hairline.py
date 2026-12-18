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
    import sys
    page.add_init_script("""localStorage.setItem('look-v1',JSON.stringify({height:88,weight:16,muscle:0,shoulders:50,waist:3,hips:0,mood:2}))""")
    page.goto("https://studio.test/index.html")
    ready()
    click("midnight:1")
    ready()
    def snap(label):
        page.evaluate("for(let i=0;i<5;i++)step()")
        page.screenshot(path=f"build/{sys.argv[1]}-{label}.png")
        assert not errors, errors
    click("tab:1")
    snap("front")
    click("right")
    snap("turn")
    click("tab:2")
    snap("style")
    click("right")
    click("right")
    snap("profile")
    click("right")
    click("right")
    snap("back")
    click("tab:3")
    snap("body")
    click("tab:2")
    click("hair:4")
    ready()
    click("tab:1")
    page.evaluate("for(let i=0;i<15;i++)step()")
    snap("blond")
    click("right")
    snap("blond-turn")
    browser.close()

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
    for sex,amount in [(0,0),(0,100),(1,70)]:
        page.add_init_script(f"localStorage.setItem('look-v1',JSON.stringify({{sex:{sex},cut:1,hair:0,top:1,color:5,bottom:2,trousers:4,shoe:0,eye:0}}))" if amount==0 else "")
        page.goto("https://studio.test/index.html")
        ready()
        if sex:
            click("sex:1")
            ready()
        page.locator('[data-key="stylize"]').evaluate("(e,v)=>{e.value=v;e.dispatchEvent(new Event('input'))}",amount)
        page.evaluate("step()")
        ready()
        assert page.evaluate("JSON.parse(localStorage.getItem('look-v1')).stylize")==amount
        for tab in (0,1):
            click(f"tab:{tab}")
            page.evaluate("for(let i=0;i<5;i++)step()")
            page.screenshot(path=f"build/style-{amount}-{tab}.png")
            assert not errors,errors
    browser.close()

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
    page = browser.new_page(viewport={"width": 960, "height": 540})
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)
    page.goto(f"http://127.0.0.1:{server.server_port}/")
    page.wait_for_selector(".panel",timeout=60000)

    def click(key):
        page.locator(f'[data-do="{key}"]').dispatch_event('click')

    def snap(key):
        page.wait_for_timeout(1200)
        page.screenshot(path=str(shots / (key+".png")),timeout=60000)

    click("tab:1")
    page.eval_on_selector('input[data-key=nose]',"e=>{e.value=60;e.dispatchEvent(new Event('input'))}")
    click("tab:0")
    click("sex:1")
    click("eye:4")
    click("tab:4")
    click("color:1")
    click("extra:+")
    click("tab:1")
    snap("headset")
    click("tab:0")
    click("start")
    assert page.inner_text(".summary h1") == "Марк"
    click("edit")
    page.reload()
    page.wait_for_selector(".panel",timeout=60000)
    assert page.input_value("#name") == "Марк"
    assert page.evaluate("JSON.parse(localStorage.getItem('look-v1')).nose") == 60
    click("sex:0")
    click("tab:2")
    click("cut:+")
    click("tab:3")
    click("tab:4")
    click("top:+")
    click("bottom:+")
    click("right")
    snap("outfit")
    click("random")
    click("reset")
    page.wait_for_timeout(500)
    browser.close()
server.shutdown()
assert not errors, errors
print("OK — both characters, appearance, clothing, camera, save and reload")

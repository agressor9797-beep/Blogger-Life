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
    import base64,subprocess
    subprocess.run(['node_modules/.bin/esbuild','tools/catalog.js','--bundle','--outfile=build/thumbnails.js'],check=True)
    page.route("**/index.html",lambda route:route.fulfill(body="<!doctype html><title>Catalog</title>",content_type="text/html"))
    page.goto(f"http://127.0.0.1:{server.server_port}/index.html")
    page.add_script_tag(path="build/thumbnails.js")
    img=page.evaluate("renderCatalog()")
    Path("www/catalog.webp").write_bytes(base64.b64decode(img.split(",")[1]))
    browser.close()
    assert not errors,errors

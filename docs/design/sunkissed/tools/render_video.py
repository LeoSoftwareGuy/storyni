"""Render the film to an MP4, frame by frame, from the same renderFrame(T) the prototype uses.

Usage (from the project root):
  pip install playwright && playwright install chromium     # once
  python3 tools/render_video.py 18 "Sunkissed 18 photos.mp4"  # photo count: 5, 12, 18 or 30

Needs ffmpeg on PATH. Renders 540x960 at 30 fps and scales to 1080x1920.
"""
import base64, functools, http.server, os, subprocess, sys, tempfile, threading
from playwright.sync_api import sync_playwright

N = int(sys.argv[1]) if len(sys.argv) > 1 else 18
OUT = sys.argv[2] if len(sys.argv) > 2 else f"Sunkissed {N} photos.mp4"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FPS = 30

handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=ROOT)
handler.log_message = lambda *a: None
srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
threading.Thread(target=srv.serve_forever, daemon=True).start()
url = f"http://127.0.0.1:{srv.server_address[1]}/prototype/render.html"

with tempfile.TemporaryDirectory() as tmp, sync_playwright() as pw:
    page = pw.chromium.launch().new_page()
    page.goto(url)
    page.wait_for_function("() => window.R && window.R.ready", timeout=30000)
    n_frames = int(page.evaluate(f"() => R.total({N})") * FPS)
    for i in range(0, n_frames, 15):
        urls = page.evaluate(f"() => {{ const o = []; for (let k = {i}; k < Math.min({n_frames}, {i} + 15); k++) o.push(R.frame({N}, k / {FPS})); return o; }}")
        for k, u in enumerate(urls):
            open(f"{tmp}/f{i + k:05d}.jpg", "wb").write(base64.b64decode(u.split(",")[1]))
        print(f"\r{min(n_frames, i + 15)}/{n_frames}", end="", flush=True)
    print()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(FPS), "-i", f"{tmp}/f%05d.jpg",
                    "-vf", "scale=1080:1920:flags=lanczos", "-c:v", "libx264", "-preset", "veryfast", "-crf", "24",
                    "-pix_fmt", "yuv420p", "-movflags", "+faststart", OUT], check=True)
srv.shutdown()
print("wrote", OUT)

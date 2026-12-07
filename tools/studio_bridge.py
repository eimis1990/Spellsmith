#!/usr/bin/env python3
"""Local bridge between this repo and an open Roblox Studio place.

Usage:
    python3 tools/studio_bridge.py
then, in Studio (Edit mode), run one of:
    studio/export_scripts.luau   Studio -> src/   (POST /export: src/ becomes an exact mirror of Studio's scripts)
    studio/import_scripts.luau   src/ -> Studio   (GET /src: every script in src/, which the Luau side writes into the place)
Studio can also fetch any file under studio/ (GET /studio/<name>) to run it with loadstring. Stop with Ctrl+C.

The server listens on localhost only, and writes only .luau files inside src/.
"""
import json
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
SRC = REPO / "src"
STUDIO = REPO / "studio"
PORT = 34873


def mirror(files):
    """Write every {path, source} under SRC and remove stale .luau files. Returns (written, removed)."""
    targets = {}
    for item in files:
        target = (SRC / item["path"]).resolve()
        if SRC.resolve() not in target.parents or target.suffix != ".luau":
            raise ValueError(f"refusing to write {item['path']!r}")
        targets[target] = item["source"]
    for target, source in targets.items():
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(source, encoding="utf-8")
    stale = [p for p in SRC.rglob("*.luau") if p.resolve() not in targets]
    for path in stale:
        path.unlink()
    return len(targets), len(stale)


def source_files():
    return [{"path": p.relative_to(SRC).as_posix(), "source": p.read_text(encoding="utf-8")} for p in sorted(SRC.rglob("*.luau"))]


class Handler(BaseHTTPRequestHandler):
    def reply(self, status, payload, kind="application/json"):
        body = payload if isinstance(payload, bytes) else json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/src":
            files = source_files()
            print(f"sent {len(files)} scripts", flush=True)
            return self.reply(200, {"files": files})
        if self.path.startswith("/studio/"):
            target = (STUDIO / self.path[len("/studio/"):]).resolve()
            if STUDIO.resolve() in target.parents and target.is_file():
                print(f"sent {target.name}", flush=True)
                return self.reply(200, target.read_bytes(), "text/plain; charset=utf-8")
        self.reply(404, {"error": "not found"})

    def do_POST(self):
        try:
            body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
            written, removed = mirror(body["files"])
            status, reply = 200, {"written": written, "removed": removed}
        except (ValueError, KeyError, TypeError) as error:
            status, reply = 400, {"error": str(error)}
        print(reply, flush=True)
        self.reply(status, reply)

    def log_message(self, *args):  # keep the terminal quiet
        pass


if __name__ == "__main__":
    print(f"Studio bridge on http://127.0.0.1:{PORT} for {REPO}", flush=True)
    HTTPServer(("127.0.0.1", PORT), Handler).serve_forever()

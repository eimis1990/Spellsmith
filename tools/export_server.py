#!/usr/bin/env python3
"""Receives script sources from Roblox Studio and mirrors them into src/.

Usage:
    python3 tools/export_server.py
then run studio/export_scripts.luau inside Studio (Edit mode). Stop with Ctrl+C.

The server listens on localhost only and writes only inside src/. After each export it
deletes .luau files in src/ that Studio no longer has, so src/ is an exact mirror.
"""
import json
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "src"
PORT = 34873


def mirror(files):
    """Write every {path, source} under ROOT and remove stale .luau files. Returns (written, removed)."""
    targets = {}
    for item in files:
        target = (ROOT / item["path"]).resolve()
        if ROOT.resolve() not in target.parents or target.suffix != ".luau":
            raise ValueError(f"refusing to write {item['path']!r}")
        targets[target] = item["source"]
    for target, source in targets.items():
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(source, encoding="utf-8")
    stale = [p for p in ROOT.rglob("*.luau") if p.resolve() not in targets]
    for path in stale:
        path.unlink()
    return len(targets), len(stale)


class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        try:
            body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
            written, removed = mirror(body["files"])
            status, reply = 200, {"written": written, "removed": removed}
        except (ValueError, KeyError, TypeError) as error:
            status, reply = 400, {"error": str(error)}
        payload = json.dumps(reply).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)
        print(reply, flush=True)

    def log_message(self, *args):  # keep the terminal quiet
        pass


if __name__ == "__main__":
    print(f"Waiting for Studio exports on http://127.0.0.1:{PORT} -> {ROOT}", flush=True)
    HTTPServer(("127.0.0.1", PORT), Handler).serve_forever()

"""Minimal stdio MCP client for Roblox's StudioMCP program, for calling one tool from the shell.

    python studio_mcp.py <tool> '<json arguments>'
    python studio_mcp.py execute_luau --code-file build.luau --studio <id> [--dm Edit]

Text results print to stdout; images (screen captures) are saved in the current folder and their paths printed.
upload_all.py uses it for upload_image; it also works for any other Studio MCP tool.
"""
import base64
import json
import os
import subprocess
import sys
import time
from pathlib import Path

# the StudioMCP that Roblox Studio installed: inside the app on macOS, the newest version's on Windows
MAC = Path("/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP")
EXE = str(MAC if MAC.exists() else max(Path(os.environ.get("LOCALAPPDATA", "")).glob("Roblox/Versions/*/StudioMCP.exe"),
                                       key=lambda p: p.stat().st_mtime))
HERE = Path.cwd()


def call(tool, args, timeout=600):
    proc = subprocess.Popen([EXE], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)

    def send(msg):
        proc.stdin.write((json.dumps(msg) + "\n").encode("utf-8"))
        proc.stdin.flush()

    def recv(want_id):
        deadline = time.time() + timeout
        while time.time() < deadline:
            line = proc.stdout.readline()
            if not line:
                raise RuntimeError("StudioMCP closed the connection")
            try:
                msg = json.loads(line)
            except ValueError:
                continue
            if msg.get("id") == want_id:
                return msg
        raise TimeoutError(tool)

    try:
        send({"jsonrpc": "2.0", "id": 1, "method": "initialize",
              "params": {"protocolVersion": "2025-06-18", "capabilities": {},
                         "clientInfo": {"name": "spellsmith-shell", "version": "1"}}})
        recv(1)
        send({"jsonrpc": "2.0", "method": "notifications/initialized"})
        time.sleep(float(__import__("os").environ.get("STUDIO_MCP_WAIT", "4")))
        send({"jsonrpc": "2.0", "id": 2, "method": "tools/call", "params": {"name": tool, "arguments": args}})
        return recv(2)
    finally:
        try:
            proc.stdin.close()
        except OSError:
            pass
        proc.kill()


def main():
    argv = sys.argv[1:]
    tool = argv.pop(0)
    args = {}
    out_path = None
    if argv and not argv[0].startswith("--"):
        args = json.loads(argv.pop(0))
    while argv:
        flag = argv.pop(0)
        if flag == "--code-file":
            args["code"] = Path(argv.pop(0)).read_text(encoding="utf-8-sig")
        elif flag == "--studio":
            args["studio_id"] = argv.pop(0)
        elif flag == "--out":
            out_path = Path(argv.pop(0))
        elif flag == "--dm":
            args["datamodel_type"] = argv.pop(0)
        else:
            raise SystemExit(f"unknown flag {flag}")
    reply = call(tool, args)
    if "error" in reply:
        print("ERROR:", json.dumps(reply["error"], ensure_ascii=False))
        sys.exit(1)
    result = reply.get("result", {})
    for i, item in enumerate(result.get("content", [])):
        if item.get("type") == "text":
            if out_path:
                out_path.write_text(item["text"], encoding="utf-8")
                print(f"wrote {len(item['text'])} chars to {out_path}")
            else:
                print(item["text"])
        elif item.get("type") == "image":
            ext = "jpg" if "jpeg" in item.get("mimeType", "") else "png"
            out = HERE / f"capture_{int(time.time())}_{i}.{ext}"
            out.write_bytes(base64.b64decode(item["data"]))
            print("IMAGE:", out)
    if result.get("isError"):
        sys.exit(1)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()

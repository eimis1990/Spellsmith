"""Runs studio/check_casts.luau in the Client datamodel of a running Studio playtest, and performs the key presses and
clicks its checks ask for in the player's CheckInput attribute with the Studio MCP's user_keyboard_input and
user_mouse_input: "key B" (a press), "hold One 2.5" (a key held for that many seconds, at most 10), "click <path under
LocalPlayer.PlayerGui>", "clickat <x> <y>" and "moveto <x> <y>" (a click at, or the mouse moved to, a point on the
screen in viewport pixels). The tutorial and quick cast sections need this; other sections run through it too.

    python3 tools/run_checks.py <studio id> "<ONLY>"

<studio id> comes from the MCP's list_roblox_studios. <ONLY> is any selection check_casts accepts: the checks whose name
contains it ("tutorial:", "forge:", "hud:", "progression", "behavior", "mission", ...). The playtest must already be
running, with the save-off patch applied to the Studio copy of ProgressionService (AGENTS.md): the checks replace the
player's progress. Prints the checks' report; exits 0 when it says ALL PASS.
"""
import json
import os
import sys
import threading
import time
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO / "tools" / "ui_art"))
os.environ.setdefault("STUDIO_MCP_WAIT", "1")  # quick polls; studio_mcp.py waits 4 s by default
from studio_mcp import call  # noqa: E402

if len(sys.argv) != 3:
    raise SystemExit(__doc__)
studio, only = sys.argv[1], sys.argv[2]
source = (REPO / "studio" / "check_casts.luau").read_text(encoding="utf-8")
assert "local ONLY = nil" in source, "studio/check_casts.luau no longer has the ONLY line this tool sets"
code = source.replace("local ONLY = nil", "local ONLY = " + json.dumps(only, ensure_ascii=False), 1)
CLEAR = 'game.Players.LocalPlayer:SetAttribute("CheckInput", nil) return "ok"'


def text(reply):
    if "result" not in reply:
        return json.dumps(reply)
    return "".join(item.get("text", "") for item in reply["result"].get("content", []))


def client(tool, args, timeout=600):
    return text(call(tool, {"studio_id": studio, "datamodel_type": "Client", **args}, timeout))


result = {}
client("execute_luau", {"code": CLEAR})
checks = threading.Thread(target=lambda: result.update(text=client("execute_luau", {"code": code}, 1500)))
checks.start()
start = time.time()
while checks.is_alive():  # the MCP serves these while the checks' script waits for its input
    time.sleep(0.4)
    want = client("execute_luau", {"code": 'return game.Players.LocalPlayer:GetAttribute("CheckInput") or ""'}).strip()
    kind, _, arg = want.partition(" ")
    if kind == "key":
        done = client("user_keyboard_input", {"actions": [{"action": "keyPress", "key_code": arg}]})
    elif kind == "hold":
        key, _, seconds = arg.partition(" ")
        ms = min(10000, max(0, int(float(seconds or "1") * 1000)))
        done = client("user_keyboard_input", {"actions": [{"action": "keyDown", "key_code": key}, {"action": "wait", "wait_time_ms": ms},
                                                           {"action": "keyUp", "key_code": key}]})
    elif kind in ("clickat", "moveto"):
        x, y = (float(v) for v in arg.split())
        steps = [{"action": "moveTo", "x": x, "y": y}]
        if kind == "clickat":
            steps.append({"action": "mouseButtonClick", "mouse_button": "left"})
        done = client("user_mouse_input", {"actions": steps})
    elif kind == "click":
        done = client("user_mouse_input", {"actions": [{"action": "moveTo", "instance_path": "LocalPlayer.PlayerGui." + arg},
                                                        {"action": "mouseButtonClick", "mouse_button": "left"}]})
    else:
        continue  # nothing asked (or no playtest: the checks' own call reports that)
    print(f"[{time.time() - start:6.1f}s] {want} -> {done[:80]}", flush=True)
    client("execute_luau", {"code": CLEAR})
checks.join()
print(result.get("text"))
sys.exit(0 if "ALL PASS" in (result.get("text") or "") else 1)

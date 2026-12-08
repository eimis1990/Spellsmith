#!/usr/bin/env python3
"""Writes src/ into the open Studio place without the bridge (repo -> Studio), and checks the result.

    python3 tools/push_src.py <studio id>          (the id comes from the Studio MCP's list_roblox_studios)
    python3 tools/push_src.py <studio id> --check  (only compare the place with src/)

For when Studio's Assistant HTTP allowlist blocks tools/studio_bridge.py (AGENTS.md). It runs
studio/import_scripts.luau through the Studio MCP's execute_luau with the file list written into the code instead
of fetched over HTTP: every path, and the source of each script that differs from the place, a batch at a time.
Before and after, it runs studio/script_checksums.luau and compares the place with src/ like
tools/compare_scripts.py. Studio must be in Edit mode. Exits 0 when the place equals src/.
"""
import json
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO / "tools"))
sys.path.insert(0, str(REPO / "tools" / "ui_art"))
from compare_scripts import compare  # noqa: E402
from studio_bridge import source_files  # noqa: E402
from studio_mcp import call  # noqa: E402

BATCH = 150_000  # characters of source per call
FETCH = '''local response = HttpService:RequestAsync({ Url = "http://127.0.0.1:34873/src", Method = "GET" })
assert(response.Success, "bridge not reachable: " .. response.StatusCode)
local files = HttpService:JSONDecode(response.Body).files
'''


def run(studio, code):
    reply = call("execute_luau", {"studio_id": studio, "datamodel_type": "Edit", "code": code})
    result = reply.get("result", {})
    text = "".join(item.get("text", "") for item in result.get("content", []) if item.get("type") == "text")
    if "error" in reply or result.get("isError"):
        raise SystemExit(f"Studio refused: {reply.get('error') or text}")
    return text


def differences(studio):
    lines = [line for line in run(studio, (REPO / "studio/script_checksums.luau").read_text()).splitlines() if line.count("\t") == 2]
    return compare(lines)


def long_string(text):
    level = 1
    while "]" + "=" * level + "]" in text:
        level += 1
    return "[" + "=" * level + "[" + text + "]" + "=" * level + "]"


if __name__ == "__main__":
    studio = sys.argv[1]
    count, problems = differences(studio)
    if "--check" not in sys.argv and problems:
        changed = {p.split(": ", 1)[1] for p in problems if not p.startswith("only in the place")}
        importer = (REPO / "studio/import_scripts.luau").read_text()
        assert FETCH in importer, "studio/import_scripts.luau no longer fetches the way this tool expects"
        files = source_files()
        todo = [f for f in files if f["path"] in changed]
        while True:  # at least once, so scripts the repo no longer has are removed too
            batch, size = [], 0
            while todo and (not batch or size + len(todo[0]["source"]) <= BATCH):
                size += len(todo[0]["source"])
                batch.append(todo.pop(0)["path"])
            payload = json.dumps({"files": [f if f["path"] in batch else {"path": f["path"]} for f in files]})
            print(run(studio, importer.replace(FETCH, f"local files = HttpService:JSONDecode({long_string(payload)}).files\n")),
                  f"({len(batch)} sent)", flush=True)
            if not todo:
                break
        count, problems = differences(studio)
    for problem in problems:
        print(problem)
    print(f"{count} scripts in the place; {len(problems)} difference(s)")
    sys.exit(1 if problems else 0)

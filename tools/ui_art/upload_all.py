"""Uploads every image in out/manifest.json that has no id yet to Roblox through the Studio MCP upload_image tool,
writing the asset ids to out/ids.json. Run from assets/ui/ (git-ignored working folder), e.g. `cd assets/ui; python ../../tools/ui_art/upload_all.py`.
Studio must be open with the MCP server on, and out/ served on localhost first:
    cd assets/ui/out; python -m http.server 34880 --bind 127.0.0.1
Pass the Studio instance id (from the list_roblox_studios tool) as the first argument."""
import json, subprocess, sys
from pathlib import Path
ids_path = Path("out/ids.json")
ids = json.loads(ids_path.read_text()) if ids_path.exists() else {"rune_fire": "rbxassetid://139232379951415"}
manifest = json.load(open("out/manifest.json"))
todo = [n for n in sorted(manifest) if n not in ids]
STUDIO = sys.argv[1]
for i in range(0, len(todo), 10):
    batch = todo[i:i + 10]
    urls = [f"http://127.0.0.1:34880/{n}.png" for n in batch]
    out = subprocess.run([sys.executable, str(Path(__file__).with_name("studio_mcp.py")), "upload_image", json.dumps({"studio_id": STUDIO, "imagePaths": urls})],
                         capture_output=True, text=True, timeout=900)
    line = out.stdout.strip().splitlines()[-1] if out.stdout.strip() else ""
    try:
        res = json.loads(line)
    except ValueError:
        print("batch failed:", out.stdout[-400:], out.stderr[-400:]); continue
    for n, u in zip(batch, urls):
        if res.get(u, "").startswith("rbxassetid://"):
            ids[n] = res[u]
        else:
            print("no id for", n, res.get(u))
    ids_path.write_text(json.dumps(ids, indent=1))
    print(f"{len(ids)}/{len(manifest)}", flush=True)

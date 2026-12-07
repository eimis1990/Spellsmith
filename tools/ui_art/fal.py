"""Small fal.ai client for the Spellsmith GUI art. Reads the key from the FAL_KEY environment variable.

    from fal import run, data_uri, download
    result = run("fal-ai/nano-banana-pro/edit", {"prompt": "...", "image_urls": [data_uri("crop.png")]})
"""
import base64
import json
import mimetypes
import os
import sys
import time
from pathlib import Path

import requests

KEY = os.environ.get("FAL_KEY")
HEAD = {"Authorization": f"Key {KEY}", "Content-Type": "application/json"}
LOG = Path("fal_log.jsonl")  # in the working folder, assets/ui/


def data_uri(path):
    path = Path(path)
    mime = mimetypes.guess_type(path.name)[0] or "image/png"
    return f"data:{mime};base64," + base64.b64encode(path.read_bytes()).decode()


def run(model, args, timeout=600):
    """Queue a request and wait for its result."""
    r = requests.post(f"https://queue.fal.run/{model}", headers=HEAD, json=args, timeout=60)
    if r.status_code >= 400:
        raise RuntimeError(f"{model} submit {r.status_code}: {r.text[:500]}")
    sub = r.json()
    status_url, response_url = sub["status_url"], sub["response_url"]
    deadline = time.time() + timeout
    while time.time() < deadline:
        s = requests.get(status_url, headers=HEAD, timeout=60).json()
        if s.get("status") == "COMPLETED":
            break
        time.sleep(1.5)
    else:
        raise TimeoutError(model)
    out = requests.get(response_url, headers=HEAD, timeout=120)
    if out.status_code >= 400:
        raise RuntimeError(f"{model} result {out.status_code}: {out.text[:800]}")
    result = out.json()
    with LOG.open("a", encoding="utf-8") as f:
        safe = {k: (v if not (isinstance(v, str) and v.startswith("data:")) else "<data>") for k, v in args.items()}
        safe.pop("image_urls", None)
        f.write(json.dumps({"t": time.time(), "model": model, "args": safe}) + "\n")
    return result


def download(url, path):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    data = requests.get(url, timeout=120).content
    path.write_bytes(data)
    return path


if __name__ == "__main__":
    # probe: python fal.py model1 model2 ... -> prints whether each endpoint exists (422 = exists, wrong input)
    for model in sys.argv[1:]:
        r = requests.post(f"https://fal.run/{model}", headers=HEAD, json={}, timeout=60)
        print(model, r.status_code, r.text[:160].replace("\n", " "))

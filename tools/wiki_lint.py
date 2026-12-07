#!/usr/bin/env python3
"""Checks that the wiki is internally consistent. Exits 1 if anything is wrong.

Run from the repo root:  python3 tools/wiki_lint.py

Checks: every page has the required frontmatter, every [[wikilink]] points at a page that
exists, page names are unique, every page is listed in wiki/index.md, and every log entry
heading has the expected shape.
"""
import re
import sys
from pathlib import Path

WIKI = Path(__file__).resolve().parent.parent / "wiki"
REQUIRED = ("type", "tags", "aliases", "updated")
LINK = re.compile(r"\[\[([^\]|#]+)(?:#[^\]|]*)?(?:\\?\|[^\]]*)?\]\]")
LOG_HEADING = re.compile(r"^## \[\d{4}-\d{2}-\d{2}\] (build|change|decision|ingest|lint) \| .+")


def links(text):
    return {target.rstrip("\\").strip() for target in LINK.findall(text)}


def lint(wiki=WIKI):
    problems = []
    pages = {}
    for path in sorted(wiki.rglob("*.md")):
        if path.stem in pages:
            problems.append(f"{path.relative_to(wiki)}: same name as {pages[path.stem].relative_to(wiki)}")
        pages[path.stem] = path

    if "index" not in pages:
        return ["index.md is missing"]
    indexed = links(pages["index"].read_text(encoding="utf-8"))

    for name, path in pages.items():
        rel = path.relative_to(wiki)
        text = path.read_text(encoding="utf-8")
        front = re.match(r"---\n(.*?)\n---\n", text, re.S)
        if not front:
            problems.append(f"{rel}: missing frontmatter")
        else:
            for key in REQUIRED:
                if not re.search(rf"^{key}:", front.group(1), re.M):
                    problems.append(f"{rel}: frontmatter lacks '{key}'")
        for target in sorted(links(text)):
            if target not in pages:
                problems.append(f"{rel}: broken link [[{target}]]")
        if name != "index" and name not in indexed:
            problems.append(f"{rel}: not listed in index.md")

    if "log" in pages:
        for line in pages["log"].read_text(encoding="utf-8").splitlines():
            if line.startswith("## ") and not LOG_HEADING.match(line):
                problems.append(f"log.md: bad entry heading: {line}")
    return problems


if __name__ == "__main__":
    found = lint()
    for problem in found:
        print(problem)
    print(f"wiki lint: {len(found)} problem(s)")
    sys.exit(1 if found else 0)

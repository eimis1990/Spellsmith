#!/usr/bin/env python3
"""Compares the place's scripts with src/ by checksum, without HTTP.

Usage:
    1. Run studio/script_checksums.luau in Studio and save its output to a file.
    2. python3 tools/compare_scripts.py <that file>
Exits 0 when every script in the place equals its file in src/ and nothing is missing on either side.
"""
import sys
from pathlib import Path

SRC = Path(__file__).resolve().parent.parent / "src"


def fnv(data):
    h = 2166136261
    for byte in data:
        h = ((h ^ byte) * 16777619) % 2**32
    return h


def compare(lines):
    studio = {}
    for line in lines:
        if line.strip():
            path, size, checksum = line.rstrip("\n").split("\t")
            studio[path] = (int(size), checksum)
    repo = {}
    for f in sorted(SRC.rglob("*.luau")):
        data = f.read_bytes()
        repo[f.relative_to(SRC).as_posix()] = (len(data), "%08x" % fnv(data))
    problems = [f"different: {p}" for p in studio if p in repo and repo[p] != studio[p]]
    problems += [f"only in the place: {p}" for p in studio if p not in repo]
    problems += [f"only in src: {p}" for p in repo if p not in studio]
    return len(studio), problems


if __name__ == "__main__":
    assert fnv(b"a") == 0xE40C292C  # FNV-1a reference value: the Luau side must give the same
    count, found = compare(open(sys.argv[1], encoding="utf-8"))
    for problem in found:
        print(problem)
    print(f"{count} scripts in the place; {len(found)} difference(s)")
    sys.exit(1 if found else 0)

#!/usr/bin/env python3
"""Copy the shared files into every addon that uses them (run before testing or releasing).

shared/ holds one copy of code and data several addons need. Each addon ships its own copy,
so they stay independent; this keeps those copies identical. tests check they match.
"""
import shutil, sys, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
USERS = {
    "Biomes.lua": ["BattleShoutReminder", "WhatBiome"],
    "BiomeText.lua": ["BattleShoutReminder", "WhatBiome"],
}

def main(check=False):
    bad = []
    for name, addons in USERS.items():
        src = ROOT / "shared" / name
        for a in addons:
            dst = ROOT / a / name
            if not (ROOT / a).is_dir():
                continue
            if check:
                if not dst.exists() or dst.read_bytes() != src.read_bytes():
                    bad.append(f"{a}/{name}")
            else:
                shutil.copyfile(src, dst)
    if check and bad:
        print("out of date (run tools/sync_shared.py):", ", ".join(bad))
        return 1
    return 0

if __name__ == "__main__":
    sys.exit(main(check="--check" in sys.argv))

#!/usr/bin/env python3
"""Copy the shared files into every addon that uses them (run before testing or releasing).

shared/ holds one copy of code and data several addons need. Each addon ships its own copy,
so they stay independent; this keeps those copies identical. tests check they match.

Rule: a change to the biome files goes out in Buff Notice and What Biome together.
--check also fails when a shared file has changed since an addon's current version was
released, so one addon can't ship new biome data while the other keeps the old.
"""
import re, shutil, subprocess, sys, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
USERS = {
    "Biomes.lua": ["BattleShoutReminder", "WhatBiome"],
    "BiomeText.lua": ["BattleShoutReminder", "WhatBiome"],
}

def toc_version(addon):
    toc = ROOT / addon / f"{addon}.toc"
    m = re.search(r"^## Version:\s*(\S+)", toc.read_text(encoding="utf-8"), re.M)
    return m.group(1) if m else None

def released_copy(addon, name, version):
    """The file as shipped in <addon>-v<version>, b"" if it wasn't there, None if that tag doesn't exist."""
    tag = f"{addon}-v{version}"
    if subprocess.run(["git", "rev-parse", "-q", "--verify", f"refs/tags/{tag}"], cwd=ROOT,
                      capture_output=True).returncode != 0:
        return None
    r = subprocess.run(["git", "show", f"{tag}:{addon}/{name}"], cwd=ROOT, capture_output=True)
    return r.stdout if r.returncode == 0 else b""

def main(check=False):
    bad, stale = [], {}
    for name, addons in USERS.items():
        src = ROOT / "shared" / name
        for a in addons:
            dst = ROOT / a / name
            if not (ROOT / a).is_dir():
                continue
            if check:
                if not dst.exists() or dst.read_bytes() != src.read_bytes():
                    bad.append(f"{a}/{name}")
                    continue
                version = toc_version(a)
                shipped = released_copy(a, name, version) if version else None
                if shipped is not None and shipped != src.read_bytes():
                    stale.setdefault(f"{a} {version}", []).append(name)
            else:
                shutil.copyfile(src, dst)
    if check and bad:
        print("out of date (run tools/sync_shared.py):", ", ".join(bad))
    if check and stale:
        for who, names in stale.items():
            print(f"{who} is already released, but {', '.join(names)} changed since: "
                  "give it a new version so the change ships in every addon that uses it")
    return 1 if check and (bad or stale) else 0

if __name__ == "__main__":
    sys.exit(main(check="--check" in sys.argv))

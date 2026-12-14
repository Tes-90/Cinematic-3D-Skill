#!/usr/bin/env python3
"""Start a walkable scene, a Metal film, or both in a new directory."""
import argparse
from pathlib import Path
import shutil
import tempfile

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
EXCLUDE = shutil.ignore_patterns("dist", "node_modules", "build", ".DS_Store", "__pycache__", "*.pyc")
PRESETS = {
    "dry": {"WETNESS": 0, "FLOOR_REFLECT": 0, "POOL": 0},
    "wet": {"POOL": 0},
    "mixed": {"POOL": 1},
    "water": {"POOL": 1, "WETNESS": 0, "FLOOR_REFLECT": 0,
              "POOL_WIDTH": 6.54, "POOL_LENGTH": 7.40, "POOL_Z": -1.20, "POOL_Y": .086},
}

def create(path, mode, surface):
    native = path / ("src" if mode == "film" else "native")
    if mode in ("web", "both"):
        shutil.copytree(ASSETS / "project", path, ignore=EXCLUDE)
    if mode == "film":
        shutil.copytree(ASSETS / "film", path, ignore=EXCLUDE)
        for name in ("scene.hpp", "lens.hpp", "surface.h", "reflection.h"):
            shutil.copy2(ASSETS / "project" / "native" / name, native / name)
    if mode == "both":
        # One static scene, one material table, one set of camera types.
        shutil.copy2(ASSETS / "film" / "render.py", path / "render.py")
        for item in (ASSETS / "film" / "src").iterdir():
            if item.is_file() and item.name != "shots.hpp" and item.suffix in (".hpp", ".mm", ".metal"):
                if (native / item.name).exists():
                    raise FileExistsError(item.name)
                shutil.copy2(item, native)
        shutil.copy2(ASSETS / "dual" / "shots.hpp", native / "shots.hpp")
    for notice in ("LICENSE", "CREDITS.md"):
        shutil.copy2(ROOT / notice, path / notice)
    options = dict(PRESETS[surface])
    if mode == "film" and surface in ("mixed", "water"):
        # The orrery needs a wider forecourt than the observation cabin.
        options.update(POOL_WIDTH=5.9 if surface == "mixed" else 35.0,
                       POOL_LENGTH=3.90 if surface == "mixed" else 35.0,
                       POOL_Z=-3.31 if surface == "mixed" else 0.0)
    cfg = native / "reflection.h"
    header = []
    for line in cfg.read_text(encoding="utf-8").splitlines():
        if line.startswith("#define CINE_"):
            _, name, value = line.split()
            line = f"#define {name} {options.pop(name[5:], value)}"
        header.append(line)
    if options:
        raise ValueError(f"Unknown reflection settings: {sorted(options)}")
    cfg.write_text("\n".join(header) + "\n", encoding="utf-8")

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    parser.add_argument("--mode", choices=["web", "film", "both"], default="web",
                        help="web is the default; both shares native/bay.hpp")
    parser.add_argument("--surface", choices=PRESETS, default="wet",
                        help="initial surface preset, editable in reflection.h")
    args = parser.parse_args()
    dst = args.destination.expanduser()
    if dst.is_symlink():
        parser.error("Destination cannot be a symbolic link")
    dst = dst.resolve()
    if dst.exists() or ROOT == dst or ROOT in dst.parents:
        parser.error("Choose a new path outside the installed skill")
    dst.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dst.parent) as tmp:
        candidate = Path(tmp) / "scene"
        create(candidate, args.mode, args.surface)
        if dst.exists() or dst.is_symlink():
            parser.error("Destination already exists")
        candidate.rename(dst)
    print(f"{args.mode} / {args.surface} — {dst}")
    if args.mode != "film":
        print("Web: npm ci && npm run build && npm test")
    if args.mode != "web":
        print("Metal: python3 render.py list")
    if args.mode == "both":
        print("Shared geometry: native/bay.hpp. Rebake the web scene after editing static geometry.")

if __name__ == "__main__":
    main()

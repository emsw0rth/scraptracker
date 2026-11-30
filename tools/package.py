"""Package the addon as dist/ScrapTracker-<version>.zip for uploading (e.g. CurseForge).

The zip contains a single top-level ScrapTracker/ folder, as WoW addon sites
expect. The version comes from "## Version:" in ScrapTracker.toc. Paths inside
the zip use forward slashes, because some unzip tools mishandle backslashes.
Run from the repo root:
    python tools/package.py
"""
import re
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ADDON = ROOT / "ScrapTracker"
DIST = ROOT / "dist"


def main():
    toc = (ADDON / "ScrapTracker.toc").read_text(encoding="utf-8")
    version = re.search(r"^## Version:\s*(\S+)", toc, re.MULTILINE).group(1)

    DIST.mkdir(exist_ok=True)
    out = DIST / f"ScrapTracker-{version}.zip"
    files = sorted(p for p in ADDON.rglob("*") if p.is_file())
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as zf:
        for path in files:
            zf.write(path, path.relative_to(ROOT).as_posix())
    print(f"Wrote {out.relative_to(ROOT)} ({len(files)} files, {out.stat().st_size / 1024:.0f} KB)")


if __name__ == "__main__":
    main()

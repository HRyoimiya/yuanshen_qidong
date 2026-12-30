#!/usr/bin/env python3
"""Restore artwork and fonts only, using the upstream Git object IDs."""
import argparse
import hashlib
import json
import os
import shutil
import tempfile
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def check(content, expected):
    return hashlib.sha1(b"blob %d\0" % len(content) + content).hexdigest() == expected

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--from-dir", type=Path, help="Existing installation containing Miao-Yunzai/")
    parser.add_argument("--verify", action="store_true", help="Verify local resources without downloads")
    args = parser.parse_args()
    for folder, spec in json.loads((ROOT/"tools/assets.json").read_text(encoding="utf-8")).items():
        base = (ROOT/folder).resolve()
        assert ROOT in base.parents
        pending = {}
        for name, oid in spec["files"].items():
            dest = (base/name).resolve()
            if base not in dest.parents:
                raise ValueError(name)
            if dest.exists():
                if not check(dest.read_bytes(), oid):
                    raise SystemExit(f"Local file differs, refusing to overwrite: {dest}")
            else:
                pending[name] = (dest, oid)
        print(folder, len(spec["files"]), "files,", len(pending), "missing", flush=True)
        if not pending:
            continue
        if args.verify:
            raise SystemExit(1)
        def save(name, content):
            dest, oid = pending[name]
            if not check(content, oid):
                raise ValueError(f"Asset checksum mismatch: {name}")
            dest.parent.mkdir(parents=True, exist_ok=True)
            with dest.open("xb") as f:
                f.write(content)
        if args.from_dir:
            for name in pending:
                save(name, (args.from_dir/folder/name).read_bytes())
        else:
            url = "https://codeload.github.com/{repo}/zip/{commit}".format(**spec)
            with tempfile.TemporaryFile() as buf:
                with urllib.request.urlopen(url, timeout=120) as r:
                    shutil.copyfileobj(r, buf)
                with zipfile.ZipFile(buf) as archive:
                    prefix = archive.namelist()[0].split("/")[0] + "/"
                    for name in pending:
                        save(name, archive.read(prefix+name))

if __name__ == "__main__":
    main()

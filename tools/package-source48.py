#!/usr/bin/env python3
"""Build a reproducible source handoff, without Android binaries, secrets or user profiles."""
import argparse
import hashlib
from pathlib import Path, PurePosixPath
import os
import re
import shutil
import stat
import tempfile
import zipfile

ROOT_NAME = "Atelier-One-Gait-48"
MANIFEST = "SHA256-48.txt"
DIRECTORIES = {"project", "blender", "tools", "tests", "qa", "handoff43", "handoff46", "handoff47", "handoff48"}
ROOT_DOC = re.compile(r"(README.md|ASSET-LICENSES.md|Anatomy-RU.md|SHA256(?:SUMS|-[0-9]+).txt|НАЧАТЬ-ЗДЕСЬ-[0-9]+.md|ОТЧЁТ-[0-9]+.md)")
FORBIDDEN_DIR = {".godot", ".git", "__pycache__", "build", "dist", ".cache", ".gradle", "gradle", "android-sdk", "sdk", "ndk", "sdk-tools", "node_modules", ".idea", ".vscode", "private", "secrets", "profiles", "user_data", "user-data", ".android", ".ssh", "tmp"}
FORBIDDEN_SUFFIX = {".apk", ".aab", ".pck", ".tpz", ".exe", ".dll", ".so", ".dylib", ".jks", ".keystore", ".p12", ".pfx", ".pem", ".key", ".credentials", ".log", ".blend1", ".bak", ".tmp", ".pyc", ".zip", ".7z", ".tar", ".gz", ".xz"}
HISTORICAL = {"handoff43/One-43-source-update.zip"}
FORBIDDEN_NAMES = {"one-look.json", "atelier-looks-v1.json", "local.properties", "sign-pass", "gradle.properties", "credentials.json", "key.properties", "export_credentials.cfg", "adbkey", "adbkey.pub"}
REQUIRED = {"project/project.godot", "project/studio.tscn", "project/stage.gd", "project/thirdperson.gd", "project/thirdperson_room.gd", "project/data/one.glb", "project/data/atelier_room/apartment46.glb", "blender/Atelier-Apartment-46.blend", "blender/One-Anatomy.blend", "ASSET-LICENSES.md", "tools/build-gait48.sh", "tools/check-packed48.sh"}

def digest(p):
    with p.open("rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest()

def allowed(rel):
    p = PurePosixPath(rel)
    if p.name == MANIFEST or p.is_absolute() or "\\" in rel or "\r" in rel or "\n" in rel:
        return False
    if len(p.parts) == 1:
        return ROOT_DOC.fullmatch(rel) is not None
    if p.parts[0] not in DIRECTORIES:
        return False
    if any(v.startswith(".") or v in FORBIDDEN_DIR for v in p.parts[1:-1]):
        return False
    if p.name in {".gitignore", ".gdignore"}:
        return True
    lower = p.name.lower()
    if lower.startswith((".", "password", "private_key", "oauth", "token.")) or lower in FORBIDDEN_NAMES:
        return False
    return p.suffix.lower() not in FORBIDDEN_SUFFIX or rel in HISTORICAL

def inputs(root):
    found = {}
    for location, directories, filenames in os.walk(root, followlinks=False):
        folder = Path(location)
        directories[:] = sorted(n for n in directories if not (folder / n).is_symlink()
                                and (folder != root or n in DIRECTORIES) and n not in FORBIDDEN_DIR and not n.startswith("."))
        for n in sorted(filenames):
            path = folder / n
            name = path.relative_to(root).as_posix()
            if path.is_symlink() or not path.is_file() or not allowed(name):
                continue
            found[name] = path
    return found

def info(name, executable=False):
    entry = zipfile.ZipInfo(f"{ROOT_NAME}/{name}", date_time=(2026,1,1,0,0,0))
    entry.compress_type = zipfile.ZIP_DEFLATED
    entry._compresslevel = 6
    entry.create_system = 3
    entry.external_attr = (stat.S_IFREG | (0o755 if executable else 0o644)) << 16
    return entry

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("out_zip", type=Path)
    parser.add_argument("--baseline-dir", type=Path, help="optionally certify the baseline's Blender masters and authoring assets were retained bit-for-bit")
    args = parser.parse_args()
    root = args.source.resolve()
    out = args.out_zip.resolve()
    if not root.is_dir() or out.suffix != ".zip" or root in out.parents:
        parser.error("Provide a source directory and output ZIP outside it.")
    entries = inputs(root)
    missing = REQUIRED - entries.keys()
    if missing:
        raise SystemExit(f"Missing handoff material: {sorted(missing)}")
    if (root/"project/apartment.gd").exists():
        raise SystemExit("Obsolete top-down runtime must not be reintroduced.")
    settings = entries["project/project.godot"].read_text()
    if 'config/version="0.9.14-gait-test"' not in settings:
        raise SystemExit("Expected Godot project version 0.9.14-gait-test.")
    presets = entries["project/export_presets.cfg"].read_text()
    if 'package/unique_name="com.bloggerlife.atelier.thirdperson48"' not in presets:
        raise SystemExit("Missing standalone Android preset #48.")
    if args.baseline_dir:
        old = inputs(args.baseline_dir.resolve())
        keep = {n:p for n,p in old.items() if n.startswith(("blender/","project/data/")) and not n.endswith((".import", ".uid"))}
        if not keep:
            raise SystemExit("No baseline Blender masters or original runtime assets found.")
        missing = [n for n in keep if n not in entries]
        changed = [n for n,v in keep.items() if n in entries and digest(v)!=digest(entries[n])]
        if missing or changed:
            raise SystemExit(f"Baseline asset violation: {missing=}, {changed=}")
        print(f"{len(keep)} protected baseline authoring/runtime assets retained.")
    out.parent.mkdir(parents=True, exist_ok=True)
    file_handle, tmp_name = tempfile.mkstemp(prefix=".atelier48-", suffix=".zip", dir=out.parent)
    os.close(file_handle)
    tmp = Path(tmp_name)
    checksums = []
    try:
        with zipfile.ZipFile(tmp, "w", allowZip64=True) as archive:
            for name in sorted(entries):
                path = entries[name]
                expected = digest(path)
                with path.open("rb") as read, archive.open(info(name, bool(path.stat().st_mode & 0o111)), "w") as write:
                    shutil.copyfileobj(read, write, 1 << 20)
                checksums.append((expected,name))
            manifest = "".join(f"{h}  {n}\n" for h,n in checksums)
            archive.writestr(info(MANIFEST), manifest.encode("utf-8"))
        with zipfile.ZipFile(tmp) as archive:
            if bad := archive.testzip():
                raise SystemExit(f"Archive CRC mismatch: {bad}")
            for expected, name in checksums:
                with archive.open(f"{ROOT_NAME}/{name}") as packed:
                    if hashlib.file_digest(packed,"sha256").hexdigest() != expected:
                        raise SystemExit(f"Source changed while packaging: {name}")
        os.replace(tmp,out)
        print(f"{out.name}: {len(entries)} source/asset/document entries + manifest; {out.stat().st_size} bytes.")
        print(f"{digest(out)}  {out.name}")
    finally:
        if tmp.exists():
            tmp.unlink()

if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Stable Android release policy; never reads signing credentials."""
import argparse
import json
import re
import subprocess
import sys
import zipfile
from pathlib import Path

PACKAGE = "com.bloggerlife.atelier.stable"
QA_PACKAGE = "com.bloggerlife.atelier.stableqa"
TAG_PREFIX = "atelier-android-stable-"
SOURCE_BASE = "c55a774f5644622ca9baa94b6fad4c0bb1736a8d"
START_CODE, MAX_CODE = 100, 2_100_000_000


def version_code(code):
    if type(code) is not int or not START_CODE <= code <= MAX_CODE:
        raise ValueError(f"versionCode must be an integer from {START_CODE} to {MAX_CODE}")
    return code


def read_plan(path):
    plan = json.loads(Path(path).read_text(encoding="utf-8"))
    if not isinstance(plan, dict) or set(plan) != {"versionCode", "versionName", "notes"}:
        raise ValueError("invalid release plan fields")
    code = version_code(plan["versionCode"])
    name = plan["versionName"]
    notes = plan["notes"]
    if not isinstance(name, str) or not re.fullmatch(r"[0-9]{1,6}\.[0-9]{1,6}\.[0-9]{1,6}(?:\.[0-9]{1,6})?", name):
        raise ValueError("versionName must be numeric, e.g. 0.9.24")
    if not isinstance(notes, str) or not 1 <= len(notes.strip()) <= 5000 or "\x00" in notes:
        raise ValueError("release notes are required and limited to 5000 characters")
    return code, name, notes


def stable_versions(remote):
    seen = set()
    for line in remote.splitlines():
        p = line.split("\t")
        if len(p) != 2 or not re.fullmatch(r"[0-9a-f]{40,64}", p[0]):
            raise ValueError("unexpected git tag listing format")
        m = re.fullmatch(r"refs/tags/" + TAG_PREFIX + "([1-9][0-9]{0,9})", p[1])
        if m is None:
            raise ValueError(f"invalid tag in reserved stable namespace: {p[1]}")
        code = version_code(int(m[1]))
        if code in seen:
            raise ValueError(f"duplicate stable versionCode {code}")
        seen.add(code)
    return seen


def guard(code, remote):
    seen = stable_versions(remote)
    if code in seen:
        raise ValueError(f"stable versionCode {code} already published/reserved; will not overwrite")
    if not seen and code != START_CODE:
        raise ValueError(f"first stable release must use versionCode {START_CODE}")
    if seen and code <= max(seen):
        raise ValueError(f"stable versionCode {code} must exceed existing {max(seen)}")


def adjust_preset(path, code, name, package):
    old_package = "com.bloggerlife.atelier.sound57.gles"
    preset = Path(path)
    original = preset.read_text(encoding="utf-8")
    fields = {
        f'package/unique_name="{old_package}"': f'package/unique_name="{package}"',
        'version/name="0.9.23-sound-test"': f'version/name="{name}"',
        "version/code=57": f"version/code={code}",
        'package/name="Atelier №57 · Звуки Ателье"': 'package/name="Blogger Life Atelier"' if package == PACKAGE else 'package/name="Atelier QA"',
    }
    for old, new in fields.items():
        if original.count(old) != 1:
            raise ValueError(f"Godot preset changed unexpectedly: {old}")
        original = original.replace(old, new, 1)
    preset.write_text(original, encoding="utf-8")


def verify_apk(apk, aapt, code, name, package, source=None):
    """Check install identity, manifest and ZIP; hash equality is checked on signing handoff."""
    badging = subprocess.check_output([aapt, "dump", "badging", apk], text=True, encoding="utf-8")
    target = f"package: name='{package}' versionCode='{code}' versionName="
    if name is not None:
        target += f"'{name}' "
    if not any(row.startswith(target) for row in badging.splitlines()):
        raise ValueError("APK package/version mismatch")
    for item in ("sdkVersion:'26'", "targetSdkVersion:'35'", "native-code: 'arm64-v8a' 'armeabi-v7a'", "  uses-gl-es: '0x30000'"):
        if item not in badging.splitlines():
            raise ValueError(f"expected APK metadata missing: {item}")
    if any(line.startswith(("uses-permission", "application-debuggable")) for line in badging.splitlines()):
        raise ValueError("unexpected Android permission or debug flag")
    manifest = subprocess.check_output([aapt, "dump", "xmltree", apk, "AndroidManifest.xml"], text=True, encoding="utf-8")
    if not re.search(r"android:allowBackup\(.*?\)=\(type 0x12\)0x0\n", manifest):
        raise ValueError("cloud backup unexpectedly enabled")
    with zipfile.ZipFile(apk) as z:
        names = set(z.namelist())
        if len(names) != len(z.infolist()) or z.testzip() is not None:
            raise ValueError("APK ZIP corruption or duplicate entries")
        expected = {"assets/project.binary", "lib/arm64-v8a/libgodot_android.so", "lib/armeabi-v7a/libgodot_android.so", "assets/career/portable_save.gd"}
        if not expected <= names:
            raise ValueError(f"runtime assets absent: {expected - names}")
        for key in names:
            if key.lower().endswith((".p12", ".jks", ".keystore", "export_credentials.cfg", "atelier_life56.a", "atelier_life56.b")):
                raise ValueError("private or sensitive file unexpectedly in APK")
        if source is not None:
            project = Path(source)
            production = [p for p in project.rglob("*.gd") if p.relative_to(project).parts[0] not in ("tests", ".godot")]
            if len(production) < 74:
                raise ValueError("missing project scripts")
            for script in production:
                key = "assets/"+script.relative_to(project).as_posix()
                if z.read(key) != script.read_bytes():
                    raise ValueError(f"APK/runtime source mismatch: {key}")
            for imported in (project/"data/ui57").rglob("*.svg.import"):
                key = "assets/"+imported.relative_to(project).as_posix()
                info = z.read(key).decode()
                dest = info.split('path="res://', 1)[1].split('"', 1)[0]
                if "assets/"+dest not in names:
                    raise ValueError(f"missing imported artwork: {dest}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["plan", "guard", "previous", "verify-previous", "rewrite", "verify"])
    parser.add_argument("plan", type=Path)
    parser.add_argument("--preset")
    parser.add_argument("--aapt")
    parser.add_argument("--apk")
    parser.add_argument("--source")
    parser.add_argument("--qa", action="store_true")
    parser.add_argument("--previous-code", type=int)
    args = parser.parse_args()
    code, name, notes = read_plan(args.plan)
    package = QA_PACKAGE if args.qa else PACKAGE
    if args.command == "plan":
        print(code, name, package, TAG_PREFIX+str(code), sep="\n")
    elif args.command in ("guard", "previous"):
        remote = sys.stdin.read()
        guard(code, remote)
        previous = max(stable_versions(remote), default=None)
        if args.command == "previous" and previous is not None:
            print(previous)
    elif args.command == "verify-previous":
        if args.qa:
            raise ValueError("published lineage must use the stable package")
        prior = version_code(args.previous_code)
        if prior >= code:
            raise ValueError("previous versionCode is not lower than planned release")
        verify_apk(args.apk, args.aapt, prior, None, PACKAGE)
    elif args.command == "rewrite":
        adjust_preset(args.preset, code, name, package)
    elif args.command == "verify":
        verify_apk(args.apk, args.aapt, code, name, package, args.source)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, OSError, subprocess.SubprocessError, zipfile.BadZipFile) as exc:
        sys.exit(f"Stable release policy: {exc}")

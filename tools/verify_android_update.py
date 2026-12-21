#!/usr/bin/env python3
"""Read-only, fail-closed Android release gate for Blogger Life Atelier.

This checks the signed APK delivered to the tester, not the Godot source config.
A public cert pin must come from the approved release record, not from the
untrusted candidate being verified. This tool cannot establish on-device data
preservation; run the independent install/save/restart checklist separately.
"""
import argparse
import hashlib
from pathlib import Path
import re
import struct
import subprocess
import sys
import zipfile


class GateFailure(ValueError):
    pass


def check(ok, message):
    if not ok:
        raise GateFailure(message)


def tool(bindir, name, *args):
    result = subprocess.run(
        [str(bindir / name), *map(str, args)], text=True,
        encoding="utf-8", errors="replace", capture_output=True, check=False,
    )
    if result.stderr.strip():
        print(f"{name}: {result.stderr.strip()}", file=sys.stderr)
    check(result.returncode == 0,
          f"{name} exited {result.returncode}: {result.stdout.strip()}")
    return result.stdout


def value(options, flag, cast=str):
    match = re.search(flag, options, re.MULTILINE)
    check(match is not None, f"Could not parse {flag}")
    return cast(match.group(1))


def fingerprint(raw):
    result = raw.strip().replace(":", "").lower()
    check(re.fullmatch(r"[a-f0-9]{64}", result) is not None,
          "Certificate SHA-256 pin must be 64 hex digits")
    return result


def arm64_load_alignment(archive, lib):
    with archive.open(lib) as file:
        header = file.read(64)
        check(header.startswith(b"\x7fELF\x02\x01"), f"Invalid ARM64 ELF: {lib}")
        check(struct.unpack_from("<H", header, 18)[0] == 183,
              f"Non-AArch64 code in arm64-v8a: {lib}")
        phoff = struct.unpack_from("<Q", header, 32)[0]
        phsize, phcount = struct.unpack_from("<HH", header, 54)
        check(64 <= phoff <= 1024 * 1024 and phsize == 56 and 1 <= phcount <= 1024,
              f"Unexpected ELF program header table: {lib}")
        file.seek(phoff)
        headers = file.read(phsize * phcount)
    check(len(headers) == phsize * phcount, f"Truncated program headers: {lib}")
    loads = [(p[2], p[3], p[7])
             for p in struct.iter_unpack("<IIQQQQQQ", headers) if p[0] == 1]
    check(loads, f"No ELF LOAD segments: {lib}")
    for offset, address, alignment in loads:
        check(alignment >= 16384 and alignment & (alignment - 1) == 0
              and (address - offset) % 16384 == 0,
              f"ARM64 ELF has a LOAD segment incompatible with 16 KiB: {lib}")
    return min(x[2] for x in loads)


def read_apk(bindir, apk):
    apk = apk.resolve(strict=True)
    badging = tool(bindir, "aapt2", "dump", "badging", apk)
    signature = tool(bindir, "apksigner", "verify", "--verbose", "--print-certs", apk)
    check(value(signature, r"^Number of signers: ([0-9]+)$", int) == 1,
          f"Expected exactly one signer: {apk}")
    check(re.search(r"^Verified using v[23] scheme .*: true$", signature, re.MULTILINE),
          f"Missing verified APK Signature Scheme v2/v3: {apk}")
    metadata = {
        "package": value(badging, r"^package: name='([^']+)'"),
        "version_code": value(badging, r"^package: .*\bversionCode='([0-9]+)'", int),
        "version_name": value(badging, r"^package: .*\bversionName='([^']+)'"),
        "min_sdk": value(badging, r"^minSdkVersion:'([0-9]+)'$", int),
        "target_sdk": value(badging, r"^targetSdkVersion:'([0-9]+)'$", int),
        "label": value(badging, r"^application-label:'([^']+)'$"),
        "launcher": value(badging, r"^launchable-activity: name='([^']+)'"),
        "debuggable": bool(re.search(r"^application-debuggable(?:\s|$)", badging, re.MULTILINE)),
        "cert_sha256": fingerprint(value(signature, r"^Signer #1 certificate SHA-256 digest: (\S+)$")),
        "apk": apk,
    }
    return metadata


def inspect_release(bindir, apk, args, cert):
    info = read_apk(bindir, apk)
    check(info["package"] == args.package, f"{apk}: wrong application ID ({info['package']})")
    check(info["cert_sha256"] == cert, f"{apk}: certificate does not match approved SHA-256 pin")
    check(not info["debuggable"], f"{apk}: Android manifest is debuggable")
    check(info["launcher"] == "com.godot.game.GodotApp", f"{apk}: wrong launcher activity")
    check(0 < info["version_code"] <= 2_100_000_000, f"{apk}: invalid versionCode")
    if apk == args.candidate:
        check(info["min_sdk"] == args.min_sdk and info["target_sdk"] == args.target_sdk,
              f"{apk}: SDK changed: min/target {info['min_sdk']}/{info['target_sdk']}")
        check(info["min_sdk"] <= info["target_sdk"], f"{apk}: min SDK higher than target SDK")
        check(info["version_code"] == args.version_code,
              f"{apk}: expected versionCode {args.version_code}, read {info['version_code']}")
        if args.version_name is not None:
            check(info["version_name"] == args.version_name,
                  f"{apk}: versionName changed: {info['version_name']}")
        check(info["label"] == args.label, f"{apk}: launcher label changed: {info['label']}")
    return info


def inspect_payload(bindir, apk):
    manifest = tool(bindir, "aapt2", "dump", "xmltree", apk, "--file", "AndroidManifest.xml")
    check("android.intent.action.MAIN" in manifest and "android.intent.category.LAUNCHER" in manifest,
          "No Android launcher intent in manifest")
    check("android:glEsVersion(0x01010281)=0x00030000" in manifest,
          "Expected explicit OpenGL ES 3.0 in manifest")
    tool(bindir, "zipalign", "-c", "-P", "16", "4", apk)
    with zipfile.ZipFile(apk) as archive:
        files = archive.namelist()
        check(len(files) == len(set(files)), "APK contains duplicate ZIP entries")
        check("AndroidManifest.xml" in files and "classes.dex" in files,
              "APK lacks base Android payload")
        check(any(n.startswith("assets/") and n.endswith("/project.binary") for n in files)
              or "assets/project.binary" in files or "assets/game.pck" in files,
              "APK lacks expected exported Godot project payload")
        native = sorted(n for n in files if re.fullmatch(r"lib/[^/]+/[^/]+\.so", n))
        abis = {n.split("/")[1] for n in native}
        check(abis == {"arm64-v8a", "armeabi-v7a"},
              f"Expected dual ARM ABI, found: {sorted(abis)}")
        for abi in abis:
            check(f"lib/{abi}/libgodot_android.so" in native, f"Missing Godot engine for {abi}")
        arm64 = {name: arm64_load_alignment(archive, name) for name in native
                 if "/arm64-v8a/" in name}
    return sorted(abis), arm64


def digest(path):
    hash_ = hashlib.sha256()
    with path.open("rb") as file:
        while chunk := file.read(1024 * 1024):
            hash_.update(chunk)
    return hash_.hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tools", type=Path, required=True,
                        help="Official Android SDK Build Tools 35+ directory")
    parser.add_argument("--cert-sha256", required=True, help="Known PUBLIC release cert pin")
    parser.add_argument("--package", default="com.bloggerlife.atelier.stable")
    parser.add_argument("--label", default="Blogger Life Atelier")
    parser.add_argument("--min-sdk", type=int, default=26)
    parser.add_argument("--target-sdk", type=int, default=35)
    parser.add_argument("--version-code", type=int, required=True)
    parser.add_argument("--version-name")
    parser.add_argument("--baseline", type=Path, help="Immediately previous signed STABLE APK")
    parser.add_argument("--preview", type=Path, help="Older preview APK, expected to have a separate ID")
    parser.add_argument("candidate", type=Path)
    args = parser.parse_args()
    try:
        args.tools = args.tools.resolve(strict=True)
        args.candidate = args.candidate.resolve(strict=True)
        cert = fingerprint(args.cert_sha256)
        current = inspect_release(args.tools, args.candidate, args, cert)
        if args.baseline is not None:
            previous = inspect_release(args.tools, args.baseline.resolve(strict=True), args, cert)
            check(previous["version_code"] < current["version_code"],
                  f"versionCode did not increase: {previous['version_code']} -> {current['version_code']}")
            print(f"stable update: {previous['version_code']} -> {current['version_code']}, same package and pinned cert")
        if args.preview is not None:
            preview = read_apk(args.tools, args.preview)
            check(preview["package"] != current["package"], "Legacy preview collided with stable app ID")
            print(f"preview migration only: {preview['package']} -> {current['package']}; distinct apps, no OS data migration")
        abis, alignments = inspect_payload(args.tools, current["apk"])
        print(f"package: {current['package']}   version: {current['version_name']} ({current['version_code']})")
        print(f"manifest: SDK {current['min_sdk']}/{current['target_sdk']}   launcher: {current['launcher']}   debuggable: false")
        print(f"abis: {', '.join(abis)}   ARM64 ELF alignments: {', '.join(f'{k}={v}' for k, v in alignments.items())}")
        print(f"cert SHA-256: {cert}")
        print(f"apk  SHA-256: {digest(current['apk'])}")
    except (OSError, ValueError, zipfile.BadZipFile, struct.error) as error:
        print(f"APK GATE FAILED: {error}", file=sys.stderr)
        return 1
    print("APK GATE PASS (static only)")
    return 0


if __name__ == "__main__":
    sys.exit(main())

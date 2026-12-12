#!/usr/bin/env python3
"""Download the pinned Godot CEF Asset Store addon used by RetroXR's Web mode.

The upstream addon is distributed as a release asset, not vendored into this
repository. Its SHA-256 is pinned to GitHub's v2.2.1 release metadata.
"""
from __future__ import annotations

import argparse
import hashlib
import shutil
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / "RetroXR" / "addons" / "godot_cef"
URL = (
    "https://github.com/dsh0416/godot-cef/releases/download/"
    "v2.2.1/godot_cef-store-v2.2.1.zip"
)
SHA256 = "139befdfd19e778cc3ad855b5453a0f51ee6c81c74aedae080f444d7f8ea963d"
PREFIX = "dist/addons/godot_cef/"


def digest(path: Path) -> str:
    hasher = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            hasher.update(chunk)
    return hasher.hexdigest()


def installed() -> bool:
    return (
        (TARGET / "godot_cef.gdextension.in").is_file()
        and (TARGET / "runtime-install.json").is_file()
    )


def install() -> None:
    TARGET.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="retroxr-godot-cef-") as temp:
        archive = Path(temp) / "godot_cef-store-v2.2.1.zip"
        request = urllib.request.Request(
            URL, headers={"User-Agent": "RetroXR-Godot-CEF-setup/1.0"}
        )
        print(f"Downloading pinned Godot CEF package: {URL}", flush=True)
        with urllib.request.urlopen(request, timeout=60) as response:
            with archive.open("wb") as output:
                shutil.copyfileobj(response, output)

        actual = digest(archive)
        if actual.lower() != SHA256:
            raise RuntimeError(
                "Godot CEF archive SHA-256 mismatch: "
                f"expected {SHA256}, got {actual}"
            )

        staging = Path(temp) / "addon"
        staging.mkdir()
        with zipfile.ZipFile(archive) as bundle:
            members = [
                item for item in bundle.infolist()
                if item.filename.startswith(PREFIX)
                and item.filename != PREFIX
            ]
            if not members:
                raise RuntimeError(
                    f"Archive does not contain the expected {PREFIX} tree"
                )
            for item in members:
                relative = Path(item.filename[len(PREFIX):])
                if relative.is_absolute() or ".." in relative.parts:
                    raise RuntimeError(
                        f"Unsafe path in Godot CEF archive: {item.filename}"
                    )
                destination = staging / relative
                if item.is_dir():
                    destination.mkdir(parents=True, exist_ok=True)
                else:
                    destination.parent.mkdir(parents=True, exist_ok=True)
                    with bundle.open(item) as source, destination.open("wb") as out:
                        shutil.copyfileobj(source, out)

        if not (staging / "godot_cef.gdextension.in").is_file():
            raise RuntimeError("Godot CEF addon descriptor is missing")
        if not (staging / "runtime-install.json").is_file():
            raise RuntimeError("Godot CEF runtime manifest is missing")

        if TARGET.exists():
            shutil.rmtree(TARGET)
        shutil.copytree(staging, TARGET)

    print(
        "Godot CEF v2.2.1 addon installed and SHA-256 verified at "
        f"{TARGET}",
        flush=True,
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check",
        action="store_true",
        help="check for an already-installed addon without downloading it",
    )
    args = parser.parse_args()
    if args.check:
        if installed():
            print(f"Godot CEF addon is present: {TARGET}")
            return 0
        print("Godot CEF addon is not installed", file=sys.stderr)
        return 1
    try:
        install()
    except Exception as error:
        print(f"Godot CEF installation failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

"""Synchronize and validate Pocket Stats release metadata."""
import argparse
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
N = r"(0|[1-9][0-9]*)"
VERSION = rf"{N}\.{N}\.{N}(?:-(alpha|beta|rc)\.([1-9][0-9]*))?"
BRANCH = r"(feat|fix|docs|chore|refactor|test|ci|hotfix|codex)/[a-z0-9]+(?:-[a-z0-9]+)*"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def order(version):
    match = re.fullmatch(VERSION, version)
    require(match, f"Invalid release version: {version}")
    major, minor, patch, stage, serial = match.groups()
    return (int(major), int(minor), int(patch),
            ("alpha", "beta", "rc", None).index(stage), int(serial or 0))


def compare(old, previous, new, build):
    require(order(new) >= order(old), "Version cannot decrease")
    require(build >= previous + int(old != new), "Increase BUILD for each new version")


def check_ref(ref, version):
    if ref.startswith("refs/tags/"):
        require(ref == "refs/tags/v" + version, "Tag must match vVERSION")
        content = (ROOT / "CHANGELOG.md").read_text()
        require(re.search(rf"^## \[{re.escape(version)}\] - [0-9]{{4}}-[0-9]{{2}}-[0-9]{{2}}$", content, re.M),
                "Missing dated release notes")
    else:
        name = ref.removeprefix("refs/heads/")
        require(name == "main" or re.fullmatch(BRANCH, name), f"Invalid branch: {name}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sync", action="store_true", help="Apply VERSION and BUILD to both apps")
    parser.add_argument("--ref", help="Branch name or full Git ref")
    parser.add_argument("--base", help="Compare against a base commit")
    args = parser.parse_args()
    version = (ROOT / "VERSION").read_text().strip()
    build = (ROOT / "BUILD").read_text().strip()
    order(version)
    require(re.fullmatch("[1-9][0-9]*", build) and int(build) <= 2100000000, "Invalid BUILD")
    if args.ref:
        check_ref(args.ref, version)
    if args.base:
        def read(name):
            return subprocess.check_output(["git", "show", f"{args.base}:{name}"],
                                           cwd=ROOT, text=True).strip()
        compare(read("VERSION"), int(read("BUILD")), version, int(build))
    core = version.split("-")[0]
    changes = {}
    for file, fields in {
        "apps/ios/PocketStats.xcodeproj/project.pbxproj": [
            (r"MARKETING_VERSION = [^;]+;", f"MARKETING_VERSION = {core};", 4),
            (r"CURRENT_PROJECT_VERSION = [^;]+;", f"CURRENT_PROJECT_VERSION = {build};", 4)],
        "apps/android/app/build.gradle.kts": [
            (r'versionName = "[^"]+"', f'versionName = "{version}"', 1),
            (r"versionCode = [0-9]+", f"versionCode = {build}", 1)]
    }.items():
        path = ROOT / file
        original = text = path.read_text()
        for pattern, replacement, expected in fields:
            text, count = re.subn(pattern, replacement, text)
            require(count == expected, f"Unexpected version fields in {file}")
        if text != original:
            changes[path] = text
    require(args.sync or not changes, "Platform versions differ. Run python3 scripts/version.py --sync")
    for path, text in changes.items():
        path.write_text(text)
    print(f"Verified Pocket Stats {version} (build {build})")


if __name__ == "__main__":
    try:
        main()
    except ValueError as error:
        sys.exit(str(error))

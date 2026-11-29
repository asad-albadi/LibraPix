"""Validate stable distribution versions without third-party Python packages."""
import argparse
import re
from pathlib import Path


def package_version(manifest: str, tag: str = "") -> str:
    section = re.search(r"(?ms)^\[workspace\.package\]\s*\n(.*?)(?=^\[|\Z)", manifest)
    if not section:
        raise ValueError("Missing workspace.package section")
    version = re.search(r'^version\s*=\s*"([^"]+)"\s*$', section[1], re.MULTILINE)
    if not version or not re.fullmatch(r"(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)", version[1]):
        raise ValueError("Packaging requires a stable X.Y.Z workspace version")
    if tag and tag != version[1]:
        raise ValueError("Release/input tag must exactly match workspace version (no v prefix)")
    return version[1]


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--tag", default="")
    args = parser.parse_args()
    try:
        print(package_version((Path(__file__).resolve().parents[1] / "Cargo.toml").read_text(encoding="utf-8"), args.tag))
    except ValueError as error:
        parser.exit(2, f"{error}\n")

#!/usr/bin/env python3
"""Refresh sources.json for Command Code Desktop on Linux x64.

The public download URL https://commandcode.ai/download/linux?arch=x64 points
at CommandCodeAI/desktop's GitHub releases. Each stable release publishes a
CommandCode-<version>-amd64.deb asset with a GitHub-published SHA-256 digest.
This script reads the redirect as a version hint, falls back to the releases
API when the site sends browsers to the releases page, and pins the .deb URL
and digest in sources.json.

Usage:
  ./update.py            # fetch the latest Linux x64 build and rewrite sources.json
  ./update.py --check    # exit 1 if a newer build is available, write nothing
  ./update.py --print    # print the generated sources.json
"""

from __future__ import annotations

import argparse
import base64
import json
import re
import urllib.error
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
SOURCES = HERE / "sources.json"

DOWNLOAD_URL = "https://commandcode.ai/download/linux?arch=x64"
RELEASES_API = "https://api.github.com/repos/CommandCodeAI/desktop/releases?per_page=20"
ASSET_TEMPLATE = "CommandCode-{version}-amd64.deb"
ASSET_URL_RE = re.compile(
    r"/releases/download/v?([^/]+)/CommandCode-[^/]+-amd64\.deb$"
)
TAG_RE = re.compile(r"^v?(\d+\.\d+\.\d+(?:[.-][A-Za-z0-9.-]+)?)$")
USER_AGENT = "awfixeros-update"


def sri_sha256(hex_digest: str) -> str:
    """Convert GitHub's SHA-256 hex digest to the SRI form Nix expects."""
    return "sha256-" + base64.b64encode(bytes.fromhex(hex_digest)).decode()


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def resolve_download_hint() -> str | None:
    """Return the version advertised by commandcode.ai when it redirects to a .deb."""
    request = urllib.request.Request(
        DOWNLOAD_URL,
        method="HEAD",
        headers={"User-Agent": USER_AGENT},
    )
    opener = urllib.request.build_opener(NoRedirect)
    try:
        with opener.open(request, timeout=60) as response:
            location = response.headers.get("Location", "")
    except urllib.error.HTTPError as exc:
        location = exc.headers.get("Location", "")
    except Exception:
        return None
    match = ASSET_URL_RE.search(location)
    return match.group(1) if match else None


def fetch_releases() -> list[dict]:
    request = urllib.request.Request(
        RELEASES_API,
        headers={
            "User-Agent": USER_AGENT,
            "Accept": "application/vnd.github+json",
        },
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        data = json.load(response)
    if not isinstance(data, list):
        raise RuntimeError(f"unexpected releases response: {data!r}")
    return data


def find_source(releases: list[dict], preferred_version: str | None = None) -> dict:
    for release in releases:
        if release.get("draft") or release.get("prerelease"):
            continue
        match = TAG_RE.fullmatch(release.get("tag_name") or "")
        if not match:
            continue
        version = match.group(1)
        if preferred_version and version != preferred_version:
            continue
        asset_name = ASSET_TEMPLATE.format(version=version)
        for asset in release.get("assets") or []:
            if asset.get("name") != asset_name:
                continue
            digest = asset.get("digest") or ""
            if not digest.startswith("sha256:"):
                raise RuntimeError(f"{asset_name} has no sha256 digest")
            return {
                "version": version,
                "url": asset["browser_download_url"],
                "hash": sri_sha256(digest.removeprefix("sha256:")),
            }
    if preferred_version:
        return find_source(releases)
    raise RuntimeError("no stable release with a Linux amd64 .deb was found")


def build_source() -> dict:
    releases = fetch_releases()
    return find_source(releases, resolve_download_hint())


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check",
        action="store_true",
        help="report whether sources.json is current; write nothing",
    )
    parser.add_argument(
        "--print",
        dest="print_only",
        action="store_true",
        help="print the generated sources.json instead of writing it",
    )
    args = parser.parse_args()

    source = build_source()
    current = json.loads(SOURCES.read_text()) if SOURCES.exists() else None

    if args.print_only:
        print(json.dumps(source, indent=2, sort_keys=True))
        return 0

    old_version = (current or {}).get("version", "none")

    if current == source:
        print(f"command-code-desktop: up to date ({source['version']})")
        return 0

    if args.check:
        print(f"command-code-desktop: {old_version} -> {source['version']}")
        return 1

    SOURCES.write_text(json.dumps(source, indent=2, sort_keys=True) + "\n")
    print(f"command-code-desktop: {old_version} -> {source['version']}")
    print(f"wrote {SOURCES}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

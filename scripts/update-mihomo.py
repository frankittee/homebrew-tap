#!/usr/bin/env python3
# noqa: EXE001
import json
import re
import sys
from pathlib import Path

FORMULA = Path("Formula/mihomo.rb")
BASE_URL = "https://github.com/MetaCubeX/mihomo/releases/download"
PLATFORMS = ("darwin-arm64", "darwin-amd64-v1", "linux-arm64", "linux-amd64-v1")
TAG = r"v[0-9]+\.[0-9]+\.[0-9]+"


def update_formula(path: Path, release: dict) -> bool:
    tag = release["tag_name"]
    if release["draft"] or release["prerelease"] or not re.fullmatch(TAG, tag):
        raise RuntimeError(f"Expected a stable Mihomo release, got {tag}")

    assets = {asset["name"]: asset for asset in release["assets"]}
    original = updated = path.read_text()
    for platform in PLATFORMS:
        name = f"mihomo-{platform}-{tag}.gz"
        url = f"{BASE_URL}/{tag}/{name}"
        asset = assets.get(name)
        if not asset or asset["browser_download_url"] != url:
            raise RuntimeError(f"Missing or unexpected release asset: {name}")

        digest = asset.get("digest") or ""
        if not re.fullmatch(r"sha256:[0-9a-f]{64}", digest):
            raise RuntimeError(f"Missing or invalid SHA-256 digest: {name}")

        pattern = (
            rf'^(?P<indent> +)url "{re.escape(BASE_URL)}/{TAG}/mihomo-{platform}-{TAG}\.gz"\n'
            rf'(?P=indent)sha256 "[0-9a-f]{{64}}"$'
        )
        sha256 = digest.removeprefix("sha256:")
        replacement = rf'\g<indent>url "{url}"' + "\n" + rf'\g<indent>sha256 "{sha256}"'
        updated, count = re.subn(pattern, replacement, updated, flags=re.MULTILINE)
        if count != 1:
            raise RuntimeError(f"Expected one {platform} entry in {path}, found {count}")

    if updated == original:
        return False

    path.write_text(updated)
    return True


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit(f"Usage: {sys.argv[0]} RELEASE_JSON")

    release = json.loads(Path(sys.argv[1]).read_text())
    changed = update_formula(FORMULA, release)
    status = "updated" if changed else "current"
    print(f"release: {release['tag_name']} ({status})")


if __name__ == "__main__":
    main()

"""Upload a verified Salon Addon package through the CurseForge author API."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import urllib.error
import urllib.request
import uuid
import zipfile


ROOT = Path(__file__).resolve().parents[1]
API = "https://wow.curseforge.com/api"
PROJECT_ID = 1911120


def load_package():
    manifest = json.loads((ROOT / "artifacts/manifest.json").read_text(encoding="utf-8"))
    package_version = json.loads((ROOT / "package.json").read_text(encoding="utf-8"))["version"]
    expected_filename = f"SalonAddon-Forever-{package_version}.zip"
    if manifest["version"] != package_version or manifest["zip"] != expected_filename:
        raise ValueError("Package version does not match the project version.")
    path = ROOT / "artifacts" / expected_filename
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != manifest["sha256"]:
        raise ValueError("ZIP checksum does not match the build manifest.")
    with zipfile.ZipFile(path) as archive:
        if archive.testzip() is not None:
            raise ValueError("ZIP archive is corrupt.")
        toc = archive.read("SalonAddon/SalonAddon.toc").decode("utf-8")
    if f"## X-Curse-Project-ID: {PROJECT_ID}" not in toc.splitlines():
        raise ValueError("The ZIP is missing the correct CurseForge project ID.")
    if f"## Version: {package_version}" not in toc.splitlines():
        raise ValueError("The ZIP TOC has a different addon version.")
    interface = int(re.search(r"(?m)^## Interface: (\d+)\s*$", toc).group(1))
    if interface != manifest["interface"]:
        raise ValueError("The package interface does not match the build manifest.")
    game_version = f"{interface // 10000}.{interface // 100 % 100}.{interface % 100}"
    return path, data, package_version, game_version


def publication(version, override):
    if os.environ.get("GITHUB_EVENT_NAME") == "release":
        event = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_text(encoding="utf-8"))["release"]
        tag = event["tag_name"]
        if event["prerelease"]:
            match = re.fullmatch(rf"v?{re.escape(version)}-(alpha|beta)(?:\.\d+)?", tag)
            if not match:
                raise ValueError("Prerelease tag must match the addon version and alpha/beta channel.")
            release_type = match.group(1)
        else:
            if tag not in (version, f"v{version}"):
                raise ValueError("Release tag must match the addon version.")
            release_type = "release"
        changelog = event.get("body") or ""
    else:
        release_type = override or os.environ.get("RELEASE_TYPE") or "alpha"
        changelog = ""
    if release_type not in ("alpha", "beta", "release"):
        raise ValueError("Unknown CurseForge release type.")
    if not changelog.strip():
        changelog = (ROOT / "CHANGELOG.md").read_text(encoding="utf-8")
    return release_type, changelog


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        # Never forward the author token to a different URL.
        return None


def api_json(token, endpoint, body=None, content_type=None):
    headers = {"X-Api-Token": token, "Accept": "application/json", "User-Agent": "SalonAddon-CI"}
    if content_type:
        headers["Content-Type"] = content_type
    request = urllib.request.Request(API + endpoint, data=body, headers=headers)
    try:
        with urllib.request.build_opener(NoRedirect()).open(request, timeout=90) as response:
            return json.load(response)
    except urllib.error.HTTPError as error:
        # Do not log request headers, tokens or arbitrary remote response bodies.
        raise RuntimeError(f"CurseForge returned HTTP {error.code} for {endpoint}.") from None


def upload(token, path, data, metadata):
    boundary = uuid.uuid4().hex
    parts = [
        f"--{boundary}\r\nContent-Disposition: form-data; name=\"metadata\"\r\n"
        "Content-Type: application/json\r\n\r\n".encode("utf-8"),
        json.dumps(metadata, ensure_ascii=False).encode("utf-8"),
        (f"\r\n--{boundary}\r\nContent-Disposition: form-data; name=\"file\"; filename=\"{path.name}\"\r\n"
         "Content-Type: application/zip\r\n\r\n").encode("utf-8"),
        data,
        f"\r\n--{boundary}--\r\n".encode("utf-8"),
    ]
    result = api_json(token, f"/projects/{PROJECT_ID}/upload-file", b"".join(parts),
                      f"multipart/form-data; boundary={boundary}")
    if not isinstance(result, dict) or not isinstance(result.get("id"), int):
        raise RuntimeError("Upload response did not contain a file ID. Check the author dashboard before retrying.")
    print(f"CurseForge file ID: {result['id']}. Awaiting CurseForge processing/moderation.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dry-run", action="store_true", help="Validate locally without contacting CurseForge")
    parser.add_argument("--release-type", choices=("alpha", "beta", "release"))
    args = parser.parse_args()
    path, data, version, game_version = load_package()
    release_type, changelog = publication(version, args.release_type)
    print(f"Project {PROJECT_ID} | {path.name} | WoW {game_version} | {release_type}")
    if args.dry_run or os.environ.get("DRY_RUN", "").lower() == "true":
        print("Package and publication metadata validated. No upload attempted.")
        return
    token = os.environ.get("CURSEFORGE_API_TOKEN")
    if not token:
        raise ValueError("Set the GitHub Actions secret CURSEFORGE_API_TOKEN before publishing.")
    versions = api_json(token, "/game/versions")
    matches = [entry for entry in versions if entry.get("name") == game_version]
    if len(matches) != 1 or not isinstance(matches[0].get("id"), int):
        raise ValueError(f"CurseForge did not return one unambiguous version ID for WoW {game_version}.")
    metadata = {
        "displayName": f"Salon Addon {version} ({release_type})",
        "changelog": changelog,
        "changelogType": "markdown",
        "gameVersions": [matches[0]["id"]],
        "releaseType": release_type,
        "isMarkedForManualRelease": False,
    }
    upload(token, path, data, metadata)


if __name__ == "__main__":
    main()

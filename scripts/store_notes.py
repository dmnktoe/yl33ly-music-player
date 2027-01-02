import argparse
import base64
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CHANGELOG = ROOT / "CHANGELOG.md"
VERSION = ROOT / "version.txt"
API = os.environ.get("APP_STORE_CONNECT_URL", "https://api.appstoreconnect.apple.com")
BUNDLE_ID = "dev.yl33ly.Music"
LOCALE = "en-US"
LIMIT = 4000
SCOPES = {"IOS": {"ios", "iphone and ipad", "iphone", "ipad"}, "MAC_OS": {"mac", "macos"}}
EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}
BUILD_ATTEMPTS = 60
BUILD_INTERVAL = 30

HEADING = re.compile(r"## \[?([^\]\s]+)")
SCOPE = re.compile(r"\*\*([^*]+):\*\*\s*")
REFERENCES = re.compile(r"(\s\(\[[^\]]*\]\([^)]*\)\))+$")
LINK = re.compile(r"\[([^\]]*)\]\([^)]*\)")


class RequestFailed(Exception):
    def __init__(self, status, text):
        super().__init__(f"App Store Connect answered {status}: {text}")
        self.status = status


def entry(text, platform):
    scope = SCOPE.match(text)
    if scope:
        name = scope.group(1).lower()
        if any(name in names for other, names in SCOPES.items() if other != platform):
            return None
        if name in SCOPES[platform]:
            text = text[scope.end():]
    text = LINK.sub(r"\1", REFERENCES.sub("", text.strip())).replace("**", "").replace("`", "")
    if text and not any(letter.isupper() for letter in text.split()[0]):
        text = text[0].upper() + text[1:]
    return text


def notes(changelog, version, platform):
    blocks = []
    title = None
    items = []
    summary = []
    is_wanted = False

    def finish():
        if items:
            blocks.append("\n".join([title, *(f"• {item}" for item in items)]))
        items.clear()

    for line in changelog.splitlines():
        line = line.strip()
        if line.startswith("## "):
            if is_wanted:
                break
            heading = HEADING.match(line)
            is_wanted = heading is not None and heading.group(1) == version
        elif not is_wanted or not line:
            continue
        elif line.startswith("### "):
            finish()
            title = line[4:]
        elif line.startswith(("* ", "- ")) and title:
            item = entry(line[2:], platform)
            if item:
                items.append(item)
        elif title is None:
            summary.append(line)
    finish()
    return shorten("\n\n".join([" ".join(summary), *blocks] if summary else blocks))


def shorten(text):
    if len(text) <= LIMIT:
        return text
    return text[:LIMIT - 2].rsplit("\n", 1)[0] + "\n…"


def encoded(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def raw_signature(der):
    numbers = []
    position = 2
    for _ in range(2):
        length = der[position + 1]
        number = der[position + 2:position + 2 + length]
        numbers.append(number.lstrip(b"\0").rjust(32, b"\0"))
        position += 2 + length
    return b"".join(numbers)


def token():
    now = int(time.time())
    header = {"alg": "ES256", "kid": os.environ["API_KEY_ID"], "typ": "JWT"}
    claims = {"iss": os.environ["API_ISSUER_ID"], "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"}
    message = ".".join(encoded(json.dumps(part).encode()) for part in (header, claims))
    signed = subprocess.run(
        ["openssl", "dgst", "-sha256", "-sign", os.environ["API_KEY_FILE"]],
        input=message.encode(), capture_output=True, check=True,
    )
    return f"{message}.{encoded(raw_signature(signed.stdout))}"


def request(method, path, body=None, **query):
    address = f"{API}/v1/{path}"
    if query:
        address += "?" + urllib.parse.urlencode(query)
    call = urllib.request.Request(address, method=method, data=json.dumps(body).encode() if body else None)
    call.add_header("Authorization", f"Bearer {token()}")
    call.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(call, timeout=60) as response:
            data = response.read()
    except urllib.error.HTTPError as error:
        raise RequestFailed(error.code, error.read().decode(errors="replace")) from error
    return json.loads(data)["data"] if data else None


def find(path, **query):
    return request("GET", path, **query)


def resource(kind, attributes, parent=None, parent_kind=None, parent_id=None):
    data = {"type": kind, "attributes": attributes}
    if parent:
        data["relationships"] = {parent: {"data": {"type": parent_kind, "id": parent_id}}}
    return {"data": data}


def update(kind, identifier, attributes):
    body = resource(kind, attributes)
    body["data"]["id"] = identifier
    return request("PATCH", f"{kind}/{identifier}", body)


def fill(kind, items, values):
    filled = []
    for item in items:
        missing = {key: value for key, value in values.items() if value and not item["attributes"].get(key)}
        if missing:
            update(kind, item["id"], missing)
            filled.append(item["attributes"].get("locale", item["id"]))
    return filled


def wait_for_build(app, number, platform):
    for attempt in range(BUILD_ATTEMPTS):
        if attempt:
            time.sleep(BUILD_INTERVAL)
        builds = find("builds", **{
            "filter[app]": app, "filter[version]": number, "filter[preReleaseVersion.platform]": platform,
        })
        if builds:
            return builds[0]["id"]
    sys.exit(f"Build {number} didn't appear in App Store Connect.")


def write_testflight(app, number, platform, text):
    build = wait_for_build(app, number, platform)
    kind = "betaBuildLocalizations"
    localizations = find(f"builds/{build}/{kind}")
    if localizations:
        filled = fill(kind, localizations, {"whatsNew": text})
    else:
        request("POST", kind, resource(kind, {"locale": LOCALE, "whatsNew": text}, "build", "builds", build))
        filled = [LOCALE]
    print(f"TestFlight: notes written for {', '.join(filled) or 'no language, all have some already'}")


def editable_version(app, version, platform):
    versions = find(f"apps/{app}/appStoreVersions", **{"filter[platform]": platform, "limit": 50})
    found = next((item for item in versions if item["attributes"]["versionString"] == version), None)
    if found is None:
        draft = next((item for item in versions if item["attributes"]["appVersionState"] in EDITABLE), None)
        if draft:
            number = draft["attributes"]["versionString"]
            print(f"::warning::App Store: version {number} is still being prepared, so {version} wasn't created.")
            return None
        attributes = {"platform": platform, "versionString": version}
        found = request("POST", "appStoreVersions", resource("appStoreVersions", attributes, "app", "apps", app))
        print(f"App Store: version {version} created as a draft")
    elif found["attributes"]["appVersionState"] not in EDITABLE:
        print(f"App Store: version {version} can no longer be changed")
        return None
    return found


def write_store(app, version, platform, text):
    found = editable_version(app, version, platform)
    if found is None:
        return
    kind = "appStoreVersionLocalizations"
    filled = fill(kind, find(f"appStoreVersions/{found['id']}/{kind}"), {"whatsNew": text})
    print(f"App Store: notes written for {', '.join(filled) or 'no language, all have some already'}")


def app_id():
    apps = find("apps", **{"filter[bundleId]": BUNDLE_ID})
    if not apps:
        sys.exit(f"App Store Connect has no app {BUNDLE_ID}.")
    return apps[0]["id"]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--platform", choices=sorted(SCOPES), required=True)
    parser.add_argument("--version", default=VERSION.read_text().strip())
    parser.add_argument("--build")
    arguments = parser.parse_args()

    text = notes(CHANGELOG.read_text(), arguments.version, arguments.platform)
    if not text:
        print(f"::warning::The changelog has no notes for {arguments.version} on {arguments.platform}.")
        return
    print(text)
    if not arguments.build:
        return
    app = app_id()
    write_testflight(app, arguments.build, arguments.platform, text)
    try:
        write_store(app, arguments.version, arguments.platform, text)
    except RequestFailed as error:
        if error.status != 409:
            raise
        print(f"::warning::App Store: the notes for {arguments.version} weren't accepted. {error}".replace("\n", " "))


if __name__ == "__main__":
    main()

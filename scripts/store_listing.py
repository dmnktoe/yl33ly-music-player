import argparse
import hashlib
import json
import os
import sys
import time
import urllib.error
import urllib.request
from datetime import date
from pathlib import Path

from store_notes import (
    EDITABLE, LOCALE, ROOT, SCOPES, VERSION, RequestFailed, app_id, editable_version, fill, find, request, resource, update,
)

LISTING = ROOT / "store" / "listing.json"
SET_LIMIT = 10
PROCESSING_ATTEMPTS = 60
PROCESSING_INTERVAL = 5


def report(title, filled):
    print(f"{title}: {'filled for ' + ', '.join(filled) if filled else 'nothing was empty'}")


def review_values(listing):
    values = dict(listing["review"])
    values["contactPhone"] = os.environ.get("APP_REVIEW_PHONE", "")
    if not values["contactPhone"]:
        print("::warning::The phone number of the contact is missing, because the secret APP_REVIEW_PHONE isn't set.")
    return values


def missing_review_values(attributes, listing):
    missing = {key: value for key, value in review_values(listing).items() if value and not attributes.get(key)}
    if "demoAccountName" in missing:
        missing["demoAccountPassword"] = listing["review"]["demoAccountPassword"]
        missing["demoAccountRequired"] = True
    else:
        missing.pop("demoAccountPassword", None)
    return missing


def write_testflight_page(app, listing):
    kind = "betaAppLocalizations"
    localizations = find(f"apps/{app}/{kind}", limit=50)
    if localizations:
        report("TestFlight page", fill(kind, localizations, listing["testFlight"]))
    else:
        attributes = {"locale": LOCALE, **listing["testFlight"]}
        request("POST", kind, resource(kind, attributes, "app", "apps", app))
        report("TestFlight page", [LOCALE])


def write_testflight_review(app, listing):
    details = find(f"apps/{app}/betaAppReviewDetail")
    missing = missing_review_values(details["attributes"], listing)
    if missing:
        update("betaAppReviewDetails", details["id"], missing)
    report("TestFlight review", sorted(missing))


def write_app_information(app, listing):
    infos = find(f"apps/{app}/appInfos")
    draft = next((item for item in infos if item["attributes"].get("state") in EDITABLE), None)
    if draft is None:
        print("App information: can't be changed right now")
        return
    kind = "appInfoLocalizations"
    report("App information", fill(kind, find(f"appInfos/{draft['id']}/{kind}", limit=50), listing["app"]))


def write_version_page(version, listing):
    holder = f"{date.today().year} {listing['copyrightHolder']}"
    fill("appStoreVersions", [version], {"copyright": holder})
    kind = "appStoreVersionLocalizations"
    report("App Store page", fill(kind, localizations_of(version), listing["version"]))


def write_version_review(version, listing):
    kind = "appStoreReviewDetails"
    try:
        details = find(f"appStoreVersions/{version['id']}/appStoreReviewDetail")
    except RequestFailed as error:
        if error.status != 404:
            raise
        details = None
    missing = missing_review_values(details["attributes"] if details else {}, listing)
    if details is None:
        request("POST", kind, resource(kind, missing, "appStoreVersion", "appStoreVersions", version["id"]))
    elif missing:
        update(kind, details["id"], missing)
    report("App Store review", sorted(missing))


def localizations_of(version):
    return find(f"appStoreVersions/{version['id']}/appStoreVersionLocalizations", limit=50)


def upload(path, collection):
    data = path.read_bytes()
    attributes = {"fileName": path.name, "fileSize": len(data)}
    kind = "appScreenshots"
    screenshot = request("POST", kind, resource(kind, attributes, "appScreenshotSet", "appScreenshotSets", collection))
    for operation in screenshot["attributes"]["uploadOperations"]:
        part = data[operation["offset"]:operation["offset"] + operation["length"]]
        call = urllib.request.Request(operation["url"], method=operation["method"], data=part)
        for header in operation["requestHeaders"]:
            call.add_header(header["name"], header["value"])
        try:
            urllib.request.urlopen(call, timeout=120).close()
        except urllib.error.HTTPError as error:
            raise RequestFailed(error.code, f"{path.name} wasn't taken") from error
    update(kind, screenshot["id"], {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()})
    return screenshot["id"]


def wait_until_processed(identifier, name):
    for _ in range(PROCESSING_ATTEMPTS):
        state = request("GET", f"appScreenshots/{identifier}")["attributes"]["assetDeliveryState"]
        if state["state"] == "COMPLETE":
            return
        if state["state"] == "FAILED":
            raise RequestFailed(422, f"{name}: {state.get('errors')}")
        time.sleep(PROCESSING_INTERVAL)
    raise RequestFailed(408, f"{name} wasn't processed in time")


def remove(screenshots):
    for screenshot in screenshots:
        request("DELETE", f"appScreenshots/{screenshot['id']}")


def replace_screenshots(localization, display, paths):
    sets = find(f"appStoreVersionLocalizations/{localization['id']}/appScreenshotSets", limit=50)
    found = next((item for item in sets if item["attributes"]["screenshotDisplayType"] == display), None)
    if found is None:
        found = request("POST", "appScreenshotSets", resource(
            "appScreenshotSets", {"screenshotDisplayType": display},
            "appStoreVersionLocalization", "appStoreVersionLocalizations", localization["id"],
        ))
    previous = find(f"appScreenshotSets/{found['id']}/appScreenshots", limit=50)
    if len(previous) + len(paths) > SET_LIMIT:
        remove(previous)
        previous = []
    uploaded = [(upload(path, found["id"]), path.name) for path in paths]
    for identifier, name in uploaded:
        wait_until_processed(identifier, name)
    remove(previous)


def write_screenshots(version, folder):
    displays = {display.name: sorted(display.glob("*.png")) for display in sorted(folder.iterdir()) if display.is_dir()}
    for localization in localizations_of(version):
        for display, paths in displays.items():
            replace_screenshots(localization, display, paths)
            print(f"Screenshots: {len(paths)} for {display} in {localization['attributes']['locale']}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--platform", choices=sorted(SCOPES), required=True)
    parser.add_argument("--version", default=VERSION.read_text().strip())
    parser.add_argument("--screenshots", type=Path)
    arguments = parser.parse_args()

    app = app_id()
    version = editable_version(app, arguments.version, arguments.platform)
    if arguments.screenshots:
        steps = [lambda: write_screenshots(version, arguments.screenshots / arguments.platform)] if version else []
    else:
        listing = json.loads(LISTING.read_text())
        steps = [
            lambda: write_testflight_page(app, listing),
            lambda: write_testflight_review(app, listing),
            lambda: write_app_information(app, listing),
        ]
        if version:
            steps += [lambda: write_version_page(version, listing), lambda: write_version_review(version, listing)]
    failures = 0
    for step in steps:
        try:
            step()
        except RequestFailed as error:
            failures += 1
            print(f"::error::{error}".replace("\n", " "))
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    main()

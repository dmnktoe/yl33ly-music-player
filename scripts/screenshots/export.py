import argparse
import sys
from pathlib import Path

from PIL import Image

MAC_CANVAS = (3392, 2014)
MAC_CORNER = (96, 62)
MAC_PICTURE = (2400, 1425)
MAC_WEB_PICTURE = (3200, 1900)
SIZES = {"ios": (540, 1174), "ipad": (1600, 1200), "watch": (416, 496)}
WEBP_QUALITY = 82
STORE_MAC_PICTURE = (2880, 1800)
STORE_MAC_BACKGROUND = {"light": "#f5f5f7", "dark": "#161617"}
STORE = {
    "IOS/APP_IPHONE_61": ["ios-home-light", "ios-player-light", "ios-album-light", "ios-artist-light", "ios-home-dark"],
    "IOS/APP_IPAD_PRO_3GEN_129": ["ipad-home-light", "ipad-albums-light", "ipad-statistics-light", "ipad-home-dark"],
    "IOS/APP_WATCH_SERIES_10": ["watch-player", "watch-library", "watch-lists", "watch-favorites"],
    "MAC_OS/APP_DESKTOP": ["mac-home-light", "mac-songs-light", "mac-coverflow-light", "mac-statistics-light", "mac-grid-dark"],
}


def scaled(image, size):
    return image if image.size == size else image.resize(size, Image.Resampling.LANCZOS)


def on_mac_canvas(capture):
    left, top, _, _ = capture.getchannel("A").point(lambda value: 255 if value > 250 else 0).getbbox()
    canvas = Image.new("RGBA", MAC_CANVAS)
    canvas.paste(capture, (MAC_CORNER[0] - left, MAC_CORNER[1] - top))
    return canvas


def save(image, docs, name):
    image.save(docs / f"{name}.png", optimize=True)


def save_web(image, docs, name):
    target = docs / "media" / f"{name}.webp"
    if target.exists():
        image.save(target, quality=WEBP_QUALITY, method=6)


def export_picture(source, docs):
    name = source.stem
    kind = name.split("-")[0]
    image = Image.open(source).convert("RGBA")
    if kind == "mac":
        image = on_mac_canvas(image)
        save(scaled(image, MAC_PICTURE), docs, name)
        image = scaled(image, MAC_WEB_PICTURE)
    else:
        if kind == "ipad" and image.height > image.width:
            image = image.transpose(Image.Transpose.ROTATE_90)
        image = scaled(image, SIZES[kind])
        if kind == "watch":
            image = image.convert("RGB")
        save(image, docs, name)
    save_web(image, docs, name)


def store_picture(sources, name):
    kind = name.split("-")[0]
    image = Image.open(sources.get(f"store-{name}", sources[name])).convert("RGBA")
    if kind != "mac":
        return image.transpose(Image.Transpose.ROTATE_90) if kind == "ipad" and image.height > image.width else image
    canvas = Image.new("RGBA", STORE_MAC_PICTURE, STORE_MAC_BACKGROUND[name.split("-")[-1]])
    window = scaled(image, (STORE_MAC_PICTURE[0], round(image.height * STORE_MAC_PICTURE[0] / image.width)))
    canvas.alpha_composite(window, (0, (STORE_MAC_PICTURE[1] - window.height) // 2))
    return canvas


def is_empty(source):
    return all(low == high for low, high in Image.open(source).convert("RGB").getextrema())


def export_store(sources, folder):
    for display, names in STORE.items():
        (folder / display).mkdir(parents=True, exist_ok=True)
        for position, name in enumerate(names, start=1):
            store_picture(sources, name).convert("RGB").save(folder / display / f"{position:02}-{name}.png")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("raw", type=Path)
    parser.add_argument("--store", type=Path)
    arguments = parser.parse_args()
    root = Path(__file__).resolve().parents[2]
    sources = {source.stem: source for source in sorted(arguments.raw.rglob("*.png"))}
    empty = [name for name, source in sources.items() if not name.startswith("failed-") and is_empty(source)]
    if empty:
        sys.exit(f"Nothing is on these pictures: {', '.join(empty)}")
    for source in sources.values():
        if source.stem.startswith(("failed-", "store-")):
            continue
        export_picture(source, root / "docs")
        print(source.stem)
    if arguments.store:
        export_store(sources, arguments.store)


if __name__ == "__main__":
    main()

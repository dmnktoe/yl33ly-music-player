import argparse
from pathlib import Path

from PIL import Image, ImageChops, ImageStat

MAC_CANVAS = (3200, 1900)
MAC_CORNER = (95, 59)
MAC_PICTURE = (2400, 1425)
SIZES = {"ios": (540, 1174), "ipad": (1600, 1200), "watch": (416, 496)}
DUO_HEIGHT = 1002
ICON_SIZE = (512, 512)
PREVIEW_SIZE = (180, 180)
ICON_TOLERANCE = 2
WEBP_QUALITY = 82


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


def differs(image, target):
    if not target.exists():
        return True
    with Image.open(target) as current:
        if current.size != image.size:
            return True
        difference = ImageChops.difference(current.convert("RGBA"), image)
    return max(ImageStat.Stat(difference).mean) > ICON_TOLERANCE


def export_picture(source, docs):
    name = source.stem
    kind = name.split("-")[0]
    image = Image.open(source).convert("RGBA")
    if kind == "mac":
        image = on_mac_canvas(image)
        save(scaled(image, MAC_PICTURE), docs, name)
    else:
        if kind == "ipad" and image.height > image.width:
            image = image.transpose(Image.Transpose.ROTATE_90)
        if kind == "duo":
            size = (round(image.width * DUO_HEIGHT / image.height), DUO_HEIGHT)
        else:
            size = SIZES[kind]
        image = scaled(image, size)
        if kind == "watch":
            image = image.convert("RGB")
        save(image, docs, name)
    save_web(image, docs, name)


def export_icon(source, root):
    _, name, look = source.stem.split("-")
    image = Image.open(source).convert("RGBA")
    is_dark = look == "Dark"
    preview = root / f"yl33ly-music/IconPreviews.xcassets/Preview-{name}.imageset/{'dark' if is_dark else 'light'}.png"
    targets = [(preview, PREVIEW_SIZE)]
    if name == "cd":
        brand = root / "yl33ly-music/Assets.xcassets/BrandIcon.imageset"
        if is_dark:
            targets += [(root / "docs/icon-dark.png", ICON_SIZE), (brand / "icon-dark.png", ICON_SIZE)]
        else:
            targets += [
                (root / "docs/icon.png", ICON_SIZE), (root / "docs/icon-mac.png", ICON_SIZE),
                (root / "docs/media/icon.webp", ICON_SIZE), (brand / "icon.png", ICON_SIZE),
            ]
    for target, size in targets:
        picture = scaled(image, size)
        if differs(picture, target):
            options = {"quality": WEBP_QUALITY, "method": 6} if target.suffix == ".webp" else {"optimize": True}
            picture.save(target, **options)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("raw", type=Path)
    arguments = parser.parse_args()
    root = Path(__file__).resolve().parents[2]
    for source in sorted(arguments.raw.rglob("*.png")):
        if source.stem.startswith("failed-"):
            continue
        if source.stem.startswith("icon-"):
            export_icon(source, root)
        else:
            export_picture(source, root / "docs")
        print(source.stem)


if __name__ == "__main__":
    main()

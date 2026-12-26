import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "design-tokens/tokens.json"
SWIFT = ROOT / "yl33ly-music-kit/Sources/Tokens/GeneratedTokens.swift"
CSS = ROOT / "docs/tokens.css"
ASSETS = ROOT / "yl33ly-music/Assets.xcassets"
ROOT_FONT_SIZE = 16


def kebab(name):
    return re.sub(r"(?<!^)([A-Z])", r"-\1", name).lower()


def components(value):
    return {
        channel: f"{int(value[start:start + 2], 16) / 255:.3f}"
        for channel, start in (("red", 1), ("green", 3), ("blue", 5))
    }


def number(value):
    return f"{value:g}"


def rem(points):
    return f"{number(points / ROOT_FONT_SIZE)}rem"


def swift_enum(name, kind, values):
    lines = [f"    public static let {key}: {kind} = {number(value)}" for key, value in values.items()]
    return "\n".join([f"public enum {name} {{", *lines, "}"])


def swift_ranks(colors):
    lines = []
    for name, color in colors.items():
        if "asset" not in color:
            channels = ", ".join(f"{channel}: {value}" for channel, value in components(color["light"]).items())
            lines.append(f"    public static let {name} = Color({channels})")
    return "\n".join(["extension Palette {", *lines, "}"])


def swift_elevation(values):
    lines = [
        f"    public static let {name} = Elevation(color: .black.opacity({number(value['opacity'])}), "
        f"radius: {number(value['radius'])}, y: {number(value['y'])})"
        for name, value in values.items()
    ]
    return "\n".join(["extension Elevation {", *lines, "}"])


def swift(tokens):
    app = tokens["app"]
    return "\n\n".join([
        "import SwiftUI",
        swift_ranks(tokens["color"]),
        swift_enum("Spacing", "CGFloat", tokens["spacing"]),
        swift_enum("Radius", "CGFloat", tokens["radius"]),
        swift_enum("CoverMetric", "CGFloat", tokens["cover"]),
        swift_elevation(app["elevation"]),
        swift_enum("Emphasis", "Double", app["emphasis"]),
        swift_enum("Stroke", "CGFloat", app["stroke"]),
        swift_enum("MotionDuration", "TimeInterval", tokens["duration"]),
    ]) + "\n"


def css(tokens):
    groups = [[]]
    for name, color in tokens["color"].items():
        groups[0].append((f"palette-{kebab(name)}", color["light"]))
        if "dark" in color:
            groups[0].append((f"palette-{kebab(name)}-on-dark", color["dark"]))
    groups.append([(f"spacing-{kebab(name)}", rem(value)) for name, value in tokens["spacing"].items()])
    groups.append([(f"radius-{kebab(name)}", f"{number(value)}px") for name, value in tokens["radius"].items()])
    groups.append([(f"cover-{kebab(name)}", f"{number(value)}px") for name, value in tokens["cover"].items()])
    groups.append([(f"duration-{kebab(name)}", f"{number(value)}s") for name, value in tokens["duration"].items()])
    groups.append(list(tokens["web"].items()))
    names = [name for group in groups for name, _ in group]
    repeated = {name for name in names if names.count(name) > 1}
    if repeated:
        sys.exit(f"Defined twice for the website: {', '.join(sorted(repeated))}")
    blocks = ["\n".join(f"  --{name}: {value};" for name, value in group) for group in groups]
    return ":root {\n" + "\n\n".join(blocks) + "\n}\n"


def color_set(color):
    def entry(value, idiom="universal"):
        return {
            "idiom": idiom,
            "color": {"color-space": "srgb", "components": {**components(value), "alpha": "1.000"}},
        }

    colors = [entry(color["light"])]
    if "dark" in color:
        colors.append({**entry(color["dark"]), "appearances": [{"appearance": "luminosity", "value": "dark"}]})
    if "watch" in color:
        colors.append(entry(color["watch"], "watch"))
    return json.dumps({"colors": colors, "info": {"author": "xcode", "version": 1}}, indent=2) + "\n"


def outputs():
    tokens = json.loads(SOURCE.read_text())
    files = {SWIFT: swift(tokens), CSS: css(tokens)}
    for color in tokens["color"].values():
        if "asset" in color:
            files[ASSETS / f"{color['asset']}.colorset/Contents.json"] = color_set(color)
    return files


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    arguments = parser.parse_args()
    stale = [path for path, text in outputs().items() if not path.exists() or path.read_text() != text]
    if arguments.check:
        if stale:
            names = "\n".join(f"  {path.relative_to(ROOT)}" for path in stale)
            sys.exit(f"Out of date, run python3 scripts/tokens.py:\n{names}")
        return
    for path, text in outputs().items():
        if path in stale:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
            print(path.relative_to(ROOT))


if __name__ == "__main__":
    main()

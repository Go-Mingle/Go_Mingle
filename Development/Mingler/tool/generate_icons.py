"""Draws the GoMingle app icon for Android, iOS and web from the brand mark.

The mark is the round table with guests and one open seat, the same as the
portals' favicon and the in-app GmMark. Icons never have a white margin:
- where the system cuts the shape itself (Android adaptive icons, iOS, the Play
  Store and maskable web icons) the square is filled edge to edge with the dark
  brand colour, and the phone rounds it;
- where the file is the final shape (legacy Android icons, web icons) it is a
  smooth squircle with transparent corners, never sharp square corners.
Staging and development builds carry a small STG / DEV label so they can be
told apart on a phone.

    pip install cairosvg
    python3 Development/Mingler/tool/generate_icons.py

Run it from anywhere; it writes into the Mingler project next to this file.
"""

from __future__ import annotations

import io
import json
import math
from pathlib import Path

import cairosvg
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
BG = "#14102A"
CORAL, AMBER, MINT = "#FF5A44", "#FFB547", "#3FD6B4"

# The mark in a 64-unit box, centred on (32, 32); it reaches 30 units out.
SEATS = [(32, 7, AMBER), (53.7, 19.5, MINT), (53.7, 44.5, AMBER), (32, 57, MINT), (10.3, 44.5, AMBER)]
OPEN_SEAT = (10.3, 19.5)


def mark(cx: float, cy: float, diameter: float, mono: str | None = None) -> str:
    """SVG for the mark, `diameter` across its outer seats, centred on (cx, cy)."""
    s = diameter / 60
    parts = [f'<g transform="translate({cx - 32 * s} {cy - 32 * s}) scale({s})">']
    parts.append(f'<circle cx="32" cy="32" r="14" fill="none" stroke="{mono or CORAL}" stroke-width="6"/>')
    for x, y, colour in SEATS:
        parts.append(f'<circle cx="{x}" cy="{y}" r="5" fill="{mono or colour}"/>')
    ox, oy = OPEN_SEAT
    parts.append(f'<circle cx="{ox}" cy="{oy}" r="4" fill="none" stroke="{mono or AMBER}" stroke-width="2.4"/>')
    parts.append("</g>")
    return "".join(parts)


def label(cx: float, top: float, height: float, text: str) -> str:
    """A small coral pill with STG / DEV."""
    width = height * 2.6
    return (
        f'<rect x="{cx - width / 2}" y="{top}" width="{width}" height="{height}" rx="{height / 2}" fill="{CORAL}"/>'
        f'<text x="{cx}" y="{top + height * 0.73}" text-anchor="middle" font-family="Poppins" font-weight="700" '
        f'font-size="{height * 0.62}" letter-spacing="{height * 0.04}" fill="{BG}">{text}</text>'
    )


def squircle(size: float, exponent: float = 5.0, steps: int = 720) -> str:
    """A superellipse filling the square: continuous, smooth corners like the phones' own icon masks."""
    r = size / 2
    points = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        cos, sin = math.cos(t), math.sin(t)
        x = r + r * math.copysign(abs(cos) ** (2 / exponent), cos)
        y = r + r * math.copysign(abs(sin) ** (2 / exponent), sin)
        points.append(f"{x:.2f},{y:.2f}")
    return "M" + " L".join(points) + " Z"


def svg(size: float, body: str, background: bool = True, rounded: bool = False) -> str:
    if not background:
        bg = ""
    elif rounded:
        bg = f'<path d="{squircle(size)}" fill="{BG}"/>'
    else:
        bg = f'<rect width="{size}" height="{size}" fill="{BG}"/>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">{bg}{body}</svg>'


def full_icon(flavor: str | None, rounded: bool = False) -> str:
    """The whole icon on a 1024 square. `rounded` gives it its own smooth squircle shape."""
    if flavor is None:
        return svg(1024, mark(512, 512, 600), rounded=rounded)
    return svg(1024, mark(512, 440, 500) + label(512, 740, 150, flavor), rounded=rounded)


def adaptive_foreground(flavor: str | None, mono: bool = False) -> str:
    """Android 8+ foreground on a 108 dp canvas: keep it inside the 66 dp safe circle."""
    colour = "#FFFFFF" if mono else None
    if flavor is None or mono:
        return svg(108, mark(54, 54, 56, colour), background=False)
    return svg(108, mark(54, 47, 42, colour) + label(54, 71, 12, flavor), background=False)


def png(svg_text: str, size: int, opaque: bool = True) -> Image.Image:
    data = cairosvg.svg2png(bytestring=svg_text.encode(), output_width=size, output_height=size)
    image = Image.open(io.BytesIO(data)).convert("RGBA")
    if opaque:
        solid = Image.new("RGB", image.size, BG)
        solid.paste(image, mask=image.split()[3])
        return solid
    return image


def save(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path)


ANDROID_DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
ADAPTIVE_XML = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
"""
COLORS_XML = f"""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <!-- GoMingle dark brand colour: behind the app icon and the launch screen. -->
    <color name="ic_launcher_background">{BG}</color>
</resources>
"""


def android(source_set: str, flavor: str | None) -> None:
    res = ROOT / "android/app/src" / source_set / "res"
    for density, scale in ANDROID_DENSITIES.items():
        folder = res / f"mipmap-{density}"
        save(png(full_icon(flavor, rounded=True), round(48 * scale), opaque=False), folder / "ic_launcher.png")
        save(png(adaptive_foreground(flavor), round(108 * scale), opaque=False), folder / "ic_launcher_foreground.png")
        save(png(adaptive_foreground(flavor, mono=True), round(108 * scale), opaque=False), folder / "ic_launcher_monochrome.png")
    (res / "mipmap-anydpi-v26").mkdir(parents=True, exist_ok=True)
    (res / "mipmap-anydpi-v26/ic_launcher.xml").write_text(ADAPTIVE_XML)
    (res / "values").mkdir(parents=True, exist_ok=True)
    (res / "values/ic_launcher_colors.xml").write_text(COLORS_XML)
    store = ROOT / "android/app/src" / source_set / "ic_launcher-playstore.png"
    if store.exists() or source_set == "main":
        save(png(full_icon(flavor), 512), store)


def ios(set_name: str, flavor: str | None) -> None:
    folder = ROOT / "ios/Runner/Assets.xcassets" / f"{set_name}.appiconset"
    contents = json.loads((folder / "Contents.json").read_text())
    master = png(full_icon(flavor), 1024)  # iOS icons must have no alpha channel
    for entry in contents["images"]:
        name = entry.get("filename")
        if not name:
            continue
        points = float(entry["size"].split("x")[0])
        factor = int(entry["scale"].rstrip("x"))
        save(master.resize((round(points * factor),) * 2, Image.LANCZOS), folder / name)


def web() -> None:
    for name, size, rounded in [
        ("Icon-192.png", 192, True),
        ("Icon-512.png", 512, True),
        ("Icon-maskable-192.png", 192, False),
        ("Icon-maskable-512.png", 512, False),
    ]:
        save(png(full_icon(None, rounded=rounded), size, opaque=not rounded), ROOT / "web/icons" / name)
    save(png(full_icon(None, rounded=True), 32, opaque=False), ROOT / "web/favicon.png")


def main() -> None:
    (ROOT / "assets/brand").mkdir(parents=True, exist_ok=True)
    (ROOT / "assets/brand/app_icon.svg").write_text(full_icon(None))
    for source_set, set_name, flavor in [("main", "AppIcon", None), ("staging", "AppIcon-stg", "STG"), ("development", "AppIcon-dev", "DEV")]:
        android(source_set, flavor)
        ios(set_name, flavor)
    web()
    print("App icons written for Android (main, staging, development), iOS and web.")


if __name__ == "__main__":
    main()

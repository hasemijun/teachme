"""Writes the TeachMe app icon as SVG files (source artwork).

The icon: an off-white phone with a check mark on its screen and an orange
graduation cap on top, on the app's slate-blue background.

Run:  python3 tool/make_icon.py assets/icon
Then render the PNGs with tool/render_icons.js (see docs/DEVELOPMENT.md, "App icon").
"""
import pathlib
import sys

BLUE = "#4B607F"
BLUE_DARK = "#34465F"
CREAM = "#E8D8C9"
ORANGE = "#F3701E"
INK = "#1F1D1B"

# All artwork is drawn on a 108 x 108 canvas, the Android adaptive-icon
# size. Everything important stays inside the central safe circle
# (radius 33), so any launcher mask shape keeps it.
FOREGROUND = f"""
  <!-- phone -->
  <rect x="38" y="35" width="32" height="47" rx="6" fill="{CREAM}"/>
  <rect x="41.5" y="41" width="25" height="33" rx="2.5" fill="{BLUE_DARK}"/>
  <circle cx="54" cy="78" r="1.6" fill="{BLUE_DARK}"/>
  <!-- check on the screen -->
  <circle cx="54" cy="57.5" r="8.5" fill="{ORANGE}"/>
  <path d="M50 57.6 l2.9 2.9 l5.4 -5.6" fill="none" stroke="{INK}"
        stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"/>
  <!-- graduation cap -->
  <path d="M54 23 L71 30.5 L54 38 L37 30.5 Z" fill="{ORANGE}"/>
  <path d="M45 34.5 V39.5 Q54 44 63 39.5 V34.5 L54 38.5 Z" fill="#C9561A"/>
  <path d="M54 30.5 L66.5 34 V41" fill="none" stroke="{INK}"
        stroke-width="1.3" stroke-linecap="round"/>
  <circle cx="66.5" cy="42" r="1.7" fill="{INK}"/>
"""


def svg(body: str, background: str = "") -> str:
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108" '
        'width="108" height="108">' + background + body + "</svg>"
    )


def main(out_dir: str) -> None:
    out = pathlib.Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    full_bg = f'<rect width="108" height="108" fill="{BLUE}"/>'
    # Legacy icons (Android 7 and older) are drawn at 1.3x zoom inside a
    # rounded square / circle so they fill the icon like adaptive ones do.
    zoom = '<g transform="translate(54 54) scale(1.28) translate(-54 -52.5)">'
    square = (
        f'<rect x="4" y="4" width="100" height="100" rx="22" fill="{BLUE}"/>'
        + zoom + FOREGROUND + "</g>"
    )
    rnd = (
        f'<circle cx="54" cy="54" r="50" fill="{BLUE}"/>'
        + zoom + FOREGROUND + "</g>"
    )
    files = {
        "icon_foreground.svg": svg(FOREGROUND),
        "icon_full.svg": svg(FOREGROUND, full_bg),  # store listing / README
        "icon_legacy.svg": svg(square),
        "icon_legacy_round.svg": svg(rnd),
    }
    for name, text in files.items():
        (out / name).write_text(text, encoding="utf-8")
        print("wrote", out / name)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/icon")

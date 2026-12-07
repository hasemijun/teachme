"""Draws the TeachMe context diagram (level-0 data flow diagram) as SVG.

Style: the whole system is one large circle; the users are external
entities (boxes); every data flow is its own arrow with a small label.
Pink labels are data from a user to the system, green labels are data from
the system back to a user.

Run:  python3 tool/make_context_diagram.py docs/context-diagram.svg
"""
import math
import sys
from html import escape

OUT = sys.argv[1] if len(sys.argv) > 1 else "docs/context-diagram.svg"

FONT = "Arial, 'Liberation Sans', Helvetica, sans-serif"
LINE = "#1F1F1F"
CIRCLE = "#DAE8FC"
ENTITY_FILL, ENTITY_LINE = "#FFE6CC", "#D79B00"
IN_FILL, IN_LINE = "#F8CECC", "#B85450"     # user -> system
OUT_FILL, OUT_LINE = "#D5E8D4", "#82B366"   # system -> user
LABEL_SIZE = 12.5
ROW = 22

# ── data flows ───────────────────────────────────────────────────────────
GUEST_IN = [
    "Continue as guest",
    "Open lessons",
    "Listen to narration",
    "Do practice tasks",
    "Ask for a hint",
    "View progress",
    "Change language / display size",
    "Create account from guest",
    "Leave guest profile",
]
GUEST_OUT = [
    "Guest session started",
    "Lesson steps displayed",
    "Narration played",
    "Practice phone displayed",
    "Hint and feedback shown",
    "Progress displayed",
    "Settings applied",
    "Account created confirmation",
    "Guest data erased",
]
REG_IN = [
    "Create an account",
    "Login account",
    "View homepage",
    "Continue lesson",
    "Open lesson",
    "Listen to narration",
    "Start practice",
    "Do practice tasks",
    "Ask for a hint",
    "Practice again",
    "View progress",
    "Erase progress",
    "Edit name",
    "Change PIN",
    "Change language",
    "Change display size",
    "View help / FAQ",
    "Logout account",
]
REG_OUT = [
    "Account creation confirmation",
    "Login success / error message",
    "Homepage displayed",
    "Lesson list displayed",
    "Lesson steps displayed",
    "Narration played",
    "Practice phone displayed",
    "Hint highlighted",
    "Mistake feedback shown",
    "Practice score displayed",
    "Progress displayed",
    "Progress erased confirmation",
    "Name updated confirmation",
    "PIN changed confirmation",
    "Language switched",
    "Display size updated",
    "Help / FAQ displayed",
    "Logged out",
]

# ── text measuring (for label box widths) ───────────────────────────────
try:
    from PIL import ImageFont
    _font = ImageFont.truetype(
        "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
        int(LABEL_SIZE * 4))

    def text_w(s):
        return _font.getlength(s) / 4
except Exception:  # pragma: no cover
    def text_w(s):
        return len(s) * LABEL_SIZE * 0.55

# ── layout ───────────────────────────────────────────────────────────────
W, H = 2040, 960
CX, CY, R = 900, 470, 275
GBOX = (40, 420, 260, 520)          # guest box: x0, y0, x1, y1
RBOX = (1660, 400, 2000, 540)       # registered box
G_LABEL_X = 300                     # guest labels: left edge
R_LABEL_RIGHT = 1470                # registered labels: right edge

out = []
add = out.append


def circle_x(y, side):
    """x on the circle at height y (side -1 = left, +1 = right)."""
    return CX + side * math.sqrt(max(R * R - (y - CY) ** 2, 0))


def circle_y(x, side):
    """y on the circle at x (side -1 = top, +1 = bottom)."""
    return CY + side * math.sqrt(max(R * R - (x - CX) ** 2, 0))


def polyline(points, head_at_end=True):
    d = " ".join(f"{x:.1f},{y:.1f}" for x, y in points)
    marker = 'marker-end="url(#a)"' if head_at_end else 'marker-start="url(#a)"'
    add(f'<polyline points="{d}" fill="none" stroke="{LINE}" '
        f'stroke-width="1.1" {marker}/>')


def label(x, y, s, incoming, anchor="start"):
    w = text_w(s) + 12
    h = 17
    x0 = x if anchor == "start" else x - w
    fill, stroke = (IN_FILL, IN_LINE) if incoming else (OUT_FILL, OUT_LINE)
    add(f'<rect x="{x0:.1f}" y="{y - h / 2:.1f}" width="{w:.1f}" height="{h}" '
        f'fill="{fill}" stroke="{stroke}" stroke-width="1"/>')
    add(f'<text x="{x0 + w / 2:.1f}" y="{y + 4.3:.1f}" font-family="{FONT}" '
        f'font-size="{LABEL_SIZE}" fill="#111" text-anchor="middle">'
        f'{escape(s)}</text>')


def lanes(n, a, b):
    """n evenly spaced x positions between a and b."""
    if n == 0:
        return []
    if n == 1:
        return [(a + b) / 2]
    return [a + (b - a) * i / (n - 1) for i in range(n)]


add(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" '
    f'viewBox="0 0 {W} {H}">')
add('<defs><marker id="a" viewBox="0 0 10 10" refX="9" refY="5" '
    'markerWidth="7" markerHeight="7" orient="auto-start-reverse">'
    f'<path d="M0 1 L10 5 L0 9 Z" fill="{LINE}"/></marker></defs>')
add(f'<rect width="{W}" height="{H}" fill="#fff"/>')

# ── guest users (left): every row lies within the circle's height ─────────
g_rows = [(s, True) for s in GUEST_IN] + [(s, False) for s in GUEST_OUT]
gy0 = CY - (len(g_rows) - 1) * ROW / 2
gx0, gy_top, gx1, gy_bot = GBOX
above = [i for i in range(len(g_rows)) if gy0 + i * ROW < gy_top + 8]
below = [i for i in range(len(g_rows)) if gy0 + i * ROW > gy_bot - 8]
lane_above = dict(zip(above, lanes(len(above), gx0 + 14, gx1 - 30)))
lane_below = dict(zip(below, reversed(lanes(len(below), gx0 + 14, gx1 - 30))))
for i, (s, incoming) in enumerate(g_rows):
    y = gy0 + i * ROW
    end = (circle_x(y, -1), y)
    if i in lane_above:
        pts = [(lane_above[i], gy_top), (lane_above[i], y), end]
    elif i in lane_below:
        pts = [(lane_below[i], gy_bot), (lane_below[i], y), end]
    else:
        pts = [(gx1, y), end]
    polyline(pts if incoming else list(reversed(pts)))
    label(G_LABEL_X, y, s, incoming)

# ── registered users (right) ────────────────────────────────────────────
r_rows = [(s, True) for s in REG_IN] + [(s, False) for s in REG_OUT]
ry0 = CY - (len(r_rows) - 1) * ROW / 2
rx0, ry_top, rx1, ry_bot = RBOX
ys = [ry0 + i * ROW for i in range(len(r_rows))]

# circle end: inside the circle's height go straight in; above/below the
# circle, drop down (or up) onto the top (or bottom) of the circle.
c_top = [i for i, y in enumerate(ys) if y < CY - R + 14]
c_bot = [i for i, y in enumerate(ys) if y > CY + R - 14]
# Lanes stay just left of the middle of the circle, so these drops cross
# neither the straight lines on the right nor the guest lines on the left.
top_lane = dict(zip(c_top, lanes(len(c_top), CX - 180, CX - 25)))
bot_lane = dict(zip(c_bot, reversed(lanes(len(c_bot), CX - 180, CX - 25))))

# entity end: inside the box's height go straight in; otherwise turn down
# (or up) into the top (or bottom) of the box, outermost rows furthest right.
e_top = [i for i, y in enumerate(ys) if y < ry_top + 10]
e_bot = [i for i, y in enumerate(ys) if y > ry_bot - 10]
e_top_lane = dict(zip(e_top, reversed(lanes(len(e_top), rx0 + 16, rx1 - 16))))
e_bot_lane = dict(zip(e_bot, lanes(len(e_bot), rx0 + 16, rx1 - 16)))

for i, ((s, incoming), y) in enumerate(zip(r_rows, ys)):
    # system side
    if i in top_lane:
        x = top_lane[i]
        sys_pts = [(x, circle_y(x, -1)), (x, y)]
    elif i in bot_lane:
        x = bot_lane[i]
        sys_pts = [(x, circle_y(x, +1)), (x, y)]
    else:
        sys_pts = [(circle_x(y, +1), y)]
    # entity side
    if i in e_top_lane:
        x = e_top_lane[i]
        ent_pts = [(x, y), (x, ry_top)]
    elif i in e_bot_lane:
        x = e_bot_lane[i]
        ent_pts = [(x, y), (x, ry_bot)]
    else:
        ent_pts = [(rx0, y)]
    pts = sys_pts + ent_pts               # from the system to the user
    polyline(list(reversed(pts)) if incoming else pts)
    label(R_LABEL_RIGHT, y, s, incoming, anchor="end")

# ── shapes on top of the lines ──────────────────────────────────────────
add(f'<circle cx="{CX}" cy="{CY}" r="{R}" fill="{CIRCLE}"/>')
for i, t in enumerate(["TeachMe: A Bilingual", "Smartphone Literacy App",
                       "for Older Filipino Adults"]):
    add(f'<text x="{CX}" y="{CY - 18 + i * 22}" font-family="{FONT}" '
        f'font-size="17" font-weight="700" fill="#111" text-anchor="middle">'
        f'{escape(t)}</text>')
for (x0, y0, x1, y1), name in ((GBOX, "Guest Users"), (RBOX, "Registered Users")):
    add(f'<rect x="{x0}" y="{y0}" width="{x1 - x0}" height="{y1 - y0}" '
        f'fill="{ENTITY_FILL}" stroke="{ENTITY_LINE}" stroke-width="1.2"/>')
    add(f'<text x="{(x0 + x1) / 2}" y="{(y0 + y1) / 2 + 6}" font-family="{FONT}" '
        f'font-size="17" fill="#111" text-anchor="middle">{escape(name)}</text>')

# ── legend ───────────────────────────────────────────────────────────────
lx, ly = 40, H - 70
add(f'<rect x="{lx}" y="{ly}" width="26" height="15" fill="{IN_FILL}" '
    f'stroke="{IN_LINE}"/>')
add(f'<text x="{lx + 34}" y="{ly + 12}" font-family="{FONT}" font-size="13" '
    f'fill="#111">Data flow from the user to the system</text>')
add(f'<rect x="{lx}" y="{ly + 26}" width="26" height="15" fill="{OUT_FILL}" '
    f'stroke="{OUT_LINE}"/>')
add(f'<text x="{lx + 34}" y="{ly + 38}" font-family="{FONT}" font-size="13" '
    f'fill="#111">Data flow from the system to the user</text>')

add("</svg>")
open(OUT, "w", encoding="utf-8").write("\n".join(out))
print("wrote", OUT, W, H)

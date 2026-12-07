"""Draws the TeachMe context diagram (level-0 data flow diagram) as SVG.

Gane-Sarson style: the whole app is one process (rounded box), the outside
people and systems are external entities (boxes), and labelled arrows are
the data that flows between them.

Run:  python3 tool/make_context_diagram.py docs/context-diagram.svg
Render to PNG with any browser, or see docs/DEVELOPMENT.md.
"""
import sys
from html import escape

OUT = sys.argv[1] if len(sys.argv) > 1 else "docs/context-diagram.svg"

INK = "#1F1D1B"
MUTED = "#6B6158"
BLUE = "#4B607F"
ORANGE = "#F3701E"
CREAM = "#E8D8C9"
TILE = "#FAF6F2"
BORDER = "#CDBCAB"
SANS = "Inter, 'Helvetica Neue', Arial, sans-serif"

W, H = 1640, 1200
out = []
add = out.append


def text(x, y, s, size=15, weight=400, fill=INK, anchor="start", italic=False):
    style = ' font-style="italic"' if italic else ""
    add(f'<text x="{x}" y="{y}" font-family="{SANS}" font-size="{size}" '
        f'font-weight="{weight}" fill="{fill}" text-anchor="{anchor}"{style}>'
        f"{escape(s)}</text>")


def lines(x, y, items, size=14, gap=19, anchor="start", fill=INK, weight=500):
    for i, s in enumerate(items):
        text(x, y + i * gap, s, size, weight, fill, anchor)


def entity(x, y, w, h, title, sub):
    add(f'<rect x="{x + 4}" y="{y + 5}" width="{w}" height="{h}" rx="6" '
        f'fill="#000" opacity="0.07"/>')
    add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="#fff" '
        f'stroke="{INK}" stroke-width="2.2"/>')
    text(x + w / 2, y + h / 2 - 2, title, 19, 800, INK, "middle")
    text(x + w / 2, y + h / 2 + 22, sub, 13.5, 500, MUTED, "middle")


def arrow(x1, y1, x2, y2, color=INK):
    add(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{color}" '
        f'stroke-width="2.2" marker-end="url(#head)"/>')


add(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" '
    f'viewBox="0 0 {W} {H}">')
add(f'<defs><marker id="head" viewBox="0 0 10 10" refX="9" refY="5" '
    f'markerWidth="9" markerHeight="9" orient="auto-start-reverse">'
    f'<path d="M0 0 L10 5 L0 10 Z" fill="{INK}"/></marker></defs>')
add(f'<rect width="{W}" height="{H}" fill="#fff"/>')

# ── title
text(60, 62, "TeachMe Context Diagram", 30, 800)
text(60, 92, "Level-0 data flow diagram: the TeachMe app as a single process, "
     "and the people and systems it exchanges data with", 16, 400, MUTED)
add(f'<line x1="60" y1="114" x2="{W - 60}" y2="114" stroke="{BORDER}" '
    f'stroke-width="1.5"/>')

# ── the process (centre)
PX, PY, PW, PH = 650, 360, 340, 540
add(f'<rect x="{PX + 5}" y="{PY + 6}" width="{PW}" height="{PH}" rx="26" '
    f'fill="#000" opacity="0.07"/>')
add(f'<rect x="{PX}" y="{PY}" width="{PW}" height="{PH}" rx="26" fill="{TILE}" '
    f'stroke="{BLUE}" stroke-width="3"/>')
add(f'<path d="M{PX},{PY + 60} V{PY + 26} a26,26 0 0 1 26,-26 H{PX + PW - 26} '
    f'a26,26 0 0 1 26,26 V{PY + 60} Z" fill="{BLUE}"/>')
text(PX + PW / 2, PY + 40, "0", 24, 800, "#fff", "middle")
text(PX + PW / 2, PY + 112, "TeachMe App", 28, 800, INK, "middle")
text(PX + PW / 2, PY + 140, "Android phone (Flutter)", 15, 500, MUTED, "middle")
add(f'<line x1="{PX + 30}" y1="{PY + 165}" x2="{PX + PW - 30}" y2="{PY + 165}" '
    f'stroke="{BORDER}" stroke-width="1.5" stroke-dasharray="6 5"/>')
lines(PX + 36, PY + 200, [
    "• Sign in with name + PIN, or as a guest",
    "• Bilingual lessons (Filipino / English)",
    "• Spoken step-by-step instructions",
    "• Practice on a pretend phone",
    "• Hints, feedback and scores",
    "• Progress tracking",
    "• Language and display size settings",
    "• Offline cache; syncs when online",
], size=15, gap=30, weight=500)

# ── external entities
LX, LY, LW, LH = 60, 575, 270, 110                 # learner (left)
DX, DY, DW, DH = 685, 150, 270, 100                # developer (top)
TX, TY, TW, TH = 685, 1030, 270, 100               # text-to-speech (bottom)
AX, AY, AW, AH = 1310, 380, 270, 110               # Firebase Auth (right)
FX, FY, FW, FH = 1310, 770, 270, 110               # Firestore (right)

entity(LX, LY, LW, LH, "Learner", "older adult user or guest")
entity(DX, DY, DW, DH, "Developer", "TeachMe project team")
entity(TX, TY, TW, TH, "Android Text-to-Speech", "the phone's voice engine")
entity(AX, AY, AW, AH, "Firebase Authentication", "Google cloud service")
entity(FX, FY, FW, FH, "Cloud Firestore", "Google cloud database")

# Learner <-> app
y_in, y_out = 610, 650
arrow(LX + LW, y_in, PX, y_in)
arrow(PX, y_out, LX + LW, y_out)
lines(LX + LW + 18, y_in - 66, [
    "Name + 6-digit PIN, or guest start",
    "Taps on lessons and practice phone",
    "Language and display size choices",
], size=13.5)
lines(LX + LW + 18, y_out + 26, [
    "Lesson steps (Filipino / English)",
    "Practice tasks, hints and feedback",
    "Progress and practice scores",
    "Sign-in messages",
], size=13.5)

# Developer -> app (one way: content ships inside app releases)
x_dev = DX + DW / 2
arrow(x_dev, DY + DH, x_dev, PY)
lines(x_dev + 16, DY + DH + 42, [
    "Lesson content and practice",
    "scenarios (in app releases)",
], size=13.5)

# app <-> text-to-speech
x_down, x_up = 770, 870
arrow(x_down, PY + PH, x_down, TY)
arrow(x_up, TY, x_up, PY + PH)
lines(x_down - 16, PY + PH + 50, ["Text to read aloud", "+ chosen language"],
      size=13.5, anchor="end")
lines(x_up + 16, PY + PH + 50, ["Speaking finished", "(or no voice)"],
      size=13.5)

# app <-> Firebase Authentication
y_to, y_from = AY + 35, AY + 75
arrow(PX + PW, y_to, AX, y_to)
arrow(AX, y_from, PX + PW, y_from)
lines(PX + PW + 18, y_to - 66, [
    "Create account / sign in",
    "(hidden address + PIN)",
    "Guest sign-in, PIN change",
], size=13.5)
lines(PX + PW + 18, y_from + 26, [
    "User ID and session",
    "Errors (wrong PIN, too many tries)",
], size=13.5)

# app <-> Cloud Firestore
y_to, y_from = FY + 35, FY + 75
arrow(PX + PW, y_to, FX, y_to)
arrow(FX, y_from, PX + PW, y_from)
lines(PX + PW + 18, y_to - 66, [
    "Profile (name, guest flag)",
    "Lesson progress and scores",
    "Name claim (hashed name)",
], size=13.5)
lines(PX + PW + 18, y_from + 26, [
    "Saved profile and progress",
    "Name lookup (sign-in address)",
], size=13.5)

# ── legend
gx, gy = 60, 940
add(f'<rect x="{gx}" y="{gy}" width="500" height="200" rx="12" fill="#fff" '
    f'stroke="{BORDER}" stroke-width="1.5"/>')
text(gx + 22, gy + 34, "Legend", 16, 800)
add(f'<rect x="{gx + 22}" y="{gy + 54}" width="54" height="34" rx="10" '
    f'fill="{TILE}" stroke="{BLUE}" stroke-width="2.5"/>')
text(gx + 92, gy + 77, "Process: the TeachMe app as one system", 14, 500)
add(f'<rect x="{gx + 22}" y="{gy + 102}" width="54" height="34" rx="4" '
    f'fill="#fff" stroke="{INK}" stroke-width="2"/>')
text(gx + 92, gy + 125, "External entity: a person or outside system", 14, 500)
add(f'<line x1="{gx + 22}" y1="{gy + 166}" x2="{gx + 72}" y2="{gy + 166}" '
    f'stroke="{INK}" stroke-width="2.2" marker-end="url(#head)"/>')
text(gx + 92, gy + 171, "Data flow, labelled with the data that moves", 14, 500)

text(W - 60, H - 30, "Settings (language, display size) are kept on the phone. "
     "Lessons are built into the app.", 13, 500, MUTED, "end")

add("</svg>")
open(OUT, "w", encoding="utf-8").write("\n".join(out))
print("wrote", OUT, W, H)

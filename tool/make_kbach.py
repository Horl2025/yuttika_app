"""គូរក្បាច់ក្បាលកម្មវិធី (assets/images/kbach.webp) ជា vector ដើម ដោយមិនប្រើរូបថត។

ត្រូវការ: pip install playwright pillow  និង Google Chrome
"""
import io
import math
import sys
from pathlib import Path

from PIL import Image
from playwright.sync_api import sync_playwright

W, H = 1200, 480
NIGHT, DARK = "#0E2C73", "#081C4E"
out = []


def add(s):
    out.append(s)


LEAF = (
    "M0,0 C-34,-12 -44,-48 -20,-72 C-8,-84 4,-92 30,-104 "
    "C20,-86 26,-72 32,-54 C40,-28 26,-6 0,0Z"
)


def leaf(x, y, size, angle, flip=1, sides=True):
    """ក្បាច់ភ្ញីទេស៖ ស្លឹកអណ្ដាតភ្លើង មានស្រទាប់ក្នុង។"""
    k = size / 100
    add(f'<g transform="translate({x:.1f},{y:.1f}) rotate({angle:.1f}) scale({k * flip:.3f},{k:.3f})">')
    if sides:
        for a, s, f in ((-58, 0.52, -1), (58, 0.52, 1)):
            add(f'<path d="{LEAF}" transform="translate(0,-6) rotate({a}) scale({s * f},{s})" class="g"/>')
    add(f'<path d="{LEAF}" class="g"/>')
    add(f'<path d="{LEAF}" transform="translate(0,-9) scale(.66)" class="d"/>')
    add(f'<path d="{LEAF}" transform="translate(0,-15) scale(.4)" class="l"/></g>')


def rosette(x, y, r, petals=8):
    add(f'<circle cx="{x}" cy="{y}" r="{r}" class="d"/>')
    for i in range(petals):
        a = 360 / petals * i
        add(
            f'<ellipse cx="{x}" cy="{y - r * .62:.1f}" rx="{r * .27:.1f}" ry="{r * .36:.1f}" '
            f'transform="rotate({a:.1f} {x} {y})" class="g"/>'
        )
    add(f'<circle cx="{x}" cy="{y}" r="{r * .3:.1f}" class="l"/>')


def scroll(cx, cy, r, start, flip=1):
    """ក្បាច់ភ្ញីវល្លិ៍៖ ទងវល្លិ៍រមូរ មានស្លឹកតាមគែម។"""
    turns = 1.55 * 2 * math.pi
    pts = []
    for i in range(121):
        t = i / 120
        a = math.radians(start) + flip * turns * t
        rad = r * (1 - 0.72 * t)
        pts.append((cx + rad * math.cos(a), cy + rad * math.sin(a), a, 13 * (1 - 0.5 * t) * r / 90))
    for i in range(0, 78, 13):
        x, y, a, _ = pts[i]
        leaf(x, y, r * (0.66 - i * 0.003), math.degrees(a) + 90 + flip * 38, flip, sides=False)
    outer = [(x + w * math.cos(a), y + w * math.sin(a)) for x, y, a, w in pts]
    inner = [(x - w * math.cos(a), y - w * math.sin(a)) for x, y, a, w in reversed(pts)]
    add('<path d="M' + " L".join(f"{x:.1f},{y:.1f}" for x, y in outer + inner) + 'Z" class="g"/>')
    add('<path d="M' + " L".join(f"{x:.1f},{y:.1f}" for x, y, _, _ in pts) + '" class="vein"/>')
    rosette(cx, cy, r * 0.3)


def bezier(p, t):
    u = 1 - t
    x, y = (sum(c * q[i] for c, q in zip((u**3, 3 * u * u * t, 3 * u * t * t, t**3), p)) for i in (0, 1))
    dx, dy = (
        sum(c * (b[i] - a[i]) for c, a, b in zip((u * u, 2 * u * t, t * t), p, p[1:])) for i in (0, 1)
    )
    return x, y, math.degrees(math.atan2(dy, dx))


def pendant(x, top, bottom):
    add(f'<rect x="{x - 13}" y="{top}" width="26" height="{bottom - top - 46}" class="g"/>')
    for y in range(int(top) + 16, int(bottom) - 56, 27):
        add(f'<path d="M{x},{y - 10} l9,10 l-9,10 l-9,-10Z" class="d"/>')
    y = bottom - 46
    add(f'<rect x="{x - 21}" y="{y - 5}" width="42" height="11" rx="5" class="l"/>')
    add(f'<path d="M{x - 13},{y + 6} C{x - 14},{y + 24} {x - 28},{y + 28} {x - 28},{y + 38} H{x + 28} '
        f'C{x + 28},{y + 28} {x + 14},{y + 24} {x + 13},{y + 6}Z" class="g"/>')


def half():
    # ធ្នូកម្រងផ្កា ពីកណ្ដាលទៅគែម
    curves = [
        ((548, 300), (520, 175), (400, 128), (290, 168)),
        ((290, 168), (190, 204), (150, 290), (158, 408)),
    ]
    for c, count in zip(curves, (5, 4)):
        for i in range(min(count, 5 if c is curves[0] else 2)):
            x, y, a = bezier(c, (i + 0.55) / count)
            leaf(x, y, 128, a - 180 + (8 if i % 2 else -4), -1)
    path = "M548,300 C520,175 400,128 290,168 C190,204 150,290 158,408"
    add(f'<path d="{path}" class="rope0"/><path d="{path}" class="rope1"/><path d="{path}" class="rope2"/>')
    pendant(352, 176, 470)
    pendant(222, 236, 470)
    scroll(434, 352, 74, -75, 1)
    scroll(287, 350, 50, -110, -1)
    scroll(62, 372, 74, -100, 1)
    leaf(0, 292, 190, 0, 1)
    leaf(74, 288, 130, 14, 1)
    rosette(158, 420, 30)


half()
side = "".join(out)
out.clear()

# ផ្កាឈូកកណ្ដាល ក្នុងស៊ុមស្រួចដូចក្លោងទ្វារប្រាសាទ
add('<path d="M600,36 C640,96 704,150 704,268 C704,352 664,412 600,440 C536,412 496,352 496,268 C496,150 560,96 600,36Z" class="g"/>')
add('<path d="M600,78 C634,126 680,172 680,268 C680,336 648,388 600,412 C552,388 520,336 520,268 C520,172 566,126 600,78Z" class="d"/>')
for angle, size in ((-74, 118), (74, 118), (-48, 142), (48, 142), (-23, 160), (23, 160), (0, 172)):
    k = size / 100
    add(f'<g transform="translate(600,356) rotate({angle}) scale({k})">'
        '<path d="M0,0 C-26,-22 -26,-66 0,-100 C26,-66 26,-22 0,0Z" class="g"/>'
        '<path d="M0,-12 C-13,-28 -13,-58 0,-80 C13,-58 13,-28 0,-12Z" class="l"/></g>')
add('<rect x="540" y="352" width="120" height="16" rx="8" class="l"/>')
add('<path d="M552,368 H648 C644,388 626,398 600,404 C574,398 556,388 552,368Z" class="g"/>')
for s in (-1, 1):
    leaf(600 + s * 56, 462, 96, s * 62, s)
rosette(600, 448, 32)
centre = "".join(out)

beads = "".join(
    f'<path d="M{x},8 l13,13 l-13,13 l-13,-13Z" class="{"l" if i % 2 else "g"}"/>'
    for i, x in enumerate(range(0, W + 1, 30))
)
SVG = f"""<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
<defs>
<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE4A3"/>
<stop offset=".55" stop-color="#F0B53F"/><stop offset="1" stop-color="#B97A22"/></linearGradient>
</defs>
<style>
.g{{fill:url(#gold);stroke:{DARK};stroke-width:3.2;vector-effect:non-scaling-stroke;stroke-linejoin:round}}
.d{{fill:#17409B}} .l{{fill:#FFE9B5}}
.vein{{fill:none;stroke:{DARK};stroke-width:2.4;stroke-dasharray:9 7}}
.rope0,.rope1,.rope2{{fill:none}}
.rope0{{stroke:{DARK};stroke-width:50}} .rope1{{stroke:#E5A733;stroke-width:42}}
.rope2{{stroke:{DARK};stroke-width:27;stroke-linecap:round;stroke-dasharray:.1 34}}
</style>
<rect width="{W}" height="{H}" fill="{NIGHT}"/>
<g>{side}</g><g transform="translate({W},0) scale(-1,1)">{side}</g>{centre}{beads}</svg>"""

target = Path(__file__).resolve().parent.parent / "assets/images/kbach.webp"
with sync_playwright() as p:
    browser = p.chromium.launch(executable_path=sys.argv[1] if len(sys.argv) > 1 else None, args=["--no-sandbox"])
    page = browser.new_page(viewport={"width": W, "height": H})
    page.set_content(f'<body style="margin:0">{SVG}</body>')
    png = page.screenshot()
    browser.close()
Image.open(io.BytesIO(png)).convert("RGB").resize((900, 360), Image.LANCZOS).save(target, quality=88)
print(target, target.stat().st_size)
if len(sys.argv) > 2:
    Path(sys.argv[2]).write_bytes(png)

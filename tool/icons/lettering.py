"""Our own drawing of the word "قرآن": strokes of a broad pen along curves.

Everything is in a 1000 x 1000 square, and drawn S times larger.
"""
import math
from PIL import Image, ImageDraw, ImageFilter

S = 3


def curve(points, n=60):
    """A smooth line through the points (centripetal Catmull-Rom)."""
    p = [points[0], *points, points[-1]]
    p[0] = (2 * points[0][0] - points[1][0], 2 * points[0][1] - points[1][1])
    p[-1] = (2 * points[-1][0] - points[-2][0], 2 * points[-1][1] - points[-2][1])
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        t = [0]
        for u, v in ((a, b), (b, c), (c, d)):
            t.append(t[-1] + max(math.dist(u, v), 1e-6) ** 0.5)
        for k in range(n):
            x = t[1] + (t[2] - t[1]) * k / n
            def mix(u, v, t0, t1):
                w = (x - t0) / (t1 - t0)
                return u[0] + (v[0] - u[0]) * w, u[1] + (v[1] - u[1]) * w
            a1, a2, a3 = mix(a, b, t[0], t[1]), mix(b, c, t[1], t[2]), mix(c, d, t[2], t[3])
            b1, b2 = mix(a1, a2, t[0], t[2]), mix(a2, a3, t[1], t[3])
            out.append(mix(b1, b2, t[1], t[2]))
    out.append(points[-1])
    return out


def pen(draw, points, width, angle=35, thin=0.16, taper=(0, 0)):
    """Sweeps a flat nib along the points. taper is the part of the stroke,
    at each end, over which the nib gets narrower."""
    line = curve(points)
    a = math.radians(angle)
    def corners(i):
        x, y = line[i]
        f = i / (len(line) - 1)
        w = width
        if taper[0] and f < taper[0]:
            w *= 0.15 + 0.85 * math.sin(f / taper[0] * math.pi / 2)
        if taper[1] and f > 1 - taper[1]:
            w *= 0.10 + 0.90 * math.sin((1 - f) / taper[1] * math.pi / 2)
        h = width * thin
        ux, uy = math.cos(a) * w / 2, -math.sin(a) * w / 2
        vx, vy = math.sin(a) * h / 2, math.cos(a) * h / 2
        return [(x - ux - vx, y - uy - vy), (x + ux - vx, y + uy - vy),
                (x + ux + vx, y + uy + vy), (x - ux + vx, y - uy + vy)]
    before = corners(0)
    for i in range(1, len(line)):
        now = corners(i)
        draw.polygon([(px * S, py * S) for px, py in hull(before + now)], fill=255)
        before = now


def hull(pts):
    pts = sorted(set(pts))
    def half(ps):
        h = []
        for q in ps:
            while len(h) > 1 and (h[-1][0] - h[-2][0]) * (q[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (q[0] - h[-2][0]) <= 0:
                h.pop()
            h.append(q)
        return h[:-1]
    return half(pts) + half(pts[::-1])


def dot(draw, x, y, r, angle=35):
    a = math.radians(angle)
    pts = [(math.cos(a + k * math.pi / 2), -math.sin(a + k * math.pi / 2)) for k in range(4)]
    draw.polygon([((x + r * px) * S, (y + r * py) * S) for px, py in pts], fill=255)


def thuluth():
    m = Image.new('L', (1000 * S, 1000 * S), 0)
    d = ImageDraw.Draw(m)
    w = 92
    # Qaf: a round head that sits on the line, and the line itself.
    pen(d, [(684, 506), (674, 450), (700, 396), (756, 370), (812, 396),
            (836, 456), (820, 530), (768, 572), (700, 582), (622, 572)], 80)
    pen(d, [(684, 500), (720, 536), (770, 540), (822, 500)], 96)
    # Ra: a low sweep under the alef.
    pen(d, [(622, 520), (632, 596), (602, 682), (528, 750), (424, 782)], w, taper=(0, .55))
    # Alef and its madda.
    pen(d, [(498, 262), (512, 400), (520, 520), (512, 640)], w, taper=(0, .35))
    pen(d, [(404, 214), (436, 168), (490, 178), (548, 192), (600, 140)], w * .62, taper=(.15, .3))
    # Nun: a deep bowl.
    pen(d, [(388, 420), (416, 500), (398, 600), (318, 662), (226, 640),
            (186, 560), (200, 470)], w, taper=(0, .4))
    # Takes away the burrs where strokes meet.
    m = m.filter(ImageFilter.GaussianBlur(5 * S)).point(
        lambda v: max(0, min(255, (v - 128) * 6 + 128)))
    d = ImageDraw.Draw(m)
    for x, y in ((706, 256), (808, 256), (292, 480)):
        dot(d, x, y, 52)
    return m


def kufi(w=80):
    """Even strokes, round like the logo's ring, with round dots like its dot."""
    m = Image.new('L', (1000 * S, 1000 * S), 0)
    d = ImageDraw.Draw(m)
    def stroke(points, smooth=False):
        line = curve(points) if smooth else points
        for a, b in zip(line, line[1:]):
            n = max(int(math.dist(a, b) / 1.5), 1)
            for k in range(n + 1):
                x, y = a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n
                d.ellipse([(x - w / 2) * S, (y - w / 2) * S, (x + w / 2) * S, (y + w / 2) * S], fill=255)
    def arc(cx, cy, r, a0, a1):
        stroke([(cx + r * math.cos(math.radians(a0 + (a1 - a0) * k / 90)),
                 cy + r * math.sin(math.radians(a0 + (a1 - a0) * k / 90))) for k in range(91)])
    def round_dot(x, y, r=48):
        d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=255)
    base = 610
    # Qaf: a ring, and its tail along the line.
    arc(762, base - 132, 92, 0, 360)
    stroke([(854, base - 132), (854, base - 64)])
    arc(790, base - 64, 64, 0, 90)
    stroke([(790, base), (640, base)])
    # Ra.
    stroke([(640, base - 40), (640, base + 30)])
    arc(560, base + 30, 80, 0, 90)
    round_dot(704, 282, 45)
    round_dot(818, 282, 45)
    # Alef and its madda.
    stroke([(500, 330), (500, base)])
    stroke([(412, 226), (446, 200), (500, 214), (554, 228), (588, 202)], True)
    # Nun.
    stroke([(370, base - 110), (370, base - 20)])
    arc(262, base - 20, 108, 0, 180)
    stroke([(154, base - 20), (154, base - 70)])
    round_dot(262, base - 116)
    return m


if __name__ == '__main__':
    import sys
    out = Image.new('RGB', (2000, 1000), (0x14, 0x35, 0x2A))
    for i, m in enumerate((thuluth(), kufi())):
        m = m.resize((1000, 1000), Image.LANCZOS)
        out.paste((0xE5, 0xC9, 0x88), (i * 1000, 0), m)
        print(m.getbbox())
    out.save(sys.argv[1])

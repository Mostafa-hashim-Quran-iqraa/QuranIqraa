"""The icon's proposals: Iqraa's logo with the word "قرآن" in its ring.

python tool/icons/proposals.py <folder>
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageChops, ImageFilter
sys.path.insert(0, str(Path(__file__).parent))
from lettering import kufi, thuluth

N = 1024
GREEN, DEEP, MID = (0x14, 0x35, 0x2A), (0x0B, 0x22, 0x1A), (0x1E, 0x55, 0x42)
GOLD, GOLD2 = (0xF0, 0xD9, 0xA0), (0xC9, 0x9A, 0x45)
IVORY, WHITE = (0xFD, 0xF8, 0xEE), (255, 255, 255)
K = 2


def gradient(a, b):
    g = Image.linear_gradient('L').resize((N * K, N * K))
    return Image.composite(Image.new('RGB', g.size, b), Image.new('RGB', g.size, a), g)


def glow(a, b):
    """b in the middle, a around it."""
    g = Image.radial_gradient('L').resize((N * K, N * K))
    return Image.composite(Image.new('RGB', g.size, a), Image.new('RGB', g.size, b), g)


def logo(hole):
    """The logo's parts, measured on Iqraa's own (800 x 976). hole is the ring's
    inner radius over its outer one: 0.606 there. Returns masks and the ring's
    middle and hole, on the icon."""
    f = 0.70 * N * K / 976
    ox, oy = N * K / 2 - 385 * f, N * K / 2 - 488 * f
    def disc(x, y, r):
        m = Image.new('L', (N * K, N * K), 0)
        ImageDraw.Draw(m).ellipse([ox + (x - r) * f, oy + (y - r) * f, ox + (x + r) * f, oy + (y + r) * f], fill=255)
        return m
    ring = ImageChops.subtract(disc(350, 626, 350), disc(350, 626, 350 * hole)) if hole else disc(350, 626, 350)
    moon = ImageChops.subtract(disc(347, 120, 130), disc(415, 46, 130))
    return ring, moon, disc(719, 895, 81), (ox + 350 * f, oy + 626 * f), 350 * f


def word(mask, middle, radius):
    """The word inside a circle: as large as its farthest point allows."""
    box = mask.getbbox()
    m = mask.crop(box)
    small = m.resize((m.width // 8, m.height // 8)).point(lambda v: 255 if v > 90 else 0)
    px = [(x, y) for y in range(small.height) for x in range(small.width) if small.getpixel((x, y))]
    # The middle of the smallest circle around it.
    cx, cy, step = small.width / 2, small.height / 2, 0.1
    for _ in range(300):
        x, y = max(px, key=lambda q: (q[0] - cx) ** 2 + (q[1] - cy) ** 2)
        cx, cy, step = cx + (x - cx) * step, cy + (y - cy) * step, step * 0.985
    far = max(((x - cx) ** 2 + (y - cy) ** 2) ** 0.5 for x, y in px) * 8
    k = radius / far
    m = m.resize((round(m.width * k), round(m.height * k)), Image.LANCZOS)
    out = Image.new('L', (N * K, N * K), 0)
    out.paste(m, (round(middle[0] - cx * 8 * k), round(middle[1] - cy * 8 * k)))
    return out


def build(back, hole, letters, ring_ink, word_ink, small_ink, fill=0.90):
    ring, moon, dot, middle, r = logo(hole)
    im = back.copy()
    im.paste(ring_ink, (0, 0), ring)
    im.paste(small_ink, (0, 0), ImageChops.lighter(moon, dot))
    im.paste(word_ink, (0, 0), word(letters, middle, r * (hole or 1) * fill))
    return im.resize((N, N), Image.LANCZOS)


def solid(c):
    return Image.new('RGB', (N * K, N * K), c)


def proposals():
    t, k = thuluth(), kufi()
    gold = gradient(GOLD, GOLD2)
    night = glow(DEEP, MID)
    return [
        build(night, 0.606, t, solid(WHITE), gold, solid(WHITE), 0.92),
        build(night, 0.80, t, gold, solid(IVORY), gold, 0.90),
        build(glow((0xF4, 0xE9, 0xD2), IVORY), 0.80, t, solid(GREEN), gradient((0xC2, 0x93, 0x3C), (0x9A, 0x6E, 0x22)), solid(GREEN), 0.90),
        build(night, 0, t, gold, solid(GREEN), gold, 0.84),
        build(night, 0.80, k, solid(WHITE), gold, gold, 0.90),
    ]


def masked(im, size, radius):
    m = Image.new('L', (size * 4, size * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size * 4 - 1, size * 4 - 1], radius * size * 4, fill=255)
    return im.resize((size, size), Image.LANCZOS), m.resize((size, size), Image.LANCZOS)


def sheet(icons):
    from PIL import ImageFont
    font = ImageFont.truetype(str(Path(__file__).parents[2] / 'assets/fonts/Rubik-VariableFont_wght.ttf'), 44)
    w, row = 1560, 480
    out = Image.new('RGB', (w, row * len(icons) + 40), (0xF3, 0xF2, 0xEC))
    d = ImageDraw.Draw(out)
    for i, im in enumerate(icons):
        y = 40 + i * row
        d.rounded_rectangle([40, y, w - 40, y + row - 40], 36, fill=WHITE)
        d.text((84, y + 180), str(i + 1), font=font, fill=GREEN)
        # The store's, then the launcher's round and squircle, then real sizes.
        x = 160
        for size, radius in ((360, 0.2), (240, 0.5), (240, 0.3), (120, 0.5), (72, 0.5), (48, 0.5)):
            pic, m = masked(im, size, radius)
            top = y + (row - 40 - size) // 2
            shade = Image.new('L', out.size, 0)
            shade.paste(m.point(lambda v: v // 5), (x, top + 5))
            out.paste((0, 0, 0), (0, 0), shade.filter(ImageFilter.GaussianBlur(6)))
            out.paste(pic, (x, top), m)
            x += size + 44
    return out


if __name__ == '__main__':
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    made = proposals()
    for i, im in enumerate(made, 1):
        im.save(folder / f'icon-{i}.png')
    sheet(made).save(folder / 'proposals.png')

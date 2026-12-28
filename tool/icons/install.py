"""Draws the chosen icon, the gold disc, in every size the app needs.

python tool/icons/install.py
"""
import json
from pathlib import Path
from PIL import Image, ImageChops
from proposals import (DEEP, GOLD, GOLD2, GREEN, K, MID, N, glow, gradient, logo, solid, thuluth, word)

ROOT = Path(__file__).parents[2]
RES = ROOT / 'android/app/src/main/res'
DENSITIES = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}

ring, moon, dot, middle, radius = logo(0)
shape = ImageChops.lighter(ring, ImageChops.lighter(moon, dot))
letters = word(thuluth(), middle, radius * 0.84)
back = glow(DEEP, MID)

mark = gradient(GOLD, GOLD2)
mark.paste(solid(GREEN), (0, 0), letters)
mark.putalpha(shape)
cut = Image.new('RGBA', shape.size, (255, 255, 255, 0))
cut.putalpha(ImageChops.subtract(shape, letters))
full = back.convert('RGBA')
full.alpha_composite(mark)
full = full.convert('RGB')


def save(im, path, size):
    path.parent.mkdir(parents=True, exist_ok=True)
    im.resize((size, size), Image.LANCZOS).save(path, optimize=True)


def adaptive(im):
    """The launcher shows the middle 72 of a layer's 108."""
    out = Image.new('RGBA', (N * K * 3 // 2,) * 2, (0, 0, 0, 0))
    out.paste(im, (N * K // 4, N * K // 4))
    return out


layers = {'foreground': adaptive(mark), 'monochrome': adaptive(cut),
          'background': glow(DEEP, MID).resize((N * K * 3 // 2,) * 2)}
for name, scale in DENSITIES.items():
    folder = RES / f'mipmap-{name}'
    save(full, folder / 'ic_launcher.png', round(48 * scale))
    for layer, im in layers.items():
        save(im, folder / f'ic_launcher_{layer}.png', round(108 * scale))

# Android draws only a notification icon's shape: the logo, as large as its 24 allow.
tight = cut.crop(shape.getbbox())
side = round(max(tight.size) * 24 / 22)
notice = Image.new('RGBA', (side, side), (255, 255, 255, 0))
notice.paste(tight, ((side - tight.width) // 2, (side - tight.height) // 2))
for name, scale in DENSITIES.items():
    save(notice, RES / f'drawable-{name}/ic_notification.png', round(24 * scale))

xml = RES / 'mipmap-anydpi-v26/ic_launcher.xml'
xml.parent.mkdir(exist_ok=True)
xml.write_text('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
''', newline='\n')

ios = ROOT / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for image in json.loads((ios / 'Contents.json').read_text())['images']:
    if 'filename' in image:
        points = float(image['size'].split('x')[0])
        save(full, ios / image['filename'], round(points * int(image['scale'][0])))

save(full, ROOT / 'docs/icons/play-store-512.png', 512)
box = shape.getbbox()
crop = mark.crop(box)
crop.resize((round(crop.width * 480 / crop.height), 480), Image.LANCZOS).save(ROOT / 'assets/logo.png', optimize=True)

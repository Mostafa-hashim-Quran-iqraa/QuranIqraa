"""Draws the pictures of the Google Play page into store/, and makes the page of
the privacy policy of the app's own text (lib/app/privacy.dart).

    python tool/release/store.py

The phone's screens are in shots/, 1200 x 2652. Needs Pillow and Microsoft Edge.
"""
import html
import re
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

HERE = Path(__file__).parent
ROOT = HERE.parents[1]
OUT = ROOT / 'store'
EDGE = r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
STATUS_BAR = 108

SHOTS = {
    '1-mushaf': 'المصحف كاملًا بخط واضح',
    '2-tajweed': 'أحكام التجويد بالألوان',
    '3-listen': 'استمع وكرّر لتثبيت الحفظ',
    '4-review': 'أخفِ الآيات وراجع حفظك بصوتك',
    '5-mistakes': 'سجّل أخطاءك لتراجعها',
    '6-night': 'قراءة مريحة ليلًا',
    '7-reciters': 'حمّل تلاوات قارئك المفضّل',
    '8-home': 'أكمل من حيث توقفت',
}

BASE = f'''<meta charset="utf-8"><style>
@font-face {{ font-family: Rubik; font-weight: 300 900;
  src: url("{(ROOT / 'assets/fonts/Rubik-VariableFont_wght.ttf').as_uri()}"); }}
* {{ box-sizing: border-box; margin: 0 }}
body {{ font-family: Rubik; overflow: hidden; color: #F3E3B8;
  background: #0B5642; text-align: center }}
.page {{ position: relative; overflow: hidden;
  background: radial-gradient(circle at 50% 18%, #0F6B52, #07382B 78%) }}
</style>'''


def star(size, colour, opacity):
    """The eight-pointed star of the app's surah numbers, as a tile."""
    c, a = size / 2, size * .27
    box = f'<rect x="{c - a}" y="{c - a}" width="{2 * a}" height="{2 * a}"/>'
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}">'
           f'<g fill="none" stroke="{colour}" stroke-opacity="{opacity}" stroke-width="2">'
           f'{box}<g transform="rotate(45 {c} {c})">{box}</g>'
           f'<circle cx="{c}" cy="{c}" r="{a * .55}"/></g></svg>')
    return "url('data:image/svg+xml," + svg.replace('#', '%23').replace('"', '%22') + "')"


def draw(body, size, target):
    width, height = size
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        page, shot = Path(folder, 'page.html'), Path(folder, 'shot.png')
        page.write_text('<!DOCTYPE html>' + BASE + body, encoding='utf-8')
        # Taller than the picture, since the window's own frame takes some.
        subprocess.run([
            EDGE, '--headless', '--disable-gpu', '--hide-scrollbars',
            '--force-device-scale-factor=1', '--allow-file-access-from-files',
            f'--user-data-dir={Path(folder, "profile")}', '--virtual-time-budget=4000',
            f'--window-size={width},{height + 200}', f'--screenshot={shot}',
            page.as_uri()], check=True, capture_output=True, timeout=90)
        target.parent.mkdir(parents=True, exist_ok=True)
        with Image.open(shot) as im:
            im.convert('RGB').crop((0, 0, width, height)).save(target, optimize=True)
    return target


def phone(name, caption):
    screen = (HERE / 'shots' / f'{name}.png').as_uri()
    w = 760
    h = round((2652 - STATUS_BAR) * w / 1200)
    return draw(f'''<div class="page" dir="rtl" style="width:1080px;height:1920px">
      <div style="position:absolute;inset:0;background:{star(180, '#E7C57A', .10)}"></div>
      <div style="position:absolute;top:0;width:100%;height:250px;display:flex;
        align-items:center;justify-content:center;font-size:62px;font-weight:600">{caption}</div>
      <div style="position:absolute;top:250px;left:{(1080 - w) // 2 - 10}px;width:{w + 20}px;
        height:{h + 20}px;border-radius:54px;border:10px solid #E7C57A;overflow:hidden;
        box-shadow:0 30px 70px #0008">
        <img src="{screen}" style="width:{w}px;display:block;margin-top:-{STATUS_BAR * w / 1200}px">
      </div></div>''', (1080, 1920), OUT / 'screenshots' / f'{name}.png')


def feature(name, tagline, direction, target):
    return draw(f'''<div class="page" dir="{direction}" style="width:1024px;height:500px;
        display:flex;flex-direction:column;align-items:center;justify-content:center;
        background:radial-gradient(circle at 50% 45%, #13795D, #07382B 75%)">
      <div style="position:absolute;inset:0;background:{star(125, '#E7C57A', .20)};
        -webkit-mask:radial-gradient(ellipse 52% 60% at 50% 50%, #0000 55%, #000)"></div>
      <div style="position:relative;font-size:112px;font-weight:700;line-height:1.25;
        color:#EFCF87">{name}</div>
      <div style="position:relative;width:230px;height:3px;margin:20px 0 24px;
        background:linear-gradient(90deg,#E7C57A00,#E7C57A,#E7C57A00)"></div>
      <div style="position:relative;font-size:38px;color:#F8F1DF">{tagline}</div></div>''',
                (1024, 500), OUT / target)


def privacy():
    source = (ROOT / 'lib/app/privacy.dart').read_text(encoding='utf-8')

    def part(name):
        block = re.search(rf'const {name} = .*?\[\n(.*?)\n\];', source, re.S)[1]
        text = r"'((?:[^'\\]|\\.)*)'"
        rows = re.findall(rf"\(\s*(?:null|{text}),\s*((?:{text}\s*)+),?\s*\)", block)
        assert len(rows) == 8, (name, len(rows))
        clean = lambda t: html.escape(re.sub(r'\\(.)', r'\1', t), quote=False)
        return '\n'.join(
            (f'<h2>{clean(row[0])}</h2>\n' if row[0] else '')
            + '<p>' + ''.join(clean(t) for t in re.findall(text, row[1])) + '</p>'
            for row in rows)

    (OUT / 'privacy-policy.html').write_text(f'''<!DOCTYPE html>
<html lang="ar"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>سياسة الخصوصية - مصحف إقراء | Mushaf Iqraa privacy policy</title>
<style>
body {{ max-width: 44rem; margin: 0 auto; padding: 2rem 1.25rem; color: #1b2a25;
  background: #f8f7f2; font: 1.05rem/1.8 system-ui, sans-serif }}
h1 {{ color: #07382b; font-size: 1.7rem }} h2 {{ color: #0b6b50; font-size: 1.15rem; margin: 1.6rem 0 .2rem }}
p {{ margin: .3rem 0 }} hr {{ margin: 3rem 0; border: 0; border-top: 1px solid #ccc8b8 }}
</style></head><body>
<main dir="rtl"><h1>سياسة الخصوصية - مصحف إقراء</h1>
{part('privacyAr')}
</main><hr>
<section lang="en" dir="ltr"><h1>Privacy policy - Mushaf Iqraa</h1>
{part('privacyEn')}
</section></body></html>
''', encoding='utf-8', newline='\n')


if __name__ == '__main__':
    OUT.mkdir(exist_ok=True)
    with Image.open(ROOT / 'docs/icons/play-store-512.png') as icon:
        icon.convert('RGBA').save(OUT / 'icon-512.png', optimize=True)
    privacy()
    with ThreadPoolExecutor(3) as pool:
        jobs = [pool.submit(phone, *shot) for shot in SHOTS.items()]
        jobs.append(pool.submit(feature, 'مصحف إقراء', 'تلاوة واستماع ومراجعة للحفظ',
                                'rtl', 'feature-graphic-ar.png'))
        jobs.append(pool.submit(feature, 'Mushaf Iqraa', 'Read, listen and review by heart',
                                'ltr', 'feature-graphic-en.png'))
        for job in jobs:
            print(job.result().relative_to(ROOT))

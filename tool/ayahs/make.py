"""Makes the ayahs that the widgets and the lock screen show, from the Mushaf's
own data, and the table for the specialist who reviews them.

    python tool/ayahs/make.py <quran.json>

`quran.json` is the Hafs Mushaf's data, as quran_lib downloads it.
"""

import json
import pathlib
import re
import sys
import unicodedata

HERE = pathlib.Path(__file__).parent
ROOT = HERE.parent.parent
OUT = ROOT / "android/app/src/main/assets/ayahs.json"
REVIEW = ROOT / "docs/ayahs-review.md"
# More does not fit in the smallest shapes.
LETTERS = 75
# The data leaves out some of the names' hamzas.
NAMES = {
    3: "آل عمران",
    6: "الأنعام",
    7: "الأعراف",
    14: "إبراهيم",
    17: "الإسراء",
    21: "الأنبياء",
    33: "الأحزاب",
    46: "الأحقاف",
    87: "الأعلى",
    112: "الإخلاص",
}

HEAD = """# مراجعة آيات الويدجيتس وشاشة القفل

الآيات دي بتظهر لوحدها على الشاشة الرئيسية وشاشة القفل. مطلوب من المتخصص يتأكد إن كل آية نصها سليم ومعناها واضح لوحدها، ويكتب رأيه في آخر عمودين. الترتيب في التطبيق عشوائي. صاحب التطبيق راجع القايمة ووافق عليها يوم 2026-12-28.

الملف ده بيتعمل بـ `tool/ayahs/make.py` من داتا المصحف، والآيات بتتغيّر من `tool/ayahs/refs.txt`.

| # | السورة | الآية | النص | مناسبة؟ | ملاحظات |
|---|---|---|---|---|---|
"""


def letters(text):
    return sum(unicodedata.category(c) == "Lo" for c in text)


def main(source):
    data = json.loads(pathlib.Path(source).read_text(encoding="utf-8"))
    surahs = {s["id"]: s for s in data["suras"]}
    texts = {(a["sura"], a["aya"]): a["text"] for s in data["suras"] for a in s["ayas"]}
    ayahs, seen = [], set()
    for ref in (HERE / "refs.txt").read_text(encoding="utf-8").split():
        if not re.fullmatch(r"\d+:\d+", ref):
            sys.exit(f"{ref}: not an ayah")
        key = tuple(map(int, ref.split(":")))
        if key in seen:
            sys.exit(f"{ref}: twice")
        seen.add(key)
        # The page's ornaments, a quarter's start and a sajdah, are not its text.
        text = " ".join(re.sub("[\u06de\u06e9]", "", texts.get(key, "")).split())
        if not text:
            sys.exit(f"{ref}: not in the Mushaf, or without a text")
        if letters(text) > LETTERS:
            sys.exit(f"{ref}: {letters(text)} letters, more than {LETTERS}")
        surah = surahs[key[0]]
        ayahs.append(
            {
                "ref": ref,
                "ar": NAMES.get(key[0], surah["name_ar"]),
                "en": surah["name_en"],
                "text": text,
            }
        )
    OUT.parent.mkdir(parents=True, exist_ok=True)
    lines = ",\n".join(json.dumps(a, ensure_ascii=False) for a in ayahs)
    OUT.write_text(f"[\n{lines}\n]\n", encoding="utf-8", newline="\n")
    rows = "".join(
        f"| {i} | {a['ar']} | {a['ref'].split(':')[1]} | {a['text']} | | |\n"
        for i, a in enumerate(ayahs, 1)
    )
    REVIEW.write_text(HEAD + rows, encoding="utf-8", newline="\n")
    print(len(ayahs), "ayahs")


if __name__ == "__main__":
    main(sys.argv[1])

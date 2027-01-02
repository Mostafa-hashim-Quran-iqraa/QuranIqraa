"""Makes the adhkar and the duas of the Quran that the app shows, and the table
for the specialist who reviews them. The Quran's words come from the Mushaf's
own data, and none of them is typed by hand.

    python tool/adhkar/make.py <quran.json>

`quran.json` is the Hafs Mushaf's data, as quran_lib downloads it.
"""

import json
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE.parent / "ayahs"))
from make import NAMES  # noqa: E402

NAMES = {**NAMES, 8: "الأنفال", 76: "الإنسان", 78: "النبأ"}

OUT = ROOT / "assets/adhkar"
REVIEW = ROOT / "docs/adhkar-review.md"

HEAD = """# مراجعة الأذكار وأدعية القرآن

مطلوب من المتخصص أن يراجع نص كل ذكر وضبطه وعدده ومصدره ودرجته، وأن كل دعاء يبدأ من موضع صحيح في الآية ومعناه تام.

هذا الملف يصنعه `tool/adhkar/make.py`. الأذكار في `tool/adhkar/adhkar.json`، ومواضع الأدعية في `tool/adhkar/duas.txt`، ونصوص الآيات من بيانات المصحف.

أذكار مشهورة لم تُضف لأن الألباني ضعّف أحاديثها في أبي داود، وقد حسّن بعضها غيره كالنووي وابن القيم وابن حجر وابن باز: «اللهم إني أصبحت أشهدك» (5069)، و«اللهم ما أصبح بي من نعمة» (5073)، و«حسبي الله» سبعًا (5081)، و«أصبحنا وأصبح الملك لله رب العالمين» (5084). تُضاف إن رأى المراجع ذلك.

روجعت الأذكار يوم 2027-01-02 ذكرًا ذكرًا على نصوص البخاري ومسلم والسنن الأربع وأحكام الألباني، وما كان خارجها فعلى مواقع التخريج. أرقام السنن الكبرى وابن حبان والحاكم وأحمد من هذه المواقع لا من الكتب المطبوعة. وهذه مراجعة بالذكاء الاصطناعي، وليست إجازة من عالم.
"""


def bare(text):
    """The letters as both spellings have them, near enough to compare."""
    text = re.sub("[\u0610-\u061a\u064b-\u0670\u06d6-\u06ed\u0640]", "", text)
    return re.sub("[\u0621-\u0627\u0649\u0671]", "", text)


class Mushaf:
    def __init__(self, source):
        data = json.loads(pathlib.Path(source).read_text(encoding="utf-8"))
        self.surahs = {s["id"]: s for s in data["suras"]}
        self.ayahs = {(a["sura"], a["aya"]): a for s in data["suras"] for a in s["ayas"]}

    def text(self, surah, ayah):
        text = self.ayahs[surah, ayah]["text"]
        # The page's ornaments, a quarter's start and a sajdah, are not its text.
        text = " ".join(re.sub("[\u06de\u06e9]", "", text).split())
        return text or sys.exit(f"{surah}:{ayah}: without a text")

    def range(self, ref):
        """The ayahs of "2", "2:255" or "2:285-286"."""
        surah, _, ayahs = ref.partition(":")
        surah = int(surah)
        last = max(a for s, a in self.ayahs if s == surah)
        first, _, to = (ayahs or f"1-{last}").partition("-")
        return surah, int(first), int(to or first)

    def passage(self, ref, start="", end=""):
        surah, first, to = self.range(ref)
        texts = [self.text(surah, a) for a in range(first, to + 1)]
        if start:
            want = [bare(w) for w in start.split()]
            words = texts[0].split()
            have = [bare(w) for w in words]
            at = [i for i in range(len(have)) if have[i : i + len(want)] == want]
            if len(at) != 1:
                sys.exit(f"{ref}: has {start} {len(at)} times")
            # The mark that joined it to the word before it goes with that word.
            words[at[0]] = re.sub("^(.)\u0651", r"\1", words[at[0]])
            texts[0] = " ".join(words[at[0] :])
        if end:
            # What comes after the words of the dua: an answer to it.
            words = texts[-1].split()
            want = [bare(w) for w in end.split()]
            have = [bare(w) for w in words]
            at = [i for i in range(len(have)) if have[i : i + len(want)] == want]
            if len(at) != 1:
                sys.exit(f"{ref}: has {end} {len(at)} times")
            texts[-1] = " ".join(words[: at[0] + len(want)])
        return {
            "from": f"{surah}:{first}",
            "to": f"{surah}:{to}",
            "ar": NAMES.get(surah, self.surahs[surah]["name_ar"]),
            "en": self.surahs[surah]["name_en"],
            "ayahs": texts,
        }


def duas(mushaf):
    groups = []
    for line in (HERE / "duas.txt").read_text(encoding="utf-8").splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        if line.startswith("="):
            ar, en = (p.strip() for p in line[1:].split("|"))
            groups.append({"ar": ar, "en": en, "duas": []})
            continue
        ref, start, *who = (p.strip() for p in line.split("|"))
        dua = mushaf.passage(ref, *(p.strip() for p in start.split("..")))
        if who:
            dua["whoAr"], dua["whoEn"] = who
        if any(d["from"] == dua["from"] for d in groups[-1]["duas"]):
            sys.exit(f"{ref}: twice in {groups[-1]['ar']}")
        groups[-1]["duas"].append(dua)
    return groups


def adhkar(mushaf):
    made = json.loads((HERE / "adhkar.json").read_text(encoding="utf-8"))
    for dhikr in made:
        if "quran" in dhikr:
            dhikr["quran"] = [mushaf.passage(ref) for ref in dhikr["quran"]]
            for passage in dhikr["quran"]:
                if passage["from"].endswith(":1"):
                    passage["basmala"] = mushaf.text(1, 1)
    return made


def shown(passage):
    at = f"{passage['ar']} {passage['from'].split(':')[1]}"
    to = passage["to"].split(":")[1]
    if to != passage["from"].split(":")[1]:
        at += f"-{to}"
    return " ۝ ".join(passage["ayahs"]), at


def review(dhikrs, groups):
    lines = [HEAD]
    for when, title in (("morning", "أذكار الصباح"), ("evening", "أذكار المساء")):
        lines += [f"\n## {title}\n", "| # | النص | العدد | الفضل | المصدر | ملاحظة للمراجع | صحيح؟ |", "|---|---|---|---|---|---|---|"]
        mine = [d for d in dhikrs if d.get("when", when) == when]
        for i, d in enumerate(mine, 1):
            text = (
                "<br>".join(shown(p)[0] for p in d["quran"])
                if "quran" in d
                else d.get(when) or d["morning"]
            )
            lines.append(f"| {i} | {text} | {d['times']} | {d.get('virtueAr', '')} | {d['sourceAr']} | {d.get('review', '')} | |")
    for group in groups:
        lines += [f"\n## {group['ar']}\n", "| # | الدعاء | الموضع | صاحبه | صحيح؟ |", "|---|---|---|---|---|"]
        for i, d in enumerate(group["duas"], 1):
            text, at = shown(d)
            lines.append(f"| {i} | {text} | {at} | {d.get('whoAr', '')} | |")
    return "\n".join(lines) + "\n"


def main(source):
    mushaf = Mushaf(source)
    dhikrs, groups = adhkar(mushaf), duas(mushaf)
    REVIEW.write_text(review(dhikrs, groups), encoding="utf-8", newline="\n")
    OUT.mkdir(parents=True, exist_ok=True)
    for dhikr in dhikrs:
        dhikr.pop("review", None)
    for name, made in (("adhkar", dhikrs), ("duas", groups)):
        (OUT / f"{name}.json").write_text(
            json.dumps(made, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n"
        )
    print(len(dhikrs), "adhkar,", sum(len(g["duas"]) for g in groups), "duas")


if __name__ == "__main__":
    main(sys.argv[1])

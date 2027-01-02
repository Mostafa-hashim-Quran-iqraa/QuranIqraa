"""Makes the stories of the prophets that the app shows, and the text for the
specialist who reviews them. They tell only what the Quran tells, and its words
come from the Mushaf's own data.

    python tool/stories/make.py <quran.json>

`quran.json` is the Hafs Mushaf's data, as quran_lib downloads it.
"""

import importlib.util
import json
import pathlib
import sys

HERE = pathlib.Path(__file__).parent
ROOT = HERE.parent.parent
spec = importlib.util.spec_from_file_location("adhkar", HERE.parent / "adhkar/make.py")
adhkar = importlib.util.module_from_spec(spec)
spec.loader.exec_module(adhkar)

HEAD = """# مراجعة قصص الأنبياء

مطلوب من المتخصص أن يراجع كل قصة على مواضعها في القرآن، وأن يتأكد أنها لا تزيد على ما فيه. لم تُؤخذ القصص من الإسرائيليات ولا من كتب التاريخ.

روجعت القصص يوم 2027-01-02 جملةً جملة على التفسير الميسر، وروجعت مواضع الخلاف على الطبري وابن كثير والقرطبي والسعدي (نصوصها من quran.com). وهذه مراجعة بالذكاء الاصطناعي على هذه الكتب، وليست إجازة من عالم.

ما اختير في مواضع الخلاف ومستنده:

| الموضع | المختار | المستند |
|---|---|---|
| الذبيح | إسماعيل عليه السلام، ونص القصة لا يسميه | الميسر، وابن كثير 37:107. والطبري يرى أنه إسحاق |
| الكوكب والقمر والشمس | مناظرة لقومه | الميسر والسعدي وابن كثير 6:76-79. والطبري يرى أنه كان ناظرًا |
| سجود الملائكة لآدم وسجود إخوة يوسف | تكريم وتحية، لا عبادة | الميسر 15:29، وابن كثير والقرطبي 12:100 |
| من باع يوسف | لم يُعيَّن، لأنهم اختلفوا | الطبري وابن كثير 12:20 |
| قتل موسى للرجل | غير مقصود | الميسر 20:40 |
| بقرة بني إسرائيل | أي بقرة كانت تكفي | ابن عباس، عند الطبري وابن كثير 2:68 |
| وقت إرسال يونس إلى المئة ألف | لم يُعيَّن، لأنهم اختلفوا | الطبري وابن كثير والقرطبي 37:147 |
| بعل | تُرك بلفظ القرآن، لأنهم اختلفوا في معناه | الطبري وابن كثير والقرطبي 37:125 |
| من رآه النبي ﷺ عند السدرة | جبريل عليه السلام | الميسر وابن كثير والسعدي 53:13 |
| على من نزلت السكينة في الغار | تُرك الضمير كما في الآية | الميسر والطبري وابن كثير 9:40 |
| أوائل سورة العلق | من أول ما نزل | ابن كثير والقرطبي 96:1 |

هذا الملف يصنعه `tool/stories/make.py` من `tool/stories/stories.txt`. الآيات من بيانات المصحف.
"""


def stories(mushaf):
    prophets = []
    for line in (HERE / "stories.txt").read_text(encoding="utf-8").splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        kind, rest = line.split(" ", 1)
        parts = [p.strip() for p in rest.split("|")]
        if kind == "=":
            prophets.append({"ar": parts[0], "en": parts[1], "stories": []})
        elif kind == "-":
            title, english, places = parts
            story = {"ar": title, "en": english, "parts": [], "places": []}
            for ref in places.split(","):
                place = mushaf.passage(ref.strip())
                del place["ayahs"]
                story["places"].append(place)
            prophets[-1]["stories"].append(story)
        elif kind == "ar:":
            story["parts"].append({"ar": rest})
        elif kind == "en:":
            if set(story["parts"][-1]) != {"ar"}:
                sys.exit(f"{story['ar']}: {rest} has no Arabic")
            story["parts"][-1]["en"] = rest
        elif kind == "q:":
            words = [p.strip() for p in parts[1].split("..")] if len(parts) > 1 else []
            passage = mushaf.passage(parts[0], *words)
            inside(story, passage)
            story["parts"].append({"quran": passage})
        else:
            sys.exit(f"cannot read: {line}")
    for prophet in prophets:
        for story in prophet["stories"]:
            if not any("quran" in p for p in story["parts"]) or any(
                set(p) not in ({"ar", "en"}, {"quran"}) for p in story["parts"]
            ):
                sys.exit(f"{story['ar']}: is not whole")
    return prophets


def inside(story, passage):
    """What a story shows is one of its places."""
    key = lambda ref: [int(n) for n in ref.split(":")]
    if not any(
        key(p["from"]) <= key(passage["from"]) and key(passage["to"]) <= key(p["to"]) for p in story["places"]
    ):
        sys.exit(f"{story['ar']}: {passage['from']} is not among its places")


def at(place):
    """Its surah and ayahs, as the specialist looks for them."""
    first, last = (place[k].split(":")[1] for k in ("from", "to"))
    return f"{place['ar']} {first}" + (f"-{last}" if last != first else "")


def review(prophets):
    lines = [HEAD]
    for prophet in prophets:
        lines.append(f"\n## {prophet['ar']}")
        for story in prophet["stories"]:
            lines += [f"\n### {story['ar']}\n", f"**مواضعها:** {'، '.join(at(p) for p in story['places'])}\n"]
            for part in story["parts"]:
                if "quran" in part:
                    lines.append(f"> {' ۝ '.join(part['quran']['ayahs'])} ({at(part['quran'])})\n")
                else:
                    lines.append(part["ar"] + "\n")
            lines.append("**رأي المراجع:**\n")
    return "\n".join(lines)


def main(source):
    prophets = stories(adhkar.Mushaf(source))
    (ROOT / "docs/stories-review.md").write_text(review(prophets), encoding="utf-8", newline="\n")
    out = ROOT / "assets/stories"
    out.mkdir(parents=True, exist_ok=True)
    (out / "stories.json").write_text(
        json.dumps(prophets, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n"
    )
    print(len(prophets), "prophets,", sum(len(p["stories"]) for p in prophets), "stories")


if __name__ == "__main__":
    main(sys.argv[1])

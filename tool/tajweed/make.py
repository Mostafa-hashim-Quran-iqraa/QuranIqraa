"""Makes the rules of tajweed that the app shows, and the table for the
specialist who reviews them. The ayahs come from the Mushaf's own data, and the
marks in them must be those of the rule that they are examples of.

    python tool/tajweed/make.py <quran.json>

`quran.json` is the Hafs Mushaf's data, as quran_lib downloads it.
"""

import importlib.util
import json
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).parent
ROOT = HERE.parent.parent
spec = importlib.util.spec_from_file_location("adhkar", HERE.parent / "adhkar/make.py")
adhkar = importlib.util.module_from_spec(spec)
spec.loader.exec_module(adhkar)

HEAD = """# مراجعة قواعد التجويد

القواعد برواية حفص عن عاصم من طريق الشاطبية. روجعت يوم 2027-01-02 قاعدةً قاعدة على «هداية القاري إلى تجويد كلام الباري» للمرصفي، و«المقدمة الجزرية» و«النشر» لابن الجزري (نصوصها من المكتبة الشاملة وOpenITI). وهذه مراجعة بالذكاء الاصطناعي على هذه الكتب، وليست إجازة من مقرئ. لم تُراجع التلاوات المسموعة بالأذن.

مواضع فيها وجهان، واختيار المرصفي فيها: راء ﴿فرق﴾ (الترقيق أشهر)، والوقف على ﴿مصر﴾ (التفخيم) و﴿القطر﴾ (الترقيق)، و«عين» مريم والشورى (ست مقدمة)، و﴿ماليه هلك﴾ (الإظهار مقدم)، و﴿نخلقكم﴾ (الإدغام الكامل مقدم)، و﴿لا تأمنا﴾ (الاختلاس أو الإشمام).

هذا الملف يصنعه `tool/tajweed/make.py` من `tool/tajweed/rules.txt`. الآيات من بيانات المصحف، وما بين القوسين الكبيرين هو موضع القاعدة. الأمثلة يقرؤها الشيخ محمود خليل الحصري (المصحف المعلّم).
"""

# What the Mushaf writes. An open tanween is one that merges or hides.
SUKUN, SHADDA, MADDA = "\u06e1", "\u0651", "\u0653"
TANWEEN = "[\u064b-\u064d]"
OPEN = "[\u0656\u0657\u065e\u08f0-\u08f2]"
V = "[\u06e2\u06ed\u064b-\u0652\u0656\u0657\u065e\u08f0-\u08f2]*"
HAMZA = "[ءأإؤئ\u0654\u0655]"
NOON_OUT = f"(ن{SUKUN}|{TANWEEN}[اى]?)\\s?"
NOON_IN = f"(ن|{OPEN}[اى]?)\\s?"
MADD = "(ا|و|ي|ى|\u0670|\u06e5|\u06e6|\u06e7)"

# The words of each example must have this. Those without a mark of their own
# are checked by the specialist only.
MARKS = {
    "noon.izhar": NOON_OUT + "[ءأإهعحغخ]",
    "noon.idgham_ghunnah": NOON_IN + f"[ينمو]",
    "noon.idgham": NOON_IN + f"[لر]{SHADDA}",
    "noon.iqlab": "[\u06e2\u06ed]",
    "noon.ikhfa": NOON_IN + "[صذثكجشقسدطزفتضظ]",
    "meem.ikhfa": "م ب",
    "meem.idgham": f"م م{SHADDA}",
    "meem.izhar": f"م{SUKUN} [^بم]",
    "ghunnah.ghunnah": f"[نم]{SHADDA}",
    "madd.muttasil": f"{MADD}{MADDA}{HAMZA}",
    "madd.munfasil": f"{MADD}{MADDA}[اْ]* [أإء]",
    "madd.lazim": MADDA,
    "madd.silah_sughra": "ه[ُِ][\u06e5\u06e6] [^أإء]",
    "madd.silah_kubra": f"ه[ُِ][\u06e5\u06e6]{MADDA} [أإء]",
    "madd.badal": "[ءأإ][َُِ][اوي]",
    "qalqalah.sughra": f"[قطبجد]{SUKUN}",
    "qalqalah.kubra": f"[قطبجد]{V}$",
    "lam.qamari": f"ل{SUKUN}",
    "lam.shamsi": f"ٱل[^{SUKUN}]{SHADDA}",
    "idgham.mithlayn": f"(.) \\1{SHADDA}",
    "idgham.mutajanisayn": f"[تدذب] ?[تظطم]{SHADDA}",
    "idgham.mutaqaribayn": f"(ل ر|قك){SHADDA}",
    "hamzah.wasl": "ٱ",
    "waqf.sakt": "\u06dc",
    "waqf.signs": "[\u06d6-\u06db]",
}
# These are heard at a stop: the words end their ayah.
LAST = {"madd.arid", "madd.leen", "madd.iwad", "qalqalah.kubra", "waqf.ending"}


def example(mushaf, key, line):
    ref, words, ar, en = (p.strip() for p in line.split("|"))
    surah, ayah = (int(n) for n in ref.split(":"))
    text = mushaf.text(surah, ayah).split()
    have = [adhkar.bare(w) for w in text]
    want = [adhkar.bare(w) for w in words.split()]
    at = [i for i in range(len(have)) if have[i : i + len(want)] == want]
    if len(at) != 1:
        sys.exit(f"{key} {ref}: has {words} {len(at)} times in {' '.join(text)}")
    start, end = at[0], at[0] + len(want)
    shown = " ".join(text[start:end])
    if key in MARKS and not re.search(MARKS[key], shown):
        sys.exit(f"{key} {ref}: {shown} {[hex(ord(c)) for c in shown]} is no example of it")
    if key in LAST and end != len(text):
        sys.exit(f"{key} {ref}: {shown} does not end the ayah")
    made = mushaf.passage(ref)
    return {
        "ayah": ref,
        "surahAr": made["ar"],
        "surahEn": made["en"],
        "before": " ".join(text[:start]),
        "words": shown,
        "after": " ".join(text[end:]),
        "ar": ar,
        "en": en,
    }


def rules(mushaf):
    groups = []
    for line in (HERE / "rules.txt").read_text(encoding="utf-8").splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        if line.startswith("= "):
            id, ar, en = (p.strip() for p in line[2:].split("|"))
            groups.append({"id": id, "ar": ar, "en": en, "rules": []})
        elif line.startswith("- "):
            id, ar, en, letters = (p.strip() for p in line[2:].split("|"))
            rule = {"id": id, "ar": ar, "en": en, "letters": letters, "textAr": [], "textEn": [], "examples": []}
            groups[-1]["rules"].append(rule)
        elif line.startswith("ar: "):
            rule["textAr"].append(line[4:])
        elif line.startswith("en: "):
            rule["textEn"].append(line[4:])
        else:
            rule["examples"].append(example(mushaf, f"{groups[-1]['id']}.{rule['id']}", line))
    for group in groups:
        for rule in group["rules"]:
            if len(rule["textAr"]) != len(rule["textEn"]) or len(rule["examples"]) < 2:
                sys.exit(f"{group['id']}.{rule['id']}: is not whole")
    return groups


def review(groups):
    lines = [HEAD]
    for group in groups:
        lines.append(f"\n## {group['ar']}")
        for rule in group["rules"]:
            lines += [f"\n### {rule['ar']}\n", f"**الحروف:** {rule['letters']}\n", "\n\n".join(rule["textAr"]), ""]
            lines += ["| الآية | الموضع | يُسمع فيها | صحيح؟ |", "|---|---|---|---|"]
            for e in rule["examples"]:
                text = " ".join(p for p in (e["before"], f"⟪{e['words']}⟫", e["after"]) if p)
                lines.append(f"| {text} | {e['surahAr']} {e['ayah'].split(':')[1]} | {e['ar']} | |")
    return "\n".join(lines) + "\n"


def main(source):
    groups = rules(adhkar.Mushaf(source))
    (ROOT / "docs/tajweed-review.md").write_text(review(groups), encoding="utf-8", newline="\n")
    out = ROOT / "assets/tajweed"
    out.mkdir(parents=True, exist_ok=True)
    (out / "rules.json").write_text(
        json.dumps(groups, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n"
    )
    made = [r for g in groups for r in g["rules"]]
    print(len(made), "rules,", sum(len(r["examples"]) for r in made), "examples")


if __name__ == "__main__":
    main(sys.argv[1])

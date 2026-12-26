"""Makes assets/voice/hafs.txt: the sounds of every ayah, and where each word
ends in them.

    pip install quran-transcript==0.12.0 levenshtein
    python tool/voice_index.py
"""

from concurrent.futures import ProcessPoolExecutor

from quran_transcript import Aya, MoshafAttributes, quran_phonetizer

MOSHAF = MoshafAttributes(
    rewaya="hafs",
    madd_monfasel_len=4,
    madd_mottasel_len=4,
    madd_mottasel_waqf=4,
    madd_aared_len=4,
    tasheel_or_madd="madd",
)
# Vowels, madds and the qalqalah: no word starts with one.
FOLLOWS = "\u064e\u064f\u0650\u06ea\u0627\u06e5\u06e6\u0687\u0619\u0672"
# Words that the alignment below misses: the word, from 1, and its sounds.
FIXES = {
    "6:122": (10, "\u0641\u0650"),
    "33:37": (17, "\u0645\u064e"),
    "39:37": (11, "\u0630\u0650"),
}
# The Mushaf's data has these two words, from 1, as one: "إل ياسين".
JOINED = {"37:130": 3}


def sounds(text, spaces=False):
    return quran_phonetizer(text, MOSHAF, remove_spaces=not spaces).phonemes


def ayah(ref):
    text = Aya(*ref).get().uthmani
    return ref, text.split(" "), sounds(text, spaces=True)


def short(text):
    """Each run of a sound as one, and where each came from."""
    places = [i for i, c in enumerate(text) if i == 0 or text[i - 1] != c]
    return "".join(text[i] for i in places), places


def cost(a, b):
    return 0 if a == b else 3 if (a in FOLLOWS) == (b in FOLLOWS) else 5


def ends(job):
    """Aligns the words, each as it sounds alone, with the whole ayah."""
    words, full = job
    ayah, places = short(full)
    alone, owner = "", []
    for i, word in enumerate(words):
        s = short(word)[0]
        alone += s
        owner += [i] * len(s)
    n, m = len(alone), len(ayah)
    d = [[2 * (i + j) if i * j == 0 else 0 for j in range(m + 1)] for i in range(n + 1)]
    for i in range(1, n + 1):
        for j in range(1, m + 1):
            d[i][j] = min(
                d[i - 1][j - 1] + cost(alone[i - 1], ayah[j - 1]),
                d[i - 1][j] + 2,
                d[i][j - 1] + 2,
            )
    found = [None] * len(words)
    i, j = n, m
    while i > 0 and j > 0:
        if d[i][j] == d[i - 1][j - 1] + cost(alone[i - 1], ayah[j - 1]):
            if found[owner[i - 1]] is None:
                found[owner[i - 1]] = j
            i, j = i - 1, j - 1
        elif d[i][j] == d[i - 1][j] + 2:
            i -= 1
        else:
            j -= 1
    out = []
    for e in found:
        e = max(out[-1] if out else 0, e or 0)
        while e < m and ayah[e] in FOLLOWS:
            e += 1
        out.append(e)
    out[-1] = m
    return [places[e] if e < m else len(full) for e in out]


def snap(e, spaced):
    """The library leaves a space between words that do not join: that is
    exactly where a word ends."""
    parts = spaced.split()
    full = sum(map(len, parts))
    spaces = [sum(map(len, parts[: i + 1])) for i in range(len(parts) - 1)]
    if len(e) == 1:
        return [full]
    if len(spaces) == len(e) - 1:
        return spaces + [full]
    for s in spaces:
        near = [
            i for i in range(len(e) - 1) if e[i] not in spaces and abs(e[i] - s) <= 8
        ]
        if s not in e and near:
            e[min(near, key=lambda i: abs(e[i] - s))] = s
    return sorted(e)


def main():
    refs = [
        (s, a)
        for s in range(1, 115)
        for a in range(1, Aya(s, 1).get().num_ayat_in_sura + 1)
    ]
    with ProcessPoolExecutor() as pool:
        ayahs = list(pool.map(ayah, refs, chunksize=60))
        unique = sorted({w for _, words, _ in ayahs for w in words})
        alone = dict(zip(unique, pool.map(sounds, unique, chunksize=200)))
        jobs = [([alone[w] for w in ws], sp.replace(" ", "")) for _, ws, sp in ayahs]
        aligned = list(pool.map(ends, jobs, chunksize=60))
    with open("assets/voice/hafs.txt", "w", encoding="utf8", newline="\n") as out:
        for (ref, words, spaced), (_, full), e in zip(ayahs, jobs, aligned):
            name = "%d:%d" % ref
            e = snap(e, spaced)
            if name in FIXES:
                word, text = FIXES[name]
                start = full.index(text, e[word - 3])
                e[word - 2], e[word - 1] = start, start + len(text)
            assert len(e) == len(words) and e == sorted(e), name
            assert all(a < b for a, b in zip([0] + e, e)), name
            if name in JOINED:
                del e[JOINED[name] - 1]
            out.write("%s\t%s\t%s\n" % (name, full, " ".join(map(str, e))))


if __name__ == "__main__":
    main()

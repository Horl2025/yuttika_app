"""បង្កើត data/laws/<id>.json ពី PDF ផ្លូវការ ដែលប្រើអក្សរ Limon (មិនមែន Unicode)។

    python tool/build_laws.py trafficking ច្បាប់.pdf

ត្រូវការឧបករណ៍ដូច tool/build_codes.py។ ច្បាប់ទាំងនេះខុសពីក្រម៖ មាត្រាភាគច្រើនគ្មានចំណងជើង។
វាឈប់ជាមួយ error បើលេខមាត្រាណាមួយខ្វះ ឬចំនួនមាត្រាមិនត្រូវនឹង LAWS។
មាត្រាដែលបានកែក្រោយ PDF ដើម ដាក់ក្នុង tool/laws_<id>_changes.json (ជំនួសតាមលេខ ឬបន្ថែមនៅខាងចុង)។
"""

import json
import re
import sys
from pathlib import Path

import pymupdf

from build_codes import DIGITS, END_MARK, LIST_MARK, NCDD, ROOT, join, read_lines, read_spans

# pages៖ ទំព័រដំបូង និងចុងក្រោយនៃតួអត្ថបទ (រាប់ពី 0)
# titled៖ អក្សរបន្ទាប់ពីលេខមាត្រា គឺជាចំណងជើងមាត្រា
LAWS = {
    "trafficking": {
        "title": "ច្បាប់ស្ដីពីការបង្ក្រាបអំពើជួញដូរមនុស្ស និងអំពើធ្វើអាជីវកម្មផ្លូវភេទ",
        "reference": "ព្រះរាជក្រម នស/រកម/០២០៨/០០៥ ឆ្នាំ ២០០៨",
        "source_url": NCDD + "595", "articles": 52,
        "pages": (6, 24), "margin": 71, "right": 545, "titled": True,
    },
    "hiv": {
        "title": "ច្បាប់ស្ដីពីការបង្ការ និងការប្រយុទ្ធទប់ស្កាត់ការរីករាលដាលមេរោគអេដស៍/ជំងឺអេដស៍",
        "reference": "ឆ្នាំ ២០០២",
        "source_url": NCDD + "7873", "articles": 52,
        "pages": (2, 17), "margin": 43, "right": 553,
    },
    "biosafety": {
        "title": "ច្បាប់ស្ដីពីជីវសុវត្ថិភាព",
        "reference": "ព្រះរាជក្រម នស/រកម/០២០៨/០០៦ ឆ្នាំ ២០០៨",
        "source_url": NCDD + "4279", "articles": 45,
        "pages": (6, 28), "margin": 37, "right": 377,
    },
    "banking": {
        "title": "ច្បាប់ស្ដីពីគ្រឹះស្ថានធនាគារ និងហិរញ្ញវត្ថុ",
        "reference": "ឆ្នាំ ១៩៩៩",
        "source_url": NCDD + "7888", "articles": 76,
        "pages": (46, 73), "margin": 72, "right": 558,
    },
    "negotiable_instruments": {
        "title": "ច្បាប់ស្ដីពីឧបករណ៍អាចជួញដូរបាន និងប្រតិបត្តិការទូទាត់សងប្រាក់",
        "reference": "ឆ្នាំ ២០០៥",
        "source_url": NCDD + "7888", "articles": 234,
        "pages": (74, 198), "margin": 72, "right": 558,
    },
    "constitution": {
        "title": "រដ្ឋធម្មនុញ្ញនៃព្រះរាជាណាចក្រកម្ពុជា",
        "reference": "ឆ្នាំ ១៩៩៣ រួមវិសោធនកម្មដល់ឆ្នាំ ២០២៥",
        "source_url": NCDD + "16801", "articles": 158,
        "pages": (6, 100), "margin": 57, "right": 366,
    },
}

ARTICLE = re.compile(r"មាត្រា\s*([០-៩]+)\s*(ស្ទួន|(?=\s|[-.–:៖ៈ]|ថ្មី|$))[\s.\-–:៖ៈ]*(?:ថ្មី)?[\s.\-–:៖ៈ]*(.*)")
SECTION = re.compile(r"(គន្ថី|មាតិកា|ជំពូក|ផ្នែក|កថាភាគ)\s*(ទី)?\s*[០-៩]")
SIGNED = re.compile("រដ្ឋធម្មនុញ្ញនេះ ត្រូវបានសភា|ធ្វើនៅ|ឧបសម្ព័ន្ធ|រាជធានីភ្នំពេញ|ព្រះបរមរាជវាំង|ភ្នំពេញ[ ,]*ថ្ងៃ")


# កំហុសវាយអក្សរ ឬកូដ Limon ក្នុង PDF ដើម ដែលមិនប្ដូរន័យ
KHMER_DIGITS = str.maketrans("0123456789", "០១២៣៤៥៦៧៨៩")

TYPOS = [
    # ជើង ញ ក្នុង Limon មើលទៅដូចស្រៈ ា ដូច្នេះ «ញ្ញ» + «នេ/នៃ» ចេញមកខុសលំដាប់
    ("ញ្ញៃន", "ញ្ញនៃ"), ("ញ្ញោនះ", "ញ្ញនេះ"), ("ញ៉្ចោញ", "ញ្ចេញ"), ("ពា្ជ", "ញ្ជ"),
    ("ញ្ចោផ្សង", "ញ្ចផ្សេង"), ("ញ្ចោលី", "ញ្ចលើ"), ("ញ្ចោញ", "ញ្ចេញ"), ("ស្មគ្រ័", "ស្ម័គ្រ"),
    ("៉ គ ៉", "«គ»"), ("នេះ ៉ ", "នេះ "), ("ភាគទី ១៨", "ជំពូកទី ១៨"), ("៉្", "្"), ("ជ្ញ៉ា", "ជ្ញា"), ("អភ៉ិ", "អភិ"), ("យ៉ា់", "យ៉ា"), ("ឡ៉ើ", "ឡើ"),
    ("ន៏", "ន៍"), ("ណ៏", "ណ៍"), ("យ៏", "យ៍"), ("យិ៍", "យ៍"), ("ស៍់", "ស៍"),
    ("បត្រ័", "ប័ត្រ"), ("ទរ័", "ទ័រ"), ("÷", " ៖ "), ("ដ្ឋិិ", "ដ្ឋិ"), ("ដេិម្បី", "ដើម្បី"),
    ("គ្ព", "គ្គ"), ("ង្ព", "ង្គ"), ("ត្ឋុ", "ត្ថុ"), ("ទ្ឋ", "ទ្ធ"), ("ន្ឋ", "ន្ធ"), ("ស្ឋ", "ស្ថ"),
    ("ឬ្ថ", "ឬ "), ("ឫ្ថ", "ឬ "), ("ផ្ទៃក្ទុង", "ផ្ទៃក្នុង"), ("សីលធ៌ម", "សីលធម៌"),
    ("ជីវ់ៈ", "ជីវៈ"), ("ជីវ់ប្រៈចាំ", "ជីវៈប្រចាំ"), ("ផ្នែ់ក", "ផ្នែក"), ("ល្មើ់ស", "ល្មើស"),
    ("ក្តីះ", "ក្តី"), ("សិល្ប៉អប់រំ", "សិល្បៈអប់រំ"), ("ម៉ឹន", "ម៉ឺន"),
    ("បោះរឆ្នាត", "បោះឆ្នោត"), ("ហត្ថលេខី", "ហត្ថលេខា"),
    ("ប្តួរ", "ប្តូរ"), ("ពន្ធ័", "ព័ន្ធ"), ("សិទ្ធី", "សិទ្ធិ"), ("អ្នក្មផ្តើម", "អ្នកផ្តើម"),
    ("អ្ញាជា", "អាជ្ញា"), ("គោលការណ ណៃនាំ", "គោលការណ៍ណែនាំ"), ("ប័ណប្ណ្រកប", "ប័ណ្ណប្រកប"),
    ("កម្មៈ", "កម្ម ៖"), ("គឺៈ", "គឺ ៖"), ("់ៈ", "់ ៖"), ("ៅៈ", "ៅ ៖"), ("នាៈ", "នា ៖"),
]


def tidy(lines):
    """ដកលេខទំព័រ និងកែកំហុសដែលមាននៅក្នុង PDF ទាំងនេះ។"""
    kept = []
    for i, line in enumerate(lines):
        near_end = any(j >= len(lines) or lines[j]["page"] != line["page"] for j in (i + 1, i + 2))
        if near_end and re.fullmatch(r"[-–\s០-៩0-9]+", line["text"]):
            continue
        text = line["text"]
        for wrong, right in TYPOS:
            text = text.replace(wrong, right)
        text = re.sub(r"\s+", " ", re.sub(r"^មត្រាា", "មាត្រា", text)).strip()
        kept.append({**line, "text": text})
    return kept


def parse(lines, law):
    margin, right = law["margin"], law["right"]
    articles, sections, mode, prev, levels = [], [], None, None, []
    for line in lines:
        text, x = line["text"], line["x"]
        centred = x > margin + 50 and abs((x + line["x1"]) - (margin + right)) < 40
        if len(articles) == law["articles"] and SIGNED.match(text):
            break
        header = ARTICLE.match(text)
        if header and x < margin + 14 and int(header[1].translate(DIGITS)) == len(articles) + 1:
            rest = header[3].strip()
            articles.append({"n": header[1], "t": rest if law.get("titled") else "", "p": []})
            if rest and not law.get("titled"):
                articles[-1]["p"].append(rest)
            mode, prev = "title" if law.get("titled") else "body", line
            continue
        kind = SECTION.match(text)
        if kind and centred and len(text) < 40:
            if kind[1] not in levels:
                levels.append(kind[1])
            sections.append({"level": levels.index(kind[1]) + 1, "label": text, "title": "",
                             "start": len(articles)})
            mode = "section"
            continue
        if mode == "section":
            section = sections[-1]
            section["title"] = join(section["title"], text) if section["title"] else text
            continue
        if not articles:
            continue
        article = articles[-1]
        if mode == "title" and x > margin + 60 and prev["x1"] > right - 60:
            article["t"] = join(article["t"], text)
            prev = line
            continue
        mode = "body"
        marked = LIST_MARK.match(text)
        ended = END_MARK.search(prev["text"]) or prev["x1"] < right - 60
        if not article["p"] or x > margin + 12 and (ended or marked) or (
                re.search(r"[។៖ៈ;]$", prev["text"]) and (marked or prev["x1"] < right - 60)):
            article["p"].append(text)
        else:
            article["p"][-1] = join(article["p"][-1], text)
        prev = line
    return articles, sections


def main(law_id, pdf_path):
    law = LAWS[law_id]
    articles, sections = parse(tidy(read_lines(read_spans(pymupdf.open(pdf_path), *law["pages"]))), law)
    if len(articles) != law["articles"]:
        sys.exit(f"ឃើញ {len(articles)} មាត្រា តែរំពឹង {law['articles']}")
    for article in articles:
        # លេខមាត្រាចាស់ដែលបោះពុម្ពជាប់នឹងក្បាលមាត្រា មិនមែនជាអត្ថបទច្បាប់ទេ
        article["p"] = [p for p in article["p"] if not re.fullmatch(r"\((មាត្រា.{1,20}ចាស់\s?|មួយ)\)(\.-)?", p)]
    status = f"អត្ថបទដើម{law['reference'][law['reference'].rindex('ឆ្នាំ'):]}។ វិសោធនកម្មក្រោយៗ (បើមាន) មិនទាន់ផ្ទៀងផ្ទាត់ទេ។"
    changes = ROOT / f"tool/laws_{law_id}_changes.json"
    if changes.exists():
        data = json.loads(changes.read_text("utf-8"))
        status = data["status"]
        for section in data.get("sections", []):
            sections.append(section)
        for article in data["articles"]:
            at = int(article["n"].translate(DIGITS)) - 1
            articles[at:at + 1] = [article]
        if extra := data.get("insert"):
            # មាត្រាថ្មីដាក់ចន្លោះ ហើយមាត្រា និងជំពូកបន្ទាប់ប្ដូរលេខ
            at = extra["after"]
            for section in sections:
                if section["start"] >= at:
                    section["start"] += len(extra["articles"])
                    section["label"] = extra["labels"][section["label"]]
            sections.append({**extra["section"], "start": at})
            sections.sort(key=lambda s: s["start"])
            articles[at:at] = extra["articles"]
            for i, article in enumerate(articles[at:], at + 1):
                article["n"] = str(i).translate(KHMER_DIGITS)
    empty = [a["n"] for a in articles if not a["p"] or law.get("titled") and not a["t"]]
    if empty:
        sys.exit(f"មាត្រាគ្មានអត្ថបទ: {empty}")

    head = {"id": law_id, "title": law["title"], "reference": law["reference"],
            "status": status, "source_url": law["source_url"]}
    rows = lambda items: ",\n".join(json.dumps(i, ensure_ascii=False) for i in items)
    out = ROOT / f"data/laws/{law_id}.json"
    out.parent.mkdir(exist_ok=True)
    out.write_text(
        json.dumps(head, ensure_ascii=False)[:-1]
        + f',\n"sections": [\n{rows(sections)}\n],\n"articles": [\n{rows(articles)}\n]}}\n',
        "utf-8",
    )
    print(f"{out.relative_to(ROOT)}: {len(articles)} មាត្រា, {len(sections)} ផ្នែក")


if __name__ == "__main__":
    main(*sys.argv[1:])

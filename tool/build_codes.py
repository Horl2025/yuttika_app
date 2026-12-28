"""បង្កើត data/codes/*.json ពី PDF ផ្លូវការ ដែលប្រើអក្សរ Limon (មិនមែន Unicode)។

    pip install pymupdf
    npm install --prefix build/limon khmer-unicode-converter
    python tool/build_codes.py penal ក្រមព្រហ្មទណ្ឌ.pdf

ដំណើរការពី folder ដើមនៃ Repository។ វាឈប់ជាមួយ error បើលេខមាត្រាណាមួយខ្វះ
ឬចំនួនមាត្រាមិនត្រូវនឹង CODES។
"""

import json
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

import pymupdf

ROOT = Path(__file__).resolve().parent.parent
NCDD = "https://library.ncdd.gov.kh/detail/"

# pages៖ ទំព័រដំបូង និងចុងក្រោយនៃតួអត្ថបទ (រាប់ពី 0)
# margin / indent / right៖ គែមឆ្វេង ចូលបន្ទាត់ និងគែមស្ដាំ គិតជា point
CODES = {
    "civil": {
        "title": "ក្រមរដ្ឋប្បវេណី",
        "reference": "ព្រះរាជក្រម នស/រកម/១២០៧/០៣០ ចុះថ្ងៃទី ០៨ ខែធ្នូ ឆ្នាំ ២០០៧",
        "status": "",
        "source_url": "https://asset.cambodia.gov.kh/supreme-court/documents/law/Civil_Code.pdf",
        "articles": 1304,
        "pages": (2, 474), "margin": 57, "indent": 99, "right": 539,
    },
    "penal": {
        "title": "ក្រមព្រហ្មទណ្ឌ",
        "reference": "ព្រះរាជក្រម នស/រកម/១១០៩/០២២ ចុះថ្ងៃទី ៣០ ខែវិច្ឆិកា ឆ្នាំ ២០០៩",
        "status": "រួមបញ្ចូលវិសោធនកម្មឆ្នាំ ២០១៨ (មាត្រា ៤៣៧ ស្ទួន)",
        "source_url": NCDD + "17163",
        "articles": 672,
        "pages": (3, 247), "margin": 99, "indent": 135, "right": 563,
    },
    "criminal_procedure": {
        "title": "ក្រមនីតិវិធីព្រហ្មទណ្ឌ",
        "reference": "ព្រះរាជក្រម នស/រកម/០៨០៧/០២៤ ឆ្នាំ ២០០៧",
        "status": "រួមបញ្ចូលវិសោធនកម្មឆ្នាំ ២០១៣ (មាត្រា ២៤៧ ៣៦៨ ៣៧២ និង ៣៨២)",
        "source_url": NCDD + "635",
        "articles": 612,
        "pages": (2, 187), "margin": 66, "indent": 99, "right": 555,
    },
    "civil_procedure": {
        "title": "ក្រមនីតិវិធីរដ្ឋប្បវេណី",
        "reference": "ព្រះរាជក្រម នស/រកម/០៧០៦/០២១ ឆ្នាំ ២០០៦",
        "status": "",
        "source_url": NCDD + "15679",
        "articles": 586,
        "pages": (3, 267), "margin": 57, "indent": 93, "right": 539,
    },
}

DIGITS = str.maketrans("០១២៣៤៥៦៧៨៩", "0123456789")
HEADER = re.compile(r"\s*មាត្រា\s*([០-៩]+)\s*\.?\s*[-.–]+\s*(.*)")
LEVELS = ["គន្ថី", "មាតិកា", "ជំពូក", "ផ្នែក", "កថាភាគ"]
LIST_MARK = re.compile(r"([០-៩]+|[ក-អ])\s*[-.)]|[-–•]")
END_MARK = re.compile(r"([។៖ៈ;:]| និង| ឬ)$")
# កន្លែងបំបែកបន្ទាត់ដែលមើលមិនឃើញ (zero-width space)
ZWSP = "\u200b"


def read_spans(pdf, first, last):
    spans = []
    for number in range(first, last + 1):
        # rawdict រក្សាលំដាប់អក្សរតាមដើម។ pdftotext ធម្មតាប្ដូរលំដាប់ស្រៈ និងជើងអក្សរ
        for block in pdf[number].get_text("rawdict", flags=0)["blocks"]:
            for line in block.get("lines", []):
                for span in line["spans"]:
                    text = "".join(c["c"] for c in span["chars"])
                    spans.append({
                        "page": number,
                        "font": span["font"].split("+")[-1],
                        "x": round(span["bbox"][0]),
                        "x1": round(span["bbox"][2]),
                        "y": round(span["origin"][1]),
                        # Limon ប្រើ µ (U+00B5) ប៉ុន្តែ PDF ខ្លះឱ្យជា μ (U+03BC)
                        "text": text.replace("\xa0", " ").replace("\u03bc", "\u00b5"),
                    })
    legacy = [s for s in spans if s["font"].startswith(("Limon", "Lmn", "CHHAY"))]
    result = subprocess.run(
        ["node", str(ROOT / "tool/limon_to_unicode.mjs")],
        input=json.dumps([s["text"] for s in legacy]),
        capture_output=True, text=True, check=True, cwd=ROOT,
    )
    for span, text in zip(legacy, json.loads(result.stdout), strict=True):
        span["text"] = text
    return spans


def clean(text):
    text = re.sub(r"\s+", " ", text).strip()
    text = text.replace("ុុ", "ុ").replace("ីិ", "ី")
    # កំហុសវាយអក្សរក្នុងឯកសារដើម
    text = text.replace("លេិសីពី", "លើសពី").replace("សញ្ជាតាិ", "សញ្ជាតិ")
    text = re.sub(r" ?([។៕])", r"\1", text)
    text = re.sub(r" ៈ(?= |$)", " ៖", text)
    text = re.sub(r"(?<=[០-៩])ៈ", "៖", text)
    text = re.sub(r" (?=\u17d2)", "", text)
    # ស្រៈដែលឈរដាច់ដោយឡែកនៅដើមពាក្យ គឺជាកំហុសវាយអក្សរក្នុងឯកសារដើម
    return re.sub(r"(^| )[\u17b6-\u17c5]+(?=[\u1780-\u17b3])", r"\1", text)


def read_lines(spans):
    lines = []
    for page in sorted({s["page"] for s in spans}):
        rows = []
        for span in (s for s in spans if s["page"] == page):
            row = next((r for r in rows[-3:] if abs(r["y"] - span["y"]) <= 4), None)
            if row is None:
                row = {"page": page, "y": span["y"], "spans": []}
                rows.append(row)
            row["spans"].append(span)
        for row in sorted(rows, key=lambda r: r["y"]):
            parts = sorted(row.pop("spans"), key=lambda s: s["x"])
            visible = [s for s in parts if s["text"].strip()]
            if not visible:
                continue
            fonts = Counter()
            for s in visible:
                fonts[s["font"]] += len(s["text"])
            row["text"] = clean("".join(s["text"] for s in parts))
            row["x"], row["x1"] = visible[0]["x"], visible[-1]["x1"]
            row["font"] = fonts.most_common(1)[0][0]
            is_page_number = row["y"] > 680 and re.fullmatch(
                r"-?\s*[០-៩0-9]+\s*-?", row["text"])
            if not is_page_number:
                lines.append(row)
    return lines


def join(first, second):
    if first.endswith("-"):
        return first[:-1] + second
    if re.match(r"[០-៩(«“ឬ]", second) or re.search(r"[០-៩)»”។៖,ៗ]$", first):
        return f"{first} {second}"
    return first + ZWSP + second


def parse(lines, code):
    margin, indent, right = code["margin"], code["indent"], code["right"]
    articles, sections, mode, prev = [], [], None, None
    for line in lines:
        text, x = line["text"], line["x"]
        if len(articles) == code["articles"] and re.match(
                "ធ្វើនៅ|ឧបសម្ព័ន្ធ|រាជធានីភ្នំពេញ", text):
            break
        header = HEADER.match(text)
        if header and x < margin + 14:
            number = int(header[1].translate(DIGITS))
            if number != len(articles) + 1:
                sys.exit(f"ទំព័រ {line['page']}: រំពឹងមាត្រា {len(articles) + 1} តែឃើញ {number}")
            articles.append({"n": header[1], "t": text[header.start(2):], "p": []})
            mode, prev = "title", line
            continue
        level = next((i for i, name in enumerate(LEVELS)
                      if re.match(name + r"\s*(ទី|ទោល)", text)), None)
        if level is not None and x > margin + 60 and len(text) < 25:
            sections.append({"level": level + 1, "label": text, "title": "",
                             "start": len(articles)})
            mode = "section"
            continue
        if mode == "section":
            section = sections[-1]
            section["title"] = join(section["title"], text) if section["title"] else text
            continue
        if not articles:
            sys.exit(f"ទំព័រ {line['page']}: អត្ថបទមុនមាត្រា ១: {text}")
        article = articles[-1]
        if mode == "title":
            full = prev["x1"] > right - 25
            if (indent + 39 <= x < indent + 80 or full and x <= margin + 3
                    or full and line["x1"] < right - 60
                    and not re.search("[។៖:]$", text)):
                article["t"] = join(article["t"], text)
            else:
                article["p"].append(text)
                mode = "body"
            prev = line
            continue
        ended = END_MARK.search(prev["text"]) or prev["x1"] < right - 60
        marked = LIST_MARK.match(text)
        if (x > margin + 12 and (ended or marked)
                or re.search(r"[។៖ៈ;]$", prev["text"])
                and (marked or prev["x1"] < right - 60)):
            article["p"].append(text)
        else:
            article["p"][-1] = join(article["p"][-1], text)
        prev = line
    return articles, sections


def main(code_id, pdf_path):
    code = CODES[code_id]
    lines = read_lines(read_spans(pymupdf.open(pdf_path), *code["pages"]))
    articles, sections = parse(lines, code)
    if len(articles) != code["articles"]:
        sys.exit(f"ឃើញ {len(articles)} មាត្រា តែរំពឹង {code['articles']}")
    empty = [a["n"] for a in articles if not a["t"] or not a["p"]]
    if empty:
        sys.exit(f"មាត្រាគ្មានអត្ថបទ: {empty}")

    additions = ROOT / f"tool/codes_{code_id}_additions.json"
    if additions.exists():
        for extra in json.loads(additions.read_text("utf-8")):
            if "replace" in extra:
                at = next(i for i, a in enumerate(articles) if a["n"] == extra["replace"])
                articles[at] = extra["article"]
                continue
            at = next(i for i, a in enumerate(articles) if a["n"] == extra["after"]) + 1
            articles.insert(at, extra["article"])
            for section in sections:
                if section["start"] >= at:
                    section["start"] += 1

    head = {"id": code_id, **{k: code[k] for k in ("title", "reference", "status", "source_url")}}
    rows = lambda items: ",\n".join(json.dumps(i, ensure_ascii=False) for i in items)
    out = ROOT / f"data/codes/{code_id}.json"
    out.write_text(
        json.dumps(head, ensure_ascii=False)[:-1]
        + f',\n"sections": [\n{rows(sections)}\n],\n"articles": [\n{rows(articles)}\n]}}\n',
        "utf-8",
    )
    print(f"{out.relative_to(ROOT)}: {len(articles)} មាត្រា, {len(sections)} ផ្នែក")


if __name__ == "__main__":
    main(*sys.argv[1:])

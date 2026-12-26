import hashlib
import json
import os
import sys
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urljoin

import requests
from bs4 import BeautifulSoup

DATA_DIR = Path(__file__).resolve().parent.parent / "data"
FEED_PATH = DATA_DIR / "laws_feed.json"
# បញ្ជីតំណទាំងអស់ដែលធ្លាប់ឃើញ។ ដាក់ដាច់ដោយឡែក ដើម្បីកុំឱ្យ feed ដែលកម្មវិធីទាញយកធំឡើងៗ
SEEN_PATH = DATA_DIR / "seen_links.json"
MAX_PENDING = 200

MINISTRY_SOURCES = [
    {"name": "MOJ_BookLibrary", "url": "https://www.moj.gov.kh/kh/book-library"},
    {"name": "CCC_Library", "url": "https://www.ccc.gov.kh/library.php"},
    {"name": "OCM_Portal", "url": "https://www.ocm.gov.kh/"},
    # បណ្ណាល័យ គ.ជ.អ.ប. តាមប្រភេទឯកសារ (ទំព័រដើមមានតែសៀវភៅ និងមឺនុយ)
    *(
        {
            "name": f"NCDD_{kind}",
            "url": f"https://library.ncdd.gov.kh/product?category={category}",
        }
        for kind, category in [
            ("RoyalKram", 21),
            ("Law", 7),
            ("SubDecree", 5),
            ("Prakas", 9),
            ("Constitution", 11),
        ]
    ),
]

# ទំព័រដែល firewall របស់គេហទំព័រផ្ញើមក ជាមួយ HTTP 200
BLOCKED_TITLES = {"Request Rejected", "Rejected Request"}

KEYWORDS = ["រដ្ឋធម្មនុញ្ញ", "វិសោធនកម្ម", "ព្រះរាជក្រម", "អនុក្រឹត្យ", "ច្បាប់", "ក្រម", "ប្រកាស"]


def sha256_text(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def load_json(path: Path, default):
    if path.exists():
        return json.loads(path.read_text(encoding="utf-8"))
    return default


def save_json(path: Path, data) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def scan_source(src: dict) -> list[dict]:
    """ត្រឡប់តំណច្បាប់ទាំងអស់លើទំព័រមួយ។ បោះ error បើទំព័រត្រូវបានរារាំង ឬទទេ។"""
    headers = {"User-Agent": "YuttikaLegalEduWatcher/1.0 (Cambodia Legal Education)"}
    resp = requests.get(src["url"], headers=headers, timeout=25)
    resp.raise_for_status()
    soup = BeautifulSoup(resp.content, "html.parser")

    # បើមិនពិនិត្យទេ ទំព័ររារាំងនឹងមើលទៅដូចជា «គ្មានច្បាប់ថ្មី»
    if soup.title and soup.title.get_text(strip=True) in BLOCKED_TITLES:
        raise RuntimeError("blocked by the website's firewall")
    links = soup.find_all("a", href=True)
    if not links:
        raise RuntimeError("page has no links (blocked, or rendered by JavaScript)")

    records = []
    for a in links:
        # អក្សរ zero-width space ក្នុងចំណងជើងខ្មែរធ្វើឱ្យរកពាក្យគន្លឹះមិនឃើញ
        text = a.get_text(" ", strip=True).replace("\u200b", "")
        title = " ".join(text.split())
        full_url = urljoin(src["url"], a["href"])
        if not title or not full_url.startswith(("http://", "https://")):
            continue
        if "/product?category=" in full_url:  # មឺនុយប្រភេទ មិនមែនឯកសារ
            continue
        if not full_url.lower().endswith(".pdf") and not any(
            k in title for k in KEYWORDS
        ):
            continue
        records.append(
            {
                "hash": sha256_text(f"{src['name']}|{title}|{full_url}"),
                "source": src["name"],
                "title": title,
                "url": full_url,
                "is_amendment": "វិសោធនកម្ម" in title,
                "detected_at": datetime.now(timezone.utc).isoformat(),
                "status": "PENDING_LEGAL_REVIEW",
            }
        )
    return records


def build_alert(items: list[dict], baseline_count: int, failed: list[str]) -> str:
    lines = []
    if items:
        lines.append(f"⚖️ [យុត្តិកា Bot] រកឃើញឯកសារច្បាប់/វិសោធនកម្មថ្មី {len(items)}៖")
        for item in items[:10]:
            flag = "🔴 វិសោធនកម្ម" if item["is_amendment"] else "📄 ច្បាប់/ឯកសារ"
            lines.append(
                f"\n{flag} ({item['source']})\n• {item['title'][:150]}\n• {item['url']}"
            )
        if len(items) > 10:
            lines.append(f"\n… និង {len(items) - 10} ទៀតក្នុង data/laws_feed.json")
    if baseline_count:
        lines.append(f"✅ ចាប់ផ្ដើមតាមដាន៖ បានកត់ត្រាឯកសារដែលមានស្រាប់ {baseline_count}")
    if failed:
        lines.append(f"\n⚠️ ពិនិត្យមិនបាន៖ {', '.join(failed)}")
    return "\n".join(lines)[:4096]


def send_telegram_alert(text: str) -> None:
    token = os.getenv("TELEGRAM_BOT_TOKEN")
    chat_id = os.getenv("TELEGRAM_CHAT_ID")
    if not token or not chat_id or not text:
        return
    try:
        resp = requests.post(
            f"https://api.telegram.org/bot{token}/sendMessage",
            json={"chat_id": chat_id, "text": text},
            timeout=15,
        )
        if not resp.ok:
            print(f"::warning::Telegram alert failed: HTTP {resp.status_code}")
    except requests.RequestException as exc:
        # សារ error មាន URL ដែលមាន token ដូច្នេះបង្ហាញតែប្រភេទ error
        print(f"::warning::Telegram alert failed: {type(exc).__name__}")


def run_watcher() -> int:
    feed = load_json(FEED_PATH, None)
    if feed is None:
        print(f"::error::{FEED_PATH} is missing")
        return 1
    seen = load_json(SEEN_PATH, {})

    newly_found, failed, baseline_count = [], [], 0
    for src in MINISTRY_SOURCES:
        try:
            records = scan_source(src)
        except (requests.RequestException, RuntimeError) as exc:
            print(f"::warning::Failed scanning {src['name']}: {exc}")
            failed.append(src["name"])
            continue

        # លើកដំបូងដែលឃើញប្រភពណាមួយ ឯកសារទាំងអស់លើទំព័រមិនមែន «ថ្មី» ទេ
        first_run = src["name"] not in seen
        known = seen.setdefault(src["name"], [])
        for record in records:
            if record["hash"] in known:
                continue
            known.append(record["hash"])
            if first_run:
                baseline_count += 1
            else:
                newly_found.append(record)
        print(f"[OK] {src['name']}: {len(records)} law link(s)")

    save_json(SEEN_PATH, seen)
    if newly_found:
        pending = newly_found + feed.get("pending_detected_links", [])
        feed["pending_detected_links"] = pending[:MAX_PENDING]
        feed["updated_at"] = datetime.now(timezone.utc).isoformat()
        save_json(FEED_PATH, feed)
    print(f"[OK] {len(newly_found)} new, {baseline_count} baseline item(s).")

    if newly_found or baseline_count or failed:
        send_telegram_alert(build_alert(newly_found, baseline_count, failed))
    # បើពិនិត្យមិនបានទាំងអស់ ឱ្យ GitHub Actions បង្ហាញថាបរាជ័យ
    return 1 if len(failed) == len(MINISTRY_SOURCES) else 0


if __name__ == "__main__":
    sys.exit(run_watcher())

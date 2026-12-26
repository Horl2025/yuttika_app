import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import requests

import watcher

SRC = [{"name": "A", "url": "https://a.test/lib"}, {"name": "B", "url": "https://b.test/"}]


def page(html: str) -> requests.Response:
    resp = requests.Response()
    resp.status_code = 200
    resp._content = html.encode("utf-8")
    return resp


LAW = '<a href="/x.pdf">ច្បាប់ ក</a><a href="/about">អំពីយើង</a>'
NEW = LAW + '<a href="/y">វិសោធន\u200bកម្ម ខ</a><a href="/product?category=7">ច្បាប់</a>'
BLOCKED = "<html><head><title>Rejected Request</title></head><a href='#'>Go Back</a></html>"


class WatcherTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.feed = Path(tmp.name) / "feed.json"
        self.feed.write_text('{"updated_at": "x", "pending_detected_links": []}')
        self.alerts = []
        for name, value in {
            "FEED_PATH": self.feed,
            "SEEN_PATH": Path(tmp.name) / "seen.json",
            "MINISTRY_SOURCES": SRC,
            "send_telegram_alert": self.alerts.append,
        }.items():
            patcher = mock.patch.object(watcher, name, value)
            patcher.start()
            self.addCleanup(patcher.stop)

    def run_with(self, a: str, b: str) -> int:
        pages = {"https://a.test/lib": a, "https://b.test/": b}
        with mock.patch.object(
            watcher.requests, "get", side_effect=lambda url, **_: page(pages[url])
        ):
            return watcher.run_watcher()

    def pending(self) -> list:
        return json.loads(self.feed.read_text())["pending_detected_links"]

    def test_first_run_is_baseline_then_only_new_links_are_reported(self):
        self.assertEqual(self.run_with(LAW, LAW), 0)
        self.assertEqual(self.pending(), [])
        self.assertEqual(self.run_with(NEW, LAW), 0)
        self.assertEqual([p["url"] for p in self.pending()], ["https://a.test/y"])
        self.assertTrue(self.pending()[0]["is_amendment"])
        self.assertEqual(self.run_with(NEW, LAW), 0)
        self.assertEqual(len(self.pending()), 1)
        self.assertEqual(len(self.alerts), 2)

    def test_blocked_source_is_reported_and_keeps_its_baseline_for_later(self):
        self.assertEqual(self.run_with(LAW, BLOCKED), 0)
        self.assertIn("B", self.alerts[0])
        self.assertEqual(self.run_with(LAW, LAW), 0)
        self.assertEqual(self.pending(), [])

    def test_fails_when_every_source_is_blocked(self):
        self.assertEqual(self.run_with(BLOCKED, "<html></html>"), 1)


if __name__ == "__main__":
    unittest.main()

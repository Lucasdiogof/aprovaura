"""Synthetic contract tests; no connection or real educational material."""
import json
from pathlib import Path
import tempfile
import unittest
from apply_flashcards_to_db import load_seed, load_translations

BASE = {
    "id": "FC-testmat-fc100001-0001", "catalog_node_id": "fc100001-0000-0000-0000-000000000001",
    "subject": "testmat", "kind": "conceito", "level": "fundamental", "front_md": "SYNTHETIC FRONT",
    "back_md": "SYNTHETIC BACK", "categories": ["enem"], "review_state": "rascunho",
    "requires_human_review": True, "version": 1,
}


class ImportTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.path = Path(self.tmp.name) / "fixture.json"

    def write(self, obj):
        self.path.write_text(json.dumps(obj), encoding="utf-8")
        return self.path

    def test_seed_and_duplicate(self):
        self.assertEqual(load_seed(self.write({"contract_version": "1.1.0", "flashcards": [BASE]})), [BASE])
        with self.assertRaises(ValueError):
            load_seed(self.write({"contract_version": "1.1.0", "flashcards": [BASE, BASE]}))

    def test_reject_publishing_and_invalid_categories(self):
        for changes in ({"published": True}, {"review_state": "aprovada"},
                        {"categories": ["enem", "enem"]}, {"id": "FC-testmat-00000000-0001"},
                        {"front_md": "   "}):
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                load_seed(self.write({"contract_version": "1.1.0", "flashcards": [{**BASE, **changes}]}))

    def test_translation_sidecar(self):
        tr = {"target_type": "flashcard", "target_id": BASE["id"], "locale": "en",
              "source_version": 1, "front_md": "TEST FRONT EN", "back_md": "TEST BACK EN"}
        rows, skipped = load_translations(self.write({"traducoes": [tr, {"target_type": "ficha"}]}))
        self.assertEqual((len(rows), skipped), (1, 1))
        with self.assertRaises(ValueError):
            load_translations(self.write({"traducoes": [{**tr, "published": True}]}))
        with self.assertRaises(ValueError):
            load_translations(self.write({"traducoes": [tr, tr]}))


if __name__ == "__main__":
    unittest.main()

import json
import pathlib
import tempfile
import unittest
from validate_deck_text import validate_deck_text

ROOT = pathlib.Path(__file__).resolve().parents[1]

class DeckTests(unittest.TestCase):
    def test_single_card_text_limits(self):
        cases = (
            ({"front": "e\u0301" * 48, "back": "界" * 24}, None),
            ({"front": "a" * 49, "back": "x"}, "front uses 49"),
            ({"front": "x", "back": "界" * 25}, "back uses 50"),
            ({"front": "x", "reading": "r" * 20, "back": "b" * 23}, None),
            ({"front": "x", "reading": "r" * 20, "back": "b" * 24}, "reading + back uses 49"),
            ({"front": "a\nb", "back": "x"}, "front must be one line"),
        )
        with tempfile.TemporaryDirectory() as directory:
            path = pathlib.Path(directory) / "single.json"
            for fields, error in cases:
                with self.subTest(fields=fields):
                    path.write_text(json.dumps({"cards": [{"id": "solo", **fields}]}), encoding="utf-8")
                    if error is None:
                        validate_deck_text(path)
                    else:
                        with self.assertRaises(ValueError) as caught:
                            validate_deck_text(path)
                        self.assertIn(f"cards[0] (solo) {error}", str(caught.exception))

    def test_all_decks(self):
        files = sorted((ROOT / 'decks').glob('*.json'))
        self.assertTrue(files)
        ids = set()
        pairs = set()
        for path in files:
            with self.subTest(path=path.name):
                validate_deck_text(path)
            deck = json.loads(path.read_text(encoding='utf-8'))
            self.assertEqual(deck['schemaVersion'], 1)
            self.assertNotIn(deck['id'], ids)
            ids.add(deck['id'])
            for key in ('id', 'language', 'languageCode', 'translationLanguageCode', 'title'):
                self.assertTrue(isinstance(deck[key], str) and deck[key].strip())
            self.assertIs(type(deck['level']), int)
            self.assertGreaterEqual(deck['level'], 1)
            pair = (deck['languageCode'], deck['level'])
            self.assertNotIn(pair, pairs)
            pairs.add(pair)
            self.assertTrue(deck['cards'])
            card_ids = set()
            for card in deck['cards']:
                for key in ('id', 'front', 'back'):
                    self.assertTrue(isinstance(card[key], str) and card[key].strip())
                self.assertNotIn(card['id'], card_ids)
                card_ids.add(card['id'])
                if 'reading' in card:
                    self.assertIsInstance(card['reading'], str)
        self.assertIn('ka-1', ids)
        self.assertIn('tr-1', ids)
        self.assertIn('tr-2', ids)

    def test_georgian_level_one(self):
        deck = json.loads((ROOT / 'decks/georgian-1.json').read_text(encoding='utf-8'))
        self.assertEqual(len(deck['cards']), 30)
        self.assertTrue(all(any('\u10d0' <= ch <= '\u10ff' for ch in c['front']) for c in deck['cards']))
        self.assertEqual([c['back'] for c in deck['cards'][10:20]], [f'{name} ({i})' for i, name in enumerate('One Two Three Four Five Six Seven Eight Nine Ten'.split(), 1)])

    def test_turkish_level_one(self):
        deck = json.loads((ROOT / 'decks/turkish-1.json').read_text(encoding='utf-8'))
        self.assertEqual((deck['id'], deck['languageCode'], deck['level']), ('tr-1', 'tr', 1))
        self.assertEqual(deck['translationLanguageCode'], 'en')
        self.assertEqual(len(deck['cards']), 30)
        self.assertEqual([c['front'] for c in deck['cards'][10:20]], 'Bir İki Üç Dört Beş Altı Yedi Sekiz Dokuz On'.split())
        self.assertEqual(len({c['front'] for c in deck['cards']}), 30)

    def test_turkish_level_two(self):
        deck = json.loads((ROOT / 'decks/turkish-2.json').read_text(encoding='utf-8'))
        self.assertEqual((deck['id'], deck['languageCode'], deck['level']), ('tr-2', 'tr', 2))
        self.assertEqual(deck['translationLanguageCode'], 'en')
        self.assertEqual(len(deck['cards']), 30)
        first = json.loads((ROOT / 'decks/turkish-1.json').read_text(encoding='utf-8'))
        cards = first['cards'] + deck['cards']
        self.assertEqual(len({c['id'] for c in cards}), 60)
        self.assertEqual(len({c['front'] for c in cards}), 60)
        for card in cards:
            for field in ('front', 'back', 'reading'):
                self.assertFalse(any(ch.isdigit() for ch in card.get(field, '')), card['id'])

if __name__ == '__main__':
    unittest.main()

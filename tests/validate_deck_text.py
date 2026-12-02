"""Check the two text lines printed on each wallpaper card before packaging."""
import json
from pathlib import Path
import sys
import unicodedata

DECKS = Path(__file__).resolve().parents[1] / "decks"
MAX_LINE_UNITS = 48


def validate_deck_text(path):
    cards = json.loads(path.read_text(encoding="utf-8"))["cards"]
    if not isinstance(cards, list) or not cards:
        raise ValueError("cards must be a nonempty array")

    for index, card in enumerate(cards):
        label = f"cards[{index}] ({card.get('id', '?')})"
        for key in ("front", "back"):
            if not isinstance(card.get(key), str) or not card[key].strip():
                raise ValueError(f"{label} {key} must be nonempty text")
        reading = card.get("reading", "")
        if not isinstance(reading, str):
            raise ValueError(f"{label} reading must be text")
        translation = reading + "  ·  " + card["back"] if reading else card["back"]
        for field, line in (("front", card["front"]), ("reading + back" if reading else "back", translation)):
            line = unicodedata.normalize("NFC", line)
            if any(unicodedata.category(ch) in ("Cc", "Zl", "Zp") for ch in line):
                raise ValueError(f"{label} {field} must be one line without control characters")
            units = sum(2 if unicodedata.east_asian_width(ch) in ("F", "W") else 1 for ch in line)
            if units > MAX_LINE_UNITS:
                raise ValueError(f"{label} {field} uses {units} units (limit {MAX_LINE_UNITS})")


if __name__ == "__main__":
    failed = False
    for path in sorted(DECKS.glob("*.json")):
        try:
            validate_deck_text(path)
        except (ValueError, KeyError, TypeError, AttributeError) as error:
            print(f"{path.name}: {error}", file=sys.stderr)
            failed = True
    sys.exit(int(failed))

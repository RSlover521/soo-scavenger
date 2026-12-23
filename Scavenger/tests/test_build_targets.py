"""Offline regressions for public and redacted Roblox metadata."""
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import build_multiplayer as builder


class Targets(unittest.TestCase):
    def verify(self, target, identity, places, cursor=None):
        universe, lobby, match = places
        with patch.object(builder, "get_json", side_effect=[
            {"data": [{"id": identity[0], "rootPlaceId": identity[1], "name": "[TITLE UNAVAILABLE]"}]},
            {"nextPageCursor": cursor, "data": [{"universeId": universe, "id": p} for p in (match, lobby)]},
        ]):
            builder.verify(*target)

    def test_public(self):
        prod = builder.PRODUCTION
        self.verify(prod, prod[:2], prod)
        with self.assertRaises(ValueError):
            self.verify(prod, (0, 0), prod)

    def test_masked_private(self):
        private = builder.REHEARSAL
        self.verify(private, (0, 0), private)

    def test_reject_mismatch(self):
        private = builder.REHEARSAL
        universe, lobby, match = private
        wrong = (universe, lobby, 77043844720813)
        for args in [
            (wrong, (0, 0), wrong),
            ((universe, match, lobby), (0, 0), private),
            (private, (universe, match), private),
            (private, (0, 0), wrong),
            (private, (0, 0), private, "more"),
            ((universe, lobby, builder.PRODUCTION[2]), (universe, lobby), private),
        ]:
            with self.subTest(args=args), self.assertRaises(ValueError):
                self.verify(*args)


if __name__ == "__main__":
    unittest.main()

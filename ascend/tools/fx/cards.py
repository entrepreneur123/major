"""The pictures on the ordinary cards (and four prisms): each is a small scene that shows what the card does.

The figures they share are in cardbase.py, the scenes in cards_a.py ... cards_d.py; a drawing has the name of its card
(src/ui/card_art.gd puts it on the card: "atk" is the picture of stat:atk)."""
import cards_a, cards_b, cards_c, cards_d

TINT = (66, 120, 226)
BOOK = {}
for m in (cards_a, cards_b, cards_c, cards_d):
    _both = set(BOOK) & set(m.BOOK)
    assert not _both, "two drawings of one name: %s" % sorted(_both)
    BOOK.update(m.BOOK)

"""The playthings the augments bring into the round: toys_cards.py (ordinary cards) and toys_prisms.py, in one picture."""
import toys_cards, toys_prisms

TINT = (120, 40, 230)
_both = set(toys_cards.BOOK) & set(toys_prisms.BOOK)
assert not _both, "two drawings of one name, the second would take the place of the first: %s" % sorted(_both)
BOOK = {**toys_cards.BOOK, **toys_prisms.BOOK}

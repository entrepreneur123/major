"""The prisms' own drawings: prisms_a.py (the first half) and prisms_b.py (the second), in one picture."""
TINT = (120, 40, 230)
BOOK = {}
try:
    import prisms_a
    BOOK = {**BOOK, **prisms_a.BOOK}
except ImportError:
    pass
try:
    import prisms_b
    BOOK = {**BOOK, **prisms_b.BOOK}
except ImportError:
    pass

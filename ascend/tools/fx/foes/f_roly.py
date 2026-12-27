"""오뚝이: a roly-poly toy, all its weight in its bottom. The face is a drawing of its own: the game slides it round the head as the toy turns."""
from foebase import *
from f_roller import inside


# the hair on its head, hand by hand: 0-2 as it lies by itself, 3 / 4 blown to the left, a little and all the way, 5 / 6 to the right
CURL = [[(-1, -71), (-3.4, -77.4), (1.4, -83), (8, -80.4), (6.4, -75.6)]] * 3 + [
    [(-1, -71), (-6, -77), (-5.6, -83.6), (1, -84), (2.4, -79.4)],
    [(-1, -71), (-7.4, -75.4), (-13.6, -78), (-17.6, -73.6), (-13.6, -70.4)],
    [(-1, -71), (.4, -77.8), (6.8, -81), (12.6, -76.6), (9.8, -72.4)],
    [(-1, -71), (4.4, -76), (11.4, -77.4), (16.8, -72.6), (13, -68.6)]]


def body(f, v):
    """without its face and its buttons: the game slides those round it as it turns. The hands are where its hair is blown"""
    p = pg(68, 88, 40 + v * 7)
    j, i = [(0, 0), (.7, -.5), (-.6, .6), (.4, .3), (-.3, -.4), (-.4, .4), (.5, 0)][v]
    form(p, [(27.5, -23), (25, -11), (14.5, -2.4), (0, 0), (-14.5, -2.4), (-25, -11), (-27.5, -23), (-23.5, -36), (-13.6, -44.5), (-18.4 + j, -53), (-16, -64 + i), (-8, -70.6), (0, -72),
             (8, -70.6), (16, -64 + i), (18.4 + j, -53), (13.6, -44.5), (23.5, -36)], sharp=(8, 16))
    inside(p, [(-40, -46), (-13.6, -43.6), (-6, -40), (0, -39.4), (6, -40), (13.6, -43.6), (40, -46), (40, 10), (-40, 10)], sharp=(0, 1, 5, 6, 7, 8))
    ln(p, [(-13.6, -44), (-7, -40.2), (0, -39.2), (7, -40.2), (13.6, -44)], 3.6, head=.02, tail=.02)
    ln(p, [(-20.6, -27), (-20.6, -18), (-15.4, -10)], 3.8, WHT, .3, .5)
    ln(p, CURL[v], 3.8, head=.03, tail=.45)
    return p


def face(f, v):
    """0 put out, 1 cross, 2 knocked silly, 3 struck. The page's middle is the middle of the face; its two buttons are on it too,
    because they go round with it: the game lays the page slanted, so that they go further than the face does"""
    p = pg(38, 17, 70 + f * 5 + v, 40)
    dab(p, .5, 25, 2.5)
    dab(p, .6, 35.5, 2.5)
    if f in (0, 1):
        for s in (-1, 1):
            dab(p, s * 6, -1, 2.7)
            if f == 0:
                ln(p, [(s * 11, -6), (s * 6.5, -7), (s * 1.8, -6.2)], 3.4, head=.12, tail=.12)
            else:
                ln(p, [(s * 12, -9.6), (s * 7, -7.2), (s * 1.6, -3.2)], 4.2, head=.12, tail=.08)
        if f == 0:
            ln(p, [(-4.6, 8.4), (0, 6.6), (4.6, 7.6)], 3.0, head=.2, tail=.25)
        else:
            ln(p, [(-5, 9.4), (-1.6, 6.6), (1.6, 6.6), (5, 9.4)], 3.2, head=.15, tail=.15)
    elif f == 2:
        for s in (-1, 1):
            ln(p, [(s * 6.4 - 3, -4.6), (s * 6.4 + 3, 1)], 3.0, head=.15, tail=.15)
            ln(p, [(s * 6.4 + 3, -4.6), (s * 6.4 - 3, 1)], 3.0, head=.15, tail=.15)
        dab(p, 0, 7.6, 2.6)
    else:
        for s in (-1, 1):
            ln(p, [(s * 10.4, -5.6), (s * 3.6, -1.8)], 3.2, head=.15, tail=.08)
            ln(p, [(s * 3.6, -1.8), (s * 10.4, 1.6)], 3.2, head=.08, tail=.15)
        dab(p, 0, 7.6, 3)
    return p


BOOK = {"roly": (body, 1, 7, False), "roly_face": (face, 4, 1, False)}

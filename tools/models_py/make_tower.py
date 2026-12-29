"""Lookout tower you can climb: stairs run around the outside, 5 flights to a roofed deck.   python3 make_tower.py out.glb"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
DARK, GREY, BROWN, RUST, CONC = (.085, .055, .038), (.22, .20, .175), (.15, .09, .05), (.20, .085, .04), (.30, .29, .27)
m = Model(17); S, C, RISE, N = 3.2, 1.2, 2.6, 5; TOP = RISE * N; run = 2 * S - 2 * C; I = S - C
Y = A(0, 1, 0)
for x in (-1, 1):
    for z in (-1, 1):
        for q in (S - .12, I - .1): m.box((x * q, -.3, z * q), (.5, 1.2, .5), CONC, STONE); m.beam((x * q, .2, z * q), (x * q, TOP + (2.5 if q > I else 0), z * q), .22, .22, DARK); m.solid((x * q, TOP / 2, z * q), (.24, TOP + 1, .24))
for k in range(N):      # cross bracing of the core
    y0, y1 = k * RISE + .2, (k + 1) * RISE
    for s in (1, -1):
        for a, b in ((1, -1), (-1, 1)): m.beam((a * I, y0, s * (I - .1)), (b * I, y1, s * (I - .1)), .06, .13, BROWN); m.beam((s * (I - .1), y0, a * I), (s * (I - .1), y1, b * I), .06, .13, BROWN)
        m.beam((-S, y1 - .22, s * (I - .1)), (S, y1 - .22, s * (I - .1)), .12, .18, DARK); m.beam((s * (I - .1), y1 - .22, -S), (s * (I - .1), y1 - .22, S), .12, .18, DARK)
mid = S - C / 2; ang = np.degrees(np.arctan2(RISE, run))
def rail(a, b, solid=True):
    a, b = A(*a), A(*b); n = max(2, int(np.linalg.norm((b - a) * A(1, 0, 1)) / .9) + 1)
    for i in range(n): p = a + (b - a) * i / (n - 1); m.box(p + Y * .5, (.07, 1.05, .07), GREY)
    for h in (.35, .68, 1.02): m.beam(a + Y * h, b + Y * h, .045, .09, GREY)
    if solid: d = b - a; L = np.linalg.norm(d); d /= L; x = np.cross(Y, d); x /= np.linalg.norm(x); m.solid((a + b) / 2 + Y * .6, (.07, 1.3, L), np.stack([x, np.cross(d, x), d], 1))
for k in range(N):
    m.push((0, k * RISE, 0), rot(y=90 * k))      # each flight climbs along +X on the side facing +Z, the next one is a quarter turn on
    if k: m.solid((-mid, -.06, mid), (C, .12, C)); [m.box((-S + (i + .5) * C / 7, -.02, mid), (C / 7 - .008, .04, C), GREY) for i in range(7)]; rail((-S + .04, 0, S - .04), (-I, 0, S - .04)); rail((-S + .04, 0, I), (-S + .04, 0, S - .04)); m.beam((-S, -.12, I + .06), (-I, -.12, I + .06), .1, .16, DARK); m.beam((-S, -.12, S - .06), (-I, -.12, S - .06), .1, .16, DARK)
    n = 13
    for i in range(1, n + 1):
        if (k, i) in ((1, 5), (3, 8)): continue        # missing treads
        m.box((-I + (i - .5) * run / n, i * RISE / n - .02, mid), (run / n + .03, .045, C - .1), GREY, R=rot(x=m.rng.normal(0, .6)))
    for z in (S - .05, I + .05): m.beam((-I, .02, z), (I, RISE + .02, z), .07, .26, DARK)
    m.solid((0, RISE / 2 - .03, mid), (np.hypot(run, RISE) + .1, .08, C), rot(z=ang)); rail((-I, .05, S - .04), (I, RISE + .05, S - .04)); rail((-I, .05, I + .03), (I, RISE + .05, I + .03)); m.pop()
# top deck: everything except the strip above the last flight
m.push((0, TOP, 0), rot(y=90 * (N - 1)))
W = 2 * S; z = -S
while z < I - .02: h = min(.15, I - z); m.box((0, -.02, z + h / 2), (W, .04, h - .008), GREY); z += .15
for i in range(8): m.box((I + (i + .5) * C / 8, -.02, mid), (C / 8 - .008, .04, C), GREY)
m.solid((0, -.06, (I - S) / 2), (W, .12, I + S)); m.solid((mid, -.06, mid), (C, .12, C))
for q in (-S + .05, 0, S - .05): m.beam((q, -.14, -S), (q, -.14, I), .12, .2, DARK)
e = S - .05; rail((-e, 0, -e), (e, 0, -e)); rail((-e, 0, -e), (-e, 0, I)); rail((e, 0, -e), (e, 0, e)); rail((I, 0, e), (e, 0, e)); rail((-e, 0, I - .02), (I - .02, 0, I - .02))
m.box((-1.2, .43, -2.6), (2.2, .05, .34), BROWN); [m.box((-1.2 + s * .9, .21, -2.6), (.07, .42, .3), DARK) for s in (1, -1)]; m.solid((-1.2, .22, -2.6), (2.2, .45, .34))
m.box((1.6, .95, -2.75), (.9, .04, .55), GREY, R=rot(x=22)); m.box((1.6, .985, -2.75), (.42, .02, .30), (.40, .37, .28), PLAIN, rot(x=22, y=6)); m.box((1.6, .5, -2.85), (.12, .9, .12), DARK); m.solid((1.6, .5, -2.8), (.9, 1.0, .4))
R4 = 3.9; ap = 4.3
for q in range(4):      # hipped roof
    m.push((0, 0, 0), rot(y=90 * q)); sl = np.hypot(R4, ap - 2.45); u = A(0, 2.45 - ap, R4) / sl; nr = A(0, R4, ap - 2.45) / sl; y = .1
    m.beam((-S + .1, 2.5, S - .1), (S - .1, 2.5, S - .1), .14, .16, DARK); m.beam((0, ap - .05, 0), (R4, 2.4, R4), .1, .12, DARK)
    while y < sl: w = 2 * R4 * y / sl; [m.box(A(-w / 2 + (i + .5) * w / max(1, int(w / .4)), ap, 0) + nr * (.05 + .006 * (i % 2)) + u * y, (w / max(1, int(w / .4)) - .01, .022, .40), (.10, .055, .045), FELT, np.stack([A(1, 0, 0), nr, u], 1) @ rot(x=2), var=.3) for i in range(max(1, int(w / .4))) if m.rng.random() > .05]; y += .33
    m.pop()
m.pipe((0, ap - .1, 0), (0, ap + 1.1, 0), .03, RUST); m.pop(); m.save(sys.argv[1])

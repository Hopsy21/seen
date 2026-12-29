"""The tree SEEN broke and dropped on our car, in the car's own space (car along Z, roof at the origin).   python3 make_fallen.py out_dir"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
BARK, RAW, DARK, BLOOD = (.115, .085, .062), (.46, .33, .19), (.05, .035, .025), (.10, .008, .006)
m = Model(77); rng = m.rng
P = [A(-4.25, 1.38, -.55), A(-2.2, 1.29, -.42), A(0, 1.19, -.28), A(2.2, 1.0, -.16), A(4.6, .66, .05), A(7.4, .34, .42)]; RR = [.37, .345, .315, .27, .20, .10]
for a, b, r, q in zip(P, P[1:], RR, RR[1:]): m.pipe(a, b, r, BARK, WOOD, 14, q); m.beam(a, b, .001, .001, BARK); d = b - a; L = np.linalg.norm(d); d /= L; x = np.cross(A(0, 1, 0), d); x /= np.linalg.norm(x); m.solid((a + b) / 2, (r * 1.6, r * 1.6, L), np.stack([x, np.cross(d, x), d], 1))
for i in range(22):      # bark ridges
    j = rng.integers(0, 4); a, b = P[j], P[j + 1]; th = rng.uniform(0, 6.28); u, w = sorted(rng.uniform(0, 1, 2)); e = A(0, np.cos(th), np.sin(th)); m.pipe(a + (b - a) * u + e * (RR[j] + (RR[j + 1] - RR[j]) * u) * .97, a + (b - a) * w + e * (RR[j] + (RR[j + 1] - RR[j]) * w) * .97, .035, DARK if i % 3 else BARK, WOOD, 5, .02)
# stump
m.lathe([(.62, -.6), (.60, -.05), (.47, .15), (.41, .55), (.39, .86), (0, .80)], BARK, WOOD, 16, (-4.95, 0, -.6)); m.solid((-4.95, .4, -.6), (.75, 1.0, .75))
for i in range(6): a = i * 1.05 + .2; m.pipe((-4.95 + .4 * np.cos(a), .22, -.6 + .4 * np.sin(a)), (-4.95 + 1.0 * np.cos(a), -.18, -.6 + 1.0 * np.sin(a)), .15, BARK, WOOD, 7, .05)
for i in range(34):      # splinters, pale fresh wood on both halves
    a = rng.uniform(0, 6.28); r = rng.uniform(.03, .35); c = A(-4.95 + r * np.cos(a), .78, -.6 + r * np.sin(a)); m.pipe(c, c + A(rng.uniform(-.02, .12), rng.uniform(.12, .55), rng.uniform(-.05, .05)), rng.uniform(.025, .06), RAW, WOOD, 4, .004)
    a = rng.uniform(0, 6.28); r = rng.uniform(.03, .32); c = P[0] + A(.05, r * np.cos(a), r * np.sin(a)); m.pipe(c, c + A(-rng.uniform(.1, .5), rng.uniform(-.12, .04), rng.uniform(-.05, .05)), rng.uniform(.025, .06), RAW, WOOD, 4, .004)
# claws went through the bark: four gouges side by side
def claws(c, u, v, n, L):
    c, u, v, n = A(*c), A(*u), A(*v), A(*n)
    for i in range(4): o = c + v * (i - 1.5) * .085 + u * rng.uniform(-.05, .05); m.beam(o - u * L / 2, o + u * L / 2 + v * .03, .034, .03, RAW, WOOD); m.beam(o - u * L * .42 + n * .013, o + u * L * .40 + n * .013 + v * .03, .014, .012, BLOOD, PLAIN)
claws((-4.80, .52, -.19), (.1, 1, .02), (1, -.1, -.25), (.2, 0, 1), .55); claws((-2.9, 1.42, -.12), (1, -.05, .05), (0, 1, -.25), (0, .25, 1), .75)
def twig(p, d, r, L, n):      # broken branches of a dead crown
    d = d / np.linalg.norm(d)
    for _ in range(3):
        q = p + d * L / 3; q[1] = max(q[1], .03); m.pipe(p, q, r, BARK, WOOD, 6 if r > .03 else 4, r * .72); p, r = q, r * .72; d = d + rng.normal(0, .24, 3); d /= np.linalg.norm(d)
        if n and rng.random() < .9: twig(p, d + rng.normal(0, .8, 3), r * .8, L * .6, n - 1)
for x in (1.75, 2.3, 2.9, 3.4, 3.9, 4.4, 4.9, 5.4, 5.9, 6.4, 6.9):
    j = min(4, max(3 if x > 2.2 else 2, 0)) if x < 4.6 else 4; t = (x - P[j][0]) / (P[j + 1][0] - P[j][0]); c = P[j] + (P[j + 1] - P[j]) * t
    for k in range(2): a = rng.uniform(-1.9, 1.9); twig(c.copy(), A(.75, np.cos(a), np.sin(a) * (1.1 if x > 2.8 else .5)), .065 * (1.2 - x / 9), rng.uniform(1.0, 2.0) * (1.25 - x / 12), 2)
for i in range(30): a = A(rng.uniform(-1.0, 1.2), .012, rng.uniform(-1.6, 1.6)); a[0] += np.sign(a[0]) * .95; m.box(a, (.03, .006, .02), (.30, .36, .35), PLAIN, rot(y=rng.uniform(0, 180)))      # glass on the ground
m.save(sys.argv[1] + '/fallen.glb')

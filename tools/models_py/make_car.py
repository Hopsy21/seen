"""Old rear-engined saloon in the style of a Skoda 120.   python3 make_car.py out_dir      front = +Z"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from skimage.measure import marching_cubes
import fast_simplification
V = .0105; lo = A(-.86, .10, -2.16); hi = A(.86, 1.46, 2.16); ax = [np.arange(lo[i], hi[i], V, dtype=np.float32) for i in range(3)]
x, y, z = np.meshgrid(*ax, indexing='ij', sparse=True); ab = np.abs(x)
def smax(a, b, k): h = np.clip(.5 - .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h + k * h * (1 - h)
def hull(planes, k):
    d = None
    for nx, ny, nz, c in planes: l = np.sqrt(nx * nx + ny * ny + nz * nz); q = (ab * nx + y * ny + z * nz - c) / l; d = q if d is None else smax(d, q, k)
    return d
line = lambda z0, y0, z1, y1: (y1 - y0, z1 - z0)
def pl(z0, y0, z1, y1): dy, dz = y1 - y0, z1 - z0; n = (0, abs(dz), -dy * np.sign(dz)); return n + (n[1] * y0 + n[2] * z0,)     # surface through two profile points, facing up
lower = hull([(1, .10, 0, .855), (1, -.16, 0, .715), pl(2.08, .775, .80, .90), pl(-1.25, .915, -2.05, .875), (0, -1, 0, -.21), (0, .06, 1, 2.125), (0, .10, -1, 2.16), (0, -.55, 1, 1.90), (0, -.5, -1, 1.90), (.16, 0, 1, 2.165), (.12, 0, -1, 2.135)], .05)
gh = lambda t: hull([(1, .27, 0, .965 - t), (0, 1, 0, 1.40 - t), (0, 1, .06, 1.405 - t), pl(.84, .88 - t * 1.1, .33, 1.385 - t * 1.1), pl(-1.34, .88 - t * 1.1, -.86, 1.385 - t * 1.1), (0, -1, 0, -.70)], .05)
d = np.minimum(lower, gh(0)); d = d - .012 * np.clip(1 - np.abs(y - .70) / .012, 0, 1) * (np.abs(z) < 2.0) * 0
cab = smax(np.minimum(gh(.035), 9), -1e3 * 0 - 9, .01); cavity = np.maximum.reduce([np.broadcast_to(ab - .72, d.shape), np.broadcast_to(.36 - y, d.shape), np.broadcast_to(z - .82, d.shape), np.broadcast_to(-1.05 - z, d.shape), np.broadcast_to(y - .93, d.shape)]); d = np.maximum(d, -np.minimum(cab, cavity))
def poly(pts, a, b, r=.02):       # convex polygon distance in the (a, b) plane
    q = None; P = np.array(pts); c = P.mean(0)
    for p0, p1 in zip(P, np.roll(P, -1, 0)):
        n = A(p1[1] - p0[1], p0[0] - p1[0]); n /= np.linalg.norm(n); n = n if n @ (p0 - c) > 0 else -n; e = (a - p0[0]) * n[0] + (b - p0[1]) * n[1]; q = e if q is None else smax(q, e, r)
    return q
SW = [[(.70, .925), (.36, 1.30), (-.17, 1.325), (-.17, .925)], [(-.25, .925), (-.25, 1.325), (-.74, 1.30), (-1.03, 1.0), (-1.03, .925)]]
for w in SW: d = np.maximum(d, -np.maximum(poly(w, z, y), .45 - ab))
FW = [(-.655, .93), (-.565, 1.315), (.565, 1.315), (.655, .93)]; RW = [(-.63, .945), (-.55, 1.30), (.55, 1.30), (.63, .945)]
d = np.maximum(d, -np.maximum(poly(FW, x, y), .22 - z)); d = np.maximum(d, -np.maximum(poly(RW, x, y), z + .72))
AX = (1.30, -1.12)
for zz in AX: r = np.sqrt((y - .30) ** 2 + (z - zz) ** 2); d = np.minimum(d, np.maximum(np.maximum(np.abs(r - .365) - .018, ab - .822), np.maximum(.60 - ab, .27 - y))); d = np.maximum(d, -np.maximum(r - .355, .52 - ab))
def groove(q, depth=.014, w=.009): global d; d = np.maximum(d, -np.maximum(np.abs(q) - w, -(d + depth)))
def seam(q, mask, depth=.016): global d; e = np.maximum(np.abs(q) - .008, -(np.minimum(lower, gh(0)) + depth)); d = np.where(mask, np.maximum(d, -e), d)
for zz in (.78, -.21): seam(z - zz, (y > .30) & (y < .93) & (ab > .5))
seam(z + 1.0 - np.clip(.62 - y, 0, 1) * .55, (y > .30) & (y < .93) & (ab > .5)); seam(y - .295, (z < .78) & (z > -.80) & (ab > .5))
# boot in the front, engine in the back: hollow, with a thin lid cut free along its seam
def hollow(*boxes):
    global d; q = None
    for w, y0, z0, z1 in boxes: b = np.maximum.reduce([np.broadcast_to(e, d.shape) for e in (ab - w, y0 - y, z0 - z, z - z1)]); q = b if q is None else np.minimum(q, b)
    d = np.maximum(d, -np.maximum(q, lower + .028))
hollow((.675, .70, .915, 2.015), (.50, .36, .915, 1.97)); hollow((.635, .72, -2.05, -1.405), (.50, .29, -2.03, -1.405))
F_, B_ = (z > .92) & (z < 2.01) & (y > .70), (z < -1.41) & (z > -2.05) & (y > .72)
seam(ab - .66, F_, .05); seam(z - .93, (ab < .668) & (y > .7), .05); seam(z - 2.0, (ab < .668) & (y > .70), .05); seam(ab - .62, B_, .05); seam(z + 1.42, (ab < .628) & (y > .75), .05); seam(z + 2.04, (ab < .628) & (y > .75), .05)
seam(y - .615, (np.abs(z) < 2.0) & (ab > .6))
for i in range(6): d = np.maximum(d, -np.maximum(np.maximum(np.abs(z + 1.52 + i * .055) - .014, np.abs(y - .80) - .045), .77 - ab))        # rear side vents
for i in range(9): d = np.maximum(d, -np.maximum.reduce([np.broadcast_to(np.abs(z + 1.55 + i * .045) - .011, d.shape), np.broadcast_to(ab - .42, d.shape), np.broadcast_to(.872 - y, d.shape)]))
for s_, zz in ((1, 2.06), (-1, -2.07)): d = np.maximum(d, -np.maximum.reduce([np.broadcast_to(np.abs(y - .665) - .088, d.shape), np.broadcast_to(ab - .745, d.shape), np.broadcast_to(zz * s_ - z * s_, d.shape)]))
v, f, _, _ = marching_cubes(d, 0, spacing=(V,) * 3); v += lo; f = f.astype(int)
from scipy.ndimage import map_coordinates
S = lambda p: map_coordinates(d, ((p - lo) / V).T, order=1, mode='nearest')
# front doors are cut out along the seams and become separate moving parts
c = v[f].mean(1); cy, cz = c[:, 1], c[:, 2]; front = np.where(cy < .925, .78, .78 - (cy - .925) * .98)
isdoor = (np.abs(c[:, 0]) > np.where(cy < .93, .705, .965 - .27 * cy - .075)) & (cz > -.21) & (cz < front) & (cy > .295) & (cy < 1.338)
deep = map_coordinates(lower.astype(np.float32), ((c - lo) / V).T, order=1); ac = np.abs(c[:, 0])
isf = (ac < .66) & (cz > .93) & (cz < 2.0) & (cy > .70) & (deep > -.037); isb = (ac < .62) & (cz > -2.04) & (cz < -1.42) & (cy > .74) & (deep > -.037)
m = Model(2); BLK, CHR, RUB = (.012, .012, .012), (.42, .42, .42), (.018, .018, .018); HZ = .775; skin_ = np.minimum(lower, gh(0)).astype(np.float32); doors = {}
for s in (1, -1): dm = m.door((s * .80, 0, HZ), np.eye(3), s * 62, 0, (s * .02, .78, -.85), 'CAR DOOR'); dm.push((-s * .80, 0, -HZ)); doors[s] = dm
def shell(mask, target, M):
    g = f[mask]; u = np.unique(g); mp = np.zeros(len(v), int); mp[u] = np.arange(len(u)); w, g = fast_simplification.simplify(v[u].astype(np.float32), mp[g].astype(np.int32), target_count=target, agg=3); w = w.astype(float); g = g.astype(int)
    n = np.stack([S(w + np.eye(3)[i] * .008) - S(w - np.eye(3)[i] * .008) for i in range(3)], 1); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    inner = map_coordinates(skin_, ((w - lo) / V).T, order=1) < -.022; c = np.where(inner[:, None], .16, 1.0) * np.ones((1, 3)); c = np.where((w[:, 1] < .235)[:, None], .1, c); M.raw(w, n, w[:, [2, 1]], g, c, PAINT)
shell(~(isdoor | isf | isb), 11000, m)
bt = m.door((0, .885, .935), np.eye(3), 62, 0, (0, -.08, 1.03), 'TRUNK', 'x'); bt.push((0, -.885, -.935)); shell(isf, 700, bt); el = m.door((0, .905, -1.425), np.eye(3), -66, 0, (0, -.05, -.60), 'ENGINE', 'x'); el.push((0, -.905, 1.425)); shell(isb, 1500, el)
for s in (1, -1): shell(isdoor & (c[:, 0] * s > 0), 1700, doors[s]); doors[s].box((s * .752, .60, .28), (.035, .55, .93), (.10, .06, .04), PLAIN); doors[s].box((s * .735, .72, .20), (.05, .05, .40), BLK, PLAIN); doors[s].solid((s * .77, .62, .28), (.08, .62, .95))
def pane(pts, fn, t, m=m): q = np.array([fn(a, b) for a, b in pts], float); c = q.mean(0); k = len(q); nn = np.cross(q[1] - q[0], q[2] - q[0]); nn /= np.linalg.norm(nn); P = np.concatenate([[c], q]); m.raw(P, np.tile(nn, (k + 1, 1)), P[:, :2], [[0, i + 1, (i + 1) % k + 1] for i in range(k)], (.25, .3, .3), GLASS, glass=True); [m.beam(a, b, .016, .016, BLK, PLAIN) for a, b in zip(q, np.roll(q, -1, 0))]
for s in (1, -1):
    for w in SW: pane(w, lambda zz, yy: A(s * (.965 - .27 * yy - .022), yy, zz), 0, doors[s] if w is SW[0] else m)
pane(FW, lambda xx, yy: A(xx, yy, .84 - (yy - .88) * 1.01 - .02), 0); pane(RW, lambda xx, yy: A(xx, yy, -1.34 + (yy - .88) * .95 + .02), 0)
# wheels
def wheel(m, p, s):
    R = rot(z=-90 * s); m.push(p); m.lathe([(.17, -.085), (.27, -.088), (.293, -.06), (.297, 0), (.293, .06), (.27, .088), (.18, .085)], RUB, PLAIN, 28, R=R); m.lathe([(.18, .085), (.172, .075), (.165, .05), (.10, .045), (.085, .075), (0, .08)], (.26, .26, .25), METAL, 24, R=R); m.lathe([(0, -.05), (.17, -.05)], (.10, .10, .10), METAL, 20, R=R); [m.pipe((s * .044, .062 * np.cos(q), .062 * np.sin(q)), (s * .072, .062 * np.cos(q), .062 * np.sin(q)), .009, CHR, k=6) for q in np.arange(4) * np.pi / 2]; m.pop()
# bumpers, lights, trim
for s, zz in ((1, 2.13), (-1, -2.15)):
    m.box((0, .47, zz), (1.52, .10, .055), CHR, METAL); m.box((0, .47, zz + s * .03), (1.50, .04, .02), RUB, PLAIN); [m.box((q * .775, .47, zz - s * .11), (.05, .10, .26), CHR, METAL, rot(y=q * s * 14)) for q in (1, -1)]; m.box((0, .47 if s < 0 else .34, zz + s * .045), (.50, .105, .012), (.55, .55, .5), PLAIN)
m.box((0, .665, 2.045), (1.47, .165, .02), BLK, PLAIN); m.box((0, .665, -2.055), (1.47, .165, .02), (.05, .05, .05), PLAIN)
for s in (1, -1):
    m.box((s * .56, .665, 2.063), (.33, .145, .03), CHR, METAL); m.box((s * .56, .665, 2.077), (.305, .12, .02), (.55, .56, .52), PLAIN); m.box((s * .70, .665, 2.080), (.02, .14, .02), CHR, METAL); [m.box((s * .56 + q * .05, .665, 2.0885), (.004, .115, .004), (.35, .36, .34), PLAIN) for q in range(-2, 3)]; m.box((s * .53, .345, 2.085), (.17, .06, .02), (.45, .17, .02), PLAIN)
    m.box((s * .60, .665, -2.075), (.25, .13, .03), (.26, .012, .012), PLAIN); m.box((s * .435, .665, -2.075), (.07, .13, .03), (.42, .15, .02), PLAIN); m.box((s * .36, .665, -2.075), (.07, .13, .03), (.5, .5, .47), PLAIN)
    for zz, m_ in ((-.10, doors[s]), (-.90, m)): m_.box((s * .806, .775, zz), (.02, .024, .13), CHR, METAL)
    doors[s].pipe((s * .74, .93, .62), (s * .86, .98, .62), .008, CHR); doors[s].box((s * .90, 1.0, .62), (.13, .085, .03), BLK, PLAIN); doors[s].box((s * .802, .615, .285), (.012, .02, .97), BLK, PLAIN); m.box((s * .802, .615, 1.33), (.012, .02, 1.08), BLK, PLAIN); m.box((s * .802, .615, -1.07), (.012, .02, 1.71), BLK, PLAIN)
    m.pipe((s * .10 + .12, .905, .90), (s * .10 - .22, .985, .745), .006, BLK)
m.box((0, .665, 2.06), (.09, .09, .012), CHR, METAL); m.pipe((-.45, .24, -1.95), (-.45, .24, -2.2), .022, RUST if 'RUST' in globals() else (.15, .07, .04))
# interior
SEAT = (.13, .075, .045)
for s in (1, -1): m.box((s * .34, .48, .02), (.48, .16, .50), SEAT, PLAIN, rot(x=-6)); m.box((s * .34, .80, -.22), (.46, .58, .12), SEAT, PLAIN, rot(x=-14)); m.box((s * .34, 1.12, -.31), (.24, .13, .07), SEAT, PLAIN, rot(x=-14))
m.box((0, .47, -.72), (1.25, .18, .46), SEAT, PLAIN); m.box((0, .78, -.97), (1.25, .50, .12), SEAT, PLAIN, rot(x=-16)); m.box((0, .80, .74), (1.38, .20, .26), BLK, PLAIN); m.box((.34, .92, .67), (.36, .07, .14), BLK, PLAIN)
a = np.linspace(0, 2 * np.pi, 19); Q = A(.34, .87, .47); Rw = rot(x=-62); [m.pipe(Q + Rw @ A(np.cos(p) * .185, 0, np.sin(p) * .185), Q + Rw @ A(np.cos(q) * .185, 0, np.sin(q) * .185), .011, BLK, PLAIN, 6) for p, q in zip(a, a[1:])]; m.beam(Q + Rw @ A(-.18, 0, 0), Q + Rw @ A(.18, 0, 0), .035, .015, BLK, PLAIN); m.pipe(Q, (.34, .75, .70), .02, BLK, PLAIN); m.pipe((0, .38, .25), (0, .62, .30), .009, BLK); m.box((0, 1.27, .33), (.20, .055, .02), BLK, PLAIN)
m.solid((0, .57, 1.42), (1.62, .70, 1.4)); m.solid((0, .57, -1.18), (1.62, .70, 1.9)); m.solid((0, .45, .2), (1.36, .5, 1.2)); m.solid((0, 1.12, -.28), (1.30, .56, 1.5))
# engine: block, head, air filter, pulleys, exhaust, ignition leads. Battery, belt and plugs are added by the game
AL, OIL, RED_ = (.24, .24, .23), (.05, .045, .04), (.26, .05, .035); m.box((-.10, .48, -1.67), (.36, .34, .44), OIL, METAL); m.box((-.10, .68, -1.67), (.26, .08, .44), AL, METAL); m.box((-.10, .735, -1.67), (.19, .05, .40), RED_, METAL)
[m.box((-.10, .60 - i * .045, -1.67), (.385, .012, .45), OIL, METAL) for i in range(5)]; m.lathe([(0, 0), (.125, 0), (.13, .01), (.13, .06), (.10, .075), (.02, .08), (0, .09)], (.14, .14, .14), METAL, 22, (-.02, .762, -1.60))
[m.pipe((.07, .64, -1.83 + i * .105), (.17, .55, -1.80 + i * .08), .022, (.22, .10, .05)) for i in range(4)]; m.pipe((.17, .55, -1.86), (.17, .53, -1.50), .032, (.20, .09, .05)); m.pipe((.17, .53, -1.60), (.21, .34, -1.72), .03, (.18, .08, .04))
for (px, py), pr in (((-.10, .43), .075), ((-.10, .65), .055), ((.06, .60), .042)): m.pipe((px, py, -1.88), (px, py, -1.955), .015, CHR); m.lathe([(0, 0), (pr, 0), (pr * .84, .012), (pr, .024), (0, .024)], CHR, METAL, 18, (px, py, -1.925), rot(x=-90))
[m.box((-.10, .65, -1.985), (.24, .035, .006), (.30, .22, .05), PLAIN, rot(z=a_)) for a_ in (0, 60, 120)]; m.lathe([(0, 0), (.055, 0), (.055, .14), (0, .14)], AL, METAL, 14, (.06, .60, -1.90), rot(x=90))
m.lathe([(0, 0), (.035, 0), (.035, .07), (.028, .09), (0, .09)], (.20, .07, .03), PLAIN, 12, (-.36, .55, -1.50)); m.pipe((-.36, .36, -1.50), (-.36, .55, -1.50), .02, AL)
for i in range(4): A0, A1 = A(-.36 + .02 * (i % 2), .64, -1.50 - .015 * i), A(-.31, .60, -1.54 - i * .09); M_ = (A0 + A1) / 2 + A(-.05, .07, 0); m.pipe(A0, M_, .007, BLK, PLAIN, 5); m.pipe(M_, A1, .007, BLK, PLAIN, 5)
m.box((.36, .40, -1.72), (.22, .02, .30), BLK, METAL); m.pipe((.36, .56, -1.52), (.10, .72, -1.48), .009, RED_, PLAIN, 6); m.pipe((.42, .56, -1.52), (.46, .36, -1.46), .009, BLK, PLAIN, 6); m.box((-.36, .74, -1.46), (.16, .12, .08), (.45, .43, .36), PLAIN); m.pipe((-.36, .69, -1.46), (-.20, .46, -1.46), .012, BLK, PLAIN, 6)
m.box((0, .375, 1.45), (.98, .012, 1.0), (.05, .045, .04), PLAIN, rot(z=.4)); m.pipe((-.35, .39, 1.05), (.30, .39, 1.10), .012, CHR)      # boot floor and jack handle
import copy
OUT_ = sys.argv[1] + '/'; b = copy.deepcopy(m)
for zz in AX:
    for s in (1, -1): wheel(m, (s * .70, .297, zz), s)
m.save(OUT_ + 'car.glb')
for zz, s in ((AX[0], -1), (AX[1], 1)): wheel(b, (s * .70, .297, zz), s)
for zz, s in ((AX[0], 1), (AX[1], -1)):      # bare hubs, the car sits on bricks
    b.lathe([(0, 0), (.13, 0), (.13, .03), (.05, .035), (.045, .09), (0, .095)], (.17, .075, .04), METAL, 18, (s * .60, .297, zz), rot(z=-90 * s)); [b.pipe((s * .62, .297 + .062 * np.cos(q), zz + .062 * np.sin(q)), (s * .67, .297 + .062 * np.cos(q), zz + .062 * np.sin(q)), .008, CHR, k=6) for q in np.arange(4) * np.pi / 2]
    zb = zz - .55 * np.sign(zz); [b.box((s * .60, .035 + i * .065, zb), (.24 if i % 2 else .12, .06, .12 if i % 2 else .24), (.30, .10, .06), STONE, rot(y=i * 7)) for i in range(4)]
b.save(OUT_ + 'car_fix.glb'); w = Model(5); wheel(w, (0, 0, 0), 1); w.save(OUT_ + 'camp/wheel.glb')

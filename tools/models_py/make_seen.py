"""Sculpts SEEN from distance fields, rigs and animates him, writes seen.glb.
Needs: numpy scipy scikit-image fast_simplification.   python3 make_seen.py out.glb
Units are metres, Y up, facing +Z, +X is his left side. Total height about 2.5 m."""
import sys, json, struct
import numpy as np
from scipy.ndimage import map_coordinates
from skimage.measure import marching_cubes
import fast_simplification
OUT = sys.argv[1]
V = float(sys.argv[2]) if len(sys.argv) > 2 else 0.006
TRIS = int(sys.argv[3]) if len(sys.argv) > 3 else 70000
rng = np.random.default_rng(13)
LO = np.array([-.62, -.03, -.42]); HI = np.array([.62, 2.62, .52])
ax = [np.arange(LO[i], HI[i], V, dtype=np.float32) for i in range(3)]
F = np.full([len(a) for a in ax], 1.0, np.float32)
A = lambda *v: np.array(v, float)

# ---------- sculpting tools; every one only touches the box around its shape
def box(lo, hi):
    s = tuple(slice(*np.clip(np.searchsorted(ax[i], [lo[i], hi[i]]), 0, len(ax[i]))) for i in range(3))
    return s, np.meshgrid(*[ax[i][s[i]] for i in range(3)], indexing='ij')
def smin(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def put(s, d, k): F[s] = smin(F[s], d, k)
def cut(s, d, k): F[s] = -smin(-F[s], d, k)
def cone(a, b, ra, rb, k=.03, sq=1.0, op=put):
    """tapered limb; sq < 1 flattens it front to back"""
    a, b = A(*a), A(*b); m = max(ra, rb) * 1.3 + k + .05
    s, (x, y, z) = box(np.minimum(a, b) - m, np.maximum(a, b) + m)
    ab = b - a; px, py, pz = x - a[0], y - a[1], z - a[2]
    t = np.clip((px * ab[0] + py * ab[1] + pz * ab[2]) / (ab @ ab), 0, 1)
    d = np.sqrt((px - ab[0] * t) ** 2 + (py - ab[1] * t) ** 2 + ((pz - ab[2] * t) / sq) ** 2) - (ra + (rb - ra) * t)
    op(s, d.astype(np.float32) * min(sq, 1), k)
def ell(c, r, k=.03, op=put, pitch=0.0):
    c, r = A(*c), A(*r); m = max(r) + k + .05
    s, (x, y, z) = box(c - m, c + m); x, y, z = x - c[0], y - c[1], z - c[2]
    if pitch: cs, sn = np.cos(pitch), np.sin(pitch); y, z = y * cs + z * sn, -y * sn + z * cs
    q = np.sqrt((x / r[0]) ** 2 + (y / r[1]) ** 2 + (z / r[2]) ** 2)
    g = np.sqrt((x / r[0] ** 2) ** 2 + (y / r[1] ** 2) ** 2 + (z / r[2] ** 2) ** 2) + 1e-6
    op(s, (q * (q - 1) / g).astype(np.float32), k)

# ---------- skeleton (rest pose)
J = {'hips': A(0, 1.06, 0), 'spine': A(0, 1.20, .0), 'chest': A(0, 1.42, .015), 'neck': A(0, 1.80, .03), 'head': A(0, 2.02, .10), 'jaw': A(0, 2.13, .13)}
PAR = {'hips': None, 'spine': 'hips', 'chest': 'spine', 'neck': 'chest', 'head': 'neck', 'jaw': 'head'}
for s, n in ((1, 'L'), (-1, 'R')):
    for name, p, par in [('arm', (.185 * s, 1.715, .01), 'chest'), ('fore', (.285 * s, 1.20, -.02), 'arm'), ('hand', (.345 * s, .70, .06), 'fore'), ('fing', (.36 * s, .575, .075), 'hand'), ('tips', (.368 * s, .437, .09), 'fing'),
                         ('thigh', (.085 * s, 1.03, 0), 'hips'), ('shin', (.10 * s, .56, .045), 'thigh'), ('foot', (.105 * s, .085, -.03), 'shin')]:
        J[name + n] = A(*p); PAR[name + n] = par + n if par in ('arm', 'fore', 'hand', 'fing', 'thigh', 'shin') else par
NAMES = list(J)

# ---------- body
cone((0, 1.05, 0), (0, 1.24, .005), .088, .062, .05, .78)
cone((0, 1.24, .005), (0, 1.44, .01), .062, .105, .05, .82)
cone((0, 1.44, .01), (0, 1.66, .005), .112, .092, .05, .85)
cone((-.10, 1.71, .0), (.10, 1.71, .0), .048, .048, .06)
ell((0, 1.20, .085), (.062, .10, .040), .03, cut)               # sunken belly
for s in (1, -1):
    ell((.075 * s, 1.09, .015), (.040, .058, .062), .02, pitch=.4)       # hip bones
    ell((.082 * s, 1.58, -.075), (.050, .085, .020), .022, pitch=-.15)   # shoulder blades
    cone((.018 * s, 1.705, .072), (.10 * s, 1.735, .062), .0115, .0105, .014); cone((.10 * s, 1.735, .062), (.18 * s, 1.732, .012), .0105, .013, .014)
    ell((.058 * s, 1.765, .035), (.030, .018, .022), .015, cut)          # hollow above the collarbone
    a, e, w = J['arm' + 'LR'[s < 0]], J['fore' + 'LR'[s < 0]], J['hand' + 'LR'[s < 0]]
    ell(a, (.044, .046, .044), .035)
    cone(a, a * .55 + e * .45, .034, .030, .03); cone(a * .55 + e * .45, e, .030, .021, .03)
    ell(e + A(0, 0, -.008), (.027, .032, .029), .02)
    cone(e, e * .7 + w * .3, .022, .028, .025); cone(e * .7 + w * .3, w, .028, .0155, .025)
    cone(e + A(.008 * s, -.10, .014), w + A(.010 * s, .02, .010), .0045, .004, .010)   # tendon
    ell(w, (.020, .020, .017), .018)
    # hand: palm and long jointed fingers
    pal = J['fing' + 'LR'[s < 0]]
    cone(w, w * .25 + pal * .75, .018, .026, .022, .62); ell(w * .3 + pal * .7, (.036, .046, .017), .02)
    for i, (dx, ln, fz) in enumerate([(-.027, .92, .012), (-.009, 1.06, .004), (.010, 1.0, -.002), (.027, .82, -.010)]):
        b0 = pal + A(dx * s * .92, .006, fz); b1 = b0 + A(dx * .30 * s, -.140 * ln, .012); b2 = b1 + A(dx * .12 * s, -.118 * ln, .034); b3 = b2 + A(0, -.085 * ln, .046)
        cone(b0, b1, .0112, .0088, .012); ell(b1, (.0112, .012, .0112), .006); cone(b1, b2, .0086, .0074, .008); ell(b2, (.0094, .010, .0094), .005); cone(b2, b3, .0078, .0046, .006)
        cone(b3 + A(0, .012, .002), b3 + A(0, -.046, .046), .0058, .0016, .004)
    t0 = w + A(-.020 * s, -.045, .010); t1 = t0 + A(-.034 * s, -.052, .024); t2 = t1 + A(-.012 * s, -.060, .020)
    cone(w, t0, .013, .014, .015); cone(t0, t1, .0125, .0095, .014); ell(t1, (.0112,) * 3, .006); cone(t1, t2, .009, .0056, .008); cone(t2, t2 + A(-.002 * s, -.026, .016), .0054, .0022, .004)
    # leg
    h, kn, an = J['thigh' + 'LR'[s < 0]], J['shin' + 'LR'[s < 0]], J['foot' + 'LR'[s < 0]]
    cone(h, h * .5 + kn * .5, .052, .042, .04); cone(h * .5 + kn * .5, kn, .042, .029, .03)
    ell(kn + A(0, 0, .010), (.036, .042, .035), .022)
    cone(kn, kn * .68 + an * .32 + A(0, 0, -.012), .028, .035, .03); cone(kn * .68 + an * .32 + A(0, 0, -.012), an, .035, .0185, .03)
    cone(kn + A(0, -.05, .018), an + A(0, .04, .012), .008, .006, .014)                 # shin bone
    ell(an, (.025, .025, .025), .02); ell(an + A(0, -.040, -.030), (.024, .034, .030), .025)   # ankle, heel
    ball = an + A(.012 * s, -.062, .135)
    cone(an + A(0, -.022, .01), ball, .025, .023, .03); ell(ball, (.040, .019, .034), .02)
    for i in range(5):
        dx = (-.030 + i * .015) * s; r = .0125 - i * .0012; ln = .062 - i * .007
        q = ball + A(dx, -.004, .014); cone(q, q + A(dx * .25, -.004, ln), r, r * .8, .009); cone(q + A(dx * .25, .000, ln - .004), q + A(dx * .3, -.009, ln + .020), r * .55, .0025, .004)
# spine: a row of knuckles
for i in range(17):
    y = 1.06 + i * .043; s, _ = box((-.05, y - .01, -.3), (.05, y + .01, .02))
    xi, yi = np.searchsorted(ax[0], 0), np.searchsorted(ax[1], y); col = F[xi, yi]; zi = np.argmax(col < 0)
    ell((0, y, ax[2][zi] + .004), (.012, .0155, .013), .010)
# ribs: raised bands that slope down to the front
s, (x, y, z) = box((-.2, 1.30, -.2), (.2, 1.72, .2))
ph = (y + .30 * (z + .02) - .10 * np.abs(x)) / .0445
m = np.clip((y - 1.335) / .05, 0, 1) * np.clip((1.69 - y) / .05, 0, 1) * np.clip((np.abs(x) - .012) / .02, 0, 1)
F[s] -= (.0085 * m * (np.abs(np.sin(np.pi * ph)) ** 1.5 * 1.7 - 1)).astype(np.float32)
# neck with strained cords
cone((0, 1.70, .005), (0, 1.88, .045), .047, .034, .04); cone((0, 1.88, .045), (0, 2.03, .095), .034, .040, .03)
for s in (1, -1): cone((.022 * s, 1.72, .062), (.046 * s, 2.03, .095), .0085, .009, .012)
ell((0, 1.87, .080), (.011, .017, .013), .012)
for i in range(4): ell((0, 1.80 + i * .05, -.018 + i * .018), (.012, .015, .012), .010)

# ---------- head
HC = A(0, 2.255, .115)
ell(HC + A(0, .035, -.015), (.142, .190, .168), .02)                     # skull
cone(HC + A(0, -.06, .035), HC + A(0, -.165, .060), .104, .062, .06, .95)   # long jaw
for s in (1, -1):
    ell(HC + A(.098 * s, -.030, .078), (.034, .020, .044), .035)         # cheekbones
    ell(HC + A(.112 * s, -.105, .085), (.040, .060, .060), .035, cut)    # hollow cheeks
    ell(HC + A(.148 * s, .035, .045), (.020, .065, .055), .035, cut)     # temples
    ell(HC + A(.139 * s, -.035, -.012), (.008, .020, .013), .010)        # stubs where ears were
def front(x, y):    # z of the face surface
    c = F[np.searchsorted(ax[0], x), np.searchsorted(ax[1], y)]; i = len(c) - 1 - np.argmax(c[::-1] < 0)
    return ax[2][i] + V * c[i] / (c[i] - c[i + 1])
EYES = [(A(.066, 2.300, 0), .046), (A(-.062, 2.262, 0), .049)]             # uneven, like the original
for c, r in EYES:
    c[2] = front(c[0], c[1]) - .024
    ell(c + A(0, .012, -.004), (r * 1.33, r * 1.33, .046), .018)         # swollen lid ring
for c, r in EYES:
    ell(c + A(0, 0, .012), (r * 1.06, r * 1.06, .058), .010, cut); ell(c, (r + .003,) * 3, .004, cut)
nz = front(0, 2.215)
ell((0, 2.225, nz - .002), (.010, .024, .009), .016)
for s in (1, -1): cone((.0085 * s, 2.207, nz + .012), (.0045 * s, 2.222, nz - .006), .0048, .0035, .003, op=cut)
# mouth: wide slit, full lips, room for teeth behind it
MY = 2.150; mz = front(0, MY); MW = .086
def mouthline(t): return A(t * MW, MY + .014 * t * t, front(t * MW, MY) - .003)
pts = [mouthline(t) for t in np.linspace(-1, 1, 15)]
gap = lambda t: .0105 * (1 - t * t) ** .5 + .0008
for up in (1, -1):
    for a, b, t in zip(pts, pts[1:], np.linspace(-1, 1, 15)):
        w = .0095 * (1 - .55 * abs(t + .07)); cone(a + A(0, up * (gap(np.clip(t, -1, 1)) + .006), 0), b + A(0, up * (gap(np.clip(t + 1 / 7, -1, 1)) + .006), 0), w, w, .007)
s, (x, y, z) = box((-.12, MY - .06, mz - .10), (.12, MY + .06, mz + .06)); t = np.clip(x / MW, -1, 1)
hh = .0105 * np.sqrt(np.clip(1 - (x / MW) ** 2, 0, 1)); inner = np.clip((mz + .004 - .35 * x * x / MW - z) / .02, 0, 1)
d = np.maximum(np.abs(y - MY - .014 * t * t) - hh - inner * .012 * np.sqrt(np.clip(1 - (x / MW) ** 2, 0, 1)), np.maximum(np.abs(x) - MW * .97, (mz - .068) - z))
lipz = mz - .022 - .45 * x * x / MW                      # behind the lips the hole must stay inside the cheeks
d = np.where(z > lipz, d, np.maximum(d, F[s] + .012))
F[s] = np.maximum(F[s], -d.astype(np.float32))

TEAR = [[A(x, MY + .010 + .040 * u ** 1.4, 0) for u, x in zip(np.linspace(0, 1, 8), s * np.linspace(MW * .93, .112, 8))] for s in (1, -1)]
for line in TEAR:
    for q in line: q[2] = front(q[0], q[1])
    for i, (a, b) in enumerate(zip(line, line[1:])): cone(a, b, .0062 - i * .0005, .0057 - i * .0005, .004, op=cut)

# ---------- veins crawl along the finished surface
def field(p, off=0): return map_coordinates(F, ((np.atleast_2d(p) - LO) / V).T, order=1, mode='nearest')
def grad(p, e=.006): return np.stack([field(p + np.eye(3)[i] * e) - field(p - np.eye(3)[i] * e) for i in range(3)], 1) / (2 * e)
veins = []
def vein(p, d, n, step=.012, branch=.12, r=.0034):
    p = A(*p); d = A(*d); seg = []
    for i in range(n):
        g = grad(p)[0]; g /= np.linalg.norm(g) + 1e-9; p = p - g * field(p)[0]
        d = d + rng.normal(0, .42, 3); d -= g * (d @ g); d /= np.linalg.norm(d) + 1e-9
        q = p + d * step; seg.append((p.copy(), q.copy(), r * (1 - .7 * i / n))); p = q
        if rng.random() < branch and n - i > 6: vein(p, d + rng.normal(0, .8, 3), (n - i) // 2, step, 0, r * .75)
    veins.extend(seg)
for q, d, n in [((.05, 1.62, .1), (0, -1, 0), 30), ((-.06, 1.60, .1), (0, -1, 0), 32), ((.02, 1.42, .1), (0, -1, 0), 26), ((-.03, 1.32, .08), (0, -1, 0), 20), ((.09, 1.5, .05), (0, -1, 0), 24), ((-.1, 1.5, .03), (0, -1, 0), 24),
                ((.05, 1.60, -.1), (0, -1, 0), 26), ((-.06, 1.55, -.1), (0, -1, 0), 26),
                ((.12, 2.36, .16), (.2, 1, -.6), 13), ((-.12, 2.36, .16), (-.2, 1, -.6), 14), ((.03, 2.34, .27), (0, 1, 0), 13), ((.10, 2.20, .2), (0, -1, -.3), 10), ((-.10, 2.19, .2), (0, -1, -.3), 10), ((-.02, 2.46, .1), (0, .1, -1), 14)]: vein(q, d, n)
for s in (1, -1):
    for z in (.03, -.03): vein((.20 * s, 1.62, z), (.1 * s, -1, 0), 34, branch=.05)
    vein((.29 * s, 1.12, .02), (.08 * s, -1, .1), 32, branch=.06); vein((.10 * s, .98, .05), (0, -1, 0), 30, branch=.05); vein((.1 * s, .48, .05), (0, -1, 0), 26, branch=.05)
Vd = np.full(F.shape, 1., np.float32)
for a, b, r in veins:
    m = .03; s, (x, y, z) = box(np.minimum(a, b) - m, np.maximum(a, b) + m); ab = b - a
    t = np.clip(((x - a[0]) * ab[0] + (y - a[1]) * ab[1] + (z - a[2]) * ab[2]) / (ab @ ab), 0, 1)
    d = np.sqrt((x - a[0] - ab[0] * t) ** 2 + (y - a[1] - ab[1] * t) ** 2 + (z - a[2] - ab[2] * t) ** 2) - r
    Vd[s] = np.minimum(Vd[s], d); F[s] = smin(F[s], d.astype(np.float32), .006)
# loose, uneven skin
g = np.meshgrid(*[a.astype(np.float32) for a in ax], indexing='ij')
F += .0011 * np.sin(g[0] * 61 + 2 * np.sin(g[1] * 23)) * np.sin(g[1] * 47 + g[2] * 31) + .0007 * np.sin(g[1] * 160 + 3 * np.sin(g[0] * 37 + g[2] * 29))
del g

# ---------- mesh
v, f, _, _ = marching_cubes(F, 0, spacing=(V,) * 3); v = v + LO
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
def comps(v, f):
    e = np.concatenate([f[:, :2], f[:, 1:]]); return connected_components(coo_matrix((np.ones(len(e)), e.T), (len(v),) * 2))
n, lab = comps(v, f); big = np.bincount(lab).argmax(); print('pieces before cleaning:', n, np.sort(np.bincount(lab))[::-1][:6])
f = f[lab[f[:, 0]] == big]; used = np.unique(f); mp = np.zeros(len(v), int); mp[used] = np.arange(len(used)); v, f = v[used], mp[f]
print('full mesh', len(v), len(f))
v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=TRIS, agg=3); v = v.astype(float); f = f.astype(int)
nr = grad(v, .005); nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-9
fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
if (fn * nr[f[:, 0]]).sum() < 0: f = f[:, ::-1]
n, _ = comps(v, f); ec = np.unique(np.sort(np.concatenate([f[:, :2], f[:, 1:], f[:, [2, 0]]]), 1), axis=0, return_counts=True)[1]
print('final mesh', len(v), len(f), 'pieces', n, 'open edges', int((ec != 2).sum()))

# ---------- paint (vertex colours, linear)
def mix(c, d, t): t = np.clip(t, 0, 1)[:, None]; return c * (1 - t) + A(*d) * t
no = lambda a, b, c: np.sin(v[:, 0] * a + 1.7 * np.sin(v[:, 1] * b)) * np.sin(v[:, 2] * c + v[:, 1] * a * .7)
ao = np.clip(np.minimum(field(v + nr * .018) / .018, field(v + nr * .05) / .05), 0, 1)
col = np.tile(A(.43, .42, .385), (len(v), 1))
col = mix(col, (.25, .25, .28), .55 + .5 * no(9, 7, 11)); col = mix(col, (.33, .20, .19), .5 * (.5 + .5 * no(23, 17, 19)))
col = mix(col, (.12, .075, .06), (1 - ao) ** 1.3 * .95)
col = mix(col, (.10, .12, .22), (1 - np.clip(map_coordinates(Vd, ((v - LO) / V).T, order=1) / .004, 0, 1)) * .72)
for n_ in 'LR':      # dirt and dried blood on hands and feet
    col = mix(col, (.055, .03, .025), np.clip((.60 - v[:, 1]) / .16, 0, 1) * (np.abs(v[:, 0]) > .25) * .85)
col = mix(col, (.07, .05, .04), np.clip((.16 - v[:, 1]) / .14, 0, 1) * .8)
for c, r in EYES:
    d = np.linalg.norm((v - c) * A(1, 1, .6), axis=1); col = mix(col, (.045, .02, .025), 1 - np.clip((d - r * .98) / (r * .55), 0, 1))
    # black tears that follow the skin
    for k in range(3):
        x0 = c[0] + (k - 1) * .017; ln = (.10, .145, .085)[k]; wob = .003 * np.sin(v[:, 1] * 90 + k)
        w = np.clip(1.6 - np.abs(v[:, 0] - x0 - wob) / .0042, 0, 1) * np.clip((c[1] - v[:, 1]) / .02, 0, 1) * np.clip((v[:, 1] - c[1] + ln) / .03, 0, 1) * (v[:, 2] > .16)
        col = mix(col, (.012, .008, .010), w)
tx = v[:, 0] / MW; face = v[:, 2] > mz - .055; dy = np.abs(v[:, 1] - MY - .014 * np.clip(tx, -1, 1) ** 2)
lip = np.clip((.0285 * np.sqrt(np.clip(1.12 - tx ** 2, 0, 1)) - dy) / .005, 0, 1) * face * (np.abs(v[:, 0]) < .1)
col = mix(col, (.36, .012, .012), lip); col = mix(col, (.05, .003, .004), lip * np.clip((mz - .012 - .35 * v[:, 0] ** 2 / MW - v[:, 2]) / .012, 0, 1))
m = (v[:, 2] > mz - .085) & (v[:, 2] < mz - .010 - .45 * v[:, 0] ** 2 / MW) & (np.abs(v[:, 0]) < MW) & (dy < .034) & (ao < .75); col[m] = A(.035, .003, .004)     # inside of the mouth
for x0, ln, w0 in [(-.012, .13, .006), (.035, .07, .004), (-.05, .055, .004), (.004, .05, .003)]:     # blood running over the chin
    w = np.clip(1.5 - np.abs(v[:, 0] - x0 - .004 * np.sin(v[:, 1] * 70)) / w0, 0, 1) * (v[:, 1] < MY - .01) * np.clip((v[:, 1] - (MY - .01 - ln)) / .02, 0, 1) * (v[:, 2] > .13); col = mix(col, (.20, .004, .006), w)

for line in TEAR:
    P = np.array(line); d = np.sqrt(((v[:, None] - P[None]) ** 2).sum(2)).min(1); col = mix(col, (.17, .008, .010), 1 - np.clip((d - .008) / .012, 0, 1)); col = mix(col, (.03, .002, .003), 1 - np.clip((d - .005) / .004, 0, 1))
rk = no(83, 41, 67) * no(31, 19, 29); col = mix(col, (.13, .11, .10), np.clip((rk - .28) / .25, 0, 1) * .8)      # rot spots

# ---------- eyes and teeth
def ball(c, r, colf, nu=28, nv=18):
    th, ph = np.meshgrid(np.linspace(0, np.pi, nv), np.linspace(0, 2 * np.pi, nu), indexing='ij')
    n = np.stack([np.sin(th) * np.cos(ph), np.sin(th) * np.sin(ph), np.cos(th)], -1).reshape(-1, 3); q = np.arange(nv * nu).reshape(nv, nu); a, b, c_, d = q[:-1, :-1].ravel(), q[1:, :-1].ravel(), q[1:, 1:].ravel(), q[:-1, 1:].ravel()
    ff = np.concatenate([np.stack([a, b, c_], 1), np.stack([a, c_, d], 1)]); return c + n * r, n, ff, colf(n)
wet = []; glow = []
for c, r in EYES:
    wet.append(ball(c, r, lambda n: np.tile(A(.004, .004, .005), (len(n), 1))) + ('head',))
    # glowing iris: a cap that hugs the eyeball, white-hot in the middle and red at the rim
    ang = np.linspace(0, .50, 9); ph = np.linspace(0, 2 * np.pi, 33)
    n = np.array([[np.sin(a) * np.cos(b), np.sin(a) * np.sin(b), np.cos(a)] for a in ang for b in ph]); q = np.arange(len(n)).reshape(9, 33); a, b, d, e = q[:-1, :-1].ravel(), q[1:, :-1].ravel(), q[1:, 1:].ravel(), q[:-1, 1:].ravel()
    glow.append((c + n * (r + .0018), n, np.concatenate([np.stack([a, b, d], 1), np.stack([a, d, e], 1)]), n * 0 + 1, 'head', np.stack([np.repeat(ang / .50, 33), np.tile(ph, 9) * 0], 1)))
def tooth(base, tip, r):
    d = tip - base; e = np.cross(d, A(1, 0, 0)); e /= np.linalg.norm(e); h = np.cross(d, e); h /= np.linalg.norm(h); k = 7; a = np.linspace(0, 2 * np.pi, k + 1)[:-1]
    ring = np.cos(a)[:, None] * h + np.sin(a)[:, None] * e * .6; vv = np.concatenate([base + ring * r, base + d * .6 + ring * r * .7, [tip]]); nn = np.concatenate([ring, ring, [d / np.linalg.norm(d)]])
    ff = []
    for i in range(k): j = (i + 1) % k; ff += [[i, j, k + i], [j, k + j, k + i], [k + i, k + j, 2 * k]]
    ff = np.array(ff); fc = np.cross(vv[ff[:, 1]] - vv[ff[:, 0]], vv[ff[:, 2]] - vv[ff[:, 0]]); fl = (fc * nn[ff[:, 0]]).sum(1) < 0; ff[fl] = ff[fl][:, ::-1]
    cc = np.concatenate([np.tile(A(.20, .10, .06), (k, 1)), np.tile(A(.48, .40, .26), (k, 1)), [A(.55, .48, .33)]]); return vv, nn, ff, cc
for up, b in ((1, 'head'), (-1, 'jaw')):
    for i, t in enumerate(np.linspace(-.8, .8, 13)):
        x = t * MW; zz = mz - .016 - .55 * x * x / MW; yy = MY + .014 * t * t; ln = .029 * (1 - .4 * abs(t)) * rng.uniform(.75, 1.2)
        wet.append(tooth(A(x, yy + up * .021 * np.sqrt(1 - t * t), zz), A(x + rng.uniform(-.002, .002), yy + up * (.021 * np.sqrt(1 - t * t) - ln), zz + .002), .0052) + (b,))

# ---------- skin weights: distance to each bone, then smoothed over the surface
def tip(n):
    ch = [c for c in NAMES if PAR[c] == n]
    if n == 'head': return A(0, 2.42, .11)
    if n == 'chest': return A(0, 1.72, .01)
    if n == 'hips': return A(0, 1.10, 0)
    if n.startswith('foot'): return J[n] + A(0, -.06, .16)
    if n.startswith('tips'): return J[n] + A(0, -.13, .07)
    return J[ch[0]]
RAD = {'hips': .085, 'spine': .065, 'chest': .10, 'neck': .036, 'head': .14, 'arm': .032, 'fore': .025, 'hand': .03, 'fing': .034, 'tips': .034, 'thigh': .045, 'shin': .032, 'foot': .028}
W = np.zeros((len(v), len(NAMES)))
for i, b in enumerate(NAMES):
    if b == 'jaw': continue
    a, e = J[b], tip(b); ab = e - a; t = np.clip((v - a) @ ab / (ab @ ab), 0, 1); d = np.linalg.norm(v - a - t[:, None] * ab, axis=1) - RAD[b.rstrip('LR')]
    w = np.exp(-np.maximum(d, -.03) / .012)
    if b[-1] in 'LR' and b[:-1] in RAD: w = w * (v[:, 0] * (1 if b[-1] == 'L' else -1) > -.004)
    W[:, i] = w + 1e-12
W /= W.sum(1, keepdims=True)
e = np.concatenate([f[:, :2], f[:, 1:], f[:, [2, 0]]]); G = coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (len(v),) * 2).tocsr(); G.data[:] = 1; deg = np.asarray(G.sum(1)).ravel()[:, None]
for _ in range(14): W = .4 * W + .6 * (G @ W) / deg
# the whole head is rigid, except the jaw below the mouth
hk = np.clip((v[:, 1] - 2.02 - .3 * np.clip(.10 - v[:, 2], -.1, .1)) / .06, 0, 1)[:, None]; H = np.zeros_like(W); H[:, NAMES.index('head')] = 1; W = W * (1 - hk) + H * hk
split = np.where(np.abs(v[:, 0]) < MW, MY + .014 * np.clip(tx, -1, 1) ** 2, MY + .014)
soft = .003 + .05 * np.clip((np.abs(v[:, 0]) - MW * .8) / .05, 0, 1) + .05 * np.clip((mz - .06 - v[:, 2]) / .05, 0, 1)
jk = np.clip((split - v[:, 1]) / soft + .5, 0, 1) * np.clip((v[:, 2] - .12) / .07, 0, 1); jk = jk * hk[:, 0]
W[:, NAMES.index('jaw')] = 0; W *= (1 - jk)[:, None]; W[:, NAMES.index('jaw')] = jk
jt = np.argsort(-W, 1)[:, :4]; wt = np.take_along_axis(W, jt, 1); wt /= wt.sum(1, keepdims=True)

# ---------- animation: Euler angles in degrees per bone. -X swings a limb forward, +X bends it back
def quat(d):
    x, y, z = np.radians(d) / 2; cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    return A(sx * cy * cz + cx * sy * sz, cx * sy * cz - sx * cy * sz, cx * cy * sz + sx * sy * cz, cx * cy * cz - sx * sy * sz)
def rot(q):
    x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
S, C = lambda t: np.sin(2 * np.pi * t), lambda t: np.cos(2 * np.pi * t)
bump = lambda t, c, w: np.exp(-((t - c) / w) ** 2)
def base():
    p = {n: A(0, 0, 0) for n in NAMES}
    for n, s in (('L', 1), ('R', -1)): p['fing' + n] = A(-14, 0, 0); p['tips' + n] = A(-16, 0, 0)
    return p
def idle(t):
    p = base(); b = S(t * 2); p['chest'] += (14 + 1.8 * b, 0, 4); p['spine'] += (9, 0, -5 + 1.2 * S(t)); p['neck'] += (12 - 1.2 * b, 0, 3)
    tw = bump(t, .62, .018) - .7 * bump(t, .66, .015); p['head'] += (-28 + 4 * tw, 7 * S(t) + 22 * tw, 5 * S(t + .2) + 14 * tw); p['jaw'] += (3 + 2 * b, 0, 0)
    for n, s in (('L', 1), ('R', -1)): p['arm' + n] += (-19 + 3 * S(t + .1 * s), 0, 2 * s + b * s); p['fore' + n] += (-9 - 2 * b, 0, 0); p['fing' + n] += (-9 * bump((t + .3 * s) % 1, .5, .06), 0, 0); p['tips' + n] += (-20 * bump((t + .3 * s) % 1, .5, .05), 0, 0)
    return p
def stare(t):
    p = idle(0); k = 1 + .05 * S(t); p['head'] = A(-22, 0, 38 * k); p['neck'] = A(12, 0, 9 * k); p['chest'] += (1.5 * S(t * 2), 0, 0); p['jaw'] = A(6 + 3 * S(t), 0, 0); return p
def walk(t):
    p = base(); p['spine'] += (9, 0, 0); p['chest'] += (9, 7 * S(t), 0); p['hips'] += (0, -5 * S(t), 3.5 * C(t)); p['neck'] += (8, 0, 0); p['head'] += (-22, -5 * S(t), 9 + 4 * S(t * 2)); p['jaw'] += (5, 0, 0)
    for n, s, o in (('L', 1, 0), ('R', -1, .5)):
        u = t + o; p['thigh' + n] += (-6 - 24 * S(u), 0, 0); p['shin' + n] += (10 + 42 * max(0, C(u + .02)) ** 1.3, 0, 0); p['foot' + n] = A(-(p['thigh' + n][0] + p['shin' + n][0]) * .8 + 12 * max(0, -S(u + .1)), 0, 0)
        p['arm' + n] += (15 * S(u) - 8, 0, 2 * s); p['fore' + n] += (-14 + 7 * S(u - .1), 0, 0); p['hand' + n] += (6 * S(u - .2), 0, 0)
    return p
def run(t):
    p = base(); p['spine'] += (16, 0, 0); p['chest'] += (15, 9 * S(t), 0); p['hips'] += (4, -8 * S(t), 5 * C(t)); p['neck'] += (4, 0, 0); p['head'] += (-36, -6 * S(t), 13 * S(t + .1)); p['jaw'] += (22 + 4 * S(2 * t), 0, 0)
    for n, s, o in (('L', 1, 0), ('R', -1, .5)):
        u = t + o; p['thigh' + n] += (-20 - 40 * S(u), 0, 0); p['shin' + n] += (24 + 62 * max(0, C(u + .02)), 0, 0); p['foot' + n] = A(-(p['thigh' + n][0] + p['shin' + n][0]) * .6 + 14 * max(0, -S(u)), 0, 0)
        p['arm' + n] += (-78 + 16 * S(u), 0, 8 * s); p['fore' + n] += (-24 + 14 * S(u + .2), 0, 0); p['hand' + n] += (24, 0, 0); p['fing' + n] = A(-2, 0, 0); p['tips' + n] = A(-34, 0, 0)
    return p
def scream(t):
    k = np.clip(t / .16, 0, 1) ** 2 * np.clip((1 - t) / .18, 0, 1); sh = np.sin(t * 173) * k; q = idle(0); p = base()
    p['spine'] = A(-6, 0, 0); p['chest'] = A(-12 + 1.5 * sh, 0, 0); p['neck'] = A(14, 0, 0); p['head'] = A(-10 + 2 * sh, 2 * sh, 7 + 2.5 * sh); p['jaw'] = A(38 + 2 * sh, 0, 0)
    for n, s in (('L', 1), ('R', -1)): p['arm' + n] = A(-48, 0, 34 * s); p['fore' + n] = A(-62, 0, 0); p['hand' + n] = A(28, 0, 0); p['fing' + n] = A(10, 0, 0); p['tips' + n] = A(-46, 0, 0); p['thigh' + n] = A(-14, 0, 5 * s); p['shin' + n] = A(22, 0, 0); p['foot' + n] = A(-8, 0, 0)
    return {n: q[n] * (1 - k) + p[n] * k for n in NAMES}
def eat(t):     # crouched over the victim, tearing with hands and teeth
    p = base(); a = S(t * 2); pull = max(0, S(t)) ** 2; p['spine'] += (34 - 6 * pull, 0, 5 * S(t)); p['chest'] += (34 - 14 * pull, 8 * S(t), 0); p['neck'] += (22 - 26 * pull, 0, 0); p['head'] += (-14 + 9 * a - 16 * pull, 9 * S(t * 3) * (1 - pull), 12 * S(t * 2 + .2)); p['jaw'] += (16 + 14 * S(t * 4), 0, 0)
    for n, s, o in (('L', 1, 0), ('R', -1, .5)):
        g_ = max(0, S(t + o)); p['thigh' + n] += (-104, 0, 22 * s); p['shin' + n] += (128, 0, 0); p['foot' + n] = A(-26, 0, 0); p['arm' + n] += (-22 + 30 * g_, 0, 7 * s); p['fore' + n] += (-22 - 50 * g_, 0, 0); p['hand' + n] += (12 - 20 * g_, 0, 0); p['fing' + n] = A(-30, 0, 0); p['tips' + n] = A(-48, 0, 0)
    return p
CLIPS = {'eat': (eat, 2.4, 60), 'idle': (idle, 5.0, 100), 'stare': (stare, 4.0, 30), 'walk': (walk, 1.5, 32), 'run': (run, .72, 24), 'scream': (scream, 1.8, 54)}
def fk(p):
    M = {}
    for n in NAMES:
        R = rot(quat(p[n])); par = PAR[n]
        M[n] = (R, J[n]) if par is None else (M[par][0] @ R, M[par][1] + M[par][0] @ (J[n] - J[par]))
    return M
def plant(p):   # hips height that puts the lowest foot on the ground
    M = fk(p); return -min((M['foot' + n][1] + M['foot' + n][0] @ (q - J['foot' + n]))[1] for n, s in (('L', 1), ('R', -1)) for q in (A(J['foot' + n][0], .0, -.06), A(J['foot' + n][0], .0, .17)))

# ---------- write GLB
buf = bytearray(); views = []; accs = []
def acc(a, typ, ct, target=None, mm=False, norm=False):
    a = np.ascontiguousarray(a); 
    while len(buf) % 4: buf.append(0)
    views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes, **({'target': target} if target else {})}); buf.extend(a.tobytes())
    d = {'bufferView': len(views) - 1, 'componentType': ct, 'count': len(a), 'type': typ, **({'normalized': True} if norm else {})}
    if mm: d['min'] = np.atleast_1d(a.min(0)).tolist(); d['max'] = np.atleast_1d(a.max(0)).tolist()
    accs.append(d); return len(accs) - 1
f32 = lambda a: np.asarray(a, np.float32)
def prim(v, n, f, c, j, w, mat):
    c = np.concatenate([np.clip(c, 0, 1), np.ones((len(c), 1))], 1)
    return {'attributes': {'POSITION': acc(f32(v), 'VEC3', 5126, 34962, True), 'NORMAL': acc(f32(n), 'VEC3', 5126, 34962), 'COLOR_0': acc((c * 65535).astype(np.uint16), 'VEC4', 5123, 34962, norm=True),
            'JOINTS_0': acc(j.astype(np.uint8), 'VEC4', 5121, 34962), 'WEIGHTS_0': acc(f32(w), 'VEC4', 5126, 34962)}, 'indices': acc(f.astype(np.uint32).ravel(), 'SCALAR', 5125, 34963), 'material': mat}
prims = [prim(v, nr, f, col, jt, wt, 0)]
def gather(parts):
    o = 0; vv, nn, ff, cc, jj = [], [], [], [], []
    for a, b, c, d, bone, *_ in parts: vv.append(a); nn.append(b); ff.append(c + o); cc.append(d); jj.append(np.tile([NAMES.index(bone), 0, 0, 0], (len(a), 1))); o += len(a)
    jj = np.concatenate(jj); ww = np.zeros((len(jj), 4)); ww[:, 0] = 1; return np.concatenate(vv), np.concatenate(nn), np.concatenate(ff), np.concatenate(cc), jj, ww
prims.append(prim(*gather(wet), 1)); prims.append(prim(*gather(glow), 2)); prims[-1]['attributes']['TEXCOORD_0'] = acc(f32(np.concatenate([g[5] for g in glow])), 'VEC2', 5126, 34962)
u = np.linspace(0, 1, 64)[:, None]; tex = A(1, .93, .80) * np.exp(-(u / .30) ** 4) + A(1, .10, .02) * np.exp(-((u - .42) / .28) ** 2) * .9 + A(.30, .0, .0) * (1 - u); tex[-6:] *= np.linspace(1, .1, 6)[:, None]
import io; from PIL import Image
png = io.BytesIO(); Image.fromarray((np.clip(np.tile(tex[None], (4, 1, 1)), 0, 1) * 255).astype(np.uint8)).save(png, 'PNG')
while len(buf) % 4: buf.append(0)
views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': len(png.getvalue())}); buf.extend(png.getvalue()); GLOWVIEW = len(views) - 1
nodes = [{'name': n, 'translation': (J[n] - (J[PAR[n]] if PAR[n] else 0)).tolist()} for n in NAMES]
for i, n in enumerate(NAMES):
    ch = [k for k, c in enumerate(NAMES) if PAR[c] == n]
    if ch: nodes[i]['children'] = ch
ib = np.tile(np.eye(4), (len(NAMES), 1, 1)); ib[:, 3, :3] = [-J[n] for n in NAMES]
skin = {'joints': list(range(len(NAMES))), 'inverseBindMatrices': acc(f32(ib.reshape(-1, 16)), 'MAT4', 5126), 'skeleton': 0}
nodes += [{'name': 'Body', 'mesh': 0, 'skin': 0}, {'name': 'SEEN', 'children': [0, len(NAMES)]}]
anims = []
for name, (fn_, dur, k) in CLIPS.items():
    ts = np.linspace(0, 1, k + 1); poses = [fn_(t) for t in ts]; ti = acc(f32(ts * dur), 'SCALAR', 5126, mm=True); sam, ch = [], []
    for i, n in enumerate(NAMES):
        sam.append({'input': ti, 'output': acc(f32([quat(p[n]) for p in poses]), 'VEC4', 5126), 'interpolation': 'LINEAR'}); ch.append({'sampler': len(sam) - 1, 'target': {'node': i, 'path': 'rotation'}})
    sam.append({'input': ti, 'output': acc(f32([J['hips'] + A(0, plant(p), 0) for p in poses]), 'VEC3', 5126), 'interpolation': 'LINEAR'}); ch.append({'sampler': len(sam) - 1, 'target': {'node': 0, 'path': 'translation'}})
    anims.append({'name': name, 'samplers': sam, 'channels': ch})
while len(buf) % 4: buf.append(0)
g = {'asset': {'version': '2.0', 'generator': 'make_seen.py'}, 'scene': 0, 'scenes': [{'nodes': [len(nodes) - 1]}], 'nodes': nodes, 'meshes': [{'name': 'SEEN', 'primitives': prims}], 'skins': [skin], 'animations': anims,
     'materials': [{'name': 'skin', 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .5}}, {'name': 'wet', 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .08}},
                  {'name': 'glow', 'pbrMetallicRoughness': {'baseColorFactor': [0, 0, 0, 1], 'metallicFactor': 0, 'roughnessFactor': .3}, 'emissiveFactor': [1, 1, 1], 'emissiveTexture': {'index': 0}, 'extensions': {'KHR_materials_emissive_strength': {'emissiveStrength': 2.5}}}],
     'extensionsUsed': ['KHR_materials_emissive_strength'], 'images': [{'bufferView': GLOWVIEW, 'mimeType': 'image/png'}], 'samplers': [{'wrapS': 33071, 'wrapT': 33071}], 'textures': [{'source': 0, 'sampler': 0}],
     'buffers': [{'byteLength': len(buf)}], 'bufferViews': views, 'accessors': accs}
js = json.dumps(g).encode(); js += b' ' * (-len(js) % 4)
with open(OUT, 'wb') as h: h.write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(buf)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(buf), b'BIN\0') + buf)
print('written', OUT, 'height', round(v[:, 1].max(), 2))

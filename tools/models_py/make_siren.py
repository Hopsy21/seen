"""The thing that tore the siren off the radio station and wears it as a head.   python3 make_siren.py out.glb
Sculpted at quarter size (3.1 units), written four times bigger: about 12 m. Y up, facing +Z, +X is his left."""
import sys, os, json, struct; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from scipy.ndimage import map_coordinates, gaussian_filter
from scipy.sparse import coo_matrix
from skimage.measure import marching_cubes
import fast_simplification
SC = 4.0; V = .0085; rng = np.random.default_rng(7); LO, HI = A(-.72, -.03, -.36), A(.72, 2.62, .42)
ax = [np.arange(LO[i], HI[i], V, dtype=np.float32) for i in range(3)]; F = np.full([len(a) for a in ax], 1., np.float32)
def region(lo, hi): s = tuple(slice(*np.clip(np.searchsorted(ax[i], [lo[i], hi[i]]), 0, len(ax[i]))) for i in range(3)); return s, np.meshgrid(*[ax[i][s[i]] for i in range(3)], indexing='ij')
def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def cone(a, b, ra, rb, k=.03, sq=1., cut=False):
    a, b = A(*a), A(*b); m = max(ra, rb) * 1.3 + k + .04; s, (x, y, z) = region(np.minimum(a, b) - m, np.maximum(a, b) + m); q = b - a; t = np.clip(((x - a[0]) * q[0] + (y - a[1]) * q[1] + (z - a[2]) * q[2]) / (q @ q), 0, 1)
    d = ((np.sqrt((x - a[0] - q[0] * t) ** 2 + (y - a[1] - q[1] * t) ** 2 + ((z - a[2] - q[2] * t) / sq) ** 2) - (ra + (rb - ra) * t)) * min(sq, 1)).astype(np.float32); F[s] = -smin(-F[s], d, k) if cut else smin(F[s], d, k)
def knob(c, r, k=.025): cone(c, A(*c) + A(0, .001, 0), r, r, k)
# ---------- skeleton
J, PAR = {}, {}
for n, p, q in [('hips', (0, 1.28, 0), None), ('spine', (0, 1.44, -.01), 'hips'), ('chest', (0, 1.74, -.03), 'spine'), ('neck', (0, 2.12, -.02), 'chest'), ('head', (0, 2.50, .03), 'neck')]: J[n] = A(*p); PAR[n] = q
for s, n in ((1, 'L'), (-1, 'R')):
    for name, p, q in [('arm', (.215 * s, 2.05, -.02), 'chest'), ('fore', (.33 * s, 1.40, -.05), 'arm' + n), ('hand', (.40 * s, .74, .03), 'fore' + n), ('fing', (.415 * s, .60, .045), 'hand' + n), ('thigh', (.095 * s, 1.26, 0), 'hips'), ('shin', (.125 * s, .68, .05), 'thigh' + n), ('foot', (.13 * s, .075, -.03), 'shin' + n)]: J[name + n] = A(*p); PAR[name + n] = q
NAMES = list(J)
# ---------- starved, dried-out body
cone((0, 1.27, 0), (0, 1.50, -.01), .098, .056, .05, .75); cone((0, 1.50, -.01), (0, 1.72, -.02), .054, .10, .05, .8); cone((0, 1.72, -.02), (0, 2.03, -.03), .125, .098, .05, .8); cone((-.14, 2.07, -.03), (.14, 2.07, -.03), .052, .052, .06); cone((0, 1.50, .10), (0, 1.62, .10), .055, .04, .03, cut=True)
for i in range(16): y = 1.34 + i * .05; knob((0, y, -.075 - .022 * np.sin((y - 1.34) * 3.6)), .0165, .012)      # spine
for i in range(8):      # ribs
    for s in (1, -1):
        P = [A(s * r * np.sin(a) * w, 2.0 - i * .043 - .055 * np.sin(a / 2) ** 2 - .035 * a / 3, -.025 - np.cos(a) * .092) for a in np.linspace(.35, 2.85, 9) for r, w in [(.121 - .0035 * abs(i - 3), 1.0)]]
        for p, q in zip(P, P[1:]): cone(p, q, .0115, .0115, .010)
for s in (1, -1):
    cone((.03 * s, 2.075, .05), (.20 * s, 2.09, .0), .015, .018, .02); knob((.215 * s, 2.055, -.02), .053, .04); knob((.085 * s, 1.34, .03), .05, .03)
    a, f_, h, g = J['armL'] * A(s, 1, 1), J['foreL'] * A(s, 1, 1), J['handL'] * A(s, 1, 1), J['fingL'] * A(s, 1, 1)
    cone(a, a * .5 + f_ * .5, .040, .032, .03); cone(a * .5 + f_ * .5, f_, .033, .024, .03); knob(f_, .035, .025); cone(f_, f_ * .6 + h * .4, .031, .030, .03); cone(f_ * .6 + h * .4, h, .029, .019, .03); knob(h, .025, .02); cone(h, g, .028, .040, .03, .5)
    for i in range(5):      # long fingers and claws
        x = (i - 1.5) * .020 if i < 4 else -.044; b = g + A(x * s, -.005 if i < 4 else .06, 0); L = (.15, .185, .175, .14, .12)[i]; c = b + A(x * .5 * s, -L * .5, .022); e = c + A(x * .1 * s, -L * .5, .004); t = e + A(0, -.055, -.008); cone(b, c, .0125, .0105, .012); knob(c, .0135, .008); cone(c, e, .0105, .008, .01); cone(e, t, .0075, .001, .006)
    t, k_, o = J['thighL'] * A(s, 1, 1), J['shinL'] * A(s, 1, 1), J['footL'] * A(s, 1, 1)
    cone(t, t * .5 + k_ * .5, .062, .044, .04); cone(t * .5 + k_ * .5, k_, .042, .032, .03); knob(k_ + A(0, 0, .012), .044, .03); cone(k_, k_ * .65 + o * .35, .034, .036, .03); cone(k_ * .65 + o * .35, o, .034, .022, .03); cone(o + A(0, -.03, -.03), o + A(0, -.045, .14), .032, .026, .03, 1)
    for i in range(4): cone(o + A((i - 1.5) * .022, -.045, .12), o + A((i - 1.5) * .034, -.06, .215), .0155, .009, .012)
for i in range(7): a = i / 7 * 2 * np.pi; cone((.075 * np.cos(a), 2.02, -.03 + .06 * np.sin(a)), (.026 * np.cos(a + .4), 2.27 + .03 * np.sin(i * 2), -.012 + .026 * np.sin(a + .4)), .017, .008, .02)      # flesh grown up the steel pole
for _ in range(150):      # sinews and folds running along the limbs
    n = rng.choice(['armL', 'armR', 'foreL', 'foreR', 'thighL', 'thighR', 'shinL', 'shinR', 'spine', 'chest']); c = [q for q in NAMES if PAR[q] == n][0]; a, b = J[n], J[c]; u, w = sorted(rng.uniform(.03, .97, 2)); r = {'arm': .034, 'for': .027, 'thi': .046, 'shi': .034, 'spi': .062, 'che': .10}[n[:3]]; th = rng.uniform(0, 6.28); e = A(np.cos(th), 0, np.sin(th) * .85) * r; cone(a + (b - a) * u + e, a + (b - a) * w + e * rng.uniform(.8, 1.1), .0052, .0035, .008)
g = np.meshgrid(*ax, indexing='ij'); F += .0022 * np.sin(g[0] * 47 + 2 * np.sin(g[1] * 19)) * np.sin(g[1] * 33 + g[2] * 27) + .0012 * np.sin(g[1] * 120 + 3 * np.sin(g[0] * 31 + g[2] * 23)); del g
v, f, _, _ = marching_cubes(F, 0, spacing=(V,) * 3); v += LO; from scipy.sparse.csgraph import connected_components as cc
adj = lambda f, n: coo_matrix((np.ones(len(f) * 3), (np.r_[f[:, 0], f[:, 1], f[:, 2]], np.r_[f[:, 1], f[:, 2], f[:, 0]])), (n, n)); lab = cc(adj(f, len(v)))[1]; f = f[lab[f[:, 0]] == np.bincount(lab).argmax()]; u = np.unique(f); mp = np.zeros(len(v), int); mp[u] = np.arange(len(u)); v, f = v[u], mp[f]
v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=22000, agg=3); v = v.astype(float); f = f.astype(int); D = lambda p: map_coordinates(F, ((p - LO) / V).T, order=1, mode='nearest')
nr = np.stack([D(v + np.eye(3)[i] * .007) - D(v - np.eye(3)[i] * .007) for i in range(3)], 1); nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-9
if (np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) * nr[f[:, 0]]).sum() < 0: f = f[:, ::-1]
mix = lambda c, d, t: c * (1 - np.clip(t, 0, 1)[:, None]) + A(*d) * np.clip(t, 0, 1)[:, None]; no = lambda a, b, c: np.sin(v[:, 0] * a + 1.7 * np.sin(v[:, 1] * b)) * np.sin(v[:, 2] * c + v[:, 1] * a * .7)
ao = np.clip(np.minimum(D(v + nr * .02) / .02, D(v + nr * .06) / .06), 0, 1); col = np.tile(A(.115, .075, .048), (len(v), 1)); col = mix(col, (.19, .14, .095), .5 + .6 * no(9, 6, 11)); col = mix(col, (.085, .036, .022), .7 * no(21, 13, 17)); col = mix(col, (.020, .012, .009), (1 - ao) ** 1.2 * .97); col = mix(col, (.035, .022, .015), (.55 - v[:, 1]) / .5 * .7); col = mix(col, (.05, .008, .006), (.62 - v[:, 1]) / .12 * (np.abs(v[:, 0]) > .32)); col = mix(col, (.16, .055, .02), (v[:, 1] - 2.10) / .12)
W = np.zeros((len(v), len(NAMES))); RAD = {'hips': .095, 'spine': .06, 'chest': .11, 'neck': .035, 'head': .03, 'arm': .036, 'fore': .028, 'hand': .032, 'fing': .04, 'thigh': .05, 'shin': .035, 'foot': .03}
for i, b in enumerate(NAMES):
    ch = [q for q in NAMES if PAR[q] == b]; e = J[ch[0]] if ch else J[b] + (A(0, .3, 0) if b == 'head' else A(0, -.05, .16) if b[:4] == 'foot' else A(0, -.2, .03)); a = J[b]; q = e - a; t = np.clip((v - a) @ q / (q @ q), 0, 1); w = np.exp(-np.maximum(np.linalg.norm(v - a - t[:, None] * q, axis=1) - RAD[b.rstrip('LR')], -.03) / .015); W[:, i] = w * ((v[:, 0] * (1 if b[-1] == 'L' else -1) > -.004) if b[-1] in 'LR' else 1) + 1e-12
G = adj(f, len(v)); G = (G + G.T).tocsr(); G.data[:] = 1; deg = np.asarray(G.sum(1)).ravel()[:, None]; W /= W.sum(1, keepdims=True)
for _ in range(12): W = .4 * W + .6 * (G @ W) / deg
jt = np.argsort(-W, 1)[:, :4]; wt = np.take_along_axis(W, jt, 1); wt /= wt.sum(1, keepdims=True)
# ---------- the head: pole, our red siren, a torn piece of roof, two horns with something wet inside, wires
RED, RUST, IRON, HORN, BLK = (.24, .028, .02), (.17, .07, .03), (.06, .055, .05), (.27, .25, .20), (.012, .012, .012); m = Model(9); P = A(0, 2.50, .03)
m.pipe((0, 2.0, -.02), P, .024, RUST, k=10); m.push(P, rot(x=9, z=-7)); R0 = m.M[-1]
m.box((0, -.005, 0), (.26, .008, .22), IRON, METAL, rot(z=5, y=12)); m.box((.13, -.025, .03), (.10, .008, .16), RUST, METAL, rot(z=-38, y=9)); m.box((-.13, .01, -.05), (.09, .008, .12), RUST, METAL, rot(z=34, y=-14))
m.lathe([(.012, 0), (.085, .005), (.09, .025), (.04, .04), (.04, .10), (.09, .115), (.085, .135), (.012, .15), (0, .155)], RED, METAL, 22); [m.box((.043 * np.cos(q), .07, .043 * np.sin(q)), (.005, .06, .014), BLK, PLAIN, rot(y=-np.degrees(q))) for q in np.arange(10) * np.pi / 5]; m.pipe((0, .15, 0), (0, .235, 0), .013, IRON)
for s, k, y, yaw in ((1, 1.0, .235, 62), (-1, .86, .20, -48)):
    m.push((s * .02, y, .01), rot(y=yaw) @ rot(x=90 - 7 * s)); m.lathe([(0, -.11), (.036, -.11), (.036, -.02), (.018, 0), (.024, .06), (.042, .125), (.078, .18), (.125, .215), (.131, .218), (.120, .213), (.072, .172), (.036, .118), (.018, .055), (0, .05)], HORN, METAL, 26, R=np.eye(3) * k)
    m.lathe([(.129, .212), (.135, .216), (.131, .222), (.126, .219)], RUST, METAL, 26, R=np.eye(3) * k); m.lathe([(.060, .148), (.030, .120), (0, .112)], (.10, .008, .008), PLAIN, 18, R=np.eye(3) * k)      # throat
    for i in range(15): a = i / 15 * 2 * np.pi; b = A(np.cos(a) * .060, .160, np.sin(a) * .060) * k; m.pipe(b, b * A(.42, 1, .42) + A(0, .012 + .008 * (i % 3), 0), .0065, (.42, .36, .24), PLAIN, 6, .0008)      # teeth
    m.pop()
for i in range(9):      # torn cables hanging down
    a = i * 2.3; p = A(np.cos(a) * .07, -.0, np.sin(a) * .06); d = A(np.cos(a) * .012, -.045, np.sin(a) * .012)
    for j in range(4 + i % 4): q = p + d + rng.normal(0, .009, 3); m.pipe(p, q, .0035, BLK if i % 3 else RED, PLAIN, 5); p = q
m.pop(); hv, hn, hc, hf = (np.concatenate(q) for q in (m.v, m.n, m.c, m.f)); hc = hc * (1 - .45 * np.clip(np.sin(hv[:, :1] * 90 + 3 * np.sin(hv[:, 1:2] * 70)) * np.sin(hv[:, 2:] * 80), 0, 1)) 
# ---------- animation
def quat(d): x, y, z = np.radians(d) / 2; a, b, c, e, g, h = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z); return A(b * c * g + a * e * h, a * e * g - b * c * h, a * c * h + b * e * g, a * c * g - b * e * h)
def mat(q): x, y, z, w = q; return A([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)])
S, C = lambda t: np.sin(2 * np.pi * t), lambda t: np.cos(2 * np.pi * t); SD = (('L', 1), ('R', -1))
def base(): p = {n: A(0, 0, 0) for n in NAMES}; p['spine'] = A(7, 0, 0); p['chest'] = A(9, 0, 0); p['neck'] = A(8, 0, 0); p['head'] = A(-14, 0, 0); [p.update({'arm' + n: A(-14, 0, 3 * s), 'fore' + n: A(-8, 0, 0), 'fing' + n: A(-12, 0, 0)}) for n, s in SD]; return p
def idle(t): p = base(); p['chest'] += (2 * S(t), 0, 2 * S(t)); p['head'] += (0, 26 * S(t), 5 * S(2 * t)); [p.__setitem__('arm' + n, p['arm' + n] + (3 * S(t + .2 * s), 0, 0)) for n, s in SD]; return p
def walk(t):
    p = base(); p['chest'] += (5, 8 * S(t), 0); p['hips'] += (0, -6 * S(t), 3 * C(t)); p['head'] += (0, -8 * S(t), 6 * S(2 * t))
    for n, s, o in (('L', 1, 0), ('R', -1, .5)): u = t + o; p['thigh' + n] += (-8 - 25 * S(u), 0, 0); p['shin' + n] += (9 + 44 * max(0, C(u + .02)) ** 1.3, 0, 0); p['foot' + n] = A(-(p['thigh' + n][0] + p['shin' + n][0]) * .8 + 10 * max(0, -S(u + .1)), 0, 0); p['arm' + n] += (16 * S(u), 0, 0); p['fore' + n] += (-8 + 7 * S(u - .1), 0, 0)
    return p
def howl(t):
    k = np.clip(t / .2, 0, 1) ** 2 * np.clip((1 - t) / .2, 0, 1); q, p = base(), base(); h = np.sin(t * 190) * k; p['spine'] = A(-7, 0, 0); p['chest'] = A(-13, 0, h); p['neck'] = A(-6, 0, 0); p['head'] = A(-20 + h, 14 * S(t * 2), 2 * h)
    for n, s in SD: p['arm' + n] = A(8, 0, 30 * s); p['fore' + n] = A(-34, 0, 0); p['hand' + n] = A(-22, 0, 0); p['fing' + n] = A(14, 0, 0); p['thigh' + n] = A(-5, 0, 5 * s); p['shin' + n] = A(8, 0, 0)
    return {n: q[n] * (1 - k) + p[n] * k for n in NAMES}
def grab(t):
    k = np.clip(t / .35, 0, 1) ** 2 * (3 - 2 * np.clip(t / .35, 0, 1)) * np.clip((1 - t) / .3, 0, 1); q, p = base(), base(); p['spine'] = A(44, 0, 0); p['chest'] = A(40, -10, 0); p['neck'] = A(-10, 0, 0); p['head'] = A(-38, 0, 12); p['armR'] = A(-62, 0, -4); p['foreR'] = A(-6, 0, 0); p['fingR'] = A(-40 * np.clip((t - .35) / .1, 0, 1) + 12, 0, 0); p['armL'] = A(24, 0, 14)
    for n, s in SD: p['thigh' + n] = A(-52 if s > 0 else -20, 0, 6 * s); p['shin' + n] = A(70 if s > 0 else 58, 0, 0); p['foot' + n] = A(-14 if s > 0 else -30, 0, 0)
    return {n: q[n] * (1 - k) + p[n] * k for n in NAMES}
def turn(t): p = base(); p['chest'] += (1.5 * S(t), 0, 0); p['neck'] = A(2, 0, 0); p['head'] = A(0, 360 * t, 0); return p      # stands still, only the siren goes round
CLIPS = {'turn': (turn, 3.6, 48), 'idle': (idle, 6., 60), 'walk': (walk, 3.0, 40), 'howl': (howl, 5., 90), 'grab': (grab, 3.2, 50)}
def plant(p):
    M = {}
    for n in NAMES: R, q = mat(quat(p[n])), PAR[n]; M[n] = (R, J[n]) if q is None else (M[q][0] @ R, M[q][1] + M[q][0] @ (J[n] - J[q]))
    return -min((M['foot' + n][1] + M['foot' + n][0] @ (q - J['foot' + n]))[1] for n in 'LR' for q in (A(J['foot' + n][0], 0, -.06), A(J['foot' + n][0], 0, .18)))
# ---------- GLB
buf = bytearray(); views, accs = [], []; f32 = lambda a: np.asarray(a, np.float32)
def acc(a, typ, ct, mm=False, norm=False):
    a = np.ascontiguousarray(a); buf.extend(b'\0' * (-len(buf) % 4)); views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes}); buf.extend(a.tobytes()); d = {'bufferView': len(views) - 1, 'componentType': ct, 'count': len(a), 'type': typ, **({'normalized': True} if norm else {})}
    if mm: d['min'] = np.atleast_1d(a.min(0)).tolist(); d['max'] = np.atleast_1d(a.max(0)).tolist()
    accs.append(d); return len(accs) - 1
def prim(v, n, f, c, j, w, mt): return {'attributes': {'POSITION': acc(f32(v * SC), 'VEC3', 5126, True), 'NORMAL': acc(f32(n), 'VEC3', 5126), 'COLOR_0': acc((np.c_[np.clip(c, 0, 1), np.ones(len(c))] * 65535).astype(np.uint16), 'VEC4', 5123, norm=True), 'JOINTS_0': acc(j.astype(np.uint8), 'VEC4', 5121), 'WEIGHTS_0': acc(f32(w), 'VEC4', 5126)}, 'indices': acc(f.astype(np.uint32).ravel(), 'SCALAR', 5125), 'material': mt}
hj = np.zeros((len(hv), 4)); hj[:, 0] = NAMES.index('head'); neckv = hv[:, 1] < 2.3; hj[neckv, 0] = NAMES.index('neck'); hw = np.zeros((len(hv), 4)); hw[:, 0] = 1; prims = [prim(v, nr, f, col, jt, wt, 0), prim(hv, hn, hf, hc, hj, hw, 1)]
nodes = [{'name': n, 'translation': ((J[n] - (J[PAR[n]] if PAR[n] else 0)) * SC).tolist()} for n in NAMES]
for i, n in enumerate(NAMES):
    ch = [k for k, c in enumerate(NAMES) if PAR[c] == n]
    if ch: nodes[i]['children'] = ch
ib = np.tile(np.eye(4), (len(NAMES), 1, 1)); ib[:, 3, :3] = [-J[n] * SC for n in NAMES]; skin = {'joints': list(range(len(NAMES))), 'inverseBindMatrices': acc(f32(ib.reshape(-1, 16)), 'MAT4', 5126), 'skeleton': 0}; nodes += [{'name': 'Body', 'mesh': 0, 'skin': 0}, {'name': 'SIREN', 'children': [0, len(NAMES)]}]; anims = []
for name, (fn, dur, k) in CLIPS.items():
    ts = np.linspace(0, 1, k + 1); poses = [fn(t) for t in ts]; ti = acc(f32(ts * dur), 'SCALAR', 5126, True); sam, ch = [], []
    for i, n in enumerate(NAMES): sam.append({'input': ti, 'output': acc(f32([quat(p[n]) for p in poses]), 'VEC4', 5126)}); ch.append({'sampler': i, 'target': {'node': i, 'path': 'rotation'}})
    sam.append({'input': ti, 'output': acc(f32([(J['hips'] + A(0, plant(p), 0)) * SC for p in poses]), 'VEC3', 5126)}); ch.append({'sampler': len(sam) - 1, 'target': {'node': 0, 'path': 'translation'}}); anims.append({'name': name, 'samplers': sam, 'channels': ch})
buf.extend(b'\0' * (-len(buf) % 4)); g = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': [len(nodes) - 1]}], 'nodes': nodes, 'meshes': [{'name': 'SIREN', 'primitives': prims}], 'skins': [skin], 'animations': anims, 'materials': [{'name': 'skin', 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .75}}, {'name': 'metal', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': .15, 'roughnessFactor': .6}}], 'buffers': [{'byteLength': len(buf)}], 'bufferViews': views, 'accessors': accs}
js = json.dumps(g).encode(); js += b' ' * (-len(js) % 4); open(sys.argv[1], 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(buf)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(buf), b'BIN\0') + buf); print('siren', len(f), '+', len(hf), 'triangles, height', round(max(v[:, 1].max(), hv[:, 1].max()) * SC, 1))

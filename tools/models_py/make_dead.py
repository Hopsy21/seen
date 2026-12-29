"""Lightens the corpse and skeleton models (drops their patch of ground) and makes bone piles.   python3 make_dead.py src_dir out_dir"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import fast_simplification
from scipy.spatial import cKDTree
def load(p):
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); bn = b[28 + n:]
    def acc(i):
        a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]; dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}[a['componentType']]; k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
        st = bv.get('byteStride') or k * np.dtype(dt).itemsize; o = bv.get('byteOffset', 0) + a.get('byteOffset', 0); r = np.stack([np.frombuffer(bn, dt, k, o + i * st) for i in range(a['count'])]).astype(float); return r / np.iinfo(dt).max if a.get('normalized') else r
    V, C, F, o = [], [], [], 0
    for m in j['meshes']:
        for p in m['primitives']:
            v = acc(p['attributes']['POSITION']); V.append(v); C.append(acc(p['attributes']['COLOR_0'])[:, :3] if 'COLOR_0' in p['attributes'] else v * 0 + .3); F.append(acc(p['indices']).astype(int).reshape(-1, 3) + o); o += len(v)
    return map(np.concatenate, (V, C, F))
for name in ('corpse', 'skeleton'):
    v, c, f = load(f'{sys.argv[1]}/{name}.glb'); t = v[f]; keep = (t[:, :, 2].max(1) > .035) & (np.hypot(t[:, :, 0], t[:, :, 1]).max(1) < 1.3); f = f[keep]
    q = np.round(v / .004).astype(int); _, first, inv = np.unique(q, axis=0, return_index=True, return_inverse=True); f = inv.ravel()[f]; v2, c2 = v[first], c[first]; f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    u = np.unique(f); mp = np.zeros(len(v2), int); mp[u] = np.arange(len(u)); v2, c2, f = v2[u], c2[u], mp[f]
    vs, fs = fast_simplification.simplify(v2.astype(np.float32), f.astype(np.int32), target_count=11000, agg=6); cs = c2[cKDTree(v2).query(vs)[1]]
    fn = np.cross(vs[fs[:, 1]] - vs[fs[:, 0]], vs[fs[:, 2]] - vs[fs[:, 0]]); n = np.zeros_like(vs); [np.add.at(n, fs[:, i], fn) for i in range(3)]; n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    W = A([1, 0, 0], [0, 0, 1], [0, -1, 0]); m = Model(1); m.raw(vs @ W.T, n @ W.T, vs[:, :2], fs, cs, PLAIN); m.save(f'{sys.argv[2]}/{name}.glb')
BONE = (.40, .36, .26)
def ball(m, p, r, col=BONE, R=np.eye(3), k=7): a = np.linspace(-np.pi / 2, np.pi / 2, 5); m.push(p, R @ np.diag(r)); m.pop(); h = [(np.cos(q), np.sin(q)) for q in a]; M0 = Model(0); M0.lathe(h, col, PLAIN, k); v = np.concatenate(M0.v); nn = v / A(*r); nn /= np.linalg.norm(nn, axis=1, keepdims=True); m.push(p, R); m.raw(v * A(*r), nn, np.concatenate(M0.uv), np.concatenate(M0.f), A(*col) * m.rng.uniform(.75, 1.15), PLAIN); m.pop()
def skull(m, p, R):
    m.push(p, R); ball(m, (0, .10, -.02), (.072, .085, .095)); ball(m, (0, .045, .05), (.05, .055, .05)); DK = (.015, .01, .008)
    for s in (1, -1): ball(m, (s * .030, .085, .066), (.021, .023, .016), DK, k=8); ball(m, (s * .052, .055, .05), (.018, .013, .03))
    ball(m, (0, .052, .094), (.010, .016, .010), DK, k=6); m.box((0, .012, .072), (.058, .022, .035), BONE, PLAIN); [m.box((-.024 + i * .0096, .004, .088), (.007, .018, .006), (.45, .40, .28), PLAIN) for i in range(6)]; m.pop()
def longbone(m, p, R, l): m.push(p, R); m.pipe((0, 0, -l / 2), (0, 0, l / 2), .013, BONE, PLAIN, 6); [ball(m, (q, 0, s * l / 2), (.021, .019, .021), k=6) for s in (1, -1) for q in (-.014, .014)]; m.pop()
def ribs(m, p, R):
    m.push(p, R); m.pipe((0, 0, -.25), (0, .02, .25), .017, BONE, PLAIN, 6)
    for i in range(8):
        z = -.21 + i * .058; w = .13 - abs(i - 4) * .010
        for s in (1, -1):
            if m.rng.random() < .15: continue
            q = [A(s * w * np.sin(a) * 1.05, .02 + w * .85 * (1 - np.cos(a)), z + a * .02) for a in np.linspace(0, 2.6, 6)]; [m.pipe(a, b, .0075, BONE, PLAIN, 5) for a, b in zip(q, q[1:])]
    m.pop()
m = Model(5); rg = m.rng
for i in range(34): r = rg.uniform(0, .62) ; a = rg.uniform(0, 7); longbone(m, (np.cos(a) * r, .03 + .30 * (1 - r / .7) * rg.uniform(.3, 1), np.sin(a) * r), rot(rg.uniform(-28, 28), rg.uniform(0, 360), 0), rg.uniform(.22, .44))
for i in range(7): r = rg.uniform(.0, .62); a = i * .9; skull(m, (np.cos(a) * r, .28 * (1 - r / .7), np.sin(a) * r), rot(rg.uniform(-30, 20), rg.uniform(0, 360), rg.uniform(-40, 40)))
ribs(m, (.25, .20, .1), rot(10, 40, 25)); ribs(m, (-.55, .03, -.3), rot(0, 110, -12)); m.save(sys.argv[2] + '/bones.glb')
m = Model(6)
for i in range(9): a = rg.uniform(0, 7); r = rg.uniform(.1, 1.1); longbone(m, (np.cos(a) * r, .02, np.sin(a) * r), rot(0, rg.uniform(0, 360), 0), rg.uniform(.2, .44))
skull(m, (.2, 0, .3), rot(-12, 30, 18)); skull(m, (-.6, 0, -.1), rot(10, 200, -50)); ribs(m, (-.1, .02, -.5), rot(0, 70, 8)); m.lathe([(0, .012), (.6, .008), (.95, .002)], (.05, .006, .005), PLAIN, 18, (.1, 0, 0)); m.save(sys.argv[2] + '/remains.glb')

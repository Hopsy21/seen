"""Small modelling kit: planks, slabs, pipes and lathed shapes -> GLB. Metres, Y up.
UV = metres along / across the piece, UV2.x = surface kind used by shaders/prop.gdshader."""
import json, struct
import numpy as np
WOOD, METAL, STONE, PLAIN, GLASS, PAINT, FELT = range(7)
A = lambda *v: np.array(v, float)
def rot(x=0, y=0, z=0):
    x, y, z = np.radians([x, y, z]); c, s = np.cos, np.sin
    return A([c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]) @ A([1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]) @ A([c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1])
class Model:
    def __init__(s, seed=1): s.v, s.n, s.uv, s.k, s.c, s.f, s.o = [], [], [], [], [], [], 0; s.gl = []; s.col = []; s.rng = np.random.default_rng(seed); s.M = [(np.eye(3), A(0, 0, 0))]; s.doors = []
    def door(s, p, R, angle, start, handle, label='DOOR', axis='y'):
        """a moving part: build it on the returned Model with the hinge at the origin. start = 1 when it stands open"""
        d = Model(s.rng.integers(1 << 30)); s.push(p, R); d.at = s.M[-1]; s.pop(); d.extras = {'angle': float(angle), 'start': int(start), 'handle': [float(q) for q in handle], 'label': label, 'axis': axis}; s.doors.append(d); return d
    def push(s, p, R=np.eye(3)): R0, t0 = s.M[-1]; s.M.append((R0 @ R, t0 + R0 @ A(*p)))
    def pop(s): s.M.pop()
    def raw(s, v, n, uv, f, col, kind, glass=False):
        R, t = s.M[-1]; v = np.asarray(v, float) @ R.T + t; n = np.asarray(n, float) @ R.T; f = np.asarray(f, int)
        bad = (np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) * n[f[:, 0]]).sum(1) < 0; f = f.copy(); f[bad] = f[bad][:, ::-1]
        col = np.asarray(col, float); col = np.tile(col, (len(v), 1)) if col.ndim == 1 else col
        if glass: s.gl.append((v, n, uv, col, f)); return
        s.v.append(v); s.n.append(n); s.uv.append(np.asarray(uv, float)); s.k.append(np.full(len(v), kind)); s.c.append(col); s.f.append(f + s.o); s.o += len(v)
    def box(s, c, size, col, kind=WOOD, R=np.eye(3), solid=False, glass=False, var=.12):
        h = A(*size) / 2; L = int(np.argmax(h)); off = s.rng.uniform(0, 50, 2); V, N, U, F = [], [], [], []
        for ax in range(3):
            for sg in (1, -1):
                a, b = [i for i in range(3) if i != ax]
                if b == L: a, b = b, a
                q = np.zeros((4, 3)); q[:, ax] = sg * h[ax]; q[:, a] = A(-1, 1, 1, -1) * h[a]; q[:, b] = A(-1, -1, 1, 1) * h[b]; o = len(V) * 4
                V.append(q); N.append(np.tile(np.eye(3)[ax] * sg, (4, 1))); U.append(q[:, [a, b]] + off); F += [[o, o + 1, o + 2], [o, o + 2, o + 3]]
        s.push(c, R); s.raw(np.concatenate(V), np.concatenate(N), np.concatenate(U), F, A(*col) * s.rng.uniform(1 - var, 1 + var), kind, glass); s.pop()
        if solid: s.solid(c, size, R)
    def solid(s, c, size, R=np.eye(3)):      # collision only
        h = A(*size) / 2; q = A(*[[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * h; s.push(c, R); R0, t = s.M[-1]; s.pop(); q = q @ R0.T + t
        for a, b, c_, d in [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]: s.col += [q[a], q[b], q[c_], q[a], q[c_], q[d]]
    def beam(s, a, b, w, h, col, kind=WOOD, solid=False, var=.12):
        a, b = A(*a), A(*b); d = b - a; L = np.linalg.norm(d); d /= L; up = A(0, 1, 0) if abs(d[1]) < .95 else A(0, 0, 1); x = np.cross(up, d); x /= np.linalg.norm(x); y = np.cross(d, x)
        s.box((a + b) / 2, (w, h, L), col, kind, np.stack([x, y, d], 1), solid, var=var)
    def lathe(s, prof, col, kind=METAL, k=14, p=(0, 0, 0), R=np.eye(3), smooth=False):
        """prof: [(radius, height)...] turned around Y"""
        a = np.linspace(0, 2 * np.pi, k + 1); V, N, U, F = [], [], [], []; o = 0
        for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
            nr, ny = y1 - y0, r0 - r1; l = np.hypot(nr, ny) + 1e-9; ca, sa = np.cos(a), np.sin(a)
            V += [np.stack([ca * r0, a * 0 + y0, sa * r0], 1), np.stack([ca * r1, a * 0 + y1, sa * r1], 1)]; n = np.stack([ca * nr / l, a * 0 + ny / l, sa * nr / l], 1); N += [n, n]; U += [np.stack([a * 0 + y0 + r0, a * max(r0, r1)], 1), np.stack([a * 0 + y1 + r1, a * max(r0, r1)], 1)]
            for i in range(k): F += [[o + i, o + i + 1, o + k + 2 + i], [o + i, o + k + 2 + i, o + k + 1 + i]]
            o += 2 * (k + 1)
        s.push(p, R); s.raw(np.concatenate(V), np.concatenate(N), np.concatenate(U), F, col, kind); s.pop()
    def pipe(s, a, b, r, col, kind=METAL, k=8, r2=None):
        a, b = A(*a), A(*b); d = b - a; L = np.linalg.norm(d); y = d / L; x = np.cross(y, A(0, 0, 1) if abs(y[2]) < .9 else A(1, 0, 0)); x /= np.linalg.norm(x); z = np.cross(x, y); r2 = r if r2 is None else r2
        s.lathe([(0, 0), (r, 0), (r2, L), (0, L)], col, kind, k, a, np.stack([x, y, z], 1))
    def planks(s, o, u, v, W, H, col, holes=(), bw=.14, th=.03, miss=0., kind=WOOD, sag=0.):
        """wall of boards: o corner, u board direction, v stacking direction; holes = [(u0,v0,u1,v1)]"""
        o, u, v = A(*o), A(*u), A(*v); n = np.cross(u, v); y = 0; R = np.stack([u, v, n], 1)
        while y < H - 1e-3:
            h = min(bw, H - y); cuts = [(0., W)]
            for a0, b0, a1, b1 in holes:
                if y + h * .5 > b0 and y + h * .5 < b1: cuts = [q for c in cuts for q in ((c[0], min(c[1], a0)), (max(c[0], a1), c[1])) if q[1] - q[0] > .02]
            for a0, a1 in cuts:
                if s.rng.random() < miss: continue
                e = s.rng.uniform(-.012, .012); tilt = rot(z=s.rng.normal(0, .35 + sag))
                if s.rng.random() < miss * .7: a1 = a0 + (a1 - a0) * s.rng.uniform(.3, .8)      # snapped board
                s.box(o + u * (a0 + a1) / 2 + v * (y + h / 2) + n * (th / 2 + e * .5), (a1 - a0 + e * .5, h - .008, th), col, kind, R @ tilt, var=.22)
            y += bw
    def save(s, path):
        buf = bytearray(); views, accs = [], []
        def acc(a, typ, ct, mm=False):
            while len(buf) % 4: buf.append(0)
            views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes}); buf.extend(np.ascontiguousarray(a).tobytes()); d = {'bufferView': len(views) - 1, 'componentType': ct, 'count': len(a), 'type': typ}
            if mm: d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
            accs.append(d); return len(accs) - 1
        f32 = lambda a: np.asarray(a, np.float32)
        def prim(v, n, uv, k, c, f, m, dy=0.): return {'attributes': {'POSITION': acc(f32(v), 'VEC3', 5126, True), 'NORMAL': acc(f32(n), 'VEC3', 5126), 'TEXCOORD_0': acc(f32(uv), 'VEC2', 5126), 'TEXCOORD_1': acc(f32(np.stack([k, k * 0 + dy], 1)), 'VEC2', 5126), 'COLOR_0': acc(f32(np.c_[np.clip(c, 0, 1), np.ones(len(c))]), 'VEC4', 5126)}, 'indices': acc(np.asarray(f, np.uint32).ravel(), 'SCALAR', 5125), 'material': m}
        cat = np.concatenate
        def meshes_of(s, dy=0.):      # dy: height of a door's hinge, so dirt and moss line up with the rest
            meshes = [{'name': 'body', 'primitives': [prim(cat(s.v), cat(s.n), cat(s.uv), cat(s.k), cat(s.c), cat(s.f), 0, dy)]}]
            if s.gl:
                o, F = 0, []
                for g in s.gl: F.append(g[4] + o); o += len(g[0])
                meshes.append({'name': 'glass', 'primitives': [prim(*[cat([g[i] for g in s.gl]) for i in range(3)], np.zeros(o) + GLASS, cat([g[3] for g in s.gl]), cat(F), 1)]})
            if s.col:
                c = f32(s.col); meshes.append({'name': 'solid', 'primitives': [{'attributes': {'POSITION': acc(c, 'VEC3', 5126, True)}, 'indices': acc(np.arange(len(c), dtype=np.uint32), 'SCALAR', 5125), 'material': 0}]})
            return meshes
        meshes = meshes_of(s); nodes = [{'name': m['name'], 'mesh': i} for i, m in enumerate(meshes)]; top = list(range(len(nodes)))
        from scipy.spatial.transform import Rotation
        for k, d in enumerate(s.doors):
            ms = meshes_of(d, d.at[1][1]); kids = []
            for m in ms: kids.append(len(nodes)); nodes.append({'name': f"d{k}_{m['name']}", 'mesh': len(meshes)}); meshes.append(dict(m, name=f"d{k}_{m['name']}"))
            e = d.extras; h = e['handle']; top.append(len(nodes)); hc = [round(q * 100) for q in h]; nodes.append({'name': f"door_{k}_{round(e['angle'])}_{e['start']}_{hc[0]}_{hc[1]}_{hc[2]}_{e['label']}" + ('_x' if e['axis'] == 'x' else ''), 'children': kids, 'translation': d.at[1].tolist(), 'rotation': Rotation.from_matrix(d.at[0]).as_quat().tolist()})      # Godot 4.3 ignores extras, so the name carries them
        while len(buf) % 4: buf.append(0)
        g = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': top}], 'nodes': nodes, 'meshes': meshes, 'buffers': [{'byteLength': len(buf)}], 'bufferViews': views, 'accessors': accs,
             'materials': [{'name': 'props', 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .85}}, {'name': 'glass', 'alphaMode': 'BLEND', 'doubleSided': True, 'pbrMetallicRoughness': {'baseColorFactor': [.5, .55, .55, .35], 'metallicFactor': 0, 'roughnessFactor': .1}}]}
        js = json.dumps(g).encode(); js += b' ' * (-len(js) % 4)
        open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(buf)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(buf), b'BIN\0') + buf); print(path.split('/')[-1], sum(map(len, s.f)) + sum(sum(map(len, d.f)) for d in s.doors), 'tris', len(s.doors), 'doors')

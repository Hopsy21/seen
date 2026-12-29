"""Chapter 2: the evacuated town, the army camp and what the bomb left.   python3 make_town.py out_dir"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
D = sys.argv[1] + '/'; X, Y, Z = A(1, 0, 0), A(0, 1, 0), A(0, 0, 1)
CONC, DARKC, DARK, FRAME, IRON, RUST, WHITE, RED, BLK, ROOF, CLOTH, SAND, YEL = (.33, .32, .30), (.15, .145, .14), (.07, .05, .038), (.36, .34, .30), (.07, .07, .07), (.20, .085, .04), (.50, .48, .43), (.30, .04, .03), (.010, .011, .013), (.20, .075, .05), (.105, .115, .070), (.27, .23, .16), (.48, .36, .04)
def walls(m, W, L, H, FL, col, front, back, left, right, bw=.42, kind=STONE):
    """four walls with holes; front is +Z. holes in metres from the left corner seen from outside. Gives the solids too"""
    hw, hl = W / 2, L / 2; k = dict(bw=bw, th=.18, kind=kind)
    for o, u, w, hs in (((-hw, FL, hl - .18), X, W, front), ((hw, FL, -hl + .18), -X, W, back), ((hw - .18, FL, hl), -Z, L, right), ((-hw + .18, FL, -hl), Z, L, left)):
        m.planks(o, u, Y, w, H, col, hs, **k); n = np.cross(u, Y); R = np.stack([u, Y, n], 1); doors = sorted(h for h in hs if h[1] < .3); q = 0.
        for h in doors + [(w, 0, w, 0)]:      # solid pieces between the door holes
            if h[0] - q > .05: m.solid(A(*o) + u * (q + h[0]) / 2 + Y * H / 2 + n * .09, (h[0] - q, H, .2), R)
            if h[2] < w: m.solid(A(*o) + u * (h[0] + h[2]) / 2 + Y * (H + h[3]) / 2 + n * .09, (h[2] - h[0], H - h[3], .2), R)
            q = h[2]
        for h in hs:      # frames, some boarded up
            if h[1] < .3: continue
            c = A(*o) + u * (h[0] + h[2]) / 2 + Y * (h[1] + h[3]) / 2 + n * .10; a, b = h[2] - h[0], h[3] - h[1]
            for s in (-1, 0, 1): m.box(c + u * s * a / 2, (.06, b, .10), FRAME, WOOD, R)
            for s in (-1, 1): m.box(c + Y * s * b / 2, (a + .1, .07, .14), FRAME, WOOD, R)
            if m.rng.random() < .35: [m.box(c + Y * (i - 1) * b * .32 + n * .10, (a + .35, .17, .03), DARK, WOOD, R @ rot(z=m.rng.normal(0, 6))) for i in range(3)]
def door(m, p, w, h, R=np.eye(3), col=(.14, .09, .06), ang=95):
    d = m.door(p, R, ang, 0, (w - .12, h * .48, .02)); d.box((w / 2, h / 2, 0), (w - .02, h - .03, .05), col, WOOD); d.box((w / 2, h * .72, .03), (w * .6, h * .3, .015), DARK, WOOD); d.box((w / 2, h * .28, .03), (w * .6, h * .32, .015), DARK, WOOD); d.box((w - .1, h * .48, .05), (.03, .12, .05), IRON, METAL); d.solid((w / 2, h / 2, 0), (w - .1, h - .1, .05))
def house(name, seed, col, W=8.0, L=7.0, ruin=0.):
    m = Model(seed); H, FL, ap = 2.75, .22, 5.3; hw, hl = W / 2, L / 2; r = m.rng
    m.box((0, FL / 2 - .35, 0), (W + .3, FL + .7, L + .3), DARKC, STONE); m.solid((0, FL - .3, 0), (W + .3, .6, L + .3)); m.box((-1.5, -.02, hl + .7), (1.6, .2, 1.0), CONC, STONE); m.solid((-1.5, -.08, hl + .8), (1.7, .2, 1.5), rot(x=7))
    u = hw - 1.5; walls(m, W, L, H, FL, col, [(u - .48, 0, u + .48, 2.06), (hw + .7, .85, hw + 2.6, 2.05)], [(1.2, .85, 2.5, 2.05), (W - 2.6, .85, W - 1.3, 2.05)], [(hl - .7, .85, hl + .7, 2.05)], [(hl - .7, .85, hl + .7, 2.05)])
    door(m, (-1.5 - .46, FL + .01, hl - .06), .94, 2.03)
    for s in (-1, 1):      # gables
        for i in range(6): y = i * .42; w = L * (1 - (y + .2) / (ap - H - FL + .15)); w > .2 and m.box((s * (hw - .09), FL + H + y + .21, 0), (.18, .41, w), col, STONE)
    n = 15; sl = np.hypot(hl + .5, ap - H - FL); a = np.degrees(np.arctan2(ap - H - FL, hl + .5))
    for s in (-1, 1):      # tiled roof with holes
        for i in range(n):
            for j in range(8):
                x = -hw - .35 + (i + .5) * (W + .7) / n; t = (j + .5) / 8
                if r.random() < ruin * (1.3 if abs(x - 2) < 2 else .5) + .02: continue
                m.box((x, ap - t * (ap - H - FL), s * t * (hl + .5)), ((W + .7) / n - .015, .05, sl / 8 + .04), A(*ROOF) * r.uniform(.7, 1.2), FELT, rot(x=s * a + r.normal(0, 1.5)))
        for x in np.linspace(-hw, hw, 5): m.beam((x, ap - .06, 0), (x, H + FL - .06, s * (hl + .5)), .10, .12, DARK)
        m.solid((0, (ap + H + FL) / 2, s * (hl + .5) / 2), (W + .7, .08, sl), rot(x=s * a))
    m.planks((-hw + .15, FL + H, -hl + .15), Z, X, L - .3, W - .3, DARK, [(0, W * .55, L * .7, W * .85)] if ruin > .1 else [], bw=.22, miss=.03 + ruin * .5)
    m.box((hw - 1.4, ap + .1, -.7), (.6, 1.5, .6), CONC, STONE)
    # inside: a dividing wall, table, chairs, bed, stove, fallen things
    m.box((.55, FL + H / 2, -hl + 1.5), (.14, H, 2.7), WHITE, STONE); m.solid((.55, FL + H / 2, -hl + 1.5), (.14, H, 2.7))
    m.box((2.2, FL + .74, 1.2), (1.3, .05, .8), DARK); [m.box((2.2 + a_ * .55, FL + .36, 1.2 + b * .32), (.06, .72, .06), DARK) for a_ in (-1, 1) for b in (-1, 1)]; m.solid((2.2, FL + .4, 1.2), (1.3, .75, .8))
    for p, q in (((1.2, .24, 1.9), 30), ((3.1, .1, .4), 95)): m.push((p[0], FL + p[1], p[2]), rot(y=q, x=0 if q < 90 else 85)); m.box((0, .2, 0), (.4, .04, .4), DARK); m.box((0, .45, -.19), (.4, .45, .03), DARK); [m.box((a_ * .17, -.02, b * .17), (.04, .42, .04), DARK) for a_ in (-1, 1) for b in (-1, 1)]; m.pop()
    m.box((2.6, FL + .30, -2.3), (2.0, .10, 1.0), DARK); m.box((2.6, FL + .42, -2.3), (1.9, .16, .92), (.22, .19, .15), PLAIN); [m.box((2.6 + s, FL + .4, -2.3), (.06, .8, 1.0), DARK) for s in (-1, 1)]; m.solid((2.6, FL + .3, -2.3), (2.0, .5, 1.0))
    m.box((-3.4, FL + .42, -2.7), (.75, .84, .6), WHITE, METAL); m.box((-3.4, FL + .86, -2.7), (.78, .04, .62), IRON, METAL); m.pipe((-3.4, FL + .9, -2.8), (-3.4, FL + H, -2.8), .06, IRON); m.solid((-3.4, FL + .45, -2.7), (.75, .9, .6))
    m.box((-1.9, FL + .45, -2.95), (1.7, .9, .45), (.16, .12, .08)); m.solid((-1.9, FL + .45, -2.95), (1.7, .9, .45)); [m.box((r.uniform(-3, 3), FL + .01, r.uniform(-2, 2.6)), (.21, .004, .30), WHITE, PLAIN, rot(y=r.uniform(0, 180))) for _ in range(12)]
    if ruin > .1: [m.box((1.5 + r.normal(0, 1.0), FL + abs(r.normal(0, .16)), r.normal(-.4, .8)), r.uniform(.06, .5, 3), col if r.random() < .5 else ROOF, STONE, rot(*r.uniform(-40, 40, 3))) for _ in range(38)]
    m.save(D + name + '.glb')
def block(name, seed, floors=5, W=21., L=11., broken=True):
    """panelak"""
    m = Model(seed); r = m.rng; fh = 2.8; n = 7; hw, hl = W / 2, L / 2; pw = W / n; H = floors * fh; cols = [(.36, .345, .31), (.30, .30, .285), (.37, .29, .21)]
    gone = lambda i, f: broken and i + (floors - 1 - f) * .9 < 2.4      # one corner came down
    for f in range(floors):
        y = f * fh; x0 = max([-hw] + [-hw + (i + 1) * pw for i in range(n) if gone(i, f)])
        m.box(((x0 + hw) / 2, y + .08, 0), (hw - x0, .16, L - .1), DARKC, STONE); m.box((hw - .5, y + fh / 2, 0), (.1, fh, L - .4), (.08, .08, .08), STONE); m.box(((x0 + hw) / 2, y + fh / 2, 0), (hw - x0 - .3, fh, .12), (.055, .05, .045), STONE)
        for i in range(n):
            x = -hw + (i + .5) * pw
            if gone(i, f):
                if r.random() < .8: [m.pipe((x + pw * .5, y + .1, z), (x + pw * .5 - r.uniform(.4, 1.3), y - r.uniform(-.2, .6), z), .02, RUST) for z in r.uniform(-hl + .4, hl - .4, 5)]
                continue
            for s in (-1, 1):
                c = A(*cols[(f + i) % 5 == 0 and 2 or (i % 2)]); z = s * (hl - .07); ent = f == 0 and i == 3 and s > 0
                m.box((x, y + .5 if not ent else y + 2.6, z), (pw - .03, 1.0 if not ent else .35, .16), c, STONE)
                m.box((x, y + 2.55, z), (pw - .03, .5, .16), c, STONE); [m.box((x + q * (pw / 2 - .32), y + fh / 2, z), (.62, fh - .03, .16), c, STONE) for q in (-1, 1)]
                if not ent:
                    m.box((x, y + 1.65, z - s * .04), (.06, 1.3, .06), FRAME, WOOD); 
                    if r.random() < .3: m.box((x + r.uniform(-.2, .2), y + 1.6, z - s * .1), (.8, 1.25, .02), (.20, .15, .12), PLAIN, rot(z=r.normal(0, 7)))      # torn curtain
                    if i % 2 and f and r.random() < .75: m.box((x, y + .1, z + s * .65), (pw - .3, .12, 1.2), CONC, STONE); m.box((x, y + .6, z + s * 1.22), (pw - .3, .9, .05), (.16, .20, .17), METAL)
        [m.box((hw - .08, y + fh / 2, z), (.16, fh - .03, 2.7), cols[1], STONE) for z in np.linspace(-hl + 1.4, hl - 1.4, 4)]
        x0 <= -hw and [m.box((-hw + .08, y + fh / 2, z), (.16, fh - .03, 2.7), cols[1], STONE) for z in np.linspace(-hl + 1.4, hl - 1.4, 4)]
    m.box(((-hw + 2.4 * pw if broken else 0) / 2 + (hw / 2 if broken else 0), H + .1, 0), (W - (3 * pw if broken else 0), .25, L + .2), DARKC, STONE); m.box((3, H + 1.1, 0), (3, 1.9, 3), CONC, STONE); [m.pipe((q, H, 1.5), (q, H + r.uniform(2, 4), 1.5), .03, IRON) for q in (5.5, 7.2)]
    m.box((0, 2.35, hl + .8), (3.2, .15, 1.7), DARKC, STONE)
    if broken:
        for _ in range(110): d = abs(r.normal(0, 2.6)); m.box((-hw + 1.6 + r.normal(0, 2.4), max(0, 1.7 - d * .5) * r.uniform(.2, 1), r.normal(0, 3.6)), r.uniform(.15, 1.5, 3) * A(1, .4, 1), cols[r.integers(0, 2)], STONE, rot(*r.uniform(-35, 35, 3)))
        m.solid((-hw + 1.2, .5, 0), (5.5, 1.6, 9)); m.solid((1.5, H / 2, 0), (W - 3, H, L))
    else: m.solid((0, H / 2, 0), (W, H, L))
    m.save(D + name + '.glb')
def shop():
    m = Model(210); W, L, H, FL = 12., 8., 3.3, .15; hw, hl = W / 2, L / 2; r = m.rng; m.box((0, -.2, 0), (W + .3, .7, L + .3), DARKC, STONE); m.solid((0, FL - .3, 0), (W + .3, .6, L + .3)); m.solid((0, -.05, hl + .5), (W, .2, 1.4), rot(x=7))
    walls(m, W, L, H, FL, (.30, .29, .24), [(1.0, .5, 4.4, 2.4), (hw - .6, 0, hw + .6, 2.2), (W - 4.4, .5, W - 1.0, 2.4)], [(1.2, 0, 2.2, 2.05)], [], [(2, 1.6, 4, 2.4)]); door(m, (-.58, FL + .01, hl - .06), 1.16, 2.17, col=(.10, .16, .13))
    m.box((0, FL + H + .1, 0), (W + .6, .22, L + 1.2), DARKC, STONE); m.solid((0, FL + H + .1, 0), (W + .6, .22, L + 1.2)); m.box((0, FL + 2.85, hl + .08), (8.6, .75, .10), (.24, .035, .03), METAL)
    for x in (-3.6, -1.2, 1.2, 3.6):      # shelves, mostly empty
        m.push((x, FL, -.9)); [m.box((0, y, 0), (.5, .03, 3.4), FRAME, METAL) for y in (.15, .65, 1.15, 1.65)]; [m.box((0, .9, z), (.5, 1.8, .04), IRON, METAL) for z in (-1.7, 1.7)]; m.solid((0, .9, 0), (.5, 1.8, 3.4))
        for _ in range(16): m.lathe([(0, 0), (.045, 0), (.045, .12), (0, .12)], (RED, WHITE, YEL, (.05, .10, .16))[r.integers(0, 4)], METAL, 8, (r.uniform(-.18, .18), r.choice([.17, .67, 1.17]), r.uniform(-1.6, 1.6)))
        m.pop()
    m.box((3.6, FL + .5, 2.2), (2.6, 1.0, .7), (.18, .13, .09)); m.box((3.6, FL + 1.02, 2.2), (2.7, .05, .8), FRAME); m.box((4.3, FL + 1.18, 2.2), (.4, .28, .36), (.20, .22, .22), METAL); m.solid((3.6, FL + .5, 2.2), (2.7, 1.0, .8)); m.save(D + 'shop.glb')
def church():
    m = Model(211); S = (.36, .34, .29); r = m.rng; m.box((0, 3, -5), (8, 7, 13), S, STONE, var=.02); m.solid((0, 3, -5), (8, 7, 13)); m.box((0, 7, 3.2), (4.6, 15, 4.6), S, STONE); m.solid((0, 7, 3.2), (4.6, 15, 4.6))
    for s in (-1, 1):
        m.box((s * 2.35, 8.0, -5), (5.9, .2, 13.6), ROOF, FELT, rot(z=-s * 38)); [m.box((s * 4.02, 3.4, z), (.06, 2.6, .9), BLK, PLAIN) for z in (-9, -6, -3)]; [m.box((s * 4.2, 2, z), (.7, 5, .6), S, STONE) for z in (-10.6, -7.5, -4.5, -1.5)]
    m.box((0, 1.4, 5.52), (1.6, 2.8, .08), DARK); m.box((0, 5.6, 5.52), (1.0, 1.8, .06), BLK, PLAIN); [m.box((q * 2.32, 12, 3.2), (.06, 2.0, 1.2), BLK, PLAIN) for q in (-1, 1)]; m.box((0, 12, 5.52), (1.2, 2, .06), BLK, PLAIN); m.box((0, 14.6, 3.2), (5.1, .3, 5.1), DARKC, STONE)
    for i in range(4): a = i * np.pi / 2 + np.pi / 4; m.beam((2.9 * np.cos(a), 14.7, 3.2 + 2.9 * np.sin(a)), (.3 + .4 * np.cos(a), 20.5 - (3 if i == 1 else 0), 3.2 + .4 * np.sin(a)), .22, .22, DARK)
    for i in range(3): a = i * np.pi / 2 + np.pi / 2; m.raw([[2.4 * np.cos(a) - 2.4 * np.sin(a), 14.7, 3.2 + 2.4 * np.sin(a) + 2.4 * np.cos(a)], [2.4 * np.cos(a) + 2.4 * np.sin(a), 14.7, 3.2 + 2.4 * np.sin(a) - 2.4 * np.cos(a)], [.3, 20.2, 3.2]], np.tile([np.cos(a), .4, np.sin(a)], (3, 1)), [[0, 0], [4, 0], [2, 6]], [[0, 1, 2]], ROOF, FELT)
    m.pipe((.3, 20, 3.2), (.9, 21.8, 3.4), .05, IRON); m.box((.75, 21.3, 3.35), (.9, .07, .07), IRON, METAL, rot(z=-16)); m.save(D + 'church.glb')
def pole():      # as tall as he is
    m = Model(212); m.pipe((0, -.6, 0), (0, 9.6, 0), .13, RUST, METAL, 10, .08); m.box((0, 1.5, .15), (.35, .5, .16), IRON, METAL); m.pipe((0, 1.7, .1), (0, 9.4, .08), .018, BLK, k=5); [m.pipe((0, 2 + i * .45, 0), ((-1) ** i * .3, 2 + i * .45, 0), .014, IRON, k=5) for i in range(16)]; m.solid((0, 4, 0), (.28, 9, .28)); m.save(D + 'pole.glb')
def tent(name, seed, W=5., L=8., cross=False, torn=False):
    m = Model(seed); H, ap = 1.7, 3.0; hw, hl = W / 2, L / 2; r = m.rng; a = np.degrees(np.arctan2(ap - H, hw)); sl = np.hypot(hw, ap - H) + .2
    for s in (-1, 1):
        nz = 8
        for i in range(nz):
            z = -hl + (i + .5) * L / nz
            if torn and s > 0 and i in (3, 4, 5): continue
            m.box((s * hw / 2, (H + ap) / 2, z), (sl, .03, L / nz + .01), CLOTH, FELT, rot(z=-s * a + r.normal(0, .8))); m.box((s * hw, H / 2, z), (.03, H + .1, L / nz + .01), CLOTH, FELT, rot(z=r.normal(0, 2)))
        m.solid((s * hw, H / 2, 0), (.08, H, L)); m.solid((s * hw / 2, (H + ap) / 2, 0), (sl, .05, L), rot(z=-s * a))
        for z in np.linspace(-hl, hl, 5): m.pipe((s * hw, 0, z), (s * hw, H, z), .03, DARK, WOOD); m.pipe((s * hw, H, z), (s * (hw + 1.2), 0, z), .008, WHITE, PLAIN, 4)
        for sg in (-1, 1): sg < 0 and m.box((s * hw / 2, H / 2, -hl), (hw, H, .03), CLOTH, FELT); m.raw([[0, H, sg * hl], [s * hw, H, sg * hl], [0, ap, sg * hl]], [[0, 0, sg]] * 3, [[0, 0], [2, 0], [0, 1]], [[0, 1, 2]], CLOTH, FELT); m.raw([[0, H, sg * hl], [s * hw, H, sg * hl], [0, ap, sg * hl]], [[0, 0, -sg]] * 3, [[0, 0], [2, 0], [0, 1]], [[0, 1, 2]], CLOTH, FELT)
        m.box((s * hw * .82, H / 2, hl + .02), (hw * .36, H, .04), CLOTH, FELT, rot(y=s * 14)); s > 0 and m.solid((0, H / 2, -hl), (W, H, .1))
        for z in np.linspace(-hl + 1.2, hl - 1.4, 3):      # camp beds
            if r.random() < .85: m.push((s * (hw - .75), 0, z), rot(y=r.normal(0, 6), z=0 if r.random() < .75 else 60)); m.box((0, .42, 0), (.75, .05, 1.9), (.20, .19, .13), PLAIN); [m.box((q, .2, w), (.04, .42, .04), IRON, METAL) for q in (-.33, .33) for w in (-.9, .9)]; m.box((0, .49, -.7), (.5, .1, .32), WHITE, PLAIN); m.pop()
    m.pipe((0, 0, hl - .1), (0, ap, hl - .1), .04, DARK, WOOD); m.pipe((0, 0, -hl + .1), (0, ap, -hl + .1), .04, DARK, WOOD)
    if cross: [(m.box((s * hw / 2, (H + ap) / 2 + .025, 0), (1.5, .012, 1.5), WHITE, PLAIN, rot(z=-s * a)), m.box((s * hw / 2, (H + ap) / 2 + .034, 0), (1.2, .012, .36), RED, PLAIN, rot(z=-s * a)), m.box((s * hw / 2, (H + ap) / 2 + .035, 0), (.36, .012, 1.2), RED, PLAIN, rot(z=-s * a))) for s in (-1, 1)]
    m.save(D + name + '.glb')
def small():
    m = Model(230)      # 6 m of barbed fence
    for x in (-3, 0, 3): m.box((x, 1.0, 0), (.12, 2.4, .12), CONC, STONE); m.beam((x, 2.15, 0), (x, 2.55, .35), .08, .08, CONC, STONE)
    for i in range(8): m.pipe((-3, .2 + i * .27, .06), (3, .2 + i * .27 + m.rng.normal(0, .03), .06), .007, RUST, METAL, 4)
    for i in range(21): m.pipe((-3 + i * .3, .15, .06), (-3 + i * .3, 2.1, .06), .005, RUST, METAL, 4)
    P = [A(-3 + i * .1, 2.42 + .2 * np.sin(i * 1.25), .25 + .2 * np.cos(i * 1.25)) for i in range(61)]; [m.pipe(p, q, .008, IRON, METAL, 3) for p, q in zip(P, P[1:])]; m.solid((0, 1.2, 0), (6, 2.6, .15)); m.save(D + 'fence.glb')
    m = Model(231)      # sandbag wall
    for j in range(5):
        for i in range(8): m.box((-1.75 + i * .5 + (j % 2) * .25, .1 + j * .17, m.rng.normal(0, .03)), (.5, .19, .34), SAND, STONE, rot(y=m.rng.normal(0, 6), z=m.rng.normal(0, 3)))
    m.solid((.1, .4, 0), (4.1, .95, .4)); m.save(D + 'sandbags.glb')
    m = Model(232); m.pipe((0, -.3, 0), (0, 2.1, 0), .035, IRON); m.raw([[-.52, 1.35, .05], [.52, 1.35, .05], [0, 2.25, .05]], [[0, 0, 1]] * 3, [[0, 0], [1, 0], [.5, 1]], [[0, 1, 2]], YEL, PLAIN); m.raw([[-.52, 1.35, .045], [.52, 1.35, .045], [0, 2.25, .045]], [[0, 0, -1]] * 3, [[0, 0], [1, 0], [.5, 1]], [[0, 1, 2]], IRON, PLAIN)      # radiation sign
    m.lathe([(0, 0), (.045, 0)], BLK, PLAIN, 12, (0, 1.68, .056), rot(x=90))
    for k in range(3):
        b = np.radians(90 + k * 120); arc = [np.array([np.cos(b + t) * R, np.sin(b + t) * R]) for R, ts in ((.07, np.linspace(-.52, .52, 6)), (.24, np.linspace(.52, -.52, 6))) for t in ts]; pts = [[p[0], 1.68 + p[1], .056] for p in arc]; m.raw(pts, [[0, 0, 1]] * 12, [[0, 0]] * 12, [[0, i, i + 1] for i in range(1, 11)], BLK, PLAIN)
    m.save(D + 'sign.glb')
    m = Model(233)      # drums with waste
    for x, z, t in ((0, 0, 0), (.68, .1, 0), (.3, .66, 0), (1.5, .5, 90), (-.75, .5, 0)): R = rot(x=t, y=30); m.push((x, .3 if t else 0, z), R); m.lathe([(0, 0), (.29, 0), (.30, .28), (.31, .30), (.30, .32), (.30, .58), (.31, .60), (.30, .62), (.29, .88), (0, .87)], YEL if x != .68 else RUST, METAL, 16); m.box((0, .45, .305), (.22, .22, .01), BLK, PLAIN); m.pop()
    m.solid((.1, .45, .3), (1.5, .9, 1.0)); m.save(D + 'drums.glb')
    m = Model(234); r = m.rng      # city bus on its rims
    W, L, H = 2.5, 10.5, 2.9; C = (.33, .09, .06)
    m.box((0, .85, 0), (W, .9, L), C, METAL); m.box((0, H, 0), (W, .12, L), WHITE, METAL); m.box((0, .45, 0), (W - .1, .1, L - .2), IRON, METAL); m.box((0, 2.72, 0), (W, .35, L), WHITE, METAL)
    for s in (-1, 1):
        [m.box((s * (W / 2 - .04), 1.95, z), (.08, 1.4, .12), C, METAL) for z in np.linspace(-L / 2 + .06, L / 2 - .06, 8)]; [m.box((q * (W / 2 - .06), 1.95, s * (L / 2 - .05)), (.12, 1.4, .1), C, METAL) for q in (-1, 1)]
        for z in (-3.2, 3.0): m.lathe([(0, -.13), (.42, -.13), (.44, 0), (.42, .13), (0, .13)], BLK, PLAIN, 18, (s * 1.12, .40, z), rot(z=90)); m.lathe([(0, -.15), (.2, -.15), (.2, .15), (0, .15)], RUST, METAL, 12, (s * 1.12, .40, z), rot(z=90))
        for z in np.linspace(-4, 3.4, 8): m.box((s * .75, 1.55, z), (.85, .08, .45), (.13, .06, .04), PLAIN); m.box((s * .75, 1.95, z - .22), (.85, .8, .07), (.13, .06, .04), PLAIN)
    m.box((0, 2.72, L / 2 + .02), (1.6, .25, .02), BLK, PLAIN); m.solid((0, 1.5, 0), (W, 2.9, L)); m.save(D + 'bus.glb')
    m = Model(235); r = m.rng; CH = (.022, .019, .017); P = [A(-3.4, .32, 0), A(-1, .34, .05), A(1.5, .26, -.02), A(4, .20, .1)]      # charred trunk, points away from the blast
    for a, b, q, w in zip(P, P[1:], (.30, .26, .19), (.26, .19, .07)): m.pipe(a, b, q, CH, WOOD, 9, w)
    [m.pipe(P[1] + A(i * .45, 0, 0), P[1] + A(i * .45 + .4, r.uniform(.1, .7), r.choice([-1, 1]) * r.uniform(.3, .8)), .05, CH, WOOD, 5, .012) for i in range(9)]; [m.pipe((-3.4, .3, 0), (-3.9, .3 + .6 * np.cos(t), .6 * np.sin(t)), .09, CH, WOOD, 5, .02) for t in np.arange(7) * .9]; m.solid((.0, .25, 0), (7, .5, .5)); m.save(D + 'log.glb')
    m = Model(236); m.box((0, .05, 0), (.13, .10, .20), YEL, METAL); m.box((0, .115, .03), (.09, .03, .09), WHITE, PLAIN); m.box((.03, .132, .03), (.004, .004, .06), RED, PLAIN, rot(y=30)); m.pipe((0, .11, -.09), (0, .15, -.05), .012, IRON); m.pipe((0, .15, -.05), (0, .15, .06), .012, IRON); m.pipe((.12, .02, -.1), (.12, .02, .12), .018, IRON); m.save(D + 'geiger.glb')
    m = Model(237); m.box((0, .008, 0), (.24, .012, .32), WHITE, PLAIN); [m.box((0, .016, -.12 + i * .035), (.18, .002, .008), IRON, PLAIN) for i in range(8)]; m.save(D + 'paper.glb')
    m = Model(238); [m.box((0, .28, 0), (.9, .5, .55), (.13, .15, .085))]; [m.box((x, .28, 0), (.05, .54, .59), DARK) for x in (-.36, .36)]; m.box((0, .56, 0), (.94, .06, .59), (.13, .15, .085)); m.solid((0, .28, 0), (.92, .58, .57)); m.save(D + 'crate.glb')
house('house_grey', 201, (.34, .33, .30)); house('house_yellow', 202, (.40, .32, .17), 8.4, 6.6, .25); house('house_red', 203, (.27, .11, .075), 7.6, 7.2, .12); block('block_a', 204); block('block_b', 205, 4, 18., 10., False); shop(); church(); pole(); tent('tent', 220); tent('tent_torn', 221, torn=True); tent('tent_med', 222, 6., 10., cross=True); small()

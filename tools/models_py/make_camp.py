"""Cabins, camp buildings, bridge and small camp things.   python3 make_camp.py out_dir"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
D = sys.argv[1] + '/'
BROWN, DARK, GREY, GREEN, CREAM, RED, WHITE = (.17, .10, .055), (.085, .055, .038), (.22, .20, .175), (.075, .13, .085), (.42, .37, .25), (.25, .045, .035), (.50, .48, .43)
CONC, RUST, IRON, TAR = (.30, .29, .27), (.20, .085, .04), (.07, .07, .07), (.055, .052, .05)
X, Y, Z = A(1, 0, 0), A(0, 1, 0), A(0, 0, 1)

def window(m, c, w, h, face, trim, state):
    """face = outward normal axis; state: glass, broken, boarded"""
    R = {'z': np.eye(3), '-z': rot(y=180), 'x': rot(y=90), '-x': rot(y=-90)}[face]; m.push(c, R); t = .06
    for y in (-h / 2, h / 2): m.box((0, y, .02), (w + .16, t + .02, .10), trim)
    for x in (-w / 2, w / 2, 0): m.box((x, 0, .02), (t if x else .035, h, .08 if x else .04), trim)
    m.box((0, 0, .01), (w, .03, .035), trim); m.box((0, -h / 2 - .05, .06), (w + .22, .035, .16), trim)
    if state == 'glass': m.box((0, 0, 0), (w, h, .006), (.4, .45, .45), GLASS, glass=True)
    if state == 'broken':
        for x0, y0 in ((-.5, 0), (0, -.5), (0, 0)):      # shards left in the frame
            q = A([x0 * w, y0 * h, 0], [(x0 + .5) * w, y0 * h, 0], [x0 * w + .03, (y0 + .5) * h * .8 + y0 * h * .2, 0], [(x0 + .30) * w, (y0 + .17) * h, 0]); m.raw(q, np.tile(Z, (4, 1)), q[:, :2], [[0, 1, 3], [0, 3, 2]], (.4, .45, .45), GLASS, glass=True)
    if state == 'boarded':
        for y, a in ((-.28, 6), (.02, -4), (.3, 9)): m.box((0, y * h, .07), (w + .3, .15, .028), GREY, R=rot(z=a))
    m.pop()
def door(m, c, face, col, angle, w=.86, h=1.98):
    R = {'z': np.eye(3), 'x': rot(y=90), '-x': rot(y=-90)}[face]; m.push(c, R)
    for x in (-w / 2 - .05, w / 2 + .05): m.box((x, h / 2, .02), (.09, h + .1, .11), WHITE)
    m.box((0, h + .05, .02), (w + .2, .09, .11), WHITE)
    d = m.door((-w / 2, 0, .02), np.eye(3), 105, angle > 0, (w - .1, 1.0, 0)); m.pop()      # angle > 0: stands open at the start
    for i in range(6): d.box((w * (i + .5) / 6, h / 2, 0), (w / 6 - .006, h - .02, .032), col)
    for y in (.35, 1.65): d.box((w / 2, y, .028), (w * .92, .12, .025), col)
    d.beam((.08, .40, .03), (w - .08, 1.60, .03), .025, .10, col); d.pipe((w - .09, 1.0, -.06), (w - .09, 1.0, .08), .012, IRON); d.box((w - .14, 1.0, .08), (.12, .02, .02), IRON, METAL); d.box((w - .14, 1.0, -.06), (.12, .02, .02), IRON, METAL)
    d.solid((w / 2, h / 2, 0), (w, h, .06))
def bunk(m, p, yaw, mess):
    m.push(p, rot(y=yaw))
    for x in (-.42, .42):
        for z in (-.95, .95): m.box((x, .85, z), (.07, 1.7, .07), GREY)
    for y in (.38, 1.25):
        for x in (-.42, .42): m.box((x, y, 0), (.04, .14, 1.9), GREY)
        for i in range(7): m.box((0, y, -.85 + i * .283), (.8, .02, .10), GREY)
        m.box((mess * .05, y + .11, 0), (.78, .13, 1.82), (.24, .23, .17), PLAIN, rot(y=mess * 3)); m.box((0, y + .20, -.70), (.55, .10, .32), (.38, .36, .30), PLAIN, rot(y=mess * 14, z=4))
        m.box((.03, y + .185, .25), (.82, .035, 1.15), (.12, .13, .10) if y < 1 else (.20, .07, .06), PLAIN, rot(y=2 + mess * 5))
    for i in range(4): m.box((.45, .45 + i * .27, .60), (.035, .035, .45), GREY)
    m.solid((0, .85, 0), (.9, 1.7, 1.95)); m.pop()
def table(m, p, yaw=0, l=1.1):
    m.push(p, rot(y=yaw))
    for i in range(4): m.box((-.27 + i * .18, .74, 0), (.17, .03, l), GREY)
    for x in (-.28, .28):
        for z in (-l / 2 + .1, l / 2 - .1): m.box((x, .37, z), (.05, .74, .05), GREY)
    m.solid((0, .38, 0), (.72, .76, l)); m.pop()
def candle(m, p): m.pipe(p, A(*p) + Y * .10, .02, (.55, .5, .38), PLAIN)

def ramp(m, w, z, y):      # invisible slope over the steps, from the floor edge (z, y) down into the ground
    a, L = 27, 1.75; c, q = np.cos(np.radians(a)), np.sin(np.radians(a)); m.solid((0, y + .02 - L / 2 * q - .05 * c, z - .06 + L / 2 * c - .05 * q), (w, .1, L), rot(x=a))

def hut(name, wall, seed, ruined=False, win=('glass', 'broken'), mess=1, lay=0):
    """gabled hut 3.6 x 4.8 m with a porch; front is +Z"""
    m = Model(seed); W, L, H, FL = 3.6, 4.4, 2.15, .42; hw, hl = W / 2, L / 2; ap = 3.35; ov = .38; P = 1.35; miss = .22 if ruined else .012
    for x in (-hw + .15, 0, hw - .15):
        for z in (-hl + .15, 0, hl - .1, hl + P - .15): m.box((x, FL / 2 - .32, z), (.32, FL + .5, .32), CONC, STONE)
    for x in (-hw + .1, 0, hw - .1): m.box((x, FL - .09, P / 2), (.12, .14, L + P), DARK)
    m.planks((-hw, FL, hl + P), X, -Z, W, L + P, GREY, bw=.155, miss=miss * .5); m.solid((0, FL - .05, P / 2), (W, .16, L + P))
    dh = (hw - .45, 0, hw + .45, 2.02); wh = lambda c, w, y0, h: (c - w / 2, y0, c + w / 2, y0 + h)
    m.planks((-hw, FL, hl), X, Y, W, H, wall, [dh], miss=miss); m.planks((hw, FL, -hl), -X, Y, W, H, wall, [wh(hw, .9, .85, .8)], miss=miss)
    m.planks((hw, FL, hl), -Z, Y, L, H, wall, [wh(hl, 1.1, .85, .85)], miss=miss); m.planks((-hw, FL, -hl), Z, Y, L, H, wall, [wh(hl, 1.1, .85, .85)], miss=miss)
    for x in (-hw, hw):
        for z in (-hl, hl): m.box((x, FL + H / 2, z), (.11, H, .11), DARK)
        m.box((x, FL + H, P / 2), (.10, .12, L + P), DARK); m.solid((x, FL + H / 2, 0), (.10, H, L))
    m.solid((0, FL + H / 2, -hl), (W, H, .1))
    for x in (-1, 1): m.solid((x * (hw + .45) / 2, FL + H / 2, hl), (hw - .45, H, .1))
    m.solid((0, FL + 2.25, hl), (W, .3, .1)); top = ap - FL
    for z, n in ((hl, 1), (-hl, -1)):       # gables
        y = H
        while y < top - .1:
            w = W * (1 - (y + .07 - H) / (top - H))
            if m.rng.random() > miss: m.box((0, FL + y + .07, z + n * .015), (w, .133, .03), wall, var=.2)
            y += .14
    window(m, (hw + .02, FL + 1.27, 0), 1.1, .85, 'x', WHITE, win[0]); window(m, (-hw - .02, FL + 1.27, 0), 1.1, .85, '-x', WHITE, win[1]); window(m, (0, FL + 1.25, -hl - .02), .9, .8, '-z', WHITE, 'boarded')
    door(m, (0, FL, hl), 'z', GREEN if wall != GREEN else BROWN, 100 if ruined else 0)
    sl = np.hypot(hw + ov, (ap - FL - H) * (hw + ov) / hw); an = np.degrees(np.arctan2(ap - FL - H, hw))
    for s in (1, -1):       # rafters, boards, strips of tar paper
        yb = ap - (hw + ov) * np.tan(np.radians(an))
        for i in range(6): z = -hl - .2 + i * (L + P + .35) / 5; m.beam((0, ap, z), (s * (hw + ov), yb, z), .055, .10, DARK)
        u = A(s * (hw + ov), yb - ap, 0) / sl; nrm = A(s * np.sin(np.radians(an)), np.cos(np.radians(an)), 0); y = 0
        while y < sl:
            if m.rng.random() > miss * 1.6: m.box(A(0, ap + .07, P / 2 - .02) + u * (y + .08), (.158, .024, L + P + .5), DARK, WOOD, np.stack([u, nrm, np.cross(u, nrm)], 1))
            y += .16
        for i in range(5):
            if ruined and i in ((1, 2) if s > 0 else (3,)): continue
            zz = -hl - .24 + (i + .5) * (L + P + .5) / 5; m.box(A(0, ap + .092, zz) + u * sl / 2, (sl + .03, .014, (L + P + .5) / 5 + .03), TAR, FELT, np.stack([u, nrm, np.cross(u, nrm)], 1), var=.25)
        m.solid(A(0, ap + .07, P / 2) + u * sl / 2, (sl, .05, L + P + .5), np.stack([u, nrm, np.cross(u, nrm)], 1))
        for z in (-hl - .27, hl + P + .24): m.beam((0, ap + .05, z), (s * (hw + ov), yb + .05, z), .03, .17, WHITE)
    m.beam((0, ap + .11, -hl - .28), (0, ap + .11, hl + P + .26), .20, .03, TAR, FELT)
    for x in (-hw + .06, hw - .06): m.box((x, FL + H / 2, hl + P - .07), (.10, H, .10), DARK)
    if not ruined:
        for s in (-1, 1):
            for y in (.45, .85): m.box((s * 1.17, FL + y, hl + P - .07), (1.15, .07, .045), GREY)
            for i in range(4): m.box((s * (.68 + i * .32), FL + .45, hl + P - .07), (.05, .80, .035), GREY)
            m.solid((s * 1.17, FL + .45, hl + P - .07), (1.2, .95, .06)); m.beam((s * hw * .97, FL + .85, hl), (s * hw * .97, FL + .85, hl + P - .07), .045, .07, GREY); m.solid((s * hw * .97, FL + .45, hl + P / 2), (.06, .95, P))
    for i in range(2): m.box((0, FL * (2 - i) / 3 - .02, hl + P + .16 + i * .27), (1.1, .05, .27), GREY); m.box((0, FL * (2 - i) / 3 - .11, hl + P + .16 + i * .27), (1.0, .14, .05), GREY)
    ramp(m, 1.15, hl + P, FL + .03)
    m.push((0, FL, 0)); bunk(m, (-1.3, 0, -1.1), 0, mess if lay == 0 else -mess); bunk(m, (1.3, 0, -1.1), 0, -mess)
    if ruined: m.box((.2, .32, .6), (.8, .05, 1.7), DARK, R=rot(x=16, y=24)); m.beam((-1.2, .05, 1.6), (1.1, 1.9, -.4), .1, .12, DARK)
    else: table(m, (1.25, 0, 1.0)); candle(m, (1.2, .755, 1.1)); m.box((.62, .22, 1.15), (.32, .44, .32), GREY, R=rot(y=18))
    m.box((0, .012, .5), (1.0, .012, 1.7), (.17, .07, .05), PLAIN, rot(y=4)); m.pop()
    m.save(D + name + '.glb')

def aframe(name, seed):
    m = Model(seed); W, L, ap, FL = 4.3, 5.0, 4.5, .34; hw, hl = W / 2, L / 2; an = np.arctan2(ap - .05, hw)
    for x in (-hw + .3, hw - .3):
        for z in (-hl + .3, 0, hl - .1): m.box((x, 0, z), (.35, .75, .35), CONC, STONE)
    m.planks((-hw + .12, FL, hl + .9), X, -Z, W - .24, L + .9, GREY, bw=.155); m.solid((0, FL - .05, .45), (W - .2, .16, L + .9))
    for z, n, back in ((hl, 1, False), (-hl, -1, True)):
        x = -hw + .16
        while x < hw - .1:
            h = (ap - .05) * (1 - (abs(x) + .05) / hw) - FL
            if h > .1:
                segs = [(0, h)]
                if not back and abs(x) < .5: segs = [(2.02, h)]
                if back and abs(x) < .45: segs = [(0, 1.0), (1.8, h)]
                if not back and .75 < abs(x) < 1.35: segs = [(0, .8), (1.55, h)]
                for a, b in segs:
                    if b - a > .05: m.box((x, FL + (a + b) / 2, z), (.146, b - a, .035), BROWN, var=.22)
            x += .15
    for s in (-1, 1): m.solid((s * 1.2, 1.4, hl), (1.4, 2.3, .1))
    m.solid((0, 1.4, -hl), (3.4, 2.4, .1)); m.solid((0, FL + 2.5, hl), (1.2, .9, .1))
    for x in (-1.05, 1.05): window(m, (x, FL + 1.17, hl + .02), .52, .72, 'z', WHITE, 'broken' if x > 0 else 'glass')
    window(m, (0, FL + 1.4, -hl - .02), .88, .8, '-z', WHITE, 'glass'); door(m, (0, FL, hl), 'z', RED, 0)
    m.box((0, FL + 2.75, hl + .04), (.9, .55, .02), CREAM)
    for s in (1, -1):
        R = np.stack([A(s * np.cos(an), -np.sin(an), 0), A(s * np.sin(an), np.cos(an), 0), A(0, 0, -s)], 1); sl = np.hypot(hw, ap) + .12; u, nr = R[:, 0], R[:, 1]
        for i in range(6): z = -hl - .25 + i * (L + 1.2) / 5; m.beam((0, ap, z), A(0, ap, z) + u * sl, .07, .13, DARK)
        y = 0
        while y < sl: m.box(A(0, ap, .35) + nr * .08 + u * (y + .09), (.176, .025, L + 1.35), DARK, WOOD, R); y += .18
        k = int(sl / .36) + 1       # overlapping shingles
        for i in range(k):
            for j in range(12):
                if m.rng.random() < .05: continue
                m.box(A(0, ap, -hl - .3 + (j + .5) * (L + 1.35) / 12) + nr * (.112 + .006 * (j % 2)) + u * min(i * .36 + .2, sl - .17), (.40, .016, (L + 1.35) / 12 - .008), (.10, .055, .045), FELT, R @ rot(z=1.8 + m.rng.normal(0, .7)), var=.3)
        m.solid(A(0, ap, .35) + nr * .08 + u * sl / 2, (sl, .1, L + 1.35), R)
        for z in (-hl - .34, hl + 1.05): m.beam(A(0, ap + .04, z), A(0, ap + .04, z) + u * sl, .035, .2, WHITE)
    m.beam((0, ap + .13, -hl - .36), (0, ap + .13, hl + 1.07), .24, .03, TAR, FELT)
    m.box((0, .12, hl + 1.08), (1.3, .06, .32), GREY); ramp(m, 1.4, hl + .9, FL + .03)
    m.push((0, FL, 0)); m.box((-1.05, .20, -1.2), (.85, .22, 1.9), GREY); m.box((-1.05, .37, -1.2), (.82, .14, 1.85), (.25, .24, .18), PLAIN, rot(y=3)); m.box((-1.0, .45, -.9), (.86, .04, 1.2), (.09, .11, .15), PLAIN, rot(y=-7)); m.solid((-1.05, .2, -1.2), (.9, .45, 1.9)); table(m, (.95, 0, -1.0)); candle(m, (.9, .755, -1.1)); m.box((.2, .012, .3), (1.2, .012, 1.8), (.08, .09, .12), PLAIN, rot(y=-6)); m.pop()
    m.save(D + name + '.glb')

def lodge():
    m = Model(7); W, L, H, FL = 9.6, 6.0, 2.6, .5; hw, hl = W / 2, L / 2; ap = 5.6; P = 2.0; ov = .5; af = np.arctan2(ap - 2.95, hl + P + .4)
    y = -.4          # field-stone base
    while y < FL - .02:
        for s, axn, ln in ((1, 'x', W), (-1, 'x', W), (1, 'z', L), (-1, 'z', L)):
            q = -ln / 2
            while q < ln / 2: w = m.rng.uniform(.25, .5); c = A(q + w / 2, y + .11, s * (hl + .02)) if axn == 'x' else A(s * (hw + .02), y + .11, q + w / 2); m.box(c, (w - .03, .2, .26) if axn == 'x' else (.26, .2, w - .03), CONC, STONE, rot(m.rng.normal(0, 3), m.rng.normal(0, 3), m.rng.normal(0, 3)), var=.3); q += w
        y += .22
    m.solid((0, FL - .15, P / 2), (W + .2, .32, L + P)); m.planks((-hw, FL, hl + P), X, -Z, W, L + P, GREY, bw=.19)
    for x in np.linspace(-hw + .2, hw - .2, 5): m.box((x, .05, hl + P - .2), (.3, .85, .3), CONC, STONE)
    wn = lambda c: (hw + c - .6, .85, hw + c + .6, 1.85); front = [wn(-3.4), wn(-1.75), wn(1.75), wn(3.4), (hw - .62, 0, hw + .62, 2.1)]
    logs = dict(bw=.2, th=.12); m.planks((-hw, FL, hl - .1), X, Y, W, H + .72, BROWN, front, **logs); m.planks((hw, FL, -hl + .1), -X, Y, W, H, BROWN, [wn(-2.4), wn(2.4)], **logs)
    m.planks((hw - .1, FL, hl), -Z, Y, L, H, BROWN, [(hl - .6, .85, hl + .6, 1.85)], **logs); m.planks((-hw + .1, FL, -hl), Z, Y, L, H, BROWN, [(hl - .6, .85, hl + .6, 1.85)], **logs)
    for x in (-hw, hw):
        for z in (-hl, hl): m.box((x, FL + H / 2, z), (.26, H, .26), DARK)
        m.solid((x, FL + H / 2, 0), (.2, H, L))
    m.solid((0, FL + H / 2, -hl), (W, H, .2))
    for s in (-1, 1): m.solid((s * (hw + .62) / 2, FL + H / 2, hl), (hw - .62, H, .2))
    m.solid((0, FL + 2.4, hl), (W, .5, .2))
    for i, c in enumerate((-3.4, -1.75, 1.75, 3.4)): window(m, (c, FL + 1.35, hl + .06), 1.2, 1.0, 'z', WHITE, ('boarded', 'broken', 'glass', 'boarded')[i])
    for c in (-2.4, 2.4): window(m, (c, FL + 1.35, -hl - .06), 1.2, 1.0, '-z', WHITE, 'glass')
    window(m, (hw + .06, FL + 1.35, 0), 1.2, 1.0, 'x', WHITE, 'broken'); window(m, (-hw - .06, FL + 1.35, 0), 1.2, 1.0, '-x', WHITE, 'boarded')
    door(m, (0, FL, hl + .03), 'z', GREEN, 0, 1.16, 2.05); an = np.arctan2(ap - FL - H, hl)
    for x, n in ((hw, 1), (-hw, -1)):
        y = H
        while y < ap - FL - .1: q = ap - FL - y - .08; zb, zf = -min(q / np.tan(an), hl), min(q / np.tan(af), hl); m.box((x, FL + y + .08, (zb + zf) / 2), (.05, .152, zf - zb), BROWN, var=.2); y += .16
    for s in (1, -1):       # roof slopes to front and back; the front one covers the porch
        an_ = af if s > 0 else an; run = hl + (P + .4 if s > 0 else ov); sl = run / np.cos(an_); u = A(0, -np.sin(an_), s * np.cos(an_)); nr = A(0, np.cos(an_), s * np.sin(an_)); R = np.stack([X * s, nr, u], 1) if s > 0 else np.stack([-X, nr, u], 1)
        for i in range(9): x = -hw - ov + .1 + i * (W + 2 * ov - .2) / 8; m.beam((x, ap, 0), A(x, ap, 0) + u * sl, .08, .15, DARK)
        for i in range(12):   # corrugated sheets, some rusted through
            x = -hw - ov + (i + .5) * (W + 2 * ov) / 12
            if (s, i) in ((1, 8), (-1, 3)): continue
            for j in range(4): m.box(A(x + (j - 1.5) * .22, ap, 0) + nr * (.10 + .012 * (j % 2)) + u * sl / 2, (.21, .012, sl), RUST if m.rng.random() < .4 else (.17, .16, .15), METAL, R @ rot(z=(14 if j % 2 else -14)))
        m.solid(A(0, ap, 0) + nr * .1 + u * sl / 2, (W + 2 * ov, .08, sl), R)
    m.box((0, ap + .13, 0), (W + 2 * ov, .05, .4), RUST, METAL)
    for x in np.linspace(-hw + .1, hw - .1, 5): h = ap - (hl + P - .15) * np.tan(af) - FL; m.box((x, FL + h / 2, hl + P - .15), (.17, h, .17), DARK); m.solid((x, FL + h / 2, hl + P - .15), (.2, h, .2))
    for s in (-1, 1):
        for y in (.5, .95): m.box((s * 2.95, FL + y, hl + P - .15), (3.6, .08, .06), GREY)
        for i in range(9): m.box((s * (1.3 + i * .41), FL + .5, hl + P - .15), (.06, .9, .04), GREY)
        m.solid((s * 2.95, FL + .5, hl + P - .15), (3.7, 1.05, .08))
    for i in range(3): m.box((0, FL * (3 - i) / 4 - .04, hl + P + .15 + i * .28), (1.8, .12, .3), CONC, STONE)
    ramp(m, 1.9, hl + P, FL + .02)
    y = 0                    # chimney
    while y < 6.3:
        for i in range(3): m.box((hw - 1.3 + (i - 1) * .27, y + .1, -hl - .38), (.26, .19, .6), CONC, STONE, rot(y=m.rng.normal(0, 3)), var=.3)
        y += .2
    m.solid((hw - 1.3, 3, -hl - .38), (.85, 6.4, .62)); m.push((0, FL, 0))
    for x in (-2.7, 2.7):
        table(m, (x, 0, .3), 90, 2.6)
        for z in (-.45, 1.05): m.box((x, .43, z), (2.5, .05, .28), GREY, R=rot(y=0 if x < 0 or z > 0 else 14)); [m.box((x + q, .21, z), (.06, .42, .22), GREY) for q in (-1, 1)]; m.solid((x, .22, z), (2.5, .45, .28))
        candle(m, (x + .4, .755, .3)); m.lathe([(0, 0), (.09, 0), (.13, .03), (.12, .035), (.08, .01), (0, .01)], WHITE, PLAIN, 12, (x - .6, .757, .35))
    m.push((-3.9, 0, -2.55)); [m.box(c, z_, GREY) for c, z_ in (((-.58, .95, 0), (.04, 1.9, .55)), ((.58, .95, 0), (.04, 1.9, .55)), ((0, 1.9, 0), (1.24, .05, .6)), ((0, .08, 0), (1.16, .05, .55)), ((0, .75, 0), (1.12, .03, .5)), ((0, 1.35, 0), (1.12, .03, .5)))]; m.box((0, .95, -.27), (1.16, 1.9, .03), DARK); m.solid((0, .95, -.05), (1.2, 1.9, .5))
    for i in range(5): m.lathe([(0, 0), (.05, 0), (.05, .13), (.035, .15), (.035, .17), (0, .17)], ((.30, .06, .04), (.12, .16, .10), (.35, .28, .12))[i % 3], PLAIN, 10, (-.42 + i * .17, .77 if i % 2 else 1.37, .05))
    m.box((.3, .20, 0), (.34, .2, .3), (.16, .12, .07), PLAIN, rot(y=12))
    for s in (-1, 1):
        d = m.door((s * .585, .1, .285), rot(), -s * 100, 0, (-s * .5, .85, 0), 'CUPBOARD'); d.box((-s * .29, .9, 0), (.575, 1.76, .025), GREEN); d.box((-s * .29, .9, .018), (.42, 1.45, .012), BROWN); d.box((-s * .52, .85, .03), (.02, .14, .03), IRON, METAL)
    m.pop()
    m.box((0, 1.0, -2.55), (3.4, .06, .6), DARK); m.box((0, .5, -2.3), (3.4, 1.0, .05), BROWN); m.solid((0, .5, -2.55), (3.4, 1.0, .6)); m.pop()
    m.save(D + 'lodge.glb')

def bridge():
    """Old concrete road bridge along Z, broken in the middle. Deck surface at y = 0."""
    m = Model(21); hw = 3.4; H = 13.0; gap = 4.3; rng = m.rng
    for s in (1, -1):
        L = H - gap; n = 12
        for i in range(8):      # slab made of strips so the broken end is ragged
            x = -hw + (i + .5) * 2 * hw / 8; e = gap + rng.uniform(-.7, .8); c = (H + e) / 2
            m.box((x, -.25, s * c), (2 * hw / 8 - .004, .5, H - e), CONC, STONE, rot(z=0), var=.06)
            for k in range(2): z = s * e; a = A(x + rng.uniform(-.3, .3), -.15 - k * .18, z + s * .2); b = a + A(rng.uniform(-.15, .15), rng.uniform(-.25, .05), -s * rng.uniform(.4, 1.0)); m.pipe(a, b, .012, RUST, k=5); m.pipe(b, b + A(rng.uniform(-.1, .1), -rng.uniform(.1, .5), -s * rng.uniform(.0, .3)), .012, RUST, k=5)
        m.solid((0, -.25, s * (H + gap) / 2), (2 * hw, .5, L))
        for x in (-hw * .62, 0, hw * .62): m.box((x, -.85, s * (H + gap + .6) / 2), (.45, .75, L - .6), CONC, STONE)
        for x in (-hw + .12, hw - .12):     # kerb and railing; the posts lean towards the hole
            m.box((x, .10, s * (H + gap + .4) / 2), (.34, .22, L - .4), CONC, STONE); prev = None
            for i in range(6):
                f = i / 5; z = s * (H - .4 - f * (L - 1.1)); lean = (f ** 3) * .55 * np.sign(x); b = A(x, .2, z); t = b + A(lean, .95 - abs(lean) * .4, -s * f ** 3 * .3); m.beam(b, t, .12, .12, CONC, STONE)
                if prev is not None:
                    for q in (.55, .95): m.pipe(prev[0] + (prev[1] - prev[0]) * q, b + (t - b) * q, .028, RUST)
                prev = (b, t)
            m.pipe(prev[0] + (prev[1] - prev[0]) * .95, prev[1] + A(np.sign(x) * .3, -.7, -s * 1.3), .028, RUST)
            m.solid((x, .6, s * (H + gap + .4) / 2), (.3, 1.2, L - .4))
        m.box((0, -4.6, s * 6.2), (2 * hw - .6, 7.2, 1.0), CONC, STONE, solid=True); m.box((0, -.95, s * 6.2), (2 * hw + .3, .5, 1.3), CONC, STONE); m.box((0, -7.6, s * 6.2), (2 * hw + .3, 1.6, 2.2), CONC, STONE, solid=True)
        m.box((0, -3.6, s * 11.6), (2 * hw + 1.0, 7, 2.4), CONC, STONE, solid=True)
    m.box((.3, -4.9, -.9), (2 * hw - .3, .5, 4.6), CONC, STONE, rot(x=44, z=7), solid=True); m.box((-1.6, -6.6, 2.4), (2.4, .5, 2.0), CONC, STONE, rot(x=-22, y=30, z=12), solid=True)
    for i in range(14): m.box((rng.uniform(-3.4, 3.4), -6.9 + rng.uniform(-.2, .3), rng.uniform(-4, 4)), rng.uniform(.3, 1.0, 3), CONC, STONE, rot(*rng.uniform(-40, 40, 3)))
    m.save(D + 'bridge.glb')

def things():
    m = Model(3)       # fire pit with log benches
    for i in range(13): a = i / 13 * 2 * np.pi; m.box((np.cos(a) * .85, .1, np.sin(a) * .85), (.34, .32, .26), CONC, STONE, rot(*m.rng.uniform(-14, 14, 2), 0) @ rot(y=-np.degrees(a) + 90), var=.35)
    m.lathe([(0, .07), (.75, .04), (.8, -.1)], (.03, .028, .026), STONE, 16)
    for i in range(6): a = i * 1.1; m.pipe((np.cos(a) * .55, .08, np.sin(a) * .55), (np.cos(a) * -.12, .42, np.sin(a) * -.12), .055, (.035, .03, .028), WOOD, 7)
    for i in range(5):
        a = i / 5 * 2 * np.pi + .3; c = A(np.cos(a), 0, np.sin(a)) * 2.7; t = A(-np.sin(a), 0, np.cos(a)); m.pipe(c - t * .95 + Y * .3, c + t * .95 + Y * .3, .21, BROWN, WOOD, 10, .19); m.beam(c - t * .6 - Y * .1, c - t * .6 + Y * .18, .2, .3, DARK); m.beam(c + t * .6 - Y * .1, c + t * .6 + Y * .18, .2, .3, DARK); m.solid(c + Y * .22, (1.9, .5, .4), np.stack([t, Y, np.cross(t, Y)], 1))
    m.save(D + 'firepit.glb')
    m = Model(4)       # gate over the camp entrance
    for x in (-2.9, 2.9): m.pipe((x, -.5, 0), (x, 4.1, 0), .15, DARK, WOOD, 10, .12); m.beam((x, 2.8, 0), (x * .68, 3.75, 0), .1, .1, DARK); m.solid((x, 1.8, 0), (.3, 4, .3))
    m.pipe((-3.5, 3.85, 0), (3.5, 3.80, 0), .12, DARK, WOOD, 10); m.push((.15, 3.05, 0), rot(z=-4))
    for i in range(4): m.box((m.rng.uniform(-.05, .05), .36 - i * .23, .05), (3.7, .22, .045), GREY, var=.2)
    m.pop(); m.pipe((-1.5, 3.4, .04), (-1.5, 3.85, 0), .01, IRON); m.pipe((1.7, 3.25, .04), (1.7, 3.85, 0), .01, IRON); m.save(D + 'gate.glb')
    m = Model(5)       # latrine
    for x in (-.6, .6):
        for z in (-.6, .6): m.box((x, 1.05, z), (.08, 2.3, .08), DARK)
    m.planks((-.6, 0, -.6), Y, X, 2.25, 1.2, GREY, bw=.12); m.planks((-.6, 0, .6), Y, -Z, 2.2, 1.2, GREY, bw=.12); m.planks((.6, 0, -.6), Y, Z, 2.2, 1.2, GREY, bw=.12, miss=.05); m.box((0, 2.32, 0), (1.6, .05, 1.7), RUST, METAL, rot(x=7)); d = m.door((-.52, 0, .62), np.eye(3), 100, 1, (.92, 1.0, 0)); [d.box((.09 + i * .172, 1.05, 0), (.164, 1.98, .03), BROWN) for i in range(6)]; d.box((.52, .5, .025), (1.0, .12, .03), BROWN); d.box((.52, 1.5, .025), (1.0, .12, .03), BROWN); d.box((.93, 1.0, .05), (.03, .16, .05), IRON, METAL); d.solid((.52, 1.05, 0), (1.04, 2.0, .05)); m.box((0, .42, -.3), (1.15, .05, .6), GREY); [m.solid(c, z_) for c, z_ in (((-.62, 1.1, 0), (.06, 2.3, 1.3)), ((.62, 1.1, 0), (.06, 2.3, 1.3)), ((0, 1.1, -.62), (1.3, 2.3, .06)), ((0, .2, -.3), (1.2, .45, .6)))]; m.save(D + 'latrine.glb')
    m = Model(6)       # hand pump on a concrete slab
    m.box((0, .06, 0), (1.5, .3, 1.5), CONC, STONE); m.lathe([(.13, .2), (.13, .28), (.075, .3), (.075, 1.05), (.11, 1.07), (.11, 1.2), (.03, 1.28), (0, 1.3)], (.06, .12, .08), METAL, 14); m.pipe((0, .92, 0), (0, .86, .34), .035, (.06, .12, .08)); m.pipe((0, .86, .34), (0, .72, .36), .033, (.06, .12, .08)); m.pipe((0, 1.18, -.02), (0, 1.42, -.12), .015, RUST); m.pipe((0, 1.42, -.12), (0, .85, -.62), .016, RUST); m.lathe([(0, 0), (.13, 0), (.16, .28), (.15, .28), (.12, .02), (0, .02)], RUST, METAL, 14, (.02, .21, .42)); m.solid((0, .7, 0), (.4, 1.4, .8)); m.save(D + 'pump.glb')
    m = Model(8)       # picnic table
    for i in range(5): m.box((-.34 + i * .17, .76, 0), (.16, .045, 1.9), GREY, R=rot(z=m.rng.normal(0, .8)))
    for x in (-.78, .78): [m.box((x + q, .45, 0), (.13, .045, 1.9), GREY) for q in (-.07, .07)]
    for z in (-.7, .7): m.box((0, .42, z), (1.75, .1, .06), GREY); [m.beam((s * .65, 0, z + .05), (s * .28, .74, z + .05), .06, .1, GREY) for s in (-1, 1)]
    m.solid((0, .4, 0), (1.7, .8, 1.9)); m.save(D + 'picnic.glb')
    m = Model(9)       # power pole beside the road (wire is added by the game)
    m.pipe((0, -.6, 0), (.10, 7.2, .05), .14, (.10, .08, .065), WOOD, 9, .10); m.box((.09, 6.7, .05), (1.7, .11, .10), (.10, .08, .065), R=rot(z=3)); [m.lathe([(0, 0), (.035, 0), (.05, .06), (.03, .11), (0, .13)], (.30, .32, .28), PLAIN, 8, (x, 6.77 + x * .05, .05)) for x in (-.7, .75)]; m.solid((0, 2.5, 0), (.28, 6, .28)); m.save(D + 'pole.glb')
    m = Model(10)      # road barrier with a round plate
    for x in (-2.6, 2.6): m.box((x, .5, 0), (.12, 1.3, .12), GREY); m.beam((x, .05, -.6), (x, .7, 0), .1, .1, GREY)
    for i in range(11): m.box((-2.75 + i * .55, .98, .07), (.548, .24, .035), RED if i % 2 else WHITE); m.box((-2.75 + i * .55, .45, .07), (.548, .18, .035), WHITE if i % 2 else RED)
    m.lathe([(0, 0), (.40, 0), (.40, .015), (0, .015)], RED, METAL, 24, (0, 1.25, .12), rot(x=90)); m.box((0, 1.25, .145), (.58, .13, .012), WHITE, METAL); m.box((0, .7, .05), (.08, 1.2, .06), GREY); m.solid((0, .65, 0), (6, 1.4, .3)); m.save(D + 'barrier.glb')
    m = Model(11)      # backpack and jacket: what is left of Derek
    m.box((0, .24, 0), (.36, .46, .20), (.09, .11, .05), PLAIN, rot(x=-9)); m.box((0, .16, .13), (.26, .22, .09), (.075, .09, .045), PLAIN, rot(x=-9)); m.box((0, .47, .0), (.38, .09, .25), (.11, .09, .05), PLAIN, rot(x=4)); m.pipe((-.22, .54, -.02), (.22, .54, -.02), .075, (.12, .05, .04), PLAIN, 12); [m.box((x, .30, .115), (.03, .40, .015), (.16, .10, .05), PLAIN, rot(x=-9)) for x in (-.1, .1)]; m.save(D + 'backpack.glb')
    m = Model(12); J = (.19, .035, .03)
    m.box((0, .05, 0), (.52, .07, .62), J, PLAIN, rot(z=4, y=8)); m.box((.05, .10, -.05), (.40, .06, .45), J, PLAIN, rot(z=-7, y=-12)); m.beam((-.22, .06, -.2), (-.62, .04, .12), .15, .07, J, PLAIN); m.beam((.22, .07, -.22), (.50, .04, -.58), .15, .07, J, PLAIN); m.box((0, .11, -.33), (.32, .08, .16), (.12, .02, .02), PLAIN, rot(x=12)); m.lathe([(0, .013), (.55, .008), (.75, .004)], (.045, .004, .004), PLAIN, 18, (.2, 0, .2)); m.save(D + 'jacket.glb')
hut('hut_brown', BROWN, 1); hut('hut_green', GREEN, 2, win=('boarded', 'glass'), mess=-2); hut('hut_ruin', GREY, 5, True, ('broken', 'broken'), 4); aframe('aframe', 11); lodge(); bridge(); things()

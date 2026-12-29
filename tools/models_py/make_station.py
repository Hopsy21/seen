"""Radio station, loudspeaker, locker, chest and everything that can be picked up.   python3 make_station.py out_dir"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
D = sys.argv[1] + '/'; Y = A(0, 1, 0)
PLA, BASE, DARK, GREY, STEEL, IRON, RUST, WHITE, RED, GREEN, BLK = (.40, .38, .32), (.17, .165, .155), (.085, .055, .038), (.22, .20, .175), (.13, .16, .15), (.07, .07, .07), (.20, .085, .04), (.50, .48, .43), (.30, .04, .03), (.10, .15, .11), (.015, .015, .015)

def station():
    """7 x 5 m, front is +Z, floor at .12; the mast stands on the left"""
    m = Model(31); W, L, H, FL = 7.0, 5.0, 2.75, .12; hw, hl = W / 2, L / 2; X, Z = A(1, 0, 0), A(0, 0, 1)
    m.box((0, -.2, 0), (W + .5, .62, L + .5), BASE, STONE); m.solid((0, FL - .25, 0), (W + .5, .5, L + .5)); m.box((-1.2, 0, hl + .65), (1.8, .14, .9), BASE, STONE); m.solid((-1.2, -.04, hl + .75), (1.9, .1, 1.2), rot(x=6))
    k = dict(bw=.34, th=.2, kind=STONE); u0 = hw - 1.2
    m.planks((-hw, FL, hl - .2), X, Y, W, H, PLA, [(u0 - .47, 0, u0 + .47, 2.06), (hw + .6, .95, hw + 2.6, 1.95)], **k); m.planks((hw, FL, -hl + .2), -X, Y, W, H, PLA, [(1.0, 1.35, 2.4, 1.95)], **k)
    m.planks((hw - .2, FL, hl), -Z, Y, L, H, PLA, [], **k); m.planks((-hw + .2, FL, -hl), Z, Y, L, H, PLA, [(1.7, 1.2, 3.2, 1.95)], **k)
    for s in (-1, 1):
        m.solid((s * (hw - .1), 1.5, 0), (.2, H, L)); m.box((0, FL + .22, s * (hl + .01)), (W + .05, .44, .03), BASE, STONE) if s < 0 else [m.box(((a + b) / 2, FL + .22, hl + .01), (b - a, .44, .03), BASE, STONE) for a, b in ((-hw, -1.75), (-.65, hw))]
    m.solid((0, 1.5, -hl + .1), (W, H, .2)); m.solid(((-hw - 1.67) / 2, 1.5, hl - .1), (hw - 1.67, H, .2)); m.solid(((hw - .73) / 2, 1.5, hl - .1), (hw + .73, H, .2)); m.solid((-1.2, 2.5, hl - .1), (1, .62, .2))
    m.box((0, FL + H + .09, .15), (W + .7, .2, L + 1.0), BASE, STONE); m.solid((0, FL + H + .09, .15), (W + .7, .2, L + 1.0)); m.box((0, FL + H + .2, .15), (W + .5, .04, L + .8), (.05, .05, .05), FELT); m.box((0, FL + H + .10, hl + .67), (W + .72, .22, .03), GREEN, METAL)
    def win(c, w, h, R):      # steel frame, bars
        m.push(c, R); [m.box((x, 0, .03), (.05, h, .09), GREEN, METAL) for x in (-w / 2, 0, w / 2)]; [m.box((0, y, .03), (w, .05, .09), GREEN, METAL) for y in (-h / 2, h / 2)]; m.box((0, 0, 0), (w, h, .006), (.4, .45, .42), GLASS, glass=True); [m.pipe((-w / 2 + (i + .5) * w / 7, -h / 2, .08), (-w / 2 + (i + .5) * w / 7, h / 2, .08), .009, RUST, k=5) for i in range(7)]; m.pop()
    win((1.6, FL + 1.45, hl - .1), 2.0, 1.0, np.eye(3)); win((hw - 1.7, FL + 1.65, -hl + .1), 1.4, .6, rot(y=180)); win((-hw + .1, FL + 1.575, -.05), 1.5, .75, rot(y=-90))
    for x in (-1.70, -.70): m.box((x, FL + 1.03, hl - .08), (.07, 2.06, .24), GREEN, METAL)
    m.box((-1.2, FL + 2.09, hl - .08), (1.07, .07, .24), GREEN, METAL); d = m.door((-1.66, FL, hl - .02), np.eye(3), 105, 0, (.80, 1.0, 0)); d.box((.46, 1.02, 0), (.915, 2.03, .05), GREEN, METAL); [d.box((.46, y, .03), (.72, .62, .012), (.08, .12, .09), METAL) for y in (.5, 1.45)]; d.box((.80, 1.0, .05), (.13, .025, .03), IRON, METAL); d.box((.80, .92, .035), (.05, .16, .012), IRON, METAL); d.box((.80, 1.0, -.05), (.13, .025, .03), IRON, METAL); d.solid((.46, 1.02, 0), (.92, 2.04, .06))
    m.box((-1.2, FL + 2.35, hl + .02), (2.3, .34, .03), WHITE, METAL)
    # floor tiles and lamps
    for i in range(7):
        for j in range(5): m.box((-3 + i, FL + .004, -2 + j), (.985, .012, .985), (.16, .15, .12) if (i + j) % 2 else (.24, .22, .18), PLAIN, var=.2)
    for x in (-1.6, 1.6): m.box((x, FL + H - .05, 0), (.16, .07, 1.3), WHITE, METAL); m.pipe((x, FL + H - .10, -.55), (x, FL + H - .10, .55), .022, (.55, .55, .5), PLAIN)
    m.push((1.3, FL, -1.93))          # transmitter desk along the back wall
    m.box((0, .74, .05), (2.9, .05, .8), DARK); m.solid((0, .38, .05), (2.9, .78, .75)); [m.box((x, .36, .05), (.45, .72, .72), GREY) for x in (-1.2, 1.2)]; [m.box((x, y, .42), (.38, .20, .015), DARK) for x in (-1.2, 1.2) for y in (.14, .37, .60)]
    m.box((-.55, 1.12, -.12), (.95, .70, .38), STEEL, METAL); m.box((.55, 1.02, -.12), (.95, .50, .38), GREEN, METAL)
    for i in range(3): m.box((-.85 + i * .3, 1.32, .075), (.24, .15, .012), (.45, .42, .28), PLAIN); m.pipe((-.85 + i * .3, 1.27, .085), (-.80 + i * .3, 1.36, .085), .004, BLK, k=5)
    for i in range(8): m.lathe([(0, 0), (.032, 0), (.028, .03), (0, .03)], BLK, PLAIN, 12, (-.92 + (i % 4) * .245, 1.10 - (i // 4) * .14, .07), rot(x=90))
    m.box((.55, 1.13, .075), (.75, .11, .012), (.48, .40, .20), PLAIN); m.pipe((.38, 1.08, .085), (.38, 1.18, .085), .004, RED, k=5); m.lathe([(0, 0), (.06, 0), (.055, .035), (0, .035)], BLK, PLAIN, 18, (.30, .92, .07), rot(x=90)); m.lathe([(0, 0), (.09, 0), (.09, .01), (0, .01)], (.08, .07, .05), PLAIN, 18, (.75, .92, .07), rot(x=90))
    m.lathe([(0, 0), (.07, 0), (.06, .025), (0, .03)], IRON, METAL, 14, (0, .765, .30)); m.pipe((0, .78, .30), (.02, .98, .28), .008, IRON); m.pipe((.02, .96, .27), (.03, 1.03, .35), .033, BLK, METAL, 12, .028)
    m.box((-.95, .775, .28), (.30, .012, .22), WHITE, PLAIN, rot(y=9)); m.box((1.15, .80, .15), (.26, .07, .20), RED, PLAIN, rot(y=-14)); m.pop()
    m.push((1.2, FL, -.95), rot(y=25)); m.box((0, .46, 0), (.42, .04, .42), DARK); m.box((0, .78, .20), (.42, .34, .03), DARK); [m.box((x, .23, z), (.04, .46, .04), IRON, METAL) for x in (-.18, .18) for z in (-.18, .18)]; m.solid((0, .4, 0), (.4, .8, .4)); m.pop()
    # work bench with the battery charger, front right corner
    m.push((2.75, FL, 1.70)); m.box((0, .80, 0), (1.0, .06, .75), GREY); [m.box((x, .4, z), (.07, .8, .07), GREY) for x in (-.44, .44) for z in (-.3, .3)]; m.box((0, .25, 0), (.9, .03, .65), GREY); m.solid((0, .42, 0), (1.0, .84, .75))
    m.box((.27, .97, .12), (.34, .28, .28), RED, METAL); m.box((.10, 1.01, .12), (.012, .10, .13), WHITE, PLAIN); m.pipe((.10, .92, .05), (-.12, .86, -.06), .008, RED, PLAIN, 6); m.pipe((.10, .92, .18), (-.12, .86, .10), .008, BLK, PLAIN, 6); m.pop()
    # fuse box with the main switch on the right wall
    m.push((hw - .2, FL + 1.45, .15), rot(y=-90)); m.box((0, 0, .08), (.62, .80, .16), STEEL, METAL); m.box((0, .2, .165), (.48, .26, .012), BLK, PLAIN); [m.lathe([(0, 0), (.035, 0), (.03, .04), (0, .045)], WHITE, PLAIN, 10, (-.16 + i * .16, .2, .17), rot(x=90)) for i in (0, 2)]; m.lathe([(.028, 0), (.036, 0), (.036, .012), (.028, .012)], IRON, METAL, 12, (0, .2, .17), rot(x=90)); m.box((.18, -.12, .17), (.06, .06, .02), RED, PLAIN)
    m.box((0, -.18, .175), (.09, .28, .03), IRON, METAL); d = m.door((0, -.18, .19), np.eye(3), 100, 0, (0, .1, .08), 'POWER', 'x'); d.push((0, 0, 0), rot(x=-50 + 90)); d.box((0, .10, 0), (.03, .20, .025), IRON, METAL); d.pipe((-.06, .20, 0), (.06, .20, 0), .02, RED, PLAIN, 10); d.pop()
    [m.pipe((x, .4, .06), (x, H - 1.45, .06), .014, IRON) for x in (-.15, 0, .15)]; m.pop()
    # steel cabinet, back left
    m.push((-2.55, FL, -2.02)); [m.box(c, z_, STEEL, METAL) for c, z_ in (((-.52, .95, 0), (.03, 1.9, .5)), ((.52, .95, 0), (.03, 1.9, .5)), ((0, 1.9, 0), (1.07, .03, .5)), ((0, .06, 0), (1.04, .03, .5)), ((0, .95, -.24), (1.04, 1.9, .02)), ((0, .7, 0), (1.02, .02, .46)), ((0, 1.25, 0), (1.02, .02, .46)))]; m.solid((0, .95, -.04), (1.07, 1.9, .42))
    for i in range(4): m.box((-.36 + i * .11, 1.38 if i % 2 else 1.36, 0), (.08, .24, .28), ((.12, .05, .04), (.05, .08, .12), (.20, .17, .08))[i % 3], PLAIN)
    for s in (-1, 1): d = m.door((s * .515, .08, .255), np.eye(3), -s * 105, 0, (-s * .45, .9, 0), 'CABINET'); d.box((-s * .255, .90, 0), (.50, 1.78, .02), STEEL, METAL); [d.box((-s * .255, 1.55 + i * .04, .013), (.26, .012, .008), BLK, PLAIN) for i in range(4)]; d.box((-s * .46, .9, .025), (.02, .12, .03), IRON, METAL)
    m.pop()
    # siren and horns on the roof
    top = FL + H + .2; m.pipe((1.4, top, .6), (1.4, top + 1.0, .6), .05, IRON);      # the siren itself is siren.glb
    # lattice mast with guy wires
    m.push((-5.4, 0, -.8)); HT = 24.0; m.box((0, 0, 0), (1.5, .5, 1.5), BASE, STONE); m.solid((0, 5, 0), (.8, 10, .8)); n = 16; q = lambda i: .36 * (1 - .55 * i / n); cs = ((1, 1), (-1, 1), (-1, -1), (1, -1))
    for i in range(n):
        y0, y1, a0, a1 = .2 + i * HT / n, .2 + (i + 1) * HT / n, q(i), q(i + 1); col = RED if (i // 3) % 2 else WHITE
        for j in range(4): c0, c1 = cs[j], cs[(j + 1) % 4]; m.beam((c0[0] * a0, y0, c0[1] * a0), (c0[0] * a1, y1, c0[1] * a1), .05, .05, col, METAL); m.beam((c0[0] * a0, y0, c0[1] * a0), (c1[0] * a1, y1, c1[1] * a1), .025, .025, col, METAL); m.beam((c0[0] * a1, y1, c0[1] * a1), (c1[0] * a1, y1, c1[1] * a1), .025, .025, col, METAL)
    m.pipe((0, HT, 0), (0, HT + 3.2, 0), .025, IRON); [m.pipe((-.7, HT + y, 0), (.7, HT + y, 0), .015, IRON) for y in (.7, 1.5, 2.3)]
    for a in (100, 220, 340):
        for h in (12, 22): m.pipe((0, h, 0), (np.cos(np.radians(a)) * 6, 0, np.sin(np.radians(a)) * 6), .010, IRON, k=4)
    m.pop(); m.save(D + 'station.glb')

def siren():      # torn off later; the thing in make_siren.py wears it as a head
    m = Model(32); k = 4.0; HORN = (.27, .25, .20)
    m.lathe([(.05, 0), (.34, .02), (.36, .10), (.16, .16), (.16, .40), (.36, .46), (.34, .54), (.05, .60), (0, .62)], RED, METAL, 22); [m.box((.17 * np.cos(q), .28, .17 * np.sin(q)), (.02, .24, .05), BLK, PLAIN, rot(y=-np.degrees(q))) for q in np.arange(10) * np.pi / 5]; m.pipe((0, .6, 0), (0, .94, 0), .05, IRON)
    for s, z, y, yaw in ((1, 1.0, .94, 62), (-1, .86, .80, -48)):
        m.push((s * .08, y, .04), rot(y=yaw) @ rot(x=90 - 7 * s)); R = np.eye(3) * k * z; m.lathe([(0, -.11), (.036, -.11), (.036, -.02), (.018, 0), (.024, .06), (.042, .125), (.078, .18), (.125, .215), (.131, .218), (.120, .213), (.072, .172), (.036, .118), (.018, .055), (0, .05)], HORN, METAL, 24, R=R); m.lathe([(.129, .212), (.135, .216), (.131, .222), (.126, .219)], RUST, METAL, 24, R=R); m.pop()
    m.save(D + 'siren.glb')

def horn(m, p, yaw): m.push(p, rot(y=yaw)); m.lathe([(.04, 0), (.05, .12), (.09, .28), (.22, .45), (.235, .45), (.10, .27), (.05, .10)], (.30, .31, .29), METAL, 18, R=rot(x=82)); m.lathe([(0, -.12), (.07, -.12), (.07, .02), (0, .02)], (.12, .12, .12), METAL, 12, R=rot(x=82)); m.pop()
def small():
    m = Model(40); m.pipe((0, -.5, 0), (.05, 5.6, 0), .10, (.10, .08, .065), WOOD, 9, .08); [horn(m, (.05, 5.2, 0), y) for y in (0, 120, 240)]; m.box((0, 1.5, .12), (.24, .34, .12), STEEL, METAL); m.pipe((0, 1.65, .1), (.05, 5.1, .08), .012, BLK, k=5); m.solid((0, 2.5, 0), (.24, 5.5, .24)); m.save(D + 'speaker.glb')
    m = Model(41)      # locker to hide in, open space inside
    for c, z_ in (((-.42, 1.0, 0), (.03, 2.0, .62)), ((.42, 1.0, 0), (.03, 2.0, .62)), ((0, 2.0, 0), (.87, .03, .62)), ((0, .05, 0), (.84, .04, .6)), ((0, 1.0, -.30), (.84, 2.0, .02)), ((0, 1.0, .305), (.82, 1.92, .022))): m.box(c, z_, STEEL, METAL)
    for i in range(6): m.box((0, 1.45 + i * .06, .32), (.55, .022, .012), BLK, PLAIN); m.box((0, .30 + i * .05, .32), (.55, .018, .012), BLK, PLAIN)
    m.box((.33, 1.05, .335), (.03, .16, .03), IRON, METAL); m.box((-.12, 1.88, .32), (.22, .07, .008), WHITE, PLAIN); m.solid((0, 1.0, 0), (.87, 2.0, .62)); m.save(D + 'locker.glb')
    m = Model(42)      # chest with a lid
    for z in (-.25, .25): [m.box((0, .08 + i * .13, z), (.95, .125, .03), GREY) for i in range(3)]
    for x in (-.46, .46): [m.box((x, .08 + i * .13, 0), (.03, .125, .48), GREY) for i in range(3)]; m.box((x * .8, .21, .272), (.06, .40, .012), IRON, METAL)
    m.box((0, .03, 0), (.92, .03, .48), DARK); m.solid((0, .2, 0), (.95, .42, .53)); d = m.door((0, .415, -.26), np.eye(3), 98, 0, (0, .02, .50), 'CHEST', 'x'); [d.box((0, .02, .065 + i * .13), (.99, .035, .125), GREY) for i in range(4)]; [d.box((x, .042, .26), (.06, .012, .54), IRON, METAL) for x in (-.37, .37)]; d.box((0, -.02, .535), (.10, .12, .02), IRON, METAL); m.save(D + 'chest.glb')
    m = Model(43); m.box((0, .10, 0), (.19, .19, .27), BLK, PLAIN); m.box((0, .205, 0), (.195, .025, .275), (.10, .10, .11), PLAIN); m.box((.097, .10, 0), (.004, .10, .18), RED, PLAIN); [m.lathe([(0, 0), (.016, 0), (.014, .03), (0, .03)], (.40, .38, .34), METAL, 10, (.04, .215, z)) for z in (-.09, .09)]; [m.lathe([(0, 0), (.018, 0), (.018, .012), (0, .012)], (.45, .38, .1), PLAIN, 10, (-.05, .215, -.10 + i * .04)) for i in range(6)]; m.save(D + 'battery.glb')
    m = Model(44); P = [A(-.10 + .08 * np.cos(a), .43 + .08 * np.sin(a)) for a in np.radians(np.arange(180, 361, 20))] + [A(.06 + .046 * np.cos(a), .60 + .046 * np.sin(a)) for a in np.radians(np.arange(-20, 75, 20))] + [A(-.10 + .06 * np.cos(a), .65 + .06 * np.sin(a)) for a in np.radians(np.arange(75, 181, 20))]      # fan belt, in the engine's coordinates
    [m.beam((p[0] + .04, p[1] - .52, 0), (q[0] + .04, q[1] - .52, 0), .016, .012, BLK, PLAIN) for p, q in zip(P, P[1:] + P[:1])]; m.save(D + 'belt.glb')
    m = Model(45)      # four spark plugs in a row
    for i in range(4): m.push((0, 0, .135 - i * .09), rot(z=62)); m.lathe([(0, 0), (.010, 0), (.010, .03), (.017, .032), (.017, .05), (.010, .052), (.009, .09), (.004, .092), (.004, .11), (0, .11)], (.55, .53, .48), PLAIN, 10); m.lathe([(.011, .002), (.011, .03)], IRON, METAL, 8); m.lathe([(.0175, .033), (.0175, .049)], (.35, .33, .30), METAL, 6); m.pop()
    m.save(D + 'plugs.glb')
    m = Model(46); m.pipe((-.07, .03, 0), (.07, .03, 0), .024, WHITE, PLAIN, 12); [m.pipe((s * .055, .03, 0), (s * .085, .03, 0), .027, (.36, .24, .10), METAL, 12) for s in (-1, 1)]; m.save(D + 'fuse.glb')
    m = Model(47); K = (.40, .30, .12); a = np.linspace(0, 2 * np.pi, 15); [m.pipe((np.cos(p) * .035 - .08, .012, np.sin(p) * .035), (np.cos(q) * .035 - .08, .012, np.sin(q) * .035), .008, K, k=6) for p, q in zip(a, a[1:])]; m.pipe((-.045, .012, 0), (.09, .012, 0), .008, K); m.box((.075, .012, .02), (.012, .012, .03), K, METAL); m.box((.05, .012, .017), (.012, .012, .024), K, METAL); m.box((-.15, .01, .03), (.09, .012, .05), RED, PLAIN, rot(y=20)); m.save(D + 'key.glb')
    m = Model(48); m.pipe((-.33, .02, 0), (.30, .02, 0), .014, RED, METAL, 6); m.pipe((.30, .02, 0), (.37, .05, .05), .013, RED, METAL, 6); m.box((.385, .055, .075), (.03, .010, .06), IRON, METAL, rot(y=20)); m.box((-.36, .02, 0), (.07, .010, .032), IRON, METAL); m.save(D + 'crowbar.glb')
    m = Model(49); m.box((0, .07, 0), (.30, .14, .20), WHITE, PLAIN); [m.box((0, .142, 0), z_, RED, PLAIN) for z_ in ((.12, .006, .035), (.035, .0065, .12))]; [m.box((0, .07, .101), z_, RED, PLAIN) for z_ in ((.09, .028, .006), (.028, .09, .0065))]; m.pipe((-.05, .155, 0), (.05, .155, 0), .008, IRON); m.save(D + 'medkit.glb')
    m = Model(50); m.box((0, .035, 0), (.13, .07, .09), (.26, .17, .06), PLAIN); [(m.pipe((.09 + i * .035, .018, -.03 + .02 * i), (.09 + i * .035, .018, .035 + .02 * i), .011, RED, PLAIN, 9), m.pipe((.09 + i * .035, .018, .035 + .02 * i), (.09 + i * .035, .018, .05 + .02 * i), .0115, (.42, .32, .12), METAL, 9)) for i in range(2)]; m.save(D + 'shells.glb')
    m = Model(51); W_ = (.075, .035, .018); GUN = (.055, .055, .06)      # double-barrelled shotgun, muzzle towards -Z
    for x in (-.0145, .0145): m.pipe((x, .02, -.05), (x, .02, -.76), .0145, GUN, METAL, 12, .0125); m.lathe([(0, 0), (.0095, 0)], BLK, PLAIN, 10, (x, .02, -.7605), rot(x=-90))
    m.box((0, .034, -.40), (.007, .005, .70), GUN, METAL); m.box((0, .007, 0), (.042, .062, .13), (.15, .14, .13), METAL); m.box((0, -.012, -.21), (.044, .036, .27), W_, WOOD); m.beam((0, .0, .05), (0, -.045, .20), .034, .045, W_); m.beam((0, -.04, .18), (0, -.085, .44), .038, .105, W_); m.box((0, -.088, .443), (.040, .118, .014), BLK, PLAIN, rot(x=-10)); [m.box((0, -.032, .0 + z), (.006, .024, .006), GUN, METAL, rot(x=15)) for z in (0, .028)]
    a = np.linspace(np.pi, 2 * np.pi, 8); [m.pipe((0, -.028 + .03 * np.sin(p), .015 + .045 * np.cos(p)), (0, -.028 + .03 * np.sin(q), .015 + .045 * np.cos(q)), .004, GUN, k=5) for p, q in zip(a, a[1:])]; [m.box((x, .044, .045), (.008, .022, .010), GUN, METAL, rot(x=-25)) for x in (-.012, .012)]; m.save(D + 'shotgun.glb')
    m = Model(52)      # scrap heap in the quarry
    for i in range(9):
        a = i * 2.4; R = rot(*m.rng.uniform(-22, 22, 2)); m.lathe([(.17, -.085), (.27, -.088), (.297, 0), (.27, .088), (.17, .085)], (.02, .02, .02), PLAIN, 20, (np.cos(a) * (.5 + i * .09), .09 + (i % 3) * .14, np.sin(a) * (.5 + i * .09)), R)
    for i in range(9): m.box((m.rng.uniform(-1.4, 1.4), m.rng.uniform(.05, .4), m.rng.uniform(-1.4, 1.4)), m.rng.uniform(.05, .9, 3) * A(1, .25, 1), RUST, METAL, rot(*m.rng.uniform(-40, 40, 3)))
    m.solid((0, .15, 0), (1.8, .5, 1.8)); m.save(D + 'scrap.glb')
station(); siren(); small()

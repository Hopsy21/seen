"""logo.png: claw-scratched word with glowing eyes in the two Es.  With a face render as argument also icon.png."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import numpy as np, random, sys, os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'); K = 2
def word(size, W, H, cy, drip=1.0, seed=8):
    random.seed(seed); np.random.seed(seed); f = ImageFont.truetype(R + '/fonts/Creepster-Regular.ttf', size); m = Image.new('L', (W, H), 0); d = ImageDraw.Draw(m)
    b = d.textbbox((0, 0), 'SEEN', font=f); x0 = (W - (b[2] - b[0])) // 2 - b[0]; h = b[3] - b[1]; d.text((x0, cy - h / 2 - b[1]), 'SEEN', font=f, fill=255); a = np.array(m); base = cy + h * .33
    for _ in range(60):      # blood runs down from the bottom edge of the letters
        x = random.randrange(x0 + size // 12, W - x0 - size // 12); col = np.nonzero(a[:, x])[0]
        if len(col) == 0 or col[-1] < base: continue
        w = random.uniform(.006, .017) * size; l = random.uniform(.04, .30) * size * drip * random.random() ** .5; y = col[-1] - w * 2.5
        d.polygon([(x - w * 1.5, y), (x - w * .6, y + l * .4), (x - w * .45, y + l), (x + w * .45, y + l), (x + w * .6, y + l * .4), (x + w * 1.5, y)], fill=255); d.ellipse([x - w * .9, y + l - w, x + w * .9, y + l + w * 1.5], fill=255)
    sc = Image.new('L', (W, H), 0); s = ImageDraw.Draw(sc)
    for i in range(4):
        cx = W * .40 + (i - 1) * size * .20; p, q = [], []
        for t in np.linspace(0, 1, 30): xx = cx + size * (.50 * t - .12) + np.sin(t * 5 + i) * size * .012; yy = cy + size * (t - .5) * (.98 - .12 * abs(i - 1.4)); w = size * .012 * np.sin(np.pi * t) ** .6 * random.uniform(.7, 1.3); p.append((xx - w, yy)); q.append((xx + w, yy))
        s.polygon(p + q[::-1], fill=255)
    m = ImageChops.subtract(m, sc); a = np.array(m) / 255.; up = lambda k: np.array(Image.fromarray((np.random.rand(H // k + 1, W // k + 1) * 255).astype('uint8')).resize((W, H), Image.BICUBIC)) / 255.
    e = np.array(m.filter(ImageFilter.GaussianBlur(size * .03))) / 255.; g = np.interp(np.arange(H), [cy - h / 2, cy + h / 2, cy + h * .9], [1.0, .55, .38])[:, None]; t = (.15 + .85 * e ** 2) * g * (.62 + .35 * up(40) + .25 * up(9))
    hi = np.array(ImageChops.subtract(m, ImageChops.offset(m, int(size * .005), int(size * .009))).filter(ImageFilter.GaussianBlur(size * .004))) / 255.
    rgb = np.stack([.62 * t + .35 * hi, .02 * t + .10 * hi, .02 * t + .08 * hi], -1); gl = np.array(m.filter(ImageFilter.GaussianBlur(size * .06))) / 255. * .5; A = a + gl * (1 - a); out = np.zeros((H, W, 4)); out[..., :3] = (rgb * a[..., None] + np.array([.22, 0, 0]) * (gl * (1 - a))[..., None]) / np.maximum(A, 1e-4)[..., None]; out[..., 3] = A
    for q in ('S', 'SE'): out = eye(out, x0 + f.getlength(q) + f.getlength('E') * .60, cy - size * .035, size * .060)
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype('uint8'))
def eye(a, x, y, r):
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]; d = np.hypot(xx - x, yy - y) / r; g = np.exp(-(d / 1.9) ** 2); core = np.clip(1.1 - d, 0, 1) ** .35 * (d < 1.1); hot = np.clip(1 - d * 1.5, 0, 1); k = np.maximum(g * .85, core)[..., None]
    a[..., :3] = a[..., :3] * (1 - k) + np.stack([np.ones_like(d), .07 + .8 * hot, .02 + .5 * hot], -1) * k; a[..., 3] = np.maximum(a[..., 3], k[..., 0]); return a
word(560 * K, 1400 * K, 640 * K, 270 * K).resize((1400, 640), Image.LANCZOS).save(R + '/logo.png')
if len(sys.argv) > 1:
    im = Image.open(sys.argv[1]).convert('RGBA'); s = min(im.size); im = im.crop(((im.width - s) // 2, (im.height - s) // 2, (im.width + s) // 2, (im.height + s) // 2)).resize((1024, 1024), Image.LANCZOS)
    v = np.array(im).astype(float); yy, xx = np.mgrid[0:1024, 0:1024]; q = np.clip(1.25 - np.hypot(xx - 512, yy - 430) / 560, 0, 1) * np.clip((1000 - yy) / 330, .12, 1); v[..., :3] *= q[..., None]; im = Image.fromarray(v.astype('uint8')); im.putalpha(255); im.save(R + '/icon_bg.png')
    wd = word(330, 1024, 1024, 770, .55); full = im.copy(); full.alpha_composite(wd); full.resize((512, 512), Image.LANCZOS).convert('RGB').save(R + '/icon.png')
    # Android cuts adaptive icons to a circle: everything important sits in the middle two thirds
    c = full.resize((300, 300), Image.LANCZOS); bg = full.filter(ImageFilter.GaussianBlur(30)).resize((432, 432)); bg = Image.eval(bg.convert('RGB'), lambda p: int(p * .5)).convert('RGBA'); mk = Image.new('L', (300, 300), 0); ImageDraw.Draw(mk).rectangle([14, 14, 286, 286], fill=255); c.putalpha(mk.filter(ImageFilter.GaussianBlur(9))); fg = Image.new('RGBA', (432, 432), (0, 0, 0, 0)); fg.alpha_composite(c, (66, 66)); fg.save(R + '/icon_fg.png'); bg.save(R + '/icon_bg.png')

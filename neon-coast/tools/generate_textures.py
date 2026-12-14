"""Original tileable PBR textures (albedo, normal, roughness). Run: python tools/generate_textures.py"""
import pathlib
import numpy as np
from PIL import Image

OUT = pathlib.Path(__file__).resolve().parents[1] / "assets" / "textures"
OUT.mkdir(parents=True, exist_ok=True)
N = 2048
rng = np.random.default_rng(2049)
Y, X = np.mgrid[0:N, 0:N] / N

def noise(cells):
    g = rng.random((cells, cells)).astype(np.float32)
    g = np.pad(g, ((0, 1), (0, 1)), mode="wrap")
    t = np.arange(N) * cells / N
    i = t.astype(int)
    f = (t - i).astype(np.float32)
    f = f * f * (3 - 2 * f)
    a = g[i][:, i] * (1 - f) + g[i][:, i + 1] * f
    b = g[i + 1][:, i] * (1 - f) + g[i + 1][:, i + 1] * f
    return a * (1 - f[:, None]) + b * f[:, None]

def fbm(start, octaves=6):
    total, amp, weight = 0, 1.0, 0.0
    for o in range(octaves):
        total = total + noise(min(start * 2 ** o, N // 2)) * amp
        weight += amp
        amp *= 0.55
    return total / weight

def rgb(c):
    return np.array(c, np.float32) / 255 * np.ones((N, N, 3), np.float32)

def save(name, albedo, height, rough, strength=4.0):
    Image.fromarray((np.clip(albedo, 0, 1) * 255).astype(np.uint8)).save(OUT / f"{name}_albedo.jpg", quality=94)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(OUT / f"{name}_normal.png", optimize=True)
    Image.fromarray((np.clip(rough * np.ones_like(height), 0, 1) * 255).astype(np.uint8)).save(OUT / f"{name}_rough.jpg", quality=92)

def tiles(cols, rows, gap, offset=False):
    row = np.floor(Y * rows)
    x = X * cols + (row % 2) * 0.5 * offset
    fx, fy = x % 1, (Y * rows) % 1
    joint = (fx < gap * cols) | (fy < gap * rows)
    ids = (np.floor(x) % cols + row * cols).astype(int)
    return joint, rng.random(cols * rows)[ids]

grain, broad = fbm(256, 3), fbm(4)
# Asphalt: aggregate, patches and cracks.
speck = noise(1024)
crack = np.clip(1 - np.abs(fbm(6) - 0.5) * 90, 0, 1) * (fbm(3) > 0.52)
a = rgb((58, 59, 62)) * (0.75 + 0.5 * grain[..., None]) + ((speck > 0.78) * 0.11)[..., None] - crack[..., None] * 0.12
a *= (0.85 + 0.3 * broad)[..., None]
save("asphalt", a, grain + speck * 0.6 - crack, 0.72 + 0.25 * broad, 3)
# Concrete pavers.
joint, tone = tiles(4, 4, 0.004)
a = rgb((158, 154, 146)) * (0.82 + 0.12 * tone + 0.25 * (grain - 0.5) + 0.3 * (broad - 0.5))[..., None]
a[joint] *= 0.55
save("sidewalk", a, grain * 0.3 - joint * 1.0, 0.86, 4)
# Brick.
joint, tone = tiles(8, 24, 0.0035, True)
a = rgb((146, 76, 55)) * (0.65 + 0.6 * tone + 0.4 * (grain - 0.5))[..., None]
a = np.where(joint[..., None], rgb((176, 166, 150)) * (0.8 + 0.3 * grain)[..., None], a)
save("brick", a, grain * 0.35 - joint * 1.0, np.where(joint, 0.95, 0.8), 5)
# Weathered stucco.
streak = noise(96)[0:1, :] * np.clip(fbm(5) - 0.35, 0, 1)
a = rgb((222, 210, 188)) * (0.92 + 0.16 * (grain - 0.5) + 0.2 * (broad - 0.5) - 0.18 * streak)[..., None]
save("plaster", a, fbm(128, 3), 0.9, 2.5)
save("sand", rgb((205, 180, 138)) * (0.8 + 0.4 * grain + 0.2 * (speck - 0.5))[..., None], fbm(24) * 2 + grain, 0.97, 3)
blade = noise(512)
save("grass", rgb((82, 112, 48)) * (0.45 + 0.8 * blade + 0.5 * (broad - 0.5))[..., None], blade, 0.95, 3)
save("bark", rgb((126, 101, 74)) * (0.6 + 0.5 * grain + 0.35 * np.sin(Y * 32 * np.pi + fbm(8) * 6))[..., None], np.sin(Y * 32 * np.pi + fbm(8) * 6) + grain, 0.95, 3)
save("roof", rgb((92, 90, 88)) * (0.6 + 0.6 * speck + 0.4 * (broad - 0.5))[..., None], speck, 0.92, 3)

def facade(name, wall, cols, rows, win_w, win_h, glass, frame, wall_rough):
    """Windowed wall; one tile covers 8 x 8 m (two 4 m floors)."""
    u, v = X * cols, Y * rows
    fx, fy = u % 1, v % 1
    dx, dy = np.abs(fx - 0.5), np.abs(fy - 0.5)
    hole = (dx < win_w / 2) & (dy < win_h / 2)
    pane = (dx < win_w / 2 - 0.025) & (dy < win_h / 2 - 0.025) & (dx > 0.012)
    sill = (dx < win_w / 2 + 0.04) & (fy > 0.5 + win_h / 2) & (fy < 0.5 + win_h / 2 + 0.05)
    ids = (np.floor(u) + np.floor(v) * cols).astype(int)
    shade = rng.random(cols * rows)[ids]
    blind = (rng.random(cols * rows) * 0.7)[ids]
    sky = (fy - 0.5 + win_h / 2) / win_h
    g = rgb(glass) * (1.35 - 0.8 * sky + 0.35 * shade + 0.3 * (fbm(5) - 0.5))[..., None]
    g = np.where(((sky < blind) & (shade > 0.55))[..., None], rgb((176, 166, 146)) * 0.8, g)
    a = wall.copy()
    a[hole] = np.array(frame, np.float32) / 255
    a = np.where(pane[..., None], g, a)
    a[sill] = (0.72, 0.69, 0.63)
    a[(fy < 0.035)] *= 0.72
    height = np.where(pane, -1.0, np.where(hole, -0.4, 0.0)) + sill * 0.8 + (~hole) * grain * 0.15
    save(name, a, height, np.where(pane, 0.08, wall_rough), 6)

brick_wall = np.asarray(Image.open(OUT / "brick_albedo.jpg"), np.float32) / 255
plaster_wall = np.asarray(Image.open(OUT / "plaster_albedo.jpg"), np.float32) / 255
facade("facade_brick", brick_wall, 3, 2, 0.46, 0.62, (48, 60, 70), (225, 220, 208), 0.85)
facade("facade_plaster", plaster_wall, 3, 2, 0.42, 0.58, (52, 66, 74), (78, 96, 88), 0.9)
facade("facade_office", rgb((128, 134, 138)) * (0.9 + 0.2 * grain)[..., None], 4, 2, 0.9, 0.82, (66, 100, 122), (40, 46, 52), 0.55)
facade("facade_stone", rgb((186, 172, 148)) * (0.85 + 0.25 * grain + 0.2 * (broad - 0.5))[..., None], 4, 2, 0.55, 0.7, (38, 54, 68), (52, 50, 46), 0.8)
ribs = np.sin(X * 64 * np.pi)
rust = np.clip((fbm(8) - 0.55) * 4, 0, 1)[..., None]
a = rgb((128, 138, 136)) * (0.85 + 0.12 * ribs + 0.2 * (grain - 0.5))[..., None]
save("metal", a * (1 - rust) + rgb((124, 76, 48)) * rust, ribs, 0.45 + 0.45 * rust[..., 0], 2)

# Alpha foliage: one palm frond and one broadleaf cluster.
from PIL import ImageDraw
def green():
    return (int(rng.integers(48, 92)), int(rng.integers(92, 138)), int(rng.integers(30, 58)), 255)
im = Image.new("RGBA", (512, 2048), (60, 100, 40, 0))
d = ImageDraw.Draw(im)
for i in range(72):
    y = 2010 - i * 27
    reach = 250 * np.sin(np.pi * (i + 6) / 84)
    for s in (-1, 1):
        d.polygon([(256, y), (256 + s * reach, y - 150), (256, y - 24)], fill=green())
d.line([(256, 2047), (256, 40)], fill=(112, 120, 52, 255), width=14)
im.save(OUT / "frond.png")
im = Image.new("RGBA", (1024, 1024), (60, 100, 40, 0))
d = ImageDraw.Draw(im)
for _ in range(1100):
    r, t = 470 * np.sqrt(rng.random()), rng.random() * 6.283
    cx, cy, ang = 512 + r * np.cos(t), 512 + r * np.sin(t), rng.random() * 6.283
    ux, uy = np.cos(ang) * 40, np.sin(ang) * 40
    d.polygon([(cx - ux, cy - uy), (cx - uy * .45, cy + ux * .45), (cx + ux, cy + uy), (cx + uy * .45, cy - ux * .45)], fill=green())
im.save(OUT / "leaves.png")

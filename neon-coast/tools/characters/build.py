#!/usr/bin/env python3
"""Builds the original female protagonist from CC0 MakeHuman data (see fetch_data.sh).

usage: python3 build.py   ->  ../../assets/protagonists/female.glb
"""
import gzip, json, struct
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).parent
DATA = HERE / "data"
OUT = HERE / "../../assets/protagonists"
rng = np.random.default_rng(7)

# ---------------------------------------------------------------- base mesh
V, VT, faces, groups = [], [], {}, None
for line in open(DATA / "base.obj"):
    p = line.split()
    if not p:
        continue
    if p[0] == "v":
        V.append([float(x) for x in p[1:4]])
    elif p[0] == "vt":
        VT.append([float(x) for x in p[1:3]])
    elif p[0] == "g":
        groups = p[1]
    elif p[0] == "f":
        faces.setdefault(groups, []).append([tuple(int(i) - 1 for i in c.split("/")[:2]) for c in p[1:]])
V = np.array(V)


def target(name):
    d = np.zeros_like(V)
    for line in gzip.open(DATA / (name + ".target.gz"), "rt"):
        p = line.split()
        if len(p) == 4 and not line.startswith("#"):
            d[int(p[0])] = [float(x) for x in p[1:]]
    return d


V = V + 0.5 * target("caucasian-female-young") + 0.3 * target("african-female-young") + 0.2 * target("asian-female-young")
V = V + target("female-young-averagemuscle-averageweight-maxcup-maxfirmness") * 0.35

rig = json.load(open(DATA / "rig.game_engine.json"))
weights = json.load(open(DATA / "weights.game_engine.json"))["weights"]
bones = list(rig)
W = np.zeros((len(V), len(bones)))
for bi, b in enumerate(bones):
    for vi, w in weights.get(b, []):
        W[vi, bi] = w
W /= np.maximum(W.sum(1, keepdims=True), 1e-9)


def joint(spec, verts):
    if spec["strategy"] == "CUBE":
        ids = sorted({c[0] for f in faces[spec["cube_name"]] for c in f})
    elif spec["strategy"] == "MEAN":
        ids = spec["vertex_indices"]
    elif spec["strategy"] == "VERTEX":
        ids = [spec["vertex_index"]]
    else:
        return np.array(spec["default_position"])[[0, 2, 1]] * [10, 10, -10]
    return verts[ids].mean(0)


def bi(name):
    return bones.index(name)


# ---------------------------------------------------------------- stylisation
heads = np.array([joint(rig[b]["head"], V) for b in bones])
MORPHS = {
    "blink": target("eye-left-closure") + target("eye-right-closure"),
    "mouth_open": target("mouth-open"),
    "smile": target("mouth-corner-puller"),
    "brows_up": target("eyebrows-left-up") + target("eyebrows-right-up"),
}


def stylise(P):
    """Heroic cartoon proportions; applied identically to mesh, joints and morphs."""
    P = P.copy()
    ground = V[[c[0] for f in faces["body"] for c in f], 1].min()
    hip = heads[bi("thigh_l"), 1]
    # longer legs
    y = P[:, 1]
    P[:, 1] = np.where(y < hip, ground + (y - ground) * 1.11, y + (hip - ground) * 0.11)
    return P


def scale_about(P, weight, centre, factor):
    return P + (P - centre) * (np.asarray(factor) - 1.0) * weight[:, None]


hand_names = [b for b in bones if b.startswith(("hand", "thumb", "index", "middle", "ring", "pinky"))]


def proportions(P):
    P = scale_about(P, W[:, bi("head")], heads[bi("head")], 1.11)
    for s in "lr":
        hw = W[:, [bi(b) for b in hand_names if b.endswith("_" + s)]].sum(1)
        P = scale_about(P, hw, heads[bi("hand_" + s)], 1.06)
        P = scale_about(P, W[:, bi("foot_" + s)] + W[:, bi("ball_" + s)], heads[bi("foot_" + s)], 0.98)
    # pinched waist, rounder hips
    waist = heads[bi("spine_02"), 1]
    torso = W[:, [bi(b) for b in ("spine_01", "spine_02", "spine_03", "pelvis")]].sum(1)
    pinch = np.exp(-((P[:, 1] - waist) / 0.75) ** 2) * torso
    hips = np.exp(-((P[:, 1] - heads[bi("thigh_l"), 1]) / 0.8) ** 2) * torso
    P[:, 0] *= 1 - 0.10 * pinch + 0.05 * hips
    P[:, 2] *= 1 - 0.05 * pinch
    sh = heads[bi("upperarm_l")]
    up = np.exp(-((P[:, 1] - sh[1]) / 0.9) ** 2) * (1 - W[:, bi("head")])
    P[:, 0] -= np.sign(P[:, 0]) * np.minimum(np.abs(P[:, 0]), abs(sh[0])) * 0.07 * up
    neck = W[:, bi("neck_01")]
    P = scale_about(P, neck, heads[bi("neck_01")], [0.90, 1.0, 0.90])
    return stylise(P)


# bigger, cat-like eyes
eye_c = []
for side in ("helper-l-eye", "helper-r-eye"):
    ids = sorted({c[0] for f in faces[side] for c in f})
    eye_c.append(V[ids].mean(0))
    d = np.linalg.norm(V - eye_c[-1], axis=1)
    w = np.clip(1 - (d - 0.16) / 0.28, 0, 1) * W[:, bi("head")]
    V = scale_about(V, w, eye_c[-1], [1.13, 1.17, 1.0])
# smaller nose, sharper jaw
head_ids = np.where(W[:, bi("head")] > 0.9)[0]
nose = V[head_ids[np.argmax(V[head_ids, 2])]]
V = scale_about(V, np.clip(1 - np.linalg.norm(V - nose, axis=1) / 0.42, 0, 1), nose - [0, 0, 0.12], 0.90)
chin_y = heads[bi("head"), 1]
jaw = np.exp(-((V[:, 1] - chin_y) / 0.35) ** 2) * W[:, bi("head")]
V[:, 0] *= 1 - 0.13 * jaw
chin = head_ids[(np.abs(V[head_ids, 0]) < 0.05) & (V[head_ids, 2] > nose[2] - 0.45)]
chin = V[chin[np.argmin(V[chin, 1])]].copy()
near_chin = np.clip(1 - np.linalg.norm(V - chin, axis=1) / 0.45, 0, 1) * W[:, bi("head")]
V[:, 2] -= 0.05 * near_chin
V = scale_about(V, near_chin, chin + [0, 0.2, 0], [0.88, 1.0, 1.0])
morph_pos = {k: proportions(V + d) for k, d in MORPHS.items()}
P = proportions(V + 0.3 * MORPHS["smile"])
joints = proportions_joints = None
# joints get the leg lengthening only (local scales are centred on them)
joints = stylise(heads)
tails = stylise(np.array([joint(rig[b]["tail"], V) for b in bones]))
ground = P[[c[0] for f in faces["body"] for c in f], 1].min()
S = 0.1  # decimetres -> metres
P = (P - [0, ground, 0]) * S
joints = (joints - [0, ground, 0]) * S
tails = (tails - [0, ground, 0]) * S
morph_d = [(morph_pos[k] - [0, ground, 0]) * S - P for k in MORPHS]
eye_c = (proportions(V)[[sorted({c[0] for f in faces[s] for c in f}) for s in ("helper-l-eye", "helper-r-eye")]].mean(1) - [0, ground, 0]) * S

# ---------------------------------------------------------------- attribute matrix
NB, NM = len(bones), len(MORPHS)
lips_img = np.array(Image.open(DATA / "mpfb_lips.jpg").convert("L"), float) / 255
lip = np.zeros(len(V))
for f in faces["body"]:
    for v, t in f:
        u, w_ = VT[t]
        lip[v] = max(lip[v], lips_img[int((1 - w_) * (lips_img.shape[0] - 1)), int(u * (lips_img.shape[1] - 1))])
# columns: xyz, weights, morph deltas, lip mask
A = np.hstack([P, W] + morph_d + [lip[:, None]])
body_tris = []
for f in faces["body"]:
    ids = [c[0] for c in f]
    body_tris += [ids[:3], [ids[0], ids[2], ids[3]]]
T = np.array(body_tris)


def compact(A, T):
    used, inv = np.unique(T, return_inverse=True)
    return A[used], inv.reshape(-1, 3)


def normals(P, T):
    n = np.zeros_like(P)
    fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    for k in range(3):
        np.add.at(n, T[:, k], fn)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def clip(A, T, f):
    """Keeps the part of the surface where f > 0, cutting triangles exactly on f = 0."""
    rows, cache, out = list(A), {}, []

    def cut(a, b):
        key = (min(a, b), max(a, b))
        if key not in cache:
            t = f[a] / (f[a] - f[b])
            cache[key] = len(rows)
            rows.append(A[a] + (A[b] - A[a]) * t)
        return cache[key]

    for tri in T:
        poly = []
        for k in range(3):
            a, b = tri[k], tri[(k + 1) % 3]
            if f[a] > 0:
                poly.append(a)
            if (f[a] > 0) != (f[b] > 0):
                poly.append(cut(a, b))
        out += [[poly[0], poly[i], poly[i + 1]] for i in range(1, len(poly) - 1)]
    return compact(np.array(rows), np.array(out))


def subdivide(A, T, mask):
    """Midpoint split of triangles selected by mask (neighbours are split to stay watertight)."""
    rows, cache, out = list(A), {}, []

    def key(a, b):
        return (min(a, b), max(a, b))

    for tri in T[mask]:
        for k in range(3):
            a, b = tri[k], tri[(k + 1) % 3]
            if key(a, b) not in cache:
                cache[key(a, b)] = len(rows)
                rows.append((A[a] + A[b]) / 2)
    for tri in T:
        poly = []
        for k in range(3):
            a, b = tri[k], tri[(k + 1) % 3]
            poly.append(a)
            if key(a, b) in cache:
                poly.append(cache[key(a, b)])
        if len(poly) == 6:
            a, ab, b, bc, c, ca = poly
            out += [[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]]
        else:
            # fan from a split point so no edge is left open
            s = next((i for i in range(len(poly)) if poly[i] >= len(A)), 0)
            poly = poly[s:] + poly[:s]
            out += [[poly[0], poly[i], poly[i + 1]] for i in range(1, len(poly) - 1)]
    return np.array(rows), np.array(out)


xyz = lambda A: A[:, :3]
wsum = lambda A, names: A[:, [3 + bi(b) for b in names]].sum(1)
J = lambda name: joints[bi(name)]

face_y = eye_c[:, 1].mean()
face_z = eye_c[:, 2].mean()
for _ in range(2):
    c = xyz(A)[T].mean(1)
    A, T = subdivide(A, T, (c[:, 1] > face_y - 0.11) & (c[:, 1] < face_y + 0.045) & (c[:, 2] > face_z - 0.035) & (np.abs(c[:, 0]) < 0.09))


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255


def mix(col, colour, m):
    return col + (rgb(colour) - col) * np.clip(m, 0, 1)[:, None]


SKIN = "c68863"
meshes = []  # (name, material, A, T, colours)


def add(name, material, A_, T_, col):
    meshes.append((name, material, A_, T_, col))


def relax(A, T, mask, n):
    edges = np.vstack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]])
    edges = np.vstack([edges, edges[:, ::-1]])
    deg = np.maximum(np.bincount(edges[:, 0], minlength=len(A)), 1)[:, None]
    P = A[:, :3].copy()
    for _ in range(n):
        s = np.zeros_like(P)
        np.add.at(s, edges[:, 0], P[edges[:, 1]])
        P = np.where(mask[:, None], s / deg, P)
    A[:, :3] = P


p = xyz(A)
torso = wsum(A, ["spine_02", "spine_03", "clavicle_l", "clavicle_r"] + [b for b in bones if b.startswith("breast")]) > 0.5
chest = np.where(torso & (p[:, 2] > 0) & (np.abs(p[:, 0]) > 0.04))[0]
apex = p[chest[np.argmax(p[chest, 2])]].copy()
for sx in (-1, 1):
    relax(A, T, np.linalg.norm(p - [sx * abs(apex[0]), apex[1], apex[2]], axis=1) < 0.062, 90)
p = xyz(A)
eyes_d = np.min([np.linalg.norm(p - c, axis=1) for c in eye_c], axis=0)
relax(A, T, (np.abs(p[:, 1] - (face_y - 0.04)) < 0.075) & (p[:, 2] > face_z - 0.04) & (eyes_d > 0.021) & (A[:, -1] < 0.2), 22)

# ---------------------------------------------------------------- regions
p = xyz(A)
x, y, z = p[:, 0], p[:, 1], p[:, 2]
arm_w = wsum(A, [b for b in bones if b.startswith(("upperarm", "lowerarm"))])
hand_w = wsum(A, hand_names)
leg_w = wsum(A, [b for b in bones if b.startswith(("thigh", "calf", "foot", "ball"))] + ["pelvis"])
waist_y = J("spine_01")[1] + 0.035
bust_y = J("spine_03")[1]
crotch_y = J("thigh_l")[1] - 0.085
knee_y = J("calf_l")[1]
ankle_y = J("foot_l")[1]
neck_y = J("neck_01")[1]
collar = apex[1] + 0.105 - 0.022 * np.exp(-(x / 0.06) ** 2) * (z > 0)

fields = {
    # cropped tank top
    "top": np.minimum.reduce([y - (apex[1] - 0.10), collar - y, 0.150 - np.abs(x)]),
    # high-waisted fitted cargo shorts
    "shorts": np.minimum.reduce([waist_y - y, y - (crotch_y - 0.07), (leg_w + wsum(A, ["spine_01"]) - 0.45) * 0.2, (0.3 - arm_w - hand_w) * 0.2]),
    "boots": np.minimum(ankle_y + 0.17 - y, leg_w - 0.5),
    "gloves": np.minimum(J("hand_l")[1] + 0.035 - y, np.minimum(hand_w - 0.5, (wsum(A, ["hand_l", "hand_r"]) - 0.35) * 0.1)),
}

# ---------------------------------------------------------------- skin and face paint
col = np.tile(rgb(SKIN), (len(A), 1))
col = col * (0.93 + 0.07 * np.clip((y / y.max()), 0, 1))[:, None]
front = (z > face_z - 0.04) & (np.abs(y - face_y) < 0.14)
for ex, ey, ez in eye_c:
    d = np.hypot((x - ex) / 0.030, (y - ey) / 0.019)
    col = mix(col, "7d3f55", np.clip(1.35 - d, 0, 1) * (y > ey) * front * 0.55)  # shadow
    out = np.sign(ex)
    u = (x - ex) * out  # towards the temple
    brow = ey + 0.031 + 0.009 * np.clip((u + 0.02) / 0.035, 0, 1) - 0.006 * np.clip((u - 0.018) / 0.014, 0, 1)
    half = 0.0026 - 0.0016 * np.clip(u / 0.03, 0, 1)
    col = mix(col, "3a211a", np.clip((half - np.abs(y - brow)) / 0.0012 + 0.5, 0, 1) * (u > -0.020) * (u < 0.032) * front)
    col = mix(col, "d9705f", np.exp(-(((x - ex - 0.012 * out) / 0.022) ** 2 + ((y - ey + 0.045) / 0.016) ** 2)) * front * 0.22)
col = mix(col, "b5485a", np.clip((A[:, -1] - 0.30) * 2.2, 0, 1))  # lips

# skin well inside a garment is removed so it cannot poke through when animated
hidden = np.maximum.reduce([np.minimum(y - (face_y + 0.09), wsum(A, ["head"]) - 0.9), fields["shorts"] - 0.012, fields["boots"] - 0.012, fields["top"] - 0.012])
sa, st = clip(np.hstack([A, col]), T, -hidden)
add("skin", "skin", sa[:, :-3], st, sa[:, -3:])


def smooth(P, T, mask, n):
    edges = np.vstack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]])
    edges = np.vstack([edges, edges[:, ::-1]])
    deg = np.bincount(edges[:, 0], minlength=len(P))
    for _ in range(n):
        s = np.zeros_like(P)
        np.add.at(s, edges[:, 0], P[edges[:, 1]])
        P = np.where(mask[:, None], s / np.maximum(deg, 1)[:, None], P)
    return P


def garment(name, material, field, colour, offset, trim=None, trim_width=0.012, smooth_steps=0, paint=None):
    g, t = clip(np.hstack([A, field[:, None]]), T, field)
    edge = g[:, -1].copy()
    g = g[:, :-1]
    if smooth_steps:
        border = edge < 1e-6
        g[:, :3] = smooth(g[:, :3], t, ~border, smooth_steps)
    n = normals(g[:, :3], t)
    g[:, :3] += n * offset
    c = np.tile(rgb(colour), (len(g), 1))
    if paint is not None:
        c = paint(g, c)
    if trim:
        e = np.sort(np.vstack([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), axis=1)
        e, count = np.unique(e, axis=0, return_counts=True)
        e = e[count == 1]
        a0, d = g[e[:, 0], :3], g[e[:, 1], :3] - g[e[:, 0], :3]
        dist = np.full(len(g), 9.0)
        for start in range(0, len(g), 512):
            q = g[start:start + 512, None, :3] - a0[None]
            k = np.clip((q * d).sum(2) / np.maximum((d * d).sum(1), 1e-12), 0, 1)
            dist[start:start + 512] = np.linalg.norm(q - k[..., None] * d, axis=2).min(1)
        c = mix(c, trim, np.clip((trim_width - dist) / 0.0015 + 0.5, 0, 1))
    add(name, material, g, t, c)
    return g, t


def shorts_paint(g, c):
    gy, gx, gz = g[:, 1], g[:, 0], g[:, 2]
    c = c * (1 + 0.07 * np.sin(gy * 260) * np.sin(gx * 210))[:, None]
    c = mix(c, "1d2230", (np.abs(gx) < 0.004) & (gz > 0))  # front seam
    c = mix(c, "333b52", (np.abs(np.abs(gx) - 0.14) < 0.035) & (np.abs(gy - crotch_y - 0.02) < 0.035))  # pockets
    return c


garment("top", "fabric", fields["top"], "d92f6a", 0.008, trim="1b1a22", smooth_steps=4)
garment("shorts", "fabric", fields["shorts"], "2b3248", 0.009, trim="1b1a22", smooth_steps=2, paint=shorts_paint)


garment("gloves", "leather", fields["gloves"], "1b1a22", 0.004, trim="d92f6a", trim_width=0.006)
# belt
garment("belt", "leather", np.minimum(fields["shorts"], y - (waist_y - 0.042)), "17161c", 0.017)
# thigh strap on her right leg
garment("strap", "leather", np.minimum.reduce([0.020 - np.abs(y - (crotch_y - 0.115 - 0.15 * (x + 0.09))), -x, leg_w - 0.5]), "17161c", 0.006)

# cropped open jacket, sleeves rolled above the elbow, sitting off the shoulders
elbow = J("lowerarm_l")
shoulder = J("upperarm_l")
arm_dir = (elbow - shoulder) / np.linalg.norm(elbow - shoulder)
along = (np.abs(x) - shoulder[0]) * arm_dir[0] + (y - shoulder[1]) * arm_dir[1] + (z - shoulder[2]) * arm_dir[2]
sleeve = np.minimum((np.abs(x) - shoulder[0] + 0.03), 0.17 - along)
opening = 0.078 + 0.25 * np.clip(apex[1] - y, 0, 1)
torso_j = np.minimum.reduce([y - (apex[1] - 0.075), (neck_y - 0.01) - y, np.where(z > -0.01, np.abs(x) - opening, 1.0), shoulder[0] + 0.03 - np.abs(x)])
jacket = np.maximum(np.minimum(sleeve, (arm_w + wsum(A, ["clavicle_l", "clavicle_r"]) - 0.3) * 0.1), torso_j)
garment("jacket", "leather", jacket, "1e8f8a", 0.020, trim="f2b23a", trim_width=0.009, smooth_steps=2)


# drop skin that sits under the jacket
ja = meshes[-1][2]
ji = [m[0] for m in meshes].index("skin")
_, material, sk_a, sk_t, sk_c = meshes[ji]
q = sk_a[:, :3]
s_along = (np.abs(q[:, 0]) - shoulder[0]) * arm_dir[0] + (q[:, 1] - shoulder[1]) * arm_dir[1] + (q[:, 2] - shoulder[2]) * arm_dir[2]
s_arm = wsum(sk_a, [b for b in bones if b.startswith(("upperarm", "lowerarm", "clavicle"))])
s_open = 0.078 + 0.25 * np.clip(apex[1] - q[:, 1], 0, 1)
s_torso = np.minimum.reduce([q[:, 1] - (apex[1] - 0.06), (neck_y - 0.035) - q[:, 1], np.where(q[:, 2] > -0.01, np.abs(q[:, 0]) - s_open - 0.015, 1.0), shoulder[0] + 0.05 - np.abs(q[:, 0])])
under = np.maximum(np.minimum.reduce([np.abs(q[:, 0]) - shoulder[0] + 0.02, 0.15 - s_along, (s_arm - 0.45) * 0.1]), s_torso)
sk = clip(np.hstack([sk_a, sk_c]), sk_t, -under)
meshes[ji] = ("skin", "skin", sk[0][:, :-3], sk[1], sk[0][:, -3:])

# ---------------------------------------------------------------- rigid / procedural parts
def part(name, material, P_, T_, colour, bone, col=None):
    """Adds a piece skinned 100% to one bone."""
    n = len(P_)
    a = np.zeros((n, A.shape[1]))
    a[:, :3] = P_
    a[:, 3 + bi(bone)] = 1
    add(name, material, a, np.array(T_), np.tile(rgb(colour), (n, 1)) if col is None else col)


def tube(path, radii, sides=8, flat=1.0, up=np.array([0, 0, 1.0]), closed=False):
    path = np.array(path, float)
    P_, T_ = [], []
    n = len(path)
    for i, c in enumerate(path):
        d = path[(i + 1) % n if closed else min(i + 1, n - 1)] - path[i - 1 if closed else max(i - 1, 0)]
        d /= np.linalg.norm(d)
        a = np.cross(d, up)
        if np.linalg.norm(a) < 1e-4:
            a = np.cross(d, [1.0, 0, 0])
        a /= np.linalg.norm(a)
        b = np.cross(a, d)
        for k in range(sides):
            t = k / sides * 2 * np.pi
            P_.append(c + radii[i] * (np.cos(t) * a + np.sin(t) * b * flat))
    for i in range(n if closed else n - 1):
        for k in range(sides):
            q = i * sides + k
            r = i * sides + (k + 1) % sides
            s = ((i + 1) % n) * sides + k
            u = ((i + 1) % n) * sides + (k + 1) % sides
            T_ += [[q, r, s], [r, u, s]]
    return np.array(P_), T_


def bezier(pts, n):
    pts = np.array(pts, float)
    out = []
    for t in np.linspace(0, 1, n):
        q = pts
        while len(q) > 1:
            q = q[:-1] + (q[1:] - q[:-1]) * t
        out.append(q[0])
    return np.array(out)


def hull(pts):
    pts = sorted(map(tuple, pts))

    def half(seq):
        out = []
        for q in seq:
            while len(out) > 1 and (out[-1][0] - out[-2][0]) * (q[1] - out[-2][1]) - (out[-1][1] - out[-2][1]) * (q[0] - out[-2][0]) <= 0:
                out.pop()
            out.append(q)
        return out[:-1]

    return np.array(half(pts) + half(pts[::-1]))


def ring(pts2, n, grow):
    h = hull(pts2)
    c = (h.max(0) + h.min(0)) / 2
    out = []
    for t in np.linspace(0, 2 * np.pi, n, endpoint=False):
        d = np.array([np.cos(t), np.sin(t)])
        best = 0.0
        for i in range(len(h)):
            a_, e = h[i] - c, h[(i + 1) % len(h)] - h[i]
            den = d[0] * e[1] - d[1] * e[0]
            if abs(den) > 1e-12:
                r = (a_[0] * e[1] - a_[1] * e[0]) / den
                u = (a_[0] * d[1] - a_[1] * d[0]) / den
                if r > 0 and -1e-6 <= u <= 1 + 1e-6:
                    best = max(best, r)
        out.append(c + d * (best + grow))
    return np.array(out)


def loft(name, material, rings, colours, donors):
    """Closed tube through rings, each vertex borrowing the skinning of the nearest skin vertex."""
    n = len(rings[0])
    P_ = np.vstack(rings)
    a = A[donors][np.argmin(((P_[:, None] - A[donors][None, :, :3]) ** 2).sum(2), axis=1)].copy()
    a[:, :3] = P_
    T_ = []
    for i in range(len(rings) - 1):
        for k in range(n):
            q, r = i * n + k, i * n + (k + 1) % n
            T_ += [[q, r, q + n], [r, r + n, q + n]]
    for i, flip in ((0, True), (len(rings) - 1, False)):
        for k in range(1, n - 1):
            tri = [i * n, i * n + k + 1, i * n + k]
            T_.append(tri[::-1] if flip else tri)
    add(name, material, a, np.array(T_), np.vstack([np.tile(rgb(c), (n, 1)) for c in colours]))


ground_y = 0.0
for sx in (-1, 1):
    leg = np.where((x * sx > 0) & (y < ankle_y + 0.24) & (leg_w > 0.5))[0]
    q = xyz(A)[leg]
    # shaft: horizontal slices
    rings, cols = [], []
    for h, grow, c in [(0.055, 0.009, "6b4330"), (ankle_y + 0.03, 0.008, "6b4330"), (ankle_y + 0.09, 0.008, "6b4330"), (ankle_y + 0.135, 0.010, "6b4330"), (ankle_y + 0.14, 0.010, "2c1c16"), (ankle_y + 0.175, 0.008, "2c1c16")]:
        band = q[np.abs(q[:, 1] - max(h, ankle_y + 0.01)) < 0.018]
        band = band[band[:, 2] < J("foot_l")[2] + 0.055]
        r2 = ring(band[:, [0, 2]], 24, grow)
        rings.append(np.column_stack([r2[:, 0], np.full(24, h), r2[:, 1]]))
        cols.append(c)
    loft("boot", "leather", rings, cols, leg)
    # foot: vertical slices from heel to toe
    foot = q[q[:, 1] < ankle_y + 0.015]
    z0, z1 = foot[:, 2].min(), foot[:, 2].max()
    for name, lo, hi, c, grow in [("boot", 0.028, None, "6b4330", 0.004), ("sole", 0.0, 0.030, "e8e2d6", 0.010), ("stripe", 0.028, 0.038, "d92f6a", 0.008)]:
        rings = []
        for t, shrink in [(0.0, 0.6), (0.06, 0.92), (0.25, 1.0), (0.45, 1.0), (0.65, 1.0), (0.82, 1.0), (0.95, 0.85), (1.0, 0.5)]:
            zc = z0 + (z1 - z0) * t
            band = foot[np.abs(foot[:, 2] - np.clip(zc, z0 + 0.02, z1 - 0.025)) < 0.022]
            mid, half_w = (band[:, 0].max() + band[:, 0].min()) / 2, np.ptp(band[:, 0]) * 0.46
            lft, rgt = mid - half_w - grow, mid + half_w + grow
            cx, wx = (lft + rgt) / 2, (rgt - lft) / 2 * shrink
            top_h = hi if hi is not None else lo + (max(band[:, 1].max(), 0.075) + grow - lo) * (0.5 + 0.5 * shrink)
            zz = zc + (t - 0.5) * 2 * grow
            r2 = np.array([[np.sign(np.cos(u)) * abs(np.cos(u)) ** 0.6, np.sign(np.sin(u)) * abs(np.sin(u)) ** 0.6] for u in np.linspace(0, 2 * np.pi, 24, endpoint=False)])
            rings.append(np.column_stack([cx + r2[:, 0] * wx, (lo + top_h) / 2 + r2[:, 1] * (top_h - lo) / 2, np.full(24, zz)]))
        loft(name, "leather", rings, [c] * len(rings), leg)
    for k in range(4):
        h = 0.105 + 0.027 * k
        band = q[np.abs(q[:, 1] - max(h, ankle_y)) < 0.022]
        zf = band[band[:, 2] < J("foot_l")[2] + 0.075][:, 2].max() + 0.010
        cx = (band[:, 0].max() + band[:, 0].min()) / 2
        P_, T_ = tube([[cx - 0.022, h, zf - 0.004], [cx, h + 0.004, zf + 0.002], [cx + 0.022, h, zf - 0.004]], [0.004] * 3, 6)
        part("lace", "leather", P_, T_, "f2b23a", "calf_l" if sx > 0 else "calf_r")


# eyes: sphere with painted iris
for ex, ey, ez in eye_c:
    r = 0.0172
    P_, T_, C = [], [], []
    rings, sides = 36, 48
    for i in range(rings + 1):
        th = i / rings * np.pi  # angle from +Z
        for k in range(sides):
            ph = k / sides * 2 * np.pi
            P_.append([ex + r * np.sin(th) * np.cos(ph), ey + r * np.sin(th) * np.sin(ph), ez + r * np.cos(th)])
            c = "f3efea" if th > 0.55 else "3a1f12" if th > 0.49 else "8a5128" if th > 0.24 else "140b08"
            C.append(rgb(c))
    for i in range(rings):
        for k in range(sides):
            a, b = i * sides + k, i * sides + (k + 1) % sides
            T_ += [[a, a + sides, b], [b, a + sides, b + sides]]
    part("eye", "eye", np.array(P_), T_, "ffffff", "head", np.array(C))
    P_, T_ = tube([[ex - 0.004, ey + 0.005, ez + r + 0.001], [ex - 0.003, ey + 0.0065, ez + r + 0.001]], [0.0022, 0.0022], 6)
    part("glint", "eye", P_, T_, "ffffff", "head")
    # upper lashes with a small wing
    o = np.sign(ex)
    skin_p = xyz(A)
    path = bezier([[ex - 0.017 * o, ey + 0.003, 0], [ex - 0.005 * o, ey + 0.012, 0], [ex + 0.010 * o, ey + 0.011, 0], [ex + 0.023 * o, ey + 0.010, 0]], 12)
    for q_ in path:
        near = np.hypot(skin_p[:, 0] - q_[0], skin_p[:, 1] - q_[1]) < 0.006
        q_[2] = max(skin_p[near & (skin_p[:, 2] > ez - 0.01), 2].max(initial=ez + r), ez + r) + 0.0012
    P_, T_ = tube(path, np.linspace(0.0013, 0.0027, 12) * np.r_[np.ones(10), 0.7, 0.2], 6)
    part("lash", "hair", P_, T_, "120a09", "head")

# hair: scalp cap + high side-swept ponytail with a teal streak (original style)
head_tris = T[(wsum(A, ["head"])[T] > 0.95).all(1)]
top_y = y[wsum(A, ["head"]) > 0.95].max()
skull_c = np.array([0, face_y + 0.02, (z[head_tris].max() + z[head_tris].min()) / 2 - 0.01])
hairline = face_y + 0.062
depth = face_z - z
limit = np.interp(depth, [0.0, 0.035, 0.058, 0.085, 0.10, 0.125, 0.17], [0.064 + 0, 0.052, 0.012, 0.014, -0.005, -0.070, -0.080])
cap = np.minimum(y - (face_y + limit), (wsum(A, ["head", "neck_01"]) - 0.6) * 0.1)


def streaks(g, c):
    ang = np.arctan2(g[:, 0], g[:, 1] - face_y)
    return c * (1 + 0.20 * np.sin(ang * 46 + g[:, 2] * 90))[:, None]


garment("scalp", "hair", cap, "2a1512", 0.008, paint=streaks)

tie_z = skull_c[2] - 0.05
tie = np.array([0.0, y[(np.abs(z - tie_z) < 0.015) & (np.abs(x) < 0.02)].max() + 0.016, tie_z])
P_, T_ = tube([tie + [0.03 * np.cos(t), 0.008 * np.sin(t), 0.03 * np.sin(t)] for t in np.linspace(0, 2 * np.pi, 20, endpoint=False)], [0.011] * 20, 8, up=np.array([0, 1.0, 0]), closed=True)
part("tie", "fabric", P_, T_, "d92f6a", "head")
def clump(name, colour, pts, width, flat, phase, n=28, wave=0.012):
    path = bezier(pts, n)
    t = np.linspace(0, 1, n)
    path[:, 0] += wave * np.sin(t * 9 + phase) * t
    path[:, 2] += wave * np.cos(t * 8 + phase) * t
    r = width * np.interp(t, [0, 0.12, 0.45, 0.8, 1.0], [0.45, 0.85, 1.0, 0.65, 0.04])
    P_, T_ = tube(path, r, 10, flat=flat)
    part(name, "hair", P_, T_, colour, "head")


for i in range(13):
    ang = i / 13 * 2 * np.pi
    o = np.array([np.cos(ang), 0, np.sin(ang)])
    j = rng.uniform(-1, 1, 3)
    clump("ponytail", "1fb5a8" if i == 2 else ["2a1512", "3a1d17", "24100e"][i % 3], [
        tie + o * 0.006 - [0, 0.012, 0],
        tie + [0, 0.10, -0.085] + o * 0.035,
        tie + [0.055, -0.04, -0.175] + o * 0.075,
        tie + [0.085, -0.19, -0.135] + o * 0.065 + j * 0.015,
        tie + [0.070, -0.34 - 0.06 * abs(j[1]), -0.125] + o * 0.035,
    ], 0.030 if i % 2 else 0.024, 0.7, rng.uniform(0, 6))
# face-framing locks
for k in range(4):
    clump("fringe", "1fb5a8" if k == 1 else "2a1512", [
        [-0.030, hairline + 0.026, face_z + 0.004 - 0.006 * k],
        [0.035, hairline + 0.040 - 0.004 * k, face_z + 0.030 - 0.008 * k],
        [0.092, hairline - 0.012 - 0.008 * k, face_z - 0.004 - 0.012 * k],
        [0.098 + 0.004 * k, face_y - 0.015 - 0.02 * k, face_z - 0.035 - 0.012 * k],
    ], 0.017, 0.35, k, wave=0.003)
for side in (-1, 1):
    clump("lock", "2a1512", [
        [side * 0.050, hairline + 0.012, face_z - 0.020],
        [side * 0.095, face_y + 0.020, face_z - 0.035],
        [side * 0.085, face_y - 0.075, face_z - 0.030],
        [side * 0.092, face_y - 0.165, face_z - 0.040],
    ], 0.011, 0.5, side, wave=0.006)
for side in (-1, 1):
    # hoop earrings
    ear_x = x[(np.abs(y - (face_y - 0.035)) < 0.012) & (wsum(A, ["head"]) > 0.9) & (np.abs(z - (face_z - 0.085)) < 0.03)]
    ex = (ear_x.max() if side > 0 else ear_x.min()) + side * 0.004
    c = np.array([ex, face_y - 0.062, face_z - 0.082])
    P_, T_ = tube([c + [0, 0.022 * np.cos(t), 0.022 * np.sin(t)] for t in np.linspace(0, 2 * np.pi, 24, endpoint=False)], [0.0028] * 24, 7, up=np.array([1.0, 0, 0]), closed=True)
    part("hoop", "metal", P_, T_, "f2b23a", "head")

# buckle and pendant
front_z = lambda yy: z[(np.abs(y - yy) < 0.02) & (np.abs(x) < 0.02)].max()
bz = front_z(waist_y - 0.02) + 0.022
part("buckle", "metal", np.array([[sx * 0.026, waist_y - 0.021 + sy * 0.017, bz + sz * 0.005] for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]),
     [[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [1, 5, 7], [1, 7, 3], [0, 2, 6], [0, 6, 4]], "f2b23a", "pelvis")

# ---------------------------------------------------------------- export
MATERIALS = {"skin": (0.55, 0.0), "fabric": (0.85, 0.0), "leather": (0.45, 0.0), "hair": (0.40, 0.0), "eye": (0.15, 0.0), "metal": (0.25, 0.9)}
parent = [bones.index(rig[b]["parent"]) if rig[b]["parent"] else -1 for b in bones]

blob = bytearray()
views, accessors = [], []


def accessor(arr, ctype, kind, target_=None, minmax=False):
    while len(blob) % 4:
        blob.append(0)
    raw = arr.tobytes()
    views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), **({"target": target_} if target_ else {})})
    blob.extend(raw)
    acc = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(arr), "type": kind}
    if minmax:
        acc["min"], acc["max"] = arr.min(0).tolist(), arr.max(0).tolist()
    accessors.append(acc)
    return len(accessors) - 1


def lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


primitives, stats = [], {"triangles": 0, "vertices": 0}
for mi, mat in enumerate(MATERIALS):
    chosen = [m for m in meshes if m[1] == mat]
    offset, As, Ts, Cs, Ns = 0, [], [], [], []
    for _, _, a, t, c in chosen:
        As.append(a); Ts.append(t + offset); Cs.append(c); Ns.append(normals(a[:, :3], t))
        offset += len(a)
    a, t, c, n = np.vstack(As), np.vstack(Ts), np.vstack(Cs), np.vstack(Ns)
    w = a[:, 3:3 + NB]
    top = np.argsort(-w, axis=1)[:, :4]
    tw = np.take_along_axis(w, top, 1)
    tw /= tw.sum(1, keepdims=True)
    top[tw == 0] = 0
    prim = {
        "attributes": {
            "POSITION": accessor(a[:, :3].astype("<f4"), 5126, "VEC3", 34962, True),
            "NORMAL": accessor(n.astype("<f4"), 5126, "VEC3", 34962),
            "COLOR_0": accessor(lin(np.clip(c, 0, 1)).astype("<f4"), 5126, "VEC3", 34962),
            "JOINTS_0": accessor(top.astype("<u1"), 5121, "VEC4", 34962),
            "WEIGHTS_0": accessor(tw.astype("<f4"), 5126, "VEC4", 34962),
        },
        "indices": accessor(t.astype("<u4").reshape(-1), 5125, "SCALAR", 34963),
        "material": mi,
        "targets": [{"POSITION": accessor(a[:, 3 + NB + 3 * k:6 + NB + 3 * k].astype("<f4"), 5126, "VEC3", 34962, True)} for k in range(NM)],
    }
    primitives.append(prim)
    stats["triangles"] += len(t)
    stats["vertices"] += len(a)

ibm = np.array([[1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -j[0], -j[1], -j[2], 1] for j in joints], "<f4")
nodes = []
for i, b in enumerate(bones):
    local = joints[i] - (joints[parent[i]] if parent[i] >= 0 else 0)
    node = {"name": b, "translation": local.tolist()}
    kids = [k for k in range(len(bones)) if parent[k] == i]
    if kids:
        node["children"] = kids
    nodes.append(node)
nodes.append({"name": "Body", "mesh": 0, "skin": 0})
gltf = {
    "asset": {"version": "2.0", "generator": "leroy build.py", "copyright": "LEROY original character; MakeHuman base data CC0"},
    "scene": 0,
    "scenes": [{"nodes": [len(bones), *[i for i in range(len(bones)) if parent[i] < 0]]}],
    "nodes": nodes,
    "meshes": [{"name": "Female", "primitives": primitives, "extras": {"targetNames": list(MORPHS)}}],
    "skins": [{"joints": list(range(len(bones))), "inverseBindMatrices": accessor(ibm, 5126, "MAT4")}],
    "materials": [{"name": k, "doubleSided": k in ("fabric", "leather", "hair"), "pbrMetallicRoughness": {"roughnessFactor": r, "metallicFactor": m}} for k, (r, m) in MATERIALS.items()],
    "accessors": accessors,
    "bufferViews": views,
    "buffers": [{"byteLength": len(blob)}],
}
js = json.dumps(gltf, separators=(",", ":")).encode()
js += b" " * (-len(js) % 4)
blob.extend(b"\0" * (-len(blob) % 4))
OUT.mkdir(parents=True, exist_ok=True)
(OUT / "female.glb").write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
print(stats, "height %.2f m" % max(xyz(m[2])[:, 1].max() for m in meshes), "bytes", (OUT / "female.glb").stat().st_size)

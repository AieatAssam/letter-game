"""Key out magenta, split a sheet into parts, write trimmed PNGs.
cut.py raw.png outdir name1 name2 ...   (names in reading order; rows by centroid clustering)
cut.py --list raw.png                    prints boxes"""
import sys, numpy as np
from PIL import Image
from scipy import ndimage as nd

def key(path):
    im = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    m = np.minimum(im[..., 0], im[..., 2]) - im[..., 1]
    corner = np.concatenate([im[:6].reshape(-1, 3), im[-6:].reshape(-1, 3)])
    cm = np.minimum(corner[:, 0], corner[:, 2]) - corner[:, 1]
    K = np.median(corner[cm > 150], axis=0) if (cm > 150).any() else np.array([255, 0, 255.])
    M = min(K[0], K[2]) - K[1]
    ink = '_ink' in path or '/ink_' in path; glass = 'glass' in path
    bg = m > (0.84 if glass else 0.62) * M
    bg = nd.binary_opening(bg, iterations=1) | (m > .85 * M)
    near = nd.binary_dilation(bg, iterations=5 if glass else 4)
    if ink: near = m > 22          # nothing painted in ink is ever pink, so every trace of the key is see-through
    elif not glass: near |= (m > .36 * M) & nd.binary_dilation(bg, iterations=14)
    a = np.ones(m.shape, np.float32)
    a[near] = 1 - np.clip((m[near] - .06 * M) / (.88 * M), 0, 1)
    a[bg] = 0
    a = np.where(a < .04, 0, a)
    A = np.maximum(a, .08)[..., None]
    F = np.where(near[..., None], (im - (1 - A) * K) / A, im)
    # despill edge: clamp r,b toward g+limit using interior colour
    inner = a > .97
    idx = nd.distance_transform_edt(~(inner & ~near), return_distances=False, return_indices=True)
    solid = im[idx[0], idx[1]]
    w = np.clip((1 - a) * 1.6, 0, 1)[..., None]
    F = np.where(near[..., None], F * (1 - w) + solid * w, F)
    lim = np.maximum(np.minimum(solid[..., 0], solid[..., 2]) - solid[..., 1], 0) + 6
    ex = np.minimum(F[..., 0], F[..., 2]) - F[..., 1] - lim
    ex = np.where(near, np.clip(ex, 0, None), 0)
    F[..., 0] -= ex; F[..., 2] -= ex
    return np.dstack([np.clip(F, 0, 255), a * 255]).astype(np.uint8)

def parts(rgba, minfrac=.0012, join=5):
    a = rgba[..., 3] > 90
    lab, n = nd.label(nd.binary_dilation(a, iterations=join))
    H, W = a.shape; out = []
    for i, s in enumerate(nd.find_objects(lab), 1):
        ar = (a[s] & (lab[s] == i)).sum()
        if ar < minfrac * H * W: continue
        out.append((i, s, ar))
    # reading order: group rows by vertical overlap of centres
    out.sort(key=lambda t: t[1][0].start + t[1][0].stop)
    rows = []
    for t in out:
        cy = (t[1][0].start + t[1][0].stop) / 2
        for r in rows:
            y0 = np.mean([q[1][0].start for q in r]); y1 = np.mean([q[1][0].stop for q in r])
            if y0 + .15*(y1-y0) < cy < y1 - .15*(y1-y0): r.append(t); break
        else: rows.append([t])
    res = []
    for r in rows: res += sorted(r, key=lambda t: t[1][1].start + t[1][1].stop)
    return lab, res

def crop(rgba, lab, t, pad=6):
    i, s, _ = t; H, W = lab.shape
    y0, y1 = max(s[0].start - pad, 0), min(s[0].stop + pad, H); x0, x1 = max(s[1].start - pad, 0), min(s[1].stop + pad, W)
    c = rgba[y0:y1, x0:x1].copy(); l = lab[y0:y1, x0:x1]
    c[(l != i) , 3] = 0
    return Image.fromarray(c), (x0, y0, x1, y1)

if __name__ == '__main__':
    if sys.argv[1] == '--list':
        r = key(sys.argv[2]); l, p = parts(r)
        for k, t in enumerate(p): print(k, [t[1][1].start, t[1][0].start, t[1][1].stop, t[1][0].stop], t[2])
    else:
        import os
        raw, out, names = sys.argv[1], sys.argv[2], sys.argv[3:]
        os.makedirs(out, exist_ok=True); r = key(raw); l, p = parts(r)
        if len(p) != len(names): print('WARN', raw, 'found', len(p), 'names', len(names))
        for t, n in zip(p, names):
            if n == '-': continue
            c, b = crop(r, l, t); c.save(f'{out}/{n}.png'); print(n, c.size, b)

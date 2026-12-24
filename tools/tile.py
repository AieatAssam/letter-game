"""tile.py in.png out.png [size] [contrast] : make a texture tile seamlessly in both axes by cross-blending its borders"""
import sys, numpy as np
from PIL import Image
im = Image.open(sys.argv[1]).convert('RGB'); n = int(sys.argv[3]) if len(sys.argv) > 3 else 1024; k = float(sys.argv[4]) if len(sys.argv) > 4 else 1
a = np.asarray(im).astype(np.float32); m = 20; a = a[m:-m, m:-m]
from scipy import ndimage as nd
lo = np.dstack([nd.gaussian_filter(a[..., c], 160, mode='reflect') for c in range(3)])
a = a - lo + lo.mean((0, 1)); mean = a.mean((0, 1)); a = mean + (a - mean) * k
def seam(a):                       # last b rows are blended into the first b rows
    b = int(a.shape[0] * .16); t = np.linspace(0, 1, b)[:, None, None]; t = t * t * (3 - 2 * t)
    out = a[:-b].copy(); out[:b] = a[:b] * t + a[-b:] * (1 - t); return out
a = seam(a); a = seam(a.transpose(1, 0, 2)).transpose(1, 0, 2)
Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize((n, n), Image.LANCZOS).save(sys.argv[2])

# SPDX-License-Identifier: GPL-3.0-only
"""Run from repository root with the independent Spectra mixtures NPZ."""
import hashlib
import sys
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter

root = Path('android/app/src/main/resources/org/openreflection/handoff')
base = (root/'skipper.bin').read_bytes()
ideal = (root/'ideal.bin').read_bytes()
source = Path(sys.argv[1])
assert hashlib.sha256(source.read_bytes()).hexdigest() == '827ae67d08e14070b509765438f4a137656be6ef765186bec170268508c674f6'
data = np.load(source)
N = 64**3
inks = np.frombuffer(base, np.uint8, 18, 32).reshape(6, 3).astype(float)
original = np.frombuffer(base, np.uint8, N*3, 50).reshape(N, 3).astype(float)
# EI41 stores green before blue. No PCA bytes participate in RGB arithmetic.
weights = data['weights'].reshape(N, 6)
goal = weights @ inks
rgb = np.indices((64,)*3).reshape(3, -1).T * 255 // 63
r, g, b = rgb.T
peak = rgb.max(1)
spread = np.ptp(rgb, axis=1)
shadow = np.clip((112-peak)/48, 0, 1)
chroma = np.clip((spread-10)/35, 0, 1)
luma = np.array([.2126, .7152, .0722])
target = data['source_target_lab'].reshape(N, 3)
xyz = data['pigment_xyz']
rng = np.random.default_rng(41)
sample = rng.permutation(N)
dark = rng.permutation(np.flatnonzero(peak <= 63))
train = np.r_[sample[:4096][peak[sample[:4096]] > 63], dark[:1024]]
test = np.r_[sample[4096:20480][peak[sample[4096:20480]] > 63], dark[1024:]]
tmp = tempfile.TemporaryDirectory()
work = Path(tmp.name)
if len(sys.argv) > 2:
    classes = sys.argv[2]
else:
    classes = str(work)
    subprocess.run(['javac', '-sourcepath', 'android/app/src/main/java', '-d',
                    classes, 'scripts/SpectraBench.java'], check=True)


def encode(grid):
    nodes = np.clip(np.rint(grid), 0, 255).astype('u1')
    assert np.array_equal(nodes[[0, -1]], original[[0, -1]])
    return base[:50]+nodes.tobytes()+base[50+3*N:]


def measure(name, blob, ids=test):
    path = work/'trial.bin'
    path.write_bytes(blob)
    result = subprocess.run(['java', '-cp', classes, 'org.openreflection.handoff.SpectraBench',
                             str(path)], input=rgb[ids].astype('u1').tobytes(),
                            stdout=subprocess.PIPE, check=True)
    stats = np.frombuffer(result.stdout, '>u2').reshape(-1, 7)
    coverage = stats[:, :6]/256
    t = coverage @ xyz / [.95047, 1, 1.08883]
    x, y, z = np.where(t > (6/29)**3, np.cbrt(t), t/(3*(6/29)**2)+4/29).T
    delta = np.c_[116*y-16, 500*(x-y), 200*(y-z)]-target[ids]
    error = np.linalg.norm(delta, axis=1)
    low = peak[ids] <= 63
    cool = (np.maximum(g, b)-r > 10)[ids]
    gb = coverage[:, 4:].sum(1)
    grain = stats[:, 6]/480
    # Circular Lab hue error on chromatic samples. Report the extreme
    # neighbour jump only for RGB grids (PCA distances are incomparable).
    def hue(lab):
        return np.arctan2(lab[:, 2], lab[:, 1])
    angle = hue(target[ids]+delta)-hue(target[ids])
    vivid = np.linalg.norm(target[ids, 1:], axis=1) >= 15
    hue_error = np.degrees(np.abs(np.arctan2(np.sin(angle), np.cos(angle))))
    jump99 = float('nan')
    if blob is not ideal and ids is test:
        cube = np.frombuffer(blob, np.uint8, 3*N, 50).reshape(64,64,64,3).astype(float)
        steps = [np.linalg.norm(np.diff(cube, axis=i), axis=3).ravel() for i in range(3)]
        jump99 = np.percentile(np.concatenate(steps), 99.9)
    print(name, *['%.4f' % v for v in (error[~low].mean(), error[low].mean(),
          abs(delta[low, 0]).mean(), gb[low & ~cool].mean(), gb[low & cool].mean(),
          grain.mean(), hue_error[vivid].mean(), jump99)], flush=True)
    return .5*(error[low].mean()+error[~low].mean())+4*grain.mean()


print('stage nonshadow_DE76 shadow_DE76 shadow_abs_L warmGB coolGB changes hue_deg p999_step')
measure('baseline', base)
measure('Ideal', ideal)
# 1. Move only along the grey axis, tapering at the shadow boundary.
grid = np.clip(original + (.75*shadow*((goal-original) @ luma))[:, None], 0, 255)
measure('1', encode(grid))
# 2. Move warm shadows towards physical mixtures, protecting cool hues.
warm = np.clip((r-np.maximum(g, b)+12)/20, 0, 1)
grid += (.85*shadow*warm*chroma)[:, None]*(goal-grid)
measure('2', encode(grid))
# 3. Compress along the source hue relative to the neutral axis. Limit the
# radius by the feasible six-ink mixture and the RGB cube.
direction = rgb-(rgb @ luma)[:, None]
radius = np.linalg.norm(direction, axis=1)
direction /= np.maximum(radius, 1)[:, None]
light = (goal @ luma)[:, None]
limit = np.where(direction > 0, 255-light, light)/np.maximum(abs(direction), 1e-8)
extent = np.minimum(limit.min(1), np.linalg.norm(goal-light, axis=1))
radial = light+direction*extent[:, None]
compressed = .85*goal+.15*radial
grid += (.82*chroma)[:, None]*(compressed-grid)
measure('3', encode(grid))
# 4. Filter sharp local deviations only, keeping neutral ramps fixed.
blur = gaussian_filter(grid.reshape(64,64,64,3), (.85,.85,.85,0), mode='nearest').reshape(N,3)
jump = np.linalg.norm(blur-grid, axis=1)
grid += (.7*chroma*np.clip((jump-1)/6, 0, 1))[:, None]*(blur-grid)
measure('4', encode(grid))
# 5. Fit a global mixture blend to actual rendered patches on disjoint nodes.
def candidate(amount):
    return encode(grid+(amount*chroma)[:, None]*(goal-grid))


best = min([0, .2, .4, .6, .8], key=lambda a: measure('fit'+str(a), candidate(a), train))
print('blend', best)
final = candidate(best)
measure('5', final)
(root/'refined.bin').write_bytes(final)

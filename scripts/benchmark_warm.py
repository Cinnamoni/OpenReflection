# SPDX-License-Identifier: GPL-3.0-only
"""Flat-field benchmark at exact LUT knots. Pass original Warm as argument."""
import sys
from hashlib import sha256
from itertools import product
from pathlib import Path
from statistics import mean
from generate_warm import BANK, SOURCE

N = 64**3
SIZE = 24


def read(path, digest):
    data = path.read_bytes()
    if sha256(data).hexdigest() != digest:
        raise ValueError(f'Unexpected table: {path}')
    return data


def palette(data):
    return [data[i:i+3] for i in range(32, 50, 3)]


def patch(data, index):
    inks = palette(data)
    target = data[50+3*index:53+3*index]
    row = [[0.0]*3 for _ in range(SIZE+2)]
    for y in range(SIZE):
        below = [[0.0]*3 for _ in row]
        step = 1 if y % 2 == 0 else -1
        for x in range(1, SIZE+1)[::step]:
            rgb = [max(0, min(255, target[k]+row[x][k])) for k in range(3)]
            key = sum((int(v)//4) << s for v, s in zip(rgb, (12, 6, 0)))
            pick = data[50+3*N+key]
            yield pick
            for k in range(3):
                err = (rgb[k]-inks[pick][k])/16
                row[x+step][k] += 7*err
                below[x-step][k] += 3*err
                below[x][k] += 5*err
                below[x+step][k] += err
        row = below


def luma(rgb):
    return sum(a*b for a, b in zip(rgb, (54, 183, 19)))/256


def measure(data, paper):
    errors, grain, chroma, warmth, shadows, lights = [], [], [], [], [], []
    knots = range(0, 64, 9)
    for r, g, b in product(knots, repeat=3):
        source = [v*255//63 for v in (r, g, b)]
        dots = list(patch(data, r*4096+g*64+b))
        pixels = [paper[n] for n in dots]
        avg = [mean(channel) for channel in zip(*pixels)]
        errors.append(mean(abs(a-b) for a, b in zip(avg, source)))
        grain.append(mean((luma(p)-luma(avg))**2 for p in pixels)**0.5)
        if r == g == b:
            warmth.append(avg[0]-avg[2])
        else:
            chroma.append(max(avg)-min(avg))
        if luma(source) < 48:
            shadows.extend(n in (1, 2) for n in dots)
        if luma(source) > 207:
            lights.extend(n == 0 for n in dots)
    return [round(mean(v), 4) for v in (errors, grain, chroma, warmth, shadows, lights)]


if __name__ == '__main__':
    paper = palette(read(BANK / 'skipper.bin', SOURCE))
    print('RGB MAE, grain, chroma, neutral R-B, shadow W/Y fraction, highlight K fraction')
    for path, digest in [
        (Path(sys.argv[1]), 'e9299fcf2a406426df4326685807d0c81f069545b057c5e76c8c08618e6876ec'),
        (BANK / 'refined.bin', '3c4fdca53a5c0dc8f7131dbae400d73ebb8ddcfab011300cd33a3bc4ef5ed003'),
        (BANK / 'smooth.bin', 'e1c0475e01869d59579099a93854a029eca0eaa34f8361ba986a3ccf97512f34'),
    ]:
        print(path.name, measure(read(path, digest), paper))

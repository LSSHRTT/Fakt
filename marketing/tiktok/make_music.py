"""Musique originale (libre de droits, générée ici) + bruitages calés sur l'animation.

Usage :
  python3 marketing/tiktok/make_music.py sortie.wav 13.5 \
      --whoosh 2.6,8.2 --pop 0.3,0.65,3.9,4.6,5.3,5.7 --impact 11.3 [--seed 1]

Pop électro à 120 BPM en la mineur (Am–F–C–G) : grosse caisse, clap, charleston,
basse pompée, nappe, arpège. Rien n'est échantillonné : aucun droit d'auteur.
"""
import argparse
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

SR = 44100
ap = argparse.ArgumentParser()
ap.add_argument('out'); ap.add_argument('dur', type=float)
ap.add_argument('--whoosh', default=''); ap.add_argument('--pop', default='')
ap.add_argument('--impact', default=''); ap.add_argument('--bpm', type=float, default=120)
ap.add_argument('--seed', type=int, default=1)
a = ap.parse_args()
rng = np.random.default_rng(a.seed)
times = lambda s: [float(x) for x in s.split(',') if x]

N = int(a.dur * SR)
L = np.zeros(N); R = np.zeros(N)
beat = 60 / a.bpm
t_all = np.arange(N) / SR


def lp(x, fc, order=2):
    return sosfilt(butter(order, fc, 'low', fs=SR, output='sos'), x)


def hp(x, fc, order=2):
    return sosfilt(butter(order, fc, 'high', fs=SR, output='sos'), x)


def add(sig, at, gain=1.0, pan=0.0):
    i = int(at * SR)
    if i >= N or i + len(sig) <= 0:
        return
    s = sig[:max(0, N - i)]
    L[i:i + len(s)] += s * gain * (1 - max(0, pan))
    R[i:i + len(s)] += s * gain * (1 + min(0, pan))


def env(n, a_=0.005, d=0.2):
    t = np.arange(n) / SR
    return np.minimum(1, t / a_) * np.exp(-t / d)


def saw(f, n, detune=0.0):
    t = np.arange(n) / SR
    out = np.zeros(n)
    for dt in (-detune, 0, detune):
        ph = (t * f * (1 + dt) + rng.random()) % 1
        out += 2 * ph - 1
    return out / 3


note = lambda m: 440 * 2 ** ((m - 69) / 12)
# Am, F, C, G (une mesure = 4 temps chacune)
chords = [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]]
roots = [45, 41, 48, 43]
bar = 4 * beat
nbars = int(np.ceil(a.dur / bar))

# Pompe (sidechain) : chaque temps, le son « respire »
pump = 1 - 0.65 * np.exp(-((t_all % beat) / 0.09))

pad = np.zeros(N); bass = np.zeros(N); arp = np.zeros(N)
for b in range(nbars):
    c = chords[b % 4]; t0 = b * bar
    n = int(bar * SR)
    p = sum(saw(note(m), n, 0.006) for m in c) / 3
    p *= np.minimum(1, np.arange(n) / (0.08 * SR))
    i = int(t0 * SR); seg = p[:max(0, N - i)]; pad[i:i + len(seg)] += seg
    for k in range(8):  # basse en croches
        nn = int(beat / 2 * SR)
        s = saw(note(roots[b % 4]), nn, 0.003) * env(nn, 0.004, 0.16)
        j = int((t0 + k * beat / 2) * SR); seg = s[:max(0, N - j)]; bass[j:j + len(seg)] += seg
    seq = [c[0] + 12, c[1] + 12, c[2] + 12, c[1] + 12]  # arpège en doubles croches
    for k in range(16):
        nn = int(beat / 4 * SR * 1.6)
        tt = np.arange(nn) / SR
        s = np.sign(np.sin(2 * np.pi * note(seq[k % 4]) * tt)) * 0.5 + np.sin(2 * np.pi * note(seq[k % 4]) * 2 * tt) * 0.3
        s *= env(nn, 0.002, 0.07)
        j = int((t0 + k * beat / 4) * SR); seg = s[:max(0, N - j)]; arp[j:j + len(seg)] += seg

pad = lp(pad, 1800) * pump
bass = lp(bass, 420) * pump
arp = lp(hp(arp, 500), 5200) * pump
# l'arpège n'entre qu'après l'accroche, la basse dès le début
arp *= np.clip((t_all - 2.4) / 0.4, 0, 1)
L += pad * 0.24 + bass * 0.40 + arp * 0.16
R += pad * 0.24 + bass * 0.40
# arpège en écho stéréo
d = int(beat * 0.75 * SR)
R[d:] += arp[:-d] * 0.13; L += np.concatenate([np.zeros(d * 2), arp[:-d * 2]]) * 0.04 if 2 * d < N else 0

# Batterie
kn = int(0.35 * SR); tk = np.arange(kn) / SR
kick = np.sin(2 * np.pi * np.cumsum(45 + 110 * np.exp(-tk / 0.035)) / SR) * env(kn, 0.001, 0.13)
kick += lp(rng.standard_normal(kn), 3000) * env(kn, 0.0005, 0.004) * 0.3
cn = int(0.3 * SR)
clap = hp(lp(rng.standard_normal(cn), 6000), 900) * env(cn, 0.001, 0.07)
hn = int(0.06 * SR)
hat = hp(rng.standard_normal(hn), 7500) * env(hn, 0.0005, 0.018)
nb = int(a.dur / beat) + 1
for k in range(nb):
    t0 = k * beat
    add(kick, t0, 0.6)
    if k % 2 == 1:
        add(clap, t0, 0.32, -0.05); add(clap, t0 + 0.012, 0.22, 0.05)
    add(hat, t0 + beat / 2, 0.16, 0.25)
    if t0 > 2.4:
        add(hat, t0 + beat / 4, 0.07, -0.25); add(hat, t0 + 3 * beat / 4, 0.07, -0.25)

# Bruitages
for w in times(a.whoosh):  # souffle montant qui finit pile sur la transition
    n = int(0.55 * SR); x = rng.standard_normal(n)
    out = np.zeros(n)
    for s0 in range(0, n, 1024):
        fc = 400 + 7000 * (s0 / n) ** 2
        out[s0:s0 + 1024] = lp(x[s0:s0 + 1024], fc, 1)
    out *= np.linspace(0, 1, n) ** 2
    add(out, w - 0.5, 0.35)
for p in times(a.pop):  # « pop » brillant
    n = int(0.12 * SR); tt = np.arange(n) / SR
    s = np.sin(2 * np.pi * (900 + 1400 * np.exp(-tt / 0.02)) * tt) * env(n, 0.001, 0.035)
    add(s, p, 0.22)
for im in times(a.impact):  # montée + impact + cymbale
    n = int(1.2 * SR); tt = np.arange(n) / SR
    rise = hp(rng.standard_normal(n), 2000) * (tt / 1.2) ** 3
    add(rise, im - 1.2, 0.22)
    n2 = int(1.8 * SR)
    boom = np.sin(2 * np.pi * np.cumsum(38 + 90 * np.exp(-np.arange(n2) / SR / 0.05)) / SR) * env(n2, 0.001, 0.5)
    crash = hp(rng.standard_normal(n2), 5000) * env(n2, 0.001, 0.6)
    add(boom, im, 0.9); add(crash, im, 0.18, 0.2); add(crash[::-1][::-1] * 0.0 + crash, im + 0.01, 0.12, -0.2)

# Fondu final + mastering simple
fade = np.clip((a.dur - t_all) / 0.9, 0, 1)
mix = np.stack([L, R], 1) * fade[:, None]
mix = np.tanh(mix * 1.4) / np.tanh(1.4)
mix /= max(1e-9, np.abs(mix).max()) / 0.89
wavfile.write(a.out, SR, (mix * 32767).astype(np.int16))
print(a.out, f'{a.dur}s')

#!/usr/bin/env python3
"""Sintetiza todos os sons da demo (sem arquivos externos).

Uso: python3 tools/gen_audio.py      (escreve .wav em assets/audio/)
Requer apenas numpy. Mono, 16 bits.
"""
import os
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(1234)


def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def env_ad(n, attack=0.005, decay=0.1, sustain_curve=4.0):
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    d = np.exp(-np.maximum(t - attack, 0) / max(decay, 1e-4))
    return a * d


def fast_lowpass(x, cutoff):
    # Versão vetorizada aproximada (média móvel) para sinais longos.
    k = max(1, int(SR / max(cutoff, 1.0) / 2))
    kernel = np.ones(k) / k
    return np.convolve(np.convolve(x, kernel, mode="same"), kernel, mode="same")


def highpass(x, cutoff):
    return x - fast_lowpass(x, cutoff)


def bandpass(x, lo, hi):
    return fast_lowpass(highpass(x, lo), hi)


def noise(n):
    return rng.uniform(-1, 1, n)


def sweep(f0, f1, dur, shape="exp"):
    t = t_axis(dur)
    if shape == "exp":
        f = f0 * (f1 / f0) ** (t / dur)
    else:
        f = f0 + (f1 - f0) * t / dur
    phase = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(phase)


def tone(freq, dur, partials=((1, 1.0),), decay=0.5, attack=0.004):
    t = t_axis(dur)
    s = np.zeros_like(t)
    for mult, amp in partials:
        s += amp * np.sin(2 * np.pi * freq * mult * t)
    return s * env_ad(len(t), attack, decay)


def place(dst, src, at):
    i = int(at * SR)
    end = min(len(dst), i + len(src))
    dst[i:end] += src[: end - i]


def normalize(x, peak=0.85):
    m = np.max(np.abs(x))
    return x if m < 1e-9 else x / m * peak


def fade(x, fin=0.003, fout=0.02):
    n = len(x)
    a = min(n, int(fin * SR))
    b = min(n, int(fout * SR))
    if a > 0:
        x[:a] *= np.linspace(0, 1, a)
    if b > 0:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def save(name, x, peak=0.85, loop=False, gain=None):
    """Com `gain`, multiplica em vez de ajustar pelo pico (sons que tocam juntos
    e precisam manter a proporção entre si)."""
    x = np.asarray(x, dtype=np.float64)
    x = normalize(x, peak) if gain is None else x * gain
    if not loop:
        x = fade(x)
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


# ------------------------------------------------------------------ Efeitos

def sfx_tongue():
    d = 0.13
    s = sweep(500, 1700, d) * env_ad(int(SR * d), 0.002, 0.05)
    n = highpass(noise(int(SR * d)), 1500) * env_ad(int(SR * d), 0.001, 0.03) * 0.6
    return s * 0.7 + n


def sfx_slurp():
    d = 0.3
    t = t_axis(d)
    n = noise(len(t))
    wob = 0.5 + 0.5 * np.sin(2 * np.pi * 28 * t)
    body = bandpass(n, 500, 1600) * wob
    s = sweep(700, 260, d) * 0.4
    return (body + s) * env_ad(len(t), 0.01, 0.12)


def sfx_munch(seed):
    r = np.random.default_rng(seed)
    out = np.zeros(int(SR * 0.36))
    for k in range(3):
        n = int(SR * 0.05)
        burst = bandpass(r.uniform(-1, 1, n), 300, 2600 + r.uniform(-500, 800))
        burst *= env_ad(n, 0.001, 0.012)
        thump = tone(110 + r.uniform(-15, 25), 0.06, ((1, 1.0),), 0.02) * 0.5
        place(out, burst, k * 0.1 + r.uniform(0, 0.02))
        place(out, thump, k * 0.1)
    return out


def sfx_knock():
    a = tone(320, 0.18, ((1, 1.0), (2.3, 0.4)), 0.035)
    n = bandpass(noise(len(a)), 800, 4000) * env_ad(len(a), 0.0005, 0.008) * 0.6
    return a + n


def sfx_frenzy():
    d = 0.9
    t = t_axis(d)
    n = bandpass(noise(len(t)), 800, 5000) * np.linspace(0.2, 1.0, len(t)) * env_ad(len(t), 0.5, 0.4)
    chord = sum(sweep(f, f * 2, d) for f in (330, 415, 494)) * 0.25 * np.linspace(0.1, 1, len(t)) * np.exp(-t * 1.5)
    return n * 0.6 + chord


def sfx_sniff():
    out = np.zeros(int(SR * 0.55))
    for k, at in enumerate((0.0, 0.16, 0.3)):
        n = int(SR * 0.09)
        b = bandpass(noise(n), 900, 4500) * np.sin(np.linspace(0, np.pi, n)) ** 2
        place(out, b * (1.0 - k * 0.15), at)
    return out


def sfx_dig():
    d = 0.16
    n = int(SR * d)
    grit = bandpass(noise(n), 200, 2200) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 45 * t_axis(d))))
    return grit * env_ad(n, 0.004, 0.06)


def sfx_burst():
    d = 0.9
    out = np.zeros(int(SR * d))
    place(out, tone(70, 0.4, ((1, 1.0), (2, 0.3)), 0.12) * 1.2, 0.0)
    spray = bandpass(noise(int(SR * 0.8)), 400, 5000) * env_ad(int(SR * 0.8), 0.01, 0.25)
    place(out, spray * 0.7, 0.02)
    for k in range(6):
        place(out, tone(1800 + k * 140, 0.05, ((1, 1),), 0.015) * 0.15, 0.1 + k * 0.07)
    return out


def sfx_tremor():
    d = 1.4
    t = t_axis(d)
    boom = sweep(70, 32, d) * np.exp(-t * 2.2)
    rumble = fast_lowpass(noise(len(t)), 180) * np.exp(-t * 1.6) * 3.0
    crack = bandpass(noise(len(t)), 500, 3000) * env_ad(len(t), 0.001, 0.05) * 0.5
    return boom + rumble + crack


def sfx_step(seed):
    r = np.random.default_rng(seed)
    d = 0.14
    n = int(SR * d)
    rustle = highpass(r.uniform(-1, 1, n), 1800) * env_ad(n, 0.008, 0.04)
    thump = tone(90 + r.uniform(-10, 10), d, ((1, 1),), 0.03) * 0.5
    return rustle * 0.7 + thump


def bell(freq, dur, decay):
    return tone(freq, dur, ((1, 1.0), (2.0, 0.35), (3.01, 0.15), (4.2, 0.06)), decay, 0.003)


def sfx_point():
    out = np.zeros(int(SR * 1.3))
    for k, f in enumerate((523.25, 659.25, 783.99, 1046.5)):
        place(out, bell(f, 0.9, 0.35), k * 0.09)
    place(out, bell(1318.5, 1.0, 0.5) * 0.6, 0.38)
    return out


def sfx_upgrade():
    out = np.zeros(int(SR * 1.2))
    for f in (392.0, 493.88, 587.33, 783.99):
        place(out, bell(f, 1.1, 0.5) * 0.7, 0.0)
    for k in range(5):
        place(out, bell(1567.98 * (1 + k * 0.12), 0.3, 0.1) * 0.25, 0.15 + k * 0.05)
    return out


def sfx_deny():
    a = tone(220, 0.12, ((1, 1), (3, 0.3)), 0.06)
    b = tone(165, 0.14, ((1, 1), (3, 0.3)), 0.07)
    out = np.zeros(int(SR * 0.28))
    place(out, a, 0)
    place(out, b, 0.11)
    return out


def drum(freq, dur=0.35):
    t = t_axis(dur)
    body = np.sin(2 * np.pi * np.cumsum(freq * (1 + 1.5 * np.exp(-t * 30))) / SR) * np.exp(-t * 9)
    skin = bandpass(noise(len(t)), 300, 3000) * np.exp(-t * 40) * 0.4
    return body + skin


def shaker(dur):
    n = int(SR * dur)
    return highpass(noise(n), 3500) * env_ad(n, 0.01, dur * 0.4)


def sfx_wave():
    out = np.zeros(int(SR * 1.5))
    for k, (at, f) in enumerate(((0.0, 110), (0.22, 110), (0.44, 82), (0.8, 98))):
        place(out, drum(f) * (1.0 if k != 2 else 1.2), at)
    for k in range(8):
        place(out, shaker(0.08) * 0.35, 0.05 + k * 0.11)
    return out


def sfx_complete():
    out = np.zeros(int(SR * 3.0))
    notes = (392.0, 493.88, 587.33, 783.99, 987.77)
    for k, f in enumerate(notes):
        place(out, pluck(f, 1.6) * 0.6, k * 0.12)
    for f in (523.25, 659.25, 783.99, 1046.5):
        place(out, bell(f, 2.0, 0.9) * 0.5, 0.7)
    place(out, drum(98, 0.5), 0.7)
    return out


def sfx_chamber():
    out = np.zeros(int(SR * 1.0))
    for k, f in enumerate((659.25, 830.61, 987.77)):
        place(out, bell(f, 0.8, 0.3) * 0.8, k * 0.07)
    return out


def sfx_nest_clean():
    out = np.zeros(int(SR * 2.2))
    for k, f in enumerate((523.25, 659.25, 783.99, 1046.5, 1318.5)):
        place(out, pluck(f, 1.4) * 0.5, k * 0.1)
        place(out, bell(f, 1.2, 0.5) * 0.35, k * 0.1 + 0.02)
    for k in range(8):
        place(out, shaker(0.08) * 0.2, 0.5 + k * 0.12)
    return out


def sfx_queen():
    out = np.zeros(int(SR * 2.6))
    place(out, drum(82, 0.6) * 1.1, 0.0)
    for k, f in enumerate((392.0, 493.88, 587.33, 783.99, 987.77, 1174.66)):
        place(out, bell(f, 1.6, 0.7) * 0.55, 0.12 + k * 0.09)
    for f in (392.0, 493.88, 587.33):
        place(out, tone(f * 0.5, 2.0, ((1, 1.0), (2, 0.4), (3, 0.2)), 1.0, 0.02) * 0.35, 0.7)
    return out


def sfx_ui_hover():
    return tone(1700, 0.05, ((1, 1),), 0.012)


def sfx_ui_click():
    out = tone(900, 0.09, ((1, 1), (2, 0.3)), 0.02)
    place(out, tone(1350, 0.06, ((1, 1),), 0.01) * 0.5, 0.0)
    return out


def sfx_ui_open():
    d = 0.35
    n = bandpass(noise(int(SR * d)), 600, 3000) * np.sin(np.linspace(0, np.pi, int(SR * d)))
    return n * 0.6 + bell(880, d, 0.12) * 0.3


# ------------------------------------------------------------- Violão (KS)

def sfx_growl():
    """Barriga roncando: tom grave que oscila, com borbulhas."""
    d = 1.7
    n = int(SR * d)
    t = t_axis(d)
    f = 85 + 25 * np.sin(2 * np.pi * 1.3 * t) + 15 * np.sin(2 * np.pi * 3.7 * t)
    phase = 2 * np.pi * np.cumsum(f) / SR
    body = np.sin(phase) * 0.6 + np.sin(phase * 2.03) * 0.25
    am = 0.55 + 0.45 * np.sin(2 * np.pi * 6.5 * t) ** 2
    env = np.minimum(1.0, t / 0.15) * np.exp(-(((t - 0.9) / 0.8) ** 2))
    out = body * am * env + fast_lowpass(noise(n), 160) * 2.5 * env
    for k in range(5):
        blub = sweep(140 + k * 20, 70, 0.12) * np.exp(-t_axis(0.12) * 18)
        place(out, blub * 0.5, 0.2 + k * 0.27)
    return out


def sfx_crack():
    """Tronco quebrando: estalo seco, madeira rachando e um baque."""
    out = np.zeros(int(SR * 1.1))
    snap_n = int(SR * 0.08)
    place(out, bandpass(noise(snap_n), 1200, 6000) * env_ad(snap_n, 0.001, 0.03), 0.0)
    for k in range(7):
        cn = int(SR * 0.05)
        place(out, bandpass(noise(cn), 800 + k * 150, 4000) * env_ad(cn, 0.001, 0.02) * 0.6, 0.05 + k * 0.045)
    place(out, tone(90, 0.5, ((1, 1.0), (2, 0.35)), 0.15) * 1.1, 0.12)
    rn = int(SR * 0.7)
    place(out, fast_lowpass(noise(rn), 300) * env_ad(rn, 0.01, 0.25) * 2.0, 0.12)
    return out


def pluck(freq, dur, bright=0.5, decay=0.996):
    """Corda dedilhada (Karplus-Strong), vetorizada por blocos."""
    n = int(SR * dur)
    period = int(round(SR / freq))
    if period < 2:
        period = 2
    out = np.zeros(n + period)
    seed = rng.uniform(-1, 1, period)
    # Suaviza o ataque (dedo, não palheta).
    for _ in range(int((1 - bright) * 4) + 1):
        seed = 0.5 * (seed + np.roll(seed, 1))
    out[:period] = seed
    k = period
    while k < n + period:
        prev = out[k - period:k]
        nxt = 0.5 * (prev + np.concatenate(([out[k - period - 1] if k - period - 1 >= 0 else 0.0], prev[:-1])))
        m = min(period, n + period - k)
        out[k:k + m] = nxt[:m] * decay
        k += period
    res = out[period:period + n]
    return res * env_ad(n, 0.002, dur * 0.6)


def string(freq, dur, bright=0.5, decay=0.996):
    """`pluck` afinado: ela só faz períodos inteiros e, no agudo, saía até quase um
    semitom abaixo. Aqui a corda é esticada até a nota certa."""
    period = max(2, int(round(SR / freq)))
    ratio = freq * (period + 0.5) / SR  # a média da corda soma meio passo
    n = int(SR * dur)
    x = pluck(SR / period, dur * ratio + 0.01, bright, decay)
    # Solta a corda aos poucos no fim: cortada de uma vez, ela estala.
    return fade(np.interp(np.arange(n) * ratio, np.arange(len(x)), x), 0.0, min(0.25, dur * 0.2))


BEAT = 60.0 / 84
# Acordes do violão: baixo e vozes, em região média.
CMAJ7 = (130.81, (329.63, 392.0, 493.88, 659.25))
AM7 = (110.0, (329.63, 392.0, 523.25, 659.25))
DM7 = (146.83, (349.23, 440.0, 523.25, 698.46))
G7 = (98.0, (349.23, 392.0, 493.88, 587.33))
FMAJ7 = (87.31, (329.63, 440.0, 523.25, 659.25))
EM7 = (82.41, (329.63, 392.0, 493.88, 587.33))
C, D, E, G, A, B = 523.25, 587.33, 659.25, 783.99, 880.0, 987.77


def bossa_bar(out, t0, bass, chord):
    """Um compasso: baixo no 1 e no 3, acordes sincopados e ganzá suave."""
    place(out, string(bass, 1.6, 0.3, 0.997) * 0.9, t0)
    place(out, string(bass * 1.5, 1.2, 0.3, 0.997) * 0.6, t0 + 2 * BEAT)
    for off in (0.5, 1.5, 2.5, 3.5):
        for j, f in enumerate(chord):
            place(out, string(f, 1.0, 0.45, 0.994) * 0.32, t0 + off * BEAT + j * 0.012)
    for k in range(8):
        place(out, shaker(0.07) * (0.05 if k % 2 else 0.08), t0 + k * 0.5 * BEAT)


def arpeggio_bar(out, t0, bass, chord):
    """Um compasso calmo: baixo e as cordas do acorde uma a uma, subindo e descendo."""
    place(out, string(bass, 2.6, 0.3, 0.998) * 0.9, t0)
    for k, j in enumerate((0, 1, 2, 3, 2, 1, 2)):
        place(out, string(chord[j], 1.8, 0.45, 0.997) * 0.42, t0 + (k + 1) * 0.5 * BEAT)


def music(bars, bar_fn, melody=(), volume=0.25):
    """Um trecho de violão que começa e termina sozinho: os compassos, um acorde
    final solto e silêncio. `melody` é (tempo em batidas, nota)."""
    end = len(bars) * 4 * BEAT
    out = np.zeros(int(SR * (end + 4.5)))
    for i, (bass, chord) in enumerate(bars[:-1]):
        bar_fn(out, i * 4 * BEAT, bass, chord)
    bass, chord = bars[-1]
    t0 = (len(bars) - 1) * 4 * BEAT
    place(out, string(bass, 4.0, 0.3, 0.998) * 0.9, t0)
    for j, f in enumerate(chord):
        place(out, string(f, 4.0, 0.45, 0.998) * 0.4, t0 + 0.03 + j * 0.05)
    for beat, f in melody:
        place(out, string(f, 1.4, 0.7, 0.996) * volume, beat * BEAT)
    return fade(fast_lowpass(out[:int(SR * (t0 + 4.6))], 6000), 0.003, 0.8)


def music_bossa():
    # Cmaj7 - Am7 - Dm7 - G7 (2x), com uma nota solta em cada segundo compasso.
    bars = [CMAJ7, AM7, DM7, G7] * 2 + [CMAJ7]
    return music(bars, bossa_bar, [(i * 4 + 3.25, bars[i][1][-1] * 2) for i in (1, 3, 5, 7)])


def music_varanda():
    bars = [FMAJ7, EM7, DM7, CMAJ7, FMAJ7, EM7, DM7, G7, CMAJ7]
    notes = [(2.5, A), (3.0, G), (6.5, G), (7.0, E), (10.5, A), (11.0, G), (11.5, E), (14.0, D),
             (18.5, C * 2), (19.0, A), (22.5, B), (23.0, G), (26.0, A), (27.5, G), (30.0, D), (31.0, E)]
    return music(bars, bossa_bar, notes)


def music_dedilhado():
    return music([AM7, FMAJ7, CMAJ7, EM7, AM7, FMAJ7, G7, CMAJ7], arpeggio_bar)


def music_estrada():
    notes = [(1.0, E), (2.0, G), (3.0, A), (5.0, G), (7.0, E), (9.0, D), (10.0, E), (11.0, G), (13.0, E),
             (17.0, A), (18.0, C * 2), (19.0, A), (21.0, G), (23.0, E), (25.0, D), (26.0, E), (27.0, D)]
    return music([CMAJ7, AM7, FMAJ7, CMAJ7, DM7, EM7, G7, CMAJ7], arpeggio_bar, notes, 0.4)


# --------------------------------------------------------------- Ambiente

def amb_cerrado():
    """Fundo contínuo (vento e grilos). Pássaros e cigarras tocam soltos por cima."""
    dur = 34.0
    n = int(SR * dur)
    t = np.arange(n) / SR
    out = np.zeros(n)
    # Vento: ruído grave com rajadas lentas.
    wind = fast_lowpass(noise(n), 400)
    gust = 0.62 + 0.28 * np.sin(2 * np.pi * t / dur * 3) * np.sin(2 * np.pi * t / dur * 4 + 1.0)
    out += wind * gust * 0.9
    # Grilos: trios de cricri.
    for k in range(int(dur / 0.9)):
        at = k * 0.9 + rng.uniform(0, 0.2)
        for j in range(3):
            place(out, tone(4300 + rng.uniform(-80, 80), 0.035, ((1, 1),), 0.012) * 0.12, at + j * 0.06)
    # Emenda suave do loop (soma em potência: o vento não afunda no meio dela).
    x = int(SR * 2.0)
    ramp = np.linspace(0, np.pi / 2, x)
    out[:x] = out[:x] * np.sin(ramp) + out[-x:] * np.cos(ramp)
    return out[:-x]


def cicadas(length, carrier):
    """Cigarras: zumbido modulado que cresce e some."""
    n = int(SR * length)
    t = np.arange(n) / SR
    buzz = bandpass(noise(n), carrier - 900, carrier + 900)
    am = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 95 * t))
    return buzz * am * np.sin(np.pi * t / length) ** 1.5 * 0.28


def bird(notes):
    """Pássaro ao longe. Cada nota: (início, duração, tom inicial, tom final, força)."""
    out = np.zeros(int(SR * (max(at + d for at, d, _, _, _ in notes) + 0.05)))
    for at, d, f0, f1, amp in notes:
        whistle = sweep(f0, f1, d) * env_ad(int(SR * d), 0.03, d * 0.42)
        place(out, fade(whistle, 0.003, d * 0.2) * amp, at)
    return out


def sfx_flutter():
    """Bater de asas curto da tanajura passando (toca de vez em quando, não em loop)."""
    dur = 0.45
    n = int(SR * dur)
    t = t_axis(dur)
    # Asas a ~95 Hz, caindo um pouco (ela passa e se afasta).
    f = 100.0 - 12.0 * t / dur
    phase = 2 * np.pi * np.cumsum(f) / SR
    beat = 0.5 + 0.5 * np.sin(phase)
    air = bandpass(noise(n), 250, 1300) * beat ** 2 * 0.9
    body = (np.sin(phase) + 0.35 * np.sin(2 * phase)) * 0.25
    x = air + body
    # Chega e vai embora devagar.
    env = np.sin(np.pi * t / dur) ** 1.5
    return fast_lowpass(x * env, 1500)


def sfx_snaps(pops):
    """Estalinhos da lambida grande: `pops` casquinhas quebrando, espalhadas."""
    dur = 0.2 + pops * 0.035
    out = np.zeros(int(SR * (dur + 0.06)))
    for k in range(pops):
        n = int(SR * 0.045)
        crack = bandpass(noise(n), 900, 3200) * env_ad(n, 0.0008, 0.004)
        body = tone(rng.uniform(700, 1500), 0.045, ((1, 1.0),), 0.007, 0.0008) * 0.5
        at = dur * (k + rng.uniform(0.0, 0.8)) / pops
        place(out, (crack + body) * rng.uniform(0.5, 1.0), at)
    return out


# Sons com semente própria: refazer ou mudar um não muda os
# outros. Nome: (semente, função que gera, opções de save).
OWN_SEED = {
    "snaps_a_1": (401, lambda: sfx_snaps(4), {"peak": 0.6}),
    "snaps_a_2": (402, lambda: sfx_snaps(4), {"peak": 0.6}),
    "snaps_b_1": (701, lambda: sfx_snaps(7), {"peak": 0.6}),
    "snaps_b_2": (702, lambda: sfx_snaps(7), {"peak": 0.6}),
    "snaps_c_1": (1101, lambda: sfx_snaps(11), {"peak": 0.6}),
    "snaps_c_2": (1102, lambda: sfx_snaps(11), {"peak": 0.6}),
    "flutter": (1234, sfx_flutter, {"peak": 0.6}),
    # O fundo, as cigarras e os pássaros no mesmo ganho: guardam a proporção.
    "amb_cerrado": (2000, amb_cerrado, {"gain": 1.18, "loop": True}),
    "cicada_1": (2001, lambda: cicadas(9.0, 4800), {"gain": 1.18}),
    "cicada_2": (2002, lambda: cicadas(10.0, 5600), {"gain": 1.18}),
    "cicada_3": (2003, lambda: cicadas(6.5, 5200), {"gain": 1.18}),
    # Dois assobios que descem.
    "bird_1": (0, lambda: bird([(0, 0.35, 2600, 1500, 0.18), (0.45, 0.3, 2900, 1700, 0.14)]), {"gain": 1.18}),
    # Três notas, a do meio mais alta.
    "bird_2": (0, lambda: bird([(0, 0.16, 2100, 2300, 0.13), (0.22, 0.14, 2700, 2900, 0.17),
                                (0.42, 0.34, 2400, 1900, 0.16)]), {"gain": 1.18}),
    # Pio grave e espaçado, de pomba.
    "bird_3": (0, lambda: bird([(0, 0.4, 640, 700, 0.15), (0.6, 0.55, 700, 600, 0.17)]), {"gain": 1.18}),
    # Notas curtas repetidas, que aceleram e caem.
    "bird_4": (0, lambda: bird([(0.16 * k - 0.006 * k * k, 0.09, 3300 - 90 * k, 2900 - 90 * k, 0.15 - 0.01 * k)
                                for k in range(8)]), {"gain": 1.18}),
    # Um assobio que sobe, e a resposta.
    "bird_5": (0, lambda: bird([(0, 0.4, 1600, 2400, 0.16), (0.7, 0.25, 2500, 2100, 0.13)]), {"gain": 1.18}),
    "music_1": (3001, music_bossa, {"gain": 1.0}),
    "music_2": (3002, music_varanda, {"gain": 1.0}),
    "music_3": (3003, music_dedilhado, {"gain": 1.0}),
    "music_4": (3004, music_estrada, {"gain": 1.0}),
}


def save_own(name):
    global rng
    seed, fn, options = OWN_SEED[name]
    before = rng
    rng = np.random.default_rng(seed)
    save(name, fn(), **options)
    rng = before


def main():
    os.makedirs(OUT, exist_ok=True)
    save("tongue", sfx_tongue())
    save("slurp", sfx_slurp())
    for i in range(1, 4):
        save("munch_%d" % i, sfx_munch(10 + i))
    save("knock", sfx_knock())
    save("frenzy", sfx_frenzy())
    save("sniff", sfx_sniff())
    save("dig", sfx_dig())
    save("burst", sfx_burst())
    save("tremor", sfx_tremor())
    for i in range(1, 5):
        save("step_%d" % i, sfx_step(40 + i), 0.6)
    save("point", sfx_point())
    save("upgrade", sfx_upgrade())
    save("deny", sfx_deny(), 0.6)
    save("wave", sfx_wave())
    save("complete", sfx_complete())
    save("ui_hover", sfx_ui_hover(), 0.4)
    save("ui_click", sfx_ui_click(), 0.6)
    save("ui_open", sfx_ui_open(), 0.6)
    # Aqui o ambiente e a música usavam estes sorteios; pular mantém iguais os
    # sons de baixo.
    rng.bit_generator.advance(1055862)
    save("chamber", sfx_chamber(), 0.7)
    save("nest_clean", sfx_nest_clean(), 0.8)
    save("queen", sfx_queen(), 0.85)
    # Sons novos sempre no fim: assim os anteriores continuam idênticos.
    save("growl", sfx_growl(), 0.8)
    save("crack", sfx_crack(), 0.85)
    for name in OWN_SEED:
        save_own(name)
    print("sons gerados em", os.path.abspath(OUT))


if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1:
        # Só alguns sons: python3 tools/gen_audio.py flutter
        os.makedirs(OUT, exist_ok=True)
        for name in sys.argv[1:]:
            if name in OWN_SEED:
                save_own(name)
            else:
                save(name, globals()["sfx_" + name]())
    else:
        main()

#!/usr/bin/env python3
"""Genera los efectos de sonido y la musica originales de Nexus Arena.

Todo el audio del juego sale de este script: sintesis procedural con
numpy, sin muestras de terceros. Volver a ejecutarlo reproduce los mismos
archivos (semilla fija).

Uso:  python3 tools/audio/generate_audio.py
Requiere numpy y, para la musica en .ogg, ffmpeg con libvorbis.
"""
import os
import subprocess
import wave

import numpy as np

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SFX_DIR = os.path.join(ROOT, "audio", "sfx")
MUSIC_DIR = os.path.join(ROOT, "audio", "music")
rng = np.random.default_rng(7)


# ---------------------------------------------------------------- utilidades
def t_axis(seconds):
    return np.arange(int(SR * seconds)) / SR


def env_adsr(n, a=0.005, d=0.05, s=0.6, r=0.1):
    a_n, d_n, r_n = int(a * SR), int(d * SR), int(r * SR)
    s_n = max(n - a_n - d_n - r_n, 0)
    e = np.concatenate([
        np.linspace(0, 1, a_n, endpoint=False),
        np.linspace(1, s, d_n, endpoint=False),
        np.full(s_n, s),
        np.linspace(s, 0, r_n),
    ])
    return np.pad(e, (0, max(n - len(e), 0)))[:n]


def env_exp(n, decay):
    return np.exp(-np.arange(n) / SR / decay)


def sweep(f0, f1, seconds, shape="sine"):
    t = t_axis(seconds)
    f = f0 * (f1 / f0) ** (t / seconds)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return osc(ph, shape)


def osc(phase, shape="sine"):
    if shape == "sine":
        return np.sin(phase)
    if shape == "square":
        return np.sign(np.sin(phase)) * 0.6
    if shape == "saw":
        return 2 * ((phase / (2 * np.pi)) % 1.0) - 1
    if shape == "tri":
        return 2 * np.abs(2 * ((phase / (2 * np.pi)) % 1.0) - 1) - 1
    raise ValueError(shape)


def tone(freq, seconds, shape="sine"):
    return osc(2 * np.pi * freq * t_axis(seconds), shape)


def noise(seconds):
    return rng.uniform(-1, 1, int(SR * seconds))


def lowpass(x, cutoff):
    """Filtro de un polo, suficiente para suavizar ruido y ondas."""
    alpha = 1 - np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def delay(x, seconds, feedback=0.35, wet=0.3, repeats=4):
    d = int(seconds * SR)
    out = np.pad(x, (0, d * repeats))
    for k in range(1, repeats + 1):
        out[d * k : d * k + len(x)] += x * wet * feedback ** (k - 1)
    return out


def normalize(x, peak=0.89):
    m = np.max(np.abs(x))
    return x if m == 0 else x / m * peak


def fade_out(x, seconds=0.01):
    n = min(int(seconds * SR), len(x))
    x = x.copy()
    x[-n:] *= np.linspace(1, 0, n)
    return x


def write_wav(path, x, peak=0.89):
    x = fade_out(normalize(x, peak))
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


# ---------------------------------------------------------------- efectos
def sfx_library():
    s = {}
    # UI: toques cortos y limpios, que no cansen tras cien pulsaciones.
    n = int(0.07 * SR)
    s["ui_click"] = tone(1320, 0.07, "tri")[:n] * env_exp(n, 0.018) + tone(2640, 0.07)[:n] * env_exp(n, 0.008) * 0.3
    s["ui_back"] = sweep(900, 520, 0.11, "tri") * env_exp(int(0.11 * SR), 0.04)
    conf = [tone(f, 0.09, "tri") * env_exp(int(0.09 * SR), 0.05) for f in (784, 1175)]
    s["ui_confirm"] = np.concatenate([conf[0], conf[1] * 1.1, np.zeros(int(0.05 * SR))])
    s["ui_select"] = sweep(600, 1000, 0.08, "sine") * env_exp(int(0.08 * SR), 0.035)
    s["ui_pause"] = mix(tone(523, 0.18, "tri") * env_exp(int(0.18 * SR), 0.06),
                        np.pad(tone(392, 0.2, "tri") * env_exp(int(0.2 * SR), 0.07), (int(0.06 * SR), 0)))
    s["ui_error"] = (tone(180, 0.16, "square") + tone(190, 0.16, "square")) * env_adsr(int(0.16 * SR), 0.003, 0.03, 0.5, 0.05) * 0.5

    # Combate generico
    nh = int(0.16 * SR)
    s["hit"] = mix(lowpass(noise(0.16), 3500) * env_exp(nh, 0.03),
                   sweep(220, 70, 0.16, "sine") * env_exp(nh, 0.05) * 1.2)
    s["hit_player"] = mix(lowpass(noise(0.22), 1600) * env_exp(int(0.22 * SR), 0.05),
                          sweep(140, 45, 0.22, "sine") * env_exp(int(0.22 * SR), 0.08) * 1.4)
    nd = int(0.9 * SR)
    s["death"] = mix(sweep(300, 40, 0.9, "saw") * env_exp(nd, 0.3) * 0.5,
                     lowpass(noise(0.9), 900) * env_exp(nd, 0.25))
    s["ability_ready"] = mix(tone(1568, 0.12, "sine") * env_exp(int(0.12 * SR), 0.04) * 0.6,
                             np.pad(tone(2093, 0.15) * env_exp(int(0.15 * SR), 0.05) * 0.5, (int(0.04 * SR), 0)))
    s["heal"] = mix(*[np.pad(tone(f, 0.3, "sine") * env_adsr(int(0.3 * SR), 0.02, 0.1, 0.4, 0.15), (int(i * 0.05 * SR), 0))
                      for i, f in enumerate((523, 659, 784, 1047))])

    # Lanzamientos genericos por tipo de apuntado (respaldo).
    s["cast_target"] = mix(sweep(500, 1400, 0.14, "saw") * env_exp(int(0.14 * SR), 0.05) * 0.4,
                           highpass(noise(0.14), 2000) * env_exp(int(0.14 * SR), 0.04) * 0.5)
    s["cast_ground"] = mix(sweep(200, 600, 0.3, "tri") * env_adsr(int(0.3 * SR), 0.05, 0.1, 0.5, 0.1),
                           lowpass(noise(0.3), 1200) * env_adsr(int(0.3 * SR), 0.1, 0.1, 0.4, 0.1) * 0.6)
    s["cast_self"] = mix(sweep(300, 900, 0.35, "sine") * env_adsr(int(0.35 * SR), 0.05, 0.1, 0.6, 0.15),
                         sweep(450, 1350, 0.35, "sine") * env_adsr(int(0.35 * SR), 0.05, 0.1, 0.4, 0.15) * 0.5)

    # Shadow Mage: sonidos propios por id de habilidad (cast_<id>).
    nd2 = int(0.22 * SR)
    dart = sweep(1800, 380, 0.22, "saw") * env_exp(nd2, 0.07) * 0.35
    s["cast_shadow_dart"] = delay(mix(dart, highpass(noise(0.22), 3000) * env_exp(nd2, 0.03) * 0.5), 0.07, 0.3, 0.25, 2)
    nn = int(0.6 * SR)
    nova = mix(sweep(90, 45, 0.6, "sine") * env_exp(nn, 0.25) * 1.2,
               lowpass(noise(0.6), 700) * env_adsr(nn, 0.01, 0.2, 0.3, 0.3),
               tone(110, 0.6, "saw") * env_exp(nn, 0.15) * 0.15)
    s["cast_umbral_nova"] = nova
    nm = int(0.5 * SR)
    wob = np.sin(2 * np.pi * 9 * t_axis(0.5)) * 40
    mark = osc(2 * np.pi * np.cumsum(330 + wob) / SR, "tri") * env_adsr(nm, 0.02, 0.1, 0.5, 0.25) * 0.6
    s["cast_mark_of_decay"] = delay(mix(mark, osc(2 * np.pi * np.cumsum(311 + wob) / SR, "tri") * env_adsr(nm, 0.02, 0.1, 0.5, 0.25) * 0.5), 0.12, 0.4, 0.3, 3)

    # Partida
    beep = lambda f, d=0.12: tone(f, d, "square") * env_adsr(int(d * SR), 0.003, 0.02, 0.6, 0.05) * 0.5
    s["countdown"] = beep(660)
    s["fight"] = mix(beep(990, 0.35), np.pad(lowpass(noise(0.3), 2500) * env_exp(int(0.3 * SR), 0.08) * 0.6, (0, 0)))
    notes_v = [(523, 0.0), (659, 0.1), (784, 0.2), (1047, 0.32)]
    s["victory"] = mix(*[np.pad(tone(f, 0.6, "tri") * env_adsr(int(0.6 * SR), 0.01, 0.1, 0.5, 0.35) * 0.6, (int(o * SR), 0))
                         for f, o in notes_v], np.pad(tone(1568, 0.8) * env_exp(int(0.8 * SR), 0.3) * 0.2, (int(0.32 * SR), 0)))
    notes_d = [(392, 0.0), (370, 0.22), (311, 0.44), (262, 0.7)]
    s["defeat"] = mix(*[np.pad(tone(f, 0.7, "saw") * env_adsr(int(0.7 * SR), 0.02, 0.2, 0.4, 0.3) * 0.25, (int(o * SR), 0))
                        for f, o in notes_d])
    return s


# ---------------------------------------------------------------- musica
NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6,
        "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def midi(name, octave):
    return 12 * (octave + 1) + NOTE[name]


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def place(buf, x, start):
    i = int(start * SR)
    if i >= len(buf):
        return
    end = min(i + len(x), len(buf))
    buf[i:end] += x[: end - i]
    # Lo que sobresale vuelve al principio: el bucle queda sin cortes.
    rest = x[end - i :]
    if len(rest):
        buf[: len(rest)] += rest


def chord_triad(root, minor):
    return [root, root + (3 if minor else 4), root + 7]


def render_pad(notes, seconds, bright=900):
    n = int(seconds * SR)
    t = t_axis(seconds)
    x = np.zeros(n)
    for m in notes:
        for det in (-0.12, 0.12):
            x += osc(2 * np.pi * hz(m + det) * t, "saw")
    x = lowpass(x, bright)
    return x * env_adsr(n, 0.4, 0.2, 0.85, 0.5) / len(notes)


def kick():
    n = int(0.3 * SR)
    return sweep(150, 42, 0.3, "sine") * env_exp(n, 0.09) * 1.3


def snare():
    n = int(0.2 * SR)
    return mix(highpass(noise(0.2), 900) * env_exp(n, 0.05) * 0.8, tone(190, 0.2) * env_exp(n, 0.04) * 0.5)


def hat(open_=False):
    d = 0.18 if open_ else 0.05
    n = int(d * SR)
    return highpass(noise(d), 7000) * env_exp(n, d / 3) * 0.35


def pluck(m, seconds, shape="saw", cutoff=2400, decay=0.12):
    n = int(seconds * SR)
    return lowpass(tone(hz(m), seconds, shape), cutoff) * env_exp(n, decay)


def song_menu():
    bpm = 84
    beat = 60 / bpm
    bar = beat * 4
    prog = [("A", True), ("F", False), ("C", False), ("G", False), ("A", True), ("F", False), ("D", True), ("E", False)]
    total = bar * len(prog)
    buf = np.zeros(int(total * SR))
    for i, (name, minor) in enumerate(prog):
        root = midi(name, 3)
        triad = chord_triad(root, minor)
        place(buf, render_pad(triad + [root + 12], bar, 700) * 0.5, i * bar)
        place(buf, tone(hz(root - 12), bar, "sine") * env_adsr(int(bar * SR), 0.1, 0.3, 0.7, 0.4) * 0.35, i * bar)
        # Arpegio suave tipo campana
        arp = [triad[0] + 12, triad[1] + 12, triad[2] + 12, triad[1] + 24]
        for k in range(8):
            m = arp[k % 4]
            note = tone(hz(m), beat * 1.5, "sine") * env_exp(int(beat * 1.5 * SR), 0.35) * 0.12
            place(buf, note, i * bar + k * beat / 2)
    echoed = delay(buf, beat * 0.75, 0.45, 0.22, 5)
    loop = echoed[: len(buf)].copy()
    loop[: len(echoed) - len(buf)] += echoed[len(buf) :]
    return normalize(loop, 0.7)


def song_battle():
    bpm = 132
    beat = 60 / bpm
    bar = beat * 4
    prog = [("D", True), ("Bb", False), ("C", False), ("A", True)] * 2 + [("G", True), ("Bb", False), ("A", False), ("A", False)]
    total = bar * len(prog)
    buf = np.zeros(int(total * SR))
    k, sn, hc, ho = kick(), snare(), hat(), hat(True)
    lead_pattern = [0, 7, 12, 7, 3, 7, 10, 7]
    for i, (name, minor) in enumerate(prog):
        t0 = i * bar
        root = midi(name, 2)
        triad = chord_triad(root, minor)
        # Bateria
        for b in range(4):
            place(buf, k * 0.9, t0 + b * beat)
            if b in (1, 3):
                place(buf, sn * 0.7, t0 + b * beat)
            place(buf, hc, t0 + b * beat + beat / 2)
        place(buf, ho * 0.8, t0 + 3.5 * beat)
        if i % 4 == 3:
            for f in range(4):
                place(buf, sn * 0.35, t0 + 3 * beat + f * beat / 4)
        # Bajo en corcheas
        for e in range(8):
            m = root if e % 4 != 3 else root + 7
            place(buf, pluck(m, beat / 2, "saw", 700, 0.09) * 0.55, t0 + e * beat / 2)
        # Pad
        place(buf, render_pad([m + 12 for m in triad], bar, 1400) * 0.22, t0)
        # Arpegio principal en semicorcheas
        if i >= 2:
            third = 3 if minor else 4
            for s in range(16):
                step = lead_pattern[s % 8]
                if step == 3:
                    step = third
                m = root + 24 + step
                place(buf, pluck(m, beat / 4, "square", 3200, 0.05) * 0.16, t0 + s * beat / 4)
    return normalize(buf, 0.8)


def write_ogg(path, x):
    tmp = path + ".tmp.wav"
    write_wav(tmp, x, 0.8)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", path], check=True)
    os.remove(tmp)


def main():
    os.makedirs(SFX_DIR, exist_ok=True)
    os.makedirs(MUSIC_DIR, exist_ok=True)
    for name, data in sfx_library().items():
        write_wav(os.path.join(SFX_DIR, name + ".wav"), data)
        print("sfx", name)
    write_ogg(os.path.join(MUSIC_DIR, "menu_theme.ogg"), song_menu())
    print("music menu_theme")
    write_ogg(os.path.join(MUSIC_DIR, "battle_theme.ogg"), song_battle())
    print("music battle_theme")


if __name__ == "__main__":
    main()

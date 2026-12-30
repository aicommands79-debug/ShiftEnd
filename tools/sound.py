"""Render Sector 04's mechanical and creature Foley with the Python standard library.

Run 'python tools/sound.py' from any directory. All sources are synthesized from
noise, resonators, impact transients, airflow and motor or throat models.
"""

from array import array
from math import cos, exp, log10, pi, sin, sqrt, tanh, tau
from pathlib import Path
import random
from struct import pack
from sys import byteorder

RATE = 32000
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
rng = random.Random(78713)


def silence(length):
    return [0.0] * round(length * RATE)


def layer(dst, src, at=0.0, gain=1.0):
    start = round(at * RATE)
    for i in range(min(len(dst) - start, len(src))):
        dst[start + i] += src[i] * gain


def air(length, low, high):
    """Band-limited air or surface texture at unit rms."""
    hiss = silence(length)
    x = y = 0.0
    a, b = 1 - exp(-tau * low / RATE), 1 - exp(-tau * high / RATE)
    for i in range(len(hiss)):
        sample = rng.uniform(-1, 1)
        x += a * (sample - x)
        y += b * (sample - y)
        hiss[i] = y - x
    return normalize(hiss)


def rms(samples):
    return sqrt(sum(x * x for x in samples) / len(samples))


def normalize(samples):
    gain = 1 / max(rms(samples), 1e-8)
    return [x * gain for x in samples]


def resonance(src, freq, width):
    pole = exp(-pi * width / RATE)
    a, b = 2 * pole * cos(tau * freq / RATE), pole * pole
    x = y = 0.0
    out = []
    for s in src:
        x, y = s + a * x - b * y, x
        out.append(x)
    return normalize(out)


def burst(dst, at, gain, length, frange, attack=0.002, decay=4):
    samples = air(length, *frange)
    for i in range(len(samples)):
        samples[i] *= min(1, i / (RATE * attack)) * exp(-decay * i / len(samples))
    layer(dst, samples, at, gain)


def strike(dst, at, gain, hz, decay, pitch_drop=0):
    """Impact excites a fundamental and the inharmonic modes of the casing."""
    for ratio, volume, loss in [(1, 1, 1), (2.36, 0.41, 1.7), (3.82, 0.29, 1.9), (5.75, 0.09, 2.3)]:
        start = round(at * RATE)
        freq = hz * ratio * .89
        if freq > RATE * 0.4:
            continue
        for i in range(min(round(decay * RATE * 7), len(dst) - start)):
            t = i / RATE
            phase = freq * (t + 0.018 * pitch_drop * (1 - exp(-t / 0.018)))
            dst[start + i] += gain * volume * sin(tau * phase) * exp(-loss * t / decay) * min(1, t * 2500)


def room(dst, wet):
    """Damped concrete wall reflections and a diffuse feedback tail."""
    source = dst[:]
    for delay, gain in [(0.019, 0.43), (0.037, -0.28), (0.099, 0.35), (0.143, -0.21)]:
        layer(dst, source, delay, gain * wet)
    for delay in (1123, 1877, 3203, 4313):
        prev = 0.0
        reflected = source[:]
        for i in range(delay, len(reflected)):
            prev += 0.31 * (reflected[i - delay] - prev)
            reflected[i] += prev * 0.66
            dst[i] += prev * wet * 0.21


def chunk(tag, data):
    return tag + pack("<I", len(data)) + data


def write(name, dst, wet=0.35, loop=0, db=-17):
    if wet:
        room(dst, wet)
    # Remove DC and inaudible rumble before the limiting stage.
    dc = 0.0
    for i, s in enumerate(dst):
        dc += 0.0038 * (s - dc)
        dst[i] -= dc
    if loop:
        # Blend an extra section of the running machine into its first samples.
        n = round(loop * RATE)
        for i in range(n):
            weight = 0.5 + 0.5 * cos(pi * i / n)
            dst[i] = dst[i] * (1 - weight) + dst[-n + i] * weight
        del dst[-n:]
    else:
        for i in range(round(RATE * 0.025)):
            dst[-1 - i] *= min(1, i / (RATE * 0.025))
    gain = 10 ** (db / 20) / rms(dst)
    final = [0.8 * tanh(x * gain / 0.8) for x in dst]
    pcm = array("h", (round(x * 32767) for x in final))
    if byteorder == "big":
        pcm.byteswap()
    # Godot reads sample-loop markers in 'Keep' mode, including on first import.
    body = b"WAVE" + chunk(b"fmt ", pack("<HHIIHH", 1, 1, RATE, RATE * 2, 2, 16))
    if loop:
        body += chunk(b"smpl", pack("<15I", 0, 0, round(1e9 / RATE), 60, 0, 0, 0, 1, 0,
                                    0, 0, 0, len(pcm) - 1, 0, 0))
    body += chunk(b"data", pcm.tobytes())
    (OUT / (name + ".wav")).write_bytes(chunk(b"RIFF", body))
    print(f"{name:20} {len(pcm)/RATE:6.2f}s  rms {20*log10(rms(final)):5.1f} dB  peak {max(map(abs, final)):.2f}")


def mechanical():
    click = silence(0.19)
    for at, gain, f in [(0, 0.6, 1860), (0.022, 1.0, 857), (0.03, 0.25, 2225)]:
        strike(click, at, gain, f, 0.007)
        burst(click, at, gain * 0.56, 0.026, (1200, 9500), 0.0004)
    write("flashlight_click", click, 0.12, db=-21)

    for heavy in (False, True):
        step = silence(0.9 if heavy else 0.48)
        strike(step, 0.02, 1, 47 if heavy else 92, 0.115 if heavy else 0.036, 0.89)
        burst(step, 0.012, 0.59, 0.25, (44, 360), 0.009)
        burst(step, 0.015, 0.16, 0.17, (310, 3500), 0.003)
        burst(step, 0.074, 0.22, 0.19, (120, 1250), 0.016)
        for _ in range(14):
            burst(step, rng.uniform(0.07, 0.16), 0.06, 0.016, (2100, 6900))
        if heavy:
            for at, f in [(0.02, 247), (0.16, 512), (0.187, 371)]:
                strike(step, at, 0.25, f, 0.068)
            write("breacher_step", step, 0.78)
        else:
            write("footstep_concrete", step, 0.28, db=-20)

    socket = silence(0.59)
    burst(socket, 0, 0.17, 0.16, (410, 2100), 0.035, 2)
    for at, hz in ((0.03, 770), (0.093, 1200), (0.138, 470), (0.155, 154)):
        strike(socket, at, 0.77, hz, 0.027, 0.1)
    for _ in range(13):
        burst(socket, rng.uniform(0.156, 0.207), 0.26, 0.01, (2220, 13000), 0.00025)
    write("fuse_insert", socket)

    crank = silence(0.82)
    for j in range(13):
        at = 0.06 + (j / 13) ** 0.72 * 0.46
        strike(crank, at, 0.54, rng.uniform(510, 580), 0.013)
        burst(crank, at, 0.23, 0.024, (450, 5400))
    burst(crank, 0.023, 0.31, 0.55, (98, 440), 0.11, 1.4)
    strike(crank, 0.523, 1, 122, 0.047, 0.35)
    write("crank", crank, 0.38)

    gate = silence(3.2)
    strike(gate, 0.013, 1, 94, 0.144, 0.6)
    burst(gate, 0.04, 0.37, 1.3, (1200, 5700), 0.06)
    strike(gate, 0.245, 0.76, 55, 0.26, 0.68)
    wheels = air(1.72, 36, 252)
    scrape = resonance(air(1.72, 600, 2800), 714, 57)
    for i, v in enumerate(wheels):
        t = i / RATE
        gate[i + round(0.285 * RATE)] += (0.38 * v + 0.074 * scrape[i]) * min(1, t * 4, (1.72 - t) * 6)
    for j in range(15):
        strike(gate, 0.37 + j * 0.106, 0.21, 296, 0.026)
    strike(gate, 2.0, 2.2, 42, 0.27, 0.9)
    strike(gate, 2.05, 1.3, 133, 0.091)
    burst(gate, 2.0, 0.7, 0.38, (60, 1620))
    write("door_heavy", gate, 0.73)


def machinery():
    for starting in (True, False):
        length = 3.13 if starting else 5.5
        engine = air(length, 60, 647)
        whine = air(length, 1000, 4600)
        phase = 0
        for i, f in enumerate(engine):
            t = i / RATE
            rpm = 29.6 + 0.13 * sin(7.4 * t) + 0.26 * sin(3.4 * t)
            if starting:
                rpm *= 0.15 + 0.85 * min(1.0, (t / 1.92) ** 2)
            phase += tau * rpm / RATE
            knock = max(0, cos(phase * 2)) ** 6
            v = (0.28 * sin(phase) + 0.43 * sin(phase * 2.01) + 0.13 * sin(phase * 6)
                 + f * (0.097 + knock * 0.22) + whine[i] * (0.021 + 0.047 * knock))
            engine[i] = v * (min(1, t * 5, (length - t) / 0.8) if starting else 1)
        if starting:
            for at in (0.015, 0.23, 0.68, 0.91, 1.06):
                strike(engine, at, 1.5, 75, 0.11, 0.74)
                burst(engine, at, 0.33, 0.32, (113, 2100))
            write("generator_start", engine, 0.64)
        else:
            write("generator_loop", engine, 0.36, 0.5, -21)

    vents = air(20, 28, 120)
    wind = resonance(air(20, 93, 581), 268, 65)
    leaks = air(20, 130, 3170)
    for i, rumble in enumerate(vents):
        t = i / RATE
        vents[i] = (rumble * (0.73 + 0.16 * sin(0.8 * t)) + wind[i] * (0.13 + 0.09 * sin(1.6 * t))
                    + leaks[i] * 0.061 + 0.19 * sin(tau * 49.98 * t + 0.4 * sin(7 * t)))
    for at in (2.6, 3.17, 11.84, 14.32, 14.58, 14.62):
        strike(vents, at, 0.52, rng.uniform(680, 1200), 0.061, -0.6)
    for at in (5.31, 5.89, 16.72):
        strike(vents, at, 1.1, 173, 0.22)
        burst(vents, at, 0.46, 0.49, (156, 830))
    # The hull bows under pressure, then the cooling pipes knock back.
    flex = resonance(air(3.6, 90, 650), 147, 7)
    for i, sample in enumerate(flex):
        u = i / len(flex)
        flex[i] = sample * sin(pi*u)**3 * (.58 + .17*sin(46*u*u))
    layer(vents, flex, 6.05)
    for t in (3.35, 3.57, 4.02, 12.1, 12.22):
        strike(vents, t, 1.45, 86, .17, .62)
        burst(vents, t+.015, .36, .4, (220,2500))
    write("ambience_loop", vents, 0.85, 2, -22)


def radio():
    heart = silence(0.86)
    for at, gain, hz in ((0.155, 1.0, 55), (0.332, 0.65, 68)):
        strike(heart, at, gain, hz, 0.057, 0.82)
        burst(heart, at, gain * 0.37, 0.24, (24, 178), 0.017)
    write("heartbeat_loop", heart, 0.0, 0.1, -20)

    static = air(1.11, 530, 4940)
    gate = 1.0
    for i, x in enumerate(static):
        if i % 640 == 0:
            gate = rng.choice((0.0, 0.1, 0.54, 0.72, 1.0, 1.0))
        t = i / RATE
        static[i] = tanh(1.27 * x * gate + 0.13 * sin(tau * (2010 + 28 * sin(15 * t)) * t)) * (1 - i / len(static))
    write("radio_static", static, 0.0, db=-22)

    for alarm in (True, False):
        ping = silence(1.26 if alarm else 0.24)
        for at in ((0.0, 0.115, 0.23) if alarm else (0.0,)):
            chirp = air(0.09, 210, 4200)
            for i, x in enumerate(chirp):
                t = i / RATE
                hz = 2340 - t * 7510 if alarm else 1340 + 56 * exp(-t * 130)
                chirp[i] = (0.083 * x + tanh(2.2 * sin(tau * hz * t))) * min(1, t * 300, (0.09 - t) * 70)
            layer(ping, chirp, at)
        write("watcher_ping" if alarm else "radio_beep", ping, 0.93 if alarm else 0.1, db=-21)


def creatures():
    for name, duration, start, crest, throat, texture in [
        ("breacher_roar", 2.74, 42, 113, (176, 445, 925), 0.31),
        ("stalker_shriek", 2.1, 91, 603, (630, 1620, 2730), 0.13),
        ("mimic_lunge", 1.35, 69, 291, (353, 920, 2160), 0.43),
        ("crawler_screech", 0.89, 203, 824, (980, 2150, 3550), 0.42),
        ("brute_bellow", 2.34, 37, 84, (132, 320, 740), 0.36),
    ]:
        source = air(duration, 95, 4510)
        jitter = air(duration, 9, 50)
        phase = 0.0
        for i, noise in enumerate(source):
            t, u = i / RATE, i / len(source)
            f = start + (crest - start) * min(1, u * 5.7) * (1 - u) ** 0.68
            phase += tau * f / RATE * (1 + 0.043 * jitter[i] + 0.09 * sin(t * 51))
            throat_pulse = max(0, sin(phase)) ** 4
            source[i] = (throat_pulse - 0.2 + 0.39 * sin(phase * 0.493) + .19*sin(phase*1.043 + 2*sin(t*30)) + texture * noise
                         * (0.41 + throat_pulse)) * (0.71 + 0.26 * sin(t * 79 + sin(t * 21)))
        voice = silence(duration + 0.64)
        for hz, level in zip(throat, (0.62, 0.43, 0.24)):
            layer(voice, resonance(source, hz, hz * 0.26), gain=level)
        layer(voice, source, gain=1.07)
        for i, x in enumerate(voice):
            u = i / len(source)
            env = max(0, min(1, 19 * u, (1 - u) * 1.76)) ** 1.47
            voice[i] = env * tanh(x) * (0.79 + 0.19 * sin(16.8 * u + 2))
        if name == "mimic_lunge":
            burst(voice, 0.012, 0.34, 0.53, (385, 5710), 0.054)
            strike(voice, 0.21, 0.89, 53, 0.139, 1.6)
        elif name == "crawler_screech":
            for at in (0.04, 0.16, 0.29):
                burst(voice, at, 0.45, 0.08, (1800, 6800), 0.002, 5.5)
        elif name == "brute_bellow":
            strike(voice, 0.05, 1.25, 48, 0.22, 0.9)
            burst(voice, 0.08, 0.42, 0.72, (70, 520), 0.04, 2.2)
        write(name, voice, 0.88, db=-16)


def startles():
    # Dry, broken inhale before the breach. Keep the impact transient short.
    gasp = air(.49, 350, 5200)
    reed = resonance(gasp, 1160, 121)
    for i, sample in enumerate(gasp):
        u = i / len(gasp)
        gasp[i] = (sample*.46+reed[i]*.54)*sin(pi*u)**2 * (.7+.3*sin(27*u))
    write("intake", gasp, .31, db=-23)
    for n, base, peak in [("rupture",89,391), ("rattle",186,810), ("split",55,207)]:
        hit = silence(1.62)
        strike(hit, .015, 1.9, 67, .168, 3.1)
        burst(hit, .012, 1.06, .37, (120,4700))
        src = air(.78, 203, 4080)
        phase = 0
        for i, v in enumerate(src):
            u = i/len(src)
            phase += tau/RATE*(base+(peak-base)*exp(-u*3))*(1+.12*sin(79*u)+.045*v)
            src[i] = tanh(3*sin(phase)+sin(.53*phase)+.58*v)*(.65+.35*cos(58*u+3*sin(u*14)))
        for hz in (392, 1420, 2430):
            component = resonance(src,hz,hz*.23)
            for i,x in enumerate(component):
                hit[i] += x*.29*min(1,i/740)*(1-i/len(src))**1.25
        for i in range(7 if n=="rattle" else 3):
            strike(hit, .038+i*.059, .55, 635-i*61,.032,.6)
        write(n, hit, .76, db=-17)


def nightwatch():
    rng.seed(30241)
    # Each attack excites a different resonator. A short second impulse
    # follows the bite instead of replaying the generic camera impact.
    for name, throat, pitch, length in [
            ("hive_cry", 710, 116, 1.88), ("lens_snap", 1880, 311, .91),
            ("iron_bite", 314, 69, 1.21), ("hull_scrape", 1140, 231, .98),
            ("boiler", 215, 46, 1.77)]:
        body = silence(length)
        signal = air(length*.72, 120, 5700)
        phase = 0.
        for i, x in enumerate(signal):
            t = i/RATE
            u = i/len(signal)
            phase += tau*pitch*(.56+1.64*exp(-6*u)+.19*sin(63*t)+.04*x)/RATE
            env = min(1,t*90)*(1-u)**1.45
            growl = tanh(2.9*sin(phase)+.8*sin(.49*phase)+.4*sin(phase*2.94))
            signal[i] = env*(growl+.4*x)*(.68+.32*cos(phase*.18))
        layer(body,signal,gain=1.5)
        layer(body,resonance(signal,throat,throat*.17),gain=.53)
        layer(body,resonance(signal,throat*1.81,throat*.22),gain=.23)
        if name=="hive_cry":
            for delay in (.045,.117,.217):
                layer(body,signal,delay,.61)
            burst(body,.09,.64,.98,(160,1560),.12,2.3)
        elif name=="lens_snap":
            for i in range(5):
                strike(body,.025+i*.043,.83,1463-182*i,.018,.94)
        elif name=="iron_bite":
            strike(body,.01,1.8,91,.21,.34)
            strike(body,.205,.91,336,.083,1.1)
        elif name=="hull_scrape":
            for t in (.012,.084,.173):
                burst(body,t,.87,.15,(981,5700))
        else:
            strike(body,.02,1.5,58,.32,.67)
            burst(body,.24,.55,.97,(55,720),.12,3.5)
        write(name,body,.72,db=-18)


def combat():
    # Pneumatic rivet gun crack + metallic slide return.
    rivet = silence(0.46)
    strike(rivet, 0.004, 1.5, 132, 0.048, 0.95)
    strike(rivet, 0.008, 0.9, 640, 0.022, 0.3)
    burst(rivet, 0.0, 1.35, 0.11, (380, 7400), 0.0006, 6.2)
    burst(rivet, 0.015, 0.55, 0.19, (90, 920), 0.004, 4.0)
    strike(rivet, 0.11, 0.42, 1180, 0.014)
    write("rivet_shot", rivet, 0.42, db=-14)

    # Industrial arc cutter discharge: sharp plasma snap over transformer groan.
    arc = silence(0.68)
    burst(arc, 0.0, 1.45, 0.16, (950, 9200), 0.0004, 4.6)
    strike(arc, 0.003, 1.25, 96, 0.11, 0.7)
    hum = air(0.48, 120, 3200)
    for i, n in enumerate(hum):
        t = i / RATE
        env = exp(-4.8 * t) * min(1, t * 800)
        arc[i] += env * (0.55 * sin(tau * (100 + 260 * exp(-t * 9)) * t) + 0.35 * sin(tau * 300 * t) * n)
    write("arc_shot", arc, 0.52, db=-13)

    # Dull impact thud + carapace crack when a shot hits an enemy.
    hit = silence(0.28)
    strike(hit, 0.0, 1.2, 185, 0.036, 0.6)
    burst(hit, 0.004, 0.62, 0.08, (600, 5100), 0.001, 6.5)
    write("creature_hit", hit, 0.24, db=-16)

    # Heavy relay slam + rising tungsten ballast surge (14s lights ON cue).
    surge_on = silence(1.45)
    strike(surge_on, 0.01, 2.0, 68, 0.18, 0.7)
    strike(surge_on, 0.03, 0.9, 410, 0.045)
    burst(surge_on, 0.02, 0.85, 0.24, (320, 6200), 0.003, 4.0)
    for i in range(len(surge_on)):
        t = i / RATE
        u = min(1.0, t / 1.1)
        freq = 50 + 260 * (u ** 1.4)
        env = min(1, t * 8) * (1 - max(0, (t - 0.95) / 0.5))
        surge_on[i] += 0.34 * env * (sin(tau * freq * t) + 0.45 * sin(tau * freq * 2.02 * t))
    write("surge_on", surge_on, 0.62, db=-14)

    # Heavy breaker dump + winding down hum when 14s expires.
    surge_off = silence(1.15)
    strike(surge_off, 0.01, 1.7, 56, 0.19, 0.85)
    burst(surge_off, 0.01, 0.6, 0.28, (240, 3800), 0.002, 4.2)
    for i in range(len(surge_off)):
        t = i / RATE
        u = min(1.0, t / 0.95)
        freq = 210 * ((1 - u) ** 1.5) + 38
        env = (1 - u) ** 1.1
        surge_off[i] += 0.28 * env * (sin(tau * freq * t) + 0.35 * sin(tau * freq * 2.0 * t))
    write("surge_off", surge_off, 0.58, db=-15)


def lamps():
    """Failing ballast hum for the sparse retro ceiling lamps."""
    length = 3.6
    buzz = silence(length)
    grit = air(length, 240, 4300)
    hiss = air(length, 1500, 8200)
    for i, noise in enumerate(grit):
        t = i / RATE
        rectified = abs(sin(tau * 50 * t))
        strike_phase = rectified ** 9
        harmonic = sum(sin(tau * 50 * k * t + k * 0.37) / k for k in (2, 4, 6, 8, 12, 16))
        buzz[i] = (0.31 * sin(tau * 50 * t) + 0.23 * harmonic
                   + 0.21 * noise * (0.25 + 0.75 * strike_phase)
                   + 0.16 * hiss[i] * (0.16 + 0.84 * strike_phase))
    for at, gain, span in ((0.24, 0.78, 0.09), (0.93, 0.52, 0.055), (1.37, 1.0, 0.12),
                           (2.08, 0.62, 0.07), (2.71, 0.83, 0.10), (3.19, 0.46, 0.05)):
        burst(buzz, at, gain, span, (680, 6200), 0.0012, 6.5)
    write("lamp_buzz_loop", buzz, 0.2, 0.5, -23)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True, parents=True)
    mechanical()
    machinery()
    radio()
    creatures()
    combat()
    lamps()
    startles()
    nightwatch()

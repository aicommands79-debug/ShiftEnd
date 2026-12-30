"""Render the Part 2 effects with python -B tools/echo_sound.py.

Only mechanical, vocal tract and fluid models. No sample libraries required.
Use the same deterministic source generators as the first campaign.
"""

from array import array
from math import cos, exp, log10, pi, sin, sqrt, tanh, tau
from struct import pack
from sys import byteorder

from sound import OUT, RATE, air, burst, chunk, layer, normalize, resonance, rms, rng, room, silence, strike


def render(name, channels, level=-20, wet=.38, loop=0, ceiling=.59):
    """DC reject, splice stereo loops at a shared offset, and leave headroom."""
    for ch in channels:
        if wet:
            room(ch, wet)
        dc = 0.0
        for i, x in enumerate(ch):
            dc += .004 * (x - dc)
            ch[i] -= dc
        if loop:
            n = round(loop * RATE)
            for i in range(n):
                # Equal-power overlap of decorrelated machinery and distant noise.
                t = pi * .5 * i / n
                ch[i] = ch[i] * sin(t) + ch[-n + i] * cos(t)
            del ch[-n:]
        else:
            for i in range(round(.04 * RATE)):
                ch[-1 - i] *= i / (.04 * RATE)
                ch[i] *= min(1, i / (.0007 * RATE))
    gain = 10**(level / 20) / max(map(rms, channels))
    pcm = array('h')
    for frame in zip(*channels):
        for sample in frame:
            pcm.append(round(ceiling * 32767 * tanh(sample * gain / ceiling)))
    count = len(channels)
    peak = max(map(abs, pcm)) / 32767
    actual = 20 * log10(rms(pcm) / 32767)
    frames = len(pcm) // count
    print(f'{name:20} {frames/RATE:5.2f}s   {actual:5.1f} dB   peak {peak:.3f}', flush=True)
    if byteorder == 'big':
        pcm.byteswap()
    body = b'WAVE' + chunk(b'fmt ', pack('<HHIIHH', 1, count, RATE, RATE*2*count, 2*count, 16))
    if loop:
        body += chunk(b'smpl', pack('<15I', 0, 0, round(1e9 / RATE), 60, 0, 0, 0, 1, 0,
                                    0, 0, 0, frames-1, 0, 0))
    body += chunk(b'data', pcm.tobytes())
    (OUT / f'p2_{name}.wav').write_bytes(chunk(b'RIFF', body))


def throat(length, start, end, formants, friction, flutter=0, voiced=True):
    """Noisy airflow through an opening mouth with a moving glottal source."""
    noise = air(length, 63, 6900)
    wobble = air(length, 3, 22)
    phase = 0
    for i, x in enumerate(noise):
        t = i / RATE
        u = i / len(noise)
        hz = start + (end - start) * u ** .72
        phase += tau * hz * (1 + .032*wobble[i] + .053*sin(33*t + sin(13*t))) / RATE
        fold = max(0, sin(phase)) ** 4
        if voiced:
            noise[i] = (fold - .1875 + .18*sin(.496*phase) + .06*sin(phase*2.06)
                        + friction*x*(.64 + .58*fold))
    result = silence(length)
    for f, a in zip(formants, (1, .70, .44, .16)):
        layer(result, resonance(noise, f, f * (.16 if voiced else .22)), gain=a)
    for i, x in enumerate(result):
        t = i / RATE
        u = i / len(result)
        articulation = 1 - flutter * (.5 + .5*cos(21*t + 2.6*sin(8.5*t)))
        edge = min(1, t * 58, (1-u)*5) * sin(pi*u)**.46
        result[i] = edge * articulation * tanh(.6*x + noise[i]*friction*.6)
    return result


def drop(dst, at, hz, gain):
    """Pitch rises as the air cavity shrinks after a droplet impact."""
    n = round(RATE * at)
    length = rng.uniform(.032, .086)
    for i in range(min(round(length * RATE), len(dst)-n)):
        t = i / RATE
        phase = tau * hz * (t + 1.78*t*t)
        dst[n+i] += gain * sin(phase) * min(1, 2400*t) * exp(-5.5*t/length)
    burst(dst, at, gain*.29, .042, (450, 6900), .0006, 6)


def hull(dst, at, gain, base):
    strike(dst, at, gain*1.5, base, .285, .52)
    strike(dst, at+.05, gain*.61, base*2.45, .164, .13)
    burst(dst, at, gain*.73, .52, (42, 480), .019)
    burst(dst, at+.012, gain*.14, .18, (650, 3760))
    for pos in (.095, .107, .183, .224):
        strike(dst, at+pos, gain*.28, rng.uniform(310, 612), .043, .07)


def ambience(stage):
    rng.seed(13121 + stage)
    length = [0, 29.5, 33.25, 31.5][stage]
    low = [0, 68, 89, 58][stage]
    foundation = resonance(air(length, 31, 240), low, 47)
    for i, x in enumerate(foundation):
        t = i / RATE
        fan = sin(tau * (low*.806)*t + .4*sin(.39*t) + .13*sin(6.2*t))
        foundation[i] = x * (.34 + .07*sin(.54*t)) + .24*fan
    channels = []
    for side in (-1, 1):
        ch = foundation[:]
        intake = resonance(air(length, 97, 750), [0, 241, 177, 326][stage]+8*side, 67)
        hiss = air(length, 460, 3980)
        for i, x in enumerate(intake):
            t = i / RATE
            swell = max(0, sin(.72*t + side + sin(1.13*t)))**2
            ch[i] += (.086+swell*.061)*x + (.015 + swell*.021)*hiss[i]
        del intake, hiss
        if stage == 1:
            # A conduit flexes across the ceiling and settles in metal brackets.
            for pos, hz in ((4.64, 139), (17.14, 375), (24.1, 201)):
                scrape = resonance(air(3.49, 100, 1920), hz+2*side, 7)
                for i, x in enumerate(scrape):
                    u = i / len(scrape)
                    scrape[i] = x*sin(pi*u)**2*(.21 + .17*side*cos(pi*u) + .08*sin(79*u*u))
                layer(ch, scrape, pos+side*.027)
            for pos, weight in ((9.1, .72), (9.57, .38), (20.29, .55)):
                hull(ch, pos+side*.001, weight*(1+side*.24), 71)
            for _ in range(21):
                strike(ch, rng.uniform(0, length), .26, rng.uniform(375, 1460), .047, -.26)
            burst(ch, 13.2+side*.15, .13, 2.84, (610, 4100), .42, 3)
        elif stage == 2:
            # Water laps against a wall. Overflow valve spits intermittently.
            for _ in range(107):
                drop(ch, rng.uniform(.1, length-.2), rng.uniform(560, 2970), rng.uniform(.11, .53))
            for pos in (3.85, 11.06, 19.18, 20.1, 27.92):
                pos += rng.uniform(-.27, .25)
                burst(ch, pos, .35, 1.82, (150, 1120), .19, 3.2)
                burst(ch, pos+.14, .14, .76, (1340, 7800), .24, 4.4)
                for _ in range(39):
                    drop(ch, pos+rng.random()**2*.94, rng.uniform(300, 1720), rng.uniform(.11, .43))
            for pos in (7.2, 23.18):
                hull(ch, pos+.02*side, .51, 53)
                valve = resonance(air(2.5, 70, 450), 121+side, 13)
                layer(ch, [v*.25*sin(pi*i/len(valve))**2 for i, v in enumerate(valve)], pos)
        else:
            # Isolated relays, irregular short circuits, voices in the ventilation.
            for _ in range(16):
                at = rng.uniform(.1, length-.6)
                strike(ch, at, .48, rng.uniform(158, 258), .033)
                for _ in range(12):
                    burst(ch, at+rng.uniform(.02, .181), .18, .025, (1050, 7110), .0005)
            for at, vowel in ((3.18, (431, 1510, 2890)), (12.2, (641, 1280, 2330)),
                              (24.01, (370, 1100, 2110))):
                hiss = throat(2.76, 0, 0, vowel, .24, .66, False)
                layer(ch, hiss, at+side*.18, .21)
            for at in (7.73, 17.45, 21.9, 28.7):
                switch = resonance(air(1.45, 80, 1040), 103, 4)
                for i, x in enumerate(switch):
                    u = i / len(switch)
                    switch[i] = x*.41*sin(pi*u)**1.4*(.62 + .38*sin(92*u*u))
                layer(ch, switch, at+.016*side)
            hull(ch, 15.63, .54, 67)
        channels.append(ch)
    render(f'bed{stage}_loop', channels, level=-23, wet=.64, loop=2.5)


def creatures():
    # The Listener tests its surroundings with bony mouth clicks and tracheal rattles.
    voice = silence(2.72)
    for j, t in enumerate((.017, .146, .297, .398, .474, .515, .544, .571)):
        strike(voice, t, .94, 937-68*j, .014, 1.52)
        burst(voice, t, .68, .074, (440, 4310), .0016, 7)
        strike(voice, t+.018, .53, 232, .016, .22)
    layer(voice, throat(1.43, 101, 44, (183, 698, 1150), .27, .72), .44, 1.03)
    burst(voice, .54, .61, .82, (96, 1250), .14, 2.8)
    render('dinleyici', [voice], wet=1.04)

    # An inhalation runs backwards under a doubled, cracked human cry.
    voice = silence(2.48)
    layer(voice, throat(.75, 0, 0, (553, 1734, 2490), .16, .3, False)[::-1])
    for i, pitch in enumerate((243, 251, 137)):
        call = throat(.97, pitch, pitch*.52, (703, 1310, 2630), .14, .53)
        layer(voice, call, .48 + .057*i, .73)
    strike(voice, .59, 1.05, 87, .19, .89)
    render('suret', [voice], wet=.91)

    # Multiple asynchronous glottises inside the same resonating cavity.
    voice = silence(3.8)
    for i in range(7):
        pitch = rng.uniform(52, 223)
        formants = (rng.uniform(289, 539), rng.uniform(711, 1120), rng.uniform(1440, 2480))
        call = throat(rng.uniform(1.44, 2.31), pitch, rng.uniform(51, 91), formants, .14, .61)
        layer(voice, call, rng.uniform(.04, .57), .78)
    layer(voice, throat(2.94, 43, 81, (117, 243, 720), .29, .29), gain=1.92)
    hull(voice, .16, 1.58, 57)
    render('koro', [voice], wet=.83, level=-19)

    shock = silence(1.81)
    hull(shock, .038, 1.61, 64)
    layer(shock, throat(.88, 532, 334, (619, 1624, 2380), .23, .24), .066, 1.69)
    layer(shock, throat(.86, 139, 61, (198, 506, 871), .17, .21), .026, 1.62)
    burst(shock, .054, .91, .39, (270, 7680))
    scrape = resonance(air(.72, 620, 3700), 1018, 116)
    layer(shock, [v*.74*(1-i/len(scrape))**2 for i,v in enumerate(scrape)], .071)
    render('jump', [shock], level=-18, wet=.75, ceiling=.55)

    breath = silence(2.94)
    layer(breath, throat(.79, 0, 0, (782, 1420, 2420), .28, .39, False))
    layer(breath, throat(1.51, 0, 0, (341, 870, 1700), .19, .22, False), 1.19, 1.12)
    render('breath', [breath], level=-24, wet=.13)

    for take in range(2):
        murmur = silence(3.24)
        t = .045
        for j in range(6):
            vowel = rng.choice(((357, 810, 2180), (634, 1220, 2640), (377, 1943, 2980)))
            length = rng.uniform(.16, .34) if j < 5 else .61
            syllable = throat(length, 0, 0, vowel, .18, .18, False)
            if j in (1, 4):
                burst(murmur, t, .18, .174, (2130, 7430), .024, 2.9)
            layer(murmur, syllable, t+.021, rng.uniform(.6, 1.1))
            t += length + (.28 if j == 2 else .02)
        layer(murmur, murmur[::-1], .072, .29)
        render(f'whisper{take}', [murmur], level=-24, wet=.52)


def foley():
    thud = silence(2.54)
    hull(thud, .021, 1.4, 69)
    hull(thud, .374, .61, 81)
    render('thud', [thud], wet=.95)
    hit = silence(.82)
    burst(hit, .004, .63, .21, (62, 963), .003, 6.2)
    strike(hit, .008, 1.4, 71, .081, 1.21)
    for j in range(13):
        burst(hit, rng.uniform(.016, .102), .27, .038, (923, 5900), .001, 6.1)
    layer(hit, throat(.39, 0, 0, (573, 1432, 2173), .24, .13, False), .067, .44)
    render('hit', [hit], level=-19, wet=.23)
    for wet in (False, True):
        for take in range(3):
            step = silence(.66)
            strike(step, .014, 1.02, rng.uniform(78, 108), .049, .65)
            burst(step, .012, .48, .223, (72, 344), .011)
            toe = rng.uniform(.067, .11)
            burst(step, toe, .28, .146, (147, 1417), .021)
            if wet:
                burst(step, .01, .21, .38, (896, 6520), .016, 3.7)
                burst(step, toe, .29, .31, (232, 1850), .047, 3.1)
                for _ in range(79):
                    drop(step, .025+rng.random()**2*.22, rng.uniform(380, 2290), rng.uniform(.025, .12))
            else:
                strike(step, toe, .24, rng.uniform(316, 466), .043)
                burst(step, .019, .09, .16, (670, 3610))
                for _ in range(8):
                    burst(step, rng.uniform(.02, .153), .051, .067, (900, 4960), .003)
            render(('splash' if wet else 'step')+str(take), [step], level=-26, wet=.44)
    gate = silence(2.18)
    strike(gate, .008, .88, 148, .08, .41)
    burst(gate, .026, .39, 1.06, (620, 4800), .04, 3.62)
    piston = resonance(air(.94, 31, 610), 132, 67)
    for i, v in enumerate(piston):
        u = i / len(piston)
        piston[i] = (.32*v + .12*sin(390*u+260*u*u))*sin(pi*u)**.61
    layer(gate, piston, .13)
    hull(gate, 1.02, .79, 77)
    render('door', [gate], wet=.83)
    motor = silence(2.84)
    for t in (.01, .117, .32, .43):
        strike(motor, t, 1.24, 122, .051, .73)
        burst(motor, t, .43, .142, (420, 2100))
    spin = air(2.12, 70, 1560)
    phase = 0
    for i, x in enumerate(spin):
        u = i / len(spin)
        phase += tau * (21+77*(1-exp(-3*u))) / RATE
        cam = max(0, cos(2*phase))**6
        spin[i] = (.35*sin(phase)+.26*sin(phase*2.01)+(.14+.38*cam)*x)*sin(pi*u)**.61
    layer(motor, spin, .274)
    render('machine', [motor], wet=.72)


def electronics():
    radio = silence(.82)
    strike(radio, .015, .64, 776, .019)
    static = resonance(air(.67, 800, 5320), 1740, 1310)
    gate = 1.0
    for i, x in enumerate(static):
        if i % 421 == 0:
            gate = rng.choice((.14, .36, .8, .96))
        t = i / RATE
        static[i] = (.36*tanh(x)*gate+.21*sin(tau*1140*t)*exp(-16*t))*(1-i/len(static))
    layer(radio, static, .026)
    burst(radio, .55, .18, .066, (1310, 6540))
    render('radio', [radio], level=-26, wet=.08)
    for name in ('pickup', 'error', 'save', 'pulse'):
        sound = silence(1.33 if name == 'pulse' else .68)
        if name == 'pickup':
            for t, f in ((.01, 412), (.069, 917), (.134, 648)):
                strike(sound, t, .82, f, .024, .12)
                burst(sound, t, .33, .069, (823, 7230))
        elif name == 'pulse':
            # Abrupt capacitor discharge and the rising afterimage in the headset.
            strike(sound, .021, 1.49, 62, .21, 2.71)
            burst(sound, .018, .83, .47, (200, 4500), .005)
            buzz = resonance(air(.74, 580, 3380), 1380, 61)
            layer(sound, [v*.16*sin(pi*i/len(buzz)) for i, v in enumerate(buzz)], .047)
            for j in range(7):
                strike(sound, .012+.015*j, .62, 710+j*43, .018, .18)
        else:
            length = .177 if name == 'error' else .122
            start, end = (274, 255) if name == 'error' else (977, 1022)
            phase = 0
            for i in range(round(length*RATE)):
                t = i / RATE
                u = t / length
                phase += tau * (end + (start-end)*(1-u)**2) / RATE
                value = tanh(3*sin(phase)) if name == 'error' else sin(phase)
                sound[i] = value*min(1, t*560)*(1-u)**1.2
            burst(sound, .01, .22, .13, (900, 4230))
        render(name, [sound], level=-21 if name == 'pulse' else -26, wet=.81 if name == 'pulse' else .23)
    end = silence(5.72)
    # Decompression, then one muffled response from the far side of the airlock.
    hull(end, .041, 1.1, 94)
    burst(end, .18, .38, 3.61, (180, 2150), .54, 3.2)
    layer(end, throat(2.31, 47, 26, (103, 179, 720), .36, .54), .22, .51)
    hull(end, 3.87, .28, 67)
    render('ending', [end], wet=.92, level=-22)


if __name__ == '__main__':
    rng.seed(97163)
    OUT.mkdir(exist_ok=True, parents=True)
    creatures()
    foley()
    electronics()
    for number in (1, 2, 3):
        ambience(number)

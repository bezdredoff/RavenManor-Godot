"""Weather, house and hand-made sounds, computed from noise and sine waves.

Nothing here is a recording. A loop is built in a circle: whatever runs over its
end continues at its beginning, so it repeats without a seam.
"""
import numpy as np

RATE = 44100


def seconds(length):
    return np.arange(int(length * RATE)) / RATE


def noise(rng, count, low, high, slope=0.0):
    """Noise between two frequencies; slope is in dB per octave. Circular."""
    spectrum = np.fft.rfft(rng.standard_normal(count))
    freq = np.fft.rfftfreq(count, 1 / RATE)
    safe = np.maximum(freq, 1.0)
    gain = (safe / np.sqrt(low * high)) ** (slope / 6.02)
    gain /= np.sqrt(1 + (low / safe) ** 6) * np.sqrt(1 + (safe / high) ** 6)
    result = np.fft.irfft(spectrum * gain, count)
    return result / np.sqrt(np.mean(result ** 2))


def drift(rng, count, waves=5):
    """A slow curve from 0 to 1 that ends where it began."""
    turn = 2 * np.pi * np.arange(count) / count
    curve = sum(rng.uniform(.4, 1) * np.sin(turn * k + rng.uniform(0, 6.3)) for k in range(1, waves + 1))
    return (curve - curve.min()) / (curve.max() - curve.min())


def put(target, sound, at, gain=1.0):
    """Add a sound to a circular loop."""
    places = (int(at * RATE) + np.arange(len(sound))) % len(target)
    np.add.at(target, places, sound * gain)


def room(rng, sound, length=.5, wet=.25, high=5000):
    """A short reverberation, so that dry clicks sound like a house."""
    tail = noise(rng, int(length * RATE), 150, high) * np.exp(-6.9 * seconds(length) / length)[:int(length * RATE)]
    tail /= np.sqrt(np.sum(tail ** 2))
    size = len(sound) + len(tail)
    echo = np.fft.irfft(np.fft.rfft(sound, size) * np.fft.rfft(tail, size), size)
    result = echo * wet
    result[:len(sound)] += sound
    return result


def ring(length, partials, decay):
    """Struck glass, metal or wood: (frequency, level) pairs that die away."""
    t = seconds(length)
    return sum(level * np.sin(2 * np.pi * freq * t) * np.exp(-t / (decay * (partials[0][0] / freq) ** .5))
               for freq, level in partials)


def hit(rng, length, low, high, decay, attack=.001):
    t = seconds(length)
    return noise(rng, len(t), low, high) * np.exp(-t / decay) * np.minimum(1, t / attack)


# --- loops -----------------------------------------------------------------

def rainfall(rng, count, heavy, high):
    bed = noise(rng, count, 500, high, -3) * (.75 + .25 * drift(rng, count))
    drops = np.zeros(count)
    for _ in range(int(count / RATE * (38 if heavy else 26))):
        freq = rng.uniform(900, high * .8)
        put(drops, ring(.03, [(freq, 1.0)], .004), rng.uniform(0, count / RATE), rng.uniform(.2, 1) ** 2)
    return bed * (.5 if heavy else .28) + drops * (.9 if heavy else 1.3)


def windblow(rng, count, strength=1.0, high=900):
    result = noise(rng, count, 90, high, -4) * (.25 + .75 * drift(rng, count) ** 1.5)
    # A few narrow bands that rise and fall in turn give the howl in the chimney.
    for freq in (290, 390, 520, 690):
        result += noise(rng, count, freq * .96, freq * 1.04) * drift(rng, count, 7) ** 4 * .55 * strength
    return result


def stereo(rng, make, length):
    count = int(length * RATE)
    left, right, middle = make(rng, count), make(rng, count), make(rng, count)
    return np.stack([left * .7 + middle * .6, right * .7 + middle * .6], axis=1)


def bird(rng):
    song = []
    base = rng.uniform(2600, 4300)
    for _ in range(rng.integers(2, 6)):
        length = rng.uniform(.06, .16)
        t = seconds(length)
        bend = rng.uniform(-900, 900)
        freq = base + bend * t / length + 160 * np.sin(2 * np.pi * rng.uniform(18, 34) * t)
        song += [np.sin(2 * np.pi * np.cumsum(freq) / RATE) * np.sin(np.pi * t / length) ** 1.5,
                 np.zeros(int(rng.uniform(.03, .1) * RATE))]
    return room(rng, np.concatenate(song), .9, .5, 6000)


def garden_loop(rng, length, birds=11, leaves=.5):
    base = stereo(rng, lambda r, n: noise(r, n, 350, 4500, -5) * (.2 + .8 * drift(r, n) ** 2), length) * leaves
    for _ in range(birds):
        side, song, at = rng.uniform(.15, .85), bird(rng), rng.uniform(0, length)
        level = rng.uniform(.25, 1.0)
        put(base[:, 0], song, at, level * (1 - side))
        put(base[:, 1], song, at, level * side)
    return base


def night_loop(rng, length):
    base = stereo(rng, lambda r, n: windblow(r, n, .5, 600), length) * .5
    for side, freq, pause in ((0, 4150, .62), (1, 4480, .83)):
        beats = int(length / pause)
        for beat in range(beats):
            t = seconds(.2)
            chirp = np.sin(2 * np.pi * freq * t) * np.maximum(0, np.sin(2 * np.pi * 26 * t)) * np.sin(np.pi * t / .2)
            put(base[:, side], chirp, beat * length / beats, .10)
            put(base[:, 1 - side], chirp, beat * length / beats, .03)
    return base


def house_loop(rng, length):
    base = stereo(rng, lambda r, n: windblow(r, n, .7, 500), length) * .6
    for at in (length * .22, length * .71):
        put(base[:, int(at) % 2], creak(rng, .7), at, .5)
    return base


def hearth_loop(rng, length):
    base = house_loop(rng, length) * .5
    base += stereo(rng, lambda r, n: noise(r, n, 120, 900, -3) * (.4 + .6 * drift(r, n, 9)), length) * .35
    for _ in range(int(length * 7)):
        snap = hit(rng, .06, rng.uniform(700, 1800), rng.uniform(3000, 6500), rng.uniform(.002, .008))
        at, side, level = rng.uniform(0, length), rng.uniform(.3, .7), rng.uniform(.1, 1) ** 3 * 2.2
        put(base[:, 0], snap, at, level * (1 - side))
        put(base[:, 1], snap, at, level * side)
    return base


def drip_loop(rng, length):
    base = house_loop(rng, length) * .4
    for at in np.arange(.5, length - 1, 2.1):
        t = seconds(.12)
        drop = np.sin(2 * np.pi * np.cumsum(850 + 900 * (t / .12) ** 2) / RATE) * np.exp(-t / .025)
        wet = room(rng, drop, 1.2, .7, 5000)
        put(base[:, 0], wet, at + rng.uniform(0, .5), 1.0)
        put(base[:, 1], wet, at + .01, .7)
    return base


LOOPS = {
    # name: (seconds, loudness in LUFS, maker)
    "house": (28, -46, house_loop),
    "night": (26, -42, night_loop),
    "garden": (30, -36, garden_loop),
    "glasshouse": (30, -41, lambda rng, length: garden_loop(rng, length, 6, .3)),
    "wind": (28, -34, lambda rng, length: stereo(rng, windblow, length)),
    "hearth": (26, -40, hearth_loop),
    "drip": (22, -40, drip_loop),
    "rain": (24, -34, lambda rng, length: stereo(rng, lambda r, n: rainfall(r, n, False, 6500), length)),
    # Heard through the walls and windows of the house.
    "storm": (32, -29, lambda rng, length: stereo(
        rng, lambda r, n: rainfall(r, n, True, 3800) * .8 + windblow(r, n, 1.4), length)),
    "downpour": (30, -27, lambda rng, length: stereo(
        rng, lambda r, n: rainfall(r, n, True, 9000) + windblow(r, n, 1.0) * .7, length)),
}


# --- single sounds ----------------------------------------------------------

def creak(rng, length):
    """Old wood slips in tiny jerks; their rate wanders and the board sings."""
    count = int(length * RATE)
    rate = 55 + 70 * np.interp(np.linspace(0, 1, count), np.linspace(0, 1, 7), rng.uniform(0, 1, 7))
    phase = np.cumsum(rate) / RATE
    jerks = np.diff(np.floor(phase), prepend=0) * rng.uniform(.5, 1, count)
    body = ring(.05, [(430, 1), (910, .8), (1650, .5), (2700, .25)], .009)
    result = np.convolve(jerks, body)[:count]
    return result * np.sin(np.pi * np.linspace(0, 1, count)) ** .7 * .5


def thunder(rng, near):
    length = 6.5
    t = seconds(length)
    rumble = np.zeros(len(t))
    starts = np.sort(rng.uniform(0, 2.6, 9))
    for at in starts:
        rise, fall = rng.uniform(.03, .2), rng.uniform(.5, 1.5)
        local = np.maximum(0, t - at)
        envelope = np.minimum(1, local / rise) * np.exp(-local / fall) * (t >= at)
        # Enough of it lies above 200 Hz to be heard from a phone.
        rumble += noise(rng, len(t), 45, rng.uniform(260, 700) * (1.5 if near else 1), -3) * envelope * rng.uniform(.4, 1)
    if near:
        crack = noise(rng, len(t), 300, 3500, -3) * np.exp(-t / .22) * np.minimum(1, t / .004)
        crack *= .5 + .5 * noise(rng, len(t), 8, 40)
        rumble += crack * 1.4
    return rumble * np.minimum(1, (length - t) / 1.2)


def step(rng, floor):
    low, high, decay, toe = {"wood": (90, 900, .028, .5), "stone": (300, 3200, .014, .6)}[floor]
    result = np.zeros(int(.32 * RATE))
    for at, gain in ((0, 1), (rng.uniform(.06, .085), toe)):
        put(result, hit(rng, .2, low * rng.uniform(.9, 1.1), high * rng.uniform(.85, 1.1), decay, .002), at, gain)
        if floor == "wood":
            put(result, ring(.12, [(rng.uniform(150, 185), 1), (rng.uniform(310, 360), .5)], .02), at, gain * 1.2)
    return room(rng, result, .35, .16, 3000)


def door(rng):
    result = np.zeros(int(1.1 * RATE))
    put(result, hit(rng, .05, 900, 4000, .008), 0, .7)
    put(result, hit(rng, .05, 700, 3000, .010), .07, .5)
    put(result, creak(rng, .55), .14, .9)
    return room(rng, result, .6, .2, 3500)


def knocking(rng, times, partials, low, high):
    result = np.zeros(int((times[-1] + .4) * RATE))
    for at in times:
        put(result, ring(.25, partials, .035) + hit(rng, .25, low, high, .012) * .7, at, rng.uniform(.85, 1))
    return room(rng, result, .6, .25, 3000)


def paper(rng, folds=3, length=.42):
    t = seconds(length)
    envelope = sum(np.exp(-((t - at) / rng.uniform(.02, .06)) ** 2) * rng.uniform(.5, 1)
                   for at in np.linspace(.06, length - .12, folds))
    return noise(rng, len(t), 1400, 8500, -2) * envelope * (.6 + .4 * np.abs(noise(rng, len(t), 30, 160)))


def broken_glass(rng):
    result = np.zeros(int(1.8 * RATE))
    put(result, hit(rng, .3, 2500, 9500, .05), 0, .8)
    for _ in range(26):
        freq = rng.uniform(2300, 7800)
        put(result, ring(.4, [(freq, 1), (freq * 1.51, .5), (freq * 2.23, .2)], rng.uniform(.03, .11)),
            rng.exponential(.22) % 1.2, rng.uniform(.1, .6))
    return room(rng, result, 1.2, .3, 6000)


def jingle(rng, count, low, high, spread):
    result = np.zeros(int((spread + .5) * RATE))
    for _ in range(count):
        freq = rng.uniform(low, high)
        put(result, ring(.4, [(freq, 1), (freq * 1.47, .6), (freq * 2.09, .3)], .05), rng.uniform(0, spread), rng.uniform(.3, 1))
    return room(rng, result, .5, .2, 7000)


def whoosh(rng):
    t = seconds(.4)
    return noise(rng, len(t), 900, 6000, -4) * np.sin(np.pi * np.minimum(1, t / .36)) ** 2


def cobweb(rng):
    result = np.zeros(int(.6 * RATE))
    put(result, paper(rng, 2, .3), 0, .7)
    put(result, jingle(rng, 5, 2600, 5200, .16), .05, .35)
    return result


def booster(rng):
    result = np.zeros(int(.9 * RATE))
    put(result, ring(.3, [(170, 1), (350, .6), (1240, .3)], .05), 0, 1)
    put(result, hit(rng, .2, 400, 5000, .03), 0, .6)
    put(result, jingle(rng, 9, 2400, 6000, .22), .02, .5)
    return result


def click(rng):
    return ring(.09, [(620, 1), (1310, .45), (2500, .2)], .014) + hit(rng, .09, 1200, 4000, .004) * .25


def slosh(rng):
    """Water and a die inside a ball that is being shaken."""
    result = np.zeros(int(.5 * RATE))
    t = seconds(.34)
    put(result, noise(rng, len(t), 180, 1300, -3) * np.sin(np.pi * np.minimum(1, t / .32)) ** 1.5, 0, .8)
    for at in rng.uniform(.02, .3, 4):
        low = rng.uniform(320, 620)
        length = rng.uniform(.04, .09)
        s = seconds(length)
        put(result, np.sin(2 * np.pi * (low * s + low * 3 * s * s)) * np.sin(np.pi * s / length), at, .35)
    put(result, hit(rng, .1, 300, 1800, .012), rng.uniform(.08, .2), .6)
    return result


NAIL = [(1450, 1), (2310, .7), (3900, .35), (260, .8)]
WOOD = [(185, 1), (330, .7), (540, .35)]
SOUNDS = {
    # name: (peak in dBFS, maker)
    "ui_click": (-13, click),
    "page": (-19, lambda rng: paper(rng, 2, .26)),
    "paper": (-14, lambda rng: paper(rng, 4, .6)),
    "swap": (-17, whoosh),
    "blocker": (-11, cobweb),
    "booster": (-7, booster),
    "door": (-15, door),
    "knock": (-8, lambda rng: knocking(rng, (0, .24, .47), WOOD, 200, 1600)),
    "nails": (-10, lambda rng: knocking(rng, (0, .38, .74, 1.08), NAIL, 800, 5000)),
    "glass": (-9, broken_glass),
    "keys": (-14, lambda rng: jingle(rng, 16, 2900, 6200, .45)),
    "cup": (-15, lambda rng: jingle(rng, 3, 2100, 3100, .12)),
    **{f"slosh_{index}": (-13, slosh) for index in (1, 2, 3)},
    "creak": (-13, lambda rng: room(rng, creak(rng, 1.0), .6, .2, 3000)),
    "thunder_near": (-3, lambda rng: thunder(rng, True)),
    "thunder_far_1": (-8, lambda rng: thunder(rng, False)),
    "thunder_far_2": (-8, lambda rng: thunder(rng, False)),
    **{f"step_{floor}_{index}": (-20, lambda rng, floor=floor: step(rng, floor))
       for floor in ("wood", "stone") for index in (1, 2, 3, 4)},
}

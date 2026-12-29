"""The music of the game as notes. Written for Raven Manor, no borrowed tunes.

A melody is a string of bars, "A4:1 C5:.5 r:1.5 | E5:3"; lengths are in beats.
Every theme returns {instrument: [(beat, length, midi note, velocity)]}.
"""
import re

PIANO, CELESTA, MUSIC_BOX, VIBES = 0, 8, 10, 11
CELLO, TREMOLO, PIZZICATO, HARP, TIMPANI = 42, 44, 45, 46, 47
STRINGS, SLOW_STRINGS, CHOIR, OBOE, CLARINET, FLUTE = 48, 49, 52, 68, 71, 73

STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
KINDS = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11),
         "dim": (0, 3, 6), "sus": (0, 5, 7), "m6": (0, 3, 7, 9), "add9": (0, 4, 7, 14)}


def pitch(name):
    letter, sign, octave = re.fullmatch(r"([A-G])([#b]?)(\d)", name).groups()
    return 12 * (int(octave) + 1) + STEPS[letter] + {"#": 1, "b": -1, "": 0}[sign]


def melody(text, beats, velocity=80, shift=0, start=0.0):
    notes, at = [], start
    for number, bar in enumerate(text.split("|")):
        bar_start = at
        for word in bar.split():
            name, length = word.split(":")
            if name != "r":
                accent = 6 if at == bar_start else 0
                notes.append((at, float(length), pitch(name) + shift, velocity + accent))
            at += float(length)
        if abs(at - bar_start - beats) > 1e-6:
            raise ValueError(f"bar {number + 1} has {at - bar_start} beats: {bar}")
    return notes


def chord(name):
    letter, sign, kind = re.fullmatch(r"([A-G])([#b]?)(.*)", name).groups()
    root = (STEPS[letter] + {"#": 1, "b": -1, "": 0}[sign]) % 12
    return root, KINDS[kind]


def tones(name, low, count):
    """The chord spread upwards from the first of its tones at or above low."""
    root, kind = chord(name)
    classes = {(root + step) % 12 for step in kind}
    return [note for note in range(low, low + 60) if note % 12 in classes][:count]


def bass_note(name, low=36):
    root, _ = chord(name)
    return low + (root - low) % 12


def broken(chords, beats, pattern, step, low=48, velocity=55, start=0.0, ring=1.8):
    notes = []
    for bar, name in enumerate(chords.split()):
        spread = tones(name, low, max(pattern) + 1)
        for index, tone in enumerate(pattern):
            if tone >= 0:
                notes.append((start + bar * beats + index * step, step * ring, spread[tone],
                              velocity + (7 if index == 0 else 0)))
    return notes


def held(chords, beats, low=52, count=3, velocity=45, start=0.0):
    return [(start + bar * beats, beats * 1.02, note, velocity)
            for bar, name in enumerate(chords.split()) for note in tones(name, low, count)]


def bass(chords, beats, velocity=60, start=0.0, low=36, length=None):
    return [(start + bar * beats, length or beats, bass_note(name, low), velocity)
            for bar, name in enumerate(chords.split())]


def moved(notes, beats=0.0, shift=0, louder=0):
    return [(at + beats, length, note + shift, velocity + louder) for at, length, note, velocity in notes]


# The tune of the manor, 16 bars of a waltz, and its brighter second half.
MANOR = ("A4:1 C5:1 E5:1 | A5:2 G#5:1 | F5:2 E5:1 | C5:3 | D5:1 F5:1 A5:1 | F5:2 E5:1 | D5:1 C5:1 B4:1 | G#4:2 B4:1 |"
         "A4:1 C5:1 E5:1 | G5:2 E5:1 | A5:2 C6:1 | A5:1 F5:1 D5:1 | D5:1 F5:1 Bb5:1 | G#5:2 E5:1 | A5:3 | r:3")
MANOR_CHORDS = "Am Am F F Dm Dm E E Am C F Dm Bb E Am Am"
HOME = ("G5:2 E5:1 | D5:3 | C5:1 E5:1 A5:1 | G5:2 B4:1 | A4:1 C5:1 F5:1 | E5:2 C5:1 | D5:1 F5:1 E5:1 | B4:3 |"
        "A5:2 G5:1 | B5:2 D5:1 | G5:2 E5:1 | A5:1 E5:1 C5:1 | F5:2 D5:1 | D5:1 F5:1 D5:1 | E5:3 | G#4:1 B4:1 D5:1")
HOME_CHORDS = "C G Am Em F C Dm E F G C Am Dm Bb E E7"
UP_AND_DOWN = [0, 2, 3, 4, 3, 2]


def menu():
    second = 48.0
    return 84, 96, {
        MUSIC_BOX: melody(MANOR, 3, 84) + melody(MANOR, 3, 50, 12)[:12],
        HARP: broken(MANOR_CHORDS, 3, UP_AND_DOWN, .5, 45, 58) + broken(HOME_CHORDS, 3, UP_AND_DOWN, .5, 48, 60, second),
        CELLO: bass(MANOR_CHORDS, 3, 62) + melody(HOME, 3, 72, -24, second),
        SLOW_STRINGS: held(MANOR_CHORDS, 3, 52, 3, 40) + held(HOME_CHORDS, 3, 55, 3, 50, second),
        CELESTA: melody(HOME, 3, 56, 0, second),
    }


def house():
    chords = "Dm Am Bb F Gm Dm A A7 Dm C Bb F Gm Bb A Dm"
    tune = ("r:1 A4:1 D5:1 E5:1 | C5:2.5 B4:.5 A4:1 | r:1 Bb4:1 D5:1 F5:1 | A4:4 | r:1 G4:1 Bb4:1 D5:1 | F5:2 E5:1 D5:1 | C#5:3 E5:1 | A4:4 |"
            "r:1 A4:1 D5:1 F5:1 | E5:2.5 D5:.5 C5:1 | D5:1 F5:1 Bb5:2 | A5:3 F5:1 | G5:2 D5:1 Bb4:1 | D5:2 F5:2 | E5:2 C#5:2 | D5:4")
    steps = [0, 2, 3, 4, 5, 4, 3, 2]
    return 74, 128, {
        PIANO: melody(tune, 4, 70) + broken(chords, 4, steps, .5, 45, 44) + broken(chords, 4, steps, .5, 45, 40, 64),
        SLOW_STRINGS: held(chords, 4, 53, 3, 34) + held(chords, 4, 53, 3, 42, 64),
        CELLO: bass(chords, 4, 50) + bass(chords, 4, 50, 64),
        CLARINET: melody(tune, 4, 58, 0, 64),
        CELESTA: [note for index, note in enumerate(melody(tune, 4, 42, 12, 64)) if index % 3 == 0],
    }


def library():
    chords = "Fmaj7 Dm7 Bbmaj7 C Am7 Dm Gm7 C7 Fmaj7 Am Bb Gm Dm Bbmaj7 Gm7 C7"
    tune = ("C5:2 A4:1 | F4:3 | D5:2 A4:1 | G4:3 | C5:1 E5:1 G5:1 | F5:2 D5:1 | Bb4:1 D5:1 F5:1 | E5:3 |"
            "A5:2 G5:1 | E5:3 | F5:1 D5:1 Bb4:1 | G4:3 | A4:1 D5:1 F5:1 | A5:2 F5:1 | D5:1 Bb4:1 G4:1 | C5:3")
    rocking = [0, 2, 4, 3, 4, 2]
    return 66, 96, {
        HARP: broken(chords, 3, rocking, .5, 45, 52) + broken(chords, 3, rocking, .5, 45, 56, 48),
        CLARINET: melody(tune, 3, 60),
        SLOW_STRINGS: held(chords, 3, 53, 3, 34) + held(chords, 3, 53, 4, 40, 48),
        CELLO: bass(chords, 3, 48) + melody(tune, 3, 64, -12, 48),
        CELESTA: melody(tune, 3, 40, 12, 48),
    }


def garden():
    chords = "G Em C D G Bm C D7 Em Bm C G Am C D G"
    tune = ("D5:1 G5:1 A5:.5 B5:.5 | G5:2 E5:1 | C5:1 E5:1 G5:1 | F#5:2 D5:1 | B5:1 A5:1 G5:1 | F#5:2 D5:1 | E5:1 G5:1 C6:1 | A5:3 |"
            "G5:1 B5:1 E6:1 | D6:2 B5:1 | C6:1 B5:.5 A5:.5 G5:1 | D5:3 | E5:1 A5:1 C6:1 | B5:.5 A5:.5 G5:1 E5:1 | F#5:2 A5:1 | G5:3")
    return 96, 96, {
        HARP: broken(chords, 3, UP_AND_DOWN, .5, 48, 56) + broken(chords, 3, UP_AND_DOWN, .5, 48, 56, 48),
        FLUTE: melody(tune, 3, 62),
        OBOE: melody(tune, 3, 48, -12, 48),
        PIZZICATO: bass(chords, 3, 58, low=40, length=1) + bass(chords, 3, 60, 48, 40, 1),
        SLOW_STRINGS: held(chords, 3, 55, 3, 30) + held(chords, 3, 55, 3, 40, 48),
        CELESTA: [note for index, note in enumerate(melody(tune, 3, 44, 0, 48)) if index % 2 == 0],
    }


def memory():
    left = [0, 2, 4]
    return 62, 96, {
        PIANO: melody(MANOR, 3, 64) + broken(MANOR_CHORDS, 3, left, 1, 45, 40, ring=2.4)
        + melody(HOME, 3, 62, 0, 48) + broken(HOME_CHORDS, 3, left, 1, 45, 40, 48, 2.4),
        SLOW_STRINGS: held(HOME_CHORDS, 3, 52, 3, 34, 48),
        MUSIC_BOX: melody("r:3 | r:3 | r:3 | C6:1 E6:1 A6:1 | r:3 | r:3 | r:3 | B5:1 D6:1 E6:1", 3, 38),
    }


def storm():
    chords = "Cm Cm Ab Ab Fm Fm G G7 Cm Eb Ab Fm Db Db G G7"
    low = [0, 1, 2, 1, 0, 1, 2, 1]
    tune = ("G4:3 Ab4:1 | G4:4 | C5:3 Bb4:1 | Ab4:4 | F4:2 Ab4:1 C5:1 | F5:3 Eb5:1 | D5:4 | B4:4 |"
            "C5:2 Eb5:1 G5:1 | Bb5:3 G5:1 | Ab5:2 Eb5:1 C5:1 | F5:4 | Db5:2 F5:2 | Ab5:3 F5:1 | G5:4 | B4:2 D5:2")
    return 80, 128, {
        CELLO: broken(chords, 4, low, .5, 36, 62, ring=1.0) + broken(chords, 4, low, .5, 36, 66, 64, 1.0),
        TREMOLO: held(chords, 4, 48, 3, 38) + held(chords, 4, 55, 3, 46, 64),
        PIANO: melody(tune, 4, 66) + bass(chords, 4, 60, 64, 24),
        CHOIR: melody(tune, 4, 46, 0, 64),
        TIMPANI: [(bar * 16.0, 2, 43, 46) for bar in range(8)],
        CELESTA: [note for index, note in enumerate(melody(tune, 4, 40, 12, 64)) if index % 3 == 1],
    }


def match():
    def steps(chords, start, velocity):
        return ([(start + bar * 3, .5, bass_note(name, 40), velocity + 10) for bar, name in enumerate(chords.split())]
                + [(start + bar * 3 + beat, .4, note, velocity) for bar, name in enumerate(chords.split())
                   for beat in (1, 2) for note in tones(name, 57, 3)])

    middle = "Dm Dm Am Am E E Am Am Dm Dm C F Bb Bb E E7"
    dance = ("D5:.5 E5:.5 F5:1 A5:1 | F5:1 D5:1 A4:1 | C5:.5 D5:.5 E5:1 A5:1 | E5:1 C5:1 A4:1 | B4:.5 C5:.5 D5:1 E5:1 | G#5:1 E5:1 D5:1 | C5:.5 D5:.5 E5:1 C5:1 | A4:3 |"
             "D5:.5 E5:.5 F5:1 A5:1 | D6:1 A5:1 F5:1 | G5:.5 A5:.5 G5:1 E5:1 | C5:1 F5:1 A5:1 | Bb5:.5 A5:.5 F5:1 D5:1 | F5:1 D5:1 Bb4:1 | B4:1 E5:1 G#5:1 | B5:2 E5:1")
    return 120, 144, {
        PIZZICATO: steps(MANOR_CHORDS, 0, 46) + steps(middle, 48, 46) + steps(HOME_CHORDS, 96, 46),
        CELESTA: melody(MANOR, 3, 66) + melody(HOME, 3, 58, 0, 96),
        MUSIC_BOX: melody(dance, 3, 60, 0, 48),
        CLARINET: melody(HOME, 3, 46, -12, 96),
        HARP: broken(MANOR_CHORDS, 3, [0, 3, 4], 1, 45, 40) + broken(HOME_CHORDS, 3, UP_AND_DOWN, .5, 48, 44, 96),
        SLOW_STRINGS: held(middle, 3, 53, 3, 30, 48) + held(HOME_CHORDS, 3, 53, 3, 32, 96),
    }


def ending():
    bright = ("A4:1 C#5:1 E5:1 | A5:2 G#5:1 | F#5:2 E5:1 | C#5:3 | D5:1 F#5:1 A5:1 | F#5:2 E5:1 | D5:1 C#5:1 B4:1 | E5:3 |"
              "A4:1 C#5:1 E5:1 | G#5:2 E5:1 | A5:2 C#6:1 | A5:1 F#5:1 D5:1 | B4:1 D5:1 F#5:1 | G#5:2 E5:1 | A5:3 | r:3")
    chords = "A A F#m F#m D D E E A C#m F#m D Bm E A E7"
    return 78, 96, {
        PIANO: melody(bright, 3, 66),
        HARP: broken(chords, 3, UP_AND_DOWN, .5, 45, 56) + broken(chords, 3, UP_AND_DOWN, .5, 45, 62, 48),
        STRINGS: melody(bright, 3, 58, 0, 48),
        SLOW_STRINGS: held(chords, 3, 52, 3, 38) + held(chords, 3, 52, 4, 48, 48),
        CELLO: bass(chords, 3, 54) + bass(chords, 3, 62, 48),
        CELESTA: melody(bright, 3, 50, 12, 48),
    }


THEMES = {"menu": menu, "house": house, "library": library, "garden": garden, "memory": memory,
          "storm": storm, "match": match, "ending": ending}

# One-shot musical cues. The notes of the Match-3 ones are those of UPDS, so the
# feedback keeps its meaning; only the instruments belong to the manor.
CUES = {
    "hint": (2.2, {CELESTA: [(0, .5, 78, 70), (.16, 1, 83, 78)]}),
    "match": (1.6, {CELESTA: [(0, .4, 72, 84), (.06, .4, 76, 86), (.12, .8, 79, 92)], HARP: [(0, .8, 60, 60)]}),
    "cascade": (1.6, {CELESTA: [(0, .4, 76, 88), (.06, .4, 79, 90), (.12, .8, 83, 96)], HARP: [(0, .8, 64, 66)]}),
    "special": (2.4, {CELESTA: [(0, .4, 79, 96), (.07, .4, 84, 98), (.14, 1, 88, 104)],
                      HARP: [(i * .035, 1, n, 72) for i, n in enumerate((60, 64, 67, 72, 76, 79, 84, 88))],
                      VIBES: [(.14, 1.4, 76, 64)]}),
    "reshuffle": (2.2, {HARP: [(i * .05, 1, n, 78) for i, n in enumerate((62, 66, 70, 74, 78, 82, 86, 90))]}),
    "invalidSwap": (.9, {PIZZICATO: [(0, .3, 54, 88), (.11, .3, 51, 80)]}),
    "clue": (3.6, {MUSIC_BOX: [(0, .5, 72, 90), (.18, .5, 76, 90), (.36, .5, 79, 92), (.54, 1.5, 84, 98)],
                   SLOW_STRINGS: [(.2, 1.8, 60, 40), (.2, 1.8, 67, 40)]}),
    "win": (4.2, {CELESTA: [(0, .4, 72, 92), (.14, .4, 76, 92), (.28, .4, 79, 96), (.42, .5, 83, 98), (.62, 1.8, 84, 104)],
                  HARP: [(.62 + i * .04, 1.6, n, 78) for i, n in enumerate((48, 55, 60, 64, 67, 72, 76, 79, 84))],
                  STRINGS: [(.62, 1.7, n, 62) for n in (55, 60, 64, 67)], TIMPANI: [(.62, 1, 48, 60)]}),
    "lose": (2.8, {PIZZICATO: [(0, .4, 62, 80), (.26, .4, 59, 76)], CELLO: [(.52, 1.2, 55, 74)], PIANO: [(.52, 1.4, 43, 56)]}),
    "chapter": (7.0, {MUSIC_BOX: [(0, .6, 81, 80), (.45, .6, 84, 82), (.9, 2.5, 88, 88)],
                      HARP: [(.9 + i * .07, 3, n, 70) for i, n in enumerate((45, 52, 57, 60, 64, 69, 72, 76))],
                      SLOW_STRINGS: [(.7, 3.2, n, 58) for n in (45, 57, 60, 64)], CELESTA: [(2.2, 2, 93, 60)]}),
    "done": (2.8, {HARP: [(i * .09, 1.4, n, 76) for i, n in enumerate((57, 60, 64, 69))], CELESTA: [(.36, 1.2, 81, 70)]}),
    "phone": (1.8, {VIBES: [(0, .3, 88, 78), (.17, .8, 93, 74)]}),
}

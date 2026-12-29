"""Build every sound of the game into assets/raven/audio.

Needs numpy, mido, ffmpeg, fluidsynth and the FluidR3 GM sound font (Ubuntu:
apt install fluidsynth fluid-soundfont-gm). Usage: python3 make.py [name ...]
"""
import concurrent.futures
import pathlib
import re
import subprocess
import sys
import tempfile
import wave
import zlib

import mido
import numpy as np

import nature
import score

RATE = nature.RATE
SOUND_FONT = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
OUT = pathlib.Path(__file__).resolve().parents[4] / "assets/raven/audio"
MUSIC_LOUDNESS = -19.0
THEME_LOUDNESS = {"storm": -18.0, "match": -20.0, "memory": -20.0}
CUE_PEAK = {"hint": -12, "invalidSwap": -13, "match": -12, "cascade": -11, "special": -9, "phone": -15, "chapter": -7}
TAIL = 6.0


def play(tracks, tempo, seed):
    """Notes to stereo sound. Small random delays and accents replace the player."""
    rng = np.random.default_rng(seed)
    song = mido.MidiFile(ticks_per_beat=480)
    song.tracks.append(mido.MidiTrack([mido.MetaMessage("set_tempo", tempo=round(60e6 / tempo))]))
    for index, (program, notes) in enumerate(tracks.items()):
        channel = index if index < 9 else index + 1
        events = []
        for at, length, note, velocity in notes:
            late = max(0.0, at + rng.normal(0, .008))
            loud = int(np.clip(velocity + rng.normal(0, 3), 1, 120))
            events += [(late, 1, mido.Message("note_on", channel=channel, note=note, velocity=loud)),
                       (late + length * .98, 0, mido.Message("note_off", channel=channel, note=note))]
        track = mido.MidiTrack([mido.Message("program_change", channel=channel, program=program),
                                mido.Message("control_change", channel=channel, control=91, value=70),
                                mido.Message("control_change", channel=channel, control=10,
                                             value=int(64 + 34 * np.sin(index * 2.4)))])
        before = 0
        for at, _, message in sorted(events, key=lambda event: event[:2]):
            now = round(at * 480)
            track.append(message.copy(time=now - before))
            before = now
        song.tracks.append(track)
    with tempfile.TemporaryDirectory() as folder:
        song.save(f"{folder}/song.mid")
        subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.5", "-r", str(RATE), "-F", f"{folder}/song.wav",
                        "-o", "synth.reverb.room-size=0.75", "-o", "synth.reverb.level=0.55",
                        "-o", "synth.reverb.damp=0.35", "-o", "synth.chorus.active=0",
                        SOUND_FONT, f"{folder}/song.mid"], check=True, capture_output=True)
        with wave.open(f"{folder}/song.wav") as file:
            data = np.frombuffer(file.readframes(file.getnframes()), "<i2")
    return data.reshape(-1, 2) / 32768.0


def fitted(sound, count):
    return np.concatenate([sound, np.zeros((max(0, count - len(sound)), 2))])[:count]


def loudness(sound):
    result = subprocess.run(["ffmpeg", "-hide_banner", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-",
                             "-af", "ebur128", "-f", "null", "-"], input=sound.astype("<f4").tobytes(), capture_output=True)
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", result.stderr.decode())[-1])


def at_loudness(sound, target):
    sound = sound / np.abs(sound).max() * .5
    sound = sound * 10 ** ((target - loudness(sound)) / 20)
    # Only the few loudest moments are rounded off, never the whole piece.
    size = np.abs(sound)
    return np.where(size > .7, np.sign(sound) * (.7 + .25 * np.tanh((size - .7) / .25)), sound)


def save(name, sound, quality):
    OUT.mkdir(parents=True, exist_ok=True)
    channels = sound.shape[1] if sound.ndim == 2 else 1
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", str(channels), "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(quality), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    str(OUT / f"{name}.ogg")], input=sound.astype("<f4").tobytes(), check=True)
    print(f"{name:22} {len(sound) / RATE:6.1f} s {(OUT / f'{name}.ogg').stat().st_size / 1024:7.0f} KB")


def trimmed(sound):
    level = np.abs(sound) if sound.ndim == 1 else np.abs(sound).max(axis=1)
    last = np.nonzero(level > level.max() * .003)[0][-1] + 1
    sound = sound[:last].copy()
    fade = min(len(sound), int(.03 * RATE))
    ramp = np.linspace(1, 0, fade)
    sound[-fade:] *= ramp if sound.ndim == 1 else ramp[:, None]
    return sound


def make_music(name):
    tempo, beats, tracks = score.THEMES[name]()
    count = round(beats * 60 / tempo * RATE)
    whole = fitted(play(tracks, tempo, zlib.crc32(name.encode())), count + int(TAIL * RATE))
    # The last chord rings on over the beginning, so the loop has no gap.
    loop = whole[:count].copy()
    loop[:len(whole) - count] += whole[count:]
    save(f"music_{name}", at_loudness(loop, THEME_LOUDNESS.get(name, MUSIC_LOUDNESS)), 1)


def make_air(name):
    length, target, maker = nature.LOOPS[name]
    save(f"air_{name}", at_loudness(maker(np.random.default_rng(zlib.crc32(name.encode())), length), target), 0)


def make_cue(name):
    length, tracks = score.CUES[name]
    sound = trimmed(fitted(play(tracks, 60, zlib.crc32(name.encode())), int(length * RATE)).mean(axis=1))
    save(name, sound / np.abs(sound).max() * 10 ** (CUE_PEAK.get(name, -9) / 20), 2)


def make_sound(name):
    peak, maker = nature.SOUNDS[name]
    sound = trimmed(maker(np.random.default_rng(zlib.crc32(name.encode()))))
    save(name, sound / np.abs(sound).max() * 10 ** (peak / 20), 2)


def main(wanted):
    jobs = [(make_music, name, f"music_{name}") for name in score.THEMES]
    jobs += [(make_air, name, f"air_{name}") for name in nature.LOOPS]
    jobs += [(make_cue, name, name) for name in score.CUES]
    jobs += [(make_sound, name, name) for name in nature.SOUNDS]
    with concurrent.futures.ProcessPoolExecutor() as pool:
        for job in [pool.submit(maker, name) for maker, name, file in jobs if not wanted or file in wanted]:
            job.result()


if __name__ == "__main__":
    main(sys.argv[1:])

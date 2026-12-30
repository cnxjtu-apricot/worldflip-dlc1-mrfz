"""Build the game loops and one-shots from the original stereo 48 kHz takes.

Requires Python, numpy and ffmpeg (imageio-ffmpeg also works). Game builds
read the checked-in Ogg/WAV assets directly and never require this script.
"""
import argparse
import json
import re
import shutil
import subprocess
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "game/audio"
FFMPEG = shutil.which("ffmpeg")
if not FFMPEG:
    from imageio_ffmpeg import get_ffmpeg_exe
    FFMPEG = get_ffmpeg_exe()
RATE = 48000

# Crossfade the last part of the take with the matching pickup BEFORE
# loop_start. The seam itself runs through consecutive source samples.
# (loop_start, loop_end, fade duration), in source seconds.
LOOPS = {
    "desk":    (12.287417, 114.287417, 1.45),
    "road":    (11.065083,  92.883265, 2.02),
    "patrol":  ( 3.344333, 151.431917,  .80),
    "route":   ( 8.424250, 114.049250,  .85),
    "archive": ( 4.582417, 106.120750,  .65),
    "market":  ( 4.187667,  77.331083,  .70),
    "beacon":  ( 3.199500,  85.199500,  .80),
    "forest":  ( 5.961917, 101.134331, 1.35),
    "desert":  ( 7.543667,  89.144917,  .85),
    "ocean":   ( 4.000667,  97.913583,  .95),
    "fort":    ( 3.871417,  88.315250,  .75),
    "factory": ( 5.010417,  98.760417, 0.85),
    "shrine":  ( 4.696750, 100.696750,  .80),
    "snow":    ( 9.987333, 110.632494, 3.35),
    "valley":  (20.296000, 102.796000, 2.50),
    "highway": ( 4.541250,  87.398417,  .64),
    "city":    (12.487417,  95.965678, 2.80),
}

# Match the beat across the change of arrangement near the middle of a
# take. Each tuple is (outgoing cut, length removed, overlap in seconds).
# The map includes an extra beat of silence in addition to one bar.
EDITS = {
    "desk":   (59.82, 3.0, 1.95),
    "route":  (59.78, 3.125, 1.50),
    "market": (59.95, 240/105, 1.35),
    "beacon": (59.86, 2.0, 1.36),
    "forest": (59.92, 240/116, 1.42),
    "desert": (59.92, 2.4, 1.85),
}


def read_wav(path):
    with wave.open(str(path)) as wav:
        assert wav.getparams()[:3] == (2, 2, RATE), path
        data = wav.readframes(wav.getnframes())
    return np.frombuffer(data, "<i2").reshape(-1, 2).astype("f") / 32768


def save_wav(path, data, rate=RATE):
    with wave.open(str(path), "wb") as wav:
        wav.setparams((1 if data.ndim == 1 else data.shape[1], 2, rate, 0, "NONE", "NONE"))
        wav.writeframes(np.rint(np.clip(data, -1, 1)*32767).astype("<i2").tobytes())


def render(*args):
    return subprocess.run([FFMPEG, "-v", "error", "-y", *args], check=True, capture_output=True).stdout


def analyze(path):
    proc = subprocess.run([FFMPEG, "-hide_banner", "-nostats", "-i", path,
                           "-af", "ebur128=peak=true", "-f", "null", "-"],
                          check=True, capture_output=True)
    summary = proc.stderr.decode("utf8", "replace").split("Summary:")[-1]
    return [float(re.search(key + r":\s+(-?[\d.]+)", summary)[1]) for key in ("I", "Peak", "LRA")]


def make_loop(path, master, dest):
    x = read_wav(path)
    a, b, n = (round(t * RATE) for t in LOOPS[path.stem])
    assert n < a < b - n and b <= len(x)
    result = x[a:b].copy()
    if path.stem in EDITS:
        edit, gap, fade = (round(t * RATE) for t in EDITS[path.stem])
        edit -= a
        assert 0 < fade < gap and fade < edit and edit+gap < len(result)-n
        blend = np.linspace(0, np.pi/2, fade, dtype="f")[:, None]
        result[edit-fade:edit] *= np.cos(blend)
        result[edit-fade:edit] += np.sin(blend)*result[edit+gap-fade:edit+gap]
        result = np.concatenate([result[:edit],result[edit+gap:]])
    pickup, tail = x[a-n:a], result[-n:]
    # Power-complementary for unrelated sounds, linear for matched waves.
    corr = np.clip((pickup*tail).mean() / np.sqrt((pickup**2).mean()*(tail**2).mean()), 0, 1)
    phase = np.linspace(0, np.pi/2, n, dtype="f")[:, None]
    tail[:] = (np.cos(phase)*tail + np.sin(phase)*pickup) / np.sqrt(1+corr*np.sin(phase*2))
    save_wav(master, result)
    loud, peak, _ = analyze(master)
    gain = min(-19 - loud, -1.8 - peak)
    result *= 10**(gain/20)
    save_wav(master, result)
    render("-i", master, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "4.6", dest)
    measure = analyze(dest)
    decoded = np.frombuffer(render("-i", dest, "-f", "f32le", "-"), "<f4").reshape(-1, 2)
    assert abs(len(decoded)-len(result)) < 256 and np.max(np.abs(decoded)) < 1
    step = float(np.max(np.abs(decoded[0]-decoded[-1])))
    assert step < .05, (dest.name, step)
    return {"seconds": round(len(result)/RATE, 3), "LUFS": measure[0], "dBTP": measure[1],
            "LRA": measure[2], "wrap_step": round(step, 5)}


def trim_cue(path):
    x = read_wav(path).mean(axis=1)
    x -= x.mean()
    peak = np.abs(x).max()
    assert peak > .001, path
    # Keep short pre-roll and the natural tail. Never normalize by the peak
    # alone: a clock tick and a sustained alarm have very different energy.
    active = np.flatnonzero(abs(x) > peak * .045)
    a = max(0, int(active[0])-240)
    b = min(len(x), int(np.flatnonzero(abs(x) > peak*.006)[-1])+1440)
    x = x[a:b].copy()
    x[:48] *= np.linspace(0, 1, 48)
    n = min(len(x)//5, 960)
    x[-n:] *= np.linspace(1, 0, n)
    return x / peak


def layers(name, source, main):
    # Retain a small-speaker transient on otherwise sub-heavy impacts.
    # All layers come from the same original effects session.
    if name not in {"guard", "rift", "wall"}:
        return main
    def take(key):
        return trim_cue(source / ("fx_" + key + ".wav"))
    parts = [(main, 0, 1., 1.)]
    if name == "guard":
        parts += [(take("post_alt"), 0, .58, .46), (take("deploy"), 0, .94, .64),
                  (take("bell"), .026, .72, .135)]
    elif name == "wall":
        parts += [(take("rail"), .001, 1.28, .71), (take("slab"), 0, 1.18, .31)]
    elif name == "rift":
        air = take("dash")
        parts = [(air[::-1], 0, 1.28, .68), (main, .185, .74, .87),
                 (air, .148, .62, .55), (main, .345, .55, .40),
                 (air, .376, .51, .22), (main, .524, .47, .18)]
    length = {"guard":.73, "wall":.225, "rift":1.02}[name]
    out = np.zeros(round(length*RATE), dtype="f")
    for data, delay, speed, scale in parts:
        start = round(delay*RATE)
        value = np.interp(np.arange(len(out)-start)*speed, np.arange(len(data)), data, right=0)
        out[start:] += scale*value
    fade = round(len(out)*.48)
    out[-fade:] *= np.linspace(1,0,fade)**2
    return out


def make_cue(path, dest):
    x = layers(dest.stem, path.parent, trim_cue(path))
    peak = np.abs(x).max()
    env = np.r_[0, np.cumsum(x.astype(float)**2)]
    win = min(4800, len(x))
    rms = np.sqrt(np.max(env[win:]-env[:-win])/win)
    x *= min(.83/peak, .17/rms)
    save_wav(dest, x)
    return {"seconds": round(len(x)/RATE, 4), "peak": round(float(np.max(abs(x))), 4)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ROOT/"local/audio/sources")
    parser.add_argument("--masters", type=Path, default=ROOT/"local/audio/masters")
    parser.add_argument("--only", choices=("music", "sfx"))
    parser.add_argument("names", nargs="*")
    args = parser.parse_args()
    args.masters.mkdir(exist_ok=True, parents=True)
    for kind in ["music", "sfx"]:
        if args.only and args.only != kind:
            continue
        out = OUTPUT/kind
        out.mkdir(exist_ok=True, parents=True)
        paths = ([args.source/(key+".wav") for key in LOOPS] if kind == "music" else
                 [p for p in sorted(args.source.glob("fx_*.wav")) if not p.stem.endswith("_alt")])
        report = {}
        for path in paths:
            key = path.stem.removeprefix("fx_")
            if args.names and key not in args.names:
                continue
            # A running editor can pick up a file while ffmpeg is still
            # writing it. Finish and check the take outside the watched tree.
            staged = args.masters / ("game_" + key + (".ogg" if kind == "music" else ".wav"))
            if kind == "music":
                stats = make_loop(path, args.masters/path.name, staged)
            else:
                if key in {"wall", "post", "wheel"}:
                    path = path.with_stem(path.stem+"_alt")
                staged = args.masters / "sfx" / (key + ".wav")
                staged.parent.mkdir(exist_ok=True)
                stats = make_cue(path, staged)
            dest = out / (key + staged.suffix)
            pending = dest.with_name("." + dest.name + ".part")
            shutil.copyfile(staged, pending)
            pending.replace(dest)
            report[key] = stats
            print(key, stats, flush=True)
        if not args.names:
            (args.masters/(kind+".json")).write_text(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()

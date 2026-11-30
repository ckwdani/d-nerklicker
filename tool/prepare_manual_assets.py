"""Prepare user-supplied manual knife assets, entirely offline.

Run from any directory with Python 3, Pillow, numpy, scipy, and soundfile
(libsndfile with MP3 decoding). These are build-time tools, not game packages.
For the existing local tools: PYTHONPATH=/tmp/kilo/audio-source-tools python3
tool/prepare_manual_assets.py. No downloads, synthesis, or source edits.
"""

import hashlib
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.signal import butter, resample_poly, sosfiltfilt
import soundfile as sf


ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / "example art"
AUDIO = ROOT / "assets/audio"
RATE = 22050
CEILING = 10 ** (-3 / 20)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def prepare_audio(filename, source_name, start, end, target_rms, loop=False):
    source = SOURCES / source_name
    audio, rate = sf.read(source, dtype="float64", always_2d=True)
    source_duration = len(audio) / rate
    audio = audio[round(start * rate):round(end * rate)].mean(axis=1)
    if rate != RATE:
        divisor = int(np.gcd(rate, RATE))
        audio = resample_poly(audio, RATE // divisor, rate // divisor)
    audio -= audio.mean()
    if loop:
        audio = sosfiltfilt(butter(2, 75, fs=RATE, btype="highpass", output="sos"), audio)
        audio = sosfiltfilt(butter(2, 4300, fs=RATE, output="sos"), audio)
        # Gently round isolated sharp transients, retaining the recorded strokes.
        knee = 5 * np.sqrt(np.mean(audio ** 2))
        audio = knee * np.tanh(audio / knee)
        count = round(0.18 * RATE)
        weight = np.linspace(0, 1, count)
        seam = audio[-count:] * (1 - weight) + audio[:count] * weight
        audio = np.concatenate((audio[count:-count], seam))
        processing = (
            "Mono 22050 Hz; source slice 0.08-2.94 s; gentle second-order "
            "75 Hz high-pass and 4.3 kHz low-pass; tanh transient rounding "
            "at 5x filtered RMS; 180 ms linear wrap crossfade; DC removal; "
            "RMS target -23 dBFS; peak ceiling -3 dBFS; near-zero circular "
            "boundary rotation; no silence insertion or pitch/time change."
        )
    else:
        count = round(0.012 * RATE)
        audio[:count] *= np.linspace(0, 1, count)
        audio[-count:] *= np.linspace(1, 0, count)
        processing = (
            "Mono 22050 Hz; one natural mmm, source slice 0.44-1.34 s "
            "including its decay; 12 ms edge fades; DC removal; RMS target "
            "-18 dBFS; peak ceiling -3 dBFS; no pitch/time modification."
        )
    audio -= audio.mean()
    audio *= min(10 ** (target_rms / 20) / np.sqrt(np.mean(audio ** 2)),
                 CEILING / np.max(np.abs(audio)))
    if loop:
        # Select an existing smooth zero crossing, never add an artificial gap.
        quantized = np.floor(audio * 32768) / 32768
        score = np.abs(np.diff(quantized)) + 0.05 * (
            np.abs(quantized[:-1]) + np.abs(quantized[1:]))
        rotation = int(np.argmin(score)) + 1
        audio = np.roll(audio, -rotation)
    destination = AUDIO / filename
    sf.write(destination, audio, RATE, subtype="PCM_16")
    actual, actual_rate = sf.read(destination)
    peak = float(20 * np.log10(np.max(np.abs(actual))))
    rms = float(20 * np.log10(np.sqrt(np.mean(actual ** 2))))
    block_size = RATE // 10
    blocks = [np.sqrt(np.mean(actual[i:i + block_size] ** 2))
              for i in range(0, len(actual) - block_size + 1, block_size)]
    assert actual_rate == RATE and np.isfinite(actual).all()
    assert peak <= -2.999 and rms > -35
    if loop:
        assert min(blocks) > 10 ** (-55 / 20)
        assert abs(actual[0] - actual[-1]) <= 2 / 32768
    else:
        assert 0.6 <= len(actual) / RATE <= 1.0
    entry = dict(
        file=filename, title=source_name, source_path=f"example art/{source_name}",
        provenance="User-provided local recording; author and license not verified.",
        license="unknown", source_sha256=digest(source),
        source_duration_seconds=source_duration,
        source_crop_seconds=[start, end], processing=processing,
        duration_seconds=len(actual) / RATE, sample_rate=RATE, channels=1,
        encoding="PCM_16", peak_dbfs=peak, rms_dbfs=rms,
        loop_boundary_step=float(abs(actual[0] - actual[-1])) if loop else None,
        sha256=digest(destination),
    )
    print(json.dumps(entry, indent=2))
    return entry


def main():
    image = Image.open(SOURCES / "knife.png").convert("RGBA")
    bounds = image.getchannel("A").getbbox()
    cropped = image.crop(bounds)
    cropped.save(ROOT / "assets/images/shop/knife.png", optimize=True, compress_level=9)
    print(f"Knife: source={image.size}, crop={bounds}, output={cropped.size}; "
          "blade hotspot=(23, 131); suggested display width=192 px")
    cutting = prepare_audio("knife_cutting.wav", "08_sawing_loop_natural.wav",
                            0.08, 2.94, -23, loop=True)
    positive = prepare_audio(
        "customer_positive.wav",
        "mrstokes302-mmm-male-voice-sfx-mrstokes302-424185.mp3",
        0.44, 1.34, -18)
    manifest_path = AUDIO / "SOURCES.json"
    manifest = json.loads(manifest_path.read_text())
    manifest.pop("license_url", None)
    manifest["license"] = "Mixed; see per-asset license and provenance."
    manifest["notes"] = (
        "Real recordings, not synthesized. User-provided knife and positive "
        "recordings have unknown/unverified licenses, not CC0. Other entries "
        "retain their individually verified source and license information. "
        "Reproduce manual assets offline with tool/prepare_manual_assets.py."
    )
    entries = []
    for entry in manifest["assets"]:
        if entry["file"] in ("cutter_idle.wav", "knife_cutting.wav"):
            entries.append(cutting)
        elif entry["file"] == "customer_positive.wav":
            entries.append(positive)
        else:
            entries.append(entry)
    manifest["assets"] = entries
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()

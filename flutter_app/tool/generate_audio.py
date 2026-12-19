"""Regenerate short PCM sound cues from the original HTML synthesizer notes.

Usage: python3 tool/generate_audio.py
"""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

RATE = 44100
CUES = {
    "select": ([440], "sine", 1.08, 0.42),
    "error": ([190], "triangle", 1.08, 0.36),
    "pour": ([510, 720], "sine", 0.72, 0.40),
    "seal": ([587, 740, 988], "sine", 1.08, 0.48),
    "win": ([523, 659, 784, 1047], "sine", 1.08, 0.52),
}
OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "audio"


def synth(notes: list[int], waveform: str, slide: float, peak: float) -> bytes:
    length = int((0.08 * (len(notes) - 1) + 0.32) * RATE)
    samples = [0.0] * length
    for index, frequency in enumerate(notes):
        start = int(index * 0.08 * RATE)
        phase = 0.0
        for offset in range(int(0.29 * RATE)):
            pos = start + offset
            if pos >= length:
                break
            seconds = offset / RATE
            note_frequency = frequency * slide ** (min(seconds, 0.18) / 0.18)
            phase += math.tau * note_frequency / RATE
            tone = math.sin(phase)
            if waveform == "triangle":
                tone = 2 / math.pi * math.asin(tone)
            attack = min(1.0, seconds / 0.016)
            release = max(0.0, min(1.0, (0.29 - seconds) / 0.055))
            envelope = attack * release * math.exp(-8.0 * seconds)
            samples[pos] += tone * envelope
    loudest = max(abs(sample) for sample in samples)
    return b"".join(
        struct.pack("<h", round(sample / loudest * peak * 32767))
        for sample in samples
    )


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for name, (notes, waveform, slide, peak) in CUES.items():
        path = OUTPUT / f"{name}.wav"
        with wave.open(str(path), "wb") as audio:
            audio.setnchannels(1)
            audio.setsampwidth(2)
            audio.setframerate(RATE)
            audio.writeframes(synth(notes, waveform, slide, peak))
        print(f"{path.name}: {path.stat().st_size} bytes")


if __name__ == "__main__":
    main()

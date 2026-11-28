#!/usr/bin/env python3
"""Genera i suoni del terminale ABT Pro (WAV 44.1 kHz, 16 bit, stereo)."""

import math
import os
import struct
import sys
import wave

RATE = 44100


def write(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(2)
        out.setsampwidth(2)
        out.setframerate(RATE)
        frames = bytearray()
        for value in samples:
            clipped = max(-1.0, min(1.0, value))
            data = int(clipped * 32767)
            frames += struct.pack("<hh", data, data)
        out.writeframes(bytes(frames))


def envelope(index, total, attack=0.01, release=0.25):
    t = index / total
    if t < attack:
        return t / attack
    if t > 1 - release:
        return max(0.0, (1 - t) / release)
    return 1.0


def tone(freq, seconds, volume=0.4, harmonic=0.25, sweep=0.0):
    total = int(RATE * seconds)
    samples = []
    phase = 0.0
    for index in range(total):
        t = index / RATE
        f = freq + sweep * (index / total)
        phase += 2 * math.pi * f / RATE
        value = math.sin(phase) + harmonic * math.sin(phase * 2) + 0.12 * math.sin(phase * 3)
        samples.append(value * volume * envelope(index, total) / 1.37)
    return samples


def silence(seconds):
    return [0.0] * int(RATE * seconds)


def mix(parts):
    length = max(len(part) for part in parts)
    output = [0.0] * length
    for part in parts:
        for index, value in enumerate(part):
            output[index] += value
    return output


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)

    success = mix([tone(660, 0.12, 0.5, 0.2), silence(0.08) + tone(990, 0.22, 0.5, 0.15)])
    write(os.path.join(out, "pro-success.wav"), success)

    error = mix([tone(320, 0.16, 0.4, 0.3, -80), silence(0.06) + tone(220, 0.26, 0.4, 0.2, -40)])
    write(os.path.join(out, "pro-error.wav"), error)

    auth = mix([tone(520, 0.18, 0.35, 0.1, 120), silence(0.1) + tone(880, 0.3, 0.3, 0.1)])
    write(os.path.join(out, "pro-auth.wav"), auth)

    tap = tone(1300, 0.05, 0.3, 0.4, -200)
    write(os.path.join(out, "pro-tap.wav"), tap)

    coin = mix([tone(1046, 0.09, 0.45, 0.25), silence(0.05) + tone(1568, 0.18, 0.4, 0.2)])
    write(os.path.join(out, "pro-coin.wav"), coin)

    notify = mix([tone(880, 0.14, 0.35, 0.1), silence(0.05) + tone(1174, 0.2, 0.35, 0.1)])
    write(os.path.join(out, "pro-notify.wav"), notify)

    print("ok", len(os.listdir(out)))


if __name__ == "__main__":
    main()

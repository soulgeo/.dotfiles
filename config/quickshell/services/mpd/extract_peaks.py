#!/usr/bin/env python3
import array
import hashlib
import math
import os
import subprocess
import sys


def main():
    if len(sys.argv) < 4:
        return 0

    cache_dir, track, bars_raw = sys.argv[1], sys.argv[2], sys.argv[3]
    try:
        bars = int(bars_raw)
    except ValueError:
        return 0

    if bars <= 0 or not track:
        return 0

    try:
        os.makedirs(cache_dir, exist_ok=True)
    except OSError:
        return 0

    try:
        st = os.stat(track)
        sig = f"{st.st_size}:{int(st.st_mtime)}"
    except OSError:
        sig = "0"

    key_input = f"{track}:{sig}:{bars}".encode("utf-8", errors="surrogateescape")
    key = hashlib.sha1(key_input).hexdigest()[:16]
    cache = os.path.join(cache_dir, f"peaks_{key}.txt")

    if os.path.isfile(cache) and os.path.getsize(cache) > 0:
        with open(cache, "r", encoding="utf-8") as f:
            sys.stdout.write(f.read())
        return 0

    try:
        proc = subprocess.run(
            [
                "ffmpeg", "-v", "error", "-nostdin", "-vn", "-sn", "-dn",
                "-i", track, "-map", "0:a:0", "-ac", "1", "-ar", "1000", "-f", "s16le", "-",
            ],
            capture_output=True,
            check=True,
        )
    except Exception:
        return 0

    buf = proc.stdout
    n = len(buf) // 2
    if n <= 0:
        return 0

    samples = array.array("h")
    samples.frombytes(buf[: n * 2])
    if sys.byteorder != "little":
        samples.byteswap()

    scale = 1.0 / 32768.0
    raw = []
    for b in range(bars):
        s = (b * n) // bars
        e = ((b + 1) * n) // bars
        if e <= s:
            e = min(n, s + 1)
        peak = 0
        sq_sum = 0.0
        for i in range(s, e):
            v = samples[i]
            av = -v if v < 0 else v
            if av > peak:
                peak = av
            sq_sum += v * v
        p_norm = peak * scale
        rms_norm = math.sqrt(sq_sum / (e - s)) * scale
        raw.append(0.65 * rms_norm + 0.35 * p_norm)

    hi = max(raw) if raw else 0.0
    if hi <= 0.0:
        return 0

    inv = 1.0 / hi
    out = ",".join(f"{((x * inv) ** 0.82):.4f}" for x in raw)

    tmp = f"{cache}.part.{os.getpid()}"
    try:
        with open(tmp, "w", encoding="utf-8") as f:
            f.write(out)
        os.replace(tmp, cache)
    except OSError:
        pass

    print(out)
    return 0


if __name__ == "__main__":
    sys.exit(main())

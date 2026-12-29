#!/bin/sh
# Reproducible end-to-end benchmarks for Halide.
#
# Builds the release binary, runs the in-process `blood bench` harness, then
# times key CLI operations (fit, convert, info, card, batch) over a corpus
# generated deterministically with python3's standard library (gradient PNG
# encodes vary by zlib version, so treat absolute numbers as indicative and
# compare runs on the same machine). Each CLI scenario runs RUNS times; the
# median wall time is reported. Override with RUNS=N.
set -eu
cd "$(dirname "$0")/.."
RUNS=${RUNS:-5}

echo "== build =="
blood build halide.main -o halide --release

echo "== blood bench (in-process) =="
blood bench --samples 5

echo "== CLI timings =="
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT INT TERM

python3 - "$WORK" <<'PY'
import json, struct, sys, zlib
work = sys.argv[1]

def chunk(kind, data):
    body = kind + data
    return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

def gradient_png(path, w, h):
    rows = []
    for y in range(h):
        row = bytearray([0])
        for x in range(w):
            row += bytes((x * 255 // w, y * 255 // h, ((x // 8 + y // 8) % 2) * 255))
        rows.append(bytes(row))
    data = b"\x89PNG\r\n\x1a\n"
    data += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    data += chunk(b"IDAT", zlib.compress(b"".join(rows), 6))
    data += chunk(b"IEND", b"")
    open(path, "wb").write(data)

gradient_png(f"{work}/big.png", 3000, 2000)
import os
os.makedirs(f"{work}/batchin/sub", exist_ok=True)
gradient_png(f"{work}/batchin/a.png", 800, 600)
gradient_png(f"{work}/batchin/sub/b.png", 800, 600)
# One corrupt file so batch exercises its failure path without exiting 0.
open(f"{work}/batchin/broken.png", "wb").write(b"not an image")

card = {
    "width": 1200, "height": 630, "theme": "light", "accent": "#16a34a",
    "brand": "desglose.online", "badge": "Ahorro estimado",
    "title": "Estimated monthly savings", "hero": "$ 125.000",
    "delta": "-29.8% vs current provider", "delta_tone": "positive",
    "footer": "desglose.online",
    "kpis": [
        {"label": "Current provider", "value": "$ 178.000"},
        {"label": "Halide plan", "value": "$ 53.000", "delta": "-70.2%", "delta_tone": "positive"},
    ],
    "rows": [
        {"label": "Compute", "value": "$ 92.000"},
        {"label": "Storage", "value": "$ 14.000", "note": "estimated"},
        {"label": "Total", "value": "$ 125.000", "highlight": True},
    ],
}
open(f"{work}/card.json", "w").write(json.dumps(card))
print("corpus ready in", work)
PY

time_cmd() {
    # $1 = label, rest = command; prints median ms over RUNS runs.
    label=$1
    shift
    runs_file="$WORK/runs.txt"
    : > "$runs_file"
    run_i=0
    while [ "$run_i" -lt "$RUNS" ]; do
        start=$(python3 -c "import time; print(time.time_ns())")
        "$@" >/dev/null 2>&1 || true
        end=$(python3 -c "import time; print(time.time_ns())")
        python3 -c "print(($end - $start) / 1000000)" >> "$runs_file"
        run_i=$((run_i + 1))
    done
    median=$(python3 -c "
import statistics
print(f'{statistics.median([float(x) for x in open(\"$runs_file\") if x.strip()]):.1f}')
")
    printf '%-28s median %10s ms (runs: %s)\n' "$label" "$median" "$(tr '\n' ' ' < "$runs_file")"
}

time_cmd "fit 3000x2000 -> 800x800 webp" \
    ./halide fit "$WORK/big.png" --size 800x800 --webp -o "$WORK/out.webp"
time_cmd "convert 3000x2000 -> jpeg q82" \
    ./halide convert "$WORK/big.png" --jpeg --quality 82 -o "$WORK/out.jpg"
time_cmd "info 3000x2000 (json)" \
    ./halide info "$WORK/big.png" --json
time_cmd "card 1200x630" \
    ./halide card "$WORK/card.json" -o "$WORK/card.png"
time_cmd "batch 800x600 x2 (+corrupt)" \
    ./halide batch "$WORK/batchin" --out "$WORK/batchout" --max 400 --webp

echo "outputs:"
ls -lh "$WORK"/out.webp "$WORK"/out.jpg "$WORK"/card.png
./halide info "$WORK/out.webp" --json
./halide info "$WORK/card.png" --json
echo "bench done (corpus in $WORK is removed on exit; set RUNS to taste)"

<p align="center">
  <img src="brand/banner.png" alt="Halide: fast image optimization and declarative PNG cards in one tiny native binary" width="1280" />
</p>

```sh
# Clean and resize product uploads
halide fit supplier-photo.jpg --size 800x800 --pad white --webp -o sku-104.webp

# Batch-optimize a folder across all CPU cores
halide batch uploads/ --out public/img/ --max 1200 --strip --webp

# Inspect an upload
halide info sku-104.webp --json

# Render a crisp shareable PNG card for WhatsApp or og:image
halide card savings.json -o whatsapp-card.png
```

Halide replaces ImageMagick, Sharp/libvips, and headless-Chrome screenshot workers with a single
native binary and strict memory budgets—built for web apps that process user/supplier image uploads
and generate shareable visual cards.

Two tightly focused modes in one tool:

1. **Image pipeline (`fit`, `convert`, `batch`, `info`):**
   - Resize, smart center-crop, or square-pad product photos (`--pad white|transparent|#hex`).
   - Convert between PNG, JPEG, and WebP (plus GIF/BMP/QOI/PPM/PGM input) with quality and byte limits.
   - Honor EXIF orientation before stripping all metadata, and extract dimensions, aspect ratio,
     and dominant color.
   - Parallel batch processing across CPU cores, preserving subdirectories.
2. **Declarative card renderer (`card`):**
   - Turn small JSON specs into crisp PNGs for **WhatsApp link previews, `og:image` tags, and
     shareable KPI/savings cards**—no Chromium, no Puppeteer, no Canvas native headaches.
   - Supports logos, built-in geometric typography, KPI blocks, signed green/red deltas,
     comparison rows, and rounded badges.

## CLI

| Command | What it does |
|---|---|
| `halide fit IN -o OUT` | Resize, crop, or pad a single image and convert format |
| `halide convert IN -o OUT` | Change format and strip metadata without resizing |
| `halide batch DIR --out DIR` | Process a directory tree of images in parallel |
| `halide info IN [--json]` | Print dimensions, format, byte size, aspect ratio, and dominant color |
| `halide card SPEC.json -o OUT.png` | Render a declarative JSON card spec to PNG |

Common image options:

| Option | Meaning |
|---|---|
| `--size WxH` | Target box. With `--crop` or `--pad` the output is exactly `WxH` |
| `--max N` | Limit the longest edge to `N` pixels (never upscales) |
| `--crop` | Center-crop to fill `--size WxH` exactly |
| `--pad COLOR` | Center on a `--size WxH` canvas (`white`, `black`, `transparent`, `#hex`) |
| `--background COLOR` | Matte color for JPEG output and padding (default white) |
| `--png`, `--jpeg`, `--webp` | Output format; otherwise inferred from `-o` or kept from the input |
| `--quality N` | JPEG quality, 1–100 (default 82) |
| `--max-bytes N` | Fail if output exceeds `N` bytes (JPEG steps quality down first) |
| `--strip` | Accepted for compatibility; every output is re-encoded without metadata |
| `--no-orient` | Ignore EXIF orientation instead of applying it before stripping |
| `-o`, `--out PATH` | Output file or directory |

`info --json` prints a compact object like:

```json
{"width":1200,"height":800,"format":"jpeg","bytes":184231,"aspect":1.5,"aspect_ratio":"3:2","dominant_color":"#aabbcc","has_alpha":false,"orientation":1}
```

## Formats and limits

| | |
|---|---|
| Input | PNG (all color types, 1–16 bits per channel, interlaced), JPEG, WebP, GIF (first frame), BMP, QOI, PPM (`P3`/`P6`), PGM (`P2`/`P5`, expanded to grayscale RGB) |
| Output | PNG, JPEG (quality 1–100), lossless WebP |
| Pixel budget | Decoding and resizing refuse images over 32,000,000 pixels; `--size`/`--max` dimensions are 1–16384 |
| Cards | 64x48 minimum, at most 4096x4096 and 16,000,000 pixels |

Behavior worth knowing:

- **16-bit (HDR) PNG/PPM inputs are accepted and reduced to 8-bit output**
  (PNG keeps the high byte per channel; PPM rescales by maxval). There is no
  tone mapping, so very bright/dark detail beyond 8 bits is quantized.
- **Color profiles are not color-managed.** Embedded ICC profiles and
  `gAMA`/`cHRM`/`sRGB` chunks are ignored on decode and stripped on encode;
  color values pass through unchanged. Every output is re-encoded, so EXIF,
  XMP, and IPTC metadata never survives (EXIF orientation is applied to the
  pixels first unless `--no-orient`).
- **Alpha** is preserved in PNG/WebP output. JPEG flattens onto `--background`
  (default white). `--pad transparent` keeps a transparent border.
- **Corrupt or truncated inputs fail cleanly**: exit code 1 with a
  `halide: ...` message on stderr and no output file written by
  `fit`/`convert`/`card`. Usage errors exit 2. `batch` keeps going and exits
  1 if any file failed; hidden files and symlinks are skipped.

## Card spec

```json
{
  "width": 1200,
  "height": 630,
  "theme": "light",
  "accent": "#16a34a",
  "brand": "desglose.online",
  "logo": "brand/logo.png",
  "badge": "Ahorro estimado",
  "title": "Estimated monthly savings",
  "hero": "$ 125.000",
  "delta": "-29.8% vs current provider",
  "delta_tone": "positive",
  "footer": "desglose.online",
  "kpis": [
    { "label": "Current provider", "value": "$ 178.000" },
    { "label": "Halide plan", "value": "$ 53.000", "delta": "-70.2%", "delta_tone": "positive" }
  ],
  "rows": [
    { "label": "Compute", "value": "$ 92.000" },
    { "label": "Storage", "value": "$ 14.000", "note": "estimated" },
    { "label": "Total", "value": "$ 125.000", "highlight": true }
  ]
}
```

All fields are optional except what you want to show. `width` and `height` default to
`1200x630` (up to `4096x4096`). `theme` is `light` or `dark`. `delta` and each KPI's `delta`
automatically render green for a leading `+` and red for a leading `-`; set `delta_tone` to
`positive`, `negative`, or `neutral` to override (for example when a price drop is good news).
`logo` is an image path resolved relative to the spec file and composited at the header's left
edge. `rows[].highlight` accents the value and card border; `rows[].tone` accepts
`positive`, `negative`, or `accent`.

Layout notes: titles wrap to at most two lines (longer titles shrink, then
truncate). Long text in the brand, badge, hero, KPI, row, and footer fields
shrinks to fit its slot. Dense specs that cannot fit the card at minimum
sizes omit the KPI boxes/rows past the content area instead of overflowing
onto the footer. Characters outside the built-in font render as placeholder
boxes. Runnable specs live in [`examples/`](examples/savings.json)
(`savings.json`, `dark-kpi.json`, `dense-report.json`).

## Build and test

```sh
blood check
blood test
blood build halide.main -o halide
```

## Benchmarks

```sh
blood bench                              # in-process pipeline/card timings
RUNS=5 sh scripts/bench.sh               # release build + CLI timings on a generated corpus
```

`scripts/bench.sh` generates its corpus deterministically (gradient PNGs and a
card spec) in a temp directory and reports median wall times per CLI scenario.
Example `blood bench` medians on the development machine (indicative only):

| Benchmark | Median |
|---|---|
| `bench_info_gradient` (1600x1200 decode + dominant) | ~7 ms |
| `bench_convert_jpeg` / `bench_convert_webp` (1600x1200) | ~18 ms / ~11 ms |
| `bench_fit_contain_downscale` (2400x1800 -> 800) | ~35 ms |
| `bench_card_render` (1200x630) | ~22 ms |
| `bench_gray_expand` (1600x1200 PGM) | ~6 ms |

## Status

Implemented in [Blood](https://blood-lang.org) 0.0.22 on the official `image` and `svg` packages.
Current notes:

- PNG, baseline JPEG, and lossless WebP output are supported; the `--quality` flag applies to
  JPEG only because WebP encoding is lossless VP8L.
- Every processed image is decoded and re-encoded, so EXIF/XMP/IPTC metadata is always stripped;
  EXIF orientation is applied to pixels first unless `--no-orient` is passed.
- Card text uses a self-contained monoline geometric font (no system fonts or font files needed),
  covering ASCII, common Spanish/European accents, `€`, `£`, `¿`, `¡`, dashes, and bullets.
- [`stress_tests.blood`](stress_tests.blood) covers corrupt/truncated files, extreme
  dimensions, alpha, bit depths, color profiles, graymaps, EXIF fuzzing, and dense card
  layouts; all fixtures are generated programmatically.

## License

[MIT](LICENSE)

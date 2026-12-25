<p align="center">
  <img src="brand/logo.jpg" alt="Halide: a matte obsidian mechanical camera aperture with brushed-silver rim highlights" width="160" />
</p>

<h1 align="center">Halide</h1>

<p align="center">
  <strong>Fast image optimization and declarative PNG card rendering, in one tiny binary.</strong><br/>
  Written in <a href="https://blood-lang.org">Blood</a>
</p>

```sh
# Clean and resize product uploads
halide fit supplier-photo.jpg --size 800x800 --pad white --webp -o sku-104.webp

# Batch-optimize a folder across all CPU cores
halide batch uploads/ --out public/img/ --max 1200 --strip --webp

# Render a crisp shareable PNG card for WhatsApp or og:image
halide card savings.json -o whatsapp-card.png
```

Halide replaces ImageMagick, Sharp/libvips, and headless-Chrome screenshot workers with a single
native binary and strict memory budgets—built for web apps that process user/supplier image uploads
and generate shareable visual cards.

Two tightly focused modes in one tool:

1. **Image pipeline (`fit`, `convert`, `batch`, `info`):**
   - Resize, smart crop, or square-pad product photos (`--pad white|transparent|#hex`).
   - Convert between PNG, JPEG, and WebP with predictable quality and size limits.
   - Strip EXIF/metadata safely and extract dimensions, aspect ratio, and dominant color.
   - Parallel batch processing across CPU cores.
2. **Declarative card renderer (`card`):**
   - Turn small JSON specs into crisp PNGs for **WhatsApp link previews, `og:image` tags, and shareable KPI/savings cards**—no Chromium, no Puppeteer, no Canvas native headaches.
   - Supports logos, typography, KPI blocks, signed green/red deltas, comparison rows, and rounded badges.

## Planned CLI

| Command | What it does |
|---|---|
| `halide fit IN -o OUT` | Resize, crop, or pad a single image and convert format |
| `halide batch DIR --out DIR` | Process a directory of images in parallel |
| `halide info IN --json` | Print dimensions, format, byte size, and dominant color |
| `halide card SPEC.json -o OUT.png` | Render a declarative JSON card spec to PNG |

## Card spec (draft)

```json
{
  "width": 1200,
  "height": 630,
  "theme": "light",
  "accent": "#16a34a",
  "title": "Estimated monthly savings",
  "hero": "$ 125.000",
  "delta": "-29.8% vs current provider",
  "footer": "desglose.online"
}
```

## Status

Early design & scaffolding. Implementation in [Blood](https://blood-lang.org) is starting next.

## License

[MIT](LICENSE)

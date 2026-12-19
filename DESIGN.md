# Pebble. — Design System (`DESIGN.md`)

> Canonical visual, shader, motion, and acoustic specification for **Pebble. — Liquid Mercury & Titanium Chrome (Atmosphere)**.

---

## 1. Genre & Signature Material

- **Genre:** **Atmosphere** (Opal / Apple Pro industrial craft).
- **Signature Material:** **Liquid Mercury & Brushed Titanium Chrome** — a real-time 60 fps 3D SDF raymarched liquid-metal pebble (`shaders/liquid_mercury.frag`) floating in calm studio light.
- **Signature Interaction:** Completing any habit launches a molten titanium droplet from below that stretches a real smooth-minimum (`smin`) liquid bridge into the core orb, merges seamlessly with a dampened chrome surface ripple, grows the orb's mass & score, and triggers a custom liquid-mercury acoustic coalescence chime.

---

## 2. Color Tokens (Monochrome Titanium + Single Ice-Chrome Accent)

| Role | Dark — Titanium Obsidian | Light — Brushed Silver | Usage |
| --- | --- | --- | --- |
| `canvas` | `#0A0B0E` | `#F3F4F6` | Matte obsidian / brushed-silver studio backdrop |
| `surface` | `#14161B` | `#FFFFFF` | Translucent titanium-glass rows, metric pills, dock, inputs |
| `surfaceMuted` | `#1D2028` | `#E8EBF0` | Active dock capsule, secondary chips, track fills |
| `border` | `#262A34` | `#E1E4EB` | Crisp 1px specular hairline border |
| `ink` | `#F5F7FA` | `#0E1014` | Primary typography & tabular hero score |
| `inkMuted` | `#8E95A3` | `#6B7280` | Secondary labels, dates, inactive icons |
| `accent` | `#A8C7FA` | `#3B6EE8` | Single cool chrome-blue accent (active check, score ▲, chart, rim) |
| `danger` | `#F07575` | `#C83E4D` | Destructive actions & validation errors only |

---

## 3. Typography & Layout System

- **Font:** Bundled offline **Plus Jakarta Sans** (`400`, `500`, `600`, `700`, `800`) with `FontFeature.tabularFigures()` on all numbers (`84`, `2/3`, `12d`, `92%`).
- **Spacing scale:** `4` · `8` · `16` · `24` · `32` dp (`22dp` horizontal margins).
- **Radius:** `16dp` for glass rows/pills/inputs, `999dp` for floating capsule dock & check circles.
- **Today composition:** `Pebble.` + collapsible `Fri, Dec 18` date strip → **3D Liquid Mercury Orb** → large tabular score (`84 ▲`) → 3 sleek glass metric pills (`Today`, `Streak`, `Week`) → translucent chrome-glass habit rows → minimal 4-tab floating dock.

---

## 4. Liquid Titanium Sound Design (`SoundPool`)

- `pebble_open.wav`: Deep titanium sub-swell + crystalline chrome overtone shimmer.
- `pebble_add.wav`: Cool metallic droplet *plink* + short brushed-titanium tail.
- `pebble_check.wav`: **Liquid mercury coalescence** — rising fluid pitch-glide *bloop-merge* layered with a cool chrome harmonic bell.
- `pebble_complete.wav`: Resonant liquid-titanium harmonic chord wash when reaching 100%.

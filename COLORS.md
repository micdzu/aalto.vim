# aalto — the actual numbers

This file is the computed counterpart to the README. The README explains *why* the palette is built the way it is — the Aalto materials, the OKLCH engine, the perceptual hierarchy. This file is simply **every final hex value the engine renders**, for both variants, so you can paste aalto into a terminal emulator, a CSS file, a status line, or a port without running Vim or doing color math yourself.

One distinction matters more than anything else here, because it is the usual source of confusion. The material table in the README lists the **base hex codes** — the hand-picked inputs (`blue`, `copper`, …). Those are not what you see on screen: the engine re-positions every role's lightness to its perceptual slot, re-scales chroma, enforces the contrast floors and gamut-fits the result. What Vim actually renders — and what your terminal should use — is the **final hex** column below. Both columns are shown so you can trace each final value back to its input.

**This file is generated.** Run `tools/dump_palette.vim` inside Vim and feed its output to `tools/generate_docs.py`; do not edit it by hand. The OKLCH triples, WCAG contrast ratios, the 16 ANSI slots and the xterm-256 fallback indexes are recomputed by the generator from the hex values, independently of the engine's own implementation, so a drift between the two shows up as a wrong number rather than as two implementations agreeing on the same mistake.

## Dark variant (winter lamplight)

### Syntax roles and neutrals

| Role | Material | Base hex (input) | Final hex (rendered) | OKLCH L / C / h | Contrast vs bg | xterm-256 |
| --- | --- | --- | --- | --- | --- | --- |
| Background | Artek black linoleum | #191A1B *(unchanged)* | **`#191A1B`** | 0.217 / 0.002 / 248° | 1.00:1 | 16 |
| Foreground | birch plywood, warm off-white | #EAE1D8 *(unchanged)* | **`#EAE1D8`** | 0.914 / 0.016 / 68° | 13.49:1 | 188 |
| Secondary text | plain fabric | #706873 *(unchanged)* | **`#706873`** | 0.528 / 0.020 / 317° | 3.25:1 | 60 |
| Emphasis text | bleached birch | #F5F0E6 *(unchanged)* | **`#F5F0E6`** | 0.956 / 0.014 / 85° | 15.34:1 | 230 |
| Definition | ceramic blue (signature blue) | #6880D4 | **`#6B84D8`** | 0.632 / 0.130 / 270° | 4.91:1 | 68 |
| Constant | oxidized copper | #B87333 | **`#B47A47`** | 0.629 / 0.099 / 61° | 4.83:1 | 137 |
| String | Artek green linoleum | #799072 | **`#778A71`** | 0.611 / 0.043 / 138° | 4.70:1 | 101 |
| Comment | plain fabric | #706873 | **`#858186`** | 0.608 / 0.009 / 319° | 4.55:1 | 102 |
| Error | Artek red linoleum | #C46C66 | **`#E57A73`** | 0.698 / 0.134 / 25° | 6.11:1 | 174 |
| Warning | patinated bronze | #A18840 | **`#AF9239`** | 0.670 / 0.112 / 91° | 5.80:1 | 137 |
| Info | Artek light blue linoleum | #265A6A | **`#5D98AB`** | 0.646 / 0.068 / 221° | 5.43:1 | 67 |
| Hint | Artek light blue linoleum, quieter | #265A6A | **`#5993A5`** | 0.630 / 0.066 / 220° | 5.10:1 | 67 |

The four text roles sit on a strictly rising contrast ladder — comment 4.55 < string 4.70 < constant 4.83 < definition 4.91 — which is the engine's perceptual hierarchy made measurable. Every one of them clears the WCAG AA 4.5:1 text floor against the background. The signals climb their own ladder: hint 5.10 < info 5.43 < warn 5.80 < error 6.11, each step at least 0.3 above the previous, so severity is legible even where hue is not. Info and hint share the Artek light blue linoleum hue on purpose; only lightness separates them, and the chain guarantees the separation is real.

### Surfaces

| Surface | Derivation | Final hex | OKLCH L / C / h | Contrast vs bg | xterm-256 |
| --- | --- | --- | --- | --- | --- |
| bg_light | float / popup background | **`#202830`** | 0.273 / 0.019 / 249° | 1.17:1 | 17 |
| cursorline | cursor line, color column | **`#1E262E`** | 0.264 / 0.019 / 249° | 1.14:1 | 16 |
| selection | visual selection, search | **`#2A333C`** | 0.316 / 0.020 / 248° | 1.36:1 | 23 |
| bg_float | alias of bg_light (floats share the structural surface) | **`#202830`** | 0.273 / 0.019 / 249° | 1.17:1 | 17 |

None of these hex codes exists in the source file — they are all derived, which is why they are the hardest part of the scheme to reproduce by eye. `bg_light` and `cursorline` are structural: fixed fractions of the lightness headroom above the background. `selection` is perceptual: the engine walks lightness away from the background until the OKLab distance reaches ΔE ≈ 0.10 — a raised eyebrow, not a shout. The derivations are in `ApplyVariants()`.

### Diff colors

| Group | Text color | Surface (bg tinted toward the role, 15%) |
| --- | --- | --- |
| `DiffAdd` | `#778A71` | **`#1C1F1D`** |
| `DiffChange` | `#B47A47` | **`#231D18`** |
| `DiffDelete` | `#E57A73` | **`#271C1B`** |
| `DiffText` | `#6B84D8` | **`#1A1E28`** |

Diff surfaces are `TintSurface(bg, role, 0.15)`: the background pulled 15% toward the diff role in Lab space, with lightness moving only a third of the way, so the surface reads as tinted rather than painted.

### Headings

| Level | Hue base | Weight | Chroma | Final hex | Contrast vs bg |
| --- | --- | --- | --- | --- | --- |
| heading1 | blue | 1.00 | 1.00 | **`#677FD3`** | 4.61:1 |
| heading2 | magenta | 0.91 | 0.93 | **`#B4733A`** | 4.53:1 |
| heading3 | green | 0.83 | 0.86 | **`#74876E`** | 4.51:1 |
| heading4 | cyan | 0.74 | 0.79 | **`#628897`** | 4.55:1 |
| heading5 | blue | 0.66 | 0.71 | **`#6F81BA`** | 4.59:1 |
| heading6 | magenta | 0.57 | 0.64 | **`#A57955`** | 4.54:1 |
| heading7 | green | 0.49 | 0.57 | **`#798676`** | 4.55:1 |
| heading8 | cyan | 0.40 | 0.50 | **`#6F868E`** | 4.55:1 |

Headings cycle four hues — blue, copper, green, linoleum — instead of fading a single hue, because a one-hue fade reads as "everything is blue" on a real screen. Levels 5–8 are the same four hues, quieter. All eight clear the 4.5:1 text floor.

## Light variant (summer daylight)

### Syntax roles and neutrals

| Role | Material | Base hex (input) | Final hex (rendered) | OKLCH L / C / h | Contrast vs bg | xterm-256 |
| --- | --- | --- | --- | --- | --- | --- |
| Background | birch plywood wall, warm cream | #F2EDE6 *(unchanged)* | **`#F2EDE6`** | 0.948 / 0.011 / 77° | 1.00:1 | 230 |
| Foreground | deep charcoal with violet shadow | #2B2740 *(unchanged)* | **`#2B2740`** | 0.289 / 0.045 / 291° | 12.29:1 | 17 |
| Secondary text | plain fabric in sunlight | #9A948C | **`#8E8880`** | 0.630 / 0.014 / 75° | 3.01:1 | 102 |
| Emphasis text | violet-gray, secondary text | #4A4656 *(unchanged)* | **`#4A4656`** | 0.404 / 0.027 / 297° | 7.83:1 | 59 |
| Definition | ceramic blue (signature blue) | #5067C1 | **`#4A60B9`** | 0.518 / 0.142 / 270° | 4.92:1 | 61 |
| Constant | oxidized copper, darkened | #8A5A3C | **`#875F46`** | 0.521 / 0.064 / 53° | 4.80:1 | 95 |
| String | Artek green linoleum | #5C7953 | **`#596F52`** | 0.515 / 0.052 / 138° | 4.72:1 | 59 |
| Comment | plain fabric | #9A948C | **`#6D6B67`** | 0.528 / 0.007 / 85° | 4.57:1 | 59 |
| Error | Artek red linoleum, darkened | #9B4B47 | **`#943735`** | 0.468 / 0.126 / 24° | 6.31:1 | 95 |
| Warning | patinated bronze, darkened | #7C6A38 | **`#6D5819`** | 0.469 / 0.084 / 90° | 5.89:1 | 58 |
| Info | Artek light blue linoleum | #265A6A | **`#2B6679`** | 0.480 / 0.068 / 222° | 5.50:1 | 24 |
| Hint | Artek light blue linoleum, quieter | #265A6A | **`#316B7D`** | 0.497 / 0.067 / 221° | 5.11:1 | 60 |

The four text roles sit on a strictly rising contrast ladder — comment 4.57 < string 4.72 < constant 4.80 < definition 4.92 — which is the engine's perceptual hierarchy made measurable. Every one of them clears the WCAG AA 4.5:1 text floor against the background. The signals climb their own ladder: hint 5.11 < info 5.50 < warn 5.89 < error 6.31, each step at least 0.3 above the previous, so severity is legible even where hue is not. Info and hint share the Artek light blue linoleum hue on purpose; only lightness separates them, and the chain guarantees the separation is real.

### Surfaces

| Surface | Derivation | Final hex | OKLCH L / C / h | Contrast vs bg | xterm-256 |
| --- | --- | --- | --- | --- | --- |
| bg_light | float / popup background | **`#D7D4D1`** | 0.871 / 0.005 / 68° | 1.27:1 | 188 |
| cursorline | cursor line, color column | **`#E3E1DD`** | 0.910 / 0.006 / 85° | 1.12:1 | 188 |
| selection | visual selection, search | **`#D1C9BC`** | 0.839 / 0.020 / 80° | 1.41:1 | 187 |
| bg_float | alias of bg_light (floats share the structural surface) | **`#D7D4D1`** | 0.871 / 0.005 / 68° | 1.27:1 | 188 |

None of these hex codes exists in the source file — they are all derived, which is why they are the hardest part of the scheme to reproduce by eye. `bg_light` and `cursorline` are structural: fixed fractions of the lightness headroom above the background. `selection` is perceptual: the engine walks lightness away from the background until the OKLab distance reaches ΔE ≈ 0.10 — a raised eyebrow, not a shout. The derivations are in `ApplyVariants()`.

### Diff colors

| Group | Text color | Surface (bg tinted toward the role, 15%) |
| --- | --- | --- |
| `DiffAdd` | `#596F52` | **`#E9E8DD`** |
| `DiffChange` | `#875F46` | **`#F0E5DB`** |
| `DiffDelete` | `#943735` | **`#F7E2DA`** |
| `DiffText` | `#4A60B9` | **`#E6E7F0`** |

Diff surfaces are `TintSurface(bg, role, 0.15)`: the background pulled 15% toward the diff role in Lab space, with lightness moving only a third of the way, so the surface reads as tinted rather than painted.

### Headings

| Level | Hue base | Weight | Chroma | Final hex | Contrast vs bg |
| --- | --- | --- | --- | --- | --- |
| heading1 | blue | 1.00 | 1.00 | **`#4F66C0`** | 4.51:1 |
| heading2 | magenta | 0.91 | 0.93 | **`#8F6247`** | 4.50:1 |
| heading3 | green | 0.83 | 0.86 | **`#597252`** | 4.56:1 |
| heading4 | cyan | 0.74 | 0.79 | **`#4B707E`** | 4.60:1 |
| heading5 | blue | 0.66 | 0.71 | **`#5769A8`** | 4.52:1 |
| heading6 | magenta | 0.57 | 0.64 | **`#846553`** | 4.54:1 |
| heading7 | green | 0.49 | 0.57 | **`#5F6F5B`** | 4.61:1 |
| heading8 | cyan | 0.40 | 0.50 | **`#576F77`** | 4.57:1 |

Headings cycle four hues — blue, copper, green, linoleum — instead of fading a single hue, because a one-hue fade reads as "everything is blue" on a real screen. Levels 5–8 are the same four hues, quieter. All eight clear the 4.5:1 text floor.

## The 16 ANSI slots

The engine exports a fixed role → slot layout, chosen so that the eight base slots carry the eight core roles and the bright slots carry the muted/secondary roles. It is one table, used by both `:AaltoExportAnsi` and TTY mode on the Linux console — which is why a `setvtrgb`-remapped console and Vim agree exactly, slot for slot.

| Slot | Role | | Slot | Role |
| --- | --- | --- | --- | --- |
| 0 | bg | | 1 | error |
| 2 | string | | 3 | warn |
| 4 | definition | | 5 | constant |
| 6 | info | | 7 | fg |
| 8 | comment | | 9 | bright_error |
| 10 | bright_string | | 11 | bright_warn |
| 12 | bright_definition | | 13 | bright_constant |
| 14 | hint | | 15 | fg_light |

Bright variants are not hand-picked: each is the base accent interpolated 40% of the way toward the foreground in OKLab — visibly lighter and more saturated, but still the same material. The slots keep their ANSI *positions* and carry aalto's *semantics*, so "bright black" is the comment gray, "bright cyan" is the hint teal and "bright white" is the emphasis color.

**In the light variant the slot positions invert.** Slot 0 ("black") is the cream background, slot 7 ("white") is the dark foreground, and the bright slots are the *darker* variants. That follows from the semantics: in daylight the foreground is the dark one. It does surprise tools that assume "black" means dark, so use the light preset in a separate terminal profile rather than remapping it by hand.

Without `termguicolors` aalto approximates every role through the xterm-256 cube; the resulting indexes are the last column of the tables above. They are a fallback, not a feature — the surfaces collapse heavily, because several distinct surfaces share index 16 in the dark variant and the cube has no step that fine near the background. On the bare Linux console aalto takes a different route entirely and assigns each role one of the 16 real ANSI slots.

### Dark

| Slot | Name | Normal | Bright |
| --- | --- | --- | --- |
| 0 | Black | `#191A1B` | `#858186` |
| 1 | Red | `#E57A73` | `#EAA49B` |
| 2 | Green | `#778A71` | `#A4AC99` |
| 3 | Yellow | `#AF9239` | `#C6B27F` |
| 4 | Blue | `#6B84D8` | `#9CAADA` |
| 5 | Magenta | `#B47A47` | `#CBA382` |
| 6 | Cyan | `#5D98AB` | `#5993A5` |
| 7 | White | `#EAE1D8` | `#F5F0E6` |

### Light

| Slot | Name | Normal | Bright |
| --- | --- | --- | --- |
| 0 | Black | `#F2EDE6` | `#6D6B67` |
| 1 | Red | `#943735` | `#69343D` |
| 2 | Green | `#596F52` | `#46524C` |
| 3 | Yellow | `#6D5819` | `#514533` |
| 4 | Blue | `#4A60B9` | `#3E4985` |
| 5 | Magenta | `#875F46` | `#604947` |
| 6 | Cyan | `#2B6679` | `#316B7D` |
| 7 | White | `#2B2740` | `#4A4656` |

The same 16 slots leave the editor as xterm **OSC 4** escape sequences (`ESC ] 4 ; N ; #RRGGBB ESC \`), plus `ESC ] 10 ;` for the foreground and `ESC ] 11 ;` for the background, together with the raw `setvtrgb` data lines. `:AaltoExportAnsi` prints all three shapes; paste the sequences into a shell and any terminal that speaks OSC 4 picks the palette up directly, while terminals that want a config block can be fed the same numbers.

## CSS

Both variants ship as CSS custom properties in `aalto.css`, keyed to `prefers-color-scheme`, with each variable annotated by role and contrast ratio.

## Porting aalto to other editors and apps

The question this section answers is: "I like aalto — how do I get it into X?" The answer depends on the target. If X is a terminal emulator or any ANSI-based tool, this file alone is sufficient — the 16-slot tables cover everything that speaks ANSI, and `:AaltoExportAnsi` prints them in the three shapes a terminal wants them in. If X is the web, `aalto.css` already is the port, one custom property per role. If X is an editor or IDE theme — VS Code, Sublime, Helix, Zed, IntelliJ — a palette has to become a group mapping, and that needs one more artifact.

Hand the porter two things. First, this file — or, for a machine, `aalto-palette.json`, which carries the same data in structured form: every role with its final hex, OKLCH triple, contrast ratio, and xterm-256 index, plus the diff surfaces and the ANSI-16 slots, per variant. Second, the highlight section of `aalto.vim` — the block from `# EDITOR — core Vim highlight groups` down to `# APPLY ALL HIGHLIGHTS`. Neither is sufficient alone: this file has every color but not the full group mapping, and `aalto.vim` holds the base inputs plus an engine — reproducing the finals from it means re-implementing the OKLCH math, which is precisely the work this file exists to spare. Given both, an LLM (or a person) receives the colors precomputed and the mapping pre-decided.

### Pick one variant

Every table here holds both variants side by side, and the classic porting bug is mixing them — light-mode `fg` dropped onto the dark background, or the reverse. State which variant you want up front ("port the dark variant", or "both, as two separate themes") and check the result against the two backgrounds: dark is `#191A1B`, light is `#F2EDE6`. A port whose background matches one variant and whose foreground belongs to the other was mixed; the fix is a table lookup, not a re-port.

### The core mapping

Editors disagree on scope names but agree on concepts. The table below is the stable center of any port; everything around it is chrome.

| aalto role | Carries | Typical scopes (TextMate / VS Code) |
| --- | --- | --- |
| `fg` | default text everywhere | `editor.foreground` |
| `definition` | function and type names — what a name points at | `entity.name.*`, `meta.function-call`, `support.function` |
| `constant` | numbers and booleans | `constant.numeric`, `constant.language` |
| `string` | strings and characters | `string.*` |
| `comment` | comments | `comment.*` |
| `error` / `warn` / `info` / `hint` | diagnostics by severity — text, sign, and underline | `editorError.foreground` and friends; `invalid.illegal` for error-styled text |
| `fg_dark` | line numbers, borders, folded text, inactive panes | `editorLineNumber.foreground`, gutter and panel chrome |
| `fg_light` | the brightest text — emphasis; ANSI slot 15 | `emphasis` |
| `selection` / `cursorline` / `bg_float` | selection, current line, floats and popups | `editor.selectionBackground`, `editor.lineHighlightBackground` |
| `heading1`–`heading8` | styled headings, where the editor supports them | `markup.heading` (already variables in `aalto.css`) |

### Decisions that are not in the color tables

The tables say what each color is; the highlight section says where each color goes. Several of those choices would never be guessed from a palette alone, and a port that gets them wrong will look like aalto without feeling like it:

- **Keywords are plain `fg`, not an accent.** Grammar scaffolding — `if`, `return`, `for` — deliberately recedes; only names and literals carry color. (Learner mode reverses this, keywords becoming `constant`, but it is opt-in and off by default.) A port that paints keywords in an accent is not aalto.
- **Inactive windows dim.** `NormalNC` renders inactive splits as `fg_dark` on `bg`. Editors with per-pane theming should keep this; single-window editors can skip it.
- **Search has two intensities.** Plain `Search` is quiet — `fg` on the selection surface — while `IncSearch` and `CurSearch` invert the definition blue (`bg` text on a `definition` background). The inversion is a deliberate step up in vividness, not an accident.
- **The statusline has no background of its own.** Active is `fg` on `bg`, inactive `fg_dark` on `bg`, and the tabline follows the same rule. A filled-in status bar would break the quiet chrome.
- **The gutter stays on the background.** Line numbers, the sign column, and diagnostic signs all sit on `bg` — numbers in `fg_dark`, signs in their severity color. No tinted gutter stripe.
- **Floats and popups use the derived surfaces.** `bg_float` behind, `fg_dark` borders, `definition` titles; the selected popup item uses the selection surface. Copy the surface table rather than improvising a panel color.
- **`EndOfBuffer` is invisible** — background on background, the `~` region erased rather than decorated. With a transparent background there is no color to erase it with, so the `~` region falls back to the dim secondary color instead.

### The contrast column is a checksum

Every contrast ratio in this file was computed, not eyeballed, which makes the column a porting checksum: recompute WCAG contrast for each ported color against the ported background and compare. Dark reference points: `fg` 13.49:1, `definition` 4.91:1, `comment` 4.55:1. Light: `fg` 12.29:1, `definition` 4.92:1, `comment` 4.57:1. A mismatch means a mis-transcribed hex or a mixed variant. Then check that the two orderings survived the port: comment < string < constant < definition on the text ladder, hint < info < warn < error on the signal ladder. If a port reorders them, the perceptual hierarchy — the reason aalto reads the way it does — is gone, whatever the individual colors look like.

## Where these numbers come from

The base hex codes are the hand-picked inputs documented in the README's material table, with the sourcing — Arnkil 2018/2019, and the NCS code behind each material — explained there. The final hex codes are what the OKLCH engine computes from them: lightness re-positioned to `0.18 + weight × 0.22` from the background, chroma re-scaled per role, the definition > constant > string > comment hierarchy enforced iteratively, WCAG floors of 4.5:1 (text) and 3.0:1 (UI) applied, and everything gamut-fitted by binary search on chroma. The *hue* of a base color is inherited — it is the published hue of the NCS code behind that material — while the *lightness* is computed.

This file is generated by dumping the engine's output for both variants and re-verifying it independently; if you change the base palette in `aalto.vim`, regenerate rather than editing here. The interactive equivalents inside Vim are `:AaltoExportAnsi` (the palette, live from the current variant) and `:AaltoHealth` (contrast, hierarchy, and signal-chain checks against what is actually on screen).

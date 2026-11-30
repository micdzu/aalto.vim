# aalto.vim

> *"Colour is an integral element of Aalto's architecture... an inseparable part of his effort to harness rationalism in the service of better living."*
> — Harald Arnkil, *The Colours of Alvar Aalto* (2018)

## Why

Most colorschemes feel like fruit salad on slate to me — every role competing, nothing quiet. I wanted something warm, not retro. Semantic, not loud. Something that doesn't color everything. I'd been on Nord for years; Jan Warchoł's Selenized got me thinking about perceptual color; Ottosson's Oklab is what I ended up using. A few trips to Finland did the rest. This is the theme I wanted to edit in.

The colors are not a coat of paint over the syntax — they are the syntax. A string is Artek's green linoleum because that is what the table tops were made of, not because green looked good next to the blue. You stare at a screen all day; the room you are in matters, so the room is a building by Aalto.

---

![aalto-dark](screenshots/dark.png)
![aalto-light](screenshots/light.png)

## What it is

A Vim colorscheme built around the material palette of Alvar Aalto's late buildings — Villa Mairea, the Muuratsalo Experimental House, the National Pensions Institute — and of Artek's furniture. The materials he chose for those buildings (birch, ceramic tile, oxidized copper, bronze) become the syntax colors, together with three linoleums from Artek's table tops: black, green and light blue.

Aalto's early work was bright primary polychromy; his late work dropped all of it for *"nature-inspired textures and muted colours of wood, stone, brick and ceramic tiling"* (Arnkil 2018). Strong accents moved to furniture and detail, walls went off-white or wood. aalto.vim does the same in a different medium: every role below is either a building material or says so in the row.

| Material | Role | Base hex (input) | Rendered (dark) | Source |
| --- | --- | --- | --- | --- |
| Artek black linoleum | Background | `#191A1B` | `#191A1B` | NCS **S 9000-N**, published `#191A1B`, h = 248°. The surface of Artek's table and stool tops — the one thing genuinely black in late Aalto's world. |
| Birch plywood, warm off-white | Foreground | `#EAE1D8` | `#EAE1D8` | Aalto's furniture material, and the birch forest around Villa Mairea. 13.49:1 on the background. |
| Plain fabric | Comments, secondary text | `#706873` | `#858186` | Arnkil 2018 — walls *"off-white or covered with plain fabric or wood"*. |
| Oxidized copper | Constants | `#B87333` | `#B47A47` | Arnkil 2018 — late exteriors are *"white plaster, brick, oxidized copper or bronze cladding"*. The **material** is documented; the hex is plain copper at h = 60°, where verdigris would be green. |
| Artek green linoleum | Strings | `#799072` | `#778A71` | NCS **S 6030-G30Y**, published `#3F5A37`, h = 139°. The only non-architectural color in the table: the late buildings carry no green at all. |
| Ceramic blue ("signature blue") | Definitions | `#6880D4` | `#6B84D8` | NCS **S 5540-R70B**, published `#1B2762`, h = 270°. Aalto's recurring cobalt tile — Villa Mairea's fireplace wall, Muuratsalo's patio, then nearly every later civic building. |
| Artek red linoleum | Errors | `#C46C66` | `#E57A73` | NCS **S 3060-Y90R**, published `#A03433`, h = 25°. |
| Patinated bronze | Warnings | `#A18840` | `#AF9239` | NCS **S 2040-Y**, published `#D2B45F`, h = 90°. |
| Artek light blue linoleum | Info / hints | `#265A6A` | `#5D98AB` / `#5993A5` | NCS **S 5030-B10G**, published `#2C6779`, h = 221°. A standard table-top color from the 1950s to about 2004. |

**The hex column is an input, not a screenshot.** The engine keeps each base color's hue and chroma, but recomputes every role's lightness from the background so the hierarchy holds; it then enforces the contrast floors and gamut-fits the result. `constant` is entered as `#B87333` and rendered as `#B47A47`. The full set — both variants, the surfaces, the diff colors and the 16 ANSI slots — is in [COLORS.md](COLORS.md), which is generated from the running scheme and must not be edited by hand.

Two things worth pointing out:

- Three rows come from Artek's furniture rather than from a building: the black, green and light blue linoleums. That is not a workaround — the late buildings carry no green and no blue linoleum at all, and the one color that was genuinely black in Aalto's world is the linoleum on Artek's table tops. Each row names the code it came from rather than borrowing a building's citation.
- Info and hint share one hue and are separated by the contrast chain (each signal severity is pushed at least 0.3 above the previous), not by a distinct hue.

The light variant flips the logic: birch plywood becomes the background, the accents darken into green, red, bronze and blue. Same materials, same hues — summer daylight instead of winter lamplight.

## Why OKLCH

Aalto picked colors for buildings. This colorscheme picks a color space. The reason is the same: hand-picked hex codes only look right on the screen you tuned them on.

The engine does the math in OKLCH so:

- **Lightness is uniform.** A `definition` is provably more prominent than a `constant`, which outranks a `string`, which outranks a `comment`. The engine nudges adjacent roles iteratively and pushes each role above a 4.5:1 contrast floor against the background. A correctly-ordered palette can't still be uniformly illegible.
- **Nothing clips silently.** If a role can't hit its target without leaving sRGB, the engine reduces chroma and flags the affected role in `:AaltoHealth`. To reach a contrast target it walks lightness in fixed steps of 0.005, stopping before it would cross the foreground color and invert the hierarchy.
- **Surfaces are derived, not picked.** The selection surface is perceptual: the engine walks lightness away from the background until the OKLab distance reaches ΔE ≈ 0.10. The structural surfaces are fixed fractions of the lightness headroom above the background. None of them are hand-picked grays.

## Requirements

**Vim 9.0+** with `+float`, and `set termguicolors` in your `vimrc` for the full experience.

The engine is pure Vim script and runs either way — the palette is computed from the OKLCH maths, not from the terminal's capabilities. Without truecolor the *output* is quantized: to the 256-color cube on a normal terminal, or to the 16 real ANSI slots on a bare Linux console (see [Terminal Integration](#terminal-integration)). Nothing about the palette changes.

## Installation

### vim-plug

```vim
Plug 'https://codeberg.org/micdzu/aalto.vim'
```

### Native package (Vim 8+)

```bash
git clone https://codeberg.org/micdzu/aalto.vim.git \
  ~/.vim/pack/colors/start/aalto.vim
```

### Manual

Copy `colors/aalto.vim` to `~/.vim/colors/`.

## Configuration

Set **before** `colorscheme aalto`:

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `g:aalto_italic_comments` | bool | `0` | Italicize comments |
| `g:aalto_italic_keywords` | bool | `0` | Italicize keywords |
| `g:aalto_transparent` | bool | `0` | Transparent background |
| `g:aalto_learner_mode` | bool | `0` | Emphasize grammatical structures |
| `g:aalto_tty_mode` | bool | auto | Force the 16-color console path on or off |

The boolean flags accept `0`/`1`, `v:true`/`v:false`, and the strings `'yes'`/`'no'`, `'true'`/`'false'`, `'on'`/`'off'` — all the spellings a vimrc or a plugin's config exporter is likely to hand over. A string means false only if it *is* one of `''`, `'0'`, `'false'`, `'no'`, `'off'`, `'none'` or `'disabled'`; every other string means true. The spelling is matched whole, so `'north'` is not read as `'no'`. The flags are normalized at load time rather than compared directly, which under Vim 9's strict typing would abort the colorscheme with `E1072`.

### `&background`

The palette follows `&background`, and the two stay in step in both directions: aalto sets `g:colors_name`, so Vim re-reads the colorscheme when you `:set background=light` (or `dark`) and the palette follows.

aalto also writes `&background` itself — the value it already has — so a statusline that reads the option agrees with what is on screen, and because that write marks the option as set, Vim stops *guessing* `&background` from the Normal group's console background color, which in a terminal with fewer than 16 colors can flip the option mid-reload.

The write can only ever repeat the value the option holds, so it cannot fight you. That matters: Vim treats a scheme that overwrites `&background` during the reload that `:set background=` triggers as one that manages the option behind your back — it puts the option back to what you typed, deletes `g:colors_name` and re-applies its own default highlight groups, so the screen fills with Vim's colors (blue comments on an aalto background) and the scheme stays dead until it is sourced again.

Vim's own default for `&background` is `light` everywhere except MS-Windows without a GUI, so set it yourself if you want the dark palette.

Example:

```vim
set termguicolors
set background=dark
let g:aalto_italic_comments = 1
colorscheme aalto
```

## Learner Mode

By default, aalto.vim uses **semantic highlighting**: keywords, operators, and identifiers fade into the neutral birch foreground, while definitions, constants, strings, and comments carry color. This is the "experienced programmer" view — you read by meaning, not by grammar.

When learning a new language, you read by *pattern-matching syntax* instead. You need to know "this is a keyword," "this is a type," "this is control flow."

Set `g:aalto_learner_mode = 1` to reassign the same material palette to grammatical categories:

| Grammatical role | Semantic mode | Learner mode |
| --- | --- | --- |
| `Type`, `Function` | definition (ceramic blue) | *unchanged* |
| `Structure` | fg (birch) | definition (ceramic blue) |
| `Keyword`, `Statement`, `Conditional`, `Repeat`, `Exception`, `StorageClass`, `Label` | fg (birch) | constant (oxidized copper) |
| `String`, `Character` | string (Artek green linoleum) | *unchanged* |
| `Comment` | comment (fabric) | *unchanged* |
| `Identifier`, `Operator`, `Delimiter` | fg (birch) | *unchanged* |

Only two things actually move: `Structure` joins the definition color, and the keyword family moves off the neutral foreground onto the oxidized-copper accent. `Type` and `Function` are already definition-colored in semantic mode, so listing them as a learner-mode change would overstate what the flag does.

No new colors are introduced. The same OKLCH weights and hierarchy enforcement apply. Once you read by meaning rather than syntax, return to semantic mode.

## Terminal Integration

A colorscheme is only half a system. If your terminal still uses Solarized while Vim uses Aalto, `htop`, `lazygit`, and `fzf` will live in a different world.

Run `:AaltoExportAnsi` after loading the colorscheme to print the palette in three generic forms, generated live from the palette for your current `&background`:

```vim
colorscheme aalto
AaltoExportAnsi
```

| Section | What it is | Where it goes |
| --- | --- | --- |
| The 16 ANSI slots | A table of hex values, one per slot | Whatever your terminal's configuration takes |
| Terminal palette | xterm OSC escape sequences | Pasted into a shell — xterm, iTerm2, kitty, WezTerm, Alacritty, Konsole and most others understand them |
| Linux virtual console | Three lines of 0–255 values | `setvtrgb`, on the bare console |

Nothing in that output is written for one specific emulator's config syntax. The OSC sequences do the same job without a copy of the palette per emulator.

The bright variants are derived by perceptually nudging the base accents toward the foreground color, keeping the same material identity under higher intensity.

### The 16 ANSI slots

One table drives both `:AaltoExportAnsi` and the console fallback, so the two cannot drift apart. The slots keep their ANSI *positions* and carry aalto's *semantics*:

| Slot | ANSI name | aalto role | Dark | Light |
| --- | --- | --- | --- | --- |
| 0 | black | background | `#191A1B` | `#F2EDE6` |
| 1 | red | error | `#E57A73` | `#943735` |
| 2 | green | string | `#778A71` | `#596F52` |
| 3 | yellow | warn | `#AF9239` | `#6D5819` |
| 4 | blue | definition | `#6B84D8` | `#4A60B9` |
| 5 | magenta | constant | `#B47A47` | `#875F46` |
| 6 | cyan | info | `#5D98AB` | `#2B6679` |
| 7 | white | foreground | `#EAE1D8` | `#2B2740` |
| 8 | bright black | comment | `#858186` | `#6D6B67` |
| 9 | bright red | bright error | `#EAA49B` | `#69343D` |
| 10 | bright green | bright string | `#A4AC99` | `#46524C` |
| 11 | bright yellow | bright warn | `#C6B27F` | `#514533` |
| 12 | bright blue | bright definition | `#9CAADA` | `#3E4985` |
| 13 | bright magenta | bright constant | `#CBA382` | `#604947` |
| 14 | bright cyan | hint | `#5993A5` | `#316B7D` |
| 15 | bright white | emphasis text | `#F5F0E6` | `#4A4656` |

A console remapped with this palette and a Vim running aalto on it now agree on **every** slot, not just the first eight.

**In the light variant the slot *positions* invert.** Slot 0 ("black") is the cream background `#F2EDE6`, slot 7 ("white") is the dark foreground `#2B2740`, and the "bright" slots are the *darker* variants. That is not a mistake — the slots carry aalto's semantics, and in daylight the foreground is the dark one. It does surprise tools that assume "black" means dark; if yours does, use the light preset in a separate terminal profile rather than remapping it by hand.

### The bare Linux console (no X, no terminal emulator)

`$TERM=linux` doesn't support true color, and its terminfo typically only advertises 8–16 colors. aalto.vim detects this automatically — it looks at `$TERM` and at whether a GUI is running, and nothing else — and switches to assigning literal ANSI slots 0–15 per role, using the same table above. `&t_Co` is deliberately *not* part of that decision: it describes what the terminal claims to support, not what it can display, and reading it caused truecolor to be switched off in ordinary terminals whose `t_Co` was 8.

Set `g:aalto_tty_mode = 1` to force the console path on, or `g:aalto_tty_mode = 0` to force it off.

Sixteen fixed slots can't show a subtle surface, so the groups that carry a background fall back to the idioms a 16-color terminal actually understands:

| Group | Treatment |
| --- | --- |
| `Visual`, `VisualNOS`, `Search`, `PmenuSel`, `WildMenu`, `PmenuMatchSel` | `cterm=reverse` — drawn by inverting, not by painting a background |
| `CursorLine`, `CursorColumn`, `ColorColumn` | `cterm=underline` |
| `Pmenu` | foreground on the comment slot, as a raised surface |
| `PmenuSbar`, `PmenuThumb` | explicit slots |

Without this, selection, search and the cursor line all resolved to `ctermbg 0` — the same color as `Normal` — and vanished on screen.

Everything else on that console — your shell prompt, `ls`/`vivid`, `git`, `tmux` — inherits the remapped palette automatically, as long as it sticks to basic ANSI color codes rather than 256-color or truecolor ones. `vivid` ships a built-in `ansi` theme (`vivid generate ansi`) for exactly this case.

Sixteen fixed slots can't hold `definition`/`constant`/`string`/`comment` as distinctly as 24-bit color can, but what *does* render will be the right colors, not an approximation of them. For the full experience, run Vim inside a true-color terminal emulator, or look at `fbterm`/`kmscon` for genuine truecolor without leaving the console.

## Health Check

The claims above (contrast floors, prominence ordering) are backed by code, not just prose — so it should be possible to check them, not just read them.

Run `:AaltoHealth` after loading the colorscheme. It reports on the Vim version and terminal capabilities, the active colorscheme and config flags, the WCAG contrast of every text role against the background (with a warning if the hierarchy is inverted), the signal chain (hint → info → warn → error, each clearing the previous by at least 0.3), the prominence ordering, the UI roles against their 3.0:1 floor, per-role OKLCH values with an out-of-gamut note where chroma had to be reduced, and a light/dark comparison table.

Each role's hex code is printed alongside its check, colored in its own color — a hex string is easy to skim past, an actual colored swatch isn't.

Crucially, it reads colors back off the highlight groups Vim is *currently rendering*, not off the palette aalto computed at load time. That's the only way it can catch a plugin loaded after aalto silently overwriting one of these groups — a dump of the internal palette would look correct either way. The signal roles are read from `ErrorMsg`, `WarningMsg`, `MoreMsg` and `Directory`, which are stock Vim groups aalto paints, rather than from the `Diagnostic*` family: those belong to Neovim's diagnostic framework, so reading them back would only prove that aalto agrees with itself.

## Regenerating the derived files

`COLORS.md`, `aalto.css` and `aalto-palette.json` are generated artefacts:

```bash
AALTO_RTP=. AALTO_OUT=dump.json \
  vim -u NONE -N -i NONE -es -S tools/dump_palette.vim
python3 tools/generate_docs.py dump.json .
```

The generator recomputes the OKLCH triples, the WCAG contrast ratios and the xterm-256 fallback indexes from the hex values, independently of the engine's own implementation, so a drift between the two shows up as a wrong number rather than as two implementations agreeing on the same mistake. The 16 ANSI slots are the exception: they are copied from the engine's own slot table, because that table is the single source of truth for the export, the console fallback and the TTY path — there is nothing independent to compare it against.

## Sources

The palette is anchored on the NCS codes in Harald Arnkil's measurements, and on what those codes mean. Each code is a standard color with a published sRGB value; that value — not a reproduction of it — is the anchor.

A printed swatch is a reproduction. Arnkil's figures are photographs and print proofs, and they drift from the codes they document: across the codes he measured, the published hue and the printed hue differ by 0° to 41°. Taking the print as the reference would mean taking a reproduction as the source, so the palette follows the code.

| Role | Material | NCS | Published | Published h | Base h |
| --- | --- | --- | --- | --- | --- |
| background | Artek black linoleum | S 9000-N | `#191A1B` | 247.9° | 247.9° |
| definition | ceramic blue | S 5540-R70B | `#1B2762` | 270.2° | 270.2° |
| string | Artek green linoleum | S 6030-G30Y | `#3F5A37` | 138.7° | 138.4° |
| error | Artek red linoleum | S 3060-Y90R | `#A03433` | 24.7° | 24.9° |
| warn | patinated bronze | S 2040-Y | `#D2B45F` | 90.3° | 90.3° |
| info, hint | Artek light blue linoleum | S 5030-B10G | `#2C6779` | 220.9° | 221.0° |
| constant | oxidized copper | — | — | — | 60.0° |

The engine keeps a base color's **hue** exactly and recomputes its lightness, so the hue is the part of a base color that is inherited rather than computed. Every code-backed role sits within 0.3° of its code's published hue — the remainder is the 8-bit rounding of the hex.

Three values are not inherited, and say so:

- **The copper** (`constant`) has no code. Arnkil documents the *material* — *"white plaster, brick, oxidized copper or bronze cladding"* — but a metal is not an NCS product. The base is plain copper at h = 60°, where verdigris would be green; the nearest published ancestor is S 6030-Y30R at h = 61°.
- **The light background** `#F2EDE6` is the one value in the palette with no documented ancestor. It is named for the material it stands for — birch plywood, a real Aalto material — rather than for a color someone else measured.
- **The foregrounds** are birch plywood and plain fabric, quoted from Arnkil's description of the walls, not from a code.

Dark and light are two palettes, not inversions of each other: each has its own base table, and the engine places both independently. The code-backed materials carry the same hue in both variants — same material, different light — to within 0.4°; the residual is the 8-bit rounding of two independently chosen hexes, not a different material. The `Base h` column above is the dark variant's. The copper is the one material that genuinely drifts, 8.1° apart, because the light variant's copper is deliberately darkened.

## Acknowledgements

The color philosophy and material references are drawn from two papers by **Harald Arnkil** (Senior University Lecturer, Aalto University School of Arts, Design and Architecture):

- *The Colours of Alvar Aalto*, Proceedings of the AIC Interim Meeting, Lisbon 2018 — the source of the material-period thesis, the original documentation of the "signature blue", and the phrase "white painted plaster, brick, oxidized copper or bronze cladding" behind the constant role.
- *The Colours of Alvar Aalto and Artek: Early influences and evolvement*, Proceedings of the ICA Belgium Colour Symposium, Ghent 2019 — the source of the NCS measurements inside the NPI HQ and from the Artek furniture archive, including the green, red and light blue linoleums.

The palette was checked against Arnkil's papers directly. Where a material has no documented source, the table above says so explicitly instead of inventing one.

The OKLCH mathematics follow Björn Ottosson's reference implementation of the Oklab color space (2020).

## License

MIT

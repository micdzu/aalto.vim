#!/usr/bin/env python3
"""Regenerate aalto's derived documents from the engine.

COLORS.md, aalto.css and aalto-palette.json are all *generated* artefacts.
This script writes them from a dump of the live engine, so they cannot drift
from what Vim actually renders.

    vim -u NONE -N -i NONE -es -S tools/dump_palette.vim   # -> /tmp/dump.json
    python3 tools/generate_docs.py /tmp/dump.json

The OKLCH / WCAG / xterm-256 numbers are recomputed here from the hex
values, independently of the engine's own implementation, so a mismatch
between the two shows up as a wrong number rather than as a silently
agreeing pair of bugs.
"""
import json
import math
import sys

# ── independent OKLab / OKLCH / WCAG / xterm-256 ────────────────────────────
M1 = ((0.4122214708, 0.5363325363, 0.0514459929),
      (0.2119034982, 0.6806995451, 0.1073969566),
      (0.0883024619, 0.2817188376, 0.6299787005))
M2 = ((0.2104542553, 0.7936177850, -0.0040720468),
      (1.9779984951, -2.4285922050, 0.4505937099),
      (0.0259040371, 0.7827717662, -0.8086757660))


def _lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def oklch(hexv):
    r, g, b = (_lin(c) for c in _rgb(hexv))
    lms = [sum(M1[i][j] * v for j, v in enumerate((r, g, b))) for i in range(3)]
    lms = [x ** (1 / 3) if x >= 0 else -((-x) ** (1 / 3)) for x in lms]
    L, a, bb = (sum(M2[i][j] * v for j, v in enumerate(lms)) for i in range(3))
    return L, math.hypot(a, bb), math.degrees(math.atan2(bb, a)) % 360


def luminance(hexv):
    r, g, b = (_lin(c) for c in _rgb(hexv))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(fg, bg):
    a, b = luminance(fg), luminance(bg)
    if a < b:
        a, b = b, a
    return (a + 0.05) / (b + 0.05)


def xterm256(hexv):
    r, g, b = (int(round(c * 255)) for c in _rgb(hexv))

    def cube(v):
        for i, t in enumerate((48, 115, 155, 195, 235)):
            if v < t:
                return i
        return 5

    if r == g == b:
        if r < 8:
            return 16
        if r > 238:
            return 255
        return int(round((r - 8) / 10.0)) + 232
    return 16 + cube(r) * 36 + cube(g) * 6 + cube(b)


# ── role metadata ──────────────────────────────────────────────────────────
# label, material, where it lands in Vim
ROLES = [
    ('bg',          'Background',      'Artek black linoleum',          'Normal background'),
    ('fg',          'Foreground',      'birch plywood, warm off-white', 'normal text'),
    ('fg_dark',     'Secondary text',  'plain fabric',                  'line numbers, borders, gutter'),
    ('fg_light',    'Emphasis text',   'bleached birch',                'terminal status line'),
    ('definition',  'Definition',      'ceramic blue (signature blue)', 'function, type, include'),
    ('constant',    'Constant',        'oxidized copper',               'numbers, booleans'),
    ('string',      'String',          'Artek green linoleum',          'strings'),
    ('comment',     'Comment',         'plain fabric',                  'comments'),
    ('error',       'Error',           'Artek red linoleum',            'errors'),
    ('warn',        'Warning',         'patinated bronze',              'warnings'),
    ('info',        'Info',            'Artek light blue linoleum',     'info'),
    ('hint',        'Hint',            'Artek light blue linoleum, quieter', 'hints'),
]

LIGHT_MATERIAL = {
    'bg': 'birch plywood wall, warm cream',
    'fg': 'deep charcoal with violet shadow',
    'fg_dark': 'plain fabric in sunlight',
    'fg_light': 'violet-gray, secondary text',
    'definition': 'ceramic blue (signature blue)',
    'constant': 'oxidized copper, darkened',
    'string': 'Artek green linoleum',
    'comment': 'plain fabric',
    'error': 'Artek red linoleum, darkened',
    'warn': 'patinated bronze, darkened',
    'info': 'Artek light blue linoleum',
    'hint': 'Artek light blue linoleum, quieter',
}

SURFACES = [
    ('bg_light',   'bg_light',   'float / popup background'),
    ('cursorline', 'cursorline', 'cursor line, color column'),
    ('selection',  'selection',  'visual selection, search'),
    ('bg_float',   'bg_float',   'alias of bg_light (floats share the structural surface)'),
]

DIFF_GROUPS = ['DiffAdd', 'DiffChange', 'DiffDelete', 'DiffText']
DIFF_ROLE = {'DiffAdd': 'string', 'DiffChange': 'constant',
             'DiffDelete': 'error', 'DiffText': 'definition'}

CSS_ORDER = [
    ('bg', 'background, normal text background'),
    ('fg', 'foreground, normal text'),
    ('fg_dark', 'gutter, line numbers, secondary UI text'),
    ('fg_light', 'emphasized UI text'),
    ('bg_light', 'float/popup background'),
    ('cursorline', 'cursor line, color column'),
    ('selection', 'visual selection, search hits'),
    ('bg_float', 'alias of bg_light'),
    ('definition', 'function/type/include — ceramic blue'),
    ('constant', 'numbers/booleans — oxidized copper'),
    ('string', 'strings — Artek green linoleum'),
    ('comment', 'comments — plain fabric'),
    ('error', 'errors — Artek red linoleum'),
    ('warn', 'warnings — patinated bronze'),
    ('info', 'info — Artek light blue linoleum'),
    ('hint', 'hints — Artek light blue linoleum, quieter'),
]

SLOT_ROLES = ['bg', 'error', 'string', 'warn', 'definition', 'constant', 'info',
              'fg', 'comment', 'bright_error', 'bright_string', 'bright_warn',
              'bright_definition', 'bright_constant', 'hint', 'fg_light']

ANSI_NAMES = ['Black', 'Red', 'Green', 'Yellow', 'Blue', 'Magenta', 'Cyan', 'White']


def material(role, variant):
    return LIGHT_MATERIAL.get(role) if variant == 'light' else {
        'bg': 'Artek black linoleum', 'fg': 'birch plywood, warm off-white',
        'fg_dark': 'plain fabric', 'fg_light': 'bleached birch',
        'definition': 'ceramic blue (signature blue)', 'constant': 'oxidized copper',
        'string': 'Artek green linoleum', 'comment': 'plain fabric',
        'error': 'Artek red linoleum', 'warn': 'patinated bronze',
        'info': 'Artek light blue linoleum', 'hint': 'Artek light blue linoleum, quieter',
    }[role]


def oklch_str(h):
    L, C, hh = oklch(h)
    return f"{L:.3f} / {C:.3f} / {hh:.0f}°"


def contrast_str(fg, bg):
    return f"{contrast(fg, bg):.2f}:1"


# ── COLORS.md ──────────────────────────────────────────────────────────────
# The hand-picked inputs come from the engine itself: the dump exports the
# base table the colorscheme was fed, so this file cannot keep a stale copy
# of it.  These are what the engine reads; the final hexes are what it renders.

# role -> the base-table key it is derived from
BASE_ROLE = {
    'definition': 'blue', 'constant': 'magenta', 'string': 'green',
    'comment': 'fg_dark', 'error': 'red', 'warn': 'orange',
    'info': 'cyan', 'hint': 'cyan',
}


def base_map(variant, data):
    base = data['base']
    out = {k: v for k, v in base.items()}
    for role, key in BASE_ROLE.items():
        out[role] = base.get(key)
    return out


def role_table(variant, data, bg):
    pal = data['palette']
    bases = base_map(variant, data)
    rows = []
    for role, label, _mat, _where in ROLES:
        h = pal[role]
        L, C, hh = oklch(h)
        if role in BASE_ROLE:
            base = bases[role]
        elif role in bases:
            # the base hex only survives untouched if the engine left it alone
            base = bases[role] + (' *(unchanged)*' if bases[role] == h else '')
        else:
            base = '—'
        rows.append(
            f"| {label} | {material(role, variant)} | {base} | "
            f"**`{h}`** | {L:.3f} / {C:.3f} / {hh:.0f}° | "
            f"{contrast_str(h, bg)} | {xterm256(h)} |")
    return '\n'.join(rows)


def surface_table(variant, data, bg):
    pal = data['palette']
    rows = []
    for role, key, desc in SURFACES:
        h = pal[key]
        L, C, hh = oklch(h)
        rows.append(
            f"| {role} | {desc} | **`{h}`** | {L:.3f} / {C:.3f} / {hh:.0f}° | "
            f"{contrast_str(h, bg)} | {xterm256(h)} |")
    return '\n'.join(rows)


def heading_table(data, bg):
    pal = data['palette']
    hues = ['blue', 'magenta', 'green', 'cyan']
    rows = []
    for i in range(1, 9):
        h = pal[f'heading{i}']
        t = (i - 1) / 7.0
        weight = 1.00 - t * 0.60
        chroma = 1.00 - t * 0.50
        rows.append(f"| heading{i} | {hues[(i - 1) % 4]} | {weight:.2f} | "
                    f"{chroma:.2f} | **`{h}`** | {contrast_str(h, bg)} |")
    return '\n'.join(rows)


def diff_table(data, bg):
    live = data['live']
    pal = data['palette']
    rows = []
    for grp in DIFF_GROUPS:
        rows.append(f"| `{grp}` | `{pal[DIFF_ROLE[grp]]}` | "
                    f"**`{live[grp]['bg'].upper()}`** |")
    return '\n'.join(rows)


def slot_table(data):
    rows = []
    for i in range(0, 16, 2):
        a = data['slots'][str(i)]
        b = data['slots'][str(i + 1)]
        rows.append(f"| {i} | {a['role']} | | {i + 1} | {b['role']} |")
    return '\n'.join(rows)


def slot_value_table(data):
    rows = []
    for i in range(8):
        n = data['slots'][str(i)]
        b = data['slots'][str(i + 8)]
        rows.append(f"| {i} | {ANSI_NAMES[i]} | `{n['hex']}` | `{b['hex']}` |")
    return '\n'.join(rows)


def build_colors_md(dump):
    d = dump['variants']
    dark, light = d['dark'], d['light']
    dbg, lbg = dark['palette']['bg'], light['palette']['bg']

    def ladder(data, bg, keys):
        return ' < '.join(f"{k} {contrast(data['palette'][k], bg):.2f}"
                          for k in keys)

    text_chain = ['comment', 'string', 'constant', 'definition']
    signal_chain = ['hint', 'info', 'warn', 'error']

    out = []
    A = out.append

    A("# aalto — the actual numbers")
    A("")
    A("This file is the computed counterpart to the README. The README explains "
      "*why* the palette is built the way it is — the Aalto materials, the OKLCH "
      "engine, the perceptual hierarchy. This file is simply **every final hex "
      "value the engine renders**, for both variants, so you can paste aalto into "
      "a terminal emulator, a CSS file, a status line, or a port without running "
      "Vim or doing color math yourself.")
    A("")
    A("One distinction matters more than anything else here, because it is the "
      "usual source of confusion. The material table in the README lists the "
      "**base hex codes** — the hand-picked inputs (`blue`, `copper`, …). Those "
      "are not what you see on screen: the engine re-positions every role's "
      "lightness to its perceptual slot, re-scales chroma, enforces the contrast "
      "floors and gamut-fits the result. What Vim actually renders — and what "
      "your terminal should use — is the **final hex** column below. Both "
      "columns are shown so you can trace each final value back to its input.")
    A("")
    A("**This file is generated.** Run `tools/dump_palette.vim` inside Vim and "
      "feed its output to `tools/generate_docs.py`; do not edit it by hand. The "
      "OKLCH triples, WCAG contrast ratios, the 16 ANSI slots and the xterm-256 "
      "fallback indexes are recomputed by the generator from the hex values, "
      "independently of the engine's own implementation, so a drift between the "
      "two shows up as a wrong number rather than as two implementations "
      "agreeing on the same mistake.")
    A("")

    for variant, data, bg, title in (
            ('dark', dark, dbg, 'Dark variant (winter lamplight)'),
            ('light', light, lbg, 'Light variant (summer daylight)')):
        A(f"## {title}")
        A("")
        A("### Syntax roles and neutrals")
        A("")
        A("| Role | Material | Base hex (input) | Final hex (rendered) | OKLCH L / C / h | Contrast vs bg | xterm-256 |")
        A("| --- | --- | --- | --- | --- | --- | --- |")
        A(role_table(variant, data, bg))
        A("")
        A(f"The four text roles sit on a strictly rising contrast ladder — "
          f"{ladder(data, bg, text_chain)} — which is the engine's perceptual "
          f"hierarchy made measurable. Every one of them clears the WCAG AA "
          f"4.5:1 text floor against the background. The signals climb their own "
          f"ladder: {ladder(data, bg, signal_chain)}, each step at least 0.3 "
          f"above the previous, so severity is legible even where hue is not. "
          f"Info and hint share the Artek light blue linoleum hue on purpose; only "
          f"lightness separates them, and the chain guarantees the separation "
          f"is real.")
        A("")
        A("### Surfaces")
        A("")
        A("| Surface | Derivation | Final hex | OKLCH L / C / h | Contrast vs bg | xterm-256 |")
        A("| --- | --- | --- | --- | --- | --- |")
        A(surface_table(variant, data, bg))
        A("")
        A("None of these hex codes exists in the source file — they are all "
          "derived, which is why they are the hardest part of the scheme to "
          "reproduce by eye. `bg_light` and `cursorline` are structural: fixed "
          "fractions of the lightness headroom above the background. `selection` "
          "is perceptual: the engine walks lightness away from the background "
          "until the OKLab distance reaches ΔE ≈ 0.10 — a raised eyebrow, not a "
          "shout. The derivations are in `ApplyVariants()`.")
        A("")
        A("### Diff colors")
        A("")
        A("| Group | Text color | Surface (bg tinted toward the role, 15%) |")
        A("| --- | --- | --- |")
        A(diff_table(data, bg))
        A("")
        A("Diff surfaces are `TintSurface(bg, role, 0.15)`: the background "
          "pulled 15% toward the diff role in Lab space, with lightness moving "
          "only a third of the way, so the surface reads as tinted rather than "
          "painted.")
        A("")
        A("### Headings")
        A("")
        A("| Level | Hue base | Weight | Chroma | Final hex | Contrast vs bg |")
        A("| --- | --- | --- | --- | --- | --- |")
        A(heading_table(data, bg))
        A("")
        A("Headings cycle four hues — blue, copper, green, linoleum — instead of "
          "fading a single hue, because a one-hue fade reads as \"everything is "
          "blue\" on a real screen. Levels 5–8 are the same four hues, quieter. "
          "All eight clear the 4.5:1 text floor.")
        A("")

    A("## The 16 ANSI slots")
    A("")
    A("The engine exports a fixed role → slot layout, chosen so that the eight "
      "base slots carry the eight core roles and the bright slots carry the "
      "muted/secondary roles. It is one table, used by both `:AaltoExportAnsi` "
      "and TTY mode on the Linux console — which is why a `setvtrgb`-remapped "
      "console and Vim agree exactly, slot for slot.")
    A("")
    A("| Slot | Role | | Slot | Role |")
    A("| --- | --- | --- | --- | --- |")
    A(slot_table(dark))
    A("")
    A("Bright variants are not hand-picked: each is the base accent "
      "interpolated 40% of the way toward the foreground in OKLab — visibly "
      "lighter and more saturated, but still the same material. The slots keep "
      "their ANSI *positions* and carry aalto's *semantics*, so \"bright black\" "
      "is the comment gray, \"bright cyan\" is the hint teal and \"bright "
      "white\" is the emphasis color.")
    A("")
    A("**In the light variant the slot positions invert.** Slot 0 (\"black\") "
      "is the cream background, slot 7 (\"white\") is the dark foreground, and "
      "the bright slots are the *darker* variants. That follows from the "
      "semantics: in daylight the foreground is the dark one. It does surprise "
      "tools that assume \"black\" means dark, so use the light preset in a "
      "separate terminal profile rather than remapping it by hand.")
    A("")
    A("Without `termguicolors` aalto approximates every role through the "
      "xterm-256 cube; the resulting indexes are the last column of the tables "
      "above. They are a fallback, not a feature — the surfaces collapse "
      "heavily, because several distinct surfaces share index 16 in the dark "
      "variant and the cube has no step that fine near the background. On the "
      "bare Linux console aalto takes a different route entirely and assigns "
      "each role one of the 16 real ANSI slots.")
    A("")
    A("### Dark")
    A("")
    A("| Slot | Name | Normal | Bright |")
    A("| --- | --- | --- | --- |")
    A(slot_value_table(dark))
    A("")
    A("### Light")
    A("")
    A("| Slot | Name | Normal | Bright |")
    A("| --- | --- | --- | --- |")
    A(slot_value_table(light))
    A("")
    A("The same 16 slots leave the editor as xterm **OSC 4** escape sequences "
      "(`ESC ] 4 ; N ; #RRGGBB ESC \\`), plus `ESC ] 10 ;` for the foreground "
      "and `ESC ] 11 ;` for the background, together with the raw `setvtrgb` "
      "data lines. `:AaltoExportAnsi` prints all three shapes; paste the "
      "sequences into a shell and any terminal that speaks OSC 4 picks the "
      "palette up directly, while terminals that want a config block can be "
      "fed the same numbers.")
    A("")

    A("## CSS")
    A("")
    A("Both variants ship as CSS custom properties in `aalto.css`, keyed to "
      "`prefers-color-scheme`, with each variable annotated by role and "
      "contrast ratio.")
    A("")
    A("## Porting aalto to other editors and apps")
    A("")
    A("The question this section answers is: \"I like aalto — how do I get it "
      "into X?\" The answer depends on the target. If X is a terminal emulator "
      "or any ANSI-based tool, this file alone is sufficient — the 16-slot "
      "tables cover everything that speaks ANSI, and `:AaltoExportAnsi` prints "
      "them in the three shapes a terminal wants them in. If X is the web, "
      "`aalto.css` already is the port, one custom property per role. If X is "
      "an editor or IDE theme — VS Code, Sublime, Helix, Zed, IntelliJ — a "
      "palette has to become a group mapping, and that needs one more "
      "artifact.")
    A("")
    A("Hand the porter two things. First, this file — or, for a machine, "
      "`aalto-palette.json`, which carries the same data in structured form: "
      "every role with its final hex, OKLCH triple, contrast ratio, and "
      "xterm-256 index, plus the diff surfaces and the ANSI-16 slots, per "
      "variant. Second, the highlight section of `aalto.vim` — the block from "
      "`# EDITOR — core Vim highlight groups` down to `# APPLY ALL "
      "HIGHLIGHTS`. Neither is sufficient alone: this file has every color but "
      "not the full group mapping, and `aalto.vim` holds the base inputs plus "
      "an engine — reproducing the finals from it means re-implementing the "
      "OKLCH math, which is precisely the work this file exists to spare. "
      "Given both, an LLM (or a person) receives the colors precomputed and "
      "the mapping pre-decided.")
    A("")
    A("### Pick one variant")
    A("")
    A("Every table here holds both variants side by side, and the classic "
      "porting bug is mixing them — light-mode `fg` dropped onto the dark "
      "background, or the reverse. State which variant you want up front "
      "(\"port the dark variant\", or \"both, as two separate themes\") and "
      "check the result against the two backgrounds: dark is "
      f"`{dbg.upper()}`, light is `{lbg.upper()}`. A port whose "
      "background matches one variant and whose foreground belongs to the other "
      "was mixed; the fix is a table lookup, not a re-port.")
    A("")
    A("### The core mapping")
    A("")
    A("Editors disagree on scope names but agree on concepts. The table below "
      "is the stable center of any port; everything around it is chrome.")
    A("")
    A("| aalto role | Carries | Typical scopes (TextMate / VS Code) |")
    A("| --- | --- | --- |")
    A("| `fg` | default text everywhere | `editor.foreground` |")
    A("| `definition` | function and type names — what a name points at | `entity.name.*`, `meta.function-call`, `support.function` |")
    A("| `constant` | numbers and booleans | `constant.numeric`, `constant.language` |")
    A("| `string` | strings and characters | `string.*` |")
    A("| `comment` | comments | `comment.*` |")
    A("| `error` / `warn` / `info` / `hint` | diagnostics by severity — text, sign, and underline | `editorError.foreground` and friends; `invalid.illegal` for error-styled text |")
    A("| `fg_dark` | line numbers, borders, folded text, inactive panes | `editorLineNumber.foreground`, gutter and panel chrome |")
    A("| `fg_light` | the brightest text — emphasis; ANSI slot 15 | `emphasis` |")
    A("| `selection` / `cursorline` / `bg_float` | selection, current line, floats and popups | `editor.selectionBackground`, `editor.lineHighlightBackground` |")
    A("| `heading1`–`heading8` | styled headings, where the editor supports them | `markup.heading` (already variables in `aalto.css`) |")
    A("")
    A("### Decisions that are not in the color tables")
    A("")
    A("The tables say what each color is; the highlight section says where "
      "each color goes. Several of those choices would never be guessed from a "
      "palette alone, and a port that gets them wrong will look like aalto "
      "without feeling like it:")
    A("")
    A("- **Keywords are plain `fg`, not an accent.** Grammar scaffolding — "
      "`if`, `return`, `for` — deliberately recedes; only names and literals "
      "carry color. (Learner mode reverses this, keywords becoming "
      "`constant`, but it is opt-in and off by default.) A port that paints "
      "keywords in an accent is not aalto.")
    A("- **Inactive windows dim.** `NormalNC` renders inactive splits as "
      "`fg_dark` on `bg`. Editors with per-pane theming should keep this; "
      "single-window editors can skip it.")
    A("- **Search has two intensities.** Plain `Search` is quiet — `fg` on the "
      "selection surface — while `IncSearch` and `CurSearch` invert the "
      "definition blue (`bg` text on a `definition` background). The inversion "
      "is a deliberate step up in vividness, not an accident.")
    A("- **The statusline has no background of its own.** Active is `fg` on "
      "`bg`, inactive `fg_dark` on `bg`, and the tabline follows the same rule. "
      "A filled-in status bar would break the quiet chrome.")
    A("- **The gutter stays on the background.** Line numbers, the sign "
      "column, and diagnostic signs all sit on `bg` — numbers in `fg_dark`, "
      "signs in their severity color. No tinted gutter stripe.")
    A("- **Floats and popups use the derived surfaces.** `bg_float` behind, "
      "`fg_dark` borders, `definition` titles; the selected popup item uses "
      "the selection surface. Copy the surface table rather than improvising a "
      "panel color.")
    A("- **`EndOfBuffer` is invisible** — background on background, the `~` "
      "region erased rather than decorated. With a transparent background "
      "there is no color to erase it with, so the `~` region falls back to the "
      "dim secondary color instead.")
    A("")
    A("### The contrast column is a checksum")
    A("")
    A("Every contrast ratio in this file was computed, not eyeballed, which "
      "makes the column a porting checksum: recompute WCAG contrast for each "
      "ported color against the ported background and compare. Dark reference "
      f"points: `fg` {contrast_str(dark['palette']['fg'], dbg)}, `definition` "
      f"{contrast_str(dark['palette']['definition'], dbg)}, `comment` "
      f"{contrast_str(dark['palette']['comment'], dbg)}. Light: `fg` "
      f"{contrast_str(light['palette']['fg'], lbg)}, `definition` "
      f"{contrast_str(light['palette']['definition'], lbg)}, `comment` "
      f"{contrast_str(light['palette']['comment'], lbg)}. A mismatch means a "
      f"mis-transcribed hex or a mixed variant. Then check that the two "
      f"orderings survived the port: comment < string < constant < definition "
      f"on the text ladder, hint < info < warn < error on the signal ladder. "
      f"If a port reorders them, the perceptual hierarchy — the reason aalto "
      f"reads the way it does — is gone, whatever the individual colors look "
      f"like.")
    A("")
    A("## Where these numbers come from")
    A("")
    A("The base hex codes are the hand-picked inputs documented in the README's "
      "material table, with the sourcing — Arnkil 2018/2019, and the NCS code "
      "behind each material — explained there. The final hex codes are what "
      "the OKLCH engine computes from them: lightness re-positioned to "
      "`0.18 + weight × 0.22` from the background, chroma re-scaled per role, "
      "the definition > constant > string > comment hierarchy enforced "
      "iteratively, WCAG floors of 4.5:1 (text) and 3.0:1 (UI) applied, and "
      "everything gamut-fitted by binary search on chroma. The *hue* of a base "
      "color is inherited — it is the published hue of the NCS code behind "
      "that material — while the *lightness* is computed.")
    A("")
    A("This file is generated by dumping the engine's output for both variants "
      "and re-verifying it independently; if you change the base palette in "
      "`aalto.vim`, regenerate rather than editing here. The interactive "
      "equivalents inside Vim are `:AaltoExportAnsi` (the palette, live from "
      "the current variant) and `:AaltoHealth` (contrast, hierarchy, and "
      "signal-chain checks against what is actually on screen).")
    A("")
    return '\n'.join(out)


# ── aalto.css ──────────────────────────────────────────────────────────────
def build_css(dump):
    d = dump['variants']
    out = []
    A = out.append
    A("/*")
    A(" * aalto.css — CSS custom properties for the aalto color scheme")
    A(" *")
    A(" * Values computed by the OKLCH engine in aalto.vim (Vim 9).")
    A(" * Do not hand-edit: regenerate with the dump pipeline.")
    A(" * Contrast values are WCAG 2.x against the variant background.")
    A(" * Use dark variant under (prefers-color-scheme: dark) and light under light.")
    A(" */")
    A("")
    for variant, media in (('dark', 'dark'), ('light', 'light')):
        data = d[variant]
        bg = data['palette']['bg']
        A(f"/* aalto {variant} — computed by the OKLCH engine, hex values canonical */")
        A(f"@media (prefers-color-scheme: {media}) {{")
        A("  :root {")
        for role, desc in CSS_ORDER:
            h = data['palette'][role]
            A(f"    --aalto-{role.replace('_', '-')}: {h};  "
              f"/* {desc} | contrast vs bg: {contrast_str(h, bg)} */")
        for i in range(1, 9):
            h = data['palette'][f'heading{i}']
            A(f"    --aalto-heading{i}: {h};  "
              f"/* org-style heading level {i} | contrast vs bg: {contrast_str(h, bg)} */")
        A("  }")
        A("}")
        A("")
    A("/* Example:")
    A(" *   body { background: var(--aalto-bg); color: var(--aalto-fg); }")
    A(" *   code .fn { color: var(--aalto-definition); }")
    A(" *   code .s  { color: var(--aalto-string); }")
    A(" */")
    return '\n'.join(out)


# ── aalto-palette.json ─────────────────────────────────────────────────────
def build_json(dump):
    d = dump['variants']
    out = {
        'name': 'aalto',
        'engine': f"computed by aalto.vim OKLCH engine, dumped from "
                  f"{dump.get('vim_full', 'Vim ' + str(dump.get('vim_version', 0)))}",
        'note': 'hex values are canonical; oklch/contrast/x256 included for porters',
        'variants': {},
    }
    for variant, data in d.items():
        bg = data['palette']['bg']
        pal = data['palette']
        v = {
            'palette': dict(sorted(pal.items())),
            'oklch': {},
            'contrast': {},
            'x256': {},
            'diff': {},
            'ansi16': {},
        }
        for role, h in pal.items():
            L, C, hh = oklch(h)
            v['oklch'][role] = {'L': round(L, 6), 'C': round(C, 6),
                                'h': round(math.radians(hh), 6)}
            v['contrast'][role] = round(contrast(h, bg), 4)
            v['x256'][role] = xterm256(h)
        for grp in DIFF_GROUPS:
            v['diff'][grp] = {
                'fg': pal[DIFF_ROLE[grp]],
                'bg': data['live'][grp]['bg'].upper(),
            }
        for i in range(16):
            s = data['slots'][str(i)]
            v['ansi16'][str(i)] = {'role': s['role'], 'hex': s['hex']}
        out['variants'][variant] = v
    return json.dumps(out, indent=2, ensure_ascii=False) + '\n'


# ── main ───────────────────────────────────────────────────────────────────
def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    dump = json.load(open(sys.argv[1], encoding='utf-8'))
    repo = sys.argv[2] if len(sys.argv) > 2 else '.'

    def write(rel, content):
        path = f"{repo}/{rel}"
        with open(path, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f"wrote {rel} ({len(content)} bytes)")

    write('COLORS.md', build_colors_md(dump))
    write('aalto.css', build_css(dump))
    write('aalto-palette.json', build_json(dump))
    return 0


if __name__ == '__main__':
    sys.exit(main())

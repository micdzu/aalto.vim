vim9script
scriptencoding utf-8
# =============================================================================
# aalto.vim — A semantic Vim colorscheme with an OKLCH perceptual color engine
#
# Requirements: Vim 9.0+ with +float, set termguicolors in your vimrc.
#
# Configuration (set these in vimrc BEFORE `colorscheme aalto`):
#   g:aalto_italic_comments  1 / 0             (default: 0)
#   g:aalto_italic_keywords  1 / 0             (default: 0)
#   g:aalto_transparent      1 / 0             (default: 0)
#   g:aalto_learner_mode     1 / 0             (default: 0)
#   g:aalto_tty_mode         1 / 0             (default: auto-detect $TERM)
#
# The palette follows 'background'. There is no variant option: ":set
# background=light" re-reads this file and paints the light palette.
#
# Boolean flags accept 0/1, v:true/v:false, and the strings 'yes'/'no',
# 'true'/'false', 'on'/'off'.
# =============================================================================

highlight clear
if exists('syntax_on')
  syntax reset
endif
g:colors_name = 'aalto'

# ---------------------------------------------------------------------------
# Configuration — resolved once at source time
# ---------------------------------------------------------------------------

# Read a boolean-ish configuration flag.
#
# Users write these in a vimrc, where `let g:aalto_learner_mode = 1` and
# `let g:aalto_learner_mode = v:true` are both natural, and a plugin that
# exports a config option may hand over the string '1'. Comparing any of
# those against a number directly is an E1072 under Vim9's strict typing
# ("Cannot compare bool with number"), which aborts the colorscheme at
# load time. Normalize here instead.
#
# The string spellings are matched WHOLE, not as prefixes: a prefix rule
# reads 'north' as 'no' and 'offline' as 'off', which is how a flag ends up
# meaning the opposite of what its value says.
def Flag(name: string): bool
  var v = get(g:, name, 0)
  if type(v) == v:t_bool
    return v
  elseif type(v) == v:t_number
    return v != 0
  elseif type(v) == v:t_string
    return v !=# '' && v !~? '^\%(0\|false\|no\|off\|none\|disabled\)$'
  endif
  return false
enddef

# The variant is 'background', full stop -- one source of truth.
#
# A configuration file from before the variant option was removed may still
# set it. Say so and drop it: silently ignoring it would leave the user
# wondering why their pinned palette is gone, and reporting it on every
# ":set background=" reload would be noise.
#
# The current value is quoted because Vim's default for 'background' is
# "light" everywhere except MS-Windows without a GUI (src/optiondefs.h): a
# user who relied on a pinned variant and never set 'background' would
# otherwise get the other palette with no explanation.
if exists('g:aalto_variant')
  echomsg 'aalto: g:aalto_variant has been removed. The palette follows '
        \ .. '&background (currently "' .. &background .. '") -- set it in your '
        \ .. 'vimrc if you want the other palette. The option has been unset.'
  unlet g:aalto_variant
endif

var VARIANT: string       = &background ==# 'light' ? 'light' : 'dark'

# ---------------------------------------------------------------------------
# 'background' and the palette are two views of the same fact: the palette
# follows 'background', so the option already says which palette is on
# screen.
#
# The scheme writes the option anyway -- the value it already has -- to mark
# it as explicitly set. Vim only *guesses* 'background' when the user has not
# set it explicitly, and the guess (hl_set_ctermbg_normal_group(),
# src/highlight.c) reads the Normal group's console background color and can
# flip the option in a terminal with fewer than 16 colors.
#
# The write can only ever repeat the value the option holds, so it cannot
# fight the user. That matters: Vim treats a scheme that changes 'background'
# during the reload that ":set background=" triggers as one managing the
# option behind the user's back, and disables the scheme
# (did_set_background(), src/optionstr.c) -- it deletes g:colors_name and
# re-applies Vim's own default groups, so the screen fills with Vim's colors
# and the scheme stays dead until it is sourced again.
#
# "noautocmd" so other plugins' OptionSet handlers are not dragged into a
# colorscheme load. A write that changes nothing costs nothing:
# did_set_background() returns before it touches the highlights.
execute 'noautocmd set background=' .. VARIANT

var ITALIC_COMMENTS: bool = Flag('aalto_italic_comments')
var ITALIC_KEYWORDS: bool = Flag('aalto_italic_keywords')
var TRANSPARENT: bool     = Flag('aalto_transparent')
var LEARNER_MODE: bool    = Flag('aalto_learner_mode')

# Not user-configurable by default -- detected, not a flag. True on the
# bare Linux virtual console, which has 16 reprogrammable ANSI slots and
# cannot parse truecolor escape sequences. On those, HexTo256()'s cube
# approximation is actively misleading: it picks the extended-256 index
# nearest a hex under the *standard* xterm palette, but a 16-color
# terminal has no such index to give -- it reduces again, using its own
# notion of "nearest basic color," which has nothing to do with what the
# palette's 16 slots currently mean if they've been remapped (e.g. via the
# setvtrgb block from :AaltoExportAnsi). In TTY_MODE, ApplyHighlights()
# assigns literal ANSI indices 0-15 per role instead, using the very same
# slot table ExportAnsi writes -- so a setvtrgb-remapped console and Vim's
# own colors agree exactly, rather than each independently approximating
# toward a mismatched target.
#
# Deliberately NOT keyed off &t_Co: that option reports what the *terminal
# description* claims, and the stock xterm and screen entries both claim 8
# colors while the terminal itself renders 16 million of them. Keying off
# it switched TTY_MODE on for every xterm and screen user and turned their
# truecolor off -- a fault the scheme caused itself. $TERM ==# 'linux' is
# the kernel VT's own signature and does not depend on anything the vimrc
# was configured to attempt.
#
# g:aalto_tty_mode overrides the detection in either direction: set it to 1
# on a truecolor console that reports $TERM=linux (fbterm, kmscon) and
# want the 24-bit palette; set it to 0 to force the ANSI-slot path on some
# other terminal.
def ResolveTtyMode(): bool
  if exists('g:aalto_tty_mode')
    return Flag('aalto_tty_mode')
  endif
  return $TERM ==# 'linux' && !has('gui_running')
enddef

var TTY_MODE: bool = ResolveTtyMode()

# Detection is inert on its own: whenever termguicolors is on, Vim renders
# every highlight from its guifg/guibg (24-bit) attributes and ignores
# ctermfg/ctermbg entirely, regardless of how carefully TTY_MODE picked an
# ANSI index for it. On the bare console 'termguicolors' therefore has to
# come off, or Vim keeps emitting truecolor escape codes the kernel VT
# can't parse -- which is what produces the "everything is one leftover
# hue" symptom this fixes. This is the only place aalto ever writes to the
# user's options, and it only does so when TTY_MODE is actually on.
if TTY_MODE && &termguicolors
  set notermguicolors
endif

# ---------------------------------------------------------------------------
# OKLCH cache — converting hex→OKLCH repeatedly is wasteful.
# Cleared on every reload because script-level vars reinitialise on source.
# ---------------------------------------------------------------------------
var s_oklch_cache: dict<dict<float>> = {}

# =============================================================================
# MATH HELPERS — because pow() is not enough
# =============================================================================

final PI: float = acos(-1.0)

def Clamp(v: float, lo: float, hi: float): float
  return v < lo ? lo : v > hi ? hi : v
enddef

def Fmax(a: float, b: float): float
  return a > b ? a : b
enddef

def Fmin(a: float, b: float): float
  return a < b ? a : b
enddef

# Safe cube-root: handles negative values that pow() refuses to touch.
def Cbrt(x: float): float
  if x >= 0.0
    return pow(x, 1.0 / 3.0)
  else
    return -pow(-x, 1.0 / 3.0)
  endif
enddef

# =============================================================================
# HEX ↔ RGB (with paranoia)
# =============================================================================

def HexToRgb(hex: string): list<float>
  if len(hex) != 7 || hex[0] != '#' || hex !~# '^#[0-9A-Fa-f]\{6}$'
    # echoerr aborts the enclosing function, so the return below is a
    # formality rather than a fallback: an invalid hex is a hard error, not
    # a silent black.
    echoerr 'aalto: invalid hex color "' .. hex .. '" — expected #RRGGBB'
    return [0.0, 0.0, 0.0]
  endif
  var h = tolower(hex[1 :])
  return [
    str2nr(h[0 : 1], 16) / 255.0,
    str2nr(h[2 : 3], 16) / 255.0,
    str2nr(h[4 : 5], 16) / 255.0,
  ]
enddef

def RgbToHex(r: float, g: float, b: float): string
  return printf('#%02X%02X%02X',
    float2nr(r * 255.0 + 0.5),
    float2nr(g * 255.0 + 0.5),
    float2nr(b * 255.0 + 0.5))
enddef

# =============================================================================
# XTERM-256 FALLBACK — for terminals that think "true color" is just a mood
# =============================================================================

# Map one channel [0-255] to its index in the xterm 6×6×6 color cube.
# The actual cube levels are [0, 95, 135, 175, 215, 255] — not evenly spaced
# at 51 as one might naively assume. Each threshold below bisects an adjacent
# pair so the nearest level wins. Geometry, not vibes.
def CubeIndex(v: number): number
  if v < 48
    return 0
  elseif v < 115
    return 1
  elseif v < 155
    return 2
  elseif v < 195
    return 3
  elseif v < 235
    return 4
  else
    return 5
  endif
enddef

def HexTo256(hex: string): number
  var rgb = HexToRgb(hex)
  var r = float2nr(rgb[0] * 255.0)
  var g = float2nr(rgb[1] * 255.0)
  var b = float2nr(rgb[2] * 255.0)

  # Grayscale ramp (232-255): levels 8, 18, 28, ..., 238.
  if r == g && g == b
    if r < 8
      return 16
    elseif r > 238
      return 255
    else
      return float2nr(round((r - 8) / 10.0)) + 232
    endif
  endif

  # 6×6×6 color cube (16-231).
  var rc = CubeIndex(r)
  var gc = CubeIndex(g)
  var bc = CubeIndex(b)
  return 16 + rc * 36 + gc * 6 + bc
enddef

# Nearest of the 16 real ANSI slots to `hex`, by perceptual (OKLCH) distance.
# Used by CtermIndex as the TTY_MODE fallback for anything that isn't one of
# the 8 core semantic roles -- UI surfaces (bg_light, selection, cursorline,
# diff colors, sign columns...) have no assigned slot of their own, but on a
# real console they still need to land on ONE of the 16 slots that actually
# exist, not a 256-cube index the hardware has to reduce a second time.
def NearestAnsiHex(hex: string, ansi_by_hex: dict<number>): number
  var best_idx = 7  # white/fg -- only reached if ansi_by_hex is somehow empty
  var best_de  = 999999.0
  for [k, idx] in items(ansi_by_hex)
    var de = DeltaEOklch(hex, k)
    if de < best_de
      best_de  = de
      best_idx = idx
    endif
  endfor
  return best_idx
enddef

# Pick the cterm color index for `hex`. In TTY_MODE, this NEVER falls
# through to the 256-color cube approximation: an exact ANSI slot match
# wins if one exists (`ansi_by_hex`, built per-call in ApplyHighlights from
# the actual palette in use), otherwise the nearest of the 16 real slots by
# perceptual distance. HexTo256()'s cube math only runs at all when
# TTY_MODE is off -- see the TTY_MODE comment above for why that
# approximation is the wrong tool on a terminal that only has 16 colors to
# begin with; letting it run there was the bug (everything reducing to one
# leftover hue on the actual console) that this fixes.
def CtermIndex(hex: string, ansi_by_hex: dict<number>): number
  if TTY_MODE
    var key = tolower(hex)
    if has_key(ansi_by_hex, key)
      return ansi_by_hex[key]
    endif
    if !empty(ansi_by_hex)
      return NearestAnsiHex(hex, ansi_by_hex)
    endif
  endif
  return HexTo256(hex)
enddef

# =============================================================================
# LINEARISATION — because sRGB is nonlinear and our eyes are weird
# =============================================================================

def ToLinear(c: float): float
  if c <= 0.04045
    return c / 12.92
  else
    return pow((c + 0.055) / 1.055, 2.4)
  endif
enddef

def FromLinear(c: float): float
  if c <= 0.0031308
    return c * 12.92
  else
    return 1.055 * pow(c, 1.0 / 2.4) - 0.055
  endif
enddef

# =============================================================================
# OKLCH CONVERSION ENGINE — the sacred part
# =============================================================================

# Shared raw OKLab conversion — returns {L, a, b} without caching.
# Called by HexToOklch (which caches) and by callers that need Lab a/b directly
# without the detour through polar coordinates.
def HexToOklabRaw(hex: string): dict<float>
  var rgb = HexToRgb(hex)
  var r   = ToLinear(rgb[0])
  var g   = ToLinear(rgb[1])
  var b   = ToLinear(rgb[2])
  var lv  = Cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
  var mv  = Cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
  var sv  = Cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
  return {
    L:  0.2104542553 * lv + 0.7936177850 * mv - 0.0040720468 * sv,
    a:  1.9779984951 * lv - 2.4285922050 * mv + 0.4505937099 * sv,
    b:  0.0259040371 * lv + 0.7827717662 * mv - 0.8086757660 * sv,
  }
enddef

# Convert hex → OKLCH. Results are cached; keys normalized to lowercase
# so #FF0000 and #ff0000 don't compete for the same conceptual slot.
def HexToOklch(hex: string): dict<float>
  var key = tolower(hex)
  if has_key(s_oklch_cache, key)
    return s_oklch_cache[key]
  endif

  var lab = HexToOklabRaw(hex)
  var C   = sqrt(lab.a * lab.a + lab.b * lab.b)
  var h   = atan2(lab.b, lab.a)
  if h < 0.0
    h += 2.0 * PI
  endif

  var val: dict<float> = {L: lab.L, C: C, h: h}
  s_oklch_cache[key] = val
  return val
enddef

# Convert OKLCH → hex. No gamut fitting — channels are clamped if they clip.
# Use OklchToHexFitted() for safe conversion.
def OklchToHex(L: float, C: float, h: float): string
  var a   = C * cos(h)
  var bv  = C * sin(h)

  # OKLab → LMS³ (x*x*x avoids pow() edge cases with negative bases)
  var lb  = L + 0.3963377774 * a + 0.2158037573 * bv
  var mb  = L - 0.1055613458 * a - 0.0638541728 * bv
  var sb  = L - 0.0894841775 * a - 1.2914855480 * bv
  var lv  = lb * lb * lb
  var mv  = mb * mb * mb
  var sv  = sb * sb * sb

  # LMS³ → linear RGB
  var r   =  4.0767416621 * lv - 3.3077115913 * mv + 0.2309699292 * sv
  var gv  = -1.2684380046 * lv + 2.6097574011 * mv - 0.3413193965 * sv
  var b   = -0.0041960863 * lv - 0.7034186147 * mv + 1.7076147010 * sv

  return RgbToHex(
    FromLinear(Clamp(r,  0.0, 1.0)),
    FromLinear(Clamp(gv, 0.0, 1.0)),
    FromLinear(Clamp(b,  0.0, 1.0)))
enddef

# Gamut membership test operating entirely in float space — no hex round-trip,
# no cache side-effects. Linear-RGB channels must all sit in [0, 1].
def IsInGamutLCH(L: float, C: float, h: float): bool
  var a   = C * cos(h)
  var bv  = C * sin(h)
  var lb  = L + 0.3963377774 * a + 0.2158037573 * bv
  var mb  = L - 0.1055613458 * a - 0.0638541728 * bv
  var sb  = L - 0.0894841775 * a - 1.2914855480 * bv
  var lv  = lb * lb * lb
  var mv  = mb * mb * mb
  var sv  = sb * sb * sb
  var r   =  4.0767416621 * lv - 3.3077115913 * mv + 0.2309699292 * sv
  var gv  = -1.2684380046 * lv + 2.6097574011 * mv - 0.3413193965 * sv
  var b2  = -0.0041960863 * lv - 0.7034186147 * mv + 1.7076147010 * sv
  return r >= 0.0 && r <= 1.0 && gv >= 0.0 && gv <= 1.0 && b2 >= 0.0 && b2 <= 1.0
enddef

# Binary search for the maximum in-gamut chroma at (L, h).
# 16 iterations ≈ 0.001 precision. Works entirely in float space — no hex
# round-trips and no cache side-effects. The upper bound 0.7 is generous
# headroom; sRGB rarely exceeds ≈0.4.
final MAX_CHROMA_SEARCH: float = 0.7

def FitGamut(L: float, h: float): float
  var lo = 0.0
  var hi = MAX_CHROMA_SEARCH
  var i  = 0
  while i < 16
    var mid = (lo + hi) / 2.0
    if IsInGamutLCH(L, mid, h)
      lo = mid
    else
      hi = mid
    endif
    i += 1
  endwhile
  return lo
enddef

# Convert OKLCH → hex, automatically reducing chroma if out-of-gamut.
def OklchToHexFitted(L: float, C: float, h: float): string
  var hex  = OklchToHex(L, C, h)
  var back = HexToOklch(hex)
  # If round-trip chroma error is small, we're in gamut.
  if abs(back.C - C) / Fmax(C, 0.001) < 0.005
    return hex
  endif
  # Otherwise binary-search for a safe chroma (98% of max = small safety margin).
  var maxC    = FitGamut(L, h)
  var fittedC = Fmin(C, maxC) * 0.98
  return OklchToHex(L, fittedC, h)
enddef

# Scale the chroma of a hex color by a factor, respecting gamut limits.
def ScaleChroma(hex: string, factor: float): string
  var lch  = HexToOklch(hex)
  var maxC = FitGamut(lch.L, lch.h)
  var newC = Fmin(lch.C * factor, maxC * 0.98)
  return OklchToHex(lch.L, newC, lch.h)
enddef

# =============================================================================
# CONTRAST — WCAG 2.x relative luminance
# =============================================================================

def Luminance(hex: string): float
  var rgb = HexToRgb(hex)
  return 0.2126 * ToLinear(rgb[0])
       + 0.7152 * ToLinear(rgb[1])
       + 0.0722 * ToLinear(rgb[2])
enddef

def Contrast(fg: string, bg: string): float
  var L1 = Luminance(fg)
  var L2 = Luminance(bg)
  if L1 < L2
    var tmp = L1
    L1 = L2
    L2 = tmp
  endif
  return (L1 + 0.05) / (L2 + 0.05)
enddef

# =============================================================================
# PERCEPTUAL DISTANCE — Euclidean distance in OKLab space (ΔE)
# =============================================================================

def DeltaEOklch(hex1: string, hex2: string): float
  var c1 = HexToOklabRaw(hex1)
  var c2 = HexToOklabRaw(hex2)
  var dL = c1.L - c2.L
  var da = c1.a - c2.a
  var db = c1.b - c2.b
  return sqrt(dL * dL + da * da + db * db)
enddef

# =============================================================================
# COLOR UTILITIES — interpolation and tinting
# =============================================================================

# Linearly interpolate two colors in OKLab space.
# OKLab interpolation is perceptually uniform — unlike HSL, it doesn't take
# a detour through a radioactive green on the way from blue to red.
def LerpColor(hex1: string, hex2: string, t: float): string
  var lab1 = HexToOklabRaw(hex1)
  var lab2 = HexToOklabRaw(hex2)
  var L = lab1.L + (lab2.L - lab1.L) * t
  var a = lab1.a + (lab2.a - lab1.a) * t
  var b = lab1.b + (lab2.b - lab1.b) * t
  var C = sqrt(a * a + b * b)
  var h = atan2(b, a)
  if h < 0.0
    h += 2.0 * PI
  endif
  return OklchToHexFitted(L, C, h)
enddef

# Tint a background surface toward a foreground accent color.
# Strategy: fully interpolate Lab a/b (full chromatic pull) but only nudge
# lightness gently (strength × 0.3) so the surface reads as tinted, not painted.
# L and hue anchor to the LCH representation; a/b come from Lab — same color,
# different coordinate systems. Both are derived cheaply from HexToOklabRaw;
# the HexToOklch call is a cache hit.
def TintSurface(bg_hex: string, fg_hex: string, strength: float): string
  var bg_lab = HexToOklabRaw(bg_hex)
  var fg_lab = HexToOklabRaw(fg_hex)
  var bg_lch = HexToOklch(bg_hex)
  var fg_lch = HexToOklch(fg_hex)
  # L: gentle push toward fg lightness
  var L = bg_lch.L + (fg_lch.L - bg_lch.L) * strength * 0.3
  # a, b: full chromatic pull from fg in Lab space
  var a = bg_lab.a + (fg_lab.a - bg_lab.a) * strength
  var b = bg_lab.b + (fg_lab.b - bg_lab.b) * strength
  var C = sqrt(a * a + b * b)
  var h = atan2(b, a)
  if h < 0.0
    h += 2.0 * PI
  endif
  return OklchToHexFitted(L, C, h)
enddef

# A role sits "at the gamut edge" when its chroma is as high as sRGB allows
# at its own lightness and hue -- which is exactly the case where the engine
# had to reduce chroma to fit. Collected so :AaltoHealth can say so out
# loud instead of reducing chroma silently.
var s_gamut_fitted: list<string> = []

def NoteGamutFitting(S: dict<string>, keys: list<string>)
  for k in keys
    if !has_key(S, k)
      continue
    endif
    var lch = HexToOklch(S[k])
    var maxC = FitGamut(lch.L, lch.h)
    if lch.C >= maxC * 0.97
      add(s_gamut_fitted, k)
    endif
  endfor
enddef

# =============================================================================
# HIERARCHY ENFORCEMENT — the perceptual bouncer
#
# Guarantees: definition > constant > string > comment in perceived prominence.
#
# Prominence is RoleImportance(): lightness plus a chroma weight. Higher is
# more prominent, in BOTH variants. The variants differ in how a role GAINS
# prominence, not in what prominence means:
#
#   dark mode  a lighter color is more prominent  -> gain lightness
#   light mode a lighter color is LESS prominent  -> gain chroma instead
#
# Two gaps are enforced:
#
#   MDL        the minimum CONTRAST gap between adjacent roles -- 0.04:1.
#              Contrast is the unit that means the same thing in both
#              variants, and it is what a reader actually perceives. A
#              lightness gap of 0.04 is not reachable: four roles would have
#              to spread 0.12 in L and still all clear the 4.5:1 floor,
#              which they cannot.
#   ORDER_EPS  the minimum IMPORTANCE margin between adjacent roles, so the
#              ordering itself can never be violated. Small on purpose: it is
#              a guard rail, not a design target.
#
# Strategy: nudge one role at a time -- importance first, then contrast. One
# nudge per pair per iteration, because firing both passes in a single sweep
# risks double-nudging and oscillation. Up to 8 outer passes; the well-tuned
# base palette typically converges in 1-2.
# =============================================================================

final MDL: float        = 0.04   # minimum contrast gap between adjacent roles
final ORDER_EPS: float  = 0.002  # minimum importance margin between adjacent roles
# The chroma weight of the prominence metric. The light-mode branch divides by
# it to turn an importance delta into a chroma delta, so it is one constant.
final CHROMA_WEIGHT: float = 0.4

def RoleImportance(lch: dict<float>): float
  return lch.L + CHROMA_WEIGHT * lch.C
enddef

# How much importance a role has to gain to fix a violation.
#
# violation is imp_b - imp_a: positive means a is under-ranked by that much.
# The nudge GROWS with the violation, so a bigger mistake gets a bigger
# correction.
def NudgeAmount(violation: float): float
  return Fmax(ORDER_EPS, violation + ORDER_EPS)
enddef

# Modifies `colors` in place (dicts are reference types in Vim9).
def EnforceHierarchy(colors: dict<string>, order: list<string>, variant: string, bg: string)
  final MAXITER: number = 8
  var is_light          = variant ==# 'light'

  # Build a mutable OKLCH map — copy() keeps the cache entries pristine.
  var lch_map: dict<dict<float>> = {}
  for key in order
    lch_map[key] = copy(HexToOklch(colors[key]))
  endfor

  var iter = 0
  while iter < MAXITER
    var changed = false
    var i = 0
    while i < len(order) - 1
      var key_a = order[i]
      var key_b = order[i + 1]
      # These are references into lch_map; mutations below are intentional.
      var a = lch_map[key_a]
      var b = lch_map[key_b]

      var nudged = false

      # Pass 1: importance ordering — the chain runs from most to least
      # prominent, so a must outrank b.
      var violation = RoleImportance(b) - RoleImportance(a)
      if violation >= ORDER_EPS
        var need = NudgeAmount(violation)
        if is_light
          # On a light background a lighter color is LESS prominent, so
          # the more prominent role gains chroma rather than lightness.
          # Raising chroma also raises importance, so the metric and the
          # perception agree. If the gamut ceiling is reached, fall back
          # to lightness -- the metric still improves, the perception
          # degrades slightly, and the case is documented in COLORS.md.
          var room = FitGamut(a.L, a.h) * 0.98
          var newC = Fmin(room, a.C + need / CHROMA_WEIGHT)
          if newC > a.C
            a.C = newC
          else
            a.L = Fmin(1.0, a.L + need)
          endif
        else
          a.L = Fmin(1.0, a.L + need)
        endif
        changed = true
        nudged  = true
      endif

      # Pass 2: WCAG contrast ordering — only checked if importance was
      # already satisfied, so a pair is never double-nudged in one sweep.
      #
      # Contrast is recomputed from the color itself at every step, so the
      # units stay straight.
      if !nudged && bg !=# ''
        var cb    = Contrast(OklchToHexFitted(b.L, b.C, b.h), bg)
        var target = cb + MDL
        var ca    = Contrast(OklchToHexFitted(a.L, a.C, a.h), bg)
        if ca < target
          final STEP: float = 0.005
          var k = 0
          while Contrast(OklchToHexFitted(a.L, a.C, a.h), bg) < target && k < 120
            if is_light
              a.L = Fmax(0.0, a.L - STEP)
            else
              a.L = Fmin(1.0, a.L + STEP)
            endif
            k += 1
          endwhile
          changed = true
        endif
      endif

      i += 1
    endwhile

    if !changed
      break
    endif
    iter += 1
  endwhile

  # Write modified OKLCH back to hex with gamut fitting.
  for key in order
    var lch = lch_map[key]
    colors[key] = OklchToHexFitted(lch.L, lch.C, lch.h)
  endfor
enddef

# =============================================================================
# CONTRAST ASSURANCE — the absolute floor EnforceHierarchy doesn't provide
#
# EnforceHierarchy only guarantees relative ordering between adjacent roles. It
# says nothing about whether a role actually reaches a legible contrast against
# the background — a correctly-ordered but uniformly murky palette would sail
# through it untouched. This pass fixes that.
#
# Text roles are chained from least to most prominent, each floor set to 4.5:1
# or the previous role's achieved contrast plus a small margin, whichever is
# higher. Signal roles are chained separately, anchored above the comment
# role's own contrast: warn must not land below comment, and info/hint must not
# collapse onto the same lightness when they share a hue and a target.
# =============================================================================

final CONTRAST_TEXT_MIN: float = 4.5
final CONTRAST_UI_MIN: float   = 3.0
final FG_MARGIN: float         = 0.03
final SIGNAL_STEP: float       = 0.3

# Move HEX's lightness away from BG until contrast reaches MIN_RATIO, or
# lightness bottoms/tops out, or it would cross FG_HEX's lightness (which
# would invert the hierarchy instead of preserving it).
def PushToContrast(hex: string, bg: string, min_ratio: float, fg_hex: string): string
  var bg_is_light = Luminance(bg) > 0.5
  var fg_l        = fg_hex !=# '' ? HexToOklch(fg_hex).L : -1.0
  var lch         = HexToOklch(hex)
  var L           = lch.L
  var C           = lch.C
  var h           = lch.h
  var result      = hex
  var contrast    = Contrast(hex, bg)
  final STEP: float    = 0.005
  final MAXITER: number = 120
  var iter = 0
  while contrast < min_ratio && iter < MAXITER
    var next_l = bg_is_light ? Fmax(0.05, L - STEP) : Fmin(0.95, L + STEP)
    if fg_l >= 0.0 && (bg_is_light ? (next_l < fg_l + FG_MARGIN) : (next_l > fg_l - FG_MARGIN))
      break   # would cross the foreground — stop rather than invert hierarchy
    endif
    L        = next_l
    result   = OklchToHexFitted(L, C, h)
    contrast = Contrast(result, bg)
    iter += 1
  endwhile
  return result
enddef

# Modifies `colors` in place (dicts are reference types in Vim9).
def EnsureMinContrast(colors: dict<string>, bg: string, fg: string)
  var margin = 0.05
  var floor  = 0.0

  # Text chain: comment < string < constant < definition.
  for role in ['comment', 'string', 'constant', 'definition']
    var hex      = colors[role]
    var target   = Fmax(CONTRAST_TEXT_MIN, floor + margin)
    var contrast = Contrast(hex, bg)
    if contrast < target
      hex          = PushToContrast(hex, bg, target, fg)
      colors[role] = hex
      contrast     = Contrast(hex, bg)
    endif
    floor = contrast
  endfor

  # Signal chain: anchored above comment's own contrast, then each signal
  # must exceed the previous by at least SIGNAL_STEP. Hint starts the chain.
  var comment_contrast = Contrast(colors.comment, bg)
  var signal_base       = Fmax(CONTRAST_UI_MIN, comment_contrast + 0.5)
  for role in ['hint', 'info', 'warn', 'error']
    var hex      = colors[role]
    var target   = signal_base
    var contrast = Contrast(hex, bg)
    if contrast < target
      hex          = PushToContrast(hex, bg, target, fg)
      colors[role] = hex
      contrast     = Contrast(hex, bg)
    endif
    signal_base = Fmax(signal_base, contrast + SIGNAL_STEP)
  endfor

  # UI roles: the secondary text carries the line numbers, the borders and
  # the non-text furniture. It has no syntax role, so nothing else pushes it
  # off the floor -- in the light variant it lands at 2.58:1, under even the
  # 3.0:1 UI minimum, which makes the line numbers harder to read than the
  # comments they sit next to.
  for role in ['fg_dark']
    var hex      = colors[role]
    var contrast = Contrast(hex, bg)
    if contrast < CONTRAST_UI_MIN
      colors[role] = PushToContrast(hex, bg, CONTRAST_UI_MIN, fg)
    endif
  endfor
enddef
# Colors are materials, not hex codes: birch, fabric, copper, brick, bronze,
# linoleum. Each one is named after the Aalto material it stands for, and
# where that material has an NCS code, the hue of the base input is that
# code's published hue. The engine keeps a base color's hue and chroma and
# recomputes its lightness, so the hue is the part that is inherited.
# Dark and light are independent hand-tuned palettes, not mere inversions of
# each other. The same materials in different light -- so the same hue.
# =============================================================================

final DARK: dict<string> = {
  bg:       '#191A1B',   # Artek black linoleum -- NCS S 9000-N, published
                          # #191A1B. The surface of Artek's table and stool
                          # tops, and the one thing that was genuinely black
                          # in late Aalto's world.
  fg:       '#EAE1D8',   # birch plywood, warm off-white        contrast ≈13.5:1
  fg_dark:  '#706873',   # plain fabric — comments, secondary text
  fg_light: '#F5F0E6',   # bleached birch — emphasized UI elements
  blue:     '#6880D4',   # ceramic blue — definition role. Aalto's recurring
                          # "signature blue": NCS S 5540-R70B, the cobalt tile
                          # of the NPI HQ, published #1B2762, h = 270.2°.
  magenta:  '#B87333',   # oxidized copper — constant role. Arnkil 2018 names
                          # "white plaster, brick, oxidized copper or bronze
                          # cladding" for this period's exteriors, so the
                          # MATERIAL is documented; the hex is plain copper,
                          # h = 60°, where verdigris would be green. Nearest
                          # published ancestor S 6030-Y30R, h = 61.4°.
  green:    '#799072',   # Artek green linoleum — string role. NCS
                          # S 6030-G30Y, published #3F5A37, h = 138.7°. The
                          # only non-architectural color here: the late
                          # buildings themselves carry no green at all.
  red:      '#C46C66',   # Artek red linoleum — error signal. NCS S 3060-Y90R,
                          # published #A03433, h = 24.7°.
  orange:   '#A18840',   # patinated bronze — warn signal. NCS S 2040-Y,
                          # published #D2B45F, h = 90.3°.
  cyan:     '#265A6A',   # Artek light blue linoleum — info / hint signal.
                          # NCS S 5030-B10G, published #2C6779, h = 220.9°. The
                          # late period has exactly one chromatic cool family
                          # -- the Artek blues -- and this is it.
}

final LIGHT: dict<string> = {
  bg:       '#F2EDE6',   # birch plywood wall, warm cream        L≈0.95
  fg:       '#2B2740',   # deep charcoal with violet shadow
  fg_dark:  '#9A948C',   # plain fabric in sunlight
  fg_light: '#4A4656',   # violet-gray for secondary text
  blue:     '#5067C1',   # ceramic blue — definition role, the same hue as
                          # the dark variant (NCS S 5540-R70B)
  magenta:  '#8A5A3C',   # oxidized copper, darkened — constant role (h=52°)
  green:    '#5C7953',   # Artek green linoleum — string role, the same hue
                          # as the dark variant (NCS S 6030-G30Y)
  red:      '#9B4B47',   # Artek red linoleum, darkened — error signal, the
                          # same hue as the dark variant (NCS S 3060-Y90R)
  orange:   '#7C6A38',   # patinated bronze — warn signal, the same hue as
                          # the dark variant (NCS S 2040-Y)
  cyan:     '#265A6A',   # Artek light blue linoleum — info / hint signal, the
                          # same hue as the dark variant (NCS S 5030-B10G)
}

def GetBase(variant: string): dict<string>
  if variant ==# 'light'
    return copy(LIGHT)
  endif
  return copy(DARK)
enddef

# =============================================================================
# UI SURFACES — baked from the background in OKLCH
#
# Two strategies:
#   - Structural surfaces (bg_light, cursorline): fractional L_frac steps.
#   - Perceptual surface  (selection):            target ΔE via binary walk.
# =============================================================================

# Walk L away from bg until the OKLab distance to base_hex reaches target_de.
# Returns [L, C, h] of the candidate that first crossed the threshold.
def MakeSurfaceDeltaE(base_hex: string, lch: dict<float>, target_de: float, is_light: bool): list<float>
  final STEP: float = 0.01
  var L = lch.L
  var C = Fmax(lch.C, 0.02)
  var h = lch.h
  var i = 0
  var last_good = [L, C, h]   # emergency parachute
  while i < 64
    var newL      = is_light ? (L - STEP) : (L + STEP)
    var candidate = OklchToHexFitted(newL, C, h)
    var cand_lch  = HexToOklch(candidate)   # re-read the candidate, cheap
    if DeltaEOklch(base_hex, candidate) >= target_de
      return [cand_lch.L, cand_lch.C, cand_lch.h]
    endif
    last_good = [cand_lch.L, cand_lch.C, cand_lch.h]
    L = newL
    i += 1
  endwhile
  return last_good   # walked 64 steps and found nothing; return the last sane position
enddef

# Adds bg_light, cursorline, selection, bg_float to the palette dict.
# Mutates `c` in place AND returns it (dict is a reference type).
def ApplySurfaces(c: dict<string>, variant: string): dict<string>
  var is_light = variant ==# 'light'
  var lch      = HexToOklch(c.bg)
  var avail    = is_light ? lch.L : (1.0 - lch.L)
  var base_C   = Fmax(lch.C, 0.02)

  # Structural surfaces -- fractional steps of the lightness headroom above
  # (dark) or below (light) the background.
  if is_light
    c.bg_light   = OklchToHexFitted(Fmax(0.02, lch.L - 0.08 * avail), base_C * 0.30, lch.h)
    c.cursorline = OklchToHexFitted(Fmax(0.02, lch.L - 0.04 * avail), base_C * 0.30, lch.h)
  else
    c.bg_light   = OklchToHexFitted(Fmin(0.98, lch.L + 0.07 * avail), base_C * 0.96, lch.h)
    c.cursorline = OklchToHexFitted(Fmin(0.98, lch.L + 0.06 * avail), base_C * 1.00, lch.h)
  endif

  # Perceptual surface: selection sits at ΔE ≈ 0.10 from the background —
  # a raised eyebrow, not a shout.
  var sel      = MakeSurfaceDeltaE(c.bg, lch, 0.10, is_light)
  c.selection  = OklchToHexFitted(sel[0], sel[1], sel[2])
  c.bg_float   = c.bg_light   # floats share the structural surface

  return c
enddef

# =============================================================================
# SEMANTIC ROLES — perceptual positioning in lightness space
#
# Each role is placed at a specific distance from the background:
#   direction × (0.18 + weight × 0.22)
# Dark themes push colors lighter; light themes push them darker.
# Chroma is then scaled to control visual intensity.
#
# Role weights (the semantic roles):
#   definition  weight=1.00  chroma=1.00  base=blue
#   constant    weight=0.80  chroma=0.85  base=magenta
#   string      weight=0.60  chroma=0.80  base=green
#   comment     weight=0.40  chroma=0.50  base=fg_dark
#
# Signal weights (the severity ladder):
#   error  weight=1.00  base=red
#   warn   weight=0.85  base=orange
#   info   weight=0.70  base=cyan
#   hint   weight=0.55  base=cyan
# =============================================================================

# Place a color at the correct lightness distance from the background.
# OklchToHexFitted is used rather than OklchToHex so the positioned value is
# already gamut-safe before ScaleChroma's binary search begins — feeding
# ScaleChroma a clipped hex would give it a false chroma baseline to work from.
def PositionLightness(hex: string, bg: string, weight: float, variant: string): string
  var lch    = HexToOklch(hex)
  var bg_lch = HexToOklch(bg)
  var dir    = variant ==# 'light' ? -1.0 : 1.0
  var L      = Clamp(bg_lch.L + (0.18 + weight * 0.22) * dir, 0.05, 0.95)
  return OklchToHexFitted(L, lch.C, lch.h)
enddef

def ApplyRole(hex: string, bg: string, weight: float, chroma: float, variant: string): string
  var color = PositionLightness(hex, bg, weight, variant)
  return ScaleChroma(color, chroma)
enddef

def ApplySignal(hex: string, bg: string, weight: float, variant: string): string
  var color = PositionLightness(hex, bg, weight, variant)
  return ScaleChroma(color, 1.0 + weight * 0.2)  # small chroma boost for visibility
enddef

def BuildSemantic(c: dict<string>, variant: string): dict<string>
  var bg = c.bg
  var S: dict<string> = {}

  # Core semantic roles
  S.definition = ApplyRole(c.blue,    bg, 1.00, 1.00, variant)
  S.constant   = ApplyRole(c.magenta, bg, 0.80, 0.85, variant)
  S.string     = ApplyRole(c.green,   bg, 0.60, 0.80, variant)
  S.comment    = ApplyRole(c.fg_dark, bg, 0.40, 0.50, variant)

  # Signal roles
  S.error = ApplySignal(c.red,    bg, 1.00, variant)
  S.warn  = ApplySignal(c.orange, bg, 0.85, variant)
  S.info  = ApplySignal(c.cyan,   bg, 0.70, variant)
  S.hint  = ApplySignal(c.cyan,   bg, 0.55, variant)

  # UI passthrough — already computed by ApplySurfaces
  S.bg         = c.bg
  S.bg_light   = c.bg_light
  S.selection  = c.selection
  S.cursorline = c.cursorline
  S.bg_float   = c.bg_float
  S.fg         = c.fg
  S.fg_dark    = c.fg_dark
  S.fg_light   = c.fg_light

  # Push every role above its WCAG contrast floor. See "CONTRAST ASSURANCE"
  # above for why this is a separate pass.
  EnsureMinContrast(S, bg, S.fg)

  # Enforce perceptual hierarchy: definition > constant > string > comment.
  #
  # This runs AFTER the contrast floors, not before. The floors move roles
  # around -- in the light variant they push the lower roles darker, which
  # reorders them -- and a hierarchy enforced before them was quietly
  # undone by them. The nudges this pass makes are contrast-friendly: in
  # dark mode it raises lightness (which raises contrast), in light mode it
  # raises chroma (which barely moves contrast), so the floors survive it.
  EnforceHierarchy(S, ['definition', 'constant', 'string', 'comment'], variant, bg)

  # Headline hierarchy (org-style outline plugins).
  #
  # A single-hue fade from `definition` down to `comment` is correct on paper
  # (each level a distinct, monotonically decreasing-contrast hex), but in
  # practice a single hue with only lightness/chroma varying reads as
  # "everything is blue" to real eyes on a real screen: the perceptual gap
  # between adjacent levels is too small to register as a distinct color, only
  # as a vague shade difference. Cycling through four of the palette's actual
  # hues -- blue/copper/green/cyan, the same base colors already anchoring
  # definition/constant/string/info -- gives genuine, nameable color
  # distinction between adjacent levels.
  #
  # Depth still reads, just via a second signal: weight/chroma still fade
  # from full strength (level 1) down toward comment-strength (level 8),
  # so levels 5-8 are the *same* four hues as 1-4 but visibly quieter --
  # "you're deep in the tree" without needing 8 unrelated colors.
  final HEADING_HUES: list<string> = ['blue', 'magenta', 'green', 'cyan']
  for i in range(8)
    var t         = i / 7.0   # 0.0 (level 1) .. 1.0 (level 8)
    var weight    = 1.00 - t * 0.60
    var chroma    = 1.00 - t * 0.50
    var hue_key   = HEADING_HUES[i % 4]
    S[printf('heading%d', i + 1)] = ApplyRole(c[hue_key], bg, weight, chroma, variant)
  endfor

  # Same WCAG text floor as comment/string/constant/definition above -- a
  # level-8 heading is still something someone has to read.
  for i in range(8)
    var key = printf('heading%d', i + 1)
    if Contrast(S[key], bg) < CONTRAST_TEXT_MIN
      S[key] = PushToContrast(S[key], bg, CONTRAST_TEXT_MIN, S.fg)
    endif
  endfor

  # Record which roles the gamut fitting had to touch, so :AaltoHealth can
  # name them instead of reducing chroma silently.
  NoteGamutFitting(S, [
        \ 'definition', 'constant', 'string', 'comment',
        \ 'error', 'warn', 'info', 'hint',
        \ 'fg_dark', 'fg_light', 'bg_light', 'cursorline', 'selection',
        \ ])

  return S
enddef

# =============================================================================
# BUILD PIPELINE
#
# Base table in, palette out. The order matters: the surfaces are derived
# from the background first, then the roles are placed on top of them.
# =============================================================================

def BuildPalette(variant: string): dict<string>
  var c = GetBase(variant)
  ApplySurfaces(c, variant)   # mutates c in place
  return BuildSemantic(c, variant)
enddef

# =============================================================================
# THE 16 ANSI SLOTS
#
# One table, used by BOTH the console export (:AaltoExportAnsi) and TTY_MODE,
# so a console remapped with the export renders the colors Vim asked for.
# COLORS.md documents the same layout.
# =============================================================================

# slot -> role. The eight base slots carry the eight core roles; the muted
# and secondary roles take slots 8, 14 and 15; slots 9-13 carry the bright
# variants of the accent roles that have one.
final SLOT_ROLES: list<string> = [
      \ 'bg', 'error', 'string', 'warn', 'definition', 'constant', 'info', 'fg',
      \ 'comment', 'bright_error', 'bright_string', 'bright_warn',
      \ 'bright_definition', 'bright_constant', 'hint', 'fg_light',
      \ ]

# The ANSI names the slots keep their positions from. Slots 8-15 are the
# bright variants of these.
final ANSI_NAMES: list<string> = ['black', 'red', 'green', 'yellow', 'blue',
      \ 'magenta', 'cyan', 'white']

# t_bright: OKLab interpolation factor toward the foreground color.
# 0 = base accent unchanged; 1 = indistinguishable from fg.
# 0.4 produces bright variants that are visibly lighter/more saturated
# than their normal counterparts without colliding with the foreground.
final T_BRIGHT: float = 0.4

def BuildAnsiSlots(S: dict<string>): list<string>
  var out: list<string> = []
  for role in SLOT_ROLES
    if role =~# '^bright_'
      var base = role[7 : ]
      out->add(LerpColor(S[base], S.fg, T_BRIGHT))
    else
      out->add(S[role])
    endif
  endfor
  return out
enddef

# role -> slot, for the roles Vim paints directly. The bright_* entries are
# derived, not roles, and have no slot of their own.
def RoleSlots(): dict<number>
  var m: dict<number> = {}
  var i = 0
  while i < len(SLOT_ROLES)
    var role = SLOT_ROLES[i]
    if role !~# '^bright_'
      m[role] = i
    endif
    i += 1
  endwhile
  return m
enddef

# TTY_MODE: sixteen ANSI slots cannot show a subtle surface.
#
# The groups that carry a background in truecolor mode -- the selection,
# the cursor line, the popup menu -- fall back to the idioms a 16-color
# terminal actually understands:
#
#   reverse     the selection, drawn by inverting rather than by painting a
#               background. This is what Vim's own default scheme does.
#   underline   the cursor line, drawn by underlining rather than by
#               painting a background. Also Vim's own default.
#
# Without this, Visual, Search, CursorLine and Pmenu all resolved to
# ctermbg 0 -- the same color as Normal -- and vanished on screen.
def ApplyTtyCterm(G: list<dict<any>>, role_slot: dict<number>)
  var reverse_groups = [
        \ 'Visual', 'VisualNOS', 'Search', 'PmenuSel', 'WildMenu', 'PmenuMatchSel',
        \ ]
  var underline_groups = [
        \ 'CursorLine', 'CursorColumn', 'ColorColumn',
        \ ]
  for entry in G
    var name = entry['name']
    if index(reverse_groups, name) >= 0
      entry['cterm_style'] = 'reverse'
      entry['ctermbg'] = 'NONE'
    elseif index(underline_groups, name) >= 0
      entry['cterm_style'] = 'underline'
      entry['ctermbg'] = 'NONE'
    elseif name ==# 'Pmenu'
      # A popup menu needs a background of its own. The comment slot is the
      # nearest thing to a raised surface the palette has, and the
      # background color keeps the text legible on it.
      entry['ctermfg'] = role_slot['bg']
      entry['ctermbg'] = role_slot['comment']
    elseif name ==# 'PmenuSbar'
      entry['ctermbg'] = role_slot['comment']
    elseif name ==# 'PmenuThumb'
      entry['ctermbg'] = role_slot['fg']
    endif
  endfor
enddef

# =============================================================================
# HIGHLIGHT APPLICATION
#
# Where the palette stops being a dict and starts being a screen.
# =============================================================================

# Append one highlight spec (with name) to the accumulator list.
# copy() prevents the caller's dict from being vandalised by later mutations.
def Hl(G: list<dict<any>>, name_arg: string, spec: dict<any>)
  var entry = spec->copy()
  entry['name'] = name_arg
  G->add(entry)
enddef

def ApplyHighlights(S: dict<string>)
  var bg       = TRANSPARENT ? 'NONE' : S.bg
  var bg_float = TRANSPARENT ? 'NONE' : S.bg_float

  # The slot layout is the one :AaltoExportAnsi writes into the console --
  # see THE 16 ANSI SLOTS above. One table, so the two cannot drift apart.
  var slots      = BuildAnsiSlots(S)
  var role_slot  = RoleSlots()
  var ansi_by_hex: dict<number> = {}
  for role in keys(role_slot)
    if has_key(S, role)
      ansi_by_hex[tolower(S[role])] = role_slot[role]
    endif
  endfor

  var G: list<dict<any>> = []

  # ===========================================================================
  # EDITOR — core Vim highlight groups
  # ===========================================================================

  # ── Normal text ─────────────────────────────────────────────────────────────
  Hl(G, 'Normal',       {guifg: S.fg,      guibg: bg})
  Hl(G, 'NormalNC',     {guifg: S.fg_dark, guibg: bg})

  # ── Comments ────────────────────────────────────────────────────────────────
  Hl(G, 'Comment',      {guifg: S.comment, italic: ITALIC_COMMENTS})

  # ── Strings ─────────────────────────────────────────────────────────────────
  Hl(G, 'String',       {guifg: S.string})
  Hl(G, 'Character',    {guifg: S.string})

  # ── Constants ───────────────────────────────────────────────────────────────
  Hl(G, 'Constant',     {guifg: S.constant})
  Hl(G, 'Number',       {guifg: S.constant})
  Hl(G, 'Float',        {guifg: S.constant})
  Hl(G, 'Boolean',      {guifg: S.constant})

  # ── Definitions ─────────────────────────────────────────────────────────────
  Hl(G, 'Function',     {guifg: S.definition})
  Hl(G, 'Type',         {guifg: S.definition})
  Hl(G, 'Typedef',      {guifg: S.definition})
  Hl(G, 'Include',      {guifg: S.definition})
  Hl(G, 'Define',       {guifg: S.definition})
  Hl(G, 'Macro',        {guifg: S.definition})
  if LEARNER_MODE
    Hl(G, 'Structure',  {guifg: S.definition})
  else
    Hl(G, 'Structure',  {guifg: S.fg})
  endif

  # ── Keywords — scaffolding or grammar, depending on mode ─────────────────────
  if LEARNER_MODE
    Hl(G, 'Keyword',      {guifg: S.constant, italic: ITALIC_KEYWORDS})
    Hl(G, 'Statement',    {guifg: S.constant, italic: ITALIC_KEYWORDS})
    Hl(G, 'Conditional',  {guifg: S.constant, italic: ITALIC_KEYWORDS})
    Hl(G, 'Repeat',       {guifg: S.constant, italic: ITALIC_KEYWORDS})
    Hl(G, 'Exception',    {guifg: S.constant, italic: ITALIC_KEYWORDS})
    Hl(G, 'StorageClass', {guifg: S.constant, italic: ITALIC_KEYWORDS})
    Hl(G, 'Label',        {guifg: S.constant})
  else
    Hl(G, 'Keyword',      {guifg: S.fg, italic: ITALIC_KEYWORDS})
    Hl(G, 'Statement',    {guifg: S.fg, italic: ITALIC_KEYWORDS})
    Hl(G, 'Conditional',  {guifg: S.fg, italic: ITALIC_KEYWORDS})
    Hl(G, 'Repeat',       {guifg: S.fg, italic: ITALIC_KEYWORDS})
    Hl(G, 'Exception',    {guifg: S.fg, italic: ITALIC_KEYWORDS})
    Hl(G, 'StorageClass', {guifg: S.fg, italic: ITALIC_KEYWORDS})
    Hl(G, 'Label',        {guifg: S.fg})
  endif

  # ── Neutral — identifiers, operators, punctuation ───────────────────────────
  Hl(G, 'Identifier',   {guifg: S.fg})
  Hl(G, 'Operator',     {guifg: S.fg})
  Hl(G, 'Delimiter',    {guifg: S.fg})
  Hl(G, 'Special',      {guifg: S.fg})
  Hl(G, 'PreProc',      {guifg: S.fg})

  # ── Cursor and line highlights ───────────────────────────────────────────────
  Hl(G, 'Cursor',       {guifg: S.bg,  guibg: S.fg})
  Hl(G, 'CursorIM',     {guifg: S.bg,  guibg: S.fg})
  Hl(G, 'CursorLine',   {guibg: S.cursorline, gui: 'NONE', cterm: 'NONE', term: 'NONE'})
  Hl(G, 'CursorColumn', {guibg: S.cursorline, gui: 'NONE', cterm: 'NONE', term: 'NONE'})
  Hl(G, 'ColorColumn',  {guibg: S.cursorline, gui: 'NONE', cterm: 'NONE', term: 'NONE'})
  Hl(G, 'CursorLineNr', {guifg: S.definition, gui: 'NONE', cterm: 'NONE', term: 'NONE'})

  # ── Line numbers / gutter ───────────────────────────────────────────────────
  Hl(G, 'LineNr',       {guifg: S.fg_dark, guibg: bg})
  Hl(G, 'LineNrAbove',  {guifg: S.fg_dark, guibg: bg})
  Hl(G, 'LineNrBelow',  {guifg: S.fg_dark, guibg: bg})
  Hl(G, 'SignColumn',   {guifg: S.fg_dark, guibg: bg, gui: 'NONE', cterm: 'NONE', term: 'NONE'})
  Hl(G, 'FoldColumn',   {guifg: S.fg_dark, guibg: bg, gui: 'NONE', cterm: 'NONE', term: 'NONE'})
  Hl(G, 'Folded',       {guifg: S.comment, guibg: bg_float})

  # ── Visual selection ────────────────────────────────────────────────────────
  Hl(G, 'Visual',       {guibg: S.selection})
  Hl(G, 'VisualNOS',    {guibg: S.selection})

  # ── Search ──────────────────────────────────────────────────────────────────
  Hl(G, 'Search',       {guifg: S.fg,  guibg: S.selection})  # subtle: selection surface
  Hl(G, 'IncSearch',    {guifg: S.bg,  guibg: S.definition})  # vivid: inv_definition (blue)
  Hl(G, 'CurSearch',    {guifg: S.bg,  guibg: S.definition})  # vivid: inv_definition (blue)
  Hl(G, 'Substitute',   {guifg: S.bg,  guibg: S.error})       # alarming: inv_error (red linoleum)

  # ── Window separators / tabs ─────────────────────────────────────────────────
  Hl(G, 'WinSeparator', {guifg: S.fg_dark})
  Hl(G, 'VertSplit',    {guifg: S.fg_dark})         # legacy alias
  Hl(G, 'TabLine',      {guifg: S.fg_dark, guibg: bg})
  Hl(G, 'TabLineSel',   {guifg: S.fg,      guibg: bg})
  Hl(G, 'TabLineFill',  {guibg: bg})

  # ── Statusline / Winbar ──────────────────────────────────────────────────────
  Hl(G, 'StatusLine',   {guifg: S.fg,      guibg: bg, gui: 'NONE', cterm: 'NONE', term: 'NONE'})
  Hl(G, 'StatusLineNC', {guifg: S.fg_dark, guibg: bg, gui: 'NONE', cterm: 'NONE', term: 'NONE'})
  # The terminal statusline is styled like the other two, in the emphasis
  # color, so it does not keep Vim's own white-on-green.
  Hl(G, 'StatusLineTerm',   {guifg: S.fg_light, guibg: bg, gui: 'NONE', cterm: 'NONE', term: 'NONE'})
  Hl(G, 'StatusLineTermNC', {guifg: S.fg_dark,  guibg: bg, gui: 'NONE', cterm: 'NONE', term: 'NONE'})
  Hl(G, 'WinBar',       {guifg: S.fg,      guibg: bg, gui: 'NONE', cterm: 'NONE', term: 'NONE'})
  Hl(G, 'WinBarNC',     {guifg: S.fg_dark, guibg: bg, gui: 'NONE', cterm: 'NONE', term: 'NONE'})

  # ── Headings ────────────────────────────────────────────────────────────────
  # Heading1..Heading8 are the generic convention that Markdown and org
  # plugins link to. The engine computes a distinct color per level from
  # the four palette hues; without these groups that ramp was computed and
  # then thrown away.
  for i in range(1, 8)
    Hl(G, 'Heading' .. i, {guifg: S[printf('heading%d', i)]})
  endfor

  # ── Messages / prompts ──────────────────────────────────────────────────────
  Hl(G, 'ModeMsg',      {guifg: S.definition})
  Hl(G, 'MsgArea',      {guifg: S.fg})
  # MoreMsg is Vim's "-- More --" prompt and Directory is the directory
  # name in a listing. Both are informational, so they carry the info and
  # hint severities: without them, info and hint were reachable only
  # through the Diagnostic* groups, which stock Vim never draws.
  Hl(G, 'MoreMsg',      {guifg: S.info})
  Hl(G, 'Question',     {guifg: S.definition})
  Hl(G, 'WarningMsg',   {guifg: S.warn})
  Hl(G, 'ErrorMsg',     {guifg: S.error})
  Hl(G, 'MsgSeparator', {guifg: S.fg_dark})

  # ── Floating windows / popups ────────────────────────────────────────────────
  Hl(G, 'NormalFloat',  {guifg: S.fg,         guibg: bg_float})
  Hl(G, 'FloatBorder',  {guifg: S.fg_dark,    guibg: bg_float})
  Hl(G, 'FloatTitle',   {guifg: S.definition, guibg: bg_float})
  Hl(G, 'FloatFooter',  {guifg: S.fg_dark,    guibg: bg_float})

  # ── Popup menu ───────────────────────────────────────────────────────────────
  Hl(G, 'Pmenu',         {guifg: S.fg,         guibg: bg_float})
  Hl(G, 'PmenuSel',      {guifg: S.fg,         guibg: S.selection})
  Hl(G, 'PmenuThumb',    {guibg: S.fg_dark})
  Hl(G, 'PmenuSbar',     {guibg: bg_float})
  Hl(G, 'WildMenu',      {guifg: S.fg,         guibg: S.selection, bold: true})
  # Fuzzy-match highlights (Vim 9.1+). Harmless no-ops on older versions.
  Hl(G, 'PmenuMatch',    {guifg: S.definition, guibg: bg_float,    bold: true})
  Hl(G, 'PmenuMatchSel', {guifg: S.definition, guibg: S.selection, bold: true})

  # ── Spelling ─────────────────────────────────────────────────────────────────
  Hl(G, 'SpellBad',     {undercurl: true, guisp: S.error})
  Hl(G, 'SpellCap',     {undercurl: true, guisp: S.warn})
  Hl(G, 'SpellRare',    {undercurl: true, guisp: S.info})
  Hl(G, 'SpellLocal',   {undercurl: true, guisp: S.hint})

  # ── Diff ─────────────────────────────────────────────────────────────────────
  # Use bg_light as the tinting base when background is transparent.
  var diff_bg = TRANSPARENT ? S.bg_light : S.bg
  Hl(G, 'DiffAdd',      {guifg: S.string,     guibg: TintSurface(diff_bg, S.string,     0.15)})
  Hl(G, 'DiffChange',   {guifg: S.constant,   guibg: TintSurface(diff_bg, S.constant,   0.15)})
  Hl(G, 'DiffDelete',   {guifg: S.error,      guibg: TintSurface(diff_bg, S.error,      0.15)})
  Hl(G, 'DiffText',     {guifg: S.definition, guibg: TintSurface(diff_bg, S.definition, 0.15)})
  Hl(G, 'Added',        {guifg: S.string})
  Hl(G, 'Changed',      {guifg: S.constant})
  Hl(G, 'Removed',      {guifg: S.error})

  # ── Diagnostics ──────────────────────────────────────────────────────────────
  # These are Neovim's built-in diagnostic groups (vim.diagnostic). Vim
  # itself has no diagnostics framework, so stock Vim draws none of them --
  # but LSP plugins for Vim (vim-lsp and friends) and every Neovim user of
  # this scheme do, and they cost nothing to define.
  #
  # The four severities also reach stock Vim through ErrorMsg, WarningMsg,
  # SpellBad/Cap/Rare/Local and -- since this version -- MoreMsg and
  # Directory, so the signal ladder is not Neovim-only.
  Hl(G, 'DiagnosticError',          {guifg: S.error})
  Hl(G, 'DiagnosticWarn',           {guifg: S.warn})
  Hl(G, 'DiagnosticInfo',           {guifg: S.info})
  Hl(G, 'DiagnosticHint',           {guifg: S.hint})
  Hl(G, 'DiagnosticOk',             {guifg: S.string})
  Hl(G, 'DiagnosticUnderlineError', {undercurl: true, guisp: S.error})
  Hl(G, 'DiagnosticUnderlineWarn',  {undercurl: true, guisp: S.warn})
  Hl(G, 'DiagnosticUnderlineInfo',  {undercurl: true, guisp: S.info})
  Hl(G, 'DiagnosticUnderlineHint',  {undercurl: true, guisp: S.hint})
  Hl(G, 'DiagnosticSignError',      {guifg: S.error, guibg: bg})
  Hl(G, 'DiagnosticSignWarn',       {guifg: S.warn,  guibg: bg})
  Hl(G, 'DiagnosticSignInfo',       {guifg: S.info,  guibg: bg})
  Hl(G, 'DiagnosticSignHint',       {guifg: S.hint,  guibg: bg})

  # ── Snippets (Vim 9.1+) ──────────────────────────────────────────────────────
  # Harmless no-ops on older Vim; background only so text stays readable.
  Hl(G, 'SnippetTabstop', {guibg: S.selection})

  # ── Miscellaneous ────────────────────────────────────────────────────────────
  Hl(G, 'NonText',      {guifg: S.fg_dark})
  Hl(G, 'Whitespace',   {guifg: S.fg_dark})
  Hl(G, 'SpecialKey',   {guifg: S.fg_dark})
  Hl(G, 'Conceal',      {guifg: S.fg_dark})
  Hl(G, 'Directory',    {guifg: S.hint})
  Hl(G, 'Title',        {guifg: S.definition})
  Hl(G, 'MatchParen',   {guifg: S.definition, guibg: S.selection})
  # The ~ region is erased rather than decorated: the foreground is painted
  # in the background color, so the tildes disappear. A transparent
  # background has no color to paint them in, so there the tildes fall
  # back to the dim secondary color -- visible, but quiet. Painting them
  # in the foreground instead would put a row of bright tildes across the
  # screen.
  Hl(G, 'EndOfBuffer',  {guifg: TRANSPARENT ? S.fg_dark : bg})
  Hl(G, 'QuickFixLine', {guibg: S.selection, bold: true})
  Hl(G, 'Terminal',     {guifg: S.fg,        guibg: bg})
  Hl(G, 'Error',        {guifg: S.error})
  Hl(G, 'Todo',         {guifg: S.constant})

	# ===========================================================================
  # APPLY ALL HIGHLIGHTS
  # ===========================================================================
  # Emit classic :highlight commands — robust and avoids hlset() type quirks.
  # Both gui* and cterm* are emitted so the scheme degrades gracefully in
  # terminals that have embraced 256 colors as a permanent lifestyle.

  if TTY_MODE
    ApplyTtyCterm(G, role_slot)
  endif

  for entry in G
    var name = entry['name']
    var cmd = 'highlight ' .. name

    var gui_parts: list<string> = []
    var cterm_parts: list<string> = []
    var term_parts: list<string> = []

    if has_key(entry, 'gui') && entry['gui'] !=# 'NONE' && entry['gui'] !=# ''
      gui_parts += split(entry['gui'], ',')
    endif
    if has_key(entry, 'cterm') && entry['cterm'] !=# 'NONE' && entry['cterm'] !=# ''
      cterm_parts += split(entry['cterm'], ',')
    endif
    # A group may carry a terminal-specific style of its own -- TTY_MODE's
    # reverse and underline treatments for the surface groups.
    if has_key(entry, 'cterm_style') && entry['cterm_style'] !=# 'NONE' && entry['cterm_style'] !=# ''
      cterm_parts += [entry['cterm_style']]
    endif
    if has_key(entry, 'term') && entry['term'] !=# 'NONE' && entry['term'] !=# ''
      term_parts += split(entry['term'], ',')
    endif

    var gui_styles: list<string> = []
    if has_key(entry, 'bold') && entry['bold']
      gui_styles += ['bold']
    endif
    if has_key(entry, 'italic') && entry['italic']
      gui_styles += ['italic']
    endif
    if has_key(entry, 'underline') && entry['underline']
      gui_styles += ['underline']
    endif
    if has_key(entry, 'strikethrough') && entry['strikethrough']
      gui_styles += ['strikethrough']
    endif
    if has_key(entry, 'undercurl') && entry['undercurl']
      gui_styles += ['undercurl']
    endif
    if has_key(entry, 'reverse') && entry['reverse']
      gui_styles += ['reverse']
    endif

    # Merge boolean styles into gui. For cterm/term, drop italic and undercurl
    # because most 256-color terminals render them as enthusiastic garbage.
    gui_parts += gui_styles

    var cterm_safe: list<string> = []
    for style in gui_styles
      if style !=# 'italic' && style !=# 'undercurl'
        cterm_safe->add(style)
      endif
    endfor
    if !empty(cterm_safe)
      cterm_parts += cterm_safe
      term_parts  += cterm_safe
    endif

    # Output gui/cterm/term. IMPORTANT: 'highlight clear' restores Vim's
    # *built-in* defaults for every group (not blank ones), and many of
    # those defaults carry their own guibg/gui attributes (e.g. ErrorMsg
    # defaults to white-on-red, DiffDelete defaults to bold). So every
    # attribute a spec doesn't set must be explicitly written as NONE here
    # — otherwise the built-in default leaks through underneath our color.
    if !empty(gui_parts)
      cmd ..= ' gui=' .. join(gui_parts, ',')
    else
      cmd ..= ' gui=NONE'
    endif

    if !empty(cterm_parts)
      cmd ..= ' cterm=' .. join(cterm_parts, ',')
    else
      cmd ..= ' cterm=NONE'
    endif

    if !empty(term_parts)
      cmd ..= ' term=' .. join(term_parts, ',')
    else
      cmd ..= ' term=NONE'
    endif

    # cterm colors: normally derived from the gui color through the slot
    # table, but a group may override them -- TTY_MODE does, for the
    # surface groups (see ApplyTtyCterm).
    var cterm_fg: string = 'NONE'
    var cterm_bg: string = 'NONE'
    if has_key(entry, 'ctermfg')
      cterm_fg = string(entry['ctermfg'])
    elseif has_key(entry, 'guifg') && entry['guifg'] !=# 'NONE'
      cterm_fg = string(CtermIndex(entry['guifg'], ansi_by_hex))
    endif
    if has_key(entry, 'ctermbg')
      cterm_bg = string(entry['ctermbg'])
    elseif has_key(entry, 'guibg') && entry['guibg'] !=# 'NONE'
      cterm_bg = string(CtermIndex(entry['guibg'], ansi_by_hex))
    endif

    cmd ..= ' guifg=' .. (has_key(entry, 'guifg') ? entry['guifg'] : 'NONE')
    cmd ..= ' ctermfg=' .. cterm_fg
    cmd ..= ' guibg=' .. (has_key(entry, 'guibg') ? entry['guibg'] : 'NONE')
    cmd ..= ' ctermbg=' .. cterm_bg
    if has_key(entry, 'guisp')
      cmd ..= ' guisp=' .. entry['guisp']
    else
      cmd ..= ' guisp=NONE'
    endif

    if cmd ==# 'highlight ' .. name
      execute cmd .. ' NONE'
    else
      execute cmd
    endif
  endfor
enddef

# =============================================================================
# ENTRY POINT
#
# Build the palette, paint it. Everything above is machinery.
# =============================================================================

var s_palette = BuildPalette(VARIANT)
ApplyHighlights(s_palette)

# ---------------------------------------------------------------------------
# Reacting to :set background=light / :set background=dark.
#
# Vim does this for us (see :help 'background'): the scheme sets g:colors_name
# itself, so ":set background=..." re-reads colors/aalto.vim and the palette
# follows the new value. 'background' is the only switch, so the option and
# the palette cannot disagree.
#
# There is deliberately NO OptionSet autocmd here. A handler that re-sources
# the scheme cannot work: it would redefine the running function
# ("E127: Cannot redefine function <SNR>2_OnBackgroundChanged: It is in use"),
# and in a vim9script "<SID>" inside an ":autocmd" command expands to
# "<SNR>N_" with the function name dropped ("E117: Unknown function:
# <SNR>11_"). Vim's own reload does the job -- and with no handler there is
# no stale autocommand left over to pull aalto back over another colorscheme.
# ---------------------------------------------------------------------------

# =============================================================================
# TERMINAL INTEGRATION — ANSI EXPORT
# =============================================================================

# Open a scratch buffer and drop `lines` into it. Shared by :AaltoExportAnsi
# and :AaltoHealth so neither has to remember the setlocal incantation.
# `swatches`, if given, is a list of #RRGGBB hex strings; every occurrence
# of each one in the buffer gets colored in its own color, so a hex code in
# the report isn't just a string to cross-reference -- it's the actual swatch.
def ShowInScratch(lines: list<string>, swatches: list<string> = [])
  new
  setlocal buftype=nofile bufhidden=wipe nobuflisted noswapfile
  setlocal nonumber norelativenumber signcolumn=no
  setline(1, lines)
  for hex in swatches
    if hex =~# '^#[0-9A-Fa-f]\{6}$'
      var grp = 'AaltoSwatch' .. hex[1 :]
      execute 'hi ' .. grp .. ' guifg=' .. hex
      matchadd(grp, '\V' .. hex)
    endif
  endfor
  # 'q' closes the buffer because nobody wants to :bd manually after this.
  nnoremap <buffer><silent> q :close<CR>
enddef

# Export the palette in a form that is not tied to any particular terminal.
#
# Three sections, each usable as it stands:
#
#   1. the 16 ANSI slots as a table of hex values, for pasting into
#      whatever your terminal's configuration takes;
#   2. xterm OSC sequences that set the palette at runtime -- understood by
#      xterm, iTerm2, kitty, WezTerm, Alacritty, Konsole and most others;
#   3. the three data lines `setvtrgb` wants, for the bare Linux console.
#
# The OSC sequences are the generic mechanism: one copy of the palette, set
# at runtime, instead of a per-emulator config file that has to be kept in
# sync with the engine.
def ExportAnsi()
  var p = s_palette
  var slots = BuildAnsiSlots(p)

  var out: list<string> = []
  out->add('aalto — ANSI palette (' .. VARIANT .. ' variant)')
  out->add('')

  # ── 1. the slots as plain hex ──────────────────────────────────────────────
  out->add('The 16 ANSI slots. Copy them into whatever your terminal takes.')
  out->add('')
  out->add('  slot  ANSI name      aalto role      hex')
  for i in range(16)
    var name = i < 8 ? ANSI_NAMES[i] : 'bright ' .. ANSI_NAMES[i - 8]
    out->add(printf('  %-4d  %-13s %-15s %s', i, name, SLOT_ROLES[i], slots[i]))
  endfor
  out->add('')

  # ── 2. OSC sequences ───────────────────────────────────────────────────────
  var esc = nr2char(27)
  var st  = nr2char(92)
  out->add('Terminal palette, applied at runtime. These are xterm OSC sequences')
  out->add('(set palette color, foreground, background) and are understood by')
  out->add('xterm, iTerm2, kitty, WezTerm, Alacritty, Konsole and most others.')
  out->add('')
  for i in range(16)
    out->add(printf('  %s]4;%d;%s%s%s', esc, i, slots[i], esc, st))
  endfor
  out->add(printf('  %s]10;%s%s%s', esc, p.fg, esc, st))
  out->add(printf('  %s]11;%s%s%s', esc, p.bg, esc, st))
  out->add('')

  # ── 3. setvtrgb ────────────────────────────────────────────────────────────
  var reds: list<number>   = []
  var greens: list<number> = []
  var blues: list<number>  = []
  for hex in slots
    var rgb = HexToRgb(hex)
    reds->add(float2nr(rgb[0] * 255.0 + 0.5))
    greens->add(float2nr(rgb[1] * 255.0 + 0.5))
    blues->add(float2nr(rgb[2] * 255.0 + 0.5))
  endfor
  out->add('Linux virtual console (setvtrgb).')
  out->add('')
  out->add('  #   1. Save the three lines below (without the leading "#") to a')
  out->add('  #      file, e.g. ~/.config/aalto/console.rgb')
  out->add('  #   2. Run: setvtrgb ~/.config/aalto/console.rgb')
  out->add('  #   3. The console resets its palette on every reboot, so run that')
  out->add('  #      command from somewhere that fires on a VT at boot.')
  out->add('  #')
  out->add(join(reds, ','))
  out->add(join(greens, ','))
  out->add(join(blues, ','))
  out->add('')

  ShowInScratch(out)
enddef

command! AaltoExportAnsi ExportAnsi()

# =============================================================================
# HEALTH CHECK
#
# Verifies the palette that is ACTUALLY on screen, not the one the engine
# intended to produce. Colors are read back off the live highlight groups
# via synIDattr(), the same way :AaltoStlDebug (in a companion vimrc) reads
# them — deliberately, since that's the only way to also catch a plugin
# loaded after aalto silently overwriting one of these groups. The internal
# s_palette dict would look perfectly fine in that case; the screen wouldn't.
# =============================================================================

# 'gui' mode is not optional: without it, synIDattr()'s notion of "currently
# active" mode isn't guaranteed to resolve to GUI even with termguicolors on,
# and it can hand back a cterm value instead of a hex string.
def HealthHex(group: string, attr: string): string
  return synIDattr(hlID(group), attr .. '#', 'gui')
enddef

def Health()
  var lines: list<string> = []
  var failures = 0
  lines->add('aalto.vim — health check')
  lines->add(repeat('=', 60))
  lines->add('')

  # ── Environment ────────────────────────────────────────────────────────────
  lines->add('Environment')
  lines->add(printf('  Vim version........... %s (%d)', v:version >= 900 ? 'OK' : 'TOO OLD, need 900+', v:version))
  lines->add(printf('  +float................. %s', has('float') ? 'OK' : 'MISSING (required)'))
  # In TTY_MODE 'termguicolors' is switched off on purpose -- the kernel VT
  # cannot parse truecolor escape sequences -- so it is not a fault there.
  if TTY_MODE
    lines->add('  termguicolors.......... off (correct for a 16-color console)')
  else
    lines->add(printf('  termguicolors.......... %s', &termguicolors ? 'OK' : 'OFF (colors will not render correctly)'))
  endif
  lines->add(printf('  $TERM.................. %s', empty($TERM) ? '(unset)' : $TERM))
  lines->add(printf('  &t_Co.................. %d', str2nr(&t_Co)))
  lines->add(printf('  TTY_MODE............... %s', TTY_MODE ? '1 (16-color console: every color resolves to one of the 16 real ANSI slots; see :help aalto-terminal)' : '0'))
  lines->add('')

  # ── Active colorscheme ──────────────────────────────────────────────────────
  var active = get(g:, 'colors_name', '')
  lines->add('Active colorscheme: ' .. (empty(active) ? '(none)' : active))
  if active !=# 'aalto'
    lines->add('  aalto is not the active colorscheme -- nothing further to check.')
    lines->add('  Run :colorscheme aalto first.')
    ShowInScratch(lines)
    return
  endif
  lines->add('')

  # ── Configuration ────────────────────────────────────────────────────────────
  lines->add('Configuration')
  lines->add('  &background............ ' .. VARIANT)
  lines->add(printf('  transparent............ %d', TRANSPARENT ? 1 : 0))
  lines->add(printf('  learner_mode........... %d', LEARNER_MODE ? 1 : 0))
  lines->add(printf('  italic_comments........ %d', ITALIC_COMMENTS ? 1 : 0))
  lines->add(printf('  italic_keywords........ %d', ITALIC_KEYWORDS ? 1 : 0))
  lines->add('')

  # ── Live color extraction ───────────────────────────────────────────────────
  var bg = HealthHex('Normal', 'bg')
  var fg = HealthHex('Normal', 'fg')

  if empty(bg) || empty(fg)
    lines->add('Could not read live colors off Normal (bg/fg empty).')
    lines->add('termguicolors is likely off, or Normal has been cleared by something.')
    ShowInScratch(lines)
    return
  endif

  # Every group below is a stock Vim group that aalto paints. The signal
  # roles read ErrorMsg / WarningMsg / MoreMsg / Directory rather than the
  # Diagnostic* groups: the Diagnostic* family belongs to Neovim's
  # diagnostic framework, so reading it back would only prove that aalto
  # agrees with itself.
  var roles: dict<string> = {
    comment:    HealthHex('Comment',   'fg'),
    string:     HealthHex('String',    'fg'),
    constant:   HealthHex('Constant',  'fg'),
    definition: HealthHex('Function',  'fg')
  }
  var signals: dict<string> = {
    hint:  HealthHex('Directory',   'fg'),
    info:  HealthHex('MoreMsg',     'fg'),
    warn:  HealthHex('WarningMsg',  'fg'),
    error: HealthHex('ErrorMsg',    'fg')
  }
  var ui_roles: dict<string> = {
    'secondary text': HealthHex('LineNr',        'fg'),
    'emphasis text':  HealthHex('StatusLineTerm', 'fg')
  }

  # ── WCAG contrast floor ─────────────────────────────────────────────────────
  lines->add(printf('Contrast vs background (WCAG, floor %.1f:1 for text)', CONTRAST_TEXT_MIN))
  var text_ok    = true
  var prev_ratio = 0.0
  for role in ['comment', 'string', 'constant', 'definition']
    var hex = roles[role]
    if empty(hex)
      lines->add(printf('  %-12s MISSING (group not set live)', role))
      text_ok = false
      failures += 1
      continue
    endif
    var ratio = Contrast(hex, bg)
    var pass  = ratio >= CONTRAST_TEXT_MIN
    var mono  = ratio >= prev_ratio
    if !pass || !mono
      text_ok = false
      failures += 1
    endif
    var note = !pass ? printf('FAIL (< %.1f:1)', CONTRAST_TEXT_MIN) : (!mono ? 'FAIL (not >= previous role)' : 'pass')
    lines->add(printf('  %-12s %-8s %5.2f:1  %s', role, hex, ratio, note))
    prev_ratio = ratio
  endfor
  lines->add('')

  # ── Signal chain ─────────────────────────────────────────────────────────────
  lines->add(printf('Signal chain (each step >= previous + %.1f)', SIGNAL_STEP))
  var signal_ok   = true
  var prev_signal = -1.0
  for role in ['hint', 'info', 'warn', 'error']
    var hex = signals[role]
    if empty(hex)
      lines->add(printf('  %-12s MISSING (group not set live)', role))
      signal_ok = false
      failures += 1
      continue
    endif
    var ratio = Contrast(hex, bg)
    var first = prev_signal < 0.0
    var pass  = first || (ratio - prev_signal >= SIGNAL_STEP)
    if !pass
      signal_ok = false
      failures += 1
    endif
    var note = first ? 'pass' : (pass ? 'pass' : printf('FAIL (gap %.2f < %.1f)', ratio - prev_signal, SIGNAL_STEP))
    lines->add(printf('  %-12s %-8s %5.2f:1  %s', role, hex, ratio, note))
    prev_signal = ratio
  endfor
  lines->add('')

  # ── Prominence ordering ─────────────────────────────────────────────────────
  # The engine orders the roles by RoleImportance -- lightness plus a chroma
  # weight -- and higher is more prominent in BOTH variants. This check uses
  # the same metric, so it cannot disagree with the engine.
  lines->add('Prominence ordering (definition > constant > string > comment)')
  var order_ok = true
  var chain = ['definition', 'constant', 'string', 'comment']
  var i = 0
  while i < len(chain) - 1
    var hex_a = roles[chain[i]]
    var hex_b = roles[chain[i + 1]]
    if empty(hex_a) || empty(hex_b)
      i += 1
      continue
    endif
    var lch_a = HexToOklch(hex_a)
    var lch_b = HexToOklch(hex_b)
    var imp_a = RoleImportance(lch_a)
    var imp_b = RoleImportance(lch_b)
    # Higher importance is more prominent, in both variants -- the same
    # comparison the engine makes, pair by pair.
    var holds = imp_a > imp_b
    if !holds
      order_ok = false
      failures += 1
    endif
    lines->add(printf('  %-11s %-8s imp=%.3f  >  %-11s %-8s imp=%.3f  %s',
          \ chain[i], hex_a, imp_a, chain[i + 1], hex_b, imp_b,
          \ holds ? 'ok' : 'FAIL (out of order)'))
    i += 1
  endwhile
  lines->add('')

  # ── UI roles ────────────────────────────────────────────────────────────────
  # The secondary and emphasis colors carry no syntax role, so nothing else
  # checks them. They are the line numbers and the borders, and a line
  # number nobody can read is a line number that does not do its job.
  lines->add(printf('UI roles (floor %.1f:1)', CONTRAST_UI_MIN))
  for [label, hex] in items(ui_roles)
    if empty(hex)
      lines->add(printf('  %-16s MISSING', label))
      failures += 1
      continue
    endif
    var ratio = Contrast(hex, bg)
    var pass  = ratio >= CONTRAST_UI_MIN
    if !pass
      failures += 1
    endif
    lines->add(printf('  %-16s %-8s %5.2f:1  %s', label, hex, ratio,
          \ pass ? 'pass' : printf('FAIL (< %.1f:1)', CONTRAST_UI_MIN)))
  endfor
  lines->add('')

  # ── Per-role OKLCH, with gamut warnings ─────────────────────────────────────
  lines->add('Per-role OKLCH (and whether the gamut had to be trimmed)')
  lines->add('  role             hex        L      C      h    gamut')
  for role in ['definition', 'constant', 'string', 'comment', 'hint', 'info', 'warn', 'error']
    var hex = has_key(roles, role) ? roles[role] : signals[role]
    if empty(hex)
      continue
    endif
    var lch = HexToOklch(hex)
    var fitted = index(s_gamut_fitted, role) >= 0
    lines->add(printf('  %-12s %-8s %.3f  %.3f  %3.0f  %s',
          \ role, hex, lch.L, lch.C, lch.h * 180.0 / PI,
          \ fitted ? 'chroma reduced to fit sRGB' : 'ok'))
  endfor
  lines->add('')

  # ── Light / dark comparison ─────────────────────────────────────────────────
  # The two variants are independent palettes, not inversions, so this is
  # the only place their numbers sit next to each other.
  var other_variant = VARIANT ==# 'light' ? 'dark' : 'light'
  var other = BuildPalette(other_variant)
  lines->add('Contrast comparison across variants (dark | light)')
  lines->add('  role            dark      light')
  for role in ['definition', 'constant', 'string', 'comment', 'hint', 'info', 'warn', 'error']
    var mine   = has_key(roles, role) ? roles[role] : signals[role]
    var theirs = other[role]
    if empty(mine) || empty(theirs)
      continue
    endif
    lines->add(printf('  %-12s %6.2f:1   %6.2f:1', role,
          \ Contrast(mine, bg), Contrast(theirs, other.bg)))
  endfor
  lines->add('')

  # ── Summary ──────────────────────────────────────────────────────────────────
  lines->add(repeat('-', 60))
  lines->add((failures == 0 && text_ok && signal_ok && order_ok)
    ? 'All checks passed.'
    : printf('%d check(s) failed -- see above.', failures))

  var swatches = values(roles) + values(signals) + values(ui_roles)
  ShowInScratch(lines, swatches)
enddef

command! AaltoHealth Health()

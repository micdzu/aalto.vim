" Dump everything the generated documents need, as JSON.
"
" Usage:  AALTO_RTP=<repo>  AALTO_OUT=<file.json>
"         vim -u NONE -N -i NONE -es -S tools/dump_palette.vim
"
" Writes one JSON object with, for each variant: the palette the engine
" computed, the 16 ANSI slots, and the raw text of :AaltoExportAnsi. The
" generator reads that back and writes COLORS.md, aalto.css and
" aalto-palette.json, so the documents can never drift from the engine.

set nocompatible
set termguicolors
" The palette follows 'background' -- there is no variant option.
set background=dark
execute 'set rtp^=' . fnameescape($AALTO_RTP)
colorscheme aalto

let s:sid = 0
for s:line in split(execute('silent! scriptnames'), "\n")
  if s:line =~# 'colors/aalto\.vim$'
    let s:sid = str2nr(matchstr(s:line, '^\s*\zs\d\+'))
  endif
endfor
if s:sid == 0
  call writefile(['{"error": "no aalto script found on the runtimepath"}'], $AALTO_OUT)
  qa!
endif

let s:slot_roles = ['bg', 'error', 'string', 'warn', 'definition', 'constant', 'info',
      \ 'fg', 'comment', 'bright_error', 'bright_string', 'bright_warn',
      \ 'bright_definition', 'bright_constant', 'hint', 'fg_light']

" The full version, including the patch level -- ":version" prints
" "Included patches: 1-2148" on its second line.
let s:ver = 'Vim ' . (v:version / 100) . '.' . (v:version % 100)
for s:line in split(execute('silent! version'), "\n")
  if s:line =~# '^\s*Included patches:'
    let s:ver = 'Vim ' . (v:version / 100) . '.' . (v:version % 100)
        \ . ' (patches ' . trim(matchstr(s:line, 'Included patches:\zs.*')) . ')'
    break
  endif
endfor

let s:out = {'vim_version': v:version, 'vim_full': s:ver, 'variants': {}}

for s:variant in ['dark', 'light']
  " Reload the colorscheme for this variant. 'background' is the only switch
  " the scheme has, and the palette is computed at source time, so setting it
  " is not enough on its own -- the scheme has to be re-sourced.
  execute 'set background=' .. s:variant
  execute 'colorscheme aalto'

  " the palette the engine computed
  let s:raw = execute('echo <SNR>' . s:sid . '_BuildPalette("' . s:variant . '")')
  let s:pal = eval(join(split(s:raw, "\n"), ''))

  " the base table the engine was fed -- the hand-picked inputs.  Exported so
  " the documents quote the same table the engine reads instead of keeping a
  " copy of it that can go stale.
  let s:rawb = execute('echo <SNR>' . s:sid . '_GetBase("' . s:variant . '")')
  let s:base = eval(join(split(s:rawb, "\n"), ''))

  " the 16 ANSI slots, from the one table TTY_MODE also uses
  let s:raw2 = execute('echo <SNR>' . s:sid . '_BuildAnsiSlots(<SNR>' . s:sid . '_BuildPalette("' . s:variant . '"))')
  let s:slots = eval(join(split(s:raw2, "\n"), ''))
  let s:slot_map = {}
  for s:i in range(16)
    let s:slot_map[string(s:i)] = {'role': s:slot_roles[s:i], 'hex': s:slots[s:i]}
  endfor

  " the raw export text -- the generator parses the blocks out of it, so the
  " documents quote what the command actually prints
  AaltoExportAnsi
  let s:export = join(getline(1, '$'), "\n")
  close

  " the live highlight groups, so the generator can quote what Vim actually
  " renders (the diff surfaces are derived, not engine outputs)
  let s:live = {}
  for s:g in ['Normal', 'DiffAdd', 'DiffChange', 'DiffDelete', 'DiffText',
        \ 'Visual', 'CursorLine', 'Pmenu', 'MatchParen', 'LineNr',
        \ 'StatusLineTerm', 'Comment', 'String', 'Constant', 'Function',
        \ 'ErrorMsg', 'WarningMsg', 'MoreMsg', 'Directory', 'QuickFixLine']
    let s:live[s:g] = {
          \ 'fg': synIDattr(hlID(s:g), 'fg#', 'gui'),
          \ 'bg': synIDattr(hlID(s:g), 'bg#', 'gui'),
          \ }
  endfor

  let s:out.variants[s:variant] = {
        \ 'palette': s:pal,
        \ 'base': s:base,
        \ 'slots': s:slot_map,
        \ 'export': s:export,
        \ 'live': s:live,
        \ }
endfor

call writefile([json_encode(s:out)], $AALTO_OUT)
qa!

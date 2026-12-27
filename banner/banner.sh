#!/usr/bin/env bash
# plox-term · banner/banner.sh
# Pinta el título PLOXEM (title.txt) con el degradé verde → celeste del menú de
# arranque de WezTerm, con un "cascade reveal" tipo secuencia de arranque hacker.
# El logo (logo.txt) sale arriba solo con PLOX_BANNER_LOGO=1. En una terminal más
# angosta que el título (el celu) no pinta nada: cortado se vería roto.
# Lee los .txt: editás el arte ahí, no acá.
#
# Velocidad (sin sacrificar el arranque):
#   · anima solo si la SALIDA es una terminal (pipe/no-TTY → instantáneo).
#   · la demora entre líneas usa un FIFO + `read -t` → sin `sleep`, sin un fork
#     por línea, y SIN depender de stdin (el "ruido" de arranque del emulador
#     no la interrumpe).
# Tuneo:
#   PLOX_BANNER_ANIM=none   → sin animación (instantáneo)
#   PLOX_BANNER_DELAY=0.007 → segundos por línea (default abajo)
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
# shellcheck source=/dev/null
source "$HERE/colors.sh"

LOGO="$HERE/logo.txt"
TITLE="$HERE/title.txt"

ANIM="${PLOX_BANNER_ANIM:-cascade}"
DELAY="${PLOX_BANNER_DELAY:-0.007}"

# Animar solo si stdout es una terminal (y no se pidió apagar).
_anim=0
[[ -t 1 && "$ANIM" != "none" ]] && _anim=1

# nap sin forks: un FIFO abierto read-write y sin escritor → `read -t` espera el
# timeout y vuelve (no hay EOF porque tenemos abierta la punta de escritura).
_napfd=""
if (( _anim )); then
  _f="$(mktemp -u 2>/dev/null || true)"
  if [[ -n "$_f" ]] && mkfifo "$_f" 2>/dev/null; then
    if exec {_napfd}<>"$_f" 2>/dev/null; then rm -f "$_f" 2>/dev/null; else _napfd=""; rm -f "$_f" 2>/dev/null; fi
  fi
fi
_cleanup(){ [[ -n "$_napfd" ]] && exec {_napfd}>&- 2>/dev/null; }
trap '_cleanup' EXIT

_nap(){
  (( _anim )) || return 0
  if [[ -n "$_napfd" ]]; then
    read -t "$1" -u "$_napfd" _ 2>/dev/null || true
  else
    sleep "$1" 2>/dev/null || true
  fi
}

# print_block ARCHIVO HEX → pinta el bloque coloreado, línea por línea.
print_block(){
  local file="$1" hex="$2" line
  [[ -f "$file" ]] || return 0
  plox_fg "$hex"
  while IFS= read -r line || [[ -n "$line" ]]; do
    printf '%s\n' "$line"
    _nap "$DELAY"
  done < "$file"
  printf '%s' "$PLOX_RESET"
}

# Ancho: el renglón más largo del título + la sangría de 2.
_ancho=0
while IFS= read -r line || [[ -n "$line" ]]; do (( ${#line} > _ancho )) && _ancho=${#line}; done < "$TITLE"
_cols="$(tput cols 2>/dev/null || echo 80)"
(( _cols >= _ancho + 2 )) || exit 0

printf '\n'
if [[ "${PLOX_BANNER_LOGO:-0}" == 1 ]]; then
  print_block "$LOGO" "$PLOX_LOGO_HEX"
  printf '\n\n'               # 2 líneas en blanco entre logo y título
fi
_i=0
while IFS= read -r line || [[ -n "$line" ]]; do
  plox_fg "${PLOX_TITLE_GRADIENT[_i]:-${PLOX_TITLE_GRADIENT[-1]}}"
  printf '  %s\n' "$line"
  _nap "$DELAY"
  _i=$((_i + 1))
done < "$TITLE"
printf '%s\n' "$PLOX_RESET"

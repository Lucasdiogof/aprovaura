#!/usr/bin/env bash
# Pós-processamento de uma geração aprovada do E2: proteção facial -> alfa -> WebM alfa + MP4 claro/escuro.
# Uso: post.sh <geracao.npy> <saida_sem_extensao> [--sem-rosto] [--blink 1.2,2.6] [--cpu] [--end 77] [--ref quadro.png]
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
PY=/c/Users/lucas/tools/i2v/venv/Scripts/python.exe
src="$1"; out="$2"; shift 2
face=1; blink=""; cpu=""; end=77; ref=""
while [ $# -gt 0 ]; do case "$1" in
  --sem-rosto) face=0;; --blink) blink="$2"; shift;; --cpu) cpu="--cpu";; --end) end="$2"; shift;; --ref) ref="$2"; shift;; esac; shift; done
tmp="$(mktemp -d)"
in="$src"
if [ $face = 1 ]; then "$PY" "$here/face_lock.py" "$src" "$tmp/fl.npy" ${blink:+--blink "$blink"} ${ref:+--ref "$ref"} | tail -1; in="$tmp/fl.npy"; fi
"$PY" "$here/matte_pro.py" "$in" "$tmp/rgba" --end "$end" $cpu
bash "$here/encode.sh" "$tmp/rgba" "$out" 24
[ -n "${KEEP:-}" ] && cp -r "$tmp/rgba" "$KEEP"
rm -rf "$tmp"

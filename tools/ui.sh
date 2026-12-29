#!/bin/sh
# Runs step files side by side on hidden desktops: sh tools/ui.sh a.txt b.txt
cd "$(dirname "$0")/.." || exit 1
for f in "$@"; do pwsh -NoProfile -File tools/hidden.ps1 -StepsFile "$(cygpath -w "$f")" -Exe "${EXE:-winda.exe}" -Seconds 45 ${NATIVE:+-Native} > "$f.out" 2>&1 & done
wait
for f in "$@"; do echo "== $(basename "$f")"; cat "$f.out"; rm "$f.out"; done

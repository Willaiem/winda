#!/bin/sh
# Builds the app and captures it on a folder: sh tools/go.sh OUT.png [FOLDER]
cd "$(dirname "$0")/.." || exit 1
export PATH="$LOCALAPPDATA/Programs/Blood/bin:$PATH"
blood build winda.main --dev -o build/winda.exe || exit 1
pwsh -NoProfile -File tools/run-shot.ps1 -Out "$1" -Screen -W 1200 -H 760 -AppArgs "${2:-$(cygpath -w build/sample)}"

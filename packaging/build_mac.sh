#!/bin/bash
# Build dist/NCDLPlot.app and its zip for this Mac's CPU, then self-test it (same options as windows-build.yml).
# Needs uv: https://docs.astral.sh/uv/
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

[ -d .venv ] || uv venv --python 3.12 .venv
uv pip install --python .venv/bin/python -e '.[gui,dev]' pyinstaller

.venv/bin/pyinstaller --noconfirm --windowed --name NCDLPlot --paths . \
  --workpath "$work/build" --specpath "$work" \
  --add-data "$root/ncdlplot/presets:ncdlplot/presets" \
  --collect-submodules ncdlplot \
  --hidden-import matplotlib.backends.backend_svg --hidden-import matplotlib.backends.backend_pdf \
  --hidden-import openpyxl --hidden-import xlrd \
  --osx-bundle-identifier kr.ncdl.plot packaging/launch.py

if ! QT_QPA_PLATFORM=offscreen dist/NCDLPlot.app/Contents/MacOS/NCDLPlot \
    --selftest "$root/samples/synthetic/keithley_transfer_like.xls" "$work/selftest.png"; then
  cat "$work/selftest.png.log"
  echo "self-test failed" >&2
  exit 1
fi
cat "$work/selftest.png.log"
ditto -c -k --keepParent dist/NCDLPlot.app "dist/NCDLPlot-macos-$(uname -m).zip"
echo "built $root/dist/NCDLPlot.app"

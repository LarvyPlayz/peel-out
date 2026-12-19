#!/bin/bash
# usage: bl.sh pack [AssetName ...]
cd "$(dirname "$0")/.."
p=$1; shift
"/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --factory-startup --python-exit-code 1 -P src/art/blender/w3/$p.py -- "$@" 2>&1 | grep -E "asset\]|pack\]|sheet\]|Error|error|Traceback|File|assert" | tail -${N:-90}

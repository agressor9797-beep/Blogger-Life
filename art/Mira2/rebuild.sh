#!/bin/bash
set -eu
cd "$(dirname "$0")"
(
cd ../Mira
blender -b -t 3 --python-exit-code 1 -P prep.py
)
ln -sf ../Mira/uv.bin uv.bin
ln -sf ../Mira/ref.bin ref.bin
bash build
for view in portrait full profile back view eyes;do bash denoise "$view";done
blender -b ../Mira/base.blend -t 3 --python-exit-code 1 -P form.py
blender -b Form.blend -t 3 --python-exit-code 1 -P clean.py
blender -b -t 3 --python-exit-code 1 -P audit.py
bash denoise mobile

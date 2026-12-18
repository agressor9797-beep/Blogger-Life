#!/usr/bin/env bash
# Requires the paired captures made with comparison.py.
set -eu
dest="${1:-build/presentation}"
mkdir -p "$dest/screens"
face=/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf
header="drawtext=fontfile=$face:text='ДО   /   0.2.0':fontcolor=0xc4d1e1:fontsize=21:x=w/4-tw/2:y=18,drawtext=fontfile=$face:text='ПОСЛЕ   /   0.3.0':fontcolor=0x65f4cd:fontsize=21:x=3*w/4-tw/2:y=18"
if [[ -f build/after/0177.jpg ]]; then
 ffmpeg -y -v error -framerate 12 -i build/before/%04d.jpg -framerate 12 -i build/after/%04d.jpg \
   -filter_complex "[0:v]crop=516:540:14:0[a];[1:v]crop=516:540:14:0[b];[a][b]hstack=inputs=2,pad=iw:ih+54:0:54:color=0x101c2c,$header" \
   -c:v libx264 -preset fast -crf 15 -pix_fmt yuv420p -movflags +faststart "$dest/Comparison.mp4"
 ffmpeg -y -v error -framerate 12 -i build/after/%04d.jpg -c:v libx264 -preset fast -crf 15 -pix_fmt yuv420p -movflags +faststart "$dest/Editor.mp4"
fi
mkdir -p "$dest/screens"/{0.2.0,0.3.0,pairs}
for k in face hood side back shoe sweater hair man jacket shirt; do
 cp "build/before/$k.jpg" "$dest/screens/0.2.0/"
 cp "build/after/$k.jpg" "$dest/screens/0.3.0/"
 ffmpeg -y -v error -i "build/before/$k.jpg" -i "build/after/$k.jpg" \
  -filter_complex "[0:v]crop=682:720:22:0[a];[1:v]crop=682:720:22:0[b];[a][b]hstack=inputs=2,pad=iw:ih+54:0:54:color=0x101c2c,$header" \
  -frames:v 1 -q:v 1 "$dest/screens/pairs/$k.jpg"
done
cp "$dest/screens/pairs/side.jpg" "$dest/Braid.jpg"
cp "$dest/screens/pairs/man.jpg" "$dest/Portrait.jpg"
(cd "$dest" && zip -q -0 -r Screenshots.zip screens)

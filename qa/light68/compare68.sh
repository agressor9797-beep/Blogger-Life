set -eu
export XDG_CACHE_HOME=$PWD/cache
for n in wide1125 wide780 wide420 wide1320 close face; do
 ffmpeg -y -loglevel error -i base68/$n.png -i final68/$n.png -filter_complex "[0][1]vstack,drawtext=fontfile=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf:text='№67':fontsize=24:x=19:y=16:fontcolor=white:box=1:boxborderw=6:boxcolor=0x172433cc,drawtext=fontfile=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf:text='№68':fontsize=24:x=19:y=556:fontcolor=0xffd294:box=1:boxborderw=6:boxcolor=0x172433cc" -frames:v 1 -q:v 1 "Light68-$n.jpg"
done

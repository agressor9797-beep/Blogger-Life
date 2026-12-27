"""Private verification: compare primary PNG names against corresponding original Cycles metadata.
Creates no new pictures, does not alter shot pixels or GPU source. Pass images dir, out JSON."""
import sys,json,hashlib
from pathlib import Path
from PIL import Image,ImageStat
s=Path(sys.argv[1]);out=Path(sys.argv[2]);l=[]
for p in sorted(s.glob('[0-9][0-9]-*.png')):
 raw=s/'raw'/p.name
 if not raw.exists():continue
 with Image.open(raw) as r,Image.open(p) as q:
  q.verify()
  info=r.info
  assert p.stem==info.get('Camera','').removeprefix('Lookbook | '),(p,info.get('Camera'))
  assert info.get('Frame') and r.size==Image.open(p).size
  pack={k:info.get(k) for k in ('Frame','Camera','cycles.ViewLayer.samples','RenderTime')}
  l.append(dict(file=p.name,pixel_dimensions=r.size,sha256=hashlib.sha256(p.read_bytes()).hexdigest(),raw_cycles_sha256=hashlib.sha256(raw.read_bytes()).hexdigest(),**pack))
out.write_text(json.dumps(l,ensure_ascii=False,indent=2));print(f'{len(l)} labelled Cycles camera renders verified.')

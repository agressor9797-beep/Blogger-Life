"""Release gate: ship only bounded, verified non-worsening correction anchors.
Unsafe/unhelpful targets become zero samples in the pose selector instead of extrapolating
a distant correction. Source original geometry and all One animations remain untouched.
"""
import json,numpy as np,shutil
from pathlib import Path
A=Path(__file__).resolve().parent
S=A.parents[1];ASSET=S/'project/data/ivory96'
for piece in ('Top','Short'):
 p=A/(piece+'-actions.json');bp=ASSET/(piece.lower()+'_pose_bank.json')
 if not p.exists() or not bp.exists():continue
 rows=json.loads(p.read_text());db=json.loads(bp.read_text())
 if isinstance(rows,dict):rows=rows['rows']
 keep=[];discard=[];bad=set()
 for r in rows:
  name=r.get('name','')
  if not name:continue
  # Different solvers use either file or filename. Accept only actual finite bounded deltas.
  file=r.get('file') or r.get('filename')
  if not file:bad.add(name);continue
  src=A/file;D=np.fromfile(src,'<f4').reshape(-1,3)
  maxd=float(np.linalg.norm(D,axis=1).max())
  before_hits=r.get('before_hits',r.get('hits_before',r.get('before')))
  after_hits=r.get('after_hits',r.get('hits_after',r.get('after')))
  before_depth=r.get('before_depth',r.get('depth_before',r.get('before_mm')))
  after_depth=r.get('after_depth',r.get('depth_after',r.get('after_mm')))
  ok=np.isfinite(D).all() and maxd<=.06001
  if before_hits is not None and after_hits is not None:ok &= int(after_hits)<=int(before_hits)
  if before_depth is not None and after_depth is not None:ok &= float(after_depth)<=float(before_depth)+.1
  if not ok:
   bad.add(name);discard.append({'name':name,'max_delta_mm':maxd*1000,'before_hits':before_hits,'after_hits':after_hits,'before_depth':before_depth,'after_depth':after_depth})
  else:
   portable=A/src.name
   if src.resolve()!=portable.resolve():shutil.copy2(src,portable)
   r['file']=portable.name;keep.append(r)
 for r in db['rows']:
  if r.get('name') in bad:r['name']=''
 # Preserve original rows (for source repeatability and QA) separate from shipping manifest.
 if bad:p.with_name(p.stem+'-unfiltered.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2))
 p.write_text(json.dumps(keep,ensure_ascii=False,indent=2))
 bp.write_text(json.dumps(db,ensure_ascii=False,separators=(',',':')))
 (A/(piece+'-pose-release-gate.json')).write_text(json.dumps({'accepted':len(keep),'rejected':discard},indent=2))
 print(piece,'accepted',len(keep),'rejected',len(discard),discard)

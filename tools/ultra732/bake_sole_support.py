#!/usr/bin/env python3
"""Build a conservative support-candidate table for the ORIGINAL, ordered hulls.

The direction cube has six faces. On each cell each vertex-witness projection
difference is linear, so its minimum over the cell occurs at one of four
corners. A vertex may be excluded only if it loses to one fixed witness at ALL
corners (with a floating-point safety margin). This is not a sampled-height
approximation; the live Godot solver still evaluates the surviving vertices.
No third-party dependencies. Usage: python tools/ultra732/bake_sole_support.py
"""
from pathlib import Path
import base64, hashlib, json, struct, zlib
root = Path(__file__).resolve().parents[2] / "project" / "data"
source = json.loads((root / "sole_profiles.json").read_text())
N=8
GUARD=2.0e-6 # in metres in cube-face coordinates, before positive scale
offsets=[0]; indices=[]; shape_hash=hashlib.sha256()
def direction(face, u, v):
    axis=face//2; d=[0.,0.,0.]
    d[axis]=1. if face%2==0 else -1.
    d[(axis+1)%3]=u;d[(axis+2)%3]=v
    return d
def dot(a,b): return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
def compress(fmt,values):
    return base64.b64encode(zlib.compress(struct.pack('<'+str(len(values))+fmt,*values),9)).decode('ascii')
for shape in source:
    for side in shape:
        points=[struct.unpack('<fff',struct.pack('<fff',*p)) for p in side["flat"]]
        for p in points:shape_hash.update(struct.pack('<fff',*p))
        for face in range(6):
            for yi in range(N):
                for xi in range(N):
                    u=xi*2./N-1.;v=yi*2./N-1.;h=2./N
                    center=direction(face,u+h/2,v+h/2)
                    witness=min(points,key=lambda p:dot(center,p))
                    corners=[direction(face,u+du,v+dv) for du,dv in ((0,0),(h,0),(0,h),(h,h))]
                    for i,p in enumerate(points):
                        diff=[p[j]-witness[j] for j in range(3)]
                        if any(dot(d,diff)<=GUARD for d in corners): indices.append(i)
                    offsets.append(len(indices))
out={"n":N,"hulls_sha256":shape_hash.hexdigest(),"cells":len(offsets)-1,"references":len(indices),
     "offsets":compress("I",offsets),"indices":compress("H",indices)}
target=root/'sole_support732.json'
target.write_text(json.dumps(out,separators=(',',':'))+'\n')
print(f"{target.name}: {out['cells']} cells, {len(indices)} candidates; {target.stat().st_size} bytes")

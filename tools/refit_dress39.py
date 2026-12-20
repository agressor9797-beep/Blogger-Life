"""Re-cut #38 Court's original stitched skirt front at its lower return fold.
The measured leading thigh in the max walking preset crossed the dress front.
Smooth local drape edits preserve both shell sides, their tangent frames, UVs and weights.
"""
import scipy,sys,struct,json,base64,pathlib,numpy as np
from sculpt_atelier38 import gate,gauss,norm
def cut(p):
 x,y,z=p.T
 rise=(1.-gate(.734,.842,y))*gate(.048,.137,z)
 v=np.zeros_like(p);v[:,2]=.021*gauss(x/.075)*rise
 # Retain the lower side folds; ease only the sharp outboard corners back in.
 v[:,0]=-.0048*np.tanh(x/.03)*gate(.158,.226,abs(x))*(1.-gate(.845,.951,y))
 return p+v
def bake(src,dst):
 d=json.loads(src.read_text());raw=base64.b64decode(d['stream']);n,ni=struct.unpack_from('<II',raw);v=np.frombuffer(raw,'<f4',n*20,8).reshape(n,20).astype(float)
 p=v[:,:3].copy();q=cut(p);J=np.empty((n,3,3));eps=.00013
 for j in range(3):
  off=np.zeros(3);off[j]=eps;J[:,:,j]=(cut(p+off)-cut(p-off))/(2*eps)
 N=norm(np.linalg.solve(J.transpose(0,2,1),v[:,3:6,None])[:,:,0]);T=np.einsum('ijk,ik->ij',J,v[:,16:19])
 v[:,:3]=q;v[:,3:6]=N;v[:,16:19]=norm(T-(T*N).sum(1,keepdims=True)*N)
 assert np.linalg.det(J).min()>.7
 d['stream']=base64.b64encode(raw[:8]+v.astype('<f4').tobytes()+raw[8+n*80:]).decode()
 dst.write_text(json.dumps(d,separators=(',',':')))
 print('Court corrected vertices:',(np.linalg.norm(q-p,axis=1)>.000005).sum())
if __name__=='__main__':bake(*map(pathlib.Path,sys.argv[1:3]))

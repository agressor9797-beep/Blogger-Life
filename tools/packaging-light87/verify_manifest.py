"""Independent Android binary-XML metadata/permissions check for Android #87."""
import zipfile,sys
from android_chunks import chunks,parsepool,u,h
from pack87 import OLD,NEW,OV,NV,OL,NL,SIGN
def tags(d):
 c=chunks(d);s,_=parsepool(c[0]);out=[]
 for a in c:
  if h(a,0)!=0x102:continue
  tag=s[u(a,20)];i=16+h(a,24);sz=h(a,26);nn=h(a,28);props={}
  for p in range(i,i+sz*nn,sz):
   v=u(a,p+16);props[s[u(a,p+4)]]=s[v] if a[p+15]==3 else v
  out.append((tag,props))
 return out
with zipfile.ZipFile(sys.argv[1]) as old,zipfile.ZipFile(sys.argv[2]) as new:
 previous=tags(old.read('AndroidManifest.xml'));current=tags(new.read('AndroidManifest.xml'))
 assert len(previous)==len(current)
 for (tag,oa),(tag2,na) in zip(previous,current):
  assert tag==tag2
  want={k:(v.replace(OLD,NEW).replace(OV,NV) if isinstance(v,str) else v) for k,v in oa.items()}
  if tag=='manifest':want['versionCode']=91
  assert na==want,(tag,na,want)
  if tag in ['manifest','uses-sdk','provider','activity','uses-feature','uses-permission']: print(tag,na)
 assert not any(t.startswith('uses-permission') and x.get('name')=='android.permission.INTERNET' for t,x in current)
 s,_=parsepool(chunks(new.read('resources.arsc'))[0]);assert NL in s and OL not in s
 print('Only requested package metadata & authorities changed. No new Android permissions.')

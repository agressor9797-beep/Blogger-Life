from pathlib import Path
import re,struct,hashlib,sys
def read(p):
 assert p[:4]==b'GDPC' and struct.unpack_from('<I',p,4)[0]==3
 i=struct.unpack_from('<Q',p,32)[0]
 n=struct.unpack_from('<I',p,i)[0];i+=4;base=struct.unpack_from('<Q',p,24)[0]
 for j in range(n):
  l=struct.unpack_from('<I',p,i)[0];i+=4
  f=p[i:i+l].strip(b'\x00').decode();i+=l
  off,size,md5,flags=struct.unpack_from('<QQ16sI',p,i);i+=36
  data=p[off+base:off+base+size]
  assert not flags and hashlib.md5(data).digest()==md5,f
  yield f,data
def retired(f):
 if f.startswith(('data/batch1/','data/fitted63/','data/kit.glb','data/kitty/','data/linen/','data/hosiery/','data/pinkcozy/','data/rehearsal62/','data/lookbook/','data/stride_skin','data/studio/wardrobe91','data/one.glb','data/denim_fabric','data/cotton_jersey','data/brown_leather','data/one_tripo_node_261','data/one_tripo_node_9a6','data/one_tripo_node_dd3','data/one_tripo_model_roughness_','tests/')):return True
 if f.startswith('data/fabric_pbr/') and not f.startswith(('data/fabric_pbr/loop_knit','data/fabric_pbr/cord_rib')):return True
 if re.match(r'data/(Cloud|Contour|Court|Haze|Ivory|Jade|Jeans|Muse|Noir|Rider|Riviera|Stride|shirt|shorts|sneakers|fiber)\.',f):return True
 return f.split('.')[0] in 'hosiery atelier_textiles batch_assets batch_fabric cloth contour hem_motion jewelry kitty_dreams knit84 legacy_fit63 pink84 pinkcozy rehearsal62 satin sewn_linen stride_skin verify smoke savecheck movie portrait review views'.split()
def main():
 raw=Path(sys.argv[1]).read_bytes()
 assert hashlib.sha256(raw).hexdigest()=='09216859ca12443267c74011192b0269d91c4b76a96e120f0a6c054203c036e5'
 data=dict(read(raw))
 removed=set(k for k in data if retired(k))
 for f in list(removed):
  if f.endswith('.import'):
   for path in re.findall(rb'res://(\.godot/imported/[^"]+)',data[f]):removed.add(path.decode())
 for f in removed:data.pop(f,None)
 for p in Path('mod').rglob('*'):
  if p.is_file() and p.name not in ['project.godot','export_presets.cfg']:data[p.relative_to('mod').as_posix()]=p.read_bytes()
 assert b'0.9.55-one94' in data['project.binary']
 data['project.binary']=data['project.binary'].replace(b'0.9.55-one94',b'0.9.56-fit95')
 for f,buf in data.items():
  if f.endswith(('.gd','.gdshader','.gdshaderinc')):
   for ref in re.findall(rb'(?:preload\(|#include |extends )"res://([^"]+)',buf):
    r=ref.decode()
    if not any(r+e in data for e in ('','.import','.remap')):print("Missing",f,r)
 Path('removed.txt').write_text('\n'.join(sorted(removed)))
 Path('included.txt').write_text('\n'.join(sorted(data)))
 with open('BloggerLife.tmp','wb') as out:
  out.write(raw[:112]);index=[]
  for key,buf in sorted(data.items()):
   name=key.encode();name+=bytes(-len(name)%4)
   index.append(struct.pack('<I',len(name))+name+struct.pack('<QQ16sI',out.tell()-112,len(buf),hashlib.md5(buf).digest(),0))
   out.write(buf);out.write(bytes(-out.tell()%16))
  start=out.tell();out.write(struct.pack('<I',len(index)))
  out.writelines(index);out.seek(32);out.write(struct.pack('<Q',start))
 Path('BloggerLife.tmp').replace('BloggerLife.pck')
 assert dict(read(Path('BloggerLife.pck').read_bytes()))==data
 print(len(removed),'removed',len(data),'verified')
if __name__=='__main__':main()

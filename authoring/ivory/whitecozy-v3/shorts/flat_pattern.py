"""Generate full scale relaxed panel diagrams from the four sewn WC3 panels.
Neutral graphic pattern, no body geometry in SVG. Final runtime mesh unchanged.
"""
import bpy,numpy as np, pathlib,math,html,os
from collections import defaultdict
from xml.sax.saxutils import escape
root=pathlib.Path.cwd()/'whitecozy-v3/shorts';src=root/'Shorts-Pattern-and-Cloth.blend';bpy.ops.wm.open_mainfile(filepath=str(src));sc=bpy.context.scene
o=next(ob for ob in sc.objects if 'four-panel' in ob.name);mesh=o.data;uv=mesh.uv_layers.active;idslo=defaultdict(list)
for face in mesh.polygons:
 v=np.array([uv.data[k].uv[:] for k in face.loop_indices]).mean(0);key=(int(v[0]>.5),int(v[1]>.5));idslo[key].append(face.index)
out=[];draft=bpy.data.collections.new('PATTERNS | 1:1 flat drafting');sc.collection.children.link(draft)
for (fb,lr),inds in sorted(idslo.items()):
 faces=[mesh.polygons[i].vertices[:] for i in inds];allv=sorted({n for f in faces for n in f});imap={i:j for j,i in enumerate(allv)};vs=np.array([mesh.vertices[i].co[:] for i in allv]);fs=[tuple(imap[i] for i in f) for f in faces]
 me=bpy.data.meshes.new('LSCM');me.from_pydata(vs,[],fs);me.update();ob=bpy.data.objects.new(('BACK' if fb else 'FRONT')+(' Left' if lr else ' Right'),me);draft.objects.link(ob)
 bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob;bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.unwrap(method='ANGLE_BASED',margin=.015,correct_aspect=False);bpy.ops.object.mode_set(mode='OBJECT')
 uv2=me.uv_layers.active;co=np.zeros((len(vs),2));counts=np.zeros(len(vs));edges=defaultdict(int)
 for f in me.polygons:
  for li in f.loop_indices:
   i=me.loops[li].vertex_index;co[i]+=np.array(uv2.data[li].uv);counts[i]+=1
  for a,b in f.edge_keys:edges[tuple(sorted([a,b]))]+=1
 co/=counts[:,None];ee=np.array(list(edges));dl=np.linalg.norm(vs[ee[:,1]]-vs[ee[:,0]],axis=1);du=np.linalg.norm(co[ee[:,1]]-co[ee[:,0]],axis=1);scale=np.dot(dl,du)/np.dot(du,du);co*=scale
 up=co[vs[:,2]>1.025].mean(0)-co[vs[:,2]<.720].mean(0);up/=np.linalg.norm(up);right=np.array([up[1],-up[0]]);co=co@np.column_stack([right,up]);co-=co.min(0);wid,ht=co.max(0)
 for v,p in zip(me.vertices,co):v.co=(p[0],0,p[1])
 # Reuse actual edge loop as cut line, no additional seam-allowance outline unless manufactured.
 edge={e for e,c in edges.items() if c==1};neighbors=defaultdict(set)
 for a,b in edge:neighbors[a].add(b);neighbors[b].add(a)
 paths=[]
 while edge:
  a,b=edge.pop();path=[a,b];j=b
  while len(path)<len(neighbors)*2:
   g=next((k for k in neighbors[j] if tuple(sorted((j,k))) in edge),None)
   if g is None:break
   edge.remove(tuple(sorted((j,g))));path.append(g);j=g
  paths.append(path)
 print('flat',ob.name,'width/height mm',np.round([wid*1000,ht*1000],1),'edge rms %',round(np.sqrt(np.mean(((du*scale-dl)/(1e-8+dl))**2))*100,2))
 ob['purpose']='Full-scale relaxed panel study; seam allowances not included.';ob['construction']='Angle-based flatten of seam-bounded quad pattern with true edge-length scaling';ob.location=((fb+.25)*.37,1.4+lr*.2,1.4-lr*.4);ob.hide_render=True
 row={'name':ob.name,'p':co*1000,'hw':(wid*1000,ht*1000),'paths':paths}
 out.append(row)
bpy.ops.object.select_all(action='DESELECT');draft.hide_render=True;draft.hide_viewport=True;bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=str(src),compress=True)
w=sum(r['hw'][0]+35 for r in out)+30;h=max(r['hw'][1] for r in out)+65
svg=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{w:.2f}mm" height="{h:.2f}mm" viewBox="0 0 {w:.2f} {h:.2f}">','<rect width="100%" height="100%" fill="white"/>','<g font-family="DejaVu Sans,sans-serif" fill="#192c40">','<text x="12" y="13" font-size="5">WHITE COZY III  /  CYCLING SHORTS  /  ONE 95</text>','<text x="12" y="22" font-size="3.2">Relaxed panel study • full scale • seam allowances not included • reference drawing for the 3D asset</text>']
x=15
for r in out:
 p=r['p'];ww,hh=r['hw'];vc=np.array([x,h-20]);pp=vc+p*np.array([1,-1]);svg+=['<g stroke="#223646" stroke-width=".58" fill="#edf1f2">']
 for path in r['paths']:
  pathd='M '+' L '.join(f'{pp[i,0]:.2f} {pp[i,1]:.2f}' for i in path)+' Z';svg+=[f'<path d="{pathd}"/>']
 svg+=['</g>'];xx=x+ww*.5;zz=h-20-hh*.48
 svg +=[f'<path d="M {xx:.2f},{zz+26:.2f} v -50 l -2,4 m 2,-4 l 2,4" fill="none" stroke="#69808d" stroke-width=".6"/>',f'<text x="{xx:.2f}" y="{zz+34:.2f}" font-size="3.4" text-anchor="middle">{escape(r["name"])} • GRAIN</text>',f'<text x="{x:.2f}" y="{h-7:.2f}" font-size="3.2">{escape(r["name"])}   /   {ww:.0f} × {hh:.0f} mm</text>']
 x+=ww+35
svg+=['</g></svg>'];(root/'Four-panel-cutting-diagram.svg').write_text('\n'.join(svg))

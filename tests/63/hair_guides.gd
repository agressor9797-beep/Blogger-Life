extends SceneTree
# Exercise real 90 Hz hair physics through an identical (20°) yaw impulse.
func _initialize():call_deferred("go")
func go():
 var st=load("res://studio.tscn").instantiate();root.add_child(st)
 st.set_process(false)
 var out={}
 for i in 5:
  st.state.hair=i;st.apply();st.hair_motion.ready=false
  for k in 18:st.hair_motion.update(st.rig,-.40+.40*smoothstep(0.,18.,k),1./60.)
  var rows=[]
  for p in st.hair_motion.shifts:rows.append([p.x,p.y,p.z])
  out[st.styles.MODELS[i]]=rows
 var path=OS.get_environment("ONE_GUIDE_REPORT")
 if path.is_empty():quit(2);return
 var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(out));f.close()
 st.free();quit()

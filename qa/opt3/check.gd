extends SceneTree
const Life=preload("res://career/life.gd")
func _initialize():run.call_deferred()
func run():
 var l=Life.new()
 l.save_path="user://qa_opt2_"+str(Time.get_ticks_usec())
 var opt="background_autosave" in l
 l.s.profile={"created":true}
 var times=[]
 for k in 800:
  l.s.career["sample"+str(k)]={"name":"Test","views":k,"day":12}
 if opt:l.background_autosave=true
 for n in 64:
  var t=Time.get_ticks_usec()
  l.tick(12.1)
  times.append(Time.get_ticks_usec()-t)
  if opt:l.finish_autosave()
  if l._revision!=n+1:
   print("FAIL ",l.last_error);quit(1);return
 times.sort()
 print("checkpoint us p50 ",times[32]," p95 ",times[60]," max ",times[-1]," bytes ",l._pack_snapshot(1).size())
 if not opt:quit();return
 l.tick(12.1)
 l.s.cash=777
 l.s.career.sample0.name="After"
 l.finish_autosave()
 var other=Life.new()
 other.save_path=l.save_path
 if not other.load_game() or other.s.cash==777 or other.s.career.sample0.name=="After":quit(2);return
 l.tick(12.1)
 l.s.cash=888
 if not l.save_game() or not other.load_game() or other.s.cash!=888 or other._revision!=67:quit(3);return
 l.save_path="user://missing/sub/save"
 l.tick(12.1)
 l.finish_autosave()
 if l._revision!=67 or l._retry_after_seconds<=0:quit(4);return
 print("PASS snapshot, explicit save, reload, failed write")
 var a=load("res://audio/ambience.gd").new()
 root.add_child(a)
 for i in 200:
  a._warm_step()
  if a.memory.size()==13:break
  await process_frame
 print("room clips ",a.memory.size())
 if a.memory.size()!=13:quit(5);return
 a.queue_free()
 var d=load("res://audio/director.gd").new()
 root.add_child(d)
 d.setup(null)
 d.set_process(false)
 d.context="day"
 d.previous_track.day="day_01"
 d._prime_next()
 for i in 200:
  d._poll_song()
  if d.queued_song:break
  await process_frame
 if not d.queued_song:quit(6);return
 print("preloaded ",d.queued_song.resource_path)
 var next_song=d.queued_song
 d._switch_music()
 if d.music[d.focus].stream!=next_song:quit(7);return
 print("PASS music rollover")
 next_song=null
 d.shutdown()
 await create_timer(.35).timeout
 d.queue_free()
 await process_frame
 quit()

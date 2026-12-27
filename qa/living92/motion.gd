extends SceneTree
var failures:=0
var checks:=0

func check(ok:bool,label:String):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)

func _initialize():run.call_deferred()

func run():
 var w=preload("res://studio.tscn").instantiate()
 root.add_child(w)
 w.set_process(false)
 w.pivot.visible=true
 w.angle=0.
 w.spin=0.
 w.target=.52
 w.aim=1.51
 var face=w.expression
 face.rng.seed=64
 face.blink_wait=2.1
 for i in 45:w.animate(1./30.)
 var neutral:Vector2=w.head_focus
 var before:Vector2=face.gaze
 face.attend(Vector2(.9,-.6))
 w.animate(1./30.)
 print("first frame ",before," -> ",face.gaze," head ",neutral," -> ",w.head_focus)
 var eye_progress=(face.gaze.x-before.x)/(face.touch_target.x-before.x)
 var head_progress=(w.head_focus.x-neutral.x)/(face.touch_target.x*.032-neutral.x)
 check(eye_progress>.5 and head_progress>0. and head_progress<.2,"eye leads head")
 for i in 22:w.animate(1./30.)
 check(face.gaze.x>3.9 and face.gaze.y<-.9 and w.head_focus.x>.1,"gaze and head track")
 check(face.weights.x>.5 and face.acknowledgment>.7,"responsive smile")
 for i in 65:w.animate(1./30.)
 check(face.touch_left==0. and face.weights.x<.025 and face.acknowledgment<.01,"reaction ends")
 face.attend(Vector2.ONE)
 face.update(.033,0.,0.,0.,1.,-1.)
 check(face.touch_left==0.,"walking takes precedence")
 face.attend(Vector2.ONE)
 face.update(.033,1.,1.)
 check(face.touch_left==0.,"phone takes precedence")
 for fps in [24,30,60]:
  var dt:=1./float(fps)
  var low:=1.
  var high:=-1.
  var previous:=0.
  var speed:=0.
  var eye_peak:=0.
  var worst_blink:=1.
  var blinks:=0
  var living=preload("res://living.gd").new()
  var exp92=preload("res://expression.gd").new()
  exp92.material=face.material
  exp92.rng.seed=64
  exp92.blink_wait=1.5
  var body_peak:=0.
  var last:=Vector2.ZERO
  var step:=0.
  for i in range(fps*60):
   var t:=i*dt
   living.update(t,dt,true)
   var breath:float=living.breathe(t,dt)
   body_peak=maxf(body_peak,absf(breath))
   var current:float=living.shift
   low=minf(low,current)
   high=maxf(high,current)
   if i>0:speed=maxf(speed,absf(current-previous)*fps)
   previous=current
   exp92.update(dt,living.attention,living.smile,living.tidy,0.,0.,false)
   if exp92.closure>0.:eye_peak=maxf(eye_peak,exp92.closure)
   elif eye_peak>0.:
    worst_blink=minf(worst_blink,eye_peak)
    blinks+=1
    eye_peak=0.
   step=maxf(step,last.distance_to(exp92.gaze))
   last=exp92.gaze
  check(low<-.65 and high>.65 and speed<2.1,"continuous transfer")
  check(body_peak>.9 and body_peak<=1.,"breathing bounds")
  check(blinks>=9 and worst_blink>.94,"eyelids close")
  check(step<5.,"gaze continuity")
  print("fps ",fps," shift ",low," to ",high," max/s ",speed," blinks ",blinks," min closure ",worst_blink," gaze step ",step)
 w.queue_free()
 await process_frame
 print("LIVING92_MOTION checks=",checks," failures=",failures)
 quit(int(failures>0))

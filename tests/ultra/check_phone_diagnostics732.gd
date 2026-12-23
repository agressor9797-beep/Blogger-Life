extends SceneTree
# Fast control-path QA; no Android timing fabricated, no imported assets required.
const Runner = preload("res://diagnostics50.gd")
const Policy = preload("res://adaptive_scale521.gd")
class RequestSpy extends "res://diagnostics50.gd":
	var requests:Array
	func start(plan:Array,_options:Dictionary={}) -> bool:
		requests=plan.duplicate(true)
		return true
class Roam extends Node:
	var graphics_menu
class Quality extends Node:
	var ultra:=false
	func has_ultra_quality()->bool: return ultra
var failures:=PackedStringArray()
var checks:=0
func verify(b:bool,label:String)->void:
	checks+=1
	if not b: failures.append(label)
func _initialize()->void:
	var r:=RequestSpy.new()
	var rm:=Roam.new()
	var q:=Quality.new()
	rm.graphics_menu=q; r.roam=rm
	for ultra:bool in [false,true]:
		q.ultra=ultra
		for adaptive:bool in [false,true]:
			r.benchmark_governor(adaptive)
			var row:Dictionary=r.requests[0]
			var seed:=.85 if ultra and adaptive else .50
			var key:="adaptive" if adaptive else "fixed"
			verify(row.scale==seed,"entry seed "+str([ultra,adaptive]))
			verify(row.mode==0 and row.clean_scale==key,"actual room and clean mode")
			verify(Runner._valid_clean_seed(key,row.scale,ultra),"entry accepted by runner")
			verify(row.capture_profile=="frame_clock" and row.sample_pss==false,"low overhead")
			var c:Dictionary=Runner._clean_protocol(adaptive,ultra,row.scale)
			verify(c.allowed_scales==((Policy.ULTRA_TIERS if ultra else Policy.TIERS) if adaptive else [.50]),"actual ladder")
			verify(c.adaptive_policy==(("gameplay_ultra732" if ultra else "gameplay_521") if adaptive else null),"named applied policy")
			verify(c.initial_scale==seed and (c.adaptive_policy==null)==(not adaptive),"protocol")
			verify(c.cap==30 and not c.pss and not c.render_counters and not c.game_hud and not c.diagnostic_hud,"capture contract")
			if adaptive:
				var p:=Policy.new();p.reset(seed,0,ultra)
				verify(p.scale_value()==seed,"same actual governor initial tier")
	verify(Runner._valid_clean_seed("adaptive",.50,true),"legacy Ultra starts at 50 accepted")
	verify(not Runner._valid_clean_seed("fixed",.85,true),"fixed must remain 50")
	verify(not Runner._valid_clean_seed("adaptive",.85,false),"legacy governor cannot claim 85")
	verify(not Runner._valid_clean_seed("invalid",.50,true),"reject unknown")
	verify(Runner.BUILD is int and Runner.BUILD==73 and Runner.BUILD_REVISION=="73.2","mark correct branch and revision")
	print("ULTRA_732_PHONE_POLICY checks=",checks," failures=",failures)
	r.free();rm.free();q.free()
	quit(int(not failures.is_empty()))

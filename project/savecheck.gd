extends SceneTree
func _initialize():call_deferred("test")
func test():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 await process_frame
 assert(scene.state.vest==0 and scene.state.denims==0 and scene.state.foot==0 and !scene.state.belt and !scene.state.rider)
 scene.panel.campus()
 scene.panel.choose("linen",6)
 assert(scene.panel.persist())
 scene.queue_free()
 await process_frame
 scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 await process_frame
 assert(scene.parts.Haze.visible and scene.parts.Muse.visible and scene.parts.Stride.visible and scene.state.linen==6)
 print("PASS start and saved look")
 quit()

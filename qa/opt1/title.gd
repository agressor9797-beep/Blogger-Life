extends SceneTree
func _initialize():
 run.call_deferred()
func sample_view(tag):
 for i in 6:await RenderingServer.frame_post_draw
 var calls=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 print(tag," disabled=",root.disable_3d," calls=",calls)
 root.get_texture().get_image().save_png(OS.get_environment("CAPTURE") + tag + ".png")
func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 for i in 5:await process_frame
 var a=w.career_game.audio_session
 await sample_view("title")
 a.title.play_requested.emit()
 await sample_view("editor")
 a.show_title()
 await sample_view("again")
 w.queue_free()
 for i in 5:await process_frame
 print("cleanup disabled=",root.disable_3d)
 quit(int(root.disable_3d))

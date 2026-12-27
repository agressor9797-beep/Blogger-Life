extends SceneTree
func _initialize():
 run.call_deferred()

func photo(label,steps=6):
 for i in steps:await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 print(label," ",img.save_png(OS.get_environment("D")+"/"+label+".png"))
func run():
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 while not is_instance_valid(current_scene) or current_scene.scene_file_path!="res://studio.tscn":
  await process_frame
 var w=current_scene
 for i in 4:await process_frame
 var game=w.career_game
 game.audio_session.title._button.pressed.emit()
 w.panel.navigate(4)
 await photo("style",6)
 w.panel.choose("aster_color",1)
 game.confirm_creation()
 await process_frame
 game.start_dialog.find_child("SandboxMode",true,false).pressed.emit()
 game.start_dialog.confirmed.emit()
 for i in 6:await physics_frame
 game.closet.open_closet()
 game.closet.dyes[2].pressed.emit()
 await photo("closet",12)
 game.closet.close_closet(true)
 game.phone.open_app("clothes")
 await photo("shop",8)
 game.phone._start_fitting63("aster","clothes")
 await photo("fit",5)
 game.phone.close_phone()
 quit()

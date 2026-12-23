extends SceneTree
# Exercise the actual boot scene (incl. background threaded resource load).
var started:int
func _initialize():
 started=Time.get_ticks_msec()
 change_scene_to_file.call_deferred(ProjectSettings.get_setting("application/run/main_scene"))
func _process(_dt):
 if current_scene and current_scene.scene_file_path=="res://studio.tscn":
  if is_instance_valid(current_scene.rig) and is_instance_valid(current_scene.career_game):
   print("MAIN_BOOT_OK studio.tscn rig_bones=",current_scene.rig.get_bone_count())
   quit(0)
 if Time.get_ticks_msec()-started>45000:
  push_error("Title never reached real studio scene");quit(2)
 return false

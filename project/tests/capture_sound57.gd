extends SceneTree
# For a clean user profile. MovieWriter renders both the real video and the Master bus.
const FPS:=16
var stage
var game
var session
var out:=""
func _initialize():
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("out="):out=arg.substr(4)
 call_deferred("_capture")

func hold(seconds:float, png:String=""):
 for i in maxi(1,roundi(seconds*FPS)):
  await process_frame
 if not png.is_empty() and not out.is_empty():
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(out+"/"+png+".png")

func _capture():
 stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 game=stage.career_game
 session=game.audio_session
 if not is_instance_valid(session):
  push_error("Sound session missing.");quit(1);return
 await hold(2.4,"01-Главное-меню")
 session.title.play_requested.emit()
 await hold(2.0,"02-Редактор")
 game.confirm_creation()
 game._select_start_mode("sandbox")
 await hold(.4)
 game.start_dialog.confirmed.emit()
 await hold(2.5,"03-Квартира")
 game.roam.hud.stick=Vector2(0.,-.67)
 await hold(1.3)
 game.roam.hud.stick=Vector2.ZERO
 await hold(.25)
 session.open_menu()
 await hold(1.4,"04-Пауза")
 session.menu.present("world","audio")
 await hold(1.8,"05-Настройки-звука")
 session.resume()
 await hold(.35)
 game.roam.body.position=Vector3(.17,0,-.96)
 await hold(.45)
 game.roam.hud.interact.emit()
 await hold(2.5,"06-Компьютер")
 game.pc.close_panel()
 await hold(.6)
 game.roam.body.position=Vector3(2.93,0,-.97)
 await hold(.5)
 game.roam.hud.interact.emit()
 await hold(.9,"07-Холодильник")
 game.close_sheet()
 game.life.advance_minutes(maxi(0,1320-int(game.life.s.minute)))
 await hold(3.2,"08-Ночь")
 print("SOUND57_CAPTURE_OK")
 quit()

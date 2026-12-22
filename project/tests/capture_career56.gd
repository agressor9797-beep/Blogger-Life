extends SceneTree
# Reproducible Godot captures of the actual studio.tscn and shipped career screens.
# Run with a fresh XDG_DATA_HOME and --fixed-fps 20 on a graphical display.
var out:=""
var frame:=0
var stage
var game
func _initialize():
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("out="):out=arg.substr(4)
 if out.is_empty():quit(2);return
 call_deferred("_capture")

func save_image(path:String):
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if img==null or img.save_png(path)!=OK:
  push_error("Could not save frame "+path)

func hold(count:int,title:String=""):
 for i in count:
  await process_frame
  await save_image("%s/frames/%04d.png"%[out,frame])
  if i==count-2 and not title.is_empty():await save_image(out+"/"+title+".png")
  frame+=1

func _capture():
 DirAccess.make_dir_recursive_absolute(out+"/frames")
 stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 game=stage.career_game
 game.life.save_path="user://showcase56"
 await hold(14,"01-Редактор")
 game.confirm_creation()
 game._select_start_mode("sandbox")
 await hold(10)
 game.start_dialog.confirmed.emit()
 await hold(21,"02-Квартира")
 game.roam.hud.open_phone.emit()
 await hold(14,"03-Смартфон")
 game.phone.open_app("food")
 await hold(18,"04-Доставка")
 game.phone._adjust_cart("oats",1)
 game.phone._show("cart")
 await hold(12,"05-Корзина")
 game.life.order_food({"oats":1})
 game.phone.close_phone()
 await hold(7)
 game.roam.body.position=Vector3(.17,0,-.96)
 await hold(7)
 if game.nearby!="desk":push_error("Fixture not reachable for capture: "+game.nearby);quit(3);return
 game.roam.hud.interact.emit()
 await hold(17,"06-Компьютер")
 game.channel.create_channel("Будни One")
 var topics:Array=game.channel.topics()
 var topic:Dictionary=topics[4]
 var ideas:Array=game.channel.ideas(topic.id)
 game.channel.start_video(topic.id,ideas[0].id)
 game.pc.open_page("create")
 await hold(16,"07-Производство")
 for kind in ["prepare","record","edit"]:
  game.channel.start_stage(kind)
  if game.life.is_busy():game.life.advance_minutes(int(game.life.activity().end)-int(game.life.s.minute))
 game.channel.publish("Первый день в Ателье",game.channel.covers()[0].id)
 game.life.advance_minutes(110)
 game.pc.open_page("stats")
 await hold(20,"08-Статистика")
 game.pc.close_panel()
 await hold(13)
 game.roam.body.position=Vector3(2.93,0,-.97)
 await hold(7)
 if game.nearby!="fridge":push_error("Fridge not reachable for capture: "+game.nearby);quit(4);return
 game.roam.hud.interact.emit()
 await hold(15,"09-Холодильник")
 game._begin_meal("oats")
 await hold(38,"10-Прием-пищи")
 game.life.advance_minutes(maxi(0,1115-int(game.life.s.minute)))
 await hold(17,"11-Закат")
 game.life.save_game()
 print("CAREER56_RENDER frames=",frame)
 quit()

extends SceneTree
func _initialize():
 var life=load("res://career/life.gd").new()
 life.save_path="user://qa_rust85_migration"
 var mode=OS.get_cmdline_user_args()[0]
 if mode=="create":
  if not life.create_profile63("sandbox",{"name":"QA85","hair":1},{"wear":{},"owned":[]}):quit(1);return
  life.tick(8.5)
  if not life.save_game():quit(2);return
 else:
  if not life.load_game() or life.s.profile.appearance.name!="QA85" or life.s.minute!=488:quit(3);return
  if mode=="upgrade":
   if not ClassDB.class_exists("Motion85") or not life.credit(23,"QA",false) or not life.save_game():quit(4);return
  if life.s.cash!=100023:quit(5);return
 print("PASS ",mode," ",life.save_path," cash ",life.s.cash," minute ",life.s.minute)
 quit()

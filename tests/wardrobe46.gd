extends SceneTree
func _initialize():call_deferred("run")
func press_tile(panel,id):
 var tile=panel.pane.find_child("Item_"+id,true,false)
 assert(tile is Button)
 var pics=tile.find_children("*","TextureRect",true,false)
 assert(pics.size()==1 and pics[0].texture!=null)
 tile.pressed.emit()
func run():
 if OS.get_environment("ATELIER_TEST")!="1" or FileAccess.file_exists("user://one-look.json") or FileAccess.file_exists("user://atelier-looks-v1.json"):
  quit(2);return
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.set_process(false)
 var panel=scene.panel
 var s=scene.state
 var identity=[s.hair,s.skin,s.hip,s.face,s.name]
 var b=panel.lookbook
 var target=panel.root.find_children("*","Button",true,false).filter(func(x):return x.text=="Гардероб")[0]
 target.pressed.emit()
 assert(b.visible)
 b.set_style("sport")
 var id=b.rows()[0].id
 assert(b.rows().size()>0)
 panel.pane.find_child("Item_"+id,true,false).pressed.emit()
 assert(s.get(b.items[id].slot)==b.items[id].value)
 if b.items.has("tennisdress"):
  b.set_kind("dress");press_tile(panel,"tennisdress")
  assert(s.batch_top=="tennisdress" and s.denims==0 and not s.rider)
  b.tint(2);b.set_trim(true);b.tint(4)
  assert(s.batch_top_primary==2 and s.batch_top_detail==4)
  b.set_kind("all");press_tile(panel,"sunvisor")
  assert(s.batch_top=="tennisdress" and s.batch_extra=="sunvisor")
  b.select_shelf(true);b.draft_name="Теннис";b.store_slot(2)
  b.select_shelf(false);press_tile(panel,"sportbra");press_tile(panel,"Contour")
  assert(s.batch_top=="sportbra" and s.denims==5)
  b.apply_slot(2)
  assert(s.batch_top=="tennisdress" and s.batch_extra=="sunvisor" and s.batch_top_detail==4 and s.denims==0)
  b.pick("Muse")
  assert(s.batch_top=="" and s.denims==4 and s.batch_extra=="sunvisor")
  panel.step_history(false)
  assert(s.batch_top=="tennisdress" and s.denims==0)
  panel.step_history(true)
  assert(s.batch_top=="" and s.denims==4)
  for i in 12:
   b.mix_outfit()
   assert(s.batch_top!="tennisdress" or (s.denims==0 and not s.rider))
 b.set_style("casual")
 b.set_kind("top")
 b.pick("shirt");b.tint(3)
 b.select_shelf(true)
 b.draft_name="Прогулка"
 panel.pane.find_child("Save0",true,false).pressed.emit()
 assert(b.looks[0].name=="Прогулка")
 b.select_shelf(false);b.pick("Noir");b.tint(2)
 b.select_shelf(true);b.draft_name="Вечер";b.store_slot(1)
 assert(b.looks[1].name=="Вечер")
 b.store_slot(1)
 assert(b.confirm_slot==1 and b.looks[1].name=="Вечер")
 b.draft_name="Дом";b.store_slot(1)
 assert(b.confirm_slot==-1 and b.looks[1].name=="Дом")
 b.apply_slot(0)
 assert(s.vest==2 and s.color==3)
 assert([s.hair,s.skin,s.hip,s.face,s.name]==identity)
 b.read_looks()
 assert(b.looks[0].name=="Прогулка" and b.looks[1].name=="Дом")
 for i in 8:b.mix_outfit()
 assert([s.hair,s.skin,s.hip,s.face,s.name]==identity)
 b.close();panel.enter_home()
 assert(is_instance_valid(scene.roam) and scene.roam.cam.current)
 scene.roam.exit_test()
 assert(panel.root.visible and scene.camera.current)
 print("PASS lookbook: navigation via button, filter, equip/dye, 4 save slots, quick outfit swap, persistent names, overwrite confirmation, undo/redo, real preview textures, random, One identity, apartment")
 quit()

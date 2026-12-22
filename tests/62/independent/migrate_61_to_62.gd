extends SceneTree
var w;var g;var l
func _initialize():run.call_deferred()
func waitf(n):for i in n:await process_frame
# JSON fixtures reimport integral number fields as floats; compare by numeric value.
func same_fields(a:Dictionary,b:Dictionary)->bool:
 if a.size()!=b.size():return false
 for k in a:
  if not b.has(k) or a[k]!=b[k]:return false
 return true
func check(ok,msg):
 print('QA62_MIG ',('PASS ' if ok else 'FAIL ')+msg)
 if not ok:bad+=1
var bad:=0
func run():
 w=load("res://studio.tscn").instantiate();root.add_child(w);await waitf(7);g=w.career_game;l=g.life;l.real_seconds_per_game_hour=1.0e8
 var fpath=OS.get_environment('ATELIER_QA62_PROOF').path_join('61_profile.json')
 if OS.get_environment('QA62_SEED_61')=='1':
  check(not g.is_created(),'fixture fresh')
  g.audio_session.title.play_requested.emit();await waitf(7);g.confirm_creation();await waitf(5)
  if g.has_method("_select_start_mode"):g.call("_select_start_mode","sandbox")
  g.start_dialog.confirmed.emit();await waitf(5);check(g.is_created(),'native 61 character created')
  l.credit(10325,'Стартовые средства теста',false)
  for q in g.shop_clothes():
   if not q.owned:
    check(g.buy_clothes(q.id).ok,'bought existing legacy SKU');break
  check(l.save_game(),'saved by 61')
  var f=FileAccess.open(fpath,FileAccess.WRITE);f.store_string(JSON.stringify({'balance':l.s.cash,'owned':l.s.wardrobe.owned,'wear':l.s.wardrobe.wear,'appearance':l.s.profile.appearance,'portable':l.export_portable_save().text}))
 else:
  var s=JSON.parse_string(FileAccess.get_file_as_string(fpath))
  print('MIGCOMPARE ', l.s.cash,' vs ',s.balance,'; owned equality=', l.s.wardrobe.owned==s.owned,' actual vs expected key difference: ',l.s.wardrobe.wear.keys().filter(func(k):return not s.wear.has(k) or s.wear[k]!=l.s.wardrobe.wear[k]),'; appearance: ', l.s.profile.appearance.keys().filter(func(k):return not s.appearance.has(k) or s.appearance[k]!=l.s.profile.appearance[k]))
  check(g.is_created(),'real previous on-disk character loaded without conversion')
  check(l.s.cash==s.balance and l.s.wardrobe.owned==s.owned and same_fields(l.s.wardrobe.wear,s.wear),'money/entitlements/equipped preserved exactly')
  check(same_fields(l.s.profile.appearance,s.appearance),'all original creator sliders and options preserved')
  check('rehearsal62' not in l.s.wardrobe.owned and not l.s.wardrobe.wear.get('rehearsal62',false),'previous save not gifted new set')
  var q=[0,0];for c in g.shop_clothes():
   if c.name=='После репетиции':q[0]+=1;q[1]=c.price
  check(q==[1,7500],'new catalog entry exactly once')
  var srv=l.get_script().new();srv.save_path='user://qa62-61-portable'
  check(srv.import_portable_save(s.portable,true).ok and srv.load_game() and srv.s.cash==s.balance and srv.s.wardrobe.owned==s.owned and same_fields(srv.s.wardrobe.wear,s.wear),'portable cross-version migrate maintains all owned garments and wear')
 print('QA62_MIG_SUMMARY failures=',bad)
 if is_instance_valid(g.audio_session):g.audio_session.director.shutdown()
 w.queue_free();w=null;await waitf(12);quit(bad)

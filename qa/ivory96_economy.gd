extends SceneTree
# Pure life-layer cases, including interrupted/dead storage. No runtime asset dependency.
const Life=preload("res://career/life.gd")
const Migration=preload("res://career/wardrobe_migration61.gd")
var count=0
var failed=0
func _initialize():run.call_deferred()
func check(ok,label):
 count+=1
 if ok:print("PASS ",label)
 else:failed+=1;printerr("FAIL ",label)
func run():
 var life=Life.new()
 life.save_path="user://ivory-lifetest"
 check(not life.buy_clothes("ivory"),"no purchase before profile")
 check(life.create_profile63("sandbox",{"name":"qa","aster_color":2,"outfit":"ivory"},{"owned":["aster","ivory"],"wear":{"aster_color":2,"outfit":"ivory"}}),"forged draft fixture")
 check(life.s.wardrobe.owned==["aster"] and life.s.wardrobe.wear.outfit=="aster" and not life.owns_clothes("ivory"),"new career cannot start in free Ivory")
 var s=life.s.duplicate(true);s.wardrobe.wear.outfit="ivory";Migration.clean_state(s)
 check(s.wardrobe.wear.outfit=="aster","migration normalizes invalid worn Ivory without entitlement")
 life.s.cash=4999;var b=life.s.duplicate(true)
 check(not life.buy_clothes("ivory") and b==life.s,"4999 purchase failure atomic")
 life.s.cash=5000;b=life.s.duplicate(true)
 var path=life.save_path;life.save_path="user://missing-parent-qa/path/ivory-denied"
 check(not life.buy_clothes("ivory"),"storage failure rejects purchase")
 check(life.s==b,"failed commit restores inventory, ledger, balance, notices")
 life.save_path=path
 check(life.buy_clothes("ivory") and life.s.cash==0 and life.s.ledger.back().amount==-5000 and life.s.wardrobe.owned==["aster","ivory"],"exact 5000 payment commits")
 b=life.s.duplicate(true)
 check(not life.buy_clothes("ivory") and life.s==b,"dup payment no mutation")
 check(not life.buy_clothes("aster") and not life.buy_clothes("fake") and life.s==b,"free or unknown ids no mutation")
 var reload=Life.new();reload.save_path=path
 check(reload.load_game() and reload.s==life.s,"durable payment data roundtrip")
 life.s.wardrobe.wear.outfit="ivory";life.save_game()
 var port=life.export_portable_save()
 check(port.ok,"paid outfit portable export")
 if port.ok:
  reload.save_path="user://ivory-lifetest-port"
  check(reload.import_portable_save(port.text,true).ok,"portable import")
  var checkup=Life.new();checkup.save_path=reload.save_path
  check(checkup.load_game() and checkup.s.wardrobe.wear.outfit=="ivory" and checkup.owns_clothes("ivory"),"portable round-trip outfit")
 print("IVORY96_ECONOMY checks=",count," failures=",failed)
 quit(int(failed>0))

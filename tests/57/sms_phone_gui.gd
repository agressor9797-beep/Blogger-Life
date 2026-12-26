extends SceneTree
## Real simulated screen touches from the apartment phone through the entire
## local SMS surface. Requires a disposable Godot 4.5.1 profile.
var studio
var game
var phone
var life
var errors:PackedStringArray=[]
var evidence:=""
var checks:=0

func _initialize() -> void:run.call_deferred()
func expect(ok:bool,what:String) -> void:
	checks+=1
	if not ok:errors.append(what)
func frames(ticks:=5) -> void:
	for i in ticks:await process_frame
func by_name(host:Node,id:String) -> Node:
	return host.find_child(id,true,false)
func by_caption(host:Node,caption:String) -> Button:
	for node in host.find_children("*","Button",true,false):
		var b:Button=node
		if b.is_visible_in_tree() and not b.disabled and (b.text==caption or b.tooltip_text==caption):return b
	return null
func centre(b:Button) -> Vector2:
	return b.get_global_transform_with_canvas()*(b.size*.5)
func tap_position(at:Vector2) -> void:
	for down in [true,false]:
		var event:=InputEventScreenTouch.new();event.index=0;event.position=at;event.pressed=down
		Input.parse_input_event(event)
		await frames(2)
	await frames(3)
func tap(control:Node,what:String) -> bool:
	if not control is Button or not control.is_visible_in_tree() or control.disabled:
		errors.append("Missing touch target: "+what)
		return false
	await tap_position(centre(control))
	return true
func swipe(at:Vector2,to:Vector2) -> void:
	var touch:=InputEventScreenTouch.new();touch.position=at;touch.pressed=true
	Input.parse_input_event(touch)
	await frames(2)
	for k in range(1,7):
		var drag:=InputEventScreenDrag.new();drag.position=at.lerp(to,float(k)/6.)
		drag.relative=(to-at)/6.;Input.parse_input_event(drag)
		await frames(1)
	touch=InputEventScreenTouch.new();touch.position=to;touch.pressed=false
	Input.parse_input_event(touch)
	await frames(4)
func shot(label:String) -> void:
	if evidence.is_empty() or DisplayServer.get_name()=="headless":return
	await frames(4)
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(evidence.path_join(label+".png"))

func run() -> void:
	if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists("user://atelier_life56.a") or FileAccess.file_exists("user://atelier_life56.b"):
		printerr("SMS_PHONE: use an empty disposable XDG_DATA_HOME.");quit(2);return
	evidence=OS.get_environment("ATELIER_SMS_EVIDENCE")
	var target:=OS.get_environment("ATELIER_SMS_SIZE").split("x",false)
	root.size=Vector2i(int(target[0]),int(target[1])) if target.size()==2 else Vector2i(1280,720)
	Input.emulate_mouse_from_touch=true
	studio=load("res://studio.tscn").instantiate()
	root.add_child(studio)
	await frames()
	game=studio.career_game
	game.audio_session.title.play_requested.emit()
	await frames()
	game.confirm_creation()
	await frames()
	game.start_dialog.get_ok_button().pressed.emit()
	await frames(9)
	life=game.life
	phone=game.phone
	if not is_instance_valid(game.roam) or not is_instance_valid(phone):
		printerr("SMS_PHONE: could not reach apartment.");quit(2);return
	life.real_seconds_per_game_hour=1.0e8
	life.sms_update(0)
	expect(life.sms_unread_count()==2,"the fixture receives both real service bills")
	await tap(by_name(game.roam.hud,"CareerPhone"),"apartment phone")
	expect(phone.app=="home","actual apartment button opens phone launcher")
	var badge:Node=by_name(phone,"PhoneMessagesUnread")
	expect(badge is Label and badge.is_visible_in_tree() and badge.text=="2","launcher shows live unread badge 2")
	if not evidence.is_empty():await shot("01-launcher")
	await tap(by_name(phone,"PhoneMessages"),"Messages launcher")
	expect(phone.app=="messages" and by_name(phone,"SmsInbox")!=null and life.sms_unread_count()==2,"inbox doesn't mark unread threads read")
	if not evidence.is_empty():await shot("02-inbox")
	life.s.cash=1
	var past_count:int=life.s.ledger.size()
	await tap(by_name(phone,"SmsThread_internet"),"internet row")
	expect(phone.app=="sms_thread" and life.sms_unread_count()==1,"opening detail marks only that thread read")
	var due:=by_name(phone,"SmsDue") as Label
	var amount:=by_name(phone,"SmsAmount") as Label
	expect(due!=null and "Срок оплаты" in due.text and amount!=null and "120" in amount.text,"detail has deadline and exact price")
	var pay:=by_name(phone,"SmsPay") as Button
	expect(pay!=null and "120" in pay.text,"one explicit priced CTA")
	if pay!=null:
		var at:=centre(pay)
		await swipe(at,at+Vector2(0,-95))
		expect(life.s.cash==1 and life.s.ledger.size()==past_count,"drag over pay cannot debit")
	await tap(by_name(phone,"SmsPay"),"declined bill payment")
	var feedback:=by_name(phone,"SmsFeedback") as Label
	expect(life.s.cash==1 and life.s.ledger.size()==past_count and feedback!=null and feedback.is_visible_in_tree() and not feedback.text.is_empty(),"insufficient funds visible, no debit or ledger entry")
	if not evidence.is_empty():await shot("03-insufficient")
	life.s.cash=500
	await frames(70)
	if not evidence.is_empty():await shot("04-bill")
	pay=by_name(phone,"SmsPay") as Button
	var old_position:=centre(pay) if pay!=null else Vector2.ZERO
	await tap(pay,"successful bill payment")
	expect(life.s.cash==380 and life.s.ledger.size()==past_count+1 and life.sms_thread("internet").status=="paid","only one priced bill debit")
	var receipt:=by_name(phone,"SmsReceipt") as Label
	expect(receipt!=null and receipt.text=="Оплачено" and by_name(phone,"SmsPay")==null,"receipt shown, pay unavailable on paid bill")
	if not evidence.is_empty():await shot("05-receipt")
	await tap_position(old_position)
	expect(life.s.cash==380 and life.s.ledger.size()==past_count+1,"repeated old tap cannot debit again")
	await tap(by_caption(phone,"Назад"),"detail Back")
	expect(phone.app=="messages","Back returns from detail to inbox")
	await tap(by_caption(phone,"Назад"),"inbox Back")
	expect(phone.app=="home","Back returns from inbox to launcher")
	life.s.career.name="Atelier QA"
	life.s.career.subscribers=100000
	life.sms_update(100000)
	await frames(70)
	badge=by_name(phone,"PhoneMessagesUnread")
	expect(badge is Label and badge.text=="2","new invitation updates the home badge without reopening phone")
	await tap(by_name(phone,"PhoneMessages"),"Messages launcher again")
	await tap(by_name(phone,"SmsThread_collab"),"real invitation from eligible career")
	var accept:=by_name(phone,"SmsAccept") as Button
	var pitch:=by_name(phone,"SmsPitch") as Button
	expect(accept!=null and accept.text=="Снять в её стиле" and pitch!=null and pitch.text=="Предложить свою идею","two authentic creative reply choices")
	if not evidence.is_empty():await shot("06-invite")
	var save_path:String=life.save_path
	var fail_reply:=OS.get_environment("ATELIER_SMS_FAIL_REPLY")=="1"
	if fail_reply:life.save_path="user://unavailable-sms-fixture/reply"
	await tap(pitch,"pitch reply")
	if fail_reply:
		expect(by_name(phone,"SmsSaveWarning")!=null,"reply storage failure warns without repeating reply")
		life.save_path=save_path
	var sent:=by_name(phone,"SmsReplySaved") as Label
	expect(life.sms_thread("collab").status=="pitched" and sent!=null and "свою идею" in sent.text and by_name(phone,"SmsPitch")==null,"reply stored and rendered, action cannot be repeated")
	expect(life.s.cash==380 and life.s.ledger.size()==past_count+1,"collab reply does not affect balance or ledger")
	if not evidence.is_empty():await shot("07-replied")
	await tap(by_caption(phone,"Назад"),"invitation Back")
	await tap(by_name(phone,"SmsThread_electricity"),"electricity row")
	life.save_path="user://unavailable-sms-fixture/payment"
	await tap(by_name(phone,"SmsPay"),"paid in-session bill with forced save failure")
	var save_warning:=by_name(phone,"SmsSaveWarning") as Label
	expect(life.s.cash==300 and life.s.ledger.size()==past_count+2 and by_name(phone,"SmsPay")==null and save_warning!=null and "не удалось" in save_warning.text,"pay storage failure remains one in-session debit and visibly warns")
	life.save_path=save_path
	await tap(by_caption(phone,"Домой"),"phone Home gesture key")
	expect(phone.app=="home","Home gesture key remains functional")
	await tap(by_caption(phone,"Закрыть смартфон"),"phone close")
	await frames(13)
	expect(not phone.visible,"phone closes through actual control")
	print("SMS_PHONE checks=",checks," failures=",errors)
	game.audio_session.director.shutdown()
	studio.queue_free();studio=null;game=null;life=null;phone=null
	await frames()
	quit(0 if errors.is_empty() else 1)

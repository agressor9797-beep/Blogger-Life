extends RefCounted
## Pure view shared by the game's phone wallet and Efir's donation highlight.
## All actions go through the host; this layer never grants or transfers money.
const ICON := "res://data/ui57/phone/donations.svg"
const INK := Color("#fff4e8")
const SUB := Color("#c9bddc")
const GOLD := Color("#ffcf85")
const MINT := Color("#a5f2d8")
const DARK := Color("#251a33")
const TIERS := ["Первые зрители","Своя аудитория","Большой эфир"]
var _bold: FontVariation
var _icon: Texture2D
var _wallet_open := -1
var _wallet_rows: Array = []
var _wallet_list: VBoxContainer
var _wallet_action := Callable()
var _live_open := -1
var _live_session := -1
var _live_signature := 0
var _live_snapshot: Dictionary = {}

func build(parent: Control, snapshot: Dictionary, on_action: Callable) -> Control:
	_wallet_rows=snapshot.get("history",[])
	_wallet_action=on_action
	if not _wallet_rows.any(func(item:Variant)->bool:return item is Dictionary and int(item.get("id",-1))==_wallet_open):
		_wallet_open=-1
	var root:=_column(parent,8)
	root.name="PhoneDonations"
	var wallet:=_card(root,Color("#42304b"),Color("#a77d72"),13)
	var top:=HBoxContainer.new()
	top.add_theme_constant_override("separation",10)
	wallet.add_child(top)
	top.add_child(_badge(Vector2(50,50)))
	var copy:=_column(top,2)
	copy.add_child(_label("КОШЕЛЁК ЭФИРА",11,GOLD,true))
	copy.add_child(_label("Донаты",23,INK,true))
	var amount:=maxi(0,int(snapshot.get("balance",0)))
	var balance:=_label(_money(amount),31,INK,true)
	balance.name="PhoneDonationBalance"
	wallet.add_child(balance)
	wallet.add_child(_label("Доступно для вывода",14,SUB,false,true))
	var withdraw:=_button(wallet,"Вывести в игровой банк · "+_money(amount),"PhoneDonationWithdraw",MINT,true)
	withdraw.disabled=amount<=0
	_wire(withdraw,func():
		if on_action.is_valid():
			on_action.call("withdraw",{"amount":amount,"revision":int(snapshot.get("wallet_revision",0))})
	)
	var subtitle:="В игре. Без комиссии и без реальных платежей."
	if int(snapshot.get("withdrawn",0))>0:
		subtitle="Всего выведено: %s · Без комиссии."%_money(int(snapshot.withdrawn))
	wallet.add_child(_label(subtitle,13,SUB,false,true))

	var tier_card:=_card(root,Color("#312640"),Color("#735d80"),10)
	var tier:=clampi(int(snapshot.get("tier",0)),0,TIERS.size()-1)
	var tier_label:=_label(TIERS[tier],17,GOLD,true,true)
	tier_label.name="PhoneDonationTier"
	tier_card.add_child(tier_label)
	var next:=int(snapshot.get("next_threshold",-1))
	var followers:=maxi(0,int(snapshot.get("followers",0)))
	if next>0:
		var floor_:=maxi(0,int(snapshot.get("tier_floor",0)))
		var caption:="%s из %s подписчиков. На следующем уровне дневной лимит выше."%[_number(followers),_number(next)]
		tier_card.add_child(_label(caption,13,SUB,false,true))
		var meter:=ProgressBar.new()
		meter.name="PhoneDonationProgress"
		meter.show_percentage=false;meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
		meter.min_value=0.;meter.max_value=1.;meter.step=0.
		meter.value=clampf(float(followers-floor_)/float(maxi(1,next-floor_)),0.,1.)
		meter.custom_minimum_size.y=5
		meter.add_theme_stylebox_override("background",_skin(Color("#21192e"),Color.TRANSPARENT,4,0))
		meter.add_theme_stylebox_override("fill",_skin(GOLD,Color.TRANSPARENT,4,0))
		tier_card.add_child(meter)
	else:
		tier_card.add_child(_label("Высший уровень донатов · %s подписчиков"%_number(followers),13,SUB,false,true))
	var cap:=maxi(0,int(snapshot.get("day_cap",0)))
	if cap>0:
		var daily:=_label("Сегодня: %s из %s"%[_money(int(snapshot.get("today",0))),_money(cap)],13,INK,false,true)
		daily.name="PhoneDonationDaily"
		tier_card.add_child(daily)
	root.add_child(_label("Последние донаты",18,INK,true,true))
	_wallet_list=_column(root,6)
	_wallet_list.name="PhoneDonationHistory"
	_render_wallet_history()
	return root

## This changes only the highlight subtree, and only when its receipt or open
## state actually changes. The camera, chat scroll and typed reply stay alive.
func refresh_spotlight(parent: VBoxContainer, snapshot: Dictionary, session_at: int, on_action: Callable) -> void:
	if _live_session!=session_at:
		_live_session=session_at;_live_open=-1;_live_signature=0
	_live_snapshot=snapshot
	var rows:Array=snapshot.get("live_history",snapshot.get("history",[]))
	var newest:Dictionary={}
	var waiting:Dictionary={}
	var selected:Dictionary={}
	for candidate in rows:
		if not candidate is Dictionary:continue
		var candidate_id:=int(candidate.get("id",-1))
		if candidate_id<0 or int(candidate.get("at",-1))<session_at or int(candidate.get("session",session_at))!=session_at:continue
		if newest.is_empty():newest=candidate
		if waiting.is_empty() and _can_answer(candidate):waiting=candidate
		if candidate_id==_live_open:selected=candidate
	# Never let an answered expanded card conceal the next pending question.
	var has_selection:=not selected.is_empty()
	var linked_answer:Dictionary={}
	if has_selection and not waiting.is_empty() and not _can_answer(selected):
		linked_answer=selected
	var item:Dictionary=selected if has_selection and linked_answer.is_empty() else (waiting if not waiting.is_empty() else newest)
	parent.visible=not item.is_empty()
	if item.is_empty():
		_live_signature=0
		_clear(parent)
		return
	var id:=int(item.id)
	var opened:=id==_live_open
	var signature:=hash([newest,item,opened,linked_answer])
	if _live_signature==signature and parent.get_child_count()>0:return
	_live_signature=signature
	_clear(parent)
	var card:=_card(parent,Color("#49314b"),Color("#a77f71"),9)
	if int(newest.get("id",-1))!=id:
		var recent:=_label("Последний донат: %s · %s"%[str(newest.get("donor","Зритель")),_money(int(newest.get("amount",0)))],12,GOLD,true,true)
		recent.name="SocialEfirDonationLatest"
		card.add_child(recent)
	if not linked_answer.is_empty():
		var resolved:=_label("Ответ получен · "+str(linked_answer.get("donor","Зритель")),12,MINT,true,true)
		resolved.name="SocialEfirDonationPreviousAnswer"
		card.add_child(resolved)
	var kind:="ВОПРОС С ДОНАТОМ" if not str(item.get("question","")).is_empty() else "ДОНАТ В ЭФИРЕ"
	card.add_child(_label(kind,11,GOLD,true,true))
	var info:=_label("%s · %s"%[str(item.get("donor","Зритель")),_money(int(item.get("amount",0)))],16,INK,true,true)
	info.name="SocialEfirDonationDonor"
	card.add_child(info)
	var note:=str(item.get("note",""))
	if not note.is_empty():card.add_child(_label(note,13,SUB,false,true))
	var question:=str(item.get("question",""))
	if question.is_empty():return
	var question_text:=_label(question,14,INK,false,true)
	question_text.name="SocialEfirDonationQuestion"
	card.add_child(question_text)
	if _can_answer(item):
		var open:=_button(card,"Свернуть варианты" if opened else "Ответить на вопрос","SocialEfirDonationOpen_"+str(id),GOLD)
		_wire(open,func():
			_live_open=-1 if _live_open==id else id
			refresh_spotlight(parent,_live_snapshot,session_at,on_action)
		)
		if opened:_answers(card,item,"SocialEfirDonation",on_action)
	elif not str(item.get("answer","")).is_empty():
		_answered(card,item,"SocialEfirDonation")

func _render_wallet_history() -> void:
	if not is_instance_valid(_wallet_list):return
	_clear(_wallet_list)
	if _wallet_rows.is_empty():
		var empty:=_card(_wallet_list,Color("#302640"),Color("#69567c"),11)
		empty.add_child(_label("Пока нет донатов",17,INK,true,true))
		empty.add_child(_label("Новые донаты появятся здесь после эфира или прямо во время трансляции.",14,SUB,false,true))
		return
	for entry in _wallet_rows:
		if not entry is Dictionary:continue
		var id:=int(entry.get("id",-1))
		if id<0:continue
		var opened:=id==_wallet_open
		var waiting:=_can_answer(entry)
		var question:=str(entry.get("question",""))
		var card:=_card(_wallet_list,Color("#3b2b48") if waiting else Color("#302640"),Color("#9a7775") if waiting else Color("#69567c"),9)
		var heading:=_label("%s · %s"%[str(entry.get("donor","Зритель")),_money(int(entry.get("amount",0)))],16,INK,true,true)
		heading.name="PhoneDonationRow_"+str(id)
		card.add_child(heading)
		card.add_child(_label(_at(int(entry.get("at",0))),12,SUB,false,true))
		var note:=str(entry.get("note",""))
		if not note.is_empty():card.add_child(_label(note,14,INK,false,true))
		if question.is_empty():continue
		if not waiting and not opened:
			card.add_child(_label("● Есть твой ответ",13,MINT,true,true))
		var open:=_button(card,"Свернуть вопрос" if opened else ("Открыть вопрос" if waiting else "Посмотреть вопрос"),"PhoneDonationOpen_"+str(id),GOLD if waiting else MINT)
		_wire(open,func():
			_wallet_open=-1 if _wallet_open==id else id
			_render_wallet_history()
		)
		if not opened:continue
		var detail:=_column(card,5)
		detail.name="PhoneDonationDetail"
		detail.add_child(_label(question,15,INK,true,true))
		if waiting:_answers(detail,entry,"PhoneDonation",_wallet_action)
		elif not str(entry.get("answer","")).is_empty():_answered(detail,entry,"PhoneDonation")

func _answers(parent: VBoxContainer,row: Dictionary,prefix: String,on_action: Callable) -> void:
	var id:=int(row.id)
	var options:Array=row.get("options",[])
	for option in options:
		if not option is Dictionary:continue
		var key:=str(option.get("id",""))
		var caption:=str(option.get("text",""))
		if key.is_empty() or caption.is_empty():continue
		var pick:=_button(parent,caption,"%sAnswer_%d_%s"%[prefix,id,key],GOLD)
		_wire(pick,func():
			if on_action.is_valid():on_action.call("answer",{"id":id,"option":key})
		)

func _answered(parent: VBoxContainer,row: Dictionary,prefix: String) -> void:
	var text:=str(row.get("reply_text",""))
	if text.is_empty():
		var options:Array=row.get("options",[])
		for option in options:
			if option is Dictionary and str(option.get("id",""))==str(row.get("answer","")):
				text=str(option.get("text",""));break
	var receipt:=_label("Твой ответ: "+text if not text.is_empty() else "Ответ дан",13,MINT,true,true)
	receipt.name=prefix+"Answered"
	parent.add_child(receipt)

func _can_answer(row: Dictionary) -> bool:
	return not str(row.get("question","")).is_empty() and str(row.get("answer","")).is_empty() and not (row.get("options",[]) as Array).is_empty()

func _clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child);child.queue_free()

func _wire(button: Button,callback: Callable) -> void:
	var ref:WeakRef=weakref(button)
	button.pressed.connect(func():_dispatch.call_deferred(ref,callback))

func _dispatch(ref: WeakRef,callback: Callable) -> void:
	var button:Button=ref.get_ref()
	if is_instance_valid(button) and button.is_inside_tree() and button.is_visible_in_tree() and not button.disabled and callback.is_valid():
		callback.call()

func _button(parent: Control,caption: String,name_: String,accent: Color,primary:=false) -> Button:
	var button:=Button.new()
	button.name=name_;button.text=caption
	button.custom_minimum_size=Vector2(0,44)
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font",_heavy())
	button.add_theme_font_size_override("font_size",14)
	var bg:=accent if primary else Color("#4c3858")
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		button.add_theme_color_override(key,DARK if primary else INK)
	button.add_theme_color_override("font_disabled_color",Color("#afa1be"))
	button.add_theme_stylebox_override("normal",_skin(bg,accent,10,8))
	button.add_theme_stylebox_override("hover",_skin(bg.lightened(.11),accent,10,8))
	button.add_theme_stylebox_override("pressed",_skin(bg.darkened(.10),accent,10,8))
	button.add_theme_stylebox_override("disabled",_skin(Color("#352a43"),Color("#675575"),10,8))
	button.add_theme_stylebox_override("focus",_skin(Color.TRANSPARENT,accent,10,4))
	parent.add_child(button)
	return button

func _badge(minimum: Vector2) -> TextureRect:
	if _icon==null and ResourceLoader.exists(ICON):_icon=load(ICON) as Texture2D
	var icon:=TextureRect.new()
	icon.texture=_icon;icon.custom_minimum_size=minimum
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return icon

func _card(parent: Control,bg: Color,edge: Color,padding: int) -> VBoxContainer:
	var panel:=PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",_skin(bg,edge,14,padding))
	parent.add_child(panel)
	return _column(panel,4)

func _skin(bg: Color,edge: Color,radius: int,padding: int) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=bg;style.border_color=edge
	style.set_border_width_all(0 if edge.a<.01 else 1);style.set_corner_radius_all(radius)
	style.content_margin_left=padding;style.content_margin_right=padding
	style.content_margin_top=padding;style.content_margin_bottom=padding
	return style

func _column(parent: Control,gap: int) -> VBoxContainer:
	var column:=VBoxContainer.new()
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",gap)
	parent.add_child(column)
	return column

func _heavy() -> FontVariation:
	if _bold==null:
		_bold=FontVariation.new();_bold.base_font=ThemeDB.fallback_font;_bold.variation_embolden=.46
	return _bold

func _label(text: String,font_size: int,color: Color,bold:=false,wrap:=false) -> Label:
	var label:=Label.new()
	label.text=text;label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	if bold:label.add_theme_font_override("font",_heavy())
	if wrap:label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return label

func _at(minute: int) -> String:
	var time:=maxi(0,minute)
	return "День %d · %02d:%02d"%[floori(time/1440.0)+1,floori((time%1440)/60.0),time%60]

func _number(value: int) -> String:
	var raw:=str(absi(value))
	var result:=""
	for i in raw.length():
		if i>0 and (raw.length()-i)%3==0:result+=" "
		result+=raw.substr(i,1)
	return ("−" if value<0 else "")+result

func _money(amount: int) -> String:return _number(amount)+" ₽"

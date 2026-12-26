extends RefCounted
## The in-game Messages app uses the host phone's controls and touch dispatch.
## Financial and reply actions are passed back to the phone, not stored here.

func inbox(phone, rows: Array, unread: int) -> void:
	var content:=_stack(phone._body,8)
	content.name="SmsInbox"
	var hero:VBoxContainer=phone._card(content,Color("#382c55"),Color("#746198"))
	var strip:=HBoxContainer.new()
	strip.add_theme_constant_override("separation",9)
	hero.add_child(strip)
	strip.add_child(phone._graphic(phone._texture_from(phone.ART_PATH,"messages"),Vector2(50,50)))
	var copy:VBoxContainer=phone._column(strip)
	copy.add_child(phone._label("Входящие",21,phone.INK,false,true))
	copy.add_child(phone._label(_count_text(unread) if unread>0 else "Все сообщения прочитаны",13,phone.MINT if unread>0 else phone.SUB,true))
	if rows.is_empty():
		var empty:VBoxContainer=phone._card(content)
		empty.add_child(phone._label("Пока нет сообщений",18,phone.INK,true,true))
		empty.add_child(phone._label("Здесь появятся счета и личные сообщения из игры.",15,phone.SUB,true))
		return
	for item in rows:
		if item is Dictionary:
			_thread_row(phone,content,item)

func _thread_row(phone, parent: VBoxContainer, data: Dictionary) -> void:
	var id:=str(data.get("id",""))
	if id.is_empty(): return
	var is_unread:=bool(data.get("unread",false))
	var sender:=str(data.get("sender","Отправитель"))
	var heading:=str(data.get("title","Сообщение"))
	var state:=str(data.get("status",""))
	var kind:=str(data.get("kind",""))
	var status:=_status_text(state,kind)
	if kind=="bill" and state=="pending" and int(data.get("due",-1))>=0:
		status="Срок: "+str(phone._at(int(data.due)))
	elif kind=="bill" and state=="paid" and int(data.get("paid_at",-1))>=0:
		status=phone._at(int(data.paid_at))
	if not str(phone._sms_warning_for(data)).is_empty():status="Не удалось сохранить"
	var pick:Button=phone._button(heading,phone._open_sms_thread.bind(id))
	pick.name="SmsThread_"+id
	pick.tooltip_text="%s · %s%s"%[sender,heading," · Непрочитано" if is_unread else ""]
	pick.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	pick.custom_minimum_size=Vector2(0,93 if phone._compact else 102)
	pick.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pick.add_theme_font_size_override("font_size",1)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color","font_disabled_color","font_outline_color"]:
		pick.add_theme_color_override(key,Color.TRANSPARENT)
	pick.add_theme_stylebox_override("normal",phone._box(Color("#35294e") if is_unread else phone.TILE,17,Color("#8070ab") if is_unread else phone.EDGE,1,7,5))
	pick.add_theme_stylebox_override("hover",phone._box(Color("#493965"),17,phone.ACCENT,1,7,5))
	pick.add_theme_stylebox_override("pressed",phone._box(Color("#342449"),17,phone.MINT,1,7,5))
	parent.add_child(pick)
	var row:=HBoxContainer.new()
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",8)
	pick.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left=9;row.offset_right=-10;row.offset_top=6;row.offset_bottom=-6
	var avatar:=_avatar(phone,data,43)
	avatar.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	row.add_child(avatar)
	var copy:VBoxContainer=phone._column(row)
	copy.mouse_filter=Control.MOUSE_FILTER_IGNORE
	copy.add_child(_single(phone,sender,13,phone.MINT if is_unread else phone.SUB))
	copy.add_child(_single(phone,heading,17,phone.INK,true))
	var preview:=str(data.get("preview","")).replace("\n"," ")
	if not preview.is_empty(): copy.add_child(_single(phone,preview,13,phone.SUB))
	if not status.is_empty():
		copy.add_child(_single(phone,status,12,_status_color(phone,str(data.get("status","")))))
	if is_unread:
		var dot:=Panel.new()
		dot.name="SmsUnread_"+id
		dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
		dot.custom_minimum_size=Vector2(8,8)
		dot.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel",phone._box(phone.MINT,8,Color.TRANSPARENT,0,0,0))
		row.add_child(dot)

func conversation(phone, data: Dictionary) -> void:
	var content:=_stack(phone._body,8)
	content.name="SmsConversation"
	if data.is_empty():
		var empty:VBoxContainer=phone._card(content)
		empty.add_child(phone._label("Сообщение недоступно",17,phone.INK,true,true))
		return
	var sender:=str(data.get("sender","Отправитель"))
	var header:VBoxContainer=phone._card(content,Color("#352a51"),Color("#746198"))
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",9)
	header.add_child(row)
	row.add_child(_avatar(phone,data,45))
	var who:VBoxContainer=phone._column(row)
	who.add_child(phone._label(sender,19,phone.INK,true,true))
	who.add_child(phone._label(phone._at(int(data.get("received",0))),13,phone.SUB,true))
	var detail:VBoxContainer=phone._card(content,Color("#34294c"),Color("#6d588d"))
	detail.name="SmsMessageBubble"
	detail.add_child(phone._label(str(data.get("title","Сообщение")),18,phone.INK,true,true))
	detail.add_child(phone._label(str(data.get("body",data.get("preview",""))),16,phone.INK,true))
	match str(data.get("kind","")):
		"bill": _bill(phone,content,data)
		"invite": _invite(phone,content,data)

func _bill(phone, content: VBoxContainer, data: Dictionary) -> void:
	var status:=str(data.get("status",""))
	var is_paid:=status=="paid"
	var amount:=int(data.get("amount",0))
	var bill:VBoxContainer=phone._card(content,Color("#2e3b46") if is_paid else Color("#373047"),Color("#5e8a7f") if is_paid else Color("#8b6a80"))
	var warning:=str(phone._sms_warning_for(data))
	var receipt_text:="Оплачено" if warning.is_empty() else "Оплачено в этой сессии"
	var tag:Label=phone._label(receipt_text if is_paid else ("Срок оплаты прошёл" if status=="overdue" else "К оплате"),16,phone.MINT if is_paid and warning.is_empty() else phone.AMBER,true,true)
	tag.name="SmsReceipt" if is_paid else "SmsBillStatus"
	bill.add_child(tag)
	var price:Label=phone._label(phone._money(amount),26,phone.INK,false,true)
	price.name="SmsAmount"
	bill.add_child(price)
	var due:=int(data.get("due",-1))
	if due>=0:
		var deadline:Label=phone._label("Срок оплаты: "+phone._at(due),14,phone.SUB,true)
		deadline.name="SmsDue"
		bill.add_child(deadline)
	if is_paid:
		var paid_at:=int(data.get("paid_at",-1))
		if not warning.is_empty():
			_save_warning(phone,bill,warning)
		elif paid_at>=0: bill.add_child(phone._label("Оплата проведена: "+phone._at(paid_at),14,phone.MINT,true))
		return
	if status not in ["pending","overdue"] or amount<=0: return
	var shortfall:=maxi(0,amount-int(phone.life.s.get("cash",0)))
	if shortfall>0:
		var funds:Label=phone._label("На счёте не хватает %s."%phone._money(shortfall),14,phone.AMBER,true)
		funds.name="SmsFunds"
		bill.add_child(funds)
	var pay:Button=phone._button("Оплатить · %s"%phone._money(amount),phone._pay_sms.bind(str(data.id),int(data.get("sequence",-1))),shortfall==0)
	pay.name="SmsPay"
	phone._wide_footer(pay)

func _invite(phone, content: VBoxContainer, data: Dictionary) -> void:
	var status:=str(data.get("status",""))
	var card:VBoxContainer=phone._card(content,Color("#342c50"),Color("#756098"))
	var hero:=HBoxContainer.new()
	hero.add_theme_constant_override("separation",8)
	card.add_child(hero)
	var badge:Texture2D=phone._texture_from(phone.ART_PATH,"messages_collab")
	if badge!=null:hero.add_child(phone._graphic(badge,Vector2(41,40)))
	var col:VBoxContainer=phone._column(hero)
	col.add_child(phone._label("Приглашение к съёмке",16,phone.INK,true,true))
	col.add_child(phone._label("Это только ответ на приглашение. Съёмка пока недоступна.",14,phone.SUB,true))
	if status!="pending":
		var answer:=_answer_text(data)
		var reply:=HBoxContainer.new()
		content.add_child(reply)
		var indent:=Control.new()
		indent.custom_minimum_size.x=23
		indent.mouse_filter=Control.MOUSE_FILTER_IGNORE
		reply.add_child(indent)
		var outgoing:VBoxContainer=phone._card(reply,Color("#2c3b4b"),Color("#568478"))
		outgoing.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
		outgoing.add_child(phone._label("Твой ответ",12,phone.MINT,false,true))
		var saved:Label=phone._label(answer,16,phone.INK,true,true)
		saved.name="SmsReplySaved"
		outgoing.add_child(saved)
		var warning:=str(phone._sms_warning_for(data))
		if not warning.is_empty():_save_warning(phone,outgoing,warning)
		return
	var accept:Button=phone._button("Снять в её стиле",phone._reply_sms.bind(str(data.id),"accept"),true)
	accept.name="SmsAccept"
	var pitch:Button=phone._button("Предложить свою идею",phone._reply_sms.bind(str(data.id),"pitch"))
	pitch.name="SmsPitch"
	phone._wide_footer(accept)
	phone._wide_footer(pitch)

func _save_warning(phone, parent: VBoxContainer, warning: String) -> void:
	var note:Label=phone._label(warning,14,phone.AMBER,true)
	note.name="SmsSaveWarning"
	parent.add_child(note)

func _answer_text(data: Dictionary) -> String:
	var authored:=str(data.get("reply_text",""))
	if not authored.is_empty():return authored
	match str(data.get("status","")):
		"accepted": return "Снять в её стиле"
		"pitched", "pitch": return "Предложить свою идею"
		"declined": return "Отказаться"
		_: return "Ответ сохранён"

func _avatar(phone, data: Dictionary, side: int) -> TextureRect:
	var id:=str(data.get("id",""))
	var asset:="messages_lera" if id=="collab" else ("gear" if id=="internet" else "bank")
	var tex:Texture2D=phone._texture_from(phone.ART_PATH,asset)
	if tex==null: tex=phone._texture_from(phone.ART_PATH,"messages")
	return phone._graphic(tex,Vector2(side,side))

func _status_text(status: String, kind: String) -> String:
	match status:
		"paid": return "Оплачено"
		"pending": return "Нужно ответить" if kind=="invite" else "К оплате"
		"overdue": return "Срок оплаты прошёл"
		"accepted", "declined", "pitched", "pitch", "replied": return "Ответ сохранён"
		_: return ""

func _status_color(phone, status: String) -> Color:
	if status=="overdue":return phone.AMBER
	if status in ["paid","accepted","pitched","pitch"]:return phone.MINT
	return phone.SUB

func _single(phone, value: String, size: int, color: Color, bold:=false) -> Label:
	var label:Label=phone._label(value,size,color,false,bold)
	label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return label

func _stack(parent: Node, gap: int) -> VBoxContainer:
	var children:=VBoxContainer.new()
	children.add_theme_constant_override("separation",gap)
	children.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(children)
	return children

func _count_text(unread: int) -> String:
	if unread%100 in [11,12,13,14]:return "%d непрочитанных сообщений"%unread
	match unread%10:
		1: return "%d непрочитанное сообщение"%unread
		2, 3, 4: return "%d непрочитанных сообщения"%unread
	return "%d непрочитанных сообщений"%unread

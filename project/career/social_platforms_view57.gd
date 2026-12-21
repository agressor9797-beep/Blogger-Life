extends RefCounted
## The same four native platform pages can be hosted by the phone or the PC.
## Build takes a read-only model snapshot; only validated button intents cross
## back to the host. It never advances time, writes a save or calls a network.
const ART := "res://data/ui57/social/"
const DONATION_VIEW := preload("res://career/phone_donations57.gd")
const INK := Color("#fff4e8")
const SUB := Color("#c9bddc")
const DARK := Color("#20192f")
const WARN := Color("#ffb5c3")
const TINT := {
	"kadr":{"title":"Кадр","mark":"СТУДИЯ ВЛОГОВ","tag":"Три сцены. Один влог.","work":"Монтаж","accent":"#aeb9ff","panel":"#292847","head":"#34335c","light":"#655ca0"},
	"iskra":{"title":"Искра","mark":"КОРОТКИЕ ВИДЕО","tag":"Первый кадр решает.","work":"Тренды","accent":"#ffb587","panel":"#392840","head":"#4b3147","light":"#8c5666"},
	"lenta":{"title":"Лента","mark":"ФОТО И ИСТОРИИ","tag":"Моменты, к которым возвращаются.","work":"Фото и истории","accent":"#9ef3de","panel":"#223845","head":"#2b4754","light":"#4d807d"},
	"efir":{"title":"Эфир","mark":"ПРЯМОЙ ЭФИР","tag":"Зрители уже в чате.","work":"Студия эфира","accent":"#e3aeff","panel":"#332644","head":"#453059","light":"#865da1"},
}
const COVER_TINT := {"mint":"#71bda8","sun":"#ed9f64","night":"#8c81d2"}
var _tab: Dictionary = {}
var _titles: Dictionary = {}
var _posted: Dictionary = {}
var _textures: Dictionary = {}
var _bold: FontVariation
var _efir_nodes: Dictionary = {}
var _efir_donations := DONATION_VIEW.new()
var _efir_latest: Dictionary = {}
var _efir_action := Callable()
var _efir_compact := false
var _efir_session_at := -1
var _efir_history_anchor: Variant=null
var _efir_history_stamp := -1
var _efir_report: Dictionary = {}
var _efir_mod_open := false
var _efir_mod_list_signature := 0
var _efir_chat_signature := 0
var _efir_host_replies := 0
var _efir_reply_text := ""
var _efir_reply_pending := ""

func build(parent: Control, platform: String, snapshot: Dictionary, on_action: Callable, compact := false) -> Control:
	if not TINT.has(platform): return null
	if _bold==null:
		_bold=FontVariation.new();_bold.base_font=ThemeDB.fallback_font;_bold.variation_embolden=.46
	var root:=_column(parent,8)
	root.name="SocialPlatform_"+platform
	_efir_nodes.clear()
	if platform=="efir":_efir_latest=snapshot
	var stats:Dictionary=snapshot.get("stats",{})
	var posts:=int(stats.get("posts",0))
	if posts>int(_posted.get(platform,posts)):
		_titles.erase(platform)
		if platform in ["kadr","iskra","efir"]:_tab[platform]="feed"
	_posted[platform]=posts
	_page(root,platform,snapshot,on_action,compact)
	return root

func _page(root: VBoxContainer, id: String, data: Dictionary, action: Callable, compact: bool) -> void:
	var theme:Dictionary=TINT[id]
	var accent:=Color(theme.accent)
	var hero:=_card(root,Color(theme.head),Color(theme.light),10)
	var top:=_row(hero,9)
	var icon:=_art(id,Vector2(45,45) if compact else Vector2(57,57))
	top.add_child(icon)
	var identity:=_column(top,1)
	identity.add_child(_label(str(theme.mark),11,accent,true))
	identity.add_child(_label(str(theme.title),24,INK,true))
	identity.add_child(_label(str(theme.tag),14,SUB,false,true))
	var tabs:=HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation",5);tabs.add_theme_constant_override("v_separation",4)
	root.add_child(tabs)
	for pair in [["create",str(theme.work),"Create"],["feed","Публикации","Feed"],["profile","Профиль","Profile"]]:
		var state:=str(pair[0])
		var b:=_button(str(pair[1]),"SocialTab"+str(pair[2]),accent,_tab.get(id,"create")==state)
		b.add_theme_font_size_override("font_size",14)
		b.custom_minimum_size.y=41
		_bind(b,_open_tab.bind(weakref(root),id,state,data,action,compact))
		tabs.add_child(b)
	match str(_tab.get(id,"create")):
		"feed": _feed(root,id,data,accent)
		"profile": _profile(root,id,data,accent)
		_:
			match id:
				"kadr": _kadr(root,data,action,accent)
				"iskra": _iskra(root,data,action,accent)
				"lenta": _lenta(root,data,action,accent)
				"efir": _efir(root,data,action,accent,compact)

func _open_tab(ref: WeakRef, id: String, state: String, data: Dictionary, action: Callable, compact: bool) -> void:
	var root:VBoxContainer=ref.get_ref()
	if not is_instance_valid(root) or not root.is_visible_in_tree() or _tab.get(id,"create")==state:return
	_tab[id]=state
	for old in root.get_children():root.remove_child(old);old.queue_free()
	if id=="efir":_efir_nodes.clear()
	_page(root,id,_efir_latest if id=="efir" else data,action,compact)
	var parent:=root.get_parent()
	while is_instance_valid(parent):
		if parent is ScrollContainer:
			parent.set_deferred("scroll_vertical",0);break
		parent=parent.get_parent()

func _kadr(root: VBoxContainer,data: Dictionary,action: Callable,accent: Color) -> void:
	var draft:Dictionary=data.get("draft",{})
	var clips:Array=draft.get("clips",[])
	var made:Array=[]
	for raw in clips:
		if raw is Dictionary: made.append(str(raw.get("id","")))
	var scene:=_card(root,_panel("kadr"))
	_heading(scene,"Проект влога",accent,"Сними вступление, основную сцену и финал. Порядок в монтаже влияет на удержание.")
	var strip:=_row(scene,5)
	for label in ["1","2","3"]:
		var stage:=_card(strip,accent if int(label)<=clips.size() else Color("#444565"),Color.TRANSPARENT,3)
		stage.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var tag:=_label(str(label),12,DARK if int(label)<=clips.size() else INK,true)
		tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;stage.add_child(tag)
	if not clips.is_empty():
		for idx in range(clips.size()):
			var clip_raw:Variant=clips[idx]
			if not clip_raw is Dictionary:continue
			var clip:Dictionary=clip_raw
			var key:=str(clip.get("id",""))
			var line:=_row(scene,5)
			var copy:=_column(line,0)
			copy.add_child(_label("%d. %s"%[idx+1,str(clip.get("title","Сцена"))],16,INK,true,true))
			copy.add_child(_label("%d с"%int(clip.get("seconds",0)),12,SUB,false))
			var earlier:=_act(line,"←","move_left",key,action,accent,false,idx>0)
			earlier.tooltip_text="Сдвинуть сцену раньше"
			var later:=_act(line,"→","move_right",key,action,accent,false,idx+1<clips.size())
			later.tooltip_text="Сдвинуть сцену позже"
	var capture:=_choices_flow(scene)
	for choice in _choices(data,"capture"):
		var clip_id:=str(choice.get("id",""))
		_act(capture,str(choice.get("title",clip_id)),"capture",clip_id,action,accent,false,not made.has(clip_id))
	var assembled:=bool(draft.get("assembled",false))
	_act(scene,"Монтаж собран" if assembled else "Собрать монтаж","assemble",null,action,accent,true,clips.size()>=3 and not assembled)
	if not assembled:scene.add_child(_label("После перестановки сцен монтаж нужно собрать снова.",13,SUB,false,true))
	var cover:=str(draft.get("cover",""))
	var preview:=_card(root,_panel("kadr"))
	var preview_row:=_row(preview,8)
	preview_row.add_child(_art("kadr_cover",Vector2(62,62)))
	var copy:=_column(preview_row,2)
	copy.add_child(_label("Обложка",18,INK,true))
	copy.add_child(_label(_choice_title(data,"cover",cover) if not cover.is_empty() else "Выбери цвет и настроение.",14,SUB,false,true))
	var palette:=_choices_flow(preview)
	for choice in _choices(data,"cover"):
		var key:=str(choice.get("id",""))
		_act(palette,str(choice.get("title",key)),"cover",key,action,Color(COVER_TINT.get(key,accent)),cover==key)
	var publish:=_card(root,_panel("kadr"))
	var named:=not data.has("channel_name") or not str(data.channel_name).is_empty()
	_publish_controls(publish,"kadr","Название влога",assembled and not cover.is_empty() and named,action,accent,"Опубликовать влог")
	if not named:publish.add_child(_label("Перед публикацией назови свой канал.",13,SUB,false,true))
	elif not assembled or cover.is_empty():publish.add_child(_label("Для публикации собери монтаж и выбери обложку.",13,SUB,false,true))

func _iskra(root: VBoxContainer,data: Dictionary,action: Callable,accent: Color) -> void:
	var trend:Dictionary=data.get("trend",{})
	var draft:Dictionary=data.get("draft",{})
	var format:=str(draft.get("format",""))
	var opening:=str(draft.get("hook",""))
	var hot:=_card(root,Color("#442c3c"),Color("#885865"),9)
	var top:=_row(hot,9)
	top.add_child(_art("iskra_cover",Vector2(62,62)))
	var copy:=_column(top,2)
	copy.add_child(_label("ТРЕНД СЕЙЧАС",11,accent,true))
	copy.add_child(_label(str(trend.get("title","Новая волна")),19,INK,true,true))
	if int(trend.get("until",-1))>=0:copy.add_child(_label("До "+_at(int(trend.until)),13,SUB,false,true))
	if not str(trend.get("hook","")).is_empty():
		hot.add_child(_label("Подходит к тренду: "+_choice_title(data,"hook",str(trend.hook)),13,accent,false,true))
	var form:=_card(root,_panel("iskra"))
	_heading(form,"Что снимаем?",accent,"Тренд лучше работает, пока он свежий. У оригинального ролика свой путь к аудитории.")
	_choice_buttons(form,data,"record",format,action,accent)
	var hook:=_card(root,_panel("iskra"))
	_heading(hook,"Первый кадр",accent,"Выбери, за что зритель зацепится в начале.")
	_choice_buttons(hook,data,"hook",opening,action,accent,not format.is_empty())
	if not format.is_empty():
		var note:=_choice_title(data,"record",format)
		if not opening.is_empty():note+=" · "+_choice_title(data,"hook",opening)
		hook.add_child(_label("В черновике: "+note,14,accent,false,true))
	_publish_controls(hook,"iskra","Подпись к короткому ролику",not format.is_empty() and not opening.is_empty(),action,accent,"Опубликовать ролик")

func _lenta(root: VBoxContainer,data: Dictionary,action: Callable,accent: Color) -> void:
	var stats:Dictionary=data.get("stats",{})
	var active:Dictionary=data.get("active",{})
	var sponsor:Dictionary=data.get("sponsor",{})
	var photo:=_card(root,_panel("lenta"))
	var top:=_row(photo,8)
	top.add_child(_art("lenta_cover",Vector2(63,63)))
	var desc:=_column(top,2)
	_heading(desc,"Новый снимок",accent,"Выбери кадр для профиля. Можно делать до двух разных снимков за день.")
	var draft:Dictionary=data.get("draft",{})
	if not _choices(data,"location").is_empty():
		photo.add_child(_label("Локация",14,SUB,true))
		_choice_buttons(photo,data,"location",str(draft.get("location","workspace")),action,accent)
	if not _choices(data,"composition").is_empty():
		photo.add_child(_label("Композиция",14,SUB,true))
		_choice_buttons(photo,data,"composition",str(draft.get("composition","thirds")),action,accent)
	var recommendation:Dictionary=data.get("recommendation",{})
	if not str(recommendation.get("message","")).is_empty():
		var tip:=_card(photo,Color("#33535a"),Color("#58a693"),7)
		var suggestion_label:=_label(str(recommendation.message),14,accent,false,true)
		suggestion_label.name="SocialPollRecommendation"
		tip.add_child(suggestion_label)
	photo.add_child(_label("Опубликовать фото",15,INK,true))
	_choice_buttons(photo,data,"photo",str(recommendation.get("subject","")),action,accent)
	var stories:=_card(root,Color("#293c4b"),Color("#56897f"))
	if active.is_empty():
		_heading(stories,"История на сутки",accent,"Когда она выйдет, можно добавить один опрос для постоянных зрителей.")
		_choice_buttons(stories,data,"story","",action,accent)
	else:
		_heading(stories,"История сейчас",accent,str(active.get("title","История")))
		stories.add_child(_label("Исчезнет: "+_at(int(active.get("until",0))),13,SUB,false,true))
		var poll:Dictionary=active.get("poll",{})
		if poll.is_empty():
			stories.add_child(_label("О чём спросить зрителей?",15,INK,true))
			_choice_buttons(stories,data,"poll","",action,accent)
		else:
			stories.add_child(_label(str(poll.get("question","Опрос")),16,INK,true,true))
			_poll_results(stories,poll,accent)
	var ad:=_card(root,_panel("lenta"))
	_heading(ad,"Рекламное предложение",accent,"«%s»: нужны %d постоянных зрителей и публикации в разные дни."%[str(sponsor.get("sender","Бренд")),int(sponsor.get("threshold",18))])
	_ad_progress(ad,stats,sponsor,accent)
	if bool(sponsor.get("claimed",false)):
		ad.add_child(_label("Сотрудничество принято, награда получена.",14,accent,true,true))
	elif bool(sponsor.get("available",false)):
		_act(ad,"Принять рекламу · %s"%_money(int(sponsor.get("reward",0))),"claim_ad",null,action,accent,true)
	else:
		ad.add_child(_label("Награда: "+_money(int(sponsor.get("reward",260))),14,SUB,false,true))

func _poll_results(parent: VBoxContainer,poll: Dictionary,accent: Color) -> void:
	var options:Array=poll.get("options",[])
	var votes:Array=poll.get("votes",[])
	var total:=0
	for vote in votes:total+=maxi(0,int(vote))
	for i in range(options.size()):
		var count:=maxi(0,int(votes[i])) if i<votes.size() else 0
		_meter(parent,str(options[i]),float(count)/float(maxi(1,total)),str(count),accent)

func _ad_progress(ad: VBoxContainer,stats: Dictionary,sponsor: Dictionary,accent: Color) -> void:
	var score:=int(stats.get("regulars",0))
	var goal:=maxi(1,int(sponsor.get("threshold",18)))
	_meter(ad,"Постоянные зрители",float(score)/float(goal),"%d / %d"%[score,goal],accent)
	var days:=maxi(1,int(sponsor.get("required_days",2)))
	ad.add_child(_label("Дней с публикациями: %d / %d"%[mini(days,int(stats.get("days",0))),days],13,SUB,false,true))

## The phone and PC keep one instance each. A new live batch only changes
## existing labels, the texture reference and chat rows; the composer and its
## focus survive. Returning false lets the host rebuild actual route changes.
func refresh_live(platform: String, data: Dictionary) -> bool:
	if platform!="efir" or _efir_nodes.is_empty() or _tab.get("efir","create")!="create":return false
	var root:Control=_efir_control("root") as Control
	if not is_instance_valid(root) or not root.is_inside_tree() or not root.is_visible_in_tree():return false
	var active:Dictionary=data.get("active",{})
	if active.is_empty():
		if _efir_session_at>=0:return false
		_efir_latest=data
		_efir_update_moderator()
		return true
	if int(active.get("at",0))!=_efir_session_at:return false
	_efir_latest=data
	_update_efir(data)
	return true

# Resize, clip and submit callbacks can outlive a just-removed pane. An
# explicit cast of an already freed GDScript object raises before a guard.
func _efir_control(key: String) -> Control:
	var node:Variant=_efir_nodes.get(key)
	return node as Control if is_instance_valid(node) else null

func visible_webcam() -> Control:
	var feed:TextureRect=_efir_control("feed") as TextureRect
	return feed if is_instance_valid(feed) and feed.is_inside_tree() else null

## Lets the host's raw touch arbiter choose chat before its outer app scroll.
func visible_chat_scroll() -> ScrollContainer:
	var scroll:ScrollContainer=_efir_control("scroll") as ScrollContainer
	return scroll if is_instance_valid(scroll) and scroll.is_inside_tree() else null

func _efir(root: VBoxContainer,data: Dictionary,action: Callable,accent: Color,compact: bool) -> void:
	_efir_nodes.clear()
	_efir_latest=data
	_efir_action=action
	_efir_compact=compact
	_efir_chat_signature=0
	_efir_nodes["root"]=root
	var live:Dictionary=data.get("active",{})
	if live.is_empty():
		_efir_session_at=-1
		_efir_reply_text=""
		_efir_reply_pending=""
		_efir_history_anchor=null
		_efir_report={}
		_efir_moderator(root)
		var start:=_card(root,_panel("efir"))
		var top:=_row(start,8)
		top.add_child(_art("efir_cam_header",Vector2(53,53)))
		var copy:=_column(top,2)
		_heading(copy,"Начать эфир",accent,"Виртуальная камера покажет героиню и её квартиру. Камера и микрофон устройства не используются.")
		var preview:=_efir_screen(start,accent)
		var cover:Control=preview.frame
		cover.custom_minimum_size.y=154 if compact else 205
		var status:Label=preview.status
		status.text="ОФЛАЙН"
		var caption:Label=preview.caption
		caption.text="Виртуальная камера включится с началом эфира"
		preview.feed.hide()
		preview.overlay.hide()
		_choice_buttons(start,data,"start","",action,accent)
		return
	var session_at:=int(live.get("at",0))
	if session_at!=_efir_session_at:
		_efir_session_at=session_at
		_efir_reply_text=""
		_efir_reply_pending=""
		_efir_history_anchor=null
		_efir_report={}
		_efir_host_replies=int(live.get("host_replies",0))
	var banner:=_card(root,Color("#4d3159"),Color("#a26db3"),10)
	var heading:=_row(banner,8)
	heading.add_child(_art("efir_cam_header",Vector2(36,36)))
	var name_plate:=_column(heading,1)
	var status:=_label("● В ЭФИРЕ",13,Color("#ffc3cd"),true)
	status.name="SocialEfirStatus"
	name_plate.add_child(status)
	var title:=_label("",20,INK,true,true)
	name_plate.add_child(title)
	var metrics:=_choices_flow(banner)
	var viewers:=_efir_metric(metrics,"SocialEfirViewers")
	var followers:=_efir_metric(metrics,"SocialEfirFollowers")
	var peak:=_efir_metric(metrics,"SocialEfirPeak")
	var elapsed:=_efir_metric(metrics,"SocialEfirElapsed")
	_efir_nodes.merge({"title":title,"viewers":viewers,"followers":followers,"peak":peak,"elapsed":elapsed})

	var columns:=BoxContainer.new()
	columns.name="SocialEfirColumns"
	columns.vertical=true
	columns.add_theme_constant_override("separation",10)
	columns.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	root.add_child(columns)
	var video:=_card(columns,Color("#30233f"),Color("#674d7c"),8)
	var video_panel:Control=video.get_parent() as Control
	video_panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	video_panel.size_flags_stretch_ratio=1.42
	var screen:=_efir_screen(video,accent)
	var camera_hint:=_label("Снимается только игровой мир.",12,SUB,false,true)
	camera_hint.name="SocialEfirCameraHint"
	video.add_child(camera_hint)
	var toggle:=_button("Выключить камеру","SocialAction_webcam_false",accent,false)
	_efir_nodes.merge({"aspect":screen.frame,"feed":screen.feed,"overlay":screen.overlay,"offline":screen.offline,
		"screen_caption":screen.caption,"screen_status":screen.status,"camera_hint":camera_hint,"toggle":toggle})
	_bind(toggle,_efir_toggle)
	video.add_child(toggle)
	var spotlight:=_column(video,0)
	spotlight.name="SocialEfirDonationSpotlight"
	_efir_nodes["donations"]=spotlight

	var talk:=_card(columns,_panel("efir"),Color("#674d7c"),8)
	var chat_panel:Control=talk.get_parent() as Control
	chat_panel.name="SocialEfirLiveChat"
	chat_panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	chat_panel.size_flags_stretch_ratio=1.0
	var chat_head:=_row(talk,6)
	var chat_title:=_label("Чат эфира",19,INK,true)
	chat_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	chat_head.add_child(chat_title)
	var pace:=_label("",12,accent,false,true)
	pace.name="SocialEfirChatPace"
	talk.add_child(pace)
	var scroll:=ScrollContainer.new()
	scroll.name="SocialEfirChatScroll"
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=false
	scroll.custom_minimum_size.y=152 if compact else 207
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	talk.add_child(scroll)
	var scrollbar:=scroll.get_v_scroll_bar()
	scrollbar.add_theme_stylebox_override("scroll",_skin(Color("#2b2039"),Color.TRANSPARENT,3,1))
	scrollbar.add_theme_stylebox_override("grabber",_skin(Color("#89639d"),Color.TRANSPARENT,3,1))
	var entries:=_column(scroll,4)
	entries.name="SocialEfirChatEntries"
	var report_confirm:=_column(talk,0)
	report_confirm.visible=false
	report_confirm.name="SocialEfirModerationConfirm"
	_efir_nodes["report_confirmation"]=report_confirm
	var pager:=_row(talk,5)
	var earlier:=_button("Ранее","SocialEfirChatEarlier",accent,false)
	var recent:=_button("К последним","SocialEfirChatLatest",accent,false)
	earlier.custom_minimum_size.y=37;recent.custom_minimum_size.y=37
	_bind(earlier,_efir_page_chat.bind(true));_bind(recent,_efir_page_chat.bind(false))
	pager.add_child(earlier);pager.add_child(recent)
	var input:=LineEdit.new()
	input.name="SocialEfirReplyText"
	input.placeholder_text="Ответить в игровой чат"
	input.max_length=120
	input.custom_minimum_size.y=44
	input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	input.add_theme_font_size_override("font_size",14)
	input.add_theme_color_override("font_color",INK)
	input.add_theme_color_override("font_placeholder_color",SUB)
	input.add_theme_stylebox_override("normal",_skin(DARK,Color("#745780"),11,7))
	input.add_theme_stylebox_override("focus",_skin(DARK,accent,11,7))
	input.text=_efir_reply_text
	talk.add_child(input)
	var send:=_button("Ответить в чат","SocialAction_reply",accent,true)
	talk.add_child(send)
	var advice:=_label("Ответ увидят только игровые зрители.",12,SUB,false,true)
	talk.add_child(advice)
	_efir_nodes.merge({"columns":columns,"video_panel":video_panel,"chat_panel":chat_panel,"scroll":scroll,
		"entries":entries,"earlier":earlier,"recent":recent,"pace":pace,"input":input,"send":send,"advice":advice})
	input.text_changed.connect(_efir_edit)
	input.text_submitted.connect(func(_value: String): _efir_send_reply.call_deferred())
	_bind(send,_efir_send_reply)
	columns.resized.connect(_layout_efir)
	video_panel.resized.connect(_layout_efir)
	_layout_efir.call_deferred()
	_efir_moderator(talk)

	var tools:=_card(root,_panel("efir"))
	var challenge:=_label("",15,accent,true,true)
	challenge.name="SocialEfirChallenge"
	tools.add_child(challenge)
	var votes:=_label("",13,SUB,false,true)
	votes.name="SocialEfirChallengeVotes"
	tools.add_child(votes)
	tools.add_child(_label("Быстрые действия",17,INK,true))
	var actions:=_choices_flow(tools)
	var response_buttons:Dictionary={}
	for pick in _choices(data,"respond"):
		var key:=str(pick.get("id",""))
		response_buttons[key]=_act(actions,str(pick.get("title",key)),"respond",key,action,accent,false)
	tools.add_child(_label("Сменить тему",14,SUB,true))
	var change:=_choices_flow(tools)
	var topic_buttons:Dictionary={}
	for pick in _choices(data,"topic"):
		var key:=str(pick.get("id",""))
		var b:=_act(change,str(pick.get("title",key)),"topic",key,action,accent,false)
		b.toggle_mode=true
		topic_buttons[key]=b
	var end:=_act(tools,"Завершить эфир","end",null,action,accent,true)
	var end_hint:=_label("В эфире можно ответить в чат или дождаться первых зрителей.",13,SUB,false,true)
	tools.add_child(end_hint)
	_efir_nodes.merge({"challenge":challenge,"votes":votes,"respond":response_buttons,"topics":topic_buttons,
		"end":end,"end_hint":end_hint})
	_update_efir(data)

func _efir_screen(parent: VBoxContainer,accent: Color) -> Dictionary:
	var aspect:=AspectRatioContainer.new()
	aspect.name="SocialEfirVideo"
	aspect.ratio=16./9.
	aspect.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	aspect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(aspect)
	var stage:=Control.new()
	stage.clip_contents=true;stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
	aspect.add_child(stage)
	var background:=ColorRect.new();background.color=Color("#1b1428");background.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stage.add_child(background);background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var offline:=_art("efir_cam_offline",Vector2.ZERO)
	stage.add_child(offline);offline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var feed:=TextureRect.new()
	feed.name="SocialEfirWebcamFeed"
	feed.mouse_filter=Control.MOUSE_FILTER_IGNORE
	feed.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	feed.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stage.add_child(feed);feed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var contour:=_art("efir_cam_frame",Vector2.ZERO)
	stage.add_child(contour);contour.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var chip:=PanelContainer.new()
	chip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	chip.position=Vector2(10,9)
	chip.add_theme_stylebox_override("panel",_skin(Color("#24172cf0"),Color("#895772"),9,5))
	stage.add_child(chip)
	var status:=_label("",11,Color("#ffbec8"),true)
	status.name="SocialEfirCameraStatus"
	chip.add_child(status)
	var footer:=PanelContainer.new()
	footer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	footer.add_theme_stylebox_override("panel",_skin(Color("#21162be3"),Color.TRANSPARENT,9,4))
	stage.add_child(footer)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left=9;footer.offset_right=-9;footer.offset_top=-29;footer.offset_bottom=-7
	var caption:=_label("",12,accent,true,true)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(caption)
	return {"frame":aspect,"feed":feed,"overlay":contour,"offline":offline,"status":status,"caption":caption}

func _efir_metric(parent: Control,name_: String) -> Label:
	var chip:=PanelContainer.new()
	chip.add_theme_stylebox_override("panel",_skin(Color("#30223e"),Color("#6d507b"),9,5))
	parent.add_child(chip)
	var text:=_label("",13,INK,true)
	text.name=name_
	chip.add_child(text)
	return text

func _layout_efir() -> void:
	var columns:BoxContainer=_efir_control("columns") as BoxContainer
	var video:Control=_efir_control("video_panel") as Control
	var chat:Control=_efir_control("chat_panel") as Control
	var aspect:AspectRatioContainer=_efir_control("aspect") as AspectRatioContainer
	if not is_instance_valid(columns) or not is_instance_valid(video) or not is_instance_valid(chat) or not is_instance_valid(aspect):return
	if not columns.is_inside_tree() or columns.is_queued_for_deletion():return
	var split:=not _efir_compact and columns.size.x>=650.
	if columns.vertical==split:columns.set_deferred("vertical",not split)
	chat.custom_minimum_size.x=238. if split else 0.
	# Containers don't implement height-for-width; choose the stage height
	# from its measured slot instead of letting the camera asset set a width.
	var slot:=video.size.x-16.
	if slot>60.:
		var height:=maxf(130.,floorf(slot*9./16.))
		if not is_equal_approx(aspect.custom_minimum_size.y,height):aspect.set_deferred("custom_minimum_size",Vector2(0.,height))

func _update_efir(data: Dictionary) -> void:
	var live:Dictionary=data.get("active",{})
	var stats:Dictionary=data.get("stats",{})
	var accent:=Color(TINT["efir"].accent)
	var title:Label=_efir_nodes.title
	title.text=str(live.get("title","Прямой эфир"))
	_efir_nodes.viewers.text="Зрителей: "+_number(int(live.get("viewers",0)))
	_efir_nodes.followers.text="Подписчики: "+_number(int(stats.get("followers",0)))
	_efir_nodes.peak.text="Пик: "+_number(int(live.get("peak",0)))
	_efir_nodes.elapsed.text="%d мин в эфире"%int(live.get("elapsed",0))
	_efir_nodes.pace.text="Сообщений: %s · до %d за %d мин"%[_number(int(live.get("chat_total",(live.get("chat",[]) as Array).size()))),int(live.get("messages_per_batch",0)),int(live.get("batch_minutes",2))]
	var enabled:=bool(live.get("webcam",true))
	var available:=bool(data.get("webcam_available",false))
	var tex:Variant=data.get("webcam_texture")
	var feed:TextureRect=_efir_nodes.feed
	var shows_frame:=enabled and available and tex is Texture2D
	# Keep the visual slot measurable while the game is bringing its own
	# viewport online, but never replace the real feed with a pretend actor.
	feed.visible=enabled and available
	feed.texture=tex if shows_frame else null
	_efir_nodes.overlay.visible=shows_frame
	_efir_nodes.offline.visible=not shows_frame
	_efir_nodes.screen_status.text="● ИГРОВАЯ КАМЕРА" if shows_frame else "● В ЭФИРЕ"
	var caption:Label=_efir_nodes.screen_caption
	var plate:Control=caption.get_parent() as Control
	plate.visible=not shows_frame
	caption.text= "Камера выключена" if not enabled else ("Подключается игровая камера…" if available else "Игровая камера недоступна")
	var toggle:Button=_efir_nodes.toggle
	toggle.name="SocialAction_webcam_false" if enabled else "SocialAction_webcam_true"
	toggle.text="Выключить камеру" if enabled else "Включить камеру"
	toggle.disabled=not available and not enabled
	_efir_nodes.camera_hint.visible=shows_frame
	var host_count:=int(live.get("host_replies",0))
	var editor:LineEdit=_efir_nodes.input
	if host_count>_efir_host_replies and not _efir_reply_pending.is_empty():
		if editor.text.strip_edges()==_efir_reply_pending:
			editor.text=""
			_efir_reply_text=""
		_efir_reply_pending=""
	_efir_host_replies=host_count
	_efir_nodes.advice.text="Ответ увидят только игровые зрители." if bool(live.get("can_reply",true)) else "Подожди немного: чат читает твой ответ."
	_efir_update_send()
	var challenge_state:=str(live.get("challenge_state","offered"))
	var challenge_text:=str(live.get("challenge",""))
	var challenge:Label=_efir_nodes.challenge
	challenge.visible=not challenge_text.is_empty()
	challenge.text="Челлендж: "+challenge_text
	match challenge_state:
		"chosen":challenge.text="Покажи процесс, чтобы завершить челлендж."
		"done":challenge.text="Челлендж выполнен"
		"declined":challenge.text="Челлендж пропущен"
	var votes_label:Label=_efir_nodes.votes
	var votes:Array=live.get("challenge_votes",[])
	votes_label.visible=votes.size()>=2
	if votes.size()>=2:votes_label.text="Голоса чата: за %s · против %s"%[_number(int(votes[0])),_number(int(votes[1]))]
	var reacts:Dictionary=_efir_nodes.respond
	for key in reacts:
		var response:Button=reacts[key]
		response.visible=key not in ["challenge","decline"] or challenge_state=="offered"
		response.disabled=not bool(live.get("can_respond",true))
	var topics:Dictionary=_efir_nodes.topics
	for key in topics:
		var topic:Button=topics[key]
		var current:bool=key==str(live.get("topic",""))
		topic.set_pressed_no_signal(current)
		topic.disabled=current or not bool(live.get("can_respond",true))
	var can_end:=bool(live.get("can_end",int(live.get("round",0))>0))
	_efir_nodes.end.disabled=not can_end
	_efir_nodes.end_hint.visible=not can_end
	var gifts:Dictionary=data.get("donations",{})
	_efir_donations.refresh_spotlight(_efir_nodes.donations,gifts,_efir_session_at,_efir_donation_action)
	_efir_update_moderator()
	_efir_render_moderation_confirm()
	_render_efir_chat()

func _efir_donation_action(kind: String,value: Variant) -> void:
	if kind=="answer" and _efir_action.is_valid():_efir_action.call("donation_answer",value)

func _efir_moderator(parent: VBoxContainer) -> void:
	var panel:=_card(parent,Color("#332944"),Color("#74618c"),9)
	var plate:Control=panel.get_parent() as Control
	plate.name="SocialEfirModeratorPanel"
	var line:=_row(panel,7)
	line.add_child(_art("efir_moderator",Vector2(35,35)))
	var titles:=_column(line,1)
	titles.add_child(_label("Модерация",16,INK,true,true))
	var status:=_label("",13,Color("#b9f1dc"),true,true)
	status.name="SocialEfirModeratorStatus"
	titles.add_child(status)
	var details:=_label("",13,SUB,false,true)
	details.name="SocialEfirModeratorDetails"
	# Keep the action's hit target still while the status text is replaced.
	if _efir_compact:details.custom_minimum_size.y=42
	panel.add_child(details)
	var hire:=_button("","SocialEfirModeratorHire",Color("#a8efd8"),true)
	hire.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	hire.custom_minimum_size.y=56
	if _efir_compact:
		panel.add_child(hire)
		_bind(hire,_efir_hire_moderator)
	else:
		hire.free()
		hire=null
	var manage:=_button("Заблокированные авторы","SocialEfirModerationManage",Color("#bca4eb"),false)
	manage.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(manage)
	_bind(manage,_efir_manage_moderation)
	var blocked:=_column(panel,5)
	blocked.name="SocialEfirModerationList"
	_efir_nodes.merge({"moderator_panel":plate,"moderator_status":status,"moderator_details":details,
		"moderator_hire":hire,"moderator_manage":manage,"moderator_list":blocked})
	_efir_mod_list_signature=0
	_efir_update_moderator()

func _efir_update_moderator() -> void:
	var panel:Control=_efir_control("moderator_panel") as Control
	if not is_instance_valid(panel):return
	var data:Dictionary=_efir_latest.get("moderation",{})
	panel.visible=not data.is_empty()
	if data.is_empty():return
	var hired:=bool(data.get("active",false))
	var count:=int(data.get("auto_count",0))
	var term_count:=int(data.get("term_count",count))
	var fee:=int(data.get("fee",0))
	var status:Label=_efir_nodes.moderator_status
	var details:Label=_efir_nodes.moderator_details
	status.text="Модератор работает" if hired else "Модератор не нанят"
	if hired:
		details.text="Конец найма: %s · Скрыто за срок: %s"%[_at(int(data.get("until",0))),_number(term_count)]
	else:
		var channel_hint:="Можно нанять на 7 игровых дней. Оплата с игрового счёта." if _efir_compact else "Нанять на 7 дней можно в Эфире на смартфоне."
		details.text=channel_hint if count<=0 else "%s Ранее скрыто: %s."%[channel_hint,_number(count)]
	var hire:Button=_efir_control("moderator_hire") as Button
	if is_instance_valid(hire):
		hire.visible=fee>0
		hire.disabled=hired or not bool(data.get("can_afford",true))
		hire.text="Модератор уже нанят" if hired else "Нанять на 7 дней · "+_money(fee)
		hire.tooltip_text="Новый срок доступен после завершения текущего" if hired else "Оплата с игрового счёта"
	var manual:Array=data.get("blocked",[])
	var automatic:Array=data.get("auto_blocked",[])
	var manage:Button=_efir_nodes.moderator_manage
	manage.text="Скрыть список" if _efir_mod_open else "Заблокированные · %s"%_number(manual.size()+automatic.size())
	var list:VBoxContainer=_efir_nodes.moderator_list
	list.visible=_efir_mod_open
	if not _efir_mod_open:return
	var sig:=hash([manual,automatic])
	if sig==_efir_mod_list_signature and list.get_child_count()>0:return
	_efir_mod_list_signature=sig
	for item in list.get_children():list.remove_child(item);item.queue_free()
	if manual.is_empty() and automatic.is_empty():
		list.add_child(_label("Заблокированных авторов пока нет.",13,SUB,false,true))
		return
	var index:=0
	var seen:Dictionary={}
	for group in [[manual,false],[automatic,true]]:
		var source:Array=group[0]
		var auto:=bool(group[1])
		for item in source:
			if not item is Dictionary:continue
			var nick:=str(item.get("nick_id",item.get("id","")))
			if nick.is_empty() or seen.has(nick):continue
			seen[nick]=true
			var entry:=_card(list,Color("#2a2139"),Color("#6b567a"),6)
			var author:=str(item.get("author","Зритель"))
			entry.add_child(_label(author,14,INK,true,true))
			entry.add_child(_label("Скрыт модератором до конца найма" if auto else "Заблокирован тобой",12,SUB,false,true))
			if auto:continue
			var unblock:=_button("Разблокировать","SocialEfirModerationUnblock_"+str(index),Color("#c5b2ed"),false)
			unblock.tooltip_text="Разблокировать: "+author
			entry.add_child(unblock)
			_bind(unblock,_efir_unblock_moderator.bind(nick))
			index+=1

func _efir_manage_moderation() -> void:
	_efir_mod_open=not _efir_mod_open
	_efir_update_moderator()

func _efir_hire_moderator() -> void:
	var data:Dictionary=_efir_latest.get("moderation",{})
	if not _efir_compact or data.is_empty() or bool(data.get("active",false)) or not _efir_action.is_valid():return
	# A second physical tap must never land in a newly shifted unblock
	# control after the hire panel changes from quoted to active.
	_efir_mod_open=false
	_efir_update_moderator()
	_efir_action.call("moderation_hire",{"price":int(data.get("fee",0)),"revision":int(data.get("revision",-1))})

func _efir_unblock_moderator(nick: String) -> void:
	if not nick.is_empty() and _efir_action.is_valid():_efir_action.call("moderation_unblock",{"author":nick})

func _efir_moderation_id(line: Dictionary) -> int:
	return int(line.get("moderation_id",line.get("offense_id",-1)))

func _efir_offensive_row(parent: Control,line: Dictionary) -> void:
	var id:=_efir_moderation_id(line)
	var session:=int(line.get("session",-1))
	var author:=str(line.get("author","Зритель"))
	var body:=str(line.get("text",""))
	var row:=_button("Оскорбление · %s\n%s"%[author,body],"SocialEfirOffensive_"+str(id),WARN,false)
	row.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	row.alignment=HORIZONTAL_ALIGNMENT_LEFT
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.custom_minimum_size.y=48
	row.tooltip_text="Оскорбление. Нажми, чтобы открыть блокировку автора "+author
	row.add_theme_font_size_override("font_size",13)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		row.add_theme_color_override(key,WARN)
	row.add_theme_stylebox_override("normal",_skin(Color("#512b3b"),Color("#d77487"),9,6))
	row.add_theme_stylebox_override("hover",_skin(Color("#613343"),WARN,9,6))
	row.add_theme_stylebox_override("pressed",_skin(Color("#452437"),WARN,9,6))
	row.set_meta("chat_row",true)
	parent.add_child(row)
	if id>0 and session==_efir_session_at:
		_bind(row,_efir_preview_report.bind(id,session,author))

func _efir_preview_report(id: int,session: int,author: String) -> void:
	if session!=_efir_session_at:return
	_efir_report={"id":id,"session":session,"author":author}
	_efir_render_moderation_confirm()
	var confirm:VBoxContainer=_efir_control("report_confirmation") as VBoxContainer
	if not is_instance_valid(confirm) or not confirm.visible:return
	var ancestor:=confirm.get_parent()
	while is_instance_valid(ancestor):
		if ancestor is ScrollContainer:
			_efir_scroll_confirm.call_deferred(weakref(ancestor),weakref(confirm))
			break
		ancestor=ancestor.get_parent()

func _efir_scroll_confirm(scroll_ref: WeakRef,confirm_ref: WeakRef) -> void:
	var scroll:ScrollContainer=scroll_ref.get_ref()
	var confirm:Control=confirm_ref.get_ref()
	if is_instance_valid(scroll) and is_instance_valid(confirm) and confirm.is_visible_in_tree() and scroll.is_ancestor_of(confirm):
		scroll.ensure_control_visible(confirm)

func _efir_cancel_report() -> void:
	_efir_report={}
	_efir_render_moderation_confirm()

func _efir_accept_report() -> void:
	if _efir_report.is_empty() or not _efir_action.is_valid():return
	var value:={"id":int(_efir_report.id),"session":int(_efir_report.session)}
	_efir_cancel_report()
	_efir_action.call("moderation_block",value)

func _efir_render_moderation_confirm() -> void:
	var confirm:VBoxContainer=_efir_control("report_confirmation") as VBoxContainer
	if not is_instance_valid(confirm):return
	if not _efir_report.is_empty():
		var live:Dictionary=_efir_latest.get("active",{})
		var chat:Array=live.get("chat",[])
		var target:=int(_efir_report.id)
		var session:=int(_efir_report.session)
		var present:=chat.any(func(row:Variant)->bool:
			return row is Dictionary and str(row.get("kind",""))=="offensive" and _efir_moderation_id(row)==target and int(row.get("session",-1))==session
		)
		if not present:_efir_report={}
	confirm.visible=not _efir_report.is_empty()
	if _efir_report.is_empty():
		for old in confirm.get_children():confirm.remove_child(old);old.queue_free()
		return
	var author:=str(_efir_report.author)
	var id:=int(_efir_report.id)
	var name_:="SocialEfirModerationBlock_"+str(id)
	if confirm.find_child(name_,true,false)!=null:return
	for old in confirm.get_children():confirm.remove_child(old);old.queue_free()
	var review:=_card(confirm,Color("#482936"),Color("#c87487"),7)
	review.add_child(_label("Заблокировать %s?"%author,15,WARN,true,true))
	review.add_child(_label("Снять блокировку можно в списке модерации.",12,SUB,false,true))
	var tools:=_choices_flow(review)
	var block:=_button("Заблокировать",name_,WARN,true)
	var cancel:=_button("Отмена","SocialEfirModerationCancel",Color("#baa8d5"),false)
	tools.add_child(block);tools.add_child(cancel)
	_bind(block,_efir_accept_report);_bind(cancel,_efir_cancel_report)

func _efir_toggle() -> void:
	var active:Dictionary=_efir_latest.get("active",{})
	if not active.is_empty() and _efir_action.is_valid():_efir_action.call("webcam",not bool(active.get("webcam",true)))

func _efir_edit(text: String) -> void:
	_efir_reply_text=text
	_efir_update_send()

func _efir_update_send() -> void:
	var send:Button=_efir_control("send") as Button
	var editor:LineEdit=_efir_control("input") as LineEdit
	var current:Dictionary=_efir_latest.get("active",{})
	if is_instance_valid(send) and is_instance_valid(editor):send.disabled=editor.text.strip_edges().is_empty() or not bool(current.get("can_reply",true))

func _efir_send_reply() -> void:
	var editor:LineEdit=_efir_control("input") as LineEdit
	var send:Button=_efir_control("send") as Button
	if not is_instance_valid(editor) or not editor.is_visible_in_tree() or not is_instance_valid(send) or send.disabled or not _efir_action.is_valid():return
	var msg:=editor.text.strip_edges()
	if msg.is_empty():return
	_efir_reply_pending=msg
	_efir_action.call("reply",msg)

func _efir_tail(chat: Array) -> int:
	if _efir_history_anchor==null:return chat.size()
	for i in range(chat.size()-1,-1,-1):
		if int((chat[i] as Dictionary).get("id",i+1))==_efir_history_anchor:return i+1
	# Moderation may remove a selected signed ID; stay around the same game
	# minute rather than treating a negative merged ID as "latest."
	for i in range(chat.size()-1,-1,-1):
		if int((chat[i] as Dictionary).get("at",-1))<_efir_history_stamp:return i+1
	return 0

func _efir_page_chat(earlier: bool) -> void:
	var live:Dictionary=_efir_latest.get("active",{})
	var all:Array=live.get("chat",[])
	var limit:=4 if _efir_compact else 7
	var tail:=_efir_tail(all)
	if earlier and tail>limit:
		var previous:=tail-limit-1
		var anchored:Dictionary=all[previous]
		_efir_history_anchor=int(anchored.get("id",previous+1))
		_efir_history_stamp=int(anchored.get("at",-1))
	else:
		_efir_history_anchor=null
	_render_efir_chat()

func _render_efir_chat() -> void:
	var live:Dictionary=_efir_latest.get("active",{})
	var all:Array=live.get("chat",[])
	var entries:VBoxContainer=_efir_control("entries") as VBoxContainer
	var scroll:ScrollContainer=_efir_control("scroll") as ScrollContainer
	if not is_instance_valid(entries) or not is_instance_valid(scroll):return
	var limit:=4 if _efir_compact else 7
	var tail:=_efir_tail(all)
	if tail==0 and not all.is_empty():
		_efir_history_anchor=null
		tail=all.size()
	var first:=maxi(0,tail-limit)
	var messages:=all.slice(first,tail)
	_efir_nodes.earlier.visible=first>0
	_efir_nodes.recent.visible=_efir_history_anchor!=null
	var signature:=hash(messages)
	if _efir_chat_signature==signature and entries.get_child_count()>0:return
	var bar:=scroll.get_v_scroll_bar()
	var previous:=scroll.scroll_vertical
	var follow:=_efir_history_anchor==null and previous>=bar.max_value-bar.page-10.
	_efir_chat_signature=signature
	for item in entries.get_children():entries.remove_child(item);item.queue_free()
	var accent:=Color(TINT["efir"].accent)
	if messages.is_empty():entries.add_child(_label("Чат пока тихий.",14,SUB,false,true))
	for raw in messages:
		if not raw is Dictionary:continue
		var line:Dictionary=raw
		var kind:=str(line.get("kind","viewer"))
		if kind=="offensive":
			_efir_offensive_row(entries,line)
			continue
		var chip:=_card(entries,Color("#49335a") if kind=="host" else Color("#35283f"),Color.TRANSPARENT,5)
		chip.get_parent().set_meta("chat_row",true)
		chip.get_parent().name="SocialEfirChatRow_%d"%int(line.get("id",chip.get_index()+1))
		var byline:=_row(chip,5)
		var color:=Color("#b9d1ff") if kind=="viewer" else (accent if kind=="host" else SUB)
		var sender:=_label(str(line.get("author","Зритель")),12,color,true,true)
		sender.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		byline.add_child(sender)
		var stamped:=int(line.get("at",-1))
		if stamped>=0:
			var hhmm:="%02d:%02d"%[int((stamped%1440)/60.0),stamped%60]
			byline.add_child(_label(hhmm,11,SUB,false))
		chip.add_child(_label(str(line.get("text","")),14,INK,false,true))
	if follow:_efir_chat_bottom.call_deferred(weakref(scroll))
	elif _efir_history_anchor!=null:scroll.set_deferred("scroll_vertical",0)
	else:scroll.set_deferred("scroll_vertical",previous)

func _efir_chat_bottom(ref: WeakRef) -> void:
	var scroll:ScrollContainer=ref.get_ref()
	if is_instance_valid(scroll) and scroll.is_inside_tree():scroll.scroll_vertical=int(scroll.get_v_scroll_bar().max_value)

func _feed(root: VBoxContainer,id: String,data: Dictionary,accent: Color) -> void:
	var list:Array=data.get("history",[])
	if list.is_empty():
		var blank:=_card(root,_panel(id))
		_heading(blank,"Здесь пока тихо",accent,"Твои публикации и их результаты появятся здесь.")
		return
	for idx in range(mini(12,list.size())):
		var entry:Variant=list[idx]
		if not entry is Dictionary:continue
		var item:Dictionary=entry
		var card:=_card(root,_panel(id))
		var top:=_row(card,8)
		var format_art:=id+"_cover"
		if id=="kadr":
			var cover_hue:=str(item.get("cover",""))
			var cover:=_card(top,Color(COVER_TINT.get(cover_hue,TINT[id].light)),Color.TRANSPARENT,2)
			cover.add_child(_art(format_art,Vector2(48,48)))
		else:top.add_child(_art(format_art,Vector2(51,51)))
		var copy:=_column(top,2)
		copy.add_child(_label(str(item.get("title","Публикация")),17,INK,true,true))
		var at:=int(item.get("at",-1))
		if at>=0:copy.add_child(_label(_at(at),13,SUB,false,true))
		card.add_child(_label(_feed_metrics(id,item),14,accent,true,true))
		match id:
			"kadr": _retention(card,item,accent)
			"iskra":
				var kind:=str(item.get("format",""))
				var hook:=str(item.get("hook",""))
				card.add_child(_label(_choice_title(data,"record",kind)+" · "+_choice_title(data,"hook",hook),13,SUB,false,true))
				var heat:=str(item.get("heat",""))
				if not heat.is_empty():card.add_child(_label(heat,13,SUB,false,true))
			"lenta":
				var poll:Dictionary=item.get("poll",{})
				if not poll.is_empty():
					card.add_child(_label(str(poll.get("question","Итоги опроса")),15,INK,true,true))
					_poll_results(card,poll,accent)
			"efir":
				var result:=str(item.get("result",""))
				if not result.is_empty():card.add_child(_label(result,14,SUB,false,true))
				if item.has("chat_total"):
					card.add_child(_label("Сообщений: %s · Ответов ведущей: %s"%[_number(int(item.chat_total)),_number(int(item.get("host_replies",0)))],13,SUB,false,true))

class RetentionPlot extends Control:
	var values:PackedFloat32Array
	var tint:=Color.WHITE

	func _draw() -> void:
		if values.size()<2 or size.x<14:return
		var area:=Rect2(Vector2(7,8),Vector2(size.x-14,size.y-16))
		for tier in [0.,.25,.5,.75,1.]:
			var y:=area.position.y+area.size.y*float(tier)
			draw_line(Vector2(area.position.x,y),Vector2(area.end.x,y),Color(1.,1.,1.,.11),1.)
		var points:=PackedVector2Array()
		for i in range(values.size()):
			points.append(area.position+Vector2(area.size.x*float(i)/float(values.size()-1),area.size.y*(1.-values[i])))
		var area_fill:=points.duplicate()
		if points[-1].y<area.end.y-.1:area_fill.append(Vector2(area.end.x,area.end.y))
		area_fill.append(Vector2(area.position.x,area.end.y))
		draw_colored_polygon(area_fill,Color(tint.r,tint.g,tint.b,.18))
		draw_polyline(points,tint,2.4,true)
		for point in points:draw_circle(point,3.15,tint,true,-1.,true)

func _retention(card: VBoxContainer,item: Dictionary,accent: Color) -> void:
	var scenes:Array=item.get("scenes",[])
	if scenes.is_empty():return
	card.add_child(_label("Удержание по сценам",16,INK,true))
	var sample:=int(item.get("views",0))
	if sample<=0 or bool(item.get("audience_pending",false)):
		card.add_child(_label("График появится после первых просмотров.",14,SUB,false,true))
		return
	var values:=PackedFloat32Array([1.])
	for raw in scenes:
		if raw is Dictionary:values.append(clampf(float(raw.get("continued",0))/float(sample),0.,values[values.size()-1]))
	var graph:=RetentionPlot.new()
	graph.name="SocialRetentionPlot"
	graph.values=values;graph.tint=accent;graph.mouse_filter=Control.MOUSE_FILTER_IGNORE
	graph.custom_minimum_size.y=82
	card.add_child(graph)
	card.add_child(_label("Старт: 100 %% · После финала: %d %%"%roundi(values[values.size()-1]*100.),13,accent,true,true))
	if sample<12:card.add_child(_label("Пока мало просмотров; сильные колебания нормальны.",13,SUB,false,true))
	var numbered:=0
	for raw in scenes:
		if not raw is Dictionary:continue
		numbered+=1
		var scene:Dictionary=raw
		var remained:=roundi(values[numbered]*100.)
		_meter(card,str(scene.get("title","Сцена")),values[numbered],"%d %%"%remained,accent)
		card.add_child(_label("Пересмотрели: %d · Ушли: %d"%[int(scene.get("rewatches",0)),int(scene.get("dropoff",0))],12,SUB,false,true))

func _feed_metrics(id: String,item: Dictionary) -> String:
	var follower_delta:=int(item.get("followers",0))
	if id=="efir":
		return "%d мин · Пик %s · +%s подписчиков"%[int(item.get("duration",0)),_number(int(item.get("peak",0))),_number(follower_delta)]
	return "%s просмотров · %s лайков · +%s подписчиков"%[_number(int(item.get("views",0))),_number(int(item.get("likes",0))),_number(follower_delta)]

func _profile(root: VBoxContainer,id: String,data: Dictionary,accent: Color) -> void:
	var stats:Dictionary=data.get("stats",{}).duplicate()
	var hero:=_card(root,_panel(id))
	var name_:="Твоя площадка"
	var copy:="Статистика здесь относится только к этой площадке."
	if id=="kadr":
		name_=str(data.get("channel_name",""))
		if name_.is_empty():name_="Твой канал"
		stats["followers"]=int(data.get("channel_subscribers",stats.get("followers",0)))
		stats["views"]=int(data.get("channel_views",stats.get("views",0)))
		copy="Подписчики и просмотры общие с Видеостудией. Публикации и лайки здесь показывают влоги Кадра."
	_heading(hero,name_,accent,copy)
	var grid:=GridContainer.new();grid.columns=2
	grid.add_theme_constant_override("v_separation",5);grid.add_theme_constant_override("h_separation",5)
	hero.add_child(grid)
	var measures:Array=[["Подписчики","followers"],["Просмотры","views"],["Отметки","likes"],["Публикации","posts"]]
	if id=="lenta":measures.append(["Постоянные","regulars"])
	for pair in measures:
		var box:=_card(grid,Color(TINT[id].head),Color.TRANSPARENT,6)
		box.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
		box.add_child(_label(str(pair[0]),13,SUB,false,true))
		box.add_child(_label(_number(int(stats.get(pair[1],0))),22,INK,true,true))

func _publish_controls(parent: VBoxContainer,id: String,placeholder: String,enabled: bool,action: Callable,accent: Color,title: String) -> void:
	var input:=LineEdit.new()
	input.name="SocialTitle"
	input.placeholder_text=placeholder
	input.custom_minimum_size.y=44
	input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	input.max_length=64
	input.add_theme_font_size_override("font_size",15)
	input.add_theme_color_override("font_color",INK)
	input.add_theme_color_override("font_placeholder_color",SUB)
	input.add_theme_stylebox_override("normal",_skin(DARK,Color("#614f7b"),11,8))
	input.add_theme_stylebox_override("focus",_skin(DARK,accent,11,8))
	input.text=str(_titles.get(id,""))
	input.text_changed.connect(func(text: String): _titles[id]=text)
	parent.add_child(input)
	var b:=_button(title,"SocialAction_publish",accent,true,enabled)
	_bind(b,func():
		if is_instance_valid(input) and input.is_inside_tree() and action.is_valid():action.call("publish",input.text.strip_edges())
	)
	parent.add_child(b)

func _choice_buttons(parent: VBoxContainer,data: Dictionary,group: String,selected: String,action: Callable,accent: Color,enabled:=true) -> void:
	var flow:=_choices_flow(parent)
	for entry in _choices(data,group):
		var key:=str(entry.get("id",""))
		if not key.is_empty():_act(flow,str(entry.get("title",key)),group,key,action,accent,key==selected,enabled)

func _choices(data: Dictionary,group: String) -> Array[Dictionary]:
	var result:Array[Dictionary]=[]
	var groups:Dictionary=data.get("choices",{})
	for item in groups.get(group,[]):
		if item is Dictionary:result.append(item)
	return result

func _choice_title(data: Dictionary,group: String,key: String) -> String:
	for item in _choices(data,group):
		if str(item.get("id",""))==key:return str(item.get("title",""))
	return "Не выбрано"

func _act(parent: Control,title: String,id: String,value: Variant,callback: Callable,accent: Color,active:=false,enabled:=true) -> Button:
	var name_:="SocialAction_"+id
	if value is String and not value.is_empty():name_+="_"+value
	var b:=_button(title,name_,accent,active,enabled)
	_bind(b,func():
		if callback.is_valid():callback.call(id,value)
	)
	parent.add_child(b)
	return b

func _bind(b: Button,callback: Callable) -> void:
	var ref:WeakRef=weakref(b)
	b.pressed.connect(func(): _dispatch.call_deferred(ref,callback))

func _dispatch(ref: WeakRef,callback: Callable) -> void:
	var b:Button=ref.get_ref()
	# Rebuilding a pane is expected. An old press may not act on new state.
	if is_instance_valid(b) and b.is_inside_tree() and b.is_visible_in_tree() and not b.disabled and callback.is_valid():callback.call()

func _button(title: String,name_: String,accent: Color,active: bool,enabled:=true) -> Button:
	var b:=Button.new()
	b.name=name_;b.text=title;b.disabled=not enabled
	b.custom_minimum_size=Vector2(43,44)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",_bold)
	b.add_theme_font_size_override("font_size",14)
	var bg:=accent if active else Color("#493a59")
	var fg:=DARK if active else INK
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:b.add_theme_color_override(state,fg)
	b.add_theme_color_override("font_disabled_color",Color("#aa9db9"))
	b.add_theme_stylebox_override("normal",_skin(bg,accent if active else Color("#756087"),12,8))
	b.add_theme_stylebox_override("hover",_skin(bg.lightened(.11),accent,12,8))
	b.add_theme_stylebox_override("pressed",_skin(bg.darkened(.10),accent,12,8))
	b.add_theme_stylebox_override("disabled",_skin(Color("#322a42"),Color("#544762"),12,8))
	b.add_theme_stylebox_override("focus",_skin(Color.TRANSPARENT,accent,12,8))
	return b

func _meter(parent: VBoxContainer,label: String,amount: float,value: String,accent: Color) -> void:
	var line:=_row(parent,5)
	var caption:=_label(label,13,SUB,false,true)
	caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	line.add_child(caption)
	line.add_child(_label(value,13,INK,true))
	var bar:=ProgressBar.new();bar.max_value=1.;bar.value=clampf(amount,0.,1.);bar.step=0.
	bar.show_percentage=false;bar.custom_minimum_size.y=6;bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background",_skin(Color("#1e1930"),Color.TRANSPARENT,4,0))
	bar.add_theme_stylebox_override("fill",_skin(accent,Color.TRANSPARENT,4,0))
	parent.add_child(bar)

func _heading(parent: VBoxContainer,text: String,accent: Color,description: String="") -> void:
	parent.add_child(_label(text,19,INK.lerp(accent,.24),true,true))
	if not description.is_empty():parent.add_child(_label(description,14,SUB,false,true))

func _panel(id: String) -> Color:return Color(TINT[id].panel)

func _choices_flow(parent: Control) -> HFlowContainer:
	var box:=HFlowContainer.new()
	box.add_theme_constant_override("h_separation",5);box.add_theme_constant_override("v_separation",4)
	parent.add_child(box)
	return box

func _card(parent: Control,color: Color,edge:=Color("#5b4e73"),padding:=8) -> VBoxContainer:
	var p:=PanelContainer.new()
	p.add_theme_stylebox_override("panel",_skin(color,edge,15,padding))
	parent.add_child(p)
	return _column(p,4)

func _skin(bg: Color,edge: Color,radius: int,padding: int) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new();style.bg_color=bg;style.border_color=edge
	style.set_border_width_all(0 if edge.a<=0.0 else 1);style.set_corner_radius_all(radius)
	style.content_margin_left=padding;style.content_margin_right=padding
	style.content_margin_top=padding;style.content_margin_bottom=padding
	return style

func _column(parent: Control,separation: int) -> VBoxContainer:
	var v:=VBoxContainer.new();v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation",separation);parent.add_child(v)
	return v

func _row(parent: Control,separation: int) -> HBoxContainer:
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",separation);parent.add_child(row)
	return row

func _label(text: String,font_size: int,color: Color,bold: bool=false,wrap: bool=false) -> Label:
	var label:=Label.new();label.text=text;label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",font_size);label.add_theme_color_override("font_color",color)
	if bold:label.add_theme_font_override("font",_bold)
	if wrap:label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return label

func _art(id: String,minimum: Vector2) -> TextureRect:
	if not _textures.has(id):
		var path:=ART+id+".svg"
		_textures[id]=load(path) if ResourceLoader.exists(path) else null
	var icon:=TextureRect.new();icon.texture=_textures[id];icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size=minimum;icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	return icon

func _at(minute: int) -> String:
	var time:=maxi(0,minute)
	return "День %d · %02d:%02d"%[floori(time/1440.0)+1,floori((time%1440)/60.0),time%60]

func _number(value: int) -> String:
	var raw:=str(absi(value));var result:=""
	for i in raw.length():
		if i>0 and (raw.length()-i)%3==0:result+=" "
		result+=raw.substr(i,1)
	return ("−" if value<0 else "")+result

func _money(amount: int) -> String:return _number(amount)+" ₽"

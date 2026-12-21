extends RefCounted
## The same four native platform pages can be hosted by the phone or the PC.
## Build takes a read-only model snapshot; only validated button intents cross
## back to the host. It never advances time, writes a save or calls a network.
const ART := "res://data/ui57/social/"
const INK := Color("#fff4e8")
const SUB := Color("#c9bddc")
const DARK := Color("#20192f")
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

func build(parent: Control, platform: String, snapshot: Dictionary, on_action: Callable, compact := false) -> Control:
	if not TINT.has(platform): return null
	if _bold==null:
		_bold=FontVariation.new();_bold.base_font=ThemeDB.fallback_font;_bold.variation_embolden=.46
	var root:=_column(parent,8)
	root.name="SocialPlatform_"+platform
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
				"efir": _efir(root,data,action,accent)

func _open_tab(ref: WeakRef, id: String, state: String, data: Dictionary, action: Callable, compact: bool) -> void:
	var root:VBoxContainer=ref.get_ref()
	if not is_instance_valid(root) or not root.is_visible_in_tree() or _tab.get(id,"create")==state:return
	_tab[id]=state
	for old in root.get_children():root.remove_child(old);old.queue_free()
	_page(root,id,data,action,compact)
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

func _efir(root: VBoxContainer,data: Dictionary,action: Callable,accent: Color) -> void:
	var live:Dictionary=data.get("active",{})
	if live.is_empty():
		var start:=_card(root,_panel("efir"))
		var top:=_row(start,8)
		top.add_child(_art("efir_cover",Vector2(66,66)))
		var copy:=_column(top,2)
		_heading(copy,"Начать эфир",accent,"Выбери тему. В эфире можно ответить в чат, показать процесс или принять челлендж.")
		_choice_buttons(start,data,"start","",action,accent)
		return
	var banner:=_card(root,Color("#4d3159"),Color("#a26db3"))
	_heading(banner,"● В ЭФИРЕ",accent,str(live.get("title","Прямой эфир")))
	var round_count:=int(live.get("round",0))
	banner.add_child(_label("Смотрят: %s · Пик: %s"%[_number(int(live.get("viewers",0))),_number(int(live.get("peak",0)))],16,INK,true,true))
	banner.add_child(_label("Реплик и действий в эфире: %d / 4"%round_count,13,SUB,false,true))
	var talk:=_card(root,_panel("efir"))
	_heading(talk,"Чат",accent)
	var chat:Array=live.get("chat",[])
	for raw in chat:
		if not raw is Dictionary:continue
		var line:Dictionary=raw
		var bubble:=_card(talk,Color("#453354"),Color.TRANSPARENT,6)
		bubble.add_child(_label(str(line.get("author","Зритель")),13,accent,true,true))
		bubble.add_child(_label(str(line.get("text","")),15,INK,false,true))
	var challenge_text:=str(live.get("challenge",""))
	var challenge:=str(live.get("challenge_state","offered"))
	if not challenge_text.is_empty():
		var text:="Челлендж: "+challenge_text
		match challenge:
			"chosen":text="Покажи процесс, чтобы завершить челлендж."
			"done":text="Челлендж выполнен"
			"declined":text="Челлендж пропущен"
		talk.add_child(_label(text,14,accent,true,true))
		var votes:Array=live.get("challenge_votes",[])
		if votes.size()>=2:
			talk.add_child(_label("Голоса чата: за %s · против %s"%[_number(int(votes[0])),_number(int(votes[1]))],13,SUB,false,true))
	var able:=bool(live.get("can_respond",round_count<4))
	var tools:=_card(root,_panel("efir"))
	_heading(tools,"Ответить зрителям",accent)
	var buttons:=_choices_flow(tools)
	for choice in _choices(data,"respond"):
		var key:=str(choice.get("id",""))
		if key in ["challenge","decline"] and challenge!="offered": continue
		_act(buttons,str(choice.get("title",key)),"respond",key,action,accent,false,able)
	tools.add_child(_label("Сменить тему",14,SUB,true))
	var current:=str(live.get("topic",""))
	var topics:=_choices_flow(tools)
	for choice in _choices(data,"topic"):
		var key:=str(choice.get("id",""))
		_act(topics,str(choice.get("title",key)),"topic",key,action,accent,key==current,able and key!=current)
	_act(tools,"Завершить эфир","end",null,action,accent,true,round_count>0)
	if round_count==0:tools.add_child(_label("Сначала сделай хотя бы одно действие в эфире.",13,SUB,false,true))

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

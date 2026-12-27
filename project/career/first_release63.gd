extends RefCounted
## Guide only: it never advances a minute, creates a draft or settles rewards.
## All actions below navigate to actual editor / stats pages.
static func draw(pc,s:Dictionary)->void:
	var p:Dictionary=pc.life.s.profile
	if not p.has("economy63"):return # Existing saves keep their original first-launch experience.
	if not bool(p.get("guide63",false)):
		if pc._page=="home":
			var show_again:Button=pc._button(pc._main,"Показать маршрут «Первый выпуск»",func():toggle(pc,true))
			show_again.name="FirstReleaseShow"
		return
	var card:Control=pc._card(pc._main,Color("#324649"),10)
	card.name="FirstReleaseGuide"
	var row:Control=pc._row(card,7)
	var col:Control=pc._col(row,4)
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var publications:Array=s.get("publications",[])
	var copy:=step_text(s)
	var title:Label=pc._bold(pc._txt(col,copy[0],19,Color("#abefd4")))
	title.name="FirstReleaseTitle"
	pc._txt(col,copy[1],16,pc.LIGHT)
	var tabs:Control=pc._row(col,8)
	if not publications.is_empty():
		pc._button(tabs,"Открыть аналитику",pc._navigate.bind("stats"),true)
	elif pc._page!="create":
		pc._button(tabs,"Открыть видеостудию",pc._navigate.bind("create"),true)
	var skip:Button=pc._button(tabs,"Скрыть маршрут",func():toggle(pc,false))
	skip.name="FirstReleaseSkip"
	if not publications.is_empty():
		pc._txt(col,pc.channel.next_release_hint(),15,pc.MUTED)

static func toggle(pc,visible:bool)->void:
	var old:bool=pc.life.s.profile.get("guide63",false)
	pc.life.s.profile.guide63=visible
	if pc.life.autosave and not pc.life.save_game():
		pc.life.s.profile.guide63=old
		pc._notice="Не удалось сохранить выбор."
		pc._bad=true
	pc._content.call_deferred(false)

static func step_text(s:Dictionary)->Array:
	var publications:Array=s.get("publications",[])
	if not publications.is_empty():
		var v:Dictionary=publications[0] # Desktop summary is newest first.
		return ["Выпуск в эфире · «%s»" % v.title,"Просмотры: %d   ·   Подписки: +%d   ·   Доход с просмотров: %d ₽"%[v.views,v.subscribers,v.income]]
	if str(s.get("name","")).is_empty():return ["Первый выпуск · 1/6","Придумай название канала. Доход начнётся только после настоящей публикации."]
	var draft:Dictionary=s.get("draft",{})
	if draft.is_empty():return ["Первый выпуск · 2/6","Выбери тему и идею. Короткий разговорный ролик можно снять со стартовым комплектом."]
	var phase:String=str(draft.get("stage","prepare"))
	var position:int=["prepare","record","edit","publish"].find(phase)+3
	var tip:String={"prepare":"Собери план: выбери степень подготовки и начни работу.","record":"Выбери план кадра и запиши материал.","edit":"Выбери темп монтажа и дождись готовности ролика.","publish":"Дай ролику название, выбери обложку и опубликуй выпуск."}.get(phase,"Открой черновик.")
	if not s.get("work",{}).is_empty():tip="Уже в работе: "+str(s.work.get("label",""))+". Следующий шаг откроется после завершения."
	return ["Первый выпуск · %d/6" % position,tip]

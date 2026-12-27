extends VBoxContainer
## In-memory UI only. Codes are read from the clipboard only on request.
signal imported
signal focus_requested(target: Control)

const THEME := preload("res://ui57_system_theme.gd")
# Keep in step with the portable codec. Reject oversized clipboard input
# before assigning it to the editor (which could otherwise lay it all out).
const MAX_CODE_CHARS := 393216

var _life: RefCounted
var _screen := "home"
var _export_return := "home"
var _draft := ""
var _exported := ""
var _checked_code := ""
var _preview: Dictionary = {}
var _checked_replace := false
var _editor: TextEdit
var _status: Label
var _locked := false
var _generation := 0

func setup(life: RefCounted) -> void:
	_life = life
	name = "PortableTransferPanel"
	add_theme_constant_override("separation", 9)
	_render("home")

func first_focus() -> Control:
	for child in find_children("*", "Button", true, false):
		var b := child as Button
		if not b.disabled: return b
	return null

func back() -> bool:
	if _locked: return true
	# On Android the first Back can just close the on-screen keyboard.
	if is_instance_valid(_editor) and _editor.has_focus() and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) and DisplayServer.virtual_keyboard_get_height() > 0:
		_editor.release_focus()
		DisplayServer.virtual_keyboard_hide()
		return true
	match _screen:
		"export":
			_exported = ""
			_render(_export_return)
		"import":
			_draft = ""
			_render("home")
		"review":
			_checked_code = ""
			_preview.clear()
			_render("import")
		"home":
			return false
	return true

func restart_failed() -> void:
	_status_text("Прогресс записан. Полностью закрой игру и открой её снова.", false)

func _has_progress() -> bool:
	if not is_instance_valid(_life): return false
	var state: Variant = _life.get("s")
	return state is Dictionary and bool(state.get("profile", {}).get("created", false))

func _existing_save() -> bool:
	if not is_instance_valid(_life): return false
	var path := str(_life.get("save_path"))
	return _has_progress() or (not path.is_empty() and (FileAccess.file_exists(path + ".a") or FileAccess.file_exists(path + ".b")))

func _call(method: StringName, args: Array = []) -> Dictionary:
	if not is_instance_valid(_life) or not _life.has_method(method):
		return {"ok": false, "message": "Перенос сохранения недоступен."}
	var result: Variant = _life.callv(method, args)
	return result if result is Dictionary else {"ok": false, "message": "Не удалось выполнить перенос."}

func _render(which: String) -> void:
	_generation += 1
	_screen = which
	_editor = null
	_status = null
	for child in get_children():
		remove_child(child)
		child.queue_free()
	match which:
		"home":
			_text(self, "Код переносит прогресс на другое устройство. На обоих нужна версия игры с переносом сохранений.", 19, THEME.MUTED)
			var export_btn := _action(self, "PortableExport", "Экспортировать сохранение", _open_export.bind("home"), true)
			export_btn.disabled = not _has_progress()
			_action(self, "PortableImport", "Импортировать сохранение", _render.bind("import"))
			_text(self, "Пока нет сохранения для экспорта." if export_btn.disabled else "Перед заменой прогресса сохрани копию текущего кода.", 16, THEME.MUTED)
		"export":
			_text(self, "Код текущего сохранения", 22, THEME.PAPER, true)
			_text(self, "Скопируй код и сохрани его в надёжном месте. Его можно выделить и скопировать вручную.", 16, THEME.MUTED)
			_code_field(_exported, false)
			var actions := _row()
			_action(actions, "PortableCopy", "Скопировать код", _copy_code, true)
			_action(actions, "PortableSelect", "Выделить код", _select_code)
		"import":
			_text(self, "Вставь код с другого устройства. Сначала игра проверит его и покажет, что будет перенесено.", 17, THEME.MUTED)
			_code_field(_draft, true)
			var actions := _row()
			_action(actions, "PortablePaste", "Вставить из буфера", _paste)
			_action(actions, "PortableCheck", "Проверить код", _inspect, true)
		"review":
			_text(self, "Проверь сохранение", 22, THEME.PAPER, true)
			var preview := PanelContainer.new()
			preview.name = "PortablePreview"
			var skin := THEME.plaque(THEME.SECOND, THEME.EDGE, 16)
			for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
				skin.set_content_margin(side, 10)
			preview.add_theme_stylebox_override("panel", skin)
			add_child(preview)
			var details := VBoxContainer.new()
			details.add_theme_constant_override("separation", 2)
			preview.add_child(details)
			_text(details, str(_preview.get("name", "Персонаж")).left(64), 21, THEME.PAPER, true)
			_text(details, "День %d  ·  %s  ·  %d ₽" % [int(_preview.get("day", 1)), str(_preview.get("clock", "")), int(_preview.get("cash", 0))], 18, THEME.MINT)
			var warning := "Игра загрузит этот прогресс и вернётся на главный экран."
			if _checked_replace:
				warning = "Текущий прогресс будет заменён. Перед этим сохрани его код." if _has_progress() else "На устройстве есть файл сохранения. Он будет заменён."
			_text(self, warning, 17, THEME.CORAL if _checked_replace else THEME.MUTED)
			if _checked_replace and _has_progress():
				_action(self, "PortableBackup", "Сохранить код текущего прогресса", _open_export.bind("review"))
			_action(self, "PortableReplace", "Заменить прогресс" if _checked_replace else "Импортировать", _install, not _checked_replace)
		"done":
			_text(self, "Прогресс импортирован", 23, THEME.PAPER, true)
	_status = _text(self, "", 16, THEME.MINT)
	_status.name = "PortableStatus"
	_status.hide()
	var target := first_focus()
	if target != null: focus_requested.emit(target)

func _text(parent: Control, message: String, px: int, color: Color, bold := false) -> Label:
	var n := Label.new()
	n.text = message
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.add_theme_font_size_override("font_size", px)
	n.add_theme_color_override("font_color", color)
	if bold: n.add_theme_font_override("font", THEME.title_font(ThemeDB.fallback_font))
	parent.add_child(n)
	return n

func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	return row

func _action(parent: Control, node_id: String, caption: String, callback: Callable, primary := false) -> Button:
	var btn := Button.new()
	btn.name = node_id
	btn.text = caption
	btn.custom_minimum_size.y = 48
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 17)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	THEME.button(btn, primary, 15, true)
	if node_id == "PortableReplace" and not primary:
		var warning := THEME.plaque(Color("#633947"), THEME.CORAL, 15)
		for state in ["normal", "hover", "pressed"]:
			var skin := warning.duplicate() as StyleBoxFlat
			if state == "hover": skin.bg_color = skin.bg_color.lightened(.11)
			elif state == "pressed": skin.bg_color = skin.bg_color.darkened(.13)
			btn.add_theme_stylebox_override(state, skin)
	parent.add_child(btn)
	var origin: WeakRef = weakref(btn)
	var generation := _generation
	# Native Button release must finish before a page removes its controls.
	btn.pressed.connect(func(): _dispatch_action.call_deferred(origin, generation, callback))
	return btn

func _dispatch_action(origin: WeakRef, generation: int, callback: Callable) -> void:
	if _locked or generation != _generation or not is_inside_tree() or not is_visible_in_tree(): return
	var btn := origin.get_ref() as Button
	if not is_instance_valid(btn) or not btn.is_inside_tree() or not btn.is_visible_in_tree() or btn.disabled: return
	if callback.is_valid(): callback.call()

func _code_field(value: String, editable: bool) -> void:
	_editor = TextEdit.new()
	_editor.name = "PortableCode"
	_editor.text = value
	_editor.editable = editable
	_editor.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_editor.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_editor.placeholder_text = "Код сохранения"
	_editor.tooltip_text = "Код сохранения"
	_editor.custom_minimum_size.y = 137
	_editor.add_theme_font_size_override("font_size", 16)
	_editor.add_theme_color_override("font_color", THEME.PAPER)
	_editor.add_theme_color_override("font_readonly_color", THEME.PAPER)
	_editor.add_theme_color_override("font_placeholder_color", THEME.MUTED)
	_editor.add_theme_color_override("selection_color", THEME.EDGE)
	_editor.add_theme_color_override("caret_color", THEME.MINT)
	for key in ["normal", "read_only"]:
		var panel := THEME.plaque(THEME.DEEP, THEME.EDGE, 12)
		for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			panel.set_content_margin(side, 8)
		_editor.add_theme_stylebox_override(key, panel)
	_editor.add_theme_stylebox_override("focus", THEME.plaque(Color.TRANSPARENT, THEME.MINT, 12, 2))
	add_child(_editor)
	if editable:
		_editor.text_changed.connect(func():
			if _screen != "import" or not is_instance_valid(_editor): return
			if _editor.text.length() > MAX_CODE_CHARS:
				_editor.text = _draft
				_status_text("Код слишком длинный. Вставь полный код из игры, без лишнего текста.", false)
				return
			_draft = _editor.text
		)

func _open_export(return_to: String) -> void:
	var result := _call(&"export_portable_save")
	if not bool(result.get("ok", false)):
		_status_text(str(result.get("message", "Не удалось экспортировать сохранение.")), false)
		return
	_exported = str(result.get("text", ""))
	if _exported.is_empty() or _exported.length() > MAX_CODE_CHARS:
		_status_text("Не удалось подготовить код сохранения.", false)
		return
	_export_return = return_to
	_render("export")

func _copy_code() -> void:
	# Leave Android Binder well below its shared IPC ceiling (UTF-16).
	if OS.has_feature("android") and _exported.length() > 131072:
		_status_text("Код слишком длинный для буфера Android. Скопируй его вручную частями и вставь по порядку.", false)
		return
	if not _exported.is_empty() and DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(_exported)
		if DisplayServer.clipboard_get() == _exported:
			_status_text("Код скопирован. Сохрани его или отправь себе.", true)
			return
	_select_code()
	_status_text("Буфер недоступен. Код выделен для ручного копирования.", false)

func _select_code() -> void:
	if not is_instance_valid(_editor): return
	_editor.grab_focus()
	_editor.select_all()

func _paste() -> void:
	if not is_instance_valid(_editor): return
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		_status_text("Буфер недоступен. Введи или вставь код в поле вручную.", false)
		return
	var code := DisplayServer.clipboard_get()
	if code.strip_edges().is_empty():
		_status_text("Буфер обмена пуст. Скопируй код на другом устройстве и попробуй снова.", false)
		return
	if code.length() > MAX_CODE_CHARS:
		_status_text("Код слишком длинный. Скопируй только код сохранения.", false)
		return
	_draft = code
	_editor.text = code
	_status_text("Код вставлен. Нажми «Проверить код».", true)

func _inspect() -> void:
	if not is_instance_valid(_editor): return
	var candidate := _editor.text
	if candidate.strip_edges().is_empty():
		_status_text("Сначала вставь код сохранения.", false)
		return
	if candidate.length() > MAX_CODE_CHARS:
		_status_text("Код слишком длинный.", false)
		return
	var result := _call(&"inspect_portable_save", [candidate])
	if not bool(result.get("ok", false)) or not result.get("preview") is Dictionary:
		_status_text(str(result.get("message", "Не удалось проверить код.")), false)
		return
	_draft = candidate
	_checked_code = candidate
	_checked_replace = _existing_save()
	_preview = result.preview.duplicate(true)
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD): DisplayServer.virtual_keyboard_hide()
	_render("review")

func _install() -> void:
	if _screen != "review" or _checked_code.is_empty(): return
	# The candidate cannot change on the confirmation page, even if the
	# clipboard changes. The backend validates the exact inspected code again.
	_locked = true
	var result := _call(&"import_portable_save", [_checked_code, _checked_replace])
	if not bool(result.get("ok", false)):
		_locked = false
		if not _checked_replace and bool(result.get("needs_confirmation", false)):
			_checked_replace = true
			_render("review")
		_status_text(str(result.get("message", "Не удалось импортировать. Текущий прогресс не изменён.")), false)
		return
	_draft = ""
	_checked_code = ""
	_exported = ""
	_preview.clear()
	_render("done")
	_status_text("Открываю главный экран с новым прогрессом.", true)
	imported.emit()

func _status_text(message: String, ok: bool) -> void:
	if not is_instance_valid(_status): return
	_status.text = message.left(250)
	_status.add_theme_color_override("font_color", THEME.MINT if ok else THEME.CORAL)
	_status.show()

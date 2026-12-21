extends SceneTree
## Offline converter for A/B files already exported or backed up by the player.
## godot --headless --path project --script ../tools/portable_save57.gd --
##   out=/abs/atelier-code.txt /abs/atelier_life56.a [/abs/atelier_life56.b]
const Life = preload("res://career/life.gd")

func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or args.size()>3 or not args[0].begins_with("out="):
		printerr("Укажи новый out=/полный/путь.txt и один или два файла .a/.b из одной карьеры.")
		quit(2)
		return
	var output:=args[0].trim_prefix("out=")
	if not output.is_absolute_path() or FileAccess.file_exists(output) or DirAccess.dir_exists_absolute(output):
		printerr("Нужен новый выходной файл с абсолютным путём. Существующий файл не заменяется.")
		quit(2)
		return
	var life=Life.new()
	var newest:=PackedByteArray()
	var revision:=0
	for path in args.slice(1):
		if not path.is_absolute_path() or (not path.ends_with(".a") and not path.ends_with(".b")):
			printerr("Разрешены только явно указанные локальные файлы .a/.b с абсолютным путём.")
			quit(2)
			return
		var f:=FileAccess.open(path,FileAccess.READ)
		if f==null:
			printerr("Не удалось прочитать указанный файл: ",path.get_file())
			continue
		var size:=f.get_length()
		if size<36 or size>Life.MAX_SAVE_BYTES:
			f.close()
			printerr("Неверный размер файла: ",path.get_file())
			continue
		var encoded:=f.get_buffer(size)
		f.close()
		var result:Dictionary=life.portable_backup_snapshot(encoded)
		if not result.ok:
			printerr("Неподдерживаемый или повреждённый файл: ",path.get_file())
			continue
		if int(result.revision)>revision:
			newest=encoded
			revision=int(result.revision)
	if newest.is_empty():
		printerr("Не найдено ни одного пригодного сохранения.")
		quit(3)
		return
	var code:Dictionary=life.portable_code_from_backup(newest)
	if not code.ok:
		printerr(code.message)
		quit(4)
		return
	var out:=FileAccess.open(output,FileAccess.WRITE)
	if out==null:
		printerr("Не удалось записать новый файл с кодом.")
		quit(5)
		return
	out.store_string(code.text)
	out.flush()
	var status:=out.get_error()
	out.close()
	if status!=OK:
		printerr("Запись кода не завершена. Исходные файлы не изменены.")
		quit(5)
		return
	print("Код записан в ",output.get_file(),". Исходные файлы не изменены.")
	quit()

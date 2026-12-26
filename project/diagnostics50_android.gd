extends RefCounted
## Offline Android diagnostics/export bridge for the stock Godot 4.5.1 template.
## Desktop and headless: no Android calls, unavailable measurements return null.
## Documented inputs: report name is a simple .json filename, payload UTF-8 JSON.

const REPORT_FOLDER := "Download/BloggerLife-Atelier/"
const REPORT_MIME := "application/json"
const REPORT_CACHE := "user://diagnostics54/share"
const GRANT_READ := 1  # Intent.FLAG_GRANT_READ_URI_PERMISSION, no broad storage grant.

static func _runtime() -> Object:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):
		return null
	return Engine.get_singleton("AndroidRuntime")

static func _failed_java() -> bool:
	return JavaClassWrapper.get_exception() != null

static func _safe_name(value: String) -> String:
	if value.length() < 6 or value.length() > 112 or not value.ends_with(".json") or value.begins_with("."):
		return ""
	# Web/Android providers do not all allow the same filenames. The caller
	# uses timestamped ASCII names; reject paths and control characters.
	const ACCEPT := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_."
	for ch in value:
		if ACCEPT.find(ch) < 0:
			return ""
	return value

# Android *package* is not application/config/name (the latter also keys legacy saves).
static func package_id() -> Variant:
	var runtime := _runtime()
	if runtime==null:return null
	var context: Variant =runtime.call("getApplicationContext")
	if context==null or _failed_java():return null
	var value: Variant=context.getPackageName()
	if _failed_java() or typeof(value)!=TYPE_STRING or str(value).strip_edges().is_empty():return null
	return value

static func sdk_level() -> int:
	if _runtime() == null:
		return 0
	var api: Variant = JavaClassWrapper.wrap("android.os.Build$VERSION")
	if api == null or _failed_java():
		return 0
	var v: Variant = api.get("SDK_INT")
	return int(v) if typeof(v) == TYPE_INT else 0

static func process_memory(timing: Variant = null) -> Variant:
	if _runtime() == null:
		return null
	var debug: Variant = JavaClassWrapper.wrap("android.os.Debug")
	var memory_type: Variant = JavaClassWrapper.wrap("android.os.Debug$MemoryInfo")
	if debug == null or memory_type == null or _failed_java():
		return null
	# Godot's wrapper names nested constructors from the full basename,
	# e.g. Debug$MemoryInfo, not the Java reflection getSimpleName().
	var memory: Variant = memory_type.call("Debug$MemoryInfo")
	if memory == null or _failed_java():
		return null
	if timing is Dictionary:
		# Bracket the JNI call itself; the caller brackets the full PSS
		# transaction including construction, exception checks and getTotalPss.
		var start_us := Time.get_ticks_usec()
		debug.getMemoryInfo(memory)
		var end_us := Time.get_ticks_usec()
		timing["get_memory_info_us"] = end_us - start_us
	else:
		debug.getMemoryInfo(memory)
	if _failed_java():
		return null
	var pss: Variant = memory.getTotalPss()
	return int(pss) if not _failed_java() and typeof(pss) == TYPE_INT and int(pss) > 0 else null

static func _present_string(value: Variant) -> Variant:
	if typeof(value) != TYPE_STRING:
		return null
	var s: String = str(value).strip_edges()
	return s if not s.is_empty() and s.to_lower() != "unknown" else null

# Called at session start/end only. Mode dimensions are Android's active display
# mode (usually natural orientation), NOT proof of panel-native dimensions.
static func display_snapshot() -> Dictionary:
	var out := {"display_mode_px":null,"display_mode_refresh_hz":null,"android_window_bounds_px":null}
	var runtime := _runtime()
	if runtime == null: return out
	var activity: Variant = runtime.call("getActivity")
	if activity == null or _failed_java(): return out
	var wm: Variant = activity.getWindowManager()
	if wm == null or _failed_java(): return out
	var display: Variant = wm.getDefaultDisplay()
	if display != null and not _failed_java():
		var mode: Variant = display.getMode()
		if mode != null and not _failed_java():
			var w: Variant = mode.getPhysicalWidth()
			var h: Variant = mode.getPhysicalHeight()
			var hz: Variant = mode.getRefreshRate()
			if not _failed_java() and typeof(w)==TYPE_INT and typeof(h)==TYPE_INT and int(w)>0 and int(h)>0:
				out.display_mode_px = [int(w),int(h)]
				if hz!=null and is_finite(float(hz)) and float(hz)>0.0: out.display_mode_refresh_hz = float(hz)
	if sdk_level() >= 30:
		var metrics: Variant = wm.getCurrentWindowMetrics()
		if metrics != null and not _failed_java():
			var bounds: Variant = metrics.getBounds()
			if bounds != null and not _failed_java():
				var w: Variant = bounds.width()
				var h: Variant = bounds.height()
				if not _failed_java() and typeof(w)==TYPE_INT and typeof(h)==TYPE_INT and int(w)>0 and int(h)>0: out.android_window_bounds_px = [int(w),int(h)]
	return out

static func device_metrics(include_pss: bool = false) -> Dictionary:
	var result := {
		"device_model": null, "device_manufacturer": null, "os_version": null, "android_sdk": null,
		"soc_model": null, "soc_manufacturer": null, "ram_pss_kib": null, "ram_total_bytes": null,
		"battery_percent": null, "battery_temperature_c": null, "android_thermal_status": null,
	}
	var runtime := _runtime()
	if runtime == null:
		return result
	var api: Variant = JavaClassWrapper.wrap("android.os.Build$VERSION")
	var build: Variant = JavaClassWrapper.wrap("android.os.Build")
	if api == null or build == null or _failed_java():
		return result
	var sdk := sdk_level()
	result["device_model"] = _present_string(build.get("MODEL"))
	result["device_manufacturer"] = _present_string(build.get("MANUFACTURER"))
	result["os_version"] = _present_string(api.get("RELEASE"))
	result["android_sdk"] = sdk if sdk > 0 else null
	if sdk >= 31:
		result["soc_model"] = _present_string(build.get("SOC_MODEL"))
		result["soc_manufacturer"] = _present_string(build.get("SOC_MANUFACTURER"))
	if include_pss: result["ram_pss_kib"] = process_memory()
	var os_memory := OS.get_memory_info()
	var physical := int(os_memory.get("physical", 0))
	if physical > 0:
		result["ram_total_bytes"] = physical
	var context: Variant = runtime.call("getApplicationContext")
	if context == null or _failed_java():
		return result
	var filter_api: Variant = JavaClassWrapper.wrap("android.content.IntentFilter")
	if filter_api != null and not _failed_java():
		# ACTION_BATTERY_CHANGED is a protected, sticky system broadcast.
		# Null receiver reads the already available value; nothing registered.
		var filter: Variant = filter_api.IntentFilter("android.intent.action.BATTERY_CHANGED")
		if filter != null and not _failed_java():
			var battery: Variant = context.registerReceiver(null, filter)
			if battery != null and not _failed_java():
				var level := int(battery.getIntExtra("level", -1))
				var scale := int(battery.getIntExtra("scale", -1))
				var temp := int(battery.getIntExtra("temperature", -999))
				if 0 <= level and level <= scale and scale > 0:
					result["battery_percent"] = 100.0 * float(level) / float(scale)
				if -600 < temp and temp < 1400:
					result["battery_temperature_c"] = float(temp) / 10.0
	if sdk >= 29:
		var power: Variant = context.getSystemService("power")
		if power != null and not _failed_java():
			var status: Variant = power.getCurrentThermalStatus()
			if not _failed_java() and typeof(status) == TYPE_INT and 0 <= int(status) and int(status) <= 6:
				result["android_thermal_status"] = int(status)
	return result

static func _write_uri(resolver: Variant, uri: Variant, bytes: PackedByteArray) -> bool:
	var stream: Variant = resolver.openOutputStream(uri, "w")
	if stream == null or _failed_java():
		return false
	stream.write(bytes, 0, bytes.size())
	var failed_write := _failed_java()
	stream.close()
	var failed_close := _failed_java()
	return not failed_write and not failed_close

static func save_report(file_name: String, payload: String) -> String:
	var runtime := _runtime()
	var clean := _safe_name(file_name)
	if runtime == null or clean.is_empty() or payload.is_empty() or sdk_level() < 29:
		return ""
	var context: Variant = runtime.call("getApplicationContext")
	if context == null or _failed_java():
		return ""
	var resolver: Variant = context.getContentResolver()
	if resolver == null or _failed_java():
		return ""
	var downloads: Variant = JavaClassWrapper.wrap("android.provider.MediaStore$Downloads")
	var values_api: Variant = JavaClassWrapper.wrap("android.content.ContentValues")
	if downloads == null or values_api == null or _failed_java():
		return ""
	var collection: Variant = downloads.getContentUri("external_primary")
	if collection == null or _failed_java():
		return ""
	var values: Variant = values_api.ContentValues()
	if values == null or _failed_java():
		return ""
	values.put("_display_name", clean)
	values.put("mime_type", REPORT_MIME)
	values.put("relative_path", REPORT_FOLDER)
	# SQLite coerces these string numbers at write; avoids Java wrapper
	# overload ambiguity between boxed Byte/Integer/Long wrappers.
	values.put("is_pending", "1")
	if _failed_java():
		return ""
	var uri: Variant = resolver.insert(collection, values)
	if uri == null or _failed_java():
		return ""
	if not _write_uri(resolver, uri, payload.to_utf8_buffer()):
		resolver.delete(uri, "", PackedStringArray())
		return ""
	var publish: Variant = values_api.ContentValues()
	publish.put("is_pending", "0")
	var updated: Variant = resolver.update(uri, publish, "", PackedStringArray())
	if _failed_java() or typeof(updated) != TYPE_INT or int(updated) < 1:
		resolver.delete(uri, "", PackedStringArray())
		return ""
	# Providers can rename duplicates. Use their actual displayed name.
	var report_name := clean
	var cursor: Variant = resolver.query(uri, PackedStringArray(["_display_name"]), "", PackedStringArray(), "")
	if cursor != null and not _failed_java():
		if bool(cursor.moveToFirst()) and not _failed_java():
			var suggested := str(cursor.getString(0)).get_file()
			if not suggested.is_empty() and not _failed_java():
				report_name = suggested
		cursor.close()
	return REPORT_FOLDER + report_name

static func _store_at_dialog_path(path: String, bytes: PackedByteArray) -> bool:
	if path.begins_with("content://"):
		var runtime := _runtime()
		if runtime == null:
			return false
		var context: Variant = runtime.call("getApplicationContext")
		if context == null or _failed_java():
			return false
		var resolver: Variant = context.getContentResolver()
		var uri_api: Variant = JavaClassWrapper.wrap("android.net.Uri")
		if resolver == null or uri_api == null or _failed_java():
			return false
		var uri: Variant = uri_api.parse(path)
		return uri != null and not _failed_java() and _write_uri(resolver, uri, bytes)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(bytes)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok

static func request_report_file(file_name: String, payload: String, done: Callable) -> bool:
	var clean := _safe_name(file_name)
	if _runtime() == null or clean.is_empty() or payload.is_empty() or not done.is_valid():
		return false
	if not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		return share_report(clean, payload, done)
	var err := DisplayServer.file_dialog_show("Сохранить отчёт", "", clean, false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE,
		PackedStringArray(["*.json;JSON;application/json"]),
		func(accepted: bool, paths: PackedStringArray, _filter: int) -> void:
			if not done.is_valid():
				return
			if not accepted or paths.is_empty():
				done.call("")
				return
			var path := paths[0]
			if _store_at_dialog_path(path, payload.to_utf8_buffer()):
				done.call(path if not path.begins_with("content://") else "Выбранная папка Android / " + clean)
			else:
				done.call("")
	)
	return err == OK or share_report(clean, payload, done)

static func share_report(file_name: String, payload: String, done: Callable) -> bool:
	var clean := _safe_name(file_name)
	var runtime := _runtime()
	if runtime == null or clean.is_empty() or payload.is_empty() or not done.is_valid():
		return false
	# Use Android's manifest FileProvider on one private file only; no storage
	# permission. Keep the report after opening the sheet because receiving
	# apps can open its granted URI asynchronously.
	var dir := ProjectSettings.globalize_path(REPORT_CACHE)
	var mk_dir := DirAccess.make_dir_recursive_absolute(dir)
	if mk_dir != OK and mk_dir != ERR_ALREADY_EXISTS:
		return false
	var path := dir.path_join(clean)
	if not _store_at_dialog_path(path, payload.to_utf8_buffer()):
		return false
	var context: Variant = runtime.call("getApplicationContext")
	var activity: Variant = runtime.call("getActivity")
	if context == null or activity == null or _failed_java():
		return false
	var file_api: Variant = JavaClassWrapper.wrap("java.io.File")
	var provider: Variant = JavaClassWrapper.wrap("androidx.core.content.FileProvider")
	var intent_api: Variant = JavaClassWrapper.wrap("android.content.Intent")
	var clip_api: Variant = JavaClassWrapper.wrap("android.content.ClipData")
	if file_api == null or provider == null or intent_api == null or clip_api == null or _failed_java():
		return false
	var file: Variant = file_api.File(path)
	var authority := str(context.getPackageName()) + ".fileprovider"
	var uri: Variant = provider.getUriForFile(context, authority, file)
	if uri == null or _failed_java():
		return false
	var send: Variant = intent_api.Intent("android.intent.action.SEND")
	if send == null or _failed_java():
		return false
	send.setType(REPORT_MIME)
	send.putExtra("android.intent.extra.STREAM", uri)
	if _failed_java():
		return false
	var clip: Variant = clip_api.newRawUri(clean, uri)
	if clip != null and not _failed_java():
		send.setClipData(clip)
	send.addFlags(GRANT_READ)
	var chooser: Variant = intent_api.createChooser(send, "Поделиться отчётом")
	if chooser == null or _failed_java():
		return false
	chooser.addFlags(GRANT_READ)
	var start := func() -> void:
		activity.startActivity(chooser)
		var ok := not _failed_java()
		if done.is_valid():
			done.call_deferred("Открыто меню «Поделиться»: " + clean if ok else "")
	var run_on_ui: Variant = runtime.call("createRunnableFromGodotCallable", start)
	if run_on_ui == null or _failed_java():
		return false
	activity.runOnUiThread(run_on_ui)
	return not _failed_java()

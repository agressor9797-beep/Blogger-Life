extends SceneTree
## World clock/channel integration, persistent HUD badge and ordinary phone input.
## Godot 4.5.1, --fixed-fps 60, empty disposable XDG_DATA_HOME.

var stage
var game
var failures: PackedStringArray = []
var count := 0

func _initialize() -> void: run.call_deferred()

func step(n := 5) -> void:
    for i in n: await process_frame

func check(passed: bool, label: String) -> void:
    count += 1
    if not passed: failures.append(label)

func tap(target: Control) -> bool:
    if not is_instance_valid(target) or not target.is_visible_in_tree(): return false
    var p := target.get_global_rect().get_center()
    if not root.get_visible_rect().has_point(p): return false
    for press in [true, false]:
        var event := InputEventScreenTouch.new()
        event.index = 0
        event.position = p
        event.pressed = press
        event.window_id = root.get_window_id()
        Input.parse_input_event(event)
        Input.flush_buffered_events()
        await step(3)
    await step(8)
    return true

func finish() -> void:
    print("MESSAGES_WORLD57_RESULT ", count, " checks, failures=", failures)
    if is_instance_valid(game): game.audio_session.director.shutdown()
    if is_instance_valid(stage): stage.queue_free()
    stage=null
    game=null
    await step(15)
    quit(0 if failures.is_empty() else 1)

func run() -> void:
    if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists("user://atelier_life56.a") or FileAccess.file_exists("user://atelier_life56.b"):
        printerr("MESSAGES_WORLD57 needs an empty XDG_DATA_HOME, never a player's career.")
        quit(2)
        return
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
    root.size = Vector2i(1280,720)
    Input.use_accumulated_input = false
    Input.emulate_mouse_from_touch = true
    stage=load("res://studio.tscn").instantiate()
    root.add_child(stage)
    await step()
    game=stage.career_game
    game.audio_session.title.play_requested.emit()
    await step()
    game.confirm_creation()
    await step()
    game.start_dialog.get_ok_button().pressed.emit()
    await step(12)
    var life=game.life
    var roam=game.roam
    check(is_instance_valid(roam),"disposable career starts in the actual apartment")
    if not is_instance_valid(roam):
        await finish()
        return
    life.real_seconds_per_game_hour=1.0e8
    var cash:=int(life.s.cash)
    life.s.career["name"]="Проверка канала"
    life.s.career["subscribers"]=99999
    life.advance_minutes(24 * 60, "idle")
    await step()
    check(int(life.s.cash)==cash, "arrival and game-time skips do not silently debit the wallet")
    check(not life.sms_thread("internet").is_empty() and not life.sms_thread("electricity").is_empty(),
        "both recurring services reach the phone through the real world clock")
    check(life.sms_thread("collab").is_empty(), "99,999 own subscribers does not trigger an invite")
    check(roam.hud.career_unread_messages==life.sms_unread_count() and roam.hud.career_unread_messages>=2,
        "readable persistent phone shortcut reflects arrived unread SMS")
    check(await tap(roam.hud.phone_button) and game.phone.visible,"ordinary phone shortcut still opens on actual touch")
    game.phone.close_phone()
    await step(25)
    life.s.career["subscribers"]=100000
    life.advance_minutes(5,"idle")
    await step()
    var invitation: Dictionary=life.sms_thread("collab")
    check(not invitation.is_empty(), "100,000 triggers the first invite without requiring an open phone")
    check(roam.hud.career_unread_messages==life.sms_unread_count(), "HUD updates when the invitation arrives")
    var inbox_size: int=life.sms_inbox().size()
    life.s.career["subscribers"]=99999
    life.advance_minutes(5,"idle")
    await step()
    life.s.career["subscribers"]=100080
    life.advance_minutes(5,"idle")
    await step()
    check(life.sms_inbox().size()==inbox_size and life.sms_thread("collab")==invitation,
        "subscriber loss and regrowth do not create another copy")
    var before_read: int=life.sms_unread_count()
    life.sms_mark_read("collab")
    await step()
    check(life.sms_unread_count()==before_read-1 and roam.hud.career_unread_messages==before_read-1,
        "read signal clears the corresponding persistent HUD indicator")
    check(int(life.s.cash)==cash,"opening and reading messages never charges cash")
    await finish()

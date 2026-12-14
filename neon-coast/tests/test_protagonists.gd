extends SceneTree
const Character = preload("res://scripts/character.gd")
const Career = preload("res://scripts/career.gd")
var failures: int = 0

func _initialize() -> void:
    call_deferred("run")

func check(condition: bool, message: String) -> void:
    if condition:
        print("PASS: ", message)
    else:
        failures += 1
        printerr("TEST FAIL: ", message)

func run() -> void:
    var save_path: String = "user://protagonist-ci-test.json"
    for suffix in ["", ".bak", ".tmp"]:
        var absolute: String = ProjectSettings.globalize_path(save_path + suffix)
        if FileAccess.file_exists(save_path + suffix):
            DirAccess.remove_absolute(absolute)

    var career = Career.new(save_path)
    career.avatar = "f08"
    check(career.save_game(), "MIA selection writes to the career save")
    var restored = Career.new(save_path)
    restored.load_game()
    check(restored.avatar == "f08", "MIA selection survives reload")
    restored.avatar = "m02"
    check(restored.save_game(), "NEITH selection writes to the career save")
    restored = Career.new(save_path)
    restored.load_game()
    check(restored.avatar == "m02", "NEITH selection survives reload")

    for avatar_id in ["m02", "f08"]:
        var female: bool = avatar_id == "f08"
        var person = Character.new()
        person.avatar = avatar_id
        person.outfit = "leroy_f" if female else "leroy_m"
        person.curvy = female
        person.athletic = not female
        root.add_child(person)
        await process_frame

        var name: String = "MIA" if female else "NEITH"
        check(person.animation != null, name + " creates an AnimationPlayer")
        check(person.animation.current_animation == "idle", name + " starts in idle")
        for clip in ["idle", "walk", "run", "crouch"]:
            check(person.animation.has_animation(clip), name + " has the " + clip + " clip")
            if person.animation.has_animation(clip):
                check(person.animation.get_animation(clip).get_track_count() > 0, name + " " + clip + " clip has bone tracks")

        person.move(2.0)
        check(person.animation.current_animation == "walk", name + " switches to walk")
        person.move(8.0)
        check(person.animation.current_animation == "run", name + " switches to run")
        person.set_crouch(1.0)
        person.move(0.0)
        check(person.animation.current_animation == "crouch", name + " switches to crouch")
        person.set_crouch(0.0)
        person.move(0.0)
        check(person.animation.current_animation == "idle", name + " returns to idle")
        check(person.punch_modifier.female == female and person.jump_modifier.female == female, name + " uses gender-specific punch and jump poses")
        person.queue_free()
        await process_frame

    for suffix in ["", ".bak", ".tmp"]:
        var absolute: String = ProjectSettings.globalize_path(save_path + suffix)
        if FileAccess.file_exists(save_path + suffix):
            DirAccess.remove_absolute(absolute)

    print("PROTAGONIST TEST RESULT: ", failures, " failure(s)")
    quit(1 if failures else 0)

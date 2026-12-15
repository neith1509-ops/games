extends SceneTree
const Character = preload("res://scripts/character.gd")
const OnFoot = preload("res://scripts/on_foot.gd")
const Models = preload("res://scripts/models.gd")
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
    # Exercise the real on-foot rig and crouch controller, not only the animation resource.
    var foot = OnFoot.new()
    root.add_child(foot)
    await process_frame
    foot.toggle_crouch()
    check(foot.crouched and is_equal_approx(foot.body_capsule.height, 1.12), "crouch lowers the collision capsule")
    check(foot.body_root is Node3D, "player placeholder is present")
    foot.toggle_crouch()
    check(not foot.crouched and is_equal_approx(foot.body_capsule.height, 1.72), "standing restores the full collision capsule")
    foot.queue_free()
    await process_frame

    # Tree builder requires a 3D world node, not the SceneTree root Window.
    var test_world := Node3D.new()
    root.add_child(test_world)
    # Trees must block the player only at the trunk; foliage stays non-physical.
    Models.tree(test_world, Vector3.ZERO, 6.0)
    var tree_collider: StaticBody3D = test_world.find_child("TreeTrunkCollision", true, false) as StaticBody3D
    check(tree_collider != null, "tree creates a dedicated trunk collider")
    if tree_collider != null:
        var trunk_shape := tree_collider.get_child(0) as CollisionShape3D
        check(trunk_shape != null and trunk_shape.shape is CylinderShape3D, "tree trunk collider uses a cylinder")

    var visual: Dictionary = Models.car(test_world, Color.RED, 0)
    check(visual.wheels.size() == 4, "placeholder vehicle has four animated wheels")

    test_world.queue_free()
    await process_frame

    # NPCs still use the shared rigs.
    var person = Character.new()
    person.avatar = "m01"
    person.curvy = false
    root.add_child(person)
    await process_frame
    for clip in ["idle", "walk", "run", "crouch"]:
        check(person.animation.has_animation(clip), "NPC rig has the " + clip + " clip")
    person.queue_free()
    await process_frame

    print("PROTAGONIST TEST RESULT: ", failures, " failure(s)")
    quit(1 if failures else 0)

extends CharacterBody3D
## Third-person on-foot controller with camera-relative movement and a small curb step.
const Character = preload("res://scripts/character.gd")
var enabled: bool = false
var walk_speed: float = 5.2
var run_speed: float = 8.0
var jump_velocity: float = 7.2
var turn_speed: float = 9.5
var body_root: Node3D
var body_collider: CollisionShape3D
var body_capsule: CapsuleShape3D
var crouched: bool = false
var facing_lock_timer: float = 0.0
var step_timer: float = 0.0
signal crouch_changed(is_crouched: bool)
signal jumped
signal footstep
signal punched
var avatar_id: String = "m02"
var interaction_state: String = ""
const MAX_STEP_HEIGHT: float = 0.38

func _ready() -> void:
    collision_layer = 4
    collision_mask = 1
    floor_snap_length = 0.48
    floor_max_angle = deg_to_rad(52.0)
    safe_margin = 0.025
    body_collider = CollisionShape3D.new()
    body_capsule = CapsuleShape3D.new()
    body_capsule.radius = 0.34
    body_capsule.height = 1.72
    body_collider.shape = body_capsule
    body_collider.position.y = 0.88
    add_child(body_collider)
    _build_visual()

func set_avatar(value: String) -> void:
    if value not in ["m01", "m02", "f01", "f03", "f08"]:
        value = "m02"
    if avatar_id == value and is_instance_valid(body_root):
        return
    avatar_id = value
    if is_inside_tree():
        _build_visual()

func _build_visual() -> void:
    if is_instance_valid(body_root):
        remove_child(body_root)
        body_root.queue_free()
    body_root = Character.new()
    body_root.avatar = avatar_id
    body_root.outfit = {"m02": "leroy_m", "f08": "leroy_f"}.get(avatar_id, "")
    body_root.curvy = avatar_id.begins_with("f")
    body_root.athletic = avatar_id.begins_with("m")
    add_child(body_root)

func toggle_crouch() -> void:
    if interaction_state != "":
        return
    crouched = not crouched
    body_capsule.height = 1.12 if crouched else 1.72
    body_collider.position.y = body_capsule.height * 0.5 + 0.02
    if is_instance_valid(body_root):
        body_root.set_crouch(1.0 if crouched else 0.0)
    crouch_changed.emit(crouched)

func play_punch(direction: Vector2 = Vector2.ZERO) -> void:
    if not enabled or interaction_state != "":
        return
    if is_instance_valid(body_root):
        body_root.play_punch(direction, crouched, not is_on_floor())
    punched.emit()

func set_interaction(value: String) -> void:
    interaction_state = "" if interaction_state == value else value
    if interaction_state != "" and crouched:
        crouched = false
        body_capsule.height = 1.72
        body_collider.position.y = 0.88
        if is_instance_valid(body_root): body_root.set_crouch(0.0)
    velocity = Vector3.ZERO
    if is_instance_valid(body_root):
        body_root.move(0.0)
        body_root.position = Vector3.ZERO
        body_root.rotation = Vector3.ZERO
        if interaction_state == "sofa":
            body_root.position.y = -0.28
            body_root.rotation.x = 0.10
        elif interaction_state == "bed":
            body_root.position.y = 0.42
            body_root.rotation.z = PI * 0.5
        elif interaction_state == "bathroom":
            body_root.rotation.y = PI

func _physics_process(delta: float) -> void:
    if not enabled or interaction_state != "":
        velocity = Vector3.ZERO
        if is_instance_valid(body_root): body_root.move(0.0)
        return

    # The camera orbit is world-aligned. Movement uses that same heading,
    # so turning the avatar never rotates the camera's movement frame.
    var main := get_parent()
    var yaw: float = float(main.get("camera_orbit_yaw")) if main != null else 0.0
    var camera_forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
    var camera_right := Vector3(cos(yaw), 0.0, -sin(yaw))
    var forward_input := Input.get_action_strength("accelerate") - Input.get_action_strength("brake")
    var side_input := Input.get_axis("left", "right")
    var direction := camera_forward * forward_input + camera_right * side_input
    # Sprint changes speed only while the movement stick/keys provide direction.
    # Pressing sprint with a neutral stick must never start auto-running.
    if direction.length() > 1.0:
        direction = direction.normalized()

    # Always-on Shift Lock: the avatar faces the camera heading while moving
    # laterally relative to it, rather than twisting toward every stick input.
    if facing_lock_timer > 0.0:
        facing_lock_timer = maxf(0.0, facing_lock_timer - delta)
    else:
        rotation.y = lerp_angle(rotation.y, atan2(-camera_forward.x, -camera_forward.z), minf(1.0, delta * turn_speed))

    var has_movement_input: bool = direction.length() > 0.08
    var sprinting: bool = Input.is_action_pressed("run") and has_movement_input and not crouched
    var move_speed: float = 1.55 if crouched else (run_speed if sprinting else walk_speed)
    velocity.x = direction.x * move_speed
    velocity.z = direction.z * move_speed

    # Step up small sidewalk lips only when the raised forward path is clear.
    if is_on_floor() and direction.length() > 0.08:
        var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
        var raised := global_transform
        raised.origin.y += MAX_STEP_HEIGHT
        if test_move(global_transform, motion) and not test_move(raised, motion):
            global_position.y += MAX_STEP_HEIGHT

    if Input.is_action_just_pressed("jump") and is_on_floor():
        # Stand before take-off so the shortened crouch capsule cannot clip the floor.
        if crouched:
            crouched = false
            body_capsule.height = 1.72
            body_collider.position.y = 0.88
            if is_instance_valid(body_root):
                body_root.set_crouch(0.0)
            crouch_changed.emit(false)
        velocity.y = jump_velocity
        jumped.emit()
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        velocity.y = -0.35

    move_and_slide()
    if is_instance_valid(body_root):
        var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
        body_root.move(horizontal_speed)
        body_root.set_airborne(not is_on_floor())
        # Subtle airborne body pose supplements the procedural jump pose and locomotion clips.
        var air_tilt: float = -0.12 if not is_on_floor() and velocity.y > 0.0 else (0.06 if not is_on_floor() else 0.0)
        body_root.rotation.x = lerpf(body_root.rotation.x, air_tilt, minf(1.0, delta * 8.0))
        if is_on_floor() and horizontal_speed > 1.0:
            step_timer -= delta
            if step_timer <= 0.0:
                footstep.emit()
                step_timer = 0.42 if horizontal_speed < run_speed * 0.8 else 0.31
        else:
            step_timer = 0.0

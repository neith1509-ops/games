extends CharacterBody3D
## The courier's collision and animation state are independent of the parked truck.
const CrouchPose = preload("res://scripts/courier_crouch.gd")
const MODEL = preload("res://assets/characters/courier.glb")
const RADIUS := 0.27
const STANDING_HEIGHT := 1.74
const CROUCH_HEIGHT := 1.38
const WALK_SPEED := 2.2
const JOG_SPEED := 4.0
const SPRINT_SPEED := 6.4
const CROUCH_SPEED := 1.35

var capsule := CapsuleShape3D.new()
var collider := CollisionShape3D.new()
var animations: AnimationPlayer
var crouch_pose: SkeletonModifier3D
var view_heading: float
var crouching := false
var current_clip := &""

func _ready() -> void:
    collision_layer = 4
    collision_mask = 3
    floor_snap_length = 0.2
    capsule.radius = RADIUS
    collider.shape = capsule
    add_child(collider)
    set_height(STANDING_HEIGHT)

    var visual := MODEL.instantiate() as Node3D
    visual.rotation.y = PI
    visual.scale = Vector3.ONE * 0.94
    add_child(visual)
    animations = visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
    var skeleton := visual.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    crouch_pose = CrouchPose.new()
    skeleton.add_child(crouch_pose)
    for clip in [&"idle", &"walk", &"run"]:
        animations.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
    play_clip(&"idle")

func set_height(height: float) -> void:
    capsule.height = height
    collider.position.y = height / 2.0

func play_clip(clip: StringName, rate: float = 1.0) -> void:
    if current_clip != clip:
        animations.play(clip, 0.16)
        current_clip = clip
    animations.speed_scale = rate

func _physics_process(delta: float) -> void:
    var input := Input.get_vector("left", "right", "accelerate", "brake")
    if Input.get_connected_joypads().size() > 0:
        var joypad: int = Input.get_connected_joypads()[0]
        var axis := Vector2(Input.get_joy_axis(joypad, JOY_AXIS_LEFT_X), Input.get_joy_axis(joypad, JOY_AXIS_LEFT_Y))
        if axis.length() > 0.2:
            input = axis.limit_length()
    var wants_crouch := Input.is_action_pressed("crouch")
    if wants_crouch and not crouching:
        crouching = true
        set_height(CROUCH_HEIGHT)
    elif not wants_crouch and crouching and has_headroom():
        crouching = false
        set_height(STANDING_HEIGHT)

    var sprinting := Input.is_action_pressed("boost") and not crouching
    var walking := Input.is_action_pressed("walk") or input.length() < 0.65
    var pace := SPRINT_SPEED if sprinting else (WALK_SPEED if walking else JOG_SPEED)
    if crouching:
        pace = CROUCH_SPEED
    var motion := Vector3(input.x, 0, input.y).rotated(Vector3.UP, view_heading)
    velocity.x = move_toward(velocity.x, motion.x * pace, delta * 20.0)
    velocity.z = move_toward(velocity.z, motion.z * pace, delta * 20.0)
    if motion.length_squared() > 0.02:
        rotation.y = lerp_angle(rotation.y, atan2(-motion.x, -motion.z), 1.0 - exp(-delta * 14.0))

    var jumping := is_on_floor() and Input.is_action_just_pressed("handbrake") and not crouching
    if jumping:
        velocity.y = 5.8
    elif not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        velocity.y = 0.0
    move_and_slide()

    var moving := Vector2(velocity.x, velocity.z).length() > 0.25
    crouch_pose.amount = lerpf(crouch_pose.amount, 1.0 if crouching else 0.0, 1.0 - exp(-delta * 16.0))
    if jumping or not is_on_floor():
        play_clip(&"run", 0.22 if velocity.y > 0 else 0.12)
    elif not moving:
        play_clip(&"idle")
    elif crouching:
        play_clip(&"walk", 0.65)
    elif sprinting:
        play_clip(&"run", 1.35)
    else:
        play_clip(&"walk" if walking else &"run")

func has_headroom() -> bool:
    var standing_shape := CapsuleShape3D.new()
    standing_shape.radius = RADIUS
    standing_shape.height = STANDING_HEIGHT - 0.05
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = standing_shape
    query.transform.origin = global_position + Vector3.UP * (STANDING_HEIGHT / 2.0 + 0.04)
    query.exclude = [get_rid()]
    query.collision_mask = collision_mask
    return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

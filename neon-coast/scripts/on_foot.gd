extends CharacterBody3D
## On-foot controller; visuals and animation live in character.gd.
const Character = preload("res://scripts/character.gd")
var enabled: bool = false
var walk_speed: float = 5.2
var turn_speed: float = 8.0
var body_root: Node3D
var avatar: String = "m01"

func _ready() -> void:
    collision_layer = 4
    collision_mask = 1
    floor_snap_length = 0.35
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.75
    collider.shape = capsule
    collider.position.y = 0.9
    add_child(collider)
    _create_body()

func _create_body() -> void:
    body_root = Character.new()
    body_root.avatar = avatar
    add_child(body_root)

func set_avatar(value: String) -> void:
    if value not in ["m01", "female"] or value == avatar:
        return
    avatar = value
    if is_instance_valid(body_root):
        remove_child(body_root)
        body_root.queue_free()
    _create_body()

func _physics_process(delta: float) -> void:
    if not enabled:
        velocity = Vector3.ZERO
        body_root.move(0.0)
        return
    var forward_input := Input.get_action_strength("accelerate") - Input.get_action_strength("brake")
    var side_input := Input.get_axis("left", "right")
    var direction := -global_transform.basis.z * forward_input + global_transform.basis.x * side_input
    direction.y = 0.0
    if direction.length() > 1.0:
        direction = direction.normalized()
    if direction.length() > 0.08:
        rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(1.0, delta * turn_speed))
    velocity.x = direction.x * walk_speed
    velocity.z = direction.z * walk_speed
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        velocity.y = -0.4
    move_and_slide()
    body_root.move(Vector2(velocity.x, velocity.z).length())

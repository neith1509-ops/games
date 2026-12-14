extends CharacterBody3D
## Lightweight procedural on-foot controller for the first playable character pass.
var enabled: bool = false
var walk_speed: float = 5.2
var turn_speed: float = 8.0
var body_root: Node3D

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
    body_root = Node3D.new()
    add_child(body_root)
    var torso := MeshInstance3D.new()
    var torso_mesh := CapsuleMesh.new()
    torso_mesh.radius = 0.34
    torso_mesh.height = 1.0
    torso.mesh = torso_mesh
    torso.position.y = 1.05
    torso.material_override = _material(Color("263e4b"))
    body_root.add_child(torso)
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.23
    head_mesh.height = 0.46
    head.mesh = head_mesh
    head.position.y = 1.72
    head.material_override = _material(Color("d5a47e"))
    body_root.add_child(head)
    var legs := MeshInstance3D.new()
    var legs_mesh := BoxMesh.new()
    legs_mesh.size = Vector3(0.55, 0.55, 0.3)
    legs.mesh = legs_mesh
    legs.position = Vector3(0, 0.38, 0)
    legs.material_override = _material(Color("202b35"))
    body_root.add_child(legs)

func _material(color: Color) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.82
    return mat

func _physics_process(delta: float) -> void:
    if not enabled:
        velocity = Vector3.ZERO
        return
    var forward_input := Input.get_action_strength("accelerate") - Input.get_action_strength("brake")
    var side_input := Input.get_axis("left", "right")
    var input_vector := Vector2(side_input, -forward_input)
    if input_vector.length() > 1.0:
        input_vector = input_vector.normalized()
    if input_vector.length() > 0.08:
        rotation.y = lerp_angle(rotation.y, atan2(-input_vector.x, -input_vector.y), minf(1.0, delta * turn_speed))
    var direction := -global_transform.basis.z * -forward_input + global_transform.basis.x * side_input
    direction.y = 0.0
    if direction.length() > 1.0:
        direction = direction.normalized()
    velocity.x = direction.x * walk_speed
    velocity.z = direction.z * walk_speed
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        velocity.y = -0.4
    move_and_slide()

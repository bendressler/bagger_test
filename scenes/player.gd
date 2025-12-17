extends CharacterBody3D

@onready var cam: Camera3D = $Camera3D

const SPEED := 10.0

func _ready() -> void:
	if is_multiplayer_authority():
		cam.make_current()
	else:
		# optional, but helps avoid surprises
		cam.current = false
	
func _physics_process(_delta: float) -> void:
	# Only the owning peer drives this player
	if !is_multiplayer_authority():
		return

	var dir := Vector3(
		Input.get_action_strength("right") - Input.get_action_strength("left"),
		0,
		Input.get_action_strength("back") - Input.get_action_strength("forward")
	).normalized()

	velocity = dir * SPEED
	move_and_slide()

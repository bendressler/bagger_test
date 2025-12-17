extends Node3D

class_name Grabber

@export var grab_action := "interact" # map to LMB in Input Map
@export var hold_lerp := 25.0     # 0 = snap, higher = smoother

@onready var ray := $GrabRay
@onready var hold_point := $HoldPoint

var held: Node3D = null
var held_body: RigidBody3D = null
var held_prev_freeze := false
var grab_request_item : Node3D
var moved_this_tick:bool = false
var last_pos : Vector3 = Vector3.ZERO

@onready var hit_marker: MeshInstance3D = $HitMarker


func get_player_body() -> CharacterBody3D:
	var n : Node3D = get_parent()
	while n != null:
		if n is CharacterBody3D:
			return n
		n = n.get_parent()
	return null

func _physics_process(delta: float) -> void:
	moved_this_tick = last_pos != global_position
	last_pos = global_position
	# If you're using one Player scene for all peers:
	if get_parent().has_method("is_multiplayer_authority") and !get_parent().is_multiplayer_authority():
		return
		
	if held != null:
		_update_hold(delta)
		if Input.is_action_just_released(grab_action):
			if !held.release_decided.is_connected(_release):
				held.release_decided.connect(_release,CONNECT_ONE_SHOT)
				print("GRABBER connected to release_decided")
			if(multiplayer.is_server()):
				held.server_release(1)
			else:	
				held.request_release.rpc_id(1)
		return

	if Input.is_action_just_pressed(grab_action):
		var target := _get_first_interactable()
		print("GRABBER target: ",target)
		if target != null and target.is_in_group("grabbable"):
			grab_request_item = target
			if !target.grab_decided.is_connected(_grab):
				target.grab_decided.connect(_grab,CONNECT_ONE_SHOT)
			if(multiplayer.is_server()):
				target.server_grab(1)
			else:
				print("GRABBER grab request")
				target.request_grab.rpc_id(1)
	if(moved_this_tick):
		TetherResolver.resolve_for_player(multiplayer.get_unique_id())

func _get_first_interactable() -> Node3D:
	ray.force_raycast_update()
	if !ray.is_colliding():
		print("ray not colliding")
		return null

	var collider : Node3D = ray.get_collider()
	if collider == null:
		print("collider null")
		return null
	print("ray colliding with: ", collider)
	# Collider might be a child (mesh/shape), so climb upward.
	var n: Node = collider
	while n != null:
		if n is Node3D and n.is_in_group("interactable"):
			return n as Node3D
		n = n.get_parent()

	return null

func _grab(ok: bool) -> void:	
	if(ok):
		held = grab_request_item
	else:
		grab_request_item = null
		return

	# Prototype: if it's a rigidbody, freeze it while held.
	held_body = held as RigidBody3D
	if held_body:
		held_prev_freeze = held_body.freeze
		#held_body.set_held_by(multiplayer.get_unique_id())
		
	var player := get_player_body()
	if player != null:
		player.add_collision_exception_with(held_body)
		print("exception added")

	# Snap once immediately
	held.global_transform = hold_point.global_transform

func _update_hold(delta: float) -> void:
	if held == null:
		return
	print("auth=", held.get_multiplayer_authority(), " holder=", held.holder_peer_id)
	if hold_lerp <= 0.0:
		held.global_transform = hold_point.global_transform
	else:
		held.global_position = held.global_position.lerp(hold_point.global_position, 1.0 - exp(-hold_lerp * delta))
		held.global_rotation = held.global_rotation.lerp(hold_point.global_rotation, 1.0 - exp(-hold_lerp * delta))

func _release(ok:bool) -> void:
	print("GRABBER TRYING TO RELEASE:",ok)
	if(!ok):
		return
	#if held == null:
		#return
	print("GRABBER released: ",held_body)	
	var player := get_player_body()
	if player != null:
		player.remove_collision_exception_with(held_body)
	
	held_body = null
	held = null
	
func _call_grabbable(target: Node, method: String) -> void:
	# Look for a child node called "Grabbable" first (component style)
	var comp := target.get_node_or_null("Grabbable")
	if comp != null and comp.has_method(method):
		comp.call(method, self)
		return

	# Otherwise allow the root itself to implement it
	if target.has_method(method):
		target.call(method, self)

extends Grabbable

class_name Connector

signal socketed_changed(socket:Node)

@export var connector_type: StringName = &"fuse"

var socketed_to: Socket = null

func is_socketed()->bool:
	return socketed_to != null

func set_socketed(socket: Socket) -> void:
	if socketed_to == socket:
		return
	socketed_to = socket
	socketed_changed.emit(socketed_to)
	update_physics_lock()

func freeze_for_socketed() -> void:
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	sleeping = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	print("CONNECTOR freezing for socket")
	
func unfreeze_from_socketed() -> void:
	freeze = false
	sleeping = false
	print("CONNECTOR unfreezing from socket, might not play nice with grabbing freeze")
	
func update_physics_lock() -> void:
	# Rule: socketed always wins
	if socketed_to != null:
		freeze = true
		sleeping = true
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		print("CONNECTOR socketed: true")
		return

	# Otherwise, normal physics
	super.update_physics_lock()

func server_try_socket_after_release() -> void:
	if !multiplayer.is_server():
		return
	# Already socketed? done.
	if is_socketed():
		return

	# Try for a few physics frames (helps with timing/teleport jitter)
	for i in range(6): # ~6 physics ticks
		await get_tree().physics_frame
		if is_socketed():
			return
		for s in get_tree().get_nodes_in_group("sockets"):
			var socket := s as Socket
			if socket == null:
				continue
			if socket.server_try_attach_if_overlapping(self):
				return

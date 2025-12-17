extends Node3D
class_name Socket

@export var socket_type: StringName = &"fuse"
@export var server_peer_id := 1

@onready var area: Area3D = $Area3D
@onready var snap_point: Node3D = $SnapPoint

var occupant: Connector = null
var inside := {} # instance_id -> Connector

func _ready() -> void:
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	
func _on_body_entered(body: Node) -> void:
	print("FUSE: body entered:",body)
	var c := _find_connector(body)
	if c == null:
		return

	inside[c.get_instance_id()] = c

	# Listen for "released while inside"
	# Bind the specific connector so we know which one changed.
	var cb := Callable(self, "_on_connector_held_changed").bind(c)
	if !c.held_changed.is_connected(cb):
		c.held_changed.connect(cb)

	_try_attach(c)
	
func _on_body_exited(body: Node) -> void:
	var c := _find_connector(body)
	if c == null:
		return
	inside.erase(c.get_instance_id())
	detach(c)

func _on_connector_held_changed(is_held: bool, c: Connector) -> void:
	if is_held:
		return
	# Released while still inside -> attempt attach
	if inside.has(c.get_instance_id()):
		_try_attach(c)

func _try_attach(c: Connector) -> void:
	if occupant != null:
		return
	if c.is_held():
		return
	if c.is_socketed():
		return
	if c.connector_type != socket_type:
		return

	# Multiplayer: only server decides the authoritative attach
	if multiplayer.has_multiplayer_peer() and !multiplayer.is_server():
		return

	call_deferred("_attach",c)

func _attach(c: Connector) -> void:
	occupant = c
	c.set_socketed(self)
	socket_set_occupant(c.get_path())
	print("FUSE frozen")
	# If you use authority transfer for held objects, give authority back to server
	if multiplayer.has_multiplayer_peer():
		if c.has_method("apply_authority"):
			c.apply_authority.rpc(server_peer_id)
			socket_set_occupant.rpc(c.get_path())
		else:
			c.set_multiplayer_authority(server_peer_id, true)
		
func detach(c: Connector) -> void:
	# Detach should also be server-authoritative
	if multiplayer.has_multiplayer_peer() and !multiplayer.is_server():
		return
	if occupant == null:
		return

	if(c != occupant):
		return
		
	occupant = null
	socket_set_occupant.rpc("")
	c.unfreeze_from_socketed()
	c.set_socketed(null)

	# Make it grabbable again
	c.add_to_group("grabbable")
	print("FUSE detached")
	
func _find_connector(n: Node) -> Connector:
	var cur := n
	while cur != null:
		if cur is Connector:
			print("FUSE: found connector")
			return cur
		cur = cur.get_parent()
	return null

@rpc("any_peer", "reliable", "call_local")
func socket_set_occupant(connector_path: String) -> void:
	# Only accept from server
	if !multiplayer.is_server() and multiplayer.get_remote_sender_id() != server_peer_id:
		return

	if connector_path == "":
		# clear occupant
		if occupant:
			occupant.unfreeze_from_socketed()
			occupant.set_socketed(null)
		occupant = null
		return

	var c := get_node_or_null(connector_path) as Connector
	if c == null:
		return

	occupant = c
	c.set_socketed(self)
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.freeze_for_socketed()
	c.global_transform = snap_point.global_transform
	print("SOCKET taken control of ", c.global_position, " ", snap_point.global_position)

func server_try_attach_if_overlapping(c: Connector) -> bool:
	if !multiplayer.is_server():
		return false
	if occupant != null:
		return false
	if c.is_held() or c.is_socketed():
		return false
	if c.connector_type != socket_type:
		return false

	if area.overlaps_body(c):
		call_deferred("_attach", c)
		return true

	return false

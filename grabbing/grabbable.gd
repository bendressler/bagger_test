extends RigidBody3D

class_name Grabbable

signal grab_decided(ok:bool)
signal release_decided(ok:bool)
signal held_changed(is_held: bool)

@export var server_peer_id := 1 # Usually 1. If your peer uses something else, we’ll adjust.
var holder_peer_id: int = 0 # 0 = not held
#var held : bool = false
	
func is_held() -> bool:
	return holder_peer_id != 0

func set_held_by(peer_id: int) -> void:
	var was := is_held()
	holder_peer_id = peer_id
	var now := is_held()
	print("GRABBABLE held change from ", was, " to ",now)
	if was != now:
		held_changed.emit(now)
	update_physics_lock()

func update_physics_lock() -> void:
	# default grabbable behavior: freeze while held
	freeze = is_held()
	sleeping = false
	print("GRABBABLE frozen:",is_held())

func server_grab(peer:int):
	if holder_peer_id != 0:
		return
	NetOwnership.set_gameplay_owner(self,peer)
	if(peer == server_peer_id):
		grab_decided.emit(true)
	else:
		grab_response.rpc_id(peer,true)
	set_held_by(peer)
	sync_holder_state.rpc(peer)
	print("GRABBABLE server grab: new holder ",peer)

func server_release(peer:int):
	if holder_peer_id != peer:
		return
	NetOwnership.set_gameplay_owner(self,server_peer_id)
	set_held_by(0)
	if(peer == server_peer_id):
		release_decided.emit(true)
	else:
		release_response.rpc_id(peer,true)
	#print("GRABBABLE released: ",held," " ,freeze," for requester ",requester)
	if self is Connector:
		(self as Connector).server_try_socket_after_release()
	print("GRABBABLE server release: old holder ",peer)
	sync_holder_state.rpc(0)
		
@rpc("any_peer", "reliable")
func request_grab() -> void:
	if !multiplayer.is_server():
		return

	var requester := multiplayer.get_remote_sender_id()
	print("GRABBABLE grab request from player: ",requester)
	server_grab(requester)

	
@rpc("any_peer", "reliable")
func request_release() -> void:
	if !multiplayer.is_server():
		return

	var requester := multiplayer.get_remote_sender_id()
	print("GRABBABLE release request from player: ",requester, " holder: ",holder_peer_id)
	# Only the holder can release (or allow server override if you want)
	server_release(requester)
	
@rpc("any_peer", "reliable", "call_local")
func release_response(ok: bool) -> void:
	release_decided.emit(ok)
	print("GRABBABLE host decided release ")

	
@rpc("any_peer", "reliable", "call_local")
func grab_response(ok: bool) -> void:
	grab_decided.emit(ok)

@rpc("any_peer", "reliable", "call_local")
func sync_holder_state(new_holder_peer_id: int) -> void:
	# Only accept from server
	if !multiplayer.is_server() and multiplayer.get_remote_sender_id() != server_peer_id:
		return
	# Update holder_peer_id on all clients (including server via call_local)
	set_held_by(new_holder_peer_id)

#@rpc("any_peer", "reliable", "call_local")
#func apply_authority(new_owner_peer_id: int) -> void:
#	if !multiplayer.is_server() and multiplayer.get_remote_sender_id() != server_peer_id:
#		return
#	set_multiplayer_authority(new_owner_peer_id, true)
#	print("GRABBABLE authority set to player: ",get_multiplayer_authority())

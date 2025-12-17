extends Node

# Convention:
# - peer_id == 1 means "server"
# - peer_id == 0 means "no gameplay owner" (world-owned but not tied to a player)
const SERVER_PEER_ID := 1

func is_server() -> bool:
	return multiplayer.is_server()

func set_gameplay_owner(node: Node, peer_id: int) -> void:
	# Server is the only authority that assigns ownership.
	#if not multiplayer.is_server():
		#return

	# Store gameplay ownership (explicit contract)
	if "owner_peer_id" in node:
		node.owner_peer_id = peer_id
	else:
		# Optional: fail loudly in debug so you don't silently lose ownership info.
		push_warning("%s has no 'owner_peer_id' property; add it if you need gameplay ownership." % node.name)

	# Set network authority (who is allowed to send authority-sensitive RPCs)
	# For Node3D/Node2D/etc. this exists on Node in Godot 4.
	node.set_multiplayer_authority(peer_id)

func clear_gameplay_owner(node: Node) -> void:
	set_gameplay_owner(node, 0)

func set_server_owned(node: Node) -> void:
	set_gameplay_owner(node, SERVER_PEER_ID)

func get_gameplay_owner(node: Node) -> int:
	# Safe getter; returns 0 if not present.
	if "owner_peer_id" in node:
		return int(node.owner_peer_id)
	return 0

@rpc("any_peer", "reliable", "call_local")
func apply_authority(new_owner_peer_id: int) -> void:
	if !multiplayer.is_server() and multiplayer.get_remote_sender_id() != SERVER_PEER_ID:
		return
	set_multiplayer_authority(new_owner_peer_id, true)
	print("GRABBABLE authority set to player: ",get_multiplayer_authority())

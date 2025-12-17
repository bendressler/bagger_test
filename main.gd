extends Node3D

@onready var btn_host: Button = $CanvasLayer/PanelContainer/VBoxContainer/HostBtn
@onready var btn_leave: Button = $CanvasLayer/PanelContainer/VBoxContainer/LeaveBtn
@onready var status: Label = $CanvasLayer/PanelContainer/VBoxContainer/Label
@onready var spawner: MultiplayerSpawner = $Spawner
@onready var player_root:= $Players
@onready var ui_root:= $CanvasLayer


var peer
var steam_peer: SteamMultiplayerPeer

func _ready() -> void:
	spawner.add_spawnable_scene("res://scenes/player.tscn")
	spawner.spawn_function = _spawn_player_custom
	
	btn_host.pressed.connect(_host)
	btn_leave.pressed.connect(_leave)
	SteamManager.lobby_joined_ok.connect(_on_lobby_joined_ok)

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	status.text = "Steam ok: %s" % SteamManager.steam_ok
	
	multiplayer.connected_to_server.connect(func(): print("CONNECTED"))
	multiplayer.connection_failed.connect(func(): print("CONNECTION_FAILED"))
	multiplayer.server_disconnected.connect(func(): print("DISCONNECTED"))
	multiplayer.peer_connected.connect(func(id): print("PEER_CONNECTED:", id))
	
func _host() -> void:
	Steam.lobby_created.connect(_on_lobby_created, CONNECT_ONE_SHOT)
	Steam.createLobby(Steam.LOBBY_TYPE_FRIENDS_ONLY, 2)

func _on_lobby_created(connect: int, new_lobby_id: int) -> void:
	if connect != 1:
		status.text = "Lobby create failed: %s" % connect
		return

	status.text = "Lobby created: %s" % new_lobby_id
	
func _on_lobby_joined_ok(lobby_id: int, owner_steam_id: int) -> void:
	# This fires for host AND clients.
	var am_host := (Steam.getSteamID() == owner_steam_id)
	status.text = "In lobby %s | host steam_id=%s | am_host=%s" % [lobby_id, owner_steam_id, am_host]
	print("lobby joined ok:",lobby_id," ",owner_steam_id," ",am_host)
	ui_root.visible = false
	_setup_peer(lobby_id,am_host, owner_steam_id)

func _setup_peer(lobby_id:int,am_host: bool, host_steam_id: int) -> void:
	steam_peer = SteamMultiplayerPeer.new()
	steam_peer.set_server_relay(true)
	steam_peer.set_debug_level(SteamMultiplayerPeer.DEBUG_LEVEL_PEER) # or 2/3 depending on enum

	var err := steam_peer.host_with_lobby(lobby_id) if am_host else steam_peer.connect_to_lobby(lobby_id)
	print("peer setup err=", err)

	multiplayer.multiplayer_peer = steam_peer
	
	#var err: Error
	#if am_host:
	#	err = peer.host_with_lobby(lobby_id)
	#else:
	#	err = peer.connect_to_lobby(lobby_id)
	#multiplayer.multiplayer_peer = peer
	print("steam peer setup err:", err)
	print("is_server:", multiplayer.is_server(),
	  "unique_id:", multiplayer.get_unique_id(),
	  "peers:", multiplayer.get_peers())
	
	if multiplayer.is_server():
		_spawn_player_for(multiplayer.get_unique_id())
	
func _invite() -> void:
	if SteamManager.lobby_id == 0:
		status.text = "No lobby to invite to."
		return

	Steam.activateGameOverlayInviteDialog(SteamManager.lobby_id)

func _leave() -> void:
	if SteamManager.lobby_id != 0:
		Steam.leaveLobby(SteamManager.lobby_id)
	SteamManager.lobby_id = 0

	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer = null

	status.text = "Left lobby / disconnected"
	_clear_players()

func _on_peer_connected(id: int) -> void:
	status.text = "Peer connected: %s" % id
	if multiplayer.is_server():
		_spawn_player_for(id)
		

func _on_peer_disconnected(id: int) -> void:
	status.text = "Peer disconnected: %s" % id
	_remove_player_for(id)
	
func _spawn_player_custom(data) -> Node:
	var peer_id := int(data)

	var player := preload("res://addons/character-controller/example/main/player.tscn").instantiate()
	player.set_multiplayer_authority(peer_id)
	call_deferred("_post_spawn_setup", player, peer_id)	
	return player

func _post_spawn_setup(player: Node, peer_id: int) -> void:
	# Now it's safe to touch systems that expect it to exist in the scene tree.
	PlayerStore.add_player(player, peer_id)
	NetOwnership.set_gameplay_owner(player, peer_id)

func _spawn_player_for(peer_id: int) -> void:
	if !multiplayer.is_server():
		return
	spawner.spawn(peer_id)  # <- data, not a scene path


func _remove_player_for(peer_id: int) -> void:
	var n := $Players.get_node_or_null(str(peer_id))
	if n:
		n.queue_free()

func _clear_players() -> void:
	for c in $Players.get_children():
		c.queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if(event.is_action_pressed("ui_cancel")):
		get_tree().quit()

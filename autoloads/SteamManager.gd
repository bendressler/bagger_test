extends Node

const APP_ID := 480
var steam_ok := false

var lobby_id: int = 0
var lobby_owner_steam_id: int = 0

signal steam_ready
signal lobby_joined_ok(lobby_id: int, owner_steam_id: int)
signal lobby_invite_received(lobby_id: int)

func _ready() -> void:
	OS.set_environment("SteamAppId", str(APP_ID))
	OS.set_environment("SteamGameId", str(APP_ID))

	var res = Steam.steamInitEx()
	steam_ok = (res["status"] == 0)
	
	if !steam_ok:
		push_error("Steam failed to init. Fix steam_appid.txt / launch via Steam.")
		return
		
	Steam.lobby_joined.connect(_on_lobby_joined)
	Steam.join_requested.connect(_on_join_requested)
	emit_signal("steam_ready")
	
func _process(_delta: float) -> void:
	Steam.run_callbacks()

func _on_join_requested(requested_lobby_id: int,_friend_steam_id: int) -> void:
	emit_signal("lobby_invite_received", requested_lobby_id)
	Steam.joinLobby(requested_lobby_id)
	print("invite received")
	
func _on_lobby_joined(joined_lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	lobby_id = joined_lobby_id
	lobby_owner_steam_id = Steam.getLobbyOwner(lobby_id)
	emit_signal("lobby_joined_ok", lobby_id, lobby_owner_steam_id)

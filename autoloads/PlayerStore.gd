extends Node

var players : Dictionary[int,Node3D] = {}

func add_player(new_player:Node3D,id:int):
	players.get_or_add(id)
	players[id] = new_player
	print("PLAYER STORE: added player ",id)
	
func get_player(id:int)->Node3D:
	#print("PLAYER STORE: retrieving player ",id)
	return players.get(id)

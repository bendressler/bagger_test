extends Node

class Resolution:
	var clamp_a: Vector3
	var clamp_b: Vector3
	var drag_a_target: Vector3
	var drag_b_target: Vector3
	var detach_end: int #0:nothing, 1:plug_a, 2:plug_b
	var player_suspended:int #0: nobody
	
enum PlugConnection {
	Free, PlayerGrounded, PlayerAirborne, Socket
}

enum PlugMovementCause {
	PlayerMove, SocketMove, SystemMove
}

enum DragOutcome {
	Clamp, Drag, Detach, Suspend
}

func resolve_for_player(player_id:int):
	var player :Player= PlayerStore.get_player(player_id)
	#print("RESOLVER player: ",PlayerStore.get_player(player_id))
	var grabber : Grabber = player.grabber
	if grabber == null:
		#print("RESOLVER no grabber for: ",player_id)
		return
	var plug : Plug = null
	if(grabber.held != null && grabber.held is Plug):
		plug = grabber.held
	else: 
		#print("RESOLVER no plug for: ",player_id)
		return
	var tether : Tether = null
	if(plug.tether_id != ""):
		tether = TetherStore.get_tether(plug.tether_id)
	else: 
		#print("RESOLVER no tether for: ",plug.tether_id)
		return
	#print("RESOLVER player currently holds: ",tether)
	var plug_a := tether.plug_a
	var plug_b := tether.plug_b
	var plug_a_state := _get_plug_state(plug_a)
	var plug_b_state := _get_plug_state(plug_b)
	print("RESOLVER plug connections: ",plug_a_state, " ", plug_b_state)
	pass

func resolve(tether_id:String, state_a:PlugConnection, state_b:PlugConnection, pos_a:Vector3, pos_b:Vector3, cause:PlugMovementCause) -> Resolution:
	return null

func choose_detach_end(tether_id:String, tick) ->int:
	return 0

func clamp_point_to_sphere(center: Vector3, point: Vector3, radius: float) -> Vector3:
	var v := point - center
	var dist := v.length()

	if dist <= radius or dist == 0.0:
		return point

	return center + v / dist * radius

func split_clamp_two_points(a: Vector3, b: Vector3, max_len: float) -> Array:
	var delta := b - a
	var dist := delta.length()

	if dist <= max_len or dist == 0.0:
		return [a, b]

	var dir := delta / dist
	var excess := dist - max_len
	var correction := dir * (excess * 0.5)

	var a_new := a + correction
	var b_new := b - correction

	return [a_new, b_new]

func _get_plug_state(plug:Plug)->PlugConnection:
	if(plug.is_socketed()): return PlugConnection.Socket
	elif (plug.is_held()): 
		if(PlayerStore.get_player(plug.holder_peer_id).is_on_floor()):
			return PlugConnection.PlayerGrounded
		else:
			return PlugConnection.PlayerAirborne
	else: return PlugConnection.Free

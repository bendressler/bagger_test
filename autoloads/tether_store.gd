extends Node

var tethers : Dictionary[String,Tether] = {}

func add_tether(new_tether:Tether):
	tethers.get_or_add(new_tether.id)
	tethers[new_tether.id] = new_tether
	print("TETHER STORE: added tether ",new_tether.id)
	
func get_tether(id:String)->Tether:
	print("TETHER STORE: retrieving tether ",id)
	return tethers.get(id)

func create_tether(plug_a:Plug,plug_b:Plug,max_length:float) -> String :
	var nt := Tether.new()
	nt.plug_a = plug_a
	nt.plug_b = plug_b
	nt.max_length = max_length
	nt.id = "tether"+Time.get_datetime_string_from_system()+str(randi_range(0,999999))
	plug_a.tether_id = nt.id
	plug_b.tether_id = nt.id
	print("TETHER STORE: created tether: "+nt.id)
	add_tether(nt)
	return nt.id

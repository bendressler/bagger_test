extends Node3D

func _ready():
	for c in get_children():
		if(c is Cable):
			print("POWER SYSTEM: adding cable to tether store")
			TetherStore.create_tether(c.plug_a,c.plug_b,c.max_length)
			

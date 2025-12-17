extends Node3D

class_name PowerJunction

@onready var fuse_point := $FusePoint
@onready var fuse_collider := $FuseCollider

@export var cable_in_points := [Node3D]
@export var cable_out_points := [Node3D]

@export var requires_fuse := true
@export var cable_inputs := 1
@export var cable_outputs := 1
#add modifier variable like multiplication, addition, etc

var fuse : Node3D
var cables_in := [Node3D]
var cables_out := [Node3D]

func get_fuse()->Node3D:
	return fuse

func get_power_in()->int:
	return 0
	
func get_power_out()->int:
	return 0

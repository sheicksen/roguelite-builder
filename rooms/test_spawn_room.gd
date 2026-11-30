extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var item = Item.new("Shield", ["defense"], [10])
	var pickup = ItemPickup.new("kid", item)
	add_child(pickup)
	pickup.global_position = Vector2(100, 270)

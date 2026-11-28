## Basic Obstacles Class
## base class for environmental hazards (like a spike), 
## that damages the player on contact
	
class_name Obstacle extends Node2D

@export var hitbox_size: Vector2 = Vector2(16, 16)

func _ready() -> void:
	_setup()

## Override in child classes
func _setup() -> void:
	pass

## Shared helper: builds the collision shape from hitbox_size
func _make_shape() -> RectangleShape2D:
	var shape := RectangleShape2D.new()
	shape.size = hitbox_size
	return shape

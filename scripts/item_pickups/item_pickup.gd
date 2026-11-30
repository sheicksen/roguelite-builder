class_name ItemPickup extends Node2D

@export var sprite_source: String
@export var item_data: Item
@export var size: float

var interact_area: Area2D
var collider: CollisionShape2D
var sprite: Sprite2D


func _init(_sprite: String = "", _item_data: Item = null, _radius: int = 20.0, _coords: Vector2 = Vector2(0,0)) -> void:
	sprite_source = _sprite
	item_data = _item_data
	global_position = _coords
	size = _radius
	

func _ready() -> void:
	# Create sprite
	sprite = Sprite2D.new()
	sprite.texture = load("res://icon.svg")
	sprite.scale = _scale_sprite(sprite.texture.get_size(), size)
	add_child(sprite)
	
	# Create pickup area
	var shape = CircleShape2D.new()
	shape.radius = size
	collider = CollisionShape2D.new()
	collider.shape = shape
	interact_area = Area2D.new()
	
	interact_area.add_child(collider)
	interact_area.connect("body_entered", _pickup_item)
	add_child(interact_area)
	print(global_position)

func _pickup_item(_body:Node2D) -> void:
	print("Hey!")
	
func _scale_sprite(size, target)-> Vector2:
	var radius = size.length() / 2.0
	var new_scale = target / radius
	return Vector2(new_scale, new_scale)
		
	
	

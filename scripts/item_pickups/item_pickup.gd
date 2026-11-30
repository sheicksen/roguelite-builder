class_name ItemPickup extends Node2D

@export var sprite_source: String
@export var item_data: Item
@export var size: float

var interact_area: Area2D
var collider: CollisionShape2D
var sprite: Sprite2D
var animator: AnimationPlayer


func _init(_sprite: String = "", _item_data: Item = null, _radius: int = 20.0) -> void:
	sprite_source = _sprite
	item_data = _item_data
	size = _radius
	

func _ready() -> void:
	# Create sprite
	sprite = Sprite2D.new()
	sprite.texture = _choose_sprite(sprite_source)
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

	animator = _create_animations()
	sprite.add_child(animator)
	animator.play("bob")

func _pickup_item(_body:Node2D) -> void:
	if "inventory" in _body:
		collider.disabled = true   # Prevent player from picking up object twice
		_body.inventory.add_item(item_data)
		animator.play("collect")
		await animator.animation_finished
		queue_free()
		
	
func _scale_sprite(size, target)-> Vector2:
	var radius = size.length() / 2.0
	var new_scale = (target / radius) + 0.05 # Make sprite slightly bigger than hitbox
	return Vector2(new_scale, new_scale)
	
func _choose_sprite(sprite_name: String) -> Texture2D:
	if sprite_name:
		match sprite_name:
			'godot':
				return load("res://icon.svg")
			'kid':
				return load("res://assets/kid_jump_sprite.png")
	return load("res://icon.svg")

func _create_animations() -> AnimationPlayer:
	var anim_player = AnimationPlayer.new()
	var anim_1 = Animation.new()
	anim_1.length = 1.5
	anim_1.loop_mode = Animation.LOOP_PINGPONG

	var track_idx := anim_1.add_track(Animation.TYPE_VALUE)
	anim_1.track_set_path(track_idx, ".:position:y") 
	anim_1.track_insert_key(track_idx, 0.0, position.y) # Insert keyframes (track_index, time_in_seconds, value)
	anim_1.track_insert_key(track_idx, 1.5, position.y - 10.0)
	
	var anim_2 = Animation.new()
	anim_2.length = 0.2
	anim_2.loop_mode = Animation.LOOP_NONE
	track_idx = anim_2.add_track(Animation.TYPE_VALUE)
	anim_2.track_set_path(track_idx, ".:modulate:a") 
	anim_2.track_insert_key(track_idx, 0.0, modulate.a)
	anim_2.track_insert_key(track_idx, 0.2, modulate.a - 1.0)

	var anim_library := AnimationLibrary.new()
	anim_library.add_animation("bob", anim_1)
	anim_library.add_animation("collect", anim_2)
	anim_player.add_animation_library("", anim_library)
	return anim_player

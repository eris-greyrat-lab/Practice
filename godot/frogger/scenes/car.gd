extends Area2D

var direction = Vector2.LEFT
var speed = 50
var colors = [
	preload("res://graphics/cars/green.png"),
	preload("res://graphics/cars/red.png"),
	preload("res://graphics/cars/yellow.png"),
	]
#preload预加载函数，加载到内存
func _ready() -> void:
	if position.x < 0:
		direction.x = 1
		$Sprite2D.flip_h = true
	$Sprite2D.texture = colors.pick_random()
	#$Sprite2D的纹理属性为colors里的一个值，随机一个，随机函数pick_random()
	
func _process(delta: float) -> void:
	position += direction * speed * delta


func _on_visible_on_screen_enabler_2d_screen_exited() -> void:
	queue_free()

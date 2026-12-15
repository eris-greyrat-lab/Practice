extends CharacterBody2D

var direction: Vector2
var speed: int = 100
var player: CharacterBody2D
var health: = 3
var is_exploding: bool = false

func _on_detection_area_body_entered(player_body: CharacterBody2D) -> void:
	player = player_body

func _on_detection_area_body_exited(_player_body: CharacterBody2D) -> void:
	if player:
		var dir = (player.position - position).normalized()
		velocity = dir * speed
		move_and_slide()

func _physics_process(_delta: float) -> void:
	player = null

#动机：视野内才追，看不见就停
#DetectionArea 是无人机的“眼睛”。玩家进来就记住引用，离开就清空。
#(player.position - position).normalized() 是什么意思？
#向量相减得到从无人机指向玩家的箭头；
#.normalized() 把长度变成 1，只保留方向；
#再乘 speed 就是每秒移动速度；
#每帧调用 move_and_slide() 沿墙滑行且不穿墙。
#为什么用 _physics_process？
#因为 CharacterBody2D 的 move_and_slide() 必须在物理帧里调用。

func _on_collision_area_body_entered(_body: Node2D) -> void:
	explode()

func hit():
	health -= 1
	if health <= 0:
		is_exploding = true
		explode()
	var tween = create_tween()
	tween.tween_property($AnimatedSprite2D.material,'shader_parameter/Progress',0.0,0.3)
	tween.tween_property($AnimatedSprite2D.material,'shader_parameter/Progress',1.0,0.8)

#_on_collision_area_body_entered：
#另一个 CollisionArea 碰到玩家/子弹/墙时直接自爆（同归于尽型敌人）。
#hit()：
#被子弹打中时调用（子弹脚本用 if "hit" in body 鸭子类型找过来的）。
#扣血；
#血 ≤ 0 时设置 is_exploding = true 并调用 explode()。

func explode():
	$AudioStreamPlayer2D.play()
	speed = 0
	$AnimatedSprite2D.hide()
	$ExplosionSprite.show()
	$AnimationPlayer.play("explode")
	await $AnimationPlayer.animation_finished
	chain_reaction()	
	queue_free()

#动机：把无人机本体藏起来，换成爆炸贴图，播完动画再消失。
#speed = 0：立刻停下，不再追人。
#await $AnimationPlayer.animation_finished：
#等爆炸动画播完再继续。不 await 的话，爆炸图刚显示一帧节点就 queue_free() 被删了，看不到爆炸。
#queue_free()：安全销毁自己。

func chain_reaction():
	for drone in get_tree().get_nodes_in_group("Drones"):
		if position.distance_to(drone.position) < 20:
			if not is_exploding:
				drone.explode()
	
#动机：炸死一个会引爆 20 像素内的其他无人机，形成爽快的连环爆炸。
#get_tree().get_nodes_in_group("Drones")：拿到场景里所有加了 "Drones" 组的无人机（需要在编辑器里把无人机加入组）。
	
	
	
	

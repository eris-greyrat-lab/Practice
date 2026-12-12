extends CharacterBody2D
var i : int = 0
var direction: Vector2 = Vector2.ZERO
#Vector2 = Vector2.ZERO定义初始状态为零
var speed : int = 200
#以下是一个每帧持续执行的函数和 func _process(delta: float) -> void:一样
func _physics_process(_delta: float) -> void: 
#此处使用该函数是因为后续实现物体碰撞功能会依赖物理运算流程
	direction = Input.get_vector("left","right","up","down")
	#Input是检测是否输入，get_vector()是接受四项输入返回一组向量上下左右，停止输入会自己停止
	#position += direction * speed 	不会出发碰撞检测
	velocity = direction * speed	
	animation()
	move_and_slide()
	#赋值velocity速度属性场景自带，方向向量*速度
	#move_and_slide()该函数调用velocity参数真正驱动CharacterBody2D移动
	#if Input.is_action_just_pressed("right"):
	#这个只检测一次少just是持续检测
	#	print("right")
	#if Input.is_action_just_pressed("left"):
	#	print("left")
	#if Input.is_action_just_pressed("down"):
	#	print("down")
	#if Input.is_action_just_pressed("up"):
	#	print("up")


func animation():
	if direction:
		$AnimatedSprite2D.flip_h = direction.x > 0
#一行抵下面4行把 direction.x > 0 的计算结果（一个布尔值），直接塞给 flip_h
		#if direction.x > 0:
		#	$AnimatedSprite2D.flip_h = true
		#else:
		#	$AnimatedSprite2D.flip_h = false
		if direction.x != 0:
			$AnimatedSprite2D.animation = 'left'
		else:
			$AnimatedSprite2D.animation = 'up' if direction.y < 0 else 'down'
			#一行抵4行逻辑一样
			#if direction.y < 0:
			#	$AnimatedSprite2D.animation = 'up'
			#if direction.y > 0:
			#	$AnimatedSprite2D.animation = 'down'
	else:
		$AnimatedSprite2D.frame = 0	
#整体逻辑
#角色有朝向/在动 → 不干预动画（pass），让动画正常播放。
#角色没有朝向/静止 → 把动画定格在第 0 帧（通常是角色的待机/默认姿势）。

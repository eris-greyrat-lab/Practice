#负责：左右移动、跳跃、重力下落、鼠标8方向瞄准、开火发射信号、以及对应的动画和准星反馈。

extends CharacterBody2D

var direction_x: float
var speed: int = 200
@export var jump_strength := 10
@export var gravity:= 10
signal shoot(pos: Vector2, dir: Vector2)
const gun_directions = {
	Vector2i(1,0)   : 0,
	Vector2i(1,1)   : 1,
	Vector2i(0,1)   : 2,
	Vector2i(-1,1)  : 3,
	Vector2i(-1,0)  : 4,
	Vector2i(-1,-1) : 5,
	Vector2i(0,-1)  : 6,
	Vector2i(1,-1)  : 7,
}

#CharacterBody2D：玩家需要重力、跳跃、撞墙滑动，所以用物理体。
#@export：把 jump_strength 和 gravity 暴露到右侧检查器（Inspector）里，方便不改代码直接调手感。
#signal shoot(pos, dir)：
#核心动机：解耦。玩家只管“我开火了，位置在这、方向朝这”，不管子弹长什么样、由谁生成。
#场景里把玩家的 shoot 信号连到无人机的 _on_player_shoot，无人机就会负责 instantiate() 生成子弹。
#const gun_directions：
#角色不是平滑旋转的枪，而是8方向贴图动画（上、右上、右、右下、下、左下、左、左上）。
#用字典把鼠标算出来的 8 个整数方向映射成 Torso 精灵图的第 0~7 帧。

func get_input():
	direction_x =Input.get_axis("left","right")
	if Input.is_action_just_pressed("jump"):
		velocity.y = -jump_strength
	if Input.is_action_just_pressed("shoot") and $ReloadTimer.time_left == 0:
		shoot.emit(position,get_local_mouse_position().normalized())
		$ReloadTimer.start()
		var tween = get_tree().create_tween()
		tween.tween_property($Marker,"scale",Vector2(0.1,0.1),0.2)
		tween.tween_property($Marker,"scale",Vector2(0.5,0.5),0.4)
	
#Input.get_axis("left","right")：
#按左返回 -1，按右返回 1，同时按或都不按返回 0（还支持手柄扳机平滑值）。比写两个 if 更简洁。
#跳跃：
#is_action_just_pressed 保证按下的那一瞬间只触发一次，不会按住连跳。
#velocity.y = -jump_strength：2D 里 Y 轴向下为正，向上跳就是给一个负的 Y 速度。
#开火与冷却：
#$ReloadTimer.time_left == 0：确认装填计时器已经归零，防止按住射速键一秒几十发。
#shoot.emit(position, get_local_mouse_position().normalized())：
#position 是玩家全局坐标；
#get_local_mouse_position() 得到鼠标相对玩家的向量，.normalized() 变成单位方向向量（只留方向，长度变 1）。
#$ReloadTimer.start()：开始冷却。
#准星/枪口标记动画（Tween）：
#开火时让 $Marker 先缩到 0.1（0.2秒），再弹回 0.5（0.4秒），做出后坐力/脉冲反馈。

func apply_gravity(delta):
	velocity.y += gravity * delta

func _physics_process(delta: float) -> void:
	get_input()
	velocity.x = direction_x * speed
	apply_gravity(delta) 
	move_and_slide()
	animation()
	update_marker()

#velocity.y += gravity * delta：
#每物理帧给垂直速度累加一点点向下的加速度，乘 delta 是为了和帧率无关。
#velocity.x = direction_x * speed：
#水平方向直接赋速度，没有惯性摩擦（类似街机/平台跳跃的干脆手感）。
#顺序很重要：
#先读输入；
#设置水平速度 + 累加重力；
#move_and_slide() 统一按速度移动并处理碰撞；
#移动完再更新动画和准星位置。

func animation():
	$Legs.flip_h = direction_x < 0
	if is_on_floor():
		$AnimationPlayer.current_animation = 'run' if direction_x else 'idle'
	else:
		$AnimationPlayer.current_animation = 'jump'
	var raw_dir = get_local_mouse_position().normalized()
	var adjust_dir = Vector2i(round(raw_dir.x),round(raw_dir.y))
	$Torso.frame = gun_directions[adjust_dir]

#$Legs.flip_h = direction_x < 0：
#只翻转腿部贴图，因为上半身（Torso）要独立瞄准鼠标。
#动画状态切换：
#在地上：有左右输入播 run，否则 idle；
#空中：播 jump。
#鼠标向量转 8 方向：
#raw_dir 可能是 (0.707, -0.707) 这种连续小数；
#round() 四舍五入成 -1, 0, 1 的整数，变成 Vector2i(1, -1)；
#去字典查对应的帧号，赋给 $Torso.frame。

func update_marker():
	$Marker.position = get_local_mouse_position().normalized() * 40
	
#动机：$Marker 是瞄准指示器/枪口特效，让它始终落在距离玩家中心 40 像素、朝向鼠标的方向上。
#不直接用鼠标坐标，是为了限制距离，让指示器像挂在角色身边一样，而不是满屏幕飞。
	
	
	
	
	
	

extends Node2D

# 预加载汽车预制体，省去游戏运行时再去读文件的消耗
var car_scenes: PackedScene = preload("res://scenes/Car.tscn")

# 当前这一局的生存分数（时间）
var score: int = 0

# 【核心修复 1】全局状态锁：防止一帧内被多辆车同时碰撞导致多次切场景
# 默认为 false（游戏进行中），一旦玩家撞车或到达终点，就变成 true（游戏结束）
var is_game_over: bool = false 


# --- 这是一个备用计时器（如果没用到可以忽略） ---
func _on_timer_timeout() -> void:
	print('time')


# --- 触发：玩家到达终点区域（FinishArea2D） ---
func _on_finsh_area_2d_body_entered(_body: Node2D) -> void:
	# 【第一道安检】如果游戏已经结束了，直接 return 退出函数，什么都不做
	if is_game_over: return 
	
	# 【逻辑修正】只有当前分数 大于 历史最高分时，才更新最高分
	if score > Global.score:
		Global.score = score
		
	# 上锁：标记游戏结束，阻止后面的代码再次触发
	is_game_over = true
	
	# 安全切换场景（call_deferred 会等到物理引擎处理完当前帧再执行，防止闪退）
	call_deferred("change_scene")


# --- 触发：生成汽车的计时器（CarTimer） ---
func _on_car_timer_timeout() -> void:
	# 【第一道安检】游戏已经结束了，就不要再往马路上生车了，节约性能
	if is_game_over: return 
	
	# 1. 实例化（克隆）一辆车
	var car = car_scenes.instantiate() as Area2D
	
	# 2. 从出生点节点组里随机抽一个 Marker2D
	var pos_marker = $CarStartPositions.get_children().pick_random() as Marker2D
	
	# 3. 把车的全局坐标对齐到 Marker 点上
	car.global_position = pos_marker.global_position
	
	# 4. 把车加到场景里，让它显示出来
	$Objects.add_child(car)
	
	# 5. 给这辆新车连上信号：一旦撞到东西，就执行 go_to_title
	car.connect("body_entered", go_to_title)


# --- 触发：玩家撞到汽车（由上面的信号触发） ---
func go_to_title(_body):
	# 【第一道安检】如果游戏已经结束，直接 return（这就防止了被多辆车同时撞导致闪退）
	if is_game_over: return 
	
	# 上锁：标记游戏结束
	is_game_over = true
	
	# 安全排队切换场景
	call_deferred("change_scene")


# --- 核心功能：切换场景 ---
# 【核心修复 2】加上 _args = null 是为了兜底。
# 因为有时候是 car 的碰撞传过来的，有时候是终点传过来的，传过来的参数可能乱七八糟
# 有了 _args = null，不管传什么，都不会报错。
func change_scene(_args = null):
	# 再次确认 get_tree() 不是空的，防止极端情况下的空指针闪退
	if get_tree() != null:
		get_tree().change_scene_to_file("res://scenes/Title.tscn")


# --- 触发：计分计时器（ScoreTimer），每秒执行一次 ---
func _on_score_timer_timeout() -> void:
	# 【第一道安检】游戏结束就不加时间了
	if is_game_over: return 
	
	# 分数加 1
	score += 1
	# 把分数转成字符串，更新到 UI 的 Label 上显示
	$CanvasLayer/Label.text = 'Time elapsed: ' + str(score)
	
	
#1. 预加载：为什么要用 preload？
#gdscript
#var car_scenes: PackedScene = preload("res://scenes/Car.tscn")
#动机：我们马上要频繁生成汽车。如果每次生成都去硬盘读文件（load()），游戏就会卡顿。
#为什么这么做：preload 在游戏启动的一瞬间就把汽车场景读进内存。之后生成车，直接复制内存里的数据，速度极快。
#不这么做会怎样：如果用 load() 在生成时实时读取，每次生成车时，帧数会突然掉一下，玩家会感觉到明显的卡顿感（俗称“掉帧”）。
#2. 状态锁：为什么要加 is_game_over 这个布尔值？
#gdscript
#var is_game_over: bool = false
#动机：游戏引擎的物理计算是连续发生的。如果在同一帧里，有两辆车同时撞到玩家，或者玩家同时碰到终点和车，物理引擎会在这一瞬间连续触发两次死亡信号。
#为什么这么做：第一辆车触发时，我们将 is_game_over 改为 true；等到第二辆车想触发时，代码一看到 is_game_over 已经是 true，直接 return（返回/拒绝）。这叫“防重锁”。
#不这么做会怎样：两次触发，就会执行两次切场景。第一次切场景时，当前游戏已经被销毁；第二次再执行切场景时，引擎找不到当前游戏，直接报错 null，游戏瞬间闪退。
#3. 终点检测：为什么要在更新分数时用 if score > Global.score？
#gdscript
#func _on_finsh_area_2d_body_entered(_body: Node2D) -> void:
#	if is_game_over: return 
#	if score > Global.score:
#		Global.score = score
#	is_game_over = true
#	call_deferred("change_scene")
#动机：玩家成功到达终点，我们要记录这局的成绩。
#为什么用 >：Global.score 是历史最高分。只有当前分数大于历史最高分，才说明玩家破了纪录，才值得覆盖。如果写成 <（小于），那玩家玩得越烂，系统越要记录，这就成了“最低分”而不是“最高分”。
#为什么先判断 is_game_over 再改分数：如果游戏已经结束（比如玩家是在死后碰到终点），就不该再记录成绩了，所以第一步先阻挡。
#为什么用 call_deferred：碰撞信号触发时，引擎正在算物理。直接在此时切换场景会导致引擎崩溃，call_deferred 让引擎先把这一帧的活干完，再去切场景。
#4. 生成汽车：为什么要先设置 global_position 再 add_child？
#gdscript
#	var car = car_scenes.instantiate() as Area2D
#	var pos_marker = $CarStartPositions.get_children().pick_random() as Marker2D
#	car.global_position = pos_marker.global_position
#	$Objects.add_child(car)
#	car.connect("body_entered", go_to_title)
#动机：我们要在随机车道生成汽车，并让它自带检测碰撞的能力。
#为什么先设坐标：car.global_position 是它的全局绝对位置。在 add_child 之前设置好，加入场景时它就会精准地出现在马路上，避免坐标计算偏差。
#为什么要 connect：body_entered 是 Area2D 自带的信号。你告诉这辆新车：“无论你今后撞到谁（玩家），都立刻去执行 go_to_title 这个函数。”
#为什么要先判断 is_game_over：游戏都结束了，就不要继续在马路上“生车”了，浪费内存，还会导致游戏场景的残留。
#5. 撞车处理：为什么 go_to_title 要做三件事？
#gdscript
#func go_to_title(_body):
#	if is_game_over: return 
#	is_game_over = true
#	call_deferred("change_scene")
#为什么第一步 return：如果已经有别的车撞到了玩家，当前游戏已在结束流程中，后面再撞上来的车直接忽略。防止闪退。
#为什么第二步要 is_game_over = true：手动挂上“免死金牌”，告诉所有后续的碰撞代码：“别管我了，我死了，别去触发切场景了”。
#为什么第三步用 call_deferred：同上，保护物理引擎，防止崩溃。
#6. 切场景：为什么要给 change_scene 加一个 _args = null？
#gdscript
#func change_scene(_args = null):
#	if get_tree() != null:
#		get_tree().change_scene_to_file("res://scenes/Title.tscn")
#动机：change_scene 可能会被“终点信号”触发，也可能会被“撞车信号”触发。信号触发时，引擎会自动往函数里塞参数（比如撞到的玩家对象）。
#为什么要加 _args = null：如果不加这个，一旦信号传过来一个参数，而你的函数括号里是空的，Godot 就会报错：“你传了参数，我没地方接”。加了这个，相当于你在门口放了个“万能收纳筐”，传什么进来我都不嫌弃。
#为什么要 if get_tree() != null：这是最后一道防线。如果游戏场景已经被其他代码销毁了，get_tree() 就是空，你再调用它就会崩溃。确认它存在，再执行切换。
#7. 计时器加分：为什么要加 if is_game_over: return？
#gdscript
#func _on_score_timer_timeout() -> void:
#	if is_game_over: return 
#	score += 1
#	$CanvasLayer/Label.text = 'Time elapsed: ' + str(score)
#动机：玩家存活，每一秒加一分，并更新界面。
#为什么加锁：如果游戏已经结束（玩家死了，正在切场景），但计时器还在跑，就会出现“死人在天上飞，分数还在涨”的奇葩情况。加 if 直接拦住，保证只有活人才能得分。
	

extends Node2D
var bullet_scene = preload("res://scenes/bullets/bullet.tscn")

#为什么用 preload 而不是 load？
#preload 是编译时加载：游戏一启动/脚本一加载就把子弹场景读进内存，开火时直接复制，不会卡顿。
#load 是运行时加载：每次开火才去读硬盘，第一枪可能会掉帧。
#为什么存成变量 bullet_scene？
#把子弹场景（.tscn 图纸）缓存起来，后面每次开火直接拿这张图纸复印，不用重复写路径。

func _ready() -> void:
	var light_tween = create_tween()
	light_tween.set_loops()
	light_tween.tween_property($PointLight2D,"energy",1.5,0.3)
	light_tween.tween_property($PointLight2D,"energy",0.5,0.3)

#动机：视觉氛围 / 生命感
#如果灯光一直死板地亮着，无人机看起来像静止贴图。让光照能量在 0.5 和 1.5 之间来回渐变，会产生类似“呼吸灯 / 引擎脉冲”的效果，显得更生动或更危险。
#create_tween() 和之前子弹的区别：
#这里直接调 create_tween()（绑定在当前节点上），节点销毁时动画自动跟着销毁，比 get_tree().create_tween() 更干净。
#set_loops()：
#不填参数表示无限循环。如果不写这句，灯光只会亮一下暗一下就停了。
#两条 tween_property 为什么会来回闪？
#它们是按顺序排队执行的：
#先从当前值渐变到 1.5，耗时 0.3 秒；
#再从 1.5 渐变回 0.5，耗时 0.3 秒；
#因为设置了循环，又从 0.5 到 1.5……周而复始。

func _on_player_shoot(pos: Vector2, dir: Vector2) -> void:
	var bullet = bullet_scene.instantiate() as Area2D
	$Bullets.add_child(bullet)
	bullet.setup(pos,dir)
	
#函数名 _on_player_shoot 是编辑器自动生成的信号回调命名（收到玩家开火信号时触发）。参数 pos 和 dir 是玩家传过来的：从哪里射、往哪个方向射。
#第 1 行：var bullet = bullet_scene.instantiate() as Area2D
#instantiate()：把 .tscn 图纸实例化成一个真正存在于内存里的节点对象（但此时还没进入场景树，屏幕上看不见）。
#as Area2D：类型转换声明。告诉编辑器“这玩意儿是个 Area2D”，这样下面写 bullet.setup() 时会有代码补全，也能防止类型错误。
#第 2 行：$Bullets.add_child(bullet)
#为什么要挂到 $Bullets 下面，而不是直接 add_child(bullet)？
#场景整洁/分组管理：所有子弹统一塞进 $Bullets 子节点，以后想清空全场子弹、暂停子弹或者隐藏子弹，直接操作 $Bullets 就行，不会和无人机其他子节点混在一起。
#生命周期绑定：子弹成为当前场景树的一部分，才会开始执行它自己的 _ready() 和 _physics_process()。
#为什么必须先 add_child 再调 setup？
#add_child 会立刻触发子弹的 _ready()（播放弹出动画和音效）。
#如果先调 setup 再 add_child，虽然位置也能生效，但养成“先入树、再初始化状态”的习惯更稳妥，避免节点在树外设置某些依赖场景树的属性时报错。
#第 3 行：bullet.setup(pos,dir)
#调用上一条你问过的子弹脚本里的 setup。
#把玩家的位置和方向传进去，子弹内部自己算 position = pos + dir * 16（挪到枪口外，防自残），并记住 direction，之后每帧自己飞。

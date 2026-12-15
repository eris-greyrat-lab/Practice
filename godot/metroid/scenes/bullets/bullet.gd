extends Area2D

var direction: Vector2
var speed: = 100
func _ready() -> void:
	var tween = get_tree().create_tween()
	tween.tween_property($Sprite2D,"scale",Vector2.ONE,0.5).from(Vector2.ZERO)
	$AudioStreamPlayer2D.play()

#动机：游戏手感（Juice / 打击感）
#如果子弹一出来就是完整大小，会显得很生硬。这里做了一个 0.5秒从无到有（缩放从 0 到 1）的弹出动画，视觉上更有发射感。
#为什么要动 $Sprite2D 的 scale 而不是整个子弹的 scale？
#子弹根节点是 Area2D，如果缩放整个 Area2D，可能会影响碰撞框或方向计算；只缩放图片节点 Sprite2D 最安全。
#$AudioStreamPlayer2D.play()：
#子弹一出生就自动播放发射音效，不需要外部每次去记得调音频。
#get_tree().create_tween()（绑定到场景树

func setup(pos: Vector2, dir: Vector2):
	position = pos + dir * 16
	direction = dir

#为什么要有 setup？
#比如无人机被打爆、或者敌人开火时，它实例化（instantiate）了这颗子弹。但刚实例化时，子弹不知道从哪飞、往哪飞，所以通过 setup(发射者位置, 发射方向) 把数据“注入”进去。
#pos + dir * 16：为什么要加偏移？
#如果直接生成在发射者中心（pos），子弹一出来就会立刻撞到发射者自己，直接触发命中消失甚至扣自己血。
#沿着方向 dir 往外推 16 像素，相当于把子弹生成在枪口外面，避免自残。

func _physics_process(delta: float) -> void:
	position += direction * speed * delta

#为什么手动改 position？
#Area2D 没有内置的“速度”属性，所以每帧自己算位移：方向 × 速度 × 时间。
#为什么要乘 delta？
#delta 是上一帧到这一帧经过的时间（秒）。不乘 delta 的话，电脑 60帧 和 144帧 下子弹速度会不一样；乘了之后就是“每秒飞 100 像素”，帧率不影响速度。
#为什么放 _physics_process 而不是 _process？
#碰撞检测（body_entered）是按物理帧计算的。在 _physics_process 里移动，能保证每一帧移动后立刻准确检测碰撞，不容易出现“穿墙”或漏判。

func _on_body_entered(body: Node2D) -> void:
	if "hit" in body:
		body.hit()
	queue_free()

#为什么要写 if "hit" in body: 而不是判断类型？
#这叫鸭子类型（Duck Typing）：不管撞到的是无人机、玩家、Boss 还是箱子，子弹不需要知道对方是什么类。只要对方身上有 hit() 这个方法（比如无人机脚本里你刚才写的 func hit()），就调用它扣血。
#如果撞到的是墙（墙没有 hit() 方法），就不调用，不会报错。
#为什么 queue_free() 写在 if 外面？
#不管撞到有血量的敌人，还是撞到没有 hit 的墙，子弹撞到东西都应该消失。写在 if 外面保证撞任何东西都销毁子弹。
#为什么用 queue_free() 而不是 free()？
#queue_free() 会等当前帧物理处理结束后再安全删除节点，避免在碰撞信号还没处理完时直接把节点删掉导致游戏报错崩溃。

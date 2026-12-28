class_name YardStroke
extends Node
## 不用推近也能摸：从猫身上开始滑 = 摸它，从空地开始滑 = 看风景，只点一下照旧推近（我说的「摸猫是玩家无时无刻都能摸的」，12-29）。
## 远远看猫很小，手指比脸还大，所以碰到哪里都算摸头；分部位的摸法要推近才有。
## 躲猫猫时不算：滑到躲着的它不会露馅，照样是看风景。正在吃：小手摸得到，它照吃。睡着：滑过去不吵它，摸够 DOZE 秒才醒。
## 推近看饭盆、铲杂草、移东西时也一样；铲屎的近景自己有一套（scoop.gd）。

const START := 8.0               # 滑多远才算摸（点）
const DOZE := 0.8                # 睡着的要摸多久才醒
const STAY := 2.6                # 放开后它还等你多久
const SMALL := 0.45              # 远看时小手缩到多小，不然整张脸都盖住
const ROOM := 170.0              # 猫小，手指离开一点也还算摸着（猫图的像素）

var yard: Node2D
var from := Vector2.INF          # 手指按在猫身上的哪里；INF = 没有
var on := false                  # 正在摸
var calm := -1.0                 # 放开多久了；-1 = 没有在等
var _t := 0.0
var _called := false             # 叫它坐好让人摸了

func setup(y: Node2D) -> void:
	yard = y

## 小手是远看的样子（照手指算、都算头）
func far() -> bool:
	return on or calm >= 0.0

func _may(p: Vector2) -> bool:
	var c: YardCat = yard.cat
	if yard.scoop.state != "" or yard.nails.on or yard.shop.on or yard.focus == "cat" or yard.weeds.ask != "" or c.playing() or c.hiding():
		return false
	if c.body.get_parent() == null or not c.visible or c._covered(c.position):
		return false
	return c.hit((p - yard.world.position) / yard.world.scale.x)

func press(p: Vector2) -> bool:
	if not _may(p):
		return false
	from = p
	return true

## 手指动了、放开了。true = 归这里管
func input(e: InputEvent) -> bool:
	if from == Vector2.INF:
		return false
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:      # 在画面外放开的
			_let_go()
			return false
		if not on and e.position.distance_to(from) > START * yard.talk.unit:
			_begin()
		if on:
			yard.pet.move(e.position)
		return true
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		var was := on
		_let_go()
		return was
	return e is InputEventMouseButton

func _begin() -> void:
	on = true
	calm = -1.0
	_t = 0.0
	_called = yard.cat.petting()
	yard._press = Vector2.INF                     # 不再是点一下
	yard.pet.press(from)
	if yard.cat.busy_eating():
		yard.talk.say("让它先吃完吧")

func _let_go() -> void:
	from = Vector2.INF
	if on:
		on = false
		yard.pet.release()
		calm = 0.0 if _called else -1.0

## 马上不摸了：要做别的事（推近、铲屎、移东西……）。keep = 正要推近摸它，坐好的样子留着
func stop(keep := false) -> void:
	from = Vector2.INF
	if on:
		yard.pet.release()
	if (on or calm >= 0.0) and _called and not keep:
		_end()
	on = false
	calm = -1.0

func _end() -> void:
	var c: YardCat = yard.cat
	if c.petting() or c.plan.has("pet") or "pet" in c.player.queue:
		c.end_pet()

func live(d: float) -> void:
	if on:
		_t += d
		var c: YardCat = yard.cat
		if not _called and not c.busy_eating() and (_t > DOZE or not (c.player.act is LieAction or c.player.now == "doze" or c.bed != "")):
			_called = true
			c.come_pet()
	elif calm >= 0.0:
		calm += d
		if calm > STAY:
			calm = -1.0
			_end()

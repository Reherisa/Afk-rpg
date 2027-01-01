extends Node2D

const Data := preload("res://data.gd")
var ui := CanvasLayer.new()

func _ready() -> void:
	add_child(ui)
	_show()

static func path(slot: int) -> String:
	return "user://save_v4.json" if slot == 0 else "user://save_v4_%d.json" % (slot + 1)

func _button(x: float, y: float, w: float, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.position = Vector2(x, y)
	b.size = Vector2(w, 40)
	ui.add_child(b)
	return b

func _show() -> void:
	for c in ui.get_children():
		c.hide()
		c.queue_free()
	var left := (get_viewport_rect().size.x - 360) / 2
	_button(left, 30, 360, "FOX VILLAGE").disabled = true
	for i in 3:
		var y := 100 + i * 60
		if FileAccess.file_exists(path(i)):
			var d = JSON.parse_string(FileAccess.get_file_as_string(path(i)))
			var lv := int(d.level) if d is Dictionary else 1
			_button(left, y, 260, "Slot %d: Play (Lv %d)" % [i + 1, lv]).pressed.connect(_play.bind(i))
			var del := _button(left + 270, y, 90, "Delete")
			del.pressed.connect(func():
				if del.text == "Delete":
					del.text = "Sure?"
				else:
					DirAccess.remove_absolute(path(i))
					_show())
		else:
			_button(left, y, 175, "Slot %d: Warrior" % (i + 1)).pressed.connect(_play.bind(i))
			_button(left + 185, y, 175, "Slot %d: Mage" % (i + 1)).pressed.connect(_play.bind(i, "Mage"))

func _play(slot: int, job := "Warrior") -> void:
	ui.hide()
	var game := preload("res://main.gd").new()
	game.data.path = path(slot)
	game.data.new_job = job
	add_child(game)
	game.data.save()

# TEMP TEST (delete after use): verify flavor labels actually render in Bag + Shop.
# Run: Godot --headless --path <project> -s res://scripts/test_flavor.gd
extends SceneTree

var step: int = 0
var game = null
var ui = null
var bag_flavor: String = ""
var shop_flavor: String = ""

func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	game = scene.instantiate()
	root.add_child(game)

func _process(_delta: float) -> bool:
	step += 1
	if step == 3:
		ui = game._ui
		if ui == null:
			print("FLAVOR-TEST: no ui skin")
			quit(1)
			return true
		ui.show_hero = true
		ui.hero_tab = "bag"
		ui.sel_item = "sword_rusty_01"
		ui.refresh()
	elif step == 5:
		bag_flavor = _find_flavor()
		ui.show_hero = false
		ui.right_mode = "shop"
		ui.sel_shop = "sword_rusty_01"
		ui.refresh()
	elif step == 7:
		shop_flavor = _find_flavor()
		print("FLAVOR-TEST bag: [%s]" % bag_flavor)
		print("FLAVOR-TEST shop: [%s]" % shop_flavor)
		quit(0 if bag_flavor != "" and shop_flavor != "" else 1)
		return true
	return false

func _find_flavor() -> String:
	var stack: Array = [ui.root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label and String((n as Label).text).begins_with("Previous owner"):
			return (n as Label).text
		for ch in n.get_children():
			stack.append(ch)
	return ""

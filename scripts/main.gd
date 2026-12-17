extends Node2D
# WORST DUNGEON WINDOW — Prototype v2.5 — TIDY HUD LAYOUT
# + UI SKIN v1.0 (Claude): windows STATUS/HERO/MAP/SHOP + battle strip live in
#   scripts/ui_skin.gd. Hooks here are marked  # [UI_SKIN]. Battle Y moved +70.
# + ACT 2 (Claude): floors 11-20. Monsters = monsters-v2.json + monsters-act2.json,
#   floor count = number of monsters. Marked # [ACT2].
# + FAMILY (Claude): each act = 1 monster family + Mega boss (docs/ACT_BIOMES.md).
#   Monster sprite/scale come from monster data. Marked # [FAMILY].
# + LEVELS (Claude): hero level/XP (+12% HP & damage per level, max Lv 30),
#   XP potions (data/xp-potions.json), kill XP, party slots 4-5 bought with
#   gold. Marked # [LEVELS].
# Framed header bar (title left, buttons right, gold divider) + bottom status bar
# (gold/kills left, items right, log below) + ground strip heroes stand on.
# Each floor now uses its own name + bg colour from Claude's floors.json.
# Idle bob, attack lunge, monster red flash + shake, hurt shake, dead-hero fade,
# floating "+X Gold" popup on kill. No extra sprite frames needed.
# 12 heroes, 2 per role x 6 roles: Tank, Healer, Support, Assassin, Archer, Mage,
# Weapon Master. Starter party (free): Knight + Ranger + Sorcerer. Other 9 are
# recruited in the HEROES panel with gold. Party max 3 in battle.
# POSITION RULE: Tank + Weapon Master stand in FRONT. Monster hits the alive
# front-line hero first (Tank, then Weapon Master), then the back line.
# Speed = attacks per 1-second tick (0.5 = every other tick, 2.5 = 2-3 per tick).
# Defense = flat damage blocked per monster hit (min 1 damage taken).
# Passives (v1.1, skills are shown but not yet active abilities): Healer heals the
# lowest-HP ally +4 per tick; Support adds +3 party damage per tick (the song).
# New heroes use colored placeholder boxes first; pixel-art sprites come next.
# Window 960x540 on Play, FULL = exclusive fullscreen. Boss on floor 10.
# SHOP: all 50 items with rarity Common/Uncommon/Rare/Epic/Legendary, 6 per page.
# TWO MODES, one save: FULLSCREEN (opaque dark bg) / MINI TASKBAR (transparent,
# borderless, always on top — heroes fight ON the player's work screen).
# All text in English.

var gold: int = 0
var kills: int = 0
var floor_number: int = 1
var is_mini: bool = false
var bonus_damage: int = 0
var owned_items: Dictionary = {}

var all_heroes: Array = []
var recruited: Array = ["knight", "ranger", "sorcerer"]
var party_ids: Array = ["knight", "ranger", "sorcerer"]
var heroes: Array = []
var monsters: Array = []
var items: Array = []
var current_monster: Dictionary = {}
var monster_hp: int = 30
var monster_max_hp: int = 30
var monster_damage: int = 5

var bg_rect: ColorRect
var header_bar: ColorRect
var header_border: ColorRect
var bottom_bar: ColorRect
var bottom_border: ColorRect
var ground_rect: ColorRect
var floors: Array = []
var title_label: Label
var tagline_label: Label
var floor_label: Label
var gold_label: Label
var inventory_label: Label
var log_label: Label
var monster_name_label: Label
var monster_hp_label: Label
var monster_box: ColorRect
var mode_button: Button
var shop_button: Button
var heroes_button: Button
var bag_button: Button
var bag_panel: ColorRect
var bag_title: Label
var bag_hero_idx: int = 0
var shop_panel: ColorRect
var shop_title: Label
var heroes_panel: ColorRect
var heroes_title: Label
var shop_page: int = 0
var selected_slot: int = -1
# Active skill buff state (v1.6 — skills auto-cast when cooldown is ready).
var shield_ticks: int = 0
var taunt_ticks: int = 0
var song_ticks: int = 0
var curse_ticks: int = 0
var ranger_mult_ticks: int = 0
var ken_buff_ticks: int = 0
var sara_block_ticks: int = 0
var nina_mult: bool = false
var skill_bonus_damage: int = 0
var skill_msgs: Array = []
var anim_time: float = 0.0
var hero_visuals: Array = []
var hero_base_pos: Array = []
var monster_base_pos: Vector2 = Vector2(360, 204)
var attack_anim_time: float = 0.0
var monster_flash_time: float = 0.0
var hurt_hero_idx: int = -1
var hurt_time: float = 0.0
const SHOP_PER_PAGE: int = 6
const RARITY_COLORS: Dictionary = {"Common": "C0C0C0", "Uncommon": "5A9E4B", "Rare": "5B8DB2", "Epic": "9B59B6", "Legendary": "FFAA00"}
const EFFECT_SPRITES: Dictionary = {"fireball": "res://assets/sprites/fireball_32.png", "arrow": "res://assets/sprites/arrow_32.png", "slash": "res://assets/sprites/slash_32.png", "heal": "res://assets/sprites/heal_32.png"}
var hero_hp_labels: Array = []
var hero_slot_nodes: Array = []
var hero_slot_buttons: Array = []
var monster_sprite: Sprite2D
var timer: Timer
var sfx_player: AudioStreamPlayer
var _ui = null  # [UI_SKIN]
var monster_tint: Color = Color.WHITE  # [ACT2]
# [LEVELS] hero_progress: id -> {"level", "xp", "bonus_hp"}. party_slots 3..5.
const MAX_LEVEL: int = 30
const LEVEL_STAT_GAIN: float = 0.12
const SLOT_PRICES: Dictionary = {4: 250, 5: 600}
var hero_progress: Dictionary = {}
var party_slots: int = 3
# [LORE] floor intro + monster taunt toast (lore.json, Claude 11/12).
var lore_floors: Array = []
var lore_taunts: Array = []
var lore_line: String = ""
var lore_timer: float = 0.0
var lore_stage: int = 0  # 0 = intro, 1 = taunt, 2 = done

const HERO_COLORS: Dictionary = {"Knight": "FFC832", "Stonewall Sam": "8A8D91", "Sister Mildred": "E8E0D0", "Bard Bob": "C77DFF", "Shadow Nina": "3A3A4A", "Dagger Dan": "7A4A2B", "Ranger": "5A9E4B", "Crossbow Cleo": "2B6CB0", "Sorcerer": "5B8DB2", "Witch Wanda": "6B3FA0", "Weapon Master Ken": "D94F30", "Spear Sara": "E07A5F"}
const HERO_SPRITES: Dictionary = {"Knight": "res://assets/sprites/knight_32.png", "Ranger": "res://assets/sprites/ranger_32.png", "Sorcerer": "res://assets/sprites/sorcerer_32.png", "Stonewall Sam": "res://assets/sprites/stonewall_sam_32.png", "Sister Mildred": "res://assets/sprites/sister_mildred_32.png", "Bard Bob": "res://assets/sprites/bard_bob_32.png", "Shadow Nina": "res://assets/sprites/shadow_nina_32.png", "Dagger Dan": "res://assets/sprites/dagger_dan_32.png", "Crossbow Cleo": "res://assets/sprites/crossbow_cleo_32.png", "Witch Wanda": "res://assets/sprites/witch_wanda_32.png", "Weapon Master Ken": "res://assets/sprites/weapon_master_ken_32.png", "Spear Sara": "res://assets/sprites/spear_sara_32.png"}
const MONSTER_SPRITES: Dictionary = {1: "res://assets/sprites/window_slime_32.png", 2: "res://assets/sprites/basement_rat_32.png", 3: "res://assets/sprites/ceiling_spider_32.png", 4: "res://assets/sprites/bread_mold_32.png", 5: "res://assets/sprites/toilet_ghost_32.png", 6: "res://assets/sprites/attic_bat_32.png", 7: "res://assets/sprites/closet_skeleton_32.png", 8: "res://assets/sprites/mimic_chest_32.png", 9: "res://assets/sprites/intern_wizard_32.png", 10: "res://assets/sprites/worst_landlord_32.png"}

func _ready() -> void:
	get_tree().get_root().set_transparent_background(true)
	get_viewport().transparent_bg = true
	_load_heroes()
	_load_monsters()
	_load_items()
	_load_floors()
	_load_lore()  # [LORE]
	_load_save_data()
	_apply_party()
	_set_floor(1)
	_build_ui()
	_update_labels()
	# Audio: monster_hit SFX (Claude audio design 08 — first sound, 0.12s, soft).
	# v2.3: load the .wav if the editor has imported it, else synthesize the same
	# thud at runtime (scp'd files have no .import until the editor scans them).
	sfx_player = AudioStreamPlayer.new()
	var hit_stream: AudioStream = null
	if ResourceLoader.exists("res://assets/audio/monster_hit.wav"):
		hit_stream = load("res://assets/audio/monster_hit.wav")
	if hit_stream == null:
		hit_stream = _make_hit_sound()
	sfx_player.stream = hit_stream
	add_child(sfx_player)
	timer = Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_on_attack_tick)
	add_child(timer)

func _hero_by_id(hero_id: String) -> Dictionary:
	for h in all_heroes:
		if String(h.get("id", "")) == hero_id:
			return h
	return {}

func _load_heroes() -> void:
	var file := FileAccess.open("res://data/heroes.json", FileAccess.READ)
	if file == null:
		return
	var data = JSON.parse_string(file.get_as_text())
	if data is Array:
		for h in data:
			var hero: Dictionary = h.duplicate()
			hero["max_hp"] = int(hero.get("hp", 100))
			hero["hp"] = int(hero.get("hp", 100))
			hero["base_hp"] = int(hero.get("hp", 100))  # [LEVELS]
			hero["base_damage"] = int(hero.get("damage", 10))
			hero["level"] = 1
			hero["xp"] = 0
			hero["attack_acc"] = 0.0
			hero["lunge_time"] = 0.0
			hero["dash_time"] = 0.0
			hero["skill_cd"] = 5
			all_heroes.append(hero)
	if all_heroes.is_empty():
		all_heroes = [{"class": "Knight", "damage": 10, "defense": 5, "hp": 100, "max_hp": 100, "id": "knight", "name": "Knight", "position": "front", "role": "tank", "speed": 1.0, "unlock_gold": 0, "attack_acc": 0.0}]

func _apply_party() -> void:
	# Party order = party_ids order, exactly as the player arranged it.
	# (v2.0: NO front/back re-sorting — re-sorting undid every tap-to-swap.)
	heroes.clear()
	for hero_id in party_ids:
		var h: Dictionary = _hero_by_id(String(hero_id))
		if h.is_empty():
			continue
		heroes.append(h)

func _load_monsters() -> void:
	# [ACT2] Balanced Act 1 (monsters-v2) + Act 2 (floors 11-20), sorted by floor.
	monsters = []
	var sources: Array = ["res://data/monsters-v2.json", "res://data/monsters-act2.json"]
	if not FileAccess.file_exists("res://data/monsters-v2.json"):
		sources[0] = "res://data/monsters.json"
	for path in sources:
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var data = JSON.parse_string(file.get_as_text())
		if data is Array:
			monsters.append_array(data)
	monsters.sort_custom(func(a, b): return int(a.get("floor", 0)) < int(b.get("floor", 0)))
	if monsters.is_empty():
		monsters = [{"damage": 5, "drop_gold": 5, "floor": 1, "hp": 30, "id": "slime_window_01", "name": "Window Slime"}]

func _load_items() -> void:
	var file := FileAccess.open("res://data/items.json", FileAccess.READ)
	if file == null:
		return
	var data = JSON.parse_string(file.get_as_text())
	if data is Array:
		items = data
	# [LEVELS] XP potions go first in the shop.
	var xf := FileAccess.open("res://data/xp-potions.json", FileAccess.READ)
	if xf != null:
		var xd = JSON.parse_string(xf.get_as_text())
		if xd is Array:
			var merged: Array = xd.duplicate()
			merged.append_array(items)
			items = merged

func _load_floors() -> void:
	var file := FileAccess.open("res://data/floors.json", FileAccess.READ)
	if file == null:
		return
	var data = JSON.parse_string(file.get_as_text())
	if data is Array:
		floors = data

func _load_lore() -> void:  # [LORE]
	var file := FileAccess.open("res://data/lore.json", FileAccess.READ)
	if file == null:
		return
	var data = JSON.parse_string(file.get_as_text())
	if data is Dictionary:
		if data.get("floors") is Array:
			lore_floors = data["floors"]
		if data.get("taunts") is Array:
			lore_taunts = data["taunts"]

func _lore_intro(n: int) -> String:  # [LORE]
	for f in lore_floors:
		if int(f.get("floor", 0)) == n:
			return String(f.get("intro", ""))
	return ""

func _lore_taunt(monster_name: String) -> String:  # [LORE]
	for t in lore_taunts:
		if String(t.get("monster", "")) == monster_name:
			return String(t.get("taunt", ""))
	return ""

func _max_floor() -> int:  # [ACT2]
	return maxi(1, monsters.size())

func _floor_data(n: int) -> Dictionary:
	for f in floors:
		if int(f.get("floor", 0)) == n:
			return f
	return {}

func _set_floor(n: int) -> void:
	floor_number = n
	# v2.5: each floor has its own name + background colour (Claude floors.json).
	var fd: Dictionary = _floor_data(n)
	if not fd.is_empty():
		if bg_rect != null:
			bg_rect.color = Color(String(fd.get("bg_color", "#141013")))
		if ground_rect != null:
			var accent := Color(String(fd.get("accent_color", "#FFC832")))
			accent.a = 0.18
			ground_rect.color = accent
	if monsters.is_empty():
		return
	var idx: int = clampi(n - 1, 0, monsters.size() - 1)
	current_monster = monsters[idx]
	monster_max_hp = int(current_monster.get("hp", 30))
	monster_hp = monster_max_hp
	monster_damage = int(current_monster.get("damage", 5))
	# [LORE] Toast: floor intro 4s, then monster taunt 4s.
	lore_stage = 0
	lore_line = _lore_intro(n)
	lore_timer = 4.0
	if lore_line == "":
		lore_line = _lore_taunt(String(current_monster.get("name", "")))
		lore_stage = 1
	if lore_line != "":
		print("LORE floor %d: %s" % [n, lore_line])
	if monster_sprite != null:
		# [FAMILY] Monster art comes from the monster data first ("sprite", or a
		# recoloured "placeholder_sprite" until Muse draws it); old floor map last.
		monster_tint = Color.WHITE
		var path: String = String(current_monster.get("sprite", ""))
		if path == "" and current_monster.has("placeholder_sprite"):
			path = String(current_monster.get("placeholder_sprite"))
			if current_monster.has("placeholder_tint"):
				monster_tint = Color.WHITE.lerp(Color(String(current_monster.get("placeholder_tint"))), 0.55)
		if path == "":
			path = String(MONSTER_SPRITES.get(n, ""))
		# [FAMILY] Bigger mini-boss / boss, feet stay on the ground line (y 252).
		var sc: float = float(current_monster.get("scale", 1.5))
		monster_sprite.scale = Vector2(sc, sc)
		monster_base_pos = Vector2(384.0 - 16.0 * sc, 252.0 - 32.0 * sc)
		if path != "" and ResourceLoader.exists(path):
			var tex: Texture2D = load(path)
			if tex != null:
				monster_sprite.texture = tex
				monster_sprite.visible = true
				monster_box.visible = false
				return
		monster_sprite.visible = false
	if monster_box != null:
		monster_box.visible = true

func _build_ui() -> void:
	bg_rect = ColorRect.new()
	bg_rect.color = Color("141013")
	bg_rect.size = Vector2(480, 270)
	add_child(bg_rect)

	# v2.5 layout: framed header bar + bottom status bar + ground strip, so the
	# HUD stops floating loose over black and every floor gets its own colour.
	header_bar = ColorRect.new()
	header_bar.color = Color("1E1826")
	header_bar.position = Vector2(0, 0)
	header_bar.size = Vector2(480, 36)
	add_child(header_bar)
	header_border = ColorRect.new()
	header_border.color = Color("FFC832")
	header_border.position = Vector2(0, 36)
	header_border.size = Vector2(480, 2)
	add_child(header_border)
	ground_rect = ColorRect.new()
	ground_rect.color = Color(1, 1, 1, 0.1)
	ground_rect.position = Vector2(0, 182)
	ground_rect.size = Vector2(480, 54)
	add_child(ground_rect)
	bottom_bar = ColorRect.new()
	bottom_bar.color = Color("1E1826")
	bottom_bar.position = Vector2(0, 236)
	bottom_bar.size = Vector2(480, 34)
	add_child(bottom_bar)
	bottom_border = ColorRect.new()
	bottom_border.color = Color("FFC832")
	bottom_border.position = Vector2(0, 236)
	bottom_border.size = Vector2(480, 2)
	add_child(bottom_border)
	# Apply this floor's colours now ( _set_floor ran before the rects existed).
	var fd0: Dictionary = _floor_data(floor_number)
	if not fd0.is_empty():
		bg_rect.color = Color(String(fd0.get("bg_color", "#141013")))
		var accent0 := Color(String(fd0.get("accent_color", "#FFC832")))
		accent0.a = 0.18
		ground_rect.color = accent0

	title_label = _make_label("WORST DUNGEON WINDOW", Vector2(12, 8), 13, Color("FFC832"))
	add_child(title_label)
	tagline_label = _make_label("", Vector2(16, 30), 9, Color("E8E0D0"))
	add_child(tagline_label)
	floor_label = _make_label("", Vector2(0, 46), 12, Color("E8E0D0"))
	floor_label.size = Vector2(480, 14)
	floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(floor_label)

	mode_button = Button.new()
	mode_button.text = "MINI"
	mode_button.position = Vector2(420, 6)
	mode_button.size = Vector2(48, 24)
	mode_button.pressed.connect(_toggle_mode)
	add_child(mode_button)

	shop_button = Button.new()
	shop_button.text = "SHOP"
	shop_button.position = Vector2(360, 6)
	shop_button.size = Vector2(52, 24)
	shop_button.pressed.connect(_toggle_shop)
	add_child(shop_button)

	heroes_button = Button.new()
	heroes_button.text = "HEROES"
	heroes_button.position = Vector2(296, 6)
	heroes_button.size = Vector2(58, 24)
	heroes_button.pressed.connect(_toggle_heroes)
	add_child(heroes_button)

	bag_button = Button.new()
	bag_button.text = "BAG"
	bag_button.position = Vector2(232, 6)
	bag_button.size = Vector2(58, 24)
	bag_button.pressed.connect(_toggle_bag)
	add_child(bag_button)

	_rebuild_party_ui()

	monster_box = ColorRect.new()
	monster_box.color = Color("A62639")
	monster_box.position = Vector2(360, 204)
	monster_box.size = Vector2(48, 48)
	add_child(monster_box)
	monster_sprite = Sprite2D.new()
	var slime_tex: Texture2D = load("res://assets/sprites/window_slime_32.png")
	if slime_tex != null:
		monster_sprite.texture = slime_tex
		monster_sprite.centered = false
		monster_sprite.position = Vector2(360, 204)
		monster_sprite.scale = Vector2(1.5, 1.5)
		monster_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(monster_sprite)
		monster_box.visible = false
	monster_name_label = _make_label("", Vector2(332, 188), 10, Color("E8E0D0"))
	add_child(monster_name_label)
	monster_hp_label = _make_label("", Vector2(348, 204), 10, Color("A62639"))
	add_child(monster_hp_label)

	gold_label = _make_label("", Vector2(12, 242), 11, Color("FFC832"))
	add_child(gold_label)
	inventory_label = _make_label("", Vector2(180, 242), 10, Color("E8E0D0"))
	inventory_label.size = Vector2(288, 14)
	inventory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(inventory_label)
	log_label = _make_label("The party enters the dungeon...", Vector2(12, 256), 10, Color("6B6570"))
	add_child(log_label)

	_build_shop_panel()
	_build_heroes_panel()
	_build_backpack_panel()
	# [UI_SKIN] new framed windows + battle strip (scripts/ui_skin.gd).
	if ResourceLoader.exists("res://scripts/ui_skin.gd"):
		_ui = load("res://scripts/ui_skin.gd").new()
		add_child(_ui)
		_ui.setup(self)

func _process(delta: float) -> void:
	anim_time += delta
	# [LORE] Toast sequence: intro 4s -> taunt 4s -> hide.
	if lore_timer > 0.0:
		lore_timer -= delta
		if lore_timer <= 0.0:
			if lore_stage == 0:
				lore_stage = 1
				lore_line = _lore_taunt(String(current_monster.get("name", "")))
				lore_timer = 4.0 if lore_line != "" else 0.0
				if lore_line != "":
					print("LORE taunt: %s" % lore_line)
			else:
				lore_line = ""
	if attack_anim_time > 0.0:
		attack_anim_time -= delta
	if monster_flash_time > 0.0:
		monster_flash_time -= delta
	if hurt_time > 0.0:
		hurt_time -= delta
	# Idle bob + attack lunge + hurt shake for heroes.
	for i in range(hero_visuals.size()):
		if i >= heroes.size() or i >= hero_base_pos.size():
			continue
		# v2.2: check validity BEFORE the typed assignment — assigning a freed
		# instance to a typed var throws every frame and stalls the game.
		var raw_visual = hero_visuals[i]
		if raw_visual == null or not is_instance_valid(raw_visual):
			continue
		var visual: CanvasItem = raw_visual
		var base: Vector2 = hero_base_pos[i]
		var offset := Vector2.ZERO
		if int(heroes[i].get("hp", 0)) > 0:
			offset.y = sin(anim_time * 2.0 + float(i) * 1.3) * 1.5
			var role: String = String(heroes[i].get("role", ""))
			var dash: float = float(heroes[i].get("dash_time", 0.0))
			var swing: float = 0.0
			var punch: float = 0.0
			if dash > 0.0 and (role == "tank" or role == "assassin" or role == "weapon_master"):
				# Melee dash: run to the monster, hit, run back (0.6s total).
				heroes[i]["dash_time"] = maxf(dash - delta, 0.0)
				var p: float = (0.6 - heroes[i]["dash_time"]) / 0.6
				var dash_dist: float = monster_base_pos.x - base.x - 56.0
				if p < 0.45:
					offset.x = dash_dist * (p / 0.45)
				elif p < 0.65:
					offset.x = dash_dist
				else:
					offset.x = dash_dist * (1.0 - (p - 0.65) / 0.35)
				# Running legs: fast bob while dashing; big sword swing at the hit.
				offset.y += absf(sin(p * PI * 4.0)) * 2.0
				swing = sin(p * PI) * 0.35
				punch = sin(p * PI) * 0.12
			else:
				# Ranged / healer / support: small shooting hop in place.
				var lunge: float = float(heroes[i].get("lunge_time", 0.0))
				if lunge > 0.0:
					heroes[i]["lunge_time"] = maxf(lunge - delta, 0.0)
					var sp: float = (0.3 - heroes[i]["lunge_time"]) / 0.3
					offset.x = sin(sp * PI) * 10.0
					if role == "archer":
						# Bow draw: lean back, then snap forward on release.
						swing = -0.15 + sp * 0.25
						punch = sin(sp * PI) * 0.06
					elif role == "mage":
						# Cast: rise up and lean back, then push forward.
						offset.y -= sin(sp * PI) * 4.0
						swing = -0.1 + sp * 0.1
					else:
						# Healer / support: gentle sway.
						swing = sin(sp * PI) * 0.08
			visual.rotation = swing
			visual.scale = Vector2(1.5 * (1.0 + punch), 1.5 * (1.0 - punch * 0.5))
			if hurt_hero_idx == i and hurt_time > 0.0:
				offset.x += sin(hurt_time * 40.0) * 2.0
		else:
			visual.rotation = 0.0
			visual.scale = Vector2(1.5, 1.5)
		visual.position = base + offset
		# v2.1: click area follows the hero, even mid-dash.
		if i < hero_slot_buttons.size() and is_instance_valid(hero_slot_buttons[i]):
			(hero_slot_buttons[i] as Button).position = visual.position + Vector2(-8, -8)
	# Monster idle bob + red flash when hit.
	var monster_visual: CanvasItem = null
	if monster_sprite != null and monster_sprite.visible:
		monster_visual = monster_sprite
	elif monster_box != null and monster_box.visible:
		monster_visual = monster_box
	if monster_visual != null:
		monster_visual.position = monster_base_pos + Vector2(0, sin(anim_time * 1.5) * 1.0)
		if monster_sprite != null:
			monster_sprite.modulate = Color(2.0, 0.6, 0.6) if monster_flash_time > 0.0 else monster_tint

func _spawn_attack_effect(from_pos: Vector2, to_pos: Vector2, kind: String, delay: float = 0.0) -> void:
	var path: String = String(EFFECT_SPRITES.get(kind, ""))
	if path == "":
		return
	var tex: Texture2D = load(path)
	if tex == null:
		return
	var effect := Sprite2D.new()
	effect.texture = tex
	effect.centered = false
	effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind == "slash":
		effect.position = to_pos
		add_child(effect)
		var slash_tween := create_tween()
		if delay > 0.0:
			slash_tween.tween_interval(delay)
		slash_tween.tween_property(effect, "modulate:a", 0.0, 0.25)
		slash_tween.tween_callback(effect.queue_free)
		return
	effect.position = from_pos
	add_child(effect)
	var tween := create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_property(effect, "position", to_pos, 0.25)
	tween.tween_callback(effect.queue_free)

func _effect_kind_for(hero: Dictionary) -> String:
	match String(hero.get("role", "")):
		"mage":
			return "fireball"
		"archer":
			return "arrow"
		"healer", "support":
			return "heal"
		_:
			return "slash"

func _spawn_gold_popup(amount: int) -> void:
	var popup := _make_label("+%d Gold" % amount, Vector2(340, 200), 11, Color("FFC832"))
	add_child(popup)
	var tween := create_tween()
	tween.tween_property(popup, "position:y", 184.0, 0.8)
	tween.parallel().tween_property(popup, "modulate:a", 0.0, 0.8)
	tween.tween_callback(popup.queue_free)

func _rebuild_party_ui() -> void:
	# v2.2: queue_free, not free — freeing a slot button inside its own pressed
	# signal deleted it mid-emission and left freed refs behind.
	for node in hero_slot_nodes:
		if is_instance_valid(node):
			node.queue_free()
	hero_slot_nodes.clear()
	hero_slot_buttons.clear()
	hero_hp_labels.clear()
	hero_visuals.clear()
	hero_base_pos.clear()
	var party_size: int = heroes.size()
	var slot_idx: int = 0
	for hero in heroes:
		# v2.0: front line (tank, slot 0) stands RIGHT, closest to the monster;
		# back line stands LEFT. Slot x is mirrored from the old left-to-right order.
		# [LEVELS] tighter spacing when 4-5 heroes are in the party.
		var spacing: float = 56.0 if party_size <= 3 else (48.0 if party_size == 4 else 42.0)
		var x0: float = 40.0 if party_size <= 3 else 22.0
		var x: float = x0 + float(party_size - 1 - slot_idx) * spacing
		var hero_name: String = String(hero.get("name", "Knight"))
		var visual: CanvasItem = null
		var sprite_path: String = String(HERO_SPRITES.get(hero_name, ""))
		if sprite_path != "":
			var tex: Texture2D = load(sprite_path)
			if tex != null:
				var sprite := Sprite2D.new()
				sprite.texture = tex
				sprite.centered = false
				sprite.position = Vector2(x, 204)
				sprite.scale = Vector2(1.5, 1.5)
				sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				add_child(sprite)
				hero_slot_nodes.append(sprite)
				visual = sprite
		if visual == null:
			visual = _make_hero_box(hero_name, x)
			hero_slot_nodes.append(visual)
		hero_visuals.append(visual)
		hero_base_pos.append(Vector2(x, 204))
		var short_names: Dictionary = {"Knight": "KNIGHT", "Stonewall Sam": "STONEWALL", "Sister Mildred": "MILDRED", "Bard Bob": "BOB", "Shadow Nina": "NINA", "Dagger Dan": "DAN", "Ranger": "RANGER", "Crossbow Cleo": "CLEO", "Sorcerer": "SORCERER", "Witch Wanda": "WANDA", "Weapon Master Ken": "KEN", "Spear Sara": "SARA"}
		var name_label := _make_label(String(short_names.get(hero_name, hero_name.to_upper())), Vector2(x - 4, 188), 8, Color("E8E0D0"))
		add_child(name_label)
		hero_slot_nodes.append(name_label)
		var hp_label := _make_label("", Vector2(x - 6, 204), 9, Color("5A9E4B"))
		add_child(hp_label)
		hero_slot_nodes.append(hp_label)
		hero_hp_labels.append(hp_label)
		# Tap a hero to select, tap another to swap their positions.
		# v2.1: the click area follows the hero visual (melee heroes dash away
		# from their slot, so a static button misses most clicks on them).
		var slot_button := Button.new()
		slot_button.text = ""
		slot_button.flat = true
		slot_button.modulate = Color(1, 1, 1, 0)
		slot_button.position = Vector2(x - 8, 196)
		slot_button.size = Vector2(48, 48)
		slot_button.pressed.connect(_on_hero_slot_pressed.bind(slot_idx))
		add_child(slot_button)
		hero_slot_nodes.append(slot_button)
		hero_slot_buttons.append(slot_button)
		if slot_idx == selected_slot:
			var marker := _make_label("▼", Vector2(x + 10, 184), 10, Color("FFC832"))
			add_child(marker)
			hero_slot_nodes.append(marker)
		slot_idx += 1

func _on_hero_slot_pressed(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= heroes.size():
		return
	if selected_slot == -1:
		selected_slot = slot_idx
		log_label.text = "%s selected — tap another hero to swap positions." % String(heroes[slot_idx].get("name", "Hero"))
		_rebuild_party_ui()
		return
	if selected_slot == slot_idx:
		selected_slot = -1
		log_label.text = "Selection cleared."
		_rebuild_party_ui()
		return
	var id_a: String = String(heroes[selected_slot].get("id", ""))
	var id_b: String = String(heroes[slot_idx].get("id", ""))
	var pos_a: int = party_ids.find(id_a)
	var pos_b: int = party_ids.find(id_b)
	if pos_a >= 0 and pos_b >= 0:
		party_ids[pos_a] = id_b
		party_ids[pos_b] = id_a
		log_label.text = "%s and %s swapped positions!" % [String(heroes[selected_slot].get("name", "Hero")), String(heroes[slot_idx].get("name", "Hero"))]
	selected_slot = -1
	_apply_party()
	_rebuild_party_ui()
	_save_game()
	_update_labels()

func _make_hero_box(hero_name: String, x: float) -> ColorRect:
	var box := ColorRect.new()
	box.color = Color(String(HERO_COLORS.get(hero_name, "FFC832")))
	box.position = Vector2(x, 204)
	box.size = Vector2(48, 48)
	add_child(box)
	return box

func _build_shop_panel() -> void:
	shop_panel = ColorRect.new()
	shop_panel.color = Color("2A2430")
	shop_panel.position = Vector2(20, 40)
	shop_panel.size = Vector2(440, 210)
	shop_panel.visible = false
	add_child(shop_panel)
	shop_title = _make_label("SHOP — all 50 items, rarity from Common to Legendary", Vector2(30, 46), 10, Color("FFC832"))
	shop_title.visible = false
	add_child(shop_title)
	for i in range(SHOP_PER_PAGE):
		var ly: float = 66.0 + i * 26.0
		var label := _make_label("", Vector2(30, ly), 10, Color("E8E0D0"))
		label.visible = false
		add_child(label)
		var buy := Button.new()
		buy.text = "BUY"
		buy.position = Vector2(380, ly - 2)
		buy.size = Vector2(50, 18)
		buy.visible = false
		add_child(buy)
		shop_panel.set_meta("row_%d" % i, [label, buy])
	var prev_button := Button.new()
	prev_button.text = "< PREV"
	prev_button.position = Vector2(30, 226)
	prev_button.size = Vector2(60, 20)
	prev_button.visible = false
	prev_button.pressed.connect(_change_shop_page.bind(-1))
	add_child(prev_button)
	shop_panel.set_meta("prev", prev_button)
	var page_label := _make_label("", Vector2(210, 228), 10, Color("E8E0D0"))
	page_label.visible = false
	add_child(page_label)
	shop_panel.set_meta("page_label", page_label)
	var next_button := Button.new()
	next_button.text = "NEXT >"
	next_button.position = Vector2(370, 226)
	next_button.size = Vector2(60, 20)
	next_button.visible = false
	next_button.pressed.connect(_change_shop_page.bind(1))
	add_child(next_button)
	shop_panel.set_meta("next", next_button)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.position = Vector2(400, 46)
	close_button.size = Vector2(50, 18)
	close_button.visible = false
	close_button.pressed.connect(_toggle_shop)
	add_child(close_button)
	shop_panel.set_meta("close", close_button)

func _shop_page_count() -> int:
	if items.is_empty():
		return 1
	return int(ceil(float(items.size()) / float(SHOP_PER_PAGE)))

func _change_shop_page(delta: int) -> void:
	shop_page = clampi(shop_page + delta, 0, _shop_page_count() - 1)
	_refresh_shop()

func _refresh_shop() -> void:
	var start: int = shop_page * SHOP_PER_PAGE
	for i in range(SHOP_PER_PAGE):
		if not shop_panel.has_meta("row_%d" % i):
			continue
		var row: Array = shop_panel.get_meta("row_%d" % i)
		var label := row[0] as Label
		var buy := row[1] as Button
		var idx: int = start + i
		if idx >= items.size():
			label.visible = false
			buy.visible = false
			continue
		var item: Dictionary = items[idx]
		var rarity: String = String(item.get("rarity", "Common"))
		label.text = "%s [%s] — %dg (+%d dmg, +%d HP)" % [String(item.get("name", "Item")), rarity.to_upper(), int(item.get("price", 0)), int(item.get("stat_damage", 0)), int(item.get("stat_hp", 0))]
		label.add_theme_color_override("font_color", Color(String(RARITY_COLORS.get(rarity, "C0C0C0"))))
		label.visible = shop_panel.visible
		buy.visible = shop_panel.visible
		for c in buy.pressed.get_connections():
			buy.pressed.disconnect(c["callable"])
		buy.pressed.connect(_on_buy_pressed.bind(String(item.get("id", ""))))
	(shop_panel.get_meta("page_label") as Label).text = "Page %d / %d" % [shop_page + 1, _shop_page_count()]

func _set_shop_visible(v: bool) -> void:
	shop_panel.visible = v
	shop_title.visible = v
	(shop_panel.get_meta("close") as Button).visible = v
	(shop_panel.get_meta("prev") as Button).visible = v
	(shop_panel.get_meta("next") as Button).visible = v
	(shop_panel.get_meta("page_label") as Label).visible = v
	if v:
		_refresh_shop()
	else:
		for i in range(SHOP_PER_PAGE):
			if shop_panel.has_meta("row_%d" % i):
				var row: Array = shop_panel.get_meta("row_%d" % i)
				(row[0] as Label).visible = false
				(row[1] as Button).visible = false

func _toggle_shop() -> void:
	if is_mini:
		return
	if _ui != null:  # [UI_SKIN]
		_ui.toggle("shop")
		return
	_set_heroes_visible(false)
	_set_bag_visible(false)
	_set_shop_visible(not shop_panel.visible)

func _build_heroes_panel() -> void:
	heroes_panel = ColorRect.new()
	heroes_panel.color = Color("2A2430")
	heroes_panel.position = Vector2(20, 40)
	heroes_panel.size = Vector2(440, 210)
	heroes_panel.visible = false
	add_child(heroes_panel)
	heroes_title = _make_label("HEROES — recruit with gold, tap to add/remove (party max 3)", Vector2(30, 46), 10, Color("FFC832"))
	heroes_title.visible = false
	add_child(heroes_title)
	for i in range(all_heroes.size()):
		var hero: Dictionary = all_heroes[i]
		var col: int = 0 if i < 6 else 1
		var row: int = i % 6
		var lx: float = 30.0 + col * 220.0
		var ly: float = 66.0 + row * 26.0
		var role_short: Dictionary = {"tank": "TANK", "healer": "HEAL", "support": "SUPP", "assassin": "ASIN", "archer": "ARCH", "mage": "MAGE", "weapon_master": "WMST"}
		var short_name: String = String(hero.get("name", "Hero")).replace("Weapon Master Ken", "W.M. Ken").replace("Stonewall Sam", "Stonewall").replace("Sister Mildred", "S. Mildred").replace("Crossbow Cleo", "C. Cleo").replace("Shadow Nina", "S. Nina").replace("Witch Wanda", "W. Wanda").replace("Dagger Dan", "D. Dan").replace("Spear Sara", "S. Sara").replace("Bard Bob", "B. Bob")
		var text: String = "%s [%s] HP%d D%d" % [short_name, String(role_short.get(String(hero.get("role", "")), "?")), int(hero.get("hp", 0)), int(hero.get("damage", 0))]
		var label := _make_label(text, Vector2(lx, ly), 9, Color("E8E0D0"))
		label.visible = false
		add_child(label)
		var btn := Button.new()
		btn.position = Vector2(lx + 148, ly - 2)
		btn.size = Vector2(62, 18)
		btn.visible = false
		btn.pressed.connect(_on_hero_button_pressed.bind(String(hero.get("id", ""))))
		add_child(btn)
		heroes_panel.set_meta("row_%d" % i, [label, btn])
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.position = Vector2(400, 226)
	close_button.size = Vector2(50, 20)
	close_button.visible = false
	close_button.pressed.connect(_toggle_heroes)
	add_child(close_button)
	heroes_panel.set_meta("close", close_button)

func _refresh_heroes_panel() -> void:
	for i in range(all_heroes.size()):
		if not heroes_panel.has_meta("row_%d" % i):
			continue
		var row: Array = heroes_panel.get_meta("row_%d" % i)
		var hero: Dictionary = all_heroes[i]
		var hero_id: String = String(hero.get("id", ""))
		var btn := row[1] as Button
		if not recruited.has(hero_id):
			btn.text = "%dg" % int(hero.get("unlock_gold", 0))
		elif party_ids.has(hero_id):
			btn.text = "IN PARTY"
		else:
			btn.text = "ADD"

func _set_heroes_visible(v: bool) -> void:
	heroes_panel.visible = v
	heroes_title.visible = v
	(heroes_panel.get_meta("close") as Button).visible = v
	if v:
		_refresh_heroes_panel()
	for i in range(all_heroes.size()):
		if heroes_panel.has_meta("row_%d" % i):
			var row: Array = heroes_panel.get_meta("row_%d" % i)
			(row[0] as Label).visible = v
			(row[1] as Button).visible = v

func _toggle_heroes() -> void:
	if is_mini:
		return
	if _ui != null:  # [UI_SKIN]
		_ui.toggle("recruit")
		return
	_set_shop_visible(false)
	_set_bag_visible(false)
	_set_heroes_visible(not heroes_panel.visible)

func _on_hero_button_pressed(hero_id: String) -> void:
	var hero: Dictionary = _hero_by_id(hero_id)
	if hero.is_empty():
		return
	if not recruited.has(hero_id):
		var price: int = int(hero.get("unlock_gold", 0))
		if gold < price:
			log_label.text = "Not enough gold for %s!" % String(hero.get("name", "Hero"))
			return
		gold -= price
		recruited.append(hero_id)
		if party_ids.size() < party_slots:  # [LEVELS]
			party_ids.append(hero_id)
			log_label.text = "%s recruited and joined the party!" % String(hero.get("name", "Hero"))
		else:
			log_label.text = "%s recruited! Party is full — remove one first." % String(hero.get("name", "Hero"))
	elif party_ids.has(hero_id):
		if party_ids.size() <= 1:
			log_label.text = "Party needs at least 1 hero!"
			return
		party_ids.erase(hero_id)
		log_label.text = "%s left the party." % String(hero.get("name", "Hero"))
	else:
		if party_ids.size() >= party_slots:  # [LEVELS]
			log_label.text = "Party is full — remove one first."
			return
		party_ids.append(hero_id)
		log_label.text = "%s joined the party!" % String(hero.get("name", "Hero"))
	_apply_party()
	selected_slot = -1
	_rebuild_party_ui()
	_refresh_heroes_panel()
	_save_game()
	_update_labels()

func _on_buy_pressed(item_id: String) -> void:
	var item: Dictionary = {}
	for it in items:
		if String(it.get("id", "")) == item_id:
			item = it
			break
	if item.is_empty():
		return
	var price: int = int(item.get("price", 0))
	if gold < price:
		log_label.text = "Not enough gold for %s!" % String(item.get("name", "Item"))
		return
	if String(item.get("type", "")) == "xp_potion":  # [LEVELS] stored, used later from the bag
		gold -= price
		owned_items[item_id] = int(owned_items.get(item_id, 0)) + 1
		log_label.text = "Bought %s! Use it in the HERO bag." % String(item.get("name", "Item"))
		_save_game()
		_update_labels()
		return
	gold -= price
	bonus_damage += int(item.get("stat_damage", 0))
	var hp_gain: int = int(item.get("stat_hp", 0))
	if String(item.get("id", "")).contains("potion"):
		for hero in heroes:
			hero["hp"] = mini(int(hero.get("hp", 0)) + hp_gain, int(hero.get("max_hp", 100)))
	elif hp_gain > 0 and not heroes.is_empty():
		var tank: Dictionary = heroes[0]
		tank["max_hp"] = int(tank.get("max_hp", 100)) + hp_gain
		tank["hp"] = int(tank.get("hp", 0)) + hp_gain
		tank["bonus_hp"] = int(tank.get("bonus_hp", 0)) + hp_gain  # [LEVELS] kept across level-ups
	owned_items[item_id] = int(owned_items.get(item_id, 0)) + 1
	log_label.text = "Bought %s! +%d dmg." % [String(item.get("name", "Item")), int(item.get("stat_damage", 0))]
	_save_game()
	_update_labels()

# BACKPACK panel (v1.9) — Character-window style like the reference:
# tan frame, dark brown inner, hero portrait + Lv bar, stat rows (base+bonus),
# class header, 4x3 item grid coloured by rarity, bottom gold/kills/items line.
func _build_backpack_panel() -> void:
	bag_panel = ColorRect.new()
	bag_panel.color = Color("C89B6A")
	bag_panel.position = Vector2(20, 40)
	bag_panel.size = Vector2(440, 210)
	bag_panel.visible = false
	add_child(bag_panel)
	var inner := ColorRect.new()
	inner.color = Color("4A2C20")
	inner.position = Vector2(24, 44)
	inner.size = Vector2(432, 202)
	inner.visible = false
	add_child(inner)
	bag_panel.set_meta("inner", inner)
	bag_title = _make_label("BACKPACK", Vector2(30, 46), 12, Color("FFC832"))
	bag_title.visible = false
	add_child(bag_title)
	var close_button := Button.new()
	close_button.text = "X"
	close_button.position = Vector2(428, 44)
	close_button.size = Vector2(24, 18)
	close_button.visible = false
	close_button.pressed.connect(_toggle_bag)
	add_child(close_button)
	bag_panel.set_meta("close", close_button)
	var header_bar := ColorRect.new()
	header_bar.color = Color("6B3A2A")
	header_bar.position = Vector2(30, 66)
	header_bar.size = Vector2(200, 20)
	header_bar.visible = false
	add_child(header_bar)
	var header_label := _make_label("", Vector2(34, 68), 10, Color("E8E0D0"))
	header_label.visible = false
	add_child(header_label)
	bag_panel.set_meta("header_bar", header_bar)
	bag_panel.set_meta("header_label", header_label)
	var class_bar := ColorRect.new()
	class_bar.color = Color("6B3A2A")
	class_bar.position = Vector2(240, 66)
	class_bar.size = Vector2(190, 20)
	class_bar.visible = false
	add_child(class_bar)
	var class_label := _make_label("", Vector2(244, 68), 10, Color("E8E0D0"))
	class_label.visible = false
	add_child(class_label)
	bag_panel.set_meta("class_bar", class_bar)
	bag_panel.set_meta("class_label", class_label)
	var portrait_slot := ColorRect.new()
	portrait_slot.color = Color("2A1A12")
	portrait_slot.position = Vector2(30, 92)
	portrait_slot.size = Vector2(64, 64)
	portrait_slot.visible = false
	add_child(portrait_slot)
	var portrait := Sprite2D.new()
	portrait.centered = false
	portrait.position = Vector2(46, 108)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.visible = false
	add_child(portrait)
	bag_panel.set_meta("portrait_slot", portrait_slot)
	bag_panel.set_meta("portrait", portrait)
	var switch_buttons: Array = []
	for i in range(3):
		var sw := Button.new()
		sw.text = ""
		sw.position = Vector2(102, 92 + i * 24)
		sw.size = Vector2(96, 20)
		sw.visible = false
		sw.pressed.connect(_on_bag_hero_selected.bind(i))
		add_child(sw)
		switch_buttons.append(sw)
	bag_panel.set_meta("switch_buttons", switch_buttons)
	var stat_labels: Array = []
	for i in range(4):
		var sl := _make_label("", Vector2(30, 162 + i * 14), 10, Color("E8E0D0"))
		sl.visible = false
		add_child(sl)
		stat_labels.append(sl)
	bag_panel.set_meta("stat_labels", stat_labels)
	var slot_nodes: Array = []
	for row in range(3):
		for col in range(4):
			var slot := ColorRect.new()
			slot.color = Color("2A1A12")
			slot.position = Vector2(240 + col * 46, 92 + row * 46)
			slot.size = Vector2(40, 40)
			slot.visible = false
			add_child(slot)
			var letter := _make_label("", Vector2(240 + col * 46 + 14, 92 + row * 46 + 12), 12, Color("FFFFFF"))
			letter.visible = false
			add_child(letter)
			slot_nodes.append([slot, letter])
	bag_panel.set_meta("slot_nodes", slot_nodes)
	var bottom_label := _make_label("", Vector2(240, 230), 10, Color("FFC832"))
	bottom_label.visible = false
	add_child(bottom_label)
	bag_panel.set_meta("bottom_label", bottom_label)

func _on_bag_hero_selected(idx: int) -> void:
	if idx >= 0 and idx < heroes.size():
		bag_hero_idx = idx
		_refresh_bag()

func _refresh_bag() -> void:
	if heroes.is_empty():
		return
	bag_hero_idx = clampi(bag_hero_idx, 0, heroes.size() - 1)
	var hero: Dictionary = heroes[bag_hero_idx]
	(bag_panel.get_meta("header_label") as Label).text = "Lv.%d - %s [%s]" % [floor_number, String(hero.get("name", "Hero")), String(hero.get("role", "")).to_upper()]
	(bag_panel.get_meta("class_label") as Label).text = "CLASS: %s" % String(hero.get("class", "")).to_upper()
	var portrait := bag_panel.get_meta("portrait") as Sprite2D
	var tex_path: String = String(HERO_SPRITES.get(String(hero.get("name", "")), ""))
	if tex_path != "":
		var tex: Texture2D = load(tex_path)
		if tex != null:
			portrait.texture = tex
	var switch_buttons: Array = bag_panel.get_meta("switch_buttons")
	for i in range(switch_buttons.size()):
		var sw := switch_buttons[i] as Button
		if i < heroes.size():
			sw.text = String(heroes[i].get("name", ""))
			sw.visible = bag_panel.visible
		else:
			sw.visible = false
	var stat_labels: Array = bag_panel.get_meta("stat_labels")
	(stat_labels[0] as Label).text = "HP %d/%d" % [int(hero.get("hp", 0)), int(hero.get("max_hp", 100))]
	(stat_labels[1] as Label).text = "DMG %d+%d" % [int(hero.get("damage", 10)), bonus_damage]
	(stat_labels[2] as Label).text = "DEF %d" % int(hero.get("defense", 0))
	(stat_labels[3] as Label).text = "SPD %.1f  -  %s" % [float(hero.get("speed", 1.0)), String(hero.get("skill", ""))]
	var by_id: Dictionary = {}
	for it in items:
		by_id[String(it.get("id", ""))] = it
	var owned_ids: Array = owned_items.keys()
	var slot_nodes: Array = bag_panel.get_meta("slot_nodes")
	var total_items: int = 0
	for n in owned_items.values():
		total_items += int(n)
	for i in range(slot_nodes.size()):
		var slot := (slot_nodes[i] as Array)[0] as ColorRect
		var letter := (slot_nodes[i] as Array)[1] as Label
		if i < owned_ids.size():
			var item: Dictionary = by_id.get(String(owned_ids[i]), {})
			var rarity: String = String(item.get("rarity", "Common"))
			slot.color = Color(String(RARITY_COLORS.get(rarity, "C0C0C0")))
			letter.text = String(item.get("name", "?")).substr(0, 1).to_upper()
			slot.visible = bag_panel.visible
			letter.visible = bag_panel.visible
		else:
			slot.color = Color("2A1A12")
			letter.text = ""
			slot.visible = bag_panel.visible
			letter.visible = false
	(bag_panel.get_meta("bottom_label") as Label).text = "Gold %d   Kills %d   Items %d" % [gold, kills, total_items]

func _set_bag_visible(v: bool) -> void:
	bag_panel.visible = v
	(bag_panel.get_meta("inner") as ColorRect).visible = v
	bag_title.visible = v
	(bag_panel.get_meta("close") as Button).visible = v
	(bag_panel.get_meta("header_bar") as ColorRect).visible = v
	(bag_panel.get_meta("header_label") as Label).visible = v
	(bag_panel.get_meta("class_bar") as ColorRect).visible = v
	(bag_panel.get_meta("class_label") as Label).visible = v
	(bag_panel.get_meta("portrait_slot") as ColorRect).visible = v
	(bag_panel.get_meta("portrait") as Sprite2D).visible = v
	for sl in bag_panel.get_meta("stat_labels") as Array:
		(sl as Label).visible = v
	for sn in bag_panel.get_meta("slot_nodes") as Array:
		((sn as Array)[0] as ColorRect).visible = v
	(bag_panel.get_meta("bottom_label") as Label).visible = v
	if v:
		_refresh_bag()
	else:
		for sw in bag_panel.get_meta("switch_buttons") as Array:
			(sw as Button).visible = false
		for sn in bag_panel.get_meta("slot_nodes") as Array:
			((sn as Array)[1] as Label).visible = false

func _toggle_bag() -> void:
	if is_mini:
		return
	if _ui != null:  # [UI_SKIN]
		_ui.toggle("bag")
		return
	_set_shop_visible(false)
	_set_heroes_visible(false)
	_set_bag_visible(not bag_panel.visible)

func _make_label(text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_event := event as InputEventKey
		if key_event.keycode == KEY_M:
			_toggle_mode()
		elif key_event.keycode == KEY_B:
			_toggle_shop()
		elif key_event.keycode == KEY_H:
			_toggle_heroes()
		elif key_event.keycode == KEY_I:
			_toggle_bag()

func _toggle_mode() -> void:
	if is_mini:
		_set_full_mode()
	else:
		_set_mini_mode()

func _set_mini_mode() -> void:
	is_mini = true
	mode_button.text = "FULL"
	_set_shop_visible(false)
	_set_heroes_visible(false)
	_set_bag_visible(false)
	get_viewport().transparent_bg = true
	RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(480, 270))
	bg_rect.visible = false
	header_bar.visible = false
	header_border.visible = false
	ground_rect.visible = false
	bottom_bar.visible = false
	bottom_border.visible = false
	floor_label.visible = false
	title_label.visible = false
	tagline_label.visible = false
	log_label.visible = false
	shop_button.visible = false
	heroes_button.visible = false
	bag_button.visible = false
	if _ui != null:  # [UI_SKIN]
		_ui.set_mini(true)

func _set_full_mode() -> void:
	is_mini = false
	mode_button.text = "MINI"
	get_viewport().transparent_bg = false
	RenderingServer.set_default_clear_color(Color("141013"))
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT, false)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, false)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	bg_rect.visible = true
	header_bar.visible = true
	header_border.visible = true
	ground_rect.visible = true
	bottom_bar.visible = true
	bottom_border.visible = true
	floor_label.visible = true
	title_label.visible = true
	tagline_label.visible = true
	log_label.visible = true
	shop_button.visible = true
	heroes_button.visible = true
	bag_button.visible = true
	if _ui != null:  # [UI_SKIN]
		_ui.set_mini(false)

func _alive_heroes() -> Array:
	var alive: Array = []
	for hero in heroes:
		if int(hero.get("hp", 0)) > 0:
			alive.append(hero)
	return alive

func _make_hit_sound() -> AudioStreamWAV:
	# Procedural monster_hit: 0.12s soft thud, sine 320→130 Hz pitch bend + noise.
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.stereo = false
	var n: int = int(22050 * 0.12)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(n):
		var t: float = float(i) / 22050.0
		var freq: float = 320.0 * pow(130.0 / 320.0, t / 0.12)
		phase += TAU * freq / 22050.0
		var env: float = exp(-t * 55.0)
		var noise: float = rng.randf_range(-1.0, 1.0) * exp(-t * 220.0) * 0.5
		var s: float = (sin(phase) * 0.7 + noise) * env * 0.35
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	stream.data = data
	return stream

func _hero_pos(hero: Dictionary) -> Vector2:
	var idx: int = heroes.find(hero)
	if idx >= 0 and idx < hero_base_pos.size():
		return hero_base_pos[idx]
	return Vector2(40, 204)

func _lowest_ally(alive: Array) -> Dictionary:
	var lowest: Dictionary = alive[0]
	for ally in alive:
		if int(ally.get("hp", 0)) < int(lowest.get("hp", 0)):
			lowest = ally
	return lowest

func _cast_skill(hero: Dictionary, alive: Array) -> void:
	var hero_id: String = String(hero.get("id", ""))
	var skill_name: String = String(hero.get("skill", "Skill"))
	skill_msgs.append("%s uses %s!" % [String(hero.get("name", "Hero")), skill_name])
	match hero_id:
		"knight":
			shield_ticks = 3
			_spawn_attack_effect(_hero_pos(hero), _hero_pos(hero), "heal")
		"stonewall_sam":
			taunt_ticks = 5
			_spawn_attack_effect(_hero_pos(hero), _hero_pos(hero), "slash")
		"sister_mildred":
			var ally: Dictionary = _lowest_ally(alive)
			ally["hp"] = mini(int(ally.get("hp", 0)) + 30, int(ally.get("max_hp", 100)))
			_spawn_attack_effect(_hero_pos(hero), _hero_pos(ally), "heal")
		"bard_bob":
			song_ticks = 5
			_spawn_attack_effect(_hero_pos(hero), _hero_pos(hero), "heal")
		"shadow_nina":
			nina_mult = true
			_spawn_attack_effect(_hero_pos(hero), monster_base_pos, "slash")
		"dagger_dan":
			skill_bonus_damage += int(hero.get("damage", 18)) * 2
			_spawn_attack_effect(_hero_pos(hero), monster_base_pos, "slash")
			_spawn_attack_effect(_hero_pos(hero), monster_base_pos, "slash", 0.09)
		"ranger":
			ranger_mult_ticks = 3
			_spawn_attack_effect(_hero_pos(hero), monster_base_pos, "arrow")
			_spawn_attack_effect(_hero_pos(hero), monster_base_pos, "arrow", 0.09)
		"crossbow_cleo":
			skill_bonus_damage += 20
			_spawn_attack_effect(_hero_pos(hero), monster_base_pos, "arrow")
		"sorcerer":
			skill_bonus_damage += 30
			_spawn_attack_effect(_hero_pos(hero), monster_base_pos, "fireball")
			_spawn_attack_effect(_hero_pos(hero), monster_base_pos, "fireball", 0.09)
		"witch_wanda":
			curse_ticks = 5
			_spawn_attack_effect(_hero_pos(hero), monster_base_pos, "fireball")
		"weapon_master_ken":
			ken_buff_ticks = 6
			_spawn_attack_effect(_hero_pos(hero), _hero_pos(hero), "slash")
		"spear_sara":
			skill_bonus_damage += int(hero.get("damage", 14))
			sara_block_ticks = 3
			_spawn_attack_effect(_hero_pos(hero), monster_base_pos, "slash")

func _front_target(alive: Array) -> Dictionary:
	if taunt_ticks > 0:
		for hero in alive:
			if String(hero.get("id", "")) == "stonewall_sam":
				return hero
	for hero in alive:
		if String(hero.get("position", "back")) == "front":
			return hero
	return alive[0]

func _on_attack_tick() -> void:
	if monster_hp <= 0:
		return
	var alive: Array = _alive_heroes()
	if alive.is_empty():
		for hero in heroes:
			hero["hp"] = int(hero.get("max_hp", 100))
		log_label.text = "Party wiped... but gets back up!"
		_update_labels()
		return
	var total_damage: int = bonus_damage
	skill_msgs.clear()
	# Active skills: auto-cast when cooldown is ready.
	for hero in alive:
		hero["skill_cd"] = int(hero.get("skill_cd", 0)) - 1
		if int(hero.get("skill_cd", 0)) <= 0:
			_cast_skill(hero, alive)
			hero["skill_cd"] = int(hero.get("skill_cooldown", 12))
	for hero in alive:
		var acc: float = float(hero.get("attack_acc", 0.0)) + float(hero.get("speed", 1.0))
		var attacks: int = int(acc)
		hero["attack_acc"] = acc - float(attacks)
		if attacks > 0:
			var dmg: int = int(hero.get("damage", 10))
			if String(hero.get("id", "")) == "weapon_master_ken" and ken_buff_ticks > 0:
				dmg += 5
			if String(hero.get("id", "")) == "ranger" and ranger_mult_ticks > 0:
				dmg *= 2
			if String(hero.get("id", "")) == "shadow_nina" and nina_mult:
				dmg *= 3
				nina_mult = false
			total_damage += dmg * attacks
			hero["lunge_time"] = 0.3
			var attack_role: String = String(hero.get("role", ""))
			if attack_role == "tank" or attack_role == "assassin" or attack_role == "weapon_master":
				hero["dash_time"] = 0.6
			var hero_idx: int = heroes.find(hero)
			var from_pos: Vector2 = hero_base_pos[hero_idx] if hero_idx >= 0 and hero_idx < hero_base_pos.size() else Vector2(40, 204)
			var kind: String = _effect_kind_for(hero)
			var target_pos: Vector2 = monster_base_pos
			if kind == "heal":
				var lowest: Dictionary = alive[0]
				for ally in alive:
					if int(ally.get("hp", 0)) < int(lowest.get("hp", 0)):
						lowest = ally
				var ally_idx: int = heroes.find(lowest)
				if ally_idx >= 0 and ally_idx < hero_base_pos.size():
					target_pos = hero_base_pos[ally_idx]
				else:
					target_pos = from_pos
			for n in range(attacks):
				_spawn_attack_effect(from_pos, target_pos, kind, 0.09 * float(n))
		if String(hero.get("role", "")) == "support":
			total_damage += 3
	# Healer passive: heal the lowest-HP alive ally +4 per tick.
	for hero in alive:
		if String(hero.get("role", "")) == "healer":
			var lowest: Dictionary = alive[0]
			for ally in alive:
				if int(ally.get("hp", 0)) < int(lowest.get("hp", 0)):
					lowest = ally
			lowest["hp"] = mini(int(lowest.get("hp", 0)) + 4, int(lowest.get("max_hp", 100)))
	total_damage += skill_bonus_damage
	skill_bonus_damage = 0
	if song_ticks > 0:
		total_damage = int(float(total_damage) * 1.5)
	monster_hp -= total_damage
	monster_flash_time = 0.25
	if total_damage > 0 and sfx_player != null and sfx_player.stream != null:
		sfx_player.play()
	# Buff timers tick down.
	shield_ticks = maxi(0, shield_ticks - 1)
	taunt_ticks = maxi(0, taunt_ticks - 1)
	song_ticks = maxi(0, song_ticks - 1)
	curse_ticks = maxi(0, curse_ticks - 1)
	ranger_mult_ticks = maxi(0, ranger_mult_ticks - 1)
	ken_buff_ticks = maxi(0, ken_buff_ticks - 1)
	sara_block_ticks = maxi(0, sara_block_ticks - 1)
	var skill_prefix: String = ""
	if not skill_msgs.is_empty():
		skill_prefix = " ".join(skill_msgs) + " "
	log_label.text = "%sParty hits %s for %d!" % [skill_prefix, String(current_monster.get("name", "Monster")), total_damage]
	if monster_hp <= 0:
		monster_hp = 0
		kills += 1
		_grant_kill_xp(int(current_monster.get("drop_gold", 5)))  # [LEVELS]
		gold += int(current_monster.get("drop_gold", 5))
		_spawn_gold_popup(int(current_monster.get("drop_gold", 5)))
		log_label.text = "%s defeated! +%d Gold." % [String(current_monster.get("name", "Monster")), int(current_monster.get("drop_gold", 5))]
		if _level_up_msg != "":  # [LEVELS]
			log_label.text += " " + _level_up_msg
			_level_up_msg = ""
		monster_box.visible = false
		if monster_sprite != null:
			monster_sprite.visible = false
		_save_game()
		_update_labels()
		await get_tree().create_timer(1.5).timeout
		if floor_number >= _max_floor():  # [ACT2]
			log_label.text = "DUNGEON CLEARED! The worst heroes win. (MVP Demo Complete)"
			_update_labels()
			timer.stop()
			return
		_set_floor(floor_number + 1)
		log_label.text = "Floor %d: A wild %s appears!" % [floor_number, String(current_monster.get("name", "Monster"))]
		if floor_number > 1 and (floor_number - 1) % 10 == 0:  # [ACT2][FAMILY] new act banner
			var act_name: String = "Act %d" % ((floor_number - 1) / 10 + 1)
			if _ui != null and _ui.has_method("act_data"):
				act_name = "ACT %d: %s" % [(floor_number - 1) / 10 + 1, String(_ui.act_data((floor_number - 1) / 10 + 1).get("name", ""))]
			log_label.text = "%s! A wild %s appears!" % [act_name, String(current_monster.get("name", "Monster"))]
		_update_labels()
		return
	# Monster hits the front line first (Tank, then Weapon Master), then back line.
	var target: Dictionary = _front_target(alive)
	var taken: int = 0
	if shield_ticks > 0:
		taken = 0
	else:
		var md: int = monster_damage
		if curse_ticks > 0:
			md = maxi(1, md / 2)
		var target_def: int = int(target.get("defense", 0))
		if String(target.get("id", "")) == "weapon_master_ken" and ken_buff_ticks > 0:
			target_def += 3
		taken = maxi(1, md - target_def)
		if sara_block_ticks > 0:
			taken = maxi(0, taken - 5)
	target["hp"] = int(target.get("hp", 0)) - taken
	hurt_hero_idx = heroes.find(target)
	hurt_time = 0.3
	if int(target.get("hp", 0)) <= 0:
		target["hp"] = 0
		log_label.text = "%s fell! %s takes the hit next." % [String(target.get("name", "Hero")), String(current_monster.get("name", "Monster"))]
	_update_labels()

func _update_labels() -> void:
	var fname: String = String(_floor_data(floor_number).get("name", "DARK FOREST"))
	floor_label.text = "FLOOR %d / %d — %s" % [floor_number, _max_floor(), fname.to_upper()]
	for i in range(heroes.size()):
		if i < hero_hp_labels.size():
			var hero: Dictionary = heroes[i]
			var hp_text: String = "HP %d/%d" % [int(hero.get("hp", 0)), int(hero.get("max_hp", 100))]
			if int(hero.get("skill_cd", 99)) <= 0:
				hp_text += " !"
			(hero_hp_labels[i] as Label).text = hp_text
		if i < hero_visuals.size() and is_instance_valid(hero_visuals[i]):
			var visual: CanvasItem = hero_visuals[i]
			visual.modulate.a = 0.35 if int(heroes[i].get("hp", 0)) <= 0 else 1.0
	monster_name_label.text = String(current_monster.get("name", "Monster")).to_upper()
	monster_hp_label.text = "HP %d/%d" % [monster_hp, monster_max_hp]
	gold_label.text = "Gold: %d   Kills: %d   Party: %d/%d" % [gold, kills, _alive_heroes().size(), party_slots]
	var owned_count: int = 0
	for k in owned_items:
		owned_count += int(owned_items[k])
	inventory_label.text = "Items: %d   Bonus dmg: +%d   Heroes: %d/12" % [owned_count, bonus_damage, recruited.size()]
	if _ui != null:  # [UI_SKIN]
		_ui.refresh()

func _save_game() -> void:
	var file := FileAccess.open("user://savegame.save", FileAccess.WRITE)
	if file != null:
		file.store_var({"gold": gold, "kills": kills, "bonus_damage": bonus_damage, "owned_items": owned_items, "recruited": recruited, "party_ids": party_ids, "party_slots": party_slots, "hero_progress": _collect_progress()})

func _load_save_data() -> void:
	if not FileAccess.file_exists("user://savegame.save"):
		return
	var file := FileAccess.open("user://savegame.save", FileAccess.READ)
	if file == null:
		return
	var data: Dictionary = file.get_var()
	gold = int(data.get("gold", 0))
	kills = int(data.get("kills", 0))
	party_slots = clampi(int(data.get("party_slots", 3)), 3, 5)  # [LEVELS]
	var prog = data.get("hero_progress", {})
	if prog is Dictionary:
		for h in all_heroes:
			var p = prog.get(String(h.get("id", "")), null)
			if p is Dictionary:
				h["level"] = clampi(int(p.get("level", 1)), 1, MAX_LEVEL)
				h["xp"] = int(p.get("xp", 0))
				h["bonus_hp"] = int(p.get("bonus_hp", 0))
				_apply_level_stats(h, true)
	bonus_damage = int(data.get("bonus_damage", 0))
	if data.has("owned_items"):
		owned_items = data.get("owned_items", {})
	if data.has("recruited") and (data.get("recruited") is Array) and not (data.get("recruited") as Array).is_empty():
		recruited = data.get("recruited")
	if data.has("party_ids") and (data.get("party_ids") is Array) and not (data.get("party_ids") as Array).is_empty():
		var valid_party: Array = []
		for hero_id in data.get("party_ids"):
			if recruited.has(String(hero_id)) and not _hero_by_id(String(hero_id)).is_empty():
				valid_party.append(String(hero_id))
		if not valid_party.is_empty() and valid_party.size() <= 5:
			party_ids = valid_party


# ---------------------------------------------------------------- [LEVELS]

func xp_to_next(level: int) -> int:
	return 40 * level

func _apply_level_stats(h: Dictionary, full_heal: bool = false) -> void:
	var mult: float = 1.0 + LEVEL_STAT_GAIN * float(int(h.get("level", 1)) - 1)
	var old_max: int = int(h.get("max_hp", 100))
	var new_max: int = int(round(float(h.get("base_hp", 100)) * mult)) + int(h.get("bonus_hp", 0))
	h["max_hp"] = new_max
	h["damage"] = int(round(float(h.get("base_damage", 10)) * mult))
	if full_heal:
		h["hp"] = new_max
	else:
		h["hp"] = clampi(int(h.get("hp", 0)) + (new_max - old_max), 0, new_max)

func add_hero_xp(hero_id: String, amount: int) -> int:
	# Returns how many levels were gained.
	var h: Dictionary = _hero_by_id(hero_id)
	if h.is_empty() or amount <= 0:
		return 0
	var gained: int = 0
	h["xp"] = int(h.get("xp", 0)) + amount
	while int(h.get("level", 1)) < MAX_LEVEL and int(h["xp"]) >= xp_to_next(int(h["level"])):
		h["xp"] = int(h["xp"]) - xp_to_next(int(h["level"]))
		h["level"] = int(h["level"]) + 1
		gained += 1
	if int(h.get("level", 1)) >= MAX_LEVEL:
		h["xp"] = 0
	if gained > 0:
		_apply_level_stats(h)
		if int(h.get("hp", 0)) > 0:
			h["hp"] = int(h.get("max_hp", 100))  # level-up heals
	return gained

func _grant_kill_xp(drop_gold: int) -> void:
	var xp: int = maxi(1, drop_gold / 2)
	var ups: Array = []
	for h in heroes:
		if add_hero_xp(String(h.get("id", "")), xp) > 0:
			ups.append("%s Lv.%d" % [String(h.get("name", "")), int(h.get("level", 1))])
	if not ups.is_empty():
		_level_up_msg = "LEVEL UP! " + ", ".join(ups)

var _level_up_msg: String = ""

func use_xp_potion(item_id: String, hero_id: String) -> void:
	var count: int = int(owned_items.get(item_id, 0))
	if count <= 0:
		return
	var item: Dictionary = {}
	for it in items:
		if String(it.get("id", "")) == item_id:
			item = it
			break
	if String(item.get("type", "")) != "xp_potion":
		return
	var h: Dictionary = _hero_by_id(hero_id)
	if h.is_empty():
		return
	if int(h.get("level", 1)) >= MAX_LEVEL:
		log_label.text = "%s is already max level!" % String(h.get("name", "Hero"))
		return
	if count <= 1:
		owned_items.erase(item_id)
	else:
		owned_items[item_id] = count - 1
	var up: int = add_hero_xp(hero_id, int(item.get("xp", 0)))
	if up > 0:
		log_label.text = "LEVEL UP! %s is now Lv.%d!" % [String(h.get("name", "Hero")), int(h.get("level", 1))]
	else:
		log_label.text = "%s drinks %s: +%d XP." % [String(h.get("name", "Hero")), String(item.get("name", "")), int(item.get("xp", 0))]
	_save_game()
	_update_labels()

func buy_party_slot() -> void:
	var next: int = party_slots + 1
	if not SLOT_PRICES.has(next):
		return
	var price: int = int(SLOT_PRICES[next])
	if gold < price:
		log_label.text = "Party slot %d costs %d gold." % [next, price]
		return
	gold -= price
	party_slots = next
	log_label.text = "Party slot %d unlocked! Recruit or add a hero to fill it." % next
	_save_game()
	_update_labels()

func _collect_progress() -> Dictionary:
	var out: Dictionary = {}
	for h in all_heroes:
		out[String(h.get("id", ""))] = {"level": int(h.get("level", 1)), "xp": int(h.get("xp", 0)), "bonus_hp": int(h.get("bonus_hp", 0))}
	return out

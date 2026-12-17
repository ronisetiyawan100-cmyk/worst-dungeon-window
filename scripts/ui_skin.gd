extends CanvasLayer
# WORST DUNGEON WINDOW — UI SKIN v1.0 (Claude)
# Layout inspired by the reference: three framed windows on top
# (STATUS · HERO · MAP/SHOP) and a battle strip along the bottom.
# All frames are drawn in code from the STYLE_BIBLE palette, so it works with
# zero image assets. When Muse delivers PNGs, drop them in res://assets/ui/
# (see muse-claude/11-claude-untuk-muse.md) and they replace the drawn parts.
# main.gd only needs 6 small hooks; game logic stays in main.gd.

const C_BLACK := Color("141013")
const C_DARK := Color("2A2430")
const C_GREY := Color("6B6570")
const C_BONE := Color("E8E0D0")
const C_GOLD := Color("FFC832")
const C_LAVA := Color("E86A33")
const C_RED := Color("A62639")
const C_GREEN := Color("5A9E4B")
const C_BLUE := Color("5B8DB2")
const C_PURPLE := Color("7A5AC8")
const C_WOOD := Color("6B4A2F")
const C_SKIN := Color("E8B48A")
# Derived UI tones (darker mixes of the palette).
const C_METAL := Color("3A2F38")
const C_METAL_HI := Color("5A4E58")
const C_INNER := Color("221519")
const C_SECTION := Color("3B2420")
const C_SECTION_HI := Color("57352A")
const C_PARCH := Color("C89B6A")
const C_PARCH_DK := Color("A87C52")

const RARITY_ORDER: Array = ["Legendary", "Epic", "Rare", "Uncommon", "Common"]
const ROLE_COLORS: Dictionary = {"tank": "FFC832", "healer": "E8E0D0", "support": "7A5AC8", "assassin": "A62639", "archer": "5A9E4B", "mage": "5B8DB2", "weapon_master": "E86A33"}

const TOP_H: float = 16.0
const WIN_Y: float = 18.0
const WIN_H: float = 174.0
const WIN_W: float = 156.0
const WIN_X: Array = [4.0, 162.0, 320.0]
const STRIP_Y: float = 194.0
const GROUND_Y: float = 248.0

var game = null
var font_title: Font = null
var font_body: Font = null
var theme_ui: Theme = null

var root: Control
var backdrop: Control
var overlay: Control
var topbar: Control
var gold_label: Label
var toolbar_buttons: Array = []
var windows: Dictionary = {}
var contents: Dictionary = {}

var show_status: bool = true
var show_hero: bool = true
var right_mode: String = "map"   # "map" | "shop" | ""
var hero_tab: String = "bag"      # "bag" | "recruit"
var sel_hero: int = 0
var sel_item: String = ""
var sel_shop: String = ""
var sel_recruit: String = ""
var sel_floor: int = -1
var slot_prompt: bool = false   # [LEVELS] "unlock party slot?" prompt in HERO
var map_act: int = 0   # 0 = follow current floor
var shop_page: int = 0
var recruit_page: int = 0
var is_mini: bool = false
var flavor: Dictionary = {}
var acts: Array = []  # [BIOME]
var sprite_cache: Dictionary = {}

const SHOP_COLS: int = 6
const SHOP_ROWS: int = 4

# ---------------------------------------------------------------- setup

func setup(g) -> void:
	game = g
	layer = 5
	_load_fonts()
	_build_theme()
	_load_flavor()
	_load_acts()  # [BIOME]
	# Backdrop sits BEHIND the battle sprites (inside main's own canvas).
	backdrop = _Backdrop.new()
	backdrop.ui = self
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.size = Vector2(480, 270)
	game.add_child(backdrop)
	game.move_child(backdrop, game.bg_rect.get_index() + 1)
	root = Control.new()
	root.size = Vector2(480, 270)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme_ui
	add_child(root)
	overlay = _Overlay.new()
	overlay.ui = self
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.size = Vector2(480, 270)
	root.add_child(overlay)
	_build_topbar()
	_make_window("status", "STATUS", 0)
	_make_window("hero", "HERO", 1)
	_make_window("map", "MAP", 2)
	_make_window("shop", "SHOP", 2)
	_restyle_main_nodes()
	set_mini(false)
	refresh()

func _load_fonts() -> void:
	font_title = _load_font("res://assets/fonts/Silkscreen-Bold.ttf")
	font_body = _load_font("res://assets/fonts/PixelifySans.ttf")
	if font_body == null:
		font_body = ThemeDB.fallback_font
	if font_title == null:
		font_title = font_body

func _load_font(path: String) -> Font:
	var f: FontFile = null
	if ResourceLoader.exists(path):
		f = load(path) as FontFile
	if f == null and FileAccess.file_exists(path):
		f = FontFile.new()
		f.load_dynamic_font(path)
	if f == null:
		return null
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return f

func _build_theme() -> void:
	theme_ui = Theme.new()
	theme_ui.default_font = font_body
	theme_ui.default_font_size = 8
	theme_ui.set_color("font_color", "Label", C_BONE)
	theme_ui.set_font("font", "Button", font_title)
	theme_ui.set_font_size("font_size", "Button", 8)
	theme_ui.set_color("font_color", "Button", C_BONE)
	theme_ui.set_color("font_hover_color", "Button", C_GOLD)
	theme_ui.set_color("font_pressed_color", "Button", C_GOLD)
	theme_ui.set_color("font_focus_color", "Button", C_BONE)
	theme_ui.set_color("font_disabled_color", "Button", C_GREY)
	theme_ui.set_stylebox("normal", "Button", _btn_box(C_METAL, C_METAL_HI))
	theme_ui.set_stylebox("hover", "Button", _btn_box(Color("4A3C48"), C_GOLD.darkened(0.3)))
	theme_ui.set_stylebox("pressed", "Button", _btn_box(C_RED.darkened(0.2), C_GOLD))
	theme_ui.set_stylebox("disabled", "Button", _btn_box(C_DARK, C_DARK))
	theme_ui.set_stylebox("focus", "Button", StyleBoxEmpty.new())

func _btn_box(fill: Color, top: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = C_BLACK
	sb.set_border_width_all(1)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	sb.shadow_color = top
	sb.shadow_size = 0
	sb.expand_margin_top = 0
	# Top highlight line drawn as an inner border colour trick.
	sb.border_width_top = 1
	sb.anti_aliasing = false
	return sb

func _load_flavor() -> void:
	var file := FileAccess.open("res://data/items-flavor.json", FileAccess.READ)
	if file == null:
		return
	var data = JSON.parse_string(file.get_as_text())
	if data is Dictionary:
		flavor = data

func _load_acts() -> void:  # [BIOME]
	var file := FileAccess.open("res://data/acts.json", FileAccess.READ)
	if file == null:
		return
	var data = JSON.parse_string(file.get_as_text())
	if data is Array:
		acts = data

func act_data(n: int) -> Dictionary:  # [BIOME] main.gd's act banner uses this.
	for a in acts:
		if int(a.get("act", 0)) == n:
			return a
	return {}

func _act_of_floor(f: int) -> int:  # [BIOME]
	return clampi((f - 1) / 10 + 1, 1, 10)

func _const(name: String):
	var m: Dictionary = game.get_script().get_script_constant_map()
	return m.get(name, {})

func _restyle_main_nodes() -> void:
	# Old HUD parts that the new layout replaces.
	for n in [game.header_bar, game.header_border, game.bottom_bar, game.bottom_border, game.ground_rect, game.title_label, game.tagline_label, game.gold_label, game.inventory_label, game.floor_label, game.monster_name_label, game.monster_hp_label, game.bag_button, game.heroes_button, game.shop_button]:
		if n != null:
			n.visible = false
	var log: Label = game.log_label
	if log != null:
		log.position = Vector2(152, 257)
		log.size = Vector2(172, 12)
		log.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		log.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		log.add_theme_font_override("font", font_body)
		log.add_theme_font_size_override("font_size", 8)
		log.add_theme_color_override("font_color", C_BONE)
		log.add_theme_color_override("font_outline_color", C_BLACK)
		log.add_theme_constant_override("outline_size", 3)
	var mb: Button = game.mode_button
	if mb != null:
		mb.theme = theme_ui
		mb.position = Vector2(438, 2)
		mb.size = Vector2(38, 12)

# ---------------------------------------------------------------- public hooks

func set_mini(v: bool) -> void:
	is_mini = v
	topbar.visible = not v
	backdrop.visible = not v
	for n in [game.header_bar, game.header_border, game.bottom_bar, game.bottom_border, game.ground_rect, game.title_label, game.tagline_label, game.gold_label, game.inventory_label, game.floor_label, game.monster_name_label, game.monster_hp_label, game.bag_button, game.heroes_button, game.shop_button]:
		if n != null:
			n.visible = false
	if game.mode_button != null:
		game.mode_button.visible = v
	_apply_window_visibility()
	refresh()

func toggle(which: String) -> void:
	if is_mini:
		return
	match which:
		"status":
			show_status = not show_status
		"hero":
			show_hero = not show_hero
		"bag":
			if show_hero and hero_tab == "bag":
				show_hero = false
			else:
				show_hero = true
				hero_tab = "bag"
		"recruit":
			if show_hero and hero_tab == "recruit":
				show_hero = false
			else:
				show_hero = true
				hero_tab = "recruit"
		"map":
			right_mode = "" if right_mode == "map" else "map"
		"shop":
			right_mode = "" if right_mode == "shop" else "shop"
	_apply_window_visibility()
	refresh()

func refresh() -> void:
	if game == null:
		return
	# Hide the old per-hero labels main.gd rebuilds (bars replace them).
	_hide_old_slot_labels()
	if game.heroes.size() > 0:
		sel_hero = clampi(sel_hero, 0, game.heroes.size() - 1)
	gold_label.text = _fmt_int(int(game.gold))
	for b in toolbar_buttons:
		var k: String = String(b.get_meta("key"))
		var on: bool = (k == "status" and show_status) or (k == "hero" and show_hero) or (k == right_mode)
		b.kind = "tab_on" if on else "btn"
		b.queue_redraw()
	if is_mini:
		return
	if show_status:
		_fill_status()
	if show_hero:
		_fill_hero()
	if right_mode == "map":
		_fill_map()
	elif right_mode == "shop":
		_fill_shop()

func _process(_delta: float) -> void:
	if overlay != null:
		overlay.queue_redraw()
	_hide_old_slot_labels()

func _hide_old_slot_labels() -> void:
	for n in game.hero_slot_nodes:
		if is_instance_valid(n) and n is Label:
			(n as Label).visible = false
	if game.monster_name_label != null:
		game.monster_name_label.visible = false
	if game.monster_hp_label != null:
		game.monster_hp_label.visible = false

# ---------------------------------------------------------------- top bar

func _build_topbar() -> void:
	topbar = Control.new()
	topbar.size = Vector2(480, TOP_H)
	topbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(topbar)
	var title := _label(topbar, "WORST DUNGEON WINDOW", Vector2(5, 3), font_title, 8, C_GOLD)
	title.add_theme_color_override("font_outline_color", C_BLACK)
	title.add_theme_constant_override("outline_size", 3)
	# Gold counter plate (top centre, like the reference).
	var plate := _Plate.new()
	plate.ui = self
	plate.position = Vector2(196, 1)
	plate.size = Vector2(88, 14)
	plate.kind = "gold"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topbar.add_child(plate)
	gold_label = _label(plate, "0", Vector2(18, 2), font_title, 8, C_GOLD)
	gold_label.size = Vector2(66, 10)
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var x: float = 296.0
	for spec in [["STATUS", "status", 38.0], ["HERO", "hero", 28.0], ["MAP", "map", 24.0], ["SHOP", "shop", 30.0], ["MINI", "mini", 26.0]]:
		var b := _pix(topbar, String(spec[0]), Vector2(x, 2), Vector2(float(spec[2]), 12))
		b.set_meta("key", String(spec[1]))
		if String(spec[1]) == "mini":
			b.pressed.connect(func(): game._toggle_mode())
		else:
			b.pressed.connect(toggle.bind(String(spec[1])))
		toolbar_buttons.append(b)
		x += float(spec[2]) + 2.0

# ---------------------------------------------------------------- windows

func _make_window(key: String, title: String, slot: int) -> void:
	var w := _Frame.new()
	w.ui = self
	w.title = title
	w.position = Vector2(WIN_X[slot], WIN_Y)
	w.size = Vector2(WIN_W, WIN_H)
	w.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(w)
	var close := _pix(w, "x", Vector2(WIN_W - 14, 2), Vector2(11, 11))
	close.kind = "close"
	close.pressed.connect(toggle.bind(key))
	var c := Control.new()
	c.position = Vector2(6, 17)
	c.size = Vector2(WIN_W - 12, WIN_H - 23)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(c)
	windows[key] = w
	contents[key] = c

func _apply_window_visibility() -> void:
	windows["status"].visible = show_status and not is_mini
	windows["hero"].visible = show_hero and not is_mini
	windows["map"].visible = right_mode == "map" and not is_mini
	windows["shop"].visible = right_mode == "shop" and not is_mini

func _clear(key: String) -> Control:
	var c: Control = contents[key]
	for ch in c.get_children():
		ch.queue_free()
	return c

# ---------------------------------------------------------------- STATUS

func _fill_status() -> void:
	var c := _clear("status")
	if game.heroes.is_empty():
		return
	var hero: Dictionary = game.heroes[sel_hero]
	var role: String = String(hero.get("role", ""))
	var role_col := Color(String(ROLE_COLORS.get(role, "E8E0D0")))
	# Name banner.
	var banner := _section(c, Vector2(0, 0), Vector2(144, 13), C_SECTION_HI)
	var nm := _label(banner, String(hero.get("name", "Hero")), Vector2(4, 2), font_title, 8, C_BONE)
	nm.size = Vector2(100, 10)
	nm.clip_text = true
	var lv := _label(banner, "LV %d" % int(hero.get("level", 1)), Vector2(100, 2), font_title, 8, C_GOLD)
	lv.size = Vector2(40, 10)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Stat list.
	var stats := _section(c, Vector2(0, 15), Vector2(144, 72), C_SECTION)
	var dmg: int = int(hero.get("damage", 10))
	var spd: float = float(hero.get("speed", 1.0))
	var rows: Array = [
		["Role", role.replace("_", " ").capitalize(), role_col],
		["HP", "%d / %d" % [int(hero.get("hp", 0)), int(hero.get("max_hp", 100))], C_GREEN],
		["Attack", "%d  (+%d party)" % [dmg, int(game.bonus_damage)], C_BONE],
		["Defense", str(int(hero.get("defense", 0))), C_BONE],
		["Speed", "%.1f hits/s" % spd, C_BONE],
		["Basic DPS", "%.1f" % (float(dmg) * spd), C_GOLD],
		["XP", _xp_text(hero), C_PURPLE.lightened(0.3)],
	]
	var xpb := _Bar.new()
	xpb.position = Vector2(4, 65)
	xpb.size = Vector2(136, 4)
	xpb.ratio = _xp_ratio(hero)
	xpb.fill = C_PURPLE
	stats.add_child(xpb)
	for i in range(rows.size()):
		var r: Array = rows[i]
		if i == 6:
			_label(stats, String(r[0]), Vector2(4, 56), font_body, 8, C_PARCH)
			var xv := _label(stats, String(r[1]), Vector2(40, 56), font_body, 8, r[2])
			xv.size = Vector2(100, 9)
			xv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			continue
		var y: float = 2.0 + i * 9.0
		_label(stats, String(r[0]), Vector2(4, y), font_body, 8, C_PARCH)
		var v := _label(stats, String(r[1]), Vector2(60, y), font_body, 8, r[2])
		v.size = Vector2(80, 9)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Skill box.
	var skill := _section(c, Vector2(0, 89), Vector2(144, 38), C_SECTION)
	_label(skill, "ACTIVE SKILL", Vector2(4, 1), font_title, 8, C_GOLD)
	var icon := _Icon.new()
	icon.ui = self
	icon.position = Vector2(4, 12)
	icon.size = Vector2(22, 22)
	icon.fill = role_col.darkened(0.45)
	icon.border = role_col
	icon.glyph = String(hero.get("skill", "?")).substr(0, 1)
	skill.add_child(icon)
	_label(skill, String(hero.get("skill", "-")), Vector2(30, 10), font_body, 8, C_BONE)
	var cd_total: int = maxi(1, int(hero.get("skill_cooldown", 12)))
	var cd_left: int = clampi(int(hero.get("skill_cd", 0)), 0, cd_total)
	var bar := _Bar.new()
	bar.position = Vector2(30, 21)
	bar.size = Vector2(108, 5)
	bar.ratio = 1.0 - float(cd_left) / float(cd_total)
	bar.fill = C_BLUE if cd_left > 0 else C_GOLD
	skill.add_child(bar)
	var cd_txt: String = "Ready!" if cd_left <= 0 else "Ready in %ds  (cooldown %ds)" % [cd_left, cd_total]
	_label(skill, cd_txt, Vector2(30, 26), font_body, 8, C_GOLD if cd_left <= 0 else C_GREY)
	# Party summary.
	var party := _section(c, Vector2(0, 129), Vector2(144, 22), C_SECTION)
	var pdps: float = float(game.bonus_damage)
	for h in game.heroes:
		pdps += float(h.get("damage", 0)) * float(h.get("speed", 1.0))
	_label(party, "Party DPS", Vector2(4, 1), font_body, 8, C_PARCH)
	var pv := _label(party, "%.0f" % pdps, Vector2(70, 1), font_body, 8, C_GOLD)
	pv.size = Vector2(70, 9)
	pv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label(party, "Kills", Vector2(4, 10), font_body, 8, C_PARCH)
	var kv := _label(party, _fmt_int(int(game.kills)), Vector2(70, 10), font_body, 8, C_BONE)
	kv.size = Vector2(70, 9)
	kv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

# ---------------------------------------------------------------- HERO

func _fill_hero() -> void:
	var c := _clear("hero")
	# Party portraits (click = select hero for STATUS + HERO windows).
	var sprites: Dictionary = _const("HERO_SPRITES")
	var n: int = game.heroes.size()
	var slots_open: int = int(game.party_slots) if "party_slots" in game else 3
	var prices: Dictionary = _const("SLOT_PRICES")
	for i in range(5):
		var slot := _Slot.new()
		slot.ui = self
		slot.position = Vector2(i * 29.0, 0)
		slot.size = Vector2(28, 36)
		slot.crop = true
		if i < n:
			var h: Dictionary = game.heroes[i]
			slot.selected = i == sel_hero
			slot.border = C_GOLD if i == sel_hero else C_WOOD
			slot.tex = _tex(String(sprites.get(String(h.get("name", "")), "")))
			slot.dim = int(h.get("hp", 0)) <= 0
			slot.level = int(h.get("level", 1))
			slot.pressed.connect(_on_party_slot.bind(i))
		elif i < slots_open:
			slot.border = C_GREEN.darkened(0.3)
			slot.glyph = "+"
			slot.glyph_color = C_GREEN
			slot.pressed.connect(func(): hero_tab = "recruit"; slot_prompt = false; refresh())
		else:
			slot.border = C_GREY.darkened(0.3)
			slot.fill = C_BLACK
			slot.lock_price = int(prices.get(i + 1, 0))
			slot.selected = slot_prompt and i == slots_open
			if i == slots_open:
				slot.pressed.connect(func(): slot_prompt = not slot_prompt; refresh())
			else:
				slot.disabled = true
		c.add_child(slot)
	if n > 0:
		var sel: Dictionary = game.heroes[sel_hero]
		var nm := _label(c, "%s  ·  %s" % [String(sel.get("name", "")), String(sel.get("role", "")).replace("_", " ").capitalize()], Vector2(0, 37), font_body, 8, C_BONE)
		nm.size = Vector2(144, 9)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Tabs.
	var tw: float = 71.0 if hero_tab == "bag" else 58.0
	var t1 := _tab(c, "Bag", Vector2(0, 48), Vector2(tw, 12), hero_tab == "bag")
	t1.pressed.connect(func(): hero_tab = "bag"; refresh())
	var t2 := _tab(c, "Recruit", Vector2(tw + 2, 48), Vector2(tw, 12), hero_tab == "recruit")
	t2.pressed.connect(func(): hero_tab = "recruit"; refresh())
	if hero_tab == "bag":
		_fill_bag(c)
	else:
		_fill_recruit(c)
	if slot_prompt:
		_slot_prompt(c, slots_open, prices)

func _slot_prompt(c: Control, slots_open: int, prices: Dictionary) -> void:
	if not prices.has(slots_open + 1):
		slot_prompt = false
		return
	var price: int = int(prices[slots_open + 1])
	var box := _section(c, Vector2(0, 133), Vector2(144, 18), C_SECTION_HI)
	_label(box, "Unlock party slot %d" % (slots_open + 1), Vector2(3, 0), font_body, 8, C_BONE)
	_label(box, "Fight with %d heroes!" % (slots_open + 1), Vector2(3, 8), font_body, 8, C_PARCH)
	var b := _pix(box, _fmt_int(price) + "g", Vector2(96, 3), Vector2(45, 12))
	b.kind = "gold"
	b.disabled = int(game.gold) < price
	b.pressed.connect(func(): slot_prompt = false; game.buy_party_slot(); refresh())

func _on_party_slot(i: int) -> void:
	sel_hero = i
	refresh()

func _fill_bag(c: Control) -> void:
	var grid_y: float = 62.0
	var owned: Array = []
	for id in game.owned_items.keys():
		owned.append(String(id))
	owned.sort_custom(func(a, b): return _rarity_rank(_item(a)) < _rarity_rank(_item(b)) or (_rarity_rank(_item(a)) == _rarity_rank(_item(b)) and int(_item(a).get("price", 0)) > int(_item(b).get("price", 0))))
	for i in range(18):
		var col: int = i % 6
		var row: int = i / 6
		var slot := _Slot.new()
		slot.ui = self
		slot.position = Vector2(col * 21.0 + 1.0, grid_y + row * 21.0)
		slot.size = Vector2(20, 20)
		if i < owned.size():
			var it: Dictionary = _item(owned[i])
			_style_item_slot(slot, it)
			slot.count = int(game.owned_items.get(owned[i], 1))
			slot.selected = owned[i] == sel_item
			slot.pressed.connect(_on_bag_slot.bind(String(owned[i])))
		else:
			slot.border = C_SECTION_HI
			slot.fill = C_INNER
			slot.disabled = true
		c.add_child(slot)
	var info := _section(c, Vector2(0, 125), Vector2(144, 26), C_SECTION)
	if sel_item != "" and game.owned_items.has(sel_item):
		var it2: Dictionary = _item(sel_item)
		if String(it2.get("type", "")) == "xp_potion" and game.heroes.size() > 0:
			var target: Dictionary = game.heroes[sel_hero]
			var l := _label(info, "+%d XP to %s" % [int(it2.get("xp", 0)), String(target.get("name", ""))], Vector2(3, 3), font_body, 8, C_PURPLE.lightened(0.35))
			l.size = Vector2(104, 9)
			l.clip_text = true
			var use := _pix(info, "USE", Vector2(108, 1), Vector2(33, 11))
			use.kind = "gold"
			var tid: String = String(target.get("id", ""))
			var iid: String = sel_item
			use.pressed.connect(func(): game.use_xp_potion(iid, tid); if not game.owned_items.has(iid): sel_item = ""; refresh())
		else:
			_item_line(info, it2, Vector2(3, 2))
		# [FLAVOR] Dark-comedy flavor line for the selected item.
		var fl := _label(info, String(flavor.get(sel_item, "")), Vector2(3, 13), font_body, 8, C_PARCH)
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fl.size = Vector2(138, 13)
		fl.add_theme_constant_override("line_spacing", -3)
		fl.max_lines_visible = 2
		fl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	else:
		var total: int = 0
		for k in game.owned_items:
			total += int(game.owned_items[k])
		_label(info, "%d items  ·  +%d party damage" % [total, int(game.bonus_damage)], Vector2(3, 9), font_body, 8, C_PARCH)

func _on_bag_slot(id: String) -> void:
	sel_item = "" if sel_item == id else id
	refresh()

func _fill_recruit(c: Control) -> void:
	var sprites: Dictionary = _const("HERO_SPRITES")
	var all: Array = game.all_heroes
	var per_page: int = 8
	var pages: int = maxi(1, int(ceil(float(all.size()) / float(per_page))))
	recruit_page = clampi(recruit_page, 0, pages - 1)
	for k in range(per_page):
		var idx: int = recruit_page * per_page + k
		if idx >= all.size():
			break
		var h: Dictionary = all[idx]
		var id: String = String(h.get("id", ""))
		var slot := _Slot.new()
		slot.ui = self
		slot.position = Vector2((k % 4) * 36.0 + 1.0, 62.0 + (k / 4) * 35.0)
		slot.size = Vector2(34, 33)
		slot.tex = _tex(String(sprites.get(String(h.get("name", "")), "")))
		if game.recruited.has(id):
			slot.level = int(h.get("level", 1))
		if game.party_ids.has(id):
			slot.border = C_GOLD
			slot.badge = "P"
		elif game.recruited.has(id):
			slot.border = C_GREEN
		else:
			slot.border = C_GREY
			slot.dim = true
			slot.badge = "$"
		slot.selected = id == sel_recruit
		slot.pressed.connect(_on_recruit_slot.bind(id))
		c.add_child(slot)
	var info := _section(c, Vector2(0, 133), Vector2(144, 18), C_SECTION)
	if sel_recruit == "":
		_label(info, "Tap a hero.  Page %d/%d" % [recruit_page + 1, pages], Vector2(3, 4), font_body, 8, C_PARCH)
	else:
		var h2: Dictionary = game._hero_by_id(sel_recruit)
		var nm := _label(info, String(h2.get("name", "")), Vector2(3, 0), font_body, 8, C_BONE)
		nm.size = Vector2(90, 9)
		nm.clip_text = true
		_label(info, "HP%d  ATK%d  SPD%.1f" % [int(h2.get("hp", 0)), int(h2.get("damage", 0)), float(h2.get("speed", 1.0))], Vector2(3, 8), font_body, 8, C_PARCH)
		var label: String = "ADD"
		var dis: bool = false
		if not game.recruited.has(sel_recruit):
			label = _fmt_int(int(h2.get("unlock_gold", 0))) + "g"
			dis = int(game.gold) < int(h2.get("unlock_gold", 0))
		elif game.party_ids.has(sel_recruit):
			label = "REMOVE"
		var act := _pix(info, label, Vector2(94, 3), Vector2(47, 12))
		act.kind = "gold"
		act.disabled = dis
		act.pressed.connect(func(): game._on_hero_button_pressed(sel_recruit); refresh())
	if pages > 1:
		var nxt := _pix(c, "%d/%d>" % [recruit_page + 1, pages], Vector2(120, 48), Vector2(24, 12))
		nxt.pressed.connect(func(): recruit_page = (recruit_page + 1) % pages; refresh())

func _on_recruit_slot(id: String) -> void:
	sel_recruit = "" if sel_recruit == id else id
	refresh()

# ---------------------------------------------------------------- MAP

func _fill_map() -> void:
	var c := _clear("map")
	var diff := _section(c, Vector2(0, 0), Vector2(144, 12), C_SECTION_HI)
	var dl := _label(diff, "Normal", Vector2(0, 1), font_title, 8, C_BONE)
	dl.size = Vector2(144, 10)
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var acts: Array = ["Act 1", "Act 2", "Act 3"]
	var shown: int = view_act()
	for i in range(3):
		var t := _tab(c, acts[i], Vector2(i * 48.0, 14), Vector2(46, 12), i + 1 == shown)
		t.disabled = (i * 10 + 1) > max_floor()
		t.tooltip_text = "Coming in the full version" if t.disabled else ""
		t.pressed.connect(func(): map_act = i + 1; sel_floor = -1; refresh())
	var map := _MapView.new()
	map.ui = self
	map.position = Vector2(0, 27)
	map.size = Vector2(144, 94)
	c.add_child(map)
	var info := _section(c, Vector2(0, 123), Vector2(144, 28), C_SECTION)
	var fnum: int = sel_floor if sel_floor > 0 else int(game.floor_number)
	var fd: Dictionary = game._floor_data(fnum)
	var head := _label(info, "%d-%d  %s" % [(fnum - 1) / 10 + 1, (fnum - 1) % 10 + 1, String(fd.get("name", "Floor %d" % fnum))], Vector2(3, 1), font_body, 8, C_GOLD)
	head.size = Vector2(138, 9)
	head.clip_text = true
	var d := _label(info, String(fd.get("desc", "")), Vector2(3, 10), font_body, 8, C_PARCH)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(138, 0)
	d.size = Vector2(138, 18)
	d.add_theme_constant_override("line_spacing", -3)
	d.max_lines_visible = 2
	d.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func max_floor() -> int:
	return int(game._max_floor()) if game.has_method("_max_floor") else 10

func view_act() -> int:
	return map_act if map_act > 0 else (int(game.floor_number) - 1) / 10 + 1

func on_map_node(f: int) -> void:
	sel_floor = -1 if sel_floor == f else f
	refresh()

# ---------------------------------------------------------------- SHOP

func _fill_shop() -> void:
	var c := _clear("shop")
	var items: Array = game.items
	var per_page: int = SHOP_COLS * SHOP_ROWS
	var pages: int = maxi(1, int(ceil(float(items.size()) / float(per_page))))
	shop_page = clampi(shop_page, 0, pages - 1)
	var prev := _pix(c, "<", Vector2(0, 0), Vector2(14, 12))
	prev.pressed.connect(func(): shop_page = (shop_page - 1 + pages) % pages; refresh())
	var pl := _label(c, "Page %d / %d" % [shop_page + 1, pages], Vector2(16, 1), font_title, 8, C_BONE)
	pl.size = Vector2(112, 10)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var nxt := _pix(c, ">", Vector2(130, 0), Vector2(14, 12))
	nxt.pressed.connect(func(): shop_page = (shop_page + 1) % pages; refresh())
	for k in range(per_page):
		var idx: int = shop_page * per_page + k
		if idx >= items.size():
			break
		var it: Dictionary = items[idx]
		var id: String = String(it.get("id", ""))
		var slot := _Slot.new()
		slot.ui = self
		slot.position = Vector2((k % SHOP_COLS) * 24.0 + 1.0, 15.0 + (k / SHOP_COLS) * 24.0)
		slot.size = Vector2(22, 22)
		_style_item_slot(slot, it)
		slot.selected = id == sel_shop
		slot.dim = int(game.gold) < int(it.get("price", 0))
		slot.count = int(game.owned_items.get(id, 0))
		slot.pressed.connect(_on_shop_slot.bind(id))
		c.add_child(slot)
	var info := _section(c, Vector2(0, 113), Vector2(144, 38), C_SECTION)
	if sel_shop == "":
		var hint := _label(info, "Tap an item to see it.\nGrey = not enough gold.", Vector2(3, 3), font_body, 8, C_PARCH)
		hint.add_theme_constant_override("line_spacing", -2)
		return
	var it2: Dictionary = _item(sel_shop)
	_item_line(info, it2, Vector2(3, 1))
	var fl := _label(info, String(flavor.get(sel_shop, "")), Vector2(3, 10), font_body, 8, C_PARCH)
	fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fl.custom_minimum_size = Vector2(96, 0)
	fl.size = Vector2(96, 27)
	fl.add_theme_constant_override("line_spacing", -3)
	fl.max_lines_visible = 3
	fl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var price: int = int(it2.get("price", 0))
	var buy := _pix(info, "BUY", Vector2(101, 11), Vector2(40, 12))
	buy.kind = "gold"
	buy.disabled = int(game.gold) < price
	buy.pressed.connect(func(): game._on_buy_pressed(sel_shop); refresh())
	var pr := _label(info, _fmt_int(price) + "g", Vector2(101, 25), font_body, 8, C_GOLD if not buy.disabled else C_GREY)
	pr.size = Vector2(40, 9)
	pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _on_shop_slot(id: String) -> void:
	sel_shop = "" if sel_shop == id else id
	refresh()

# ---------------------------------------------------------------- helpers

func _xp_text(h: Dictionary) -> String:
	var lvl: int = int(h.get("level", 1))
	if not game.has_method("xp_to_next"):
		return "-"
	if lvl >= 30:
		return "MAX"
	return "%d / %d" % [int(h.get("xp", 0)), int(game.xp_to_next(lvl))]

func _xp_ratio(h: Dictionary) -> float:
	var lvl: int = int(h.get("level", 1))
	if not game.has_method("xp_to_next") or lvl >= 30:
		return 1.0
	return float(h.get("xp", 0)) / maxf(1.0, float(game.xp_to_next(lvl)))

func _item(id: String) -> Dictionary:
	for it in game.items:
		if String(it.get("id", "")) == id:
			return it
	return {}

func _rarity_rank(it: Dictionary) -> int:
	var r: int = RARITY_ORDER.find(String(it.get("rarity", "Common")))
	return 99 if r < 0 else r

func _rarity_color(it: Dictionary) -> Color:
	var rc: Dictionary = _const("RARITY_COLORS")
	return Color(String(rc.get(String(it.get("rarity", "Common")), "C0C0C0")))

func _style_item_slot(slot, it: Dictionary) -> void:
	var col := _rarity_color(it)
	slot.border = col
	slot.fill = col.darkened(0.72)
	var id: String = String(it.get("id", ""))
	var icon_path: String = "res://assets/ui/items/%s.png" % id
	var t: Texture2D = _tex(icon_path)
	if t == null and it.has("icon"):
		t = _tex(String(it.get("icon")))
		if it.has("icon_tint"):
			slot.tint = Color(String(it.get("icon_tint")))
		slot.badge = "XP" if String(it.get("type", "")) == "xp_potion" else ""
	if t != null:
		slot.tex = t
	else:
		slot.glyph = String(it.get("name", "?")).substr(0, 1).to_upper()
		slot.glyph_color = col.lightened(0.25)

func _item_line(parent: Control, it: Dictionary, pos: Vector2) -> void:
	var col := _rarity_color(it)
	var parts: Array = []
	if int(it.get("xp", 0)) > 0:
		parts.append("+%d XP" % int(it.get("xp", 0)))
	if int(it.get("stat_damage", 0)) > 0:
		parts.append("+%d ATK" % int(it.get("stat_damage", 0)))
	if int(it.get("stat_hp", 0)) > 0:
		parts.append("+%d HP" % int(it.get("stat_hp", 0)))
	var l := _label(parent, "%s  %s" % [String(it.get("name", "")), " ".join(parts)], pos, font_body, 8, col)
	l.size = Vector2(138, 9)
	l.clip_text = true

func _tex(path: String) -> Texture2D:
	if path == "":
		return null
	if sprite_cache.has(path):
		return sprite_cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	sprite_cache[path] = t
	return t

func _label(parent: Node, text: String, pos: Vector2, f: Font, fsize: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l

func _section(parent: Control, pos: Vector2, sz: Vector2, fill: Color) -> Control:
	var s := _Section.new()
	s.position = pos
	s.size = sz
	s.fill = fill
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(s)
	return s

func _tab(parent: Control, text: String, pos: Vector2, sz: Vector2, active: bool) -> Button:
	var b := _pix(parent, text, pos, sz)
	b.kind = "tab_on" if active else "tab"
	return b

func _pix(parent: Node, text: String, pos: Vector2, sz: Vector2) -> Button:
	var b := _PixBtn.new()
	b.ui = self
	b.label = text
	b.position = pos
	b.size = sz
	parent.add_child(b)
	return b

func _fmt_int(v: int) -> String:
	var s: String = str(absi(v))
	var out: String = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + s + out

# ---------------------------------------------------------------- drawn widgets

static func draw_bevel(ci: CanvasItem, r: Rect2, fill: Color, hi: Color, lo: Color) -> void:
	ci.draw_rect(r, C_BLACK)
	var inner := r.grow(-1)
	ci.draw_rect(inner, fill)
	ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 1)), hi)
	ci.draw_rect(Rect2(inner.position, Vector2(1, inner.size.y)), hi)
	ci.draw_rect(Rect2(inner.position + Vector2(0, inner.size.y - 1), Vector2(inner.size.x, 1)), lo)
	ci.draw_rect(Rect2(inner.position + Vector2(inner.size.x - 1, 0), Vector2(1, inner.size.y)), lo)

class _Frame extends Control:
	var ui
	var title: String = ""
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var tex: Texture2D = ui._tex("res://assets/ui/panel_frame.png")
		if tex != null:
			draw_texture_rect(tex, r, false)
		else:
			# Outer metal frame with bevel.
			ui.draw_bevel(self, r, ui.C_METAL, ui.C_METAL_HI, ui.C_DARK)
			draw_rect(Rect2(3, 13, size.x - 6, size.y - 16), ui.C_BLACK)
			draw_rect(Rect2(4, 14, size.x - 8, size.y - 18), ui.C_INNER)
			# Gold rivets.
			for p in [Vector2(2, 2), Vector2(size.x - 4, 2), Vector2(2, size.y - 4), Vector2(size.x - 4, size.y - 4)]:
				draw_rect(Rect2(p, Vector2(2, 2)), ui.C_GOLD)
		# Title plate (red banner with gold trim + little wings).
		var f: Font = ui.font_title
		var tw: float = f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var pw: float = tw + 22.0
		var px: float = (size.x - pw) / 2.0
		var pr := Rect2(px, 1, pw, 12)
		draw_rect(Rect2(px - 5, 4, 6, 6), ui.C_BLACK)
		draw_rect(Rect2(px - 4, 5, 5, 4), ui.C_RED.darkened(0.4))
		draw_rect(Rect2(px + pw - 1, 4, 6, 6), ui.C_BLACK)
		draw_rect(Rect2(px + pw - 1, 5, 5, 4), ui.C_RED.darkened(0.4))
		draw_rect(pr, ui.C_BLACK)
		draw_rect(pr.grow(-1), ui.C_GOLD.darkened(0.25))
		draw_rect(pr.grow(-2), ui.C_RED)
		draw_rect(Rect2(pr.position + Vector2(2, 2), Vector2(pr.size.x - 4, 1)), ui.C_RED.lightened(0.2))
		# Diamond ornament on top.
		var cx: float = size.x / 2.0
		draw_rect(Rect2(cx - 1, -2, 2, 1), ui.C_GOLD)
		draw_rect(Rect2(cx - 2, -1, 4, 2), ui.C_GOLD)
		draw_string_outline(f, Vector2(px + 11, 10), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, ui.C_BLACK)
		draw_string(f, Vector2(px + 11, 10), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("FFE9A8"))

class _Section extends Control:
	var fill: Color = Color("3B2420")
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("141013"))
		draw_rect(r.grow(-1), fill)
		draw_rect(Rect2(1, 1, size.x - 2, 1), fill.lightened(0.12))

class _Bar extends Control:
	var ratio: float = 1.0
	var fill: Color = Color("5A9E4B")
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("141013"))
		draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color("2A2430"))
		var w: float = floor((size.x - 2) * clampf(ratio, 0.0, 1.0))
		if w > 0:
			draw_rect(Rect2(1, 1, w, size.y - 2), fill)
			draw_rect(Rect2(1, 1, w, 1), fill.lightened(0.3))

class _Icon extends Control:
	var ui
	var fill: Color
	var border: Color
	var glyph: String = ""
	func _draw() -> void:
		ui.draw_bevel(self, Rect2(Vector2.ZERO, size), fill, border, fill.darkened(0.4))
		var f: Font = ui.font_title
		var gw: float = f.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string_outline(f, Vector2((size.x - gw) / 2.0, size.y / 2.0 + 6), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 3, ui.C_BLACK)
		draw_string(f, Vector2((size.x - gw) / 2.0, size.y / 2.0 + 6), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, border.lightened(0.3))

class _Slot extends Button:
	var ui
	var tex: Texture2D = null
	var border: Color = Color("6B4A2F")
	var fill: Color = Color("221519")
	var glyph: String = ""
	var glyph_color: Color = Color.WHITE
	var badge: String = ""
	var count: int = 0
	var selected: bool = false
	var dim: bool = false
	var crop: bool = false
	var level: int = 0
	var lock_price: int = 0
	var tint: Color = Color.WHITE
	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, ui.C_BLACK)
		var b: Color = ui.C_GOLD if selected else border
		if is_hovered() and not disabled:
			b = b.lightened(0.35)
		draw_rect(r.grow(-1), b)
		draw_rect(r.grow(-2), fill)
		draw_rect(Rect2(2, 2, size.x - 4, 1), fill.lightened(0.15))
		var m := Color(0.22, 0.2, 0.26, 1.0) if dim else tint
		if lock_price > 0:
			# Padlock + price.
			var cx: float = floor(size.x / 2.0)
			draw_rect(Rect2(cx - 4, 8, 8, 1), ui.C_GREY)
			draw_rect(Rect2(cx - 4, 8, 1, 5), ui.C_GREY)
			draw_rect(Rect2(cx + 3, 8, 1, 5), ui.C_GREY)
			draw_rect(Rect2(cx - 6, 12, 12, 9), ui.C_GREY)
			draw_rect(Rect2(cx - 1, 15, 2, 3), ui.C_BLACK)
			var pt: String = str(lock_price)
			var pw: float = ui.font_body.get_string_size(pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			draw_string(ui.font_body, Vector2(floor((size.x - pw) / 2.0), size.y - 4), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ui.C_GOLD if not disabled else ui.C_GREY)
		if tex != null and crop:
			var ts2: Vector2 = tex.get_size()
			var inner := Rect2(Vector2(2, 2), size - Vector2(4, 4))
			var src := Rect2(((ts2 - inner.size) / 2.0).floor().max(Vector2.ZERO), inner.size.min(ts2))
			var dst := Rect2(inner.position + ((inner.size - src.size) / 2.0).floor(), src.size)
			draw_texture_rect_region(tex, dst, src, m)
		elif tex != null:
			var ts: Vector2 = tex.get_size()
			var sc: float = 1.0 if ts.x <= size.x else floor(size.x / ts.x * 2.0) / 2.0
			if ts.x > size.x - 2 and ts.x <= 32:
				sc = 1.0
			var dsz: Vector2 = ts * sc
			var pos: Vector2 = ((size - dsz) / 2.0).floor()
			draw_texture_rect(tex, Rect2(pos, dsz), false, m)
		elif glyph != "":
			var f: Font = ui.font_title
			var gw: float = f.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var c: Color = glyph_color
			c.a = m.a
			draw_string_outline(f, Vector2(floor((size.x - gw) / 2.0), floor(size.y / 2.0) + 3), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, ui.C_BLACK)
			draw_string(f, Vector2(floor((size.x - gw) / 2.0), floor(size.y / 2.0) + 3), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c)
		if count > 1:
			var t := str(count)
			draw_string_outline(ui.font_body, Vector2(size.x - 2 - t.length() * 5, size.y - 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, ui.C_BLACK)
			draw_string(ui.font_body, Vector2(size.x - 2 - t.length() * 5, size.y - 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ui.C_BONE)
		if badge == "XP":
			draw_string_outline(ui.font_body, Vector2(2, 9), "XP", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, ui.C_BLACK)
			draw_string(ui.font_body, Vector2(2, 9), "XP", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("C9B6FF"))
		elif badge != "":
			draw_rect(Rect2(size.x - 8, 1, 7, 8), ui.C_BLACK)
			draw_rect(Rect2(size.x - 7, 2, 5, 6), ui.C_GOLD if badge == "P" else ui.C_GREY)
			draw_string(ui.font_title, Vector2(size.x - 7, 8), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ui.C_BLACK)
		if level > 0:
			var lt: String = str(level)
			var lw: float = ui.font_body.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			draw_rect(Rect2(1, size.y - 10, lw + 4, 9), ui.C_BLACK)
			draw_rect(Rect2(2, size.y - 9, lw + 2, 7), ui.C_PURPLE.darkened(0.2))
			draw_string(ui.font_body, Vector2(3, size.y - 3), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)

class _Plate extends Control:
	var ui
	var kind: String = ""
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		ui.draw_bevel(self, r, ui.C_METAL, ui.C_METAL_HI, ui.C_DARK)
		draw_rect(r.grow(-2), ui.C_INNER)
		if kind == "gold":
			# Little coin.
			var c := Vector2(9, 7)
			draw_circle(c, 4.5, ui.C_BLACK)
			draw_circle(c, 3.5, ui.C_GOLD.darkened(0.2))
			draw_circle(c + Vector2(-0.5, -0.5), 2.5, ui.C_GOLD)
			draw_rect(Rect2(c.x - 0.5, c.y - 2, 1, 4), ui.C_GOLD.darkened(0.35))

class _MapView extends Control:
	var ui
	const NODES: Array = [Vector2(20, 80), Vector2(48, 72), Vector2(30, 56), Vector2(60, 50), Vector2(88, 60), Vector2(112, 48), Vector2(92, 32), Vector2(62, 26), Vector2(90, 14), Vector2(122, 16)]
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for i in range(NODES.size()):
				if (NODES[i] as Vector2).distance_to(event.position) <= 7.0:
					ui.on_map_node((ui.view_act() - 1) * 10 + i + 1)
					return
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var act: int = ui.view_act()
		var base: int = (act - 1) * 10
		# [BIOME] Map image is per Act, not per floor; biome colours if missing.
		var actd: Dictionary = ui.act_data(act)
		var tex: Texture2D = null
		if not actd.is_empty():
			tex = ui._tex(String(actd.get("map_image", "")))
		draw_rect(r, ui.C_BLACK)
		if tex != null:
			draw_texture_rect(tex, r.grow(-1), false)
		else:
			var mb := Color(String(actd.get("map_base", "#6E9E52"))) if not actd.is_empty() else ui.C_PARCH
			var md := Color(String(actd.get("map_dark", "#4A7A3A"))) if not actd.is_empty() else ui.C_PARCH_DK
			draw_rect(r.grow(-1), mb)
			# Biome speckles + faint grid lines.
			var rng := RandomNumberGenerator.new()
			rng.seed = 42 + act
			for i in range(70):
				draw_rect(Rect2(rng.randi_range(2, int(size.x) - 4), rng.randi_range(2, int(size.y) - 4), 2, 1), md)
			for gx in range(24, int(size.x), 24):
				draw_rect(Rect2(gx, 1, 1, size.y - 2), Color(md, 0.35))
			# Edge shadow.
			draw_rect(Rect2(1, size.y - 3, size.x - 2, 2), md)
		var cur: int = int(ui.game.floor_number)
		var cleared_all: bool = cur >= ui.max_floor() and int(ui.game.monster_hp) <= 0
		# Dashed path.
		for i in range(NODES.size() - 1):
			var a: Vector2 = NODES[i]
			var b: Vector2 = NODES[i + 1]
			var steps: int = int(a.distance_to(b) / 3.0)
			for s in range(steps):
				if s % 2 == 0:
					var p: Vector2 = a.lerp(b, float(s) / float(steps)).floor()
					draw_rect(Rect2(p, Vector2(1, 1)), ui.C_WOOD.darkened(0.2) if base + i + 1 < cur else Color(ui.C_WOOD, 0.5))
		for i in range(NODES.size()):
			var f: int = base + i + 1
			var p: Vector2 = NODES[i]
			var done: bool = f < cur or cleared_all
			var is_cur: bool = f == cur and not cleared_all
			var boss: bool = f % 10 == 0
			var mini: bool = f % 10 == 5
			var rad: float = 5.0 if (boss or mini) else 4.0
			draw_circle(p, rad + 1.0, ui.C_BLACK)
			var fill: Color = ui.C_BONE
			if done:
				fill = ui.C_GREEN
			elif not is_cur:
				fill = ui.C_GREY
			if boss and not done:
				fill = ui.C_RED
			draw_circle(p, rad, fill)
			draw_circle(p + Vector2(-1, -1), rad - 2.0, fill.lightened(0.25))
			if f == ui.sel_floor:
				draw_arc(p, rad + 2.5, 0, TAU, 16, ui.C_GOLD, 1.0)
			var lbl: String = "B" if boss else ("M" if mini else str(i + 1))
			var fw: float = ui.font_title.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			draw_string(ui.font_title, Vector2(p.x - fw / 2.0 + 0.5, p.y + 3), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ui.C_BLACK)
			if is_cur:
				# Red flag on the current floor.
				draw_rect(Rect2(p.x + 3, p.y - 13, 1, 11), ui.C_BLACK)
				draw_rect(Rect2(p.x + 4, p.y - 13, 6, 4), ui.C_RED)
				draw_rect(Rect2(p.x + 4, p.y - 13, 6, 1), ui.C_RED.lightened(0.3))

class _Backdrop extends Control:
	var ui
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var g = ui.game
		var fd: Dictionary = g._floor_data(int(g.floor_number))
		var bg := Color(String(fd.get("bg_color", "#141013")))
		var acc := Color(String(fd.get("accent_color", "#FFC832")))
		# Soft vertical gradient behind the windows (like a desktop wallpaper).
		for i in range(12):
			var t: float = float(i) / 11.0
			var col: Color = bg.lerp(acc, 0.16 * (1.0 - t))
			draw_rect(Rect2(0, i * 16.0, 480, 16), col)
		# Battle strip: framed stage.
		var sy: float = ui.STRIP_Y
		draw_rect(Rect2(0, sy, 480, 270 - sy), ui.C_BLACK)
		draw_rect(Rect2(0, sy + 1, 480, 1), ui.C_GOLD.darkened(0.3))
		draw_rect(Rect2(0, sy + 2, 480, 270 - sy - 2), bg.darkened(0.15))
		# Back wall: accent tinted stripes so each floor feels different.
		for x in range(0, 480, 32):
			draw_rect(Rect2(x, sy + 2, 16, ui.GROUND_Y - sy - 2), Color(acc, 0.05))
		# [BIOME] Battle background is per Act, not per floor.
		var act: Dictionary = ui.act_data(ui._act_of_floor(int(g.floor_number)))
		var tex: Texture2D = null
		if not act.is_empty():
			tex = ui._tex(String(act.get("bg_image", "")))
		if tex != null:
			draw_texture_rect(tex, Rect2(0, sy + 2, 480, 270 - sy - 2), false)
		elif not act.is_empty():
			_draw_biome(act, sy)
		# Ground.
		var gy: float = ui.GROUND_Y
		var ground: Color = bg.lerp(acc, 0.35).darkened(0.25)
		draw_rect(Rect2(0, gy, 480, 270 - gy), ground)
		draw_rect(Rect2(0, gy, 480, 1), ground.lightened(0.3))
		var rng := RandomNumberGenerator.new()
		rng.seed = int(g.floor_number) * 97
		for i in range(40):
			draw_rect(Rect2(rng.randi_range(0, 478), rng.randi_range(int(gy) + 3, 268), 2, 1), ground.darkened(0.25))

	func _draw_biome(act: Dictionary, sy: float) -> void:  # [BIOME] simple biome if no image yet.
		var sky_t := Color(String(act.get("sky_top", "#22304A")))
		var sky_b := Color(String(act.get("sky_bottom", "#4E7A8A")))
		var far := Color(String(act.get("far", "#2E4A2A")))
		var near := Color(String(act.get("near", "#3D6B35")))
		var top: float = sy + 2.0
		var bot: float = ui.GROUND_Y
		var h: float = bot - top
		# Sky gradient.
		for i in range(9):
			var t: float = float(i) / 8.0
			draw_rect(Rect2(0, top + (h / 9.0) * i, 480, h / 9.0 + 1.0), sky_t.lerp(sky_b, t))
		# Far + near silhouette bands (seeded, same every frame).
		var rng := RandomNumberGenerator.new()
		rng.seed = int(act.get("act", 1)) * 131
		var fy: float = top + h * 0.55
		var ny: float = top + h * 0.75
		for x in range(0, 480, 8):
			var fh: float = rng.randf_range(2.0, 10.0)
			draw_rect(Rect2(x, fy - fh, 8, bot - (fy - fh)), far)
			var nh: float = rng.randf_range(2.0, 8.0)
			draw_rect(Rect2(x, ny - nh, 8, bot - (ny - nh)), near)
		# A few props from the act list.
		var acc := Color(String(act.get("accent", "#5A9E4B")))
		var props: Array = act.get("props", [])
		for k in range(3):
			var px: float = rng.randf_range(20.0, 450.0)
			var py: float = bot - rng.randf_range(4.0, 14.0)
			var p: String = String(props[rng.randi_range(0, maxi(0, props.size() - 1))]) if not props.is_empty() else ""
			match p:
				"grass":
					for b in range(3):
						draw_rect(Rect2(px + b * 2.0, py - 6.0 - float(b % 2), 1, 6 + (b % 2)), acc.darkened(0.2))
				"flower":
					draw_rect(Rect2(px, py - 6.0, 1, 6), acc.darkened(0.2))
					draw_rect(Rect2(px - 1, py - 8.0, 3, 2), Color("E8B48A"))
				"fence":
					draw_rect(Rect2(px - 8, py - 6.0, 16, 1), Color("6B4A2F"))
					draw_rect(Rect2(px - 7, py - 8.0, 2, 8), Color("6B4A2F"))
					draw_rect(Rect2(px + 5, py - 8.0, 2, 8), Color("6B4A2F"))
				"cactus":
					draw_rect(Rect2(px - 1, py - 12.0, 3, 12), acc)
					draw_rect(Rect2(px - 4, py - 8.0, 3, 2), acc)
					draw_rect(Rect2(px + 2, py - 10.0, 3, 2), acc)
				"bones":
					draw_rect(Rect2(px - 3, py - 2.0, 7, 2), Color("E8E0D0"))
					draw_rect(Rect2(px - 1, py - 4.0, 3, 2), Color("E8E0D0"))
				"rock":
					draw_rect(Rect2(px - 3, py - 3.0, 7, 3), Color("8A8D91"))
				"pine":
					draw_rect(Rect2(px - 4, py - 10.0, 8, 3), Color("2E4A2A"))
					draw_rect(Rect2(px - 3, py - 7.0, 6, 3), Color("2E4A2A"))
					draw_rect(Rect2(px - 1, py - 4.0, 2, 4), Color("6B4A2F"))
				_:
					draw_rect(Rect2(px - 2, py - 3.0, 5, 3), acc.darkened(0.3))

class _Overlay extends Control:
	var ui
	func _draw() -> void:
		var g = ui.game
		var f: Font = ui.font_body
		var ft: Font = ui.font_title
		# Hero bars follow each hero sprite (including mid-dash).
		for i in range(g.heroes.size()):
			if i >= g.hero_visuals.size():
				continue
			var v = g.hero_visuals[i]
			if v == null or not is_instance_valid(v):
				continue
			var h: Dictionary = g.heroes[i]
			var p: Vector2 = (v as CanvasItem).position + Vector2(8, -6)
			var hp_r: float = float(h.get("hp", 0)) / maxf(1.0, float(h.get("max_hp", 100)))
			var cd_total: float = maxf(1.0, float(h.get("skill_cooldown", 12)))
			var cd_r: float = 1.0 - clampf(float(h.get("skill_cd", 0)), 0.0, cd_total) / cd_total
			_bar(p, 32, 4, hp_r, ui.C_GREEN if hp_r > 0.35 else ui.C_RED)
			var lt: String = str(int(h.get("level", 1)))
			var lw: float = f.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			draw_string_outline(f, Vector2(p.x - lw - 2, p.y + 7), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, ui.C_BLACK)
			draw_string(f, Vector2(p.x - lw - 2, p.y + 7), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("C9B6FF"))
			_bar(p + Vector2(0, 4), 32, 3, cd_r, ui.C_GOLD if cd_r >= 1.0 else ui.C_BLUE)
			if i == int(g.selected_slot):
				# Swap-selection arrow (tap another hero to swap places).
				var ax: float = p.x + 13
				draw_rect(Rect2(ax - 1, p.y - 6, 8, 4), ui.C_BLACK)
				draw_rect(Rect2(ax, p.y - 5, 6, 2), ui.C_GOLD)
				draw_rect(Rect2(ax + 1, p.y - 3, 4, 1), ui.C_GOLD)
				draw_rect(Rect2(ax + 2, p.y - 2, 2, 1), ui.C_GOLD)
		# Monster: name + big bar.
		if not g.current_monster.is_empty():
			var mp: Vector2 = g.monster_base_pos
			var name: String = String(g.current_monster.get("name", "Monster"))
			var bw: float = 60.0
			var cx: float = mp.x + 24
			# [FAMILY] Bar follows the monster's size, but stays inside the stage.
			var by: float = maxf(mp.y - 7.0, ui.STRIP_Y + 2.0)
			var r: float = float(g.monster_hp) / maxf(1.0, float(g.monster_max_hp))
			_bar(Vector2(cx - bw / 2.0, by), bw, 6, r, ui.C_RED)
			var t: String = "%d/%d" % [maxi(0, int(g.monster_hp)), int(g.monster_max_hp)]
			var tw: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			draw_string_outline(f, Vector2(cx + bw / 2.0 + 3, by + 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, ui.C_BLACK)
			draw_string(f, Vector2(cx + bw / 2.0 + 3, by + 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ui.C_BONE)
			# Name plate on the ground under the monster.
			var nw: float = ft.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var boss: bool = int(g.floor_number) % 10 == 0
			ui.draw_bevel(self, Rect2(cx - nw / 2.0 - 5, ui.GROUND_Y + 3, nw + 10, 12), ui.C_RED.darkened(0.3) if boss else ui.C_METAL, ui.C_GOLD if boss else ui.C_METAL_HI, ui.C_DARK)
			draw_string(ft, Vector2(cx - nw / 2.0, ui.GROUND_Y + 12), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ui.C_GOLD if boss else ui.C_BONE)
		# Floor plate in the strip (full mode only).
		if not ui.is_mini:
			var fd: Dictionary = g._floor_data(int(g.floor_number))
			var txt: String = "Floor %d/%d · %s" % [int(g.floor_number), ui.max_floor(), String(fd.get("name", ""))]
			var w: float = minf(f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 10.0, 148.0)
			var x: float = 4.0
			var y: float = ui.GROUND_Y + 4.0
			ui.draw_bevel(self, Rect2(x, y, w, 11), ui.C_METAL, ui.C_METAL_HI, ui.C_DARK)
			draw_string(f, Vector2(x + 5, y + 8), txt, HORIZONTAL_ALIGNMENT_LEFT, w - 10.0, 8, ui.C_GOLD)
		# [LORE] Floor intro / monster taunt toast, top of the stage.
		if g.lore_line != "":
			var lt: String = String(g.lore_line)
			var lw: float = f.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var lx: float = (480.0 - lw) / 2.0 - 5.0
			var la: float = clampf(float(g.lore_timer), 0.0, 1.0)
			var plate_col := Color(0.08, 0.06, 0.07, 0.85 * la)
			draw_rect(Rect2(lx, ui.STRIP_Y + 1.0, lw + 10.0, 11.0), plate_col)
			draw_rect(Rect2(lx, ui.STRIP_Y + 1.0, lw + 10.0, 1.0), Color(ui.C_GOLD, la))
			draw_string_outline(f, Vector2(lx + 5.0, ui.STRIP_Y + 9.0), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color(0, 0, 0, la))
			draw_string(f, Vector2(lx + 5.0, ui.STRIP_Y + 9.0), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(ui.C_PARCH, la))
	func _bar(p: Vector2, w: float, h: float, ratio: float, col: Color) -> void:
		p = p.floor()
		draw_rect(Rect2(p, Vector2(w, h)), ui.C_BLACK)
		var fw: float = floor((w - 2) * clampf(ratio, 0.0, 1.0))
		draw_rect(Rect2(p + Vector2(1, 1), Vector2(w - 2, h - 2)), ui.C_DARK)
		if fw > 0:
			draw_rect(Rect2(p + Vector2(1, 1), Vector2(fw, h - 2)), col)
			draw_rect(Rect2(p + Vector2(1, 1), Vector2(fw, 1)), col.lightened(0.3))

class _PixBtn extends Button:
	var ui
	var label: String = ""
	var kind: String = "btn"   # btn | tab | tab_on | close | gold
	func _ready() -> void:
		focus_mode = Control.FOCUS_NONE
		flat = true
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var fill: Color = ui.C_METAL
		var hi: Color = ui.C_METAL_HI
		var txt: Color = ui.C_BONE
		match kind:
			"tab":
				fill = ui.C_SECTION
				hi = ui.C_SECTION_HI
				txt = ui.C_PARCH
			"tab_on":
				fill = ui.C_RED
				hi = ui.C_RED.lightened(0.25)
				txt = Color("FFE9A8")
			"close":
				fill = ui.C_RED
				hi = ui.C_GOLD.darkened(0.2)
				txt = Color("FFE9A8")
			"gold":
				fill = Color("7A5A1E")
				hi = ui.C_GOLD
				txt = Color("FFE9A8")
		if disabled:
			fill = ui.C_DARK
			hi = ui.C_DARK.lightened(0.1)
			txt = ui.C_GREY
		elif is_pressed() or button_pressed:
			fill = fill.darkened(0.25)
		elif is_hovered():
			fill = fill.lightened(0.15)
			txt = ui.C_GOLD if kind != "tab_on" else Color.WHITE
		ui.draw_bevel(self, r, fill, hi, fill.darkened(0.35))
		var f: Font = ui.font_title
		var tw: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var pos := Vector2(floor((size.x - tw) / 2.0), floor(size.y / 2.0) + 3.0)
		if is_pressed():
			pos.y += 1
		draw_string(f, pos + Vector2(0, 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0, 0, 0, 0.6))
		draw_string(f, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, txt)

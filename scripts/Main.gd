extends Control

var active_tab: String = "battle"
var lounge_subtab: String = "zuflucht"
var active_lysera_ch: int = 0

var gold_lbl: Label
var ess_lbl: Label
var echo_lbl: Label
var stage_lbl: Label
var telemetry_lbl: Label
var eye_lbl: Label
var unstable_btn: Button
var enemy_hp_lbl: Label
var enemy_hp_bar: ProgressBar
var oc_lbl: Label
var oc_bar: ProgressBar
var oc_btn: Button
var seal_btn: Button
var mode_btn: Button
var fear_lbl: Label
var combat_log_lbl: Label
var portrait_tex: TextureRect

var pages := {}
var tab_buttons := {}

var upgrades_container: VBoxContainer
var skills_container: VBoxContainer
var relics_container: VBoxContainer
var memories_container: VBoxContainer
var companions_container: VBoxContainer
var encounters_container: VBoxContainer
var lounge_container: VBoxContainer
var gemach_container: VBoxContainer
var biz_container: VBoxContainer
var prestige_container: VBoxContainer
var settings_container: VBoxContainer

var lounge_art_tex: TextureRect
var gemach_art_tex: TextureRect
var biz_art_tex: TextureRect

var offline_dialog: AcceptDialog
var export_dialog: AcceptDialog
var export_text_edit: TextEdit
var import_dialog: ConfirmationDialog
var import_text_edit: TextEdit

const PORTRAIT_PATHS := {
	"vaelith_png": "res://ARTS/Vaelith.png",
	"vaelith_alt1": "res://ARTS/VaelithAlt.png",
	"vaelith_alt2": "res://ARTS/VaelithAlt2.png",
	"vaelith_alt3": "res://ARTS/VaelithAlt3.png",
	"vaelith_alt4": "res://ARTS/VaelithAlt4.png",
}

const LOUNGE_POOLS := {
	"casual": ["res://CASUAL/VaeCasu1.png", "res://CASUAL/VaeCasu2.png", "res://CASUAL/VaeCasu3.png", "res://CASUAL/VaeCasu4.png", "res://CASUAL/VaeCasu5.png"],
	"bath": ["res://CASUAL/VaeBath1.png", "res://CASUAL/VaeBath2.png", "res://CASUAL/VaeBath3.png"],
	"towel": ["res://CASUAL/VaeTowel1.png", "res://CASUAL/VaeTowel2.png", "res://CASUAL/VaeTowel3.png"],
	"tea": ["res://CASUAL/VaeTea1.png", "res://CASUAL/VaeTea2.png", "res://CASUAL/VaeTea3.png"],
}

const GEMACH_POOLS := {
	"private": ["res://BAD/VaePriv1.png", "res://BAD/VaePriv2.png", "res://BAD/VaePriv3.png"],
	"solo": ["res://BAD/VaeSolo1.png", "res://BAD/VaeSolo2.png", "res://BAD/VaeSolo3.png"],
	"toy": ["res://BAD/VaeToy1.png", "res://BAD/VaeToy2.png", "res://BAD/VaeToy3.png"],
	"mirror": ["res://BAD/VaeMirror1.png", "res://BAD/VaeMirror2.png", "res://BAD/VaeMirror3.png"],
	"bath_nsfw": ["res://BAD/VaeBathNsfw1.png", "res://BAD/VaeBathNsfw2.png"],
}

const BIZ_POOLS := {
	"suit": ["res://BUSINESS/VaeSuit1.png", "res://BUSINESS/VaeSuit2.png", "res://BUSINESS/VaeSuit3.png", "res://BUSINESS/VaeSuit4.png", "res://BUSINESS/VaeSuit5.png"],
	"estates": ["res://BUSINESS/VaeEstate1.png", "res://BUSINESS/VaeEstate2.png", "res://BUSINESS/VaeEstate3.png", "res://BUSINESS/VaeEstate4.png", "res://BUSINESS/VaeEstate5.png"],
	"cartel": ["res://BUSINESS/VaeCartel1.png", "res://BUSINESS/VaeCartel2.png", "res://BUSINESS/VaeCartel3.png"],
	"dominant": ["res://BUSINESS/VaeDom1.png", "res://BUSINESS/VaeDom2.png", "res://BUSINESS/VaeDom3.png"],
}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	if GameState != null:
		GameState.state_updated.connect(_refresh_ui)
		GameState.combat_log_emitted.connect(_on_combat_log)
		GameState.toast_emitted.connect(_on_toast)
		GameState.offline_reward_ready.connect(_on_offline_report)
		GameState.unstable_event_changed.connect(_on_unstable_changed)
	_refresh_portrait()
	_rebuild_dynamic_lists()
	_refresh_ui()
	if AudioManager != null:
		AudioManager.sync_music_for_tab(active_tab)

func _load_tex_safe(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var tex = load(path)
		if tex is Texture2D:
			return tex
	return null

func _make_card_style(border_col: Color = Color("#4b3256"), bg_col: Color = Color("#161021")) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

func _build_ui() -> void:
	var bg = ColorRect.new()
	bg.color = Color("#0a0814")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_vbox = VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 6)
	add_child(root_vbox)

	var header_margin = MarginContainer.new()
	header_margin.add_theme_constant_override("margin_left", 14)
	header_margin.add_theme_constant_override("margin_right", 14)
	header_margin.add_theme_constant_override("margin_top", 12)
	root_vbox.add_child(header_margin)

	var header_hbox = HBoxContainer.new()
	header_margin.add_child(header_hbox)

	var title_vbox = VBoxContainer.new()
	title_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hbox.add_child(title_vbox)

	var logo = Label.new()
	logo.text = "THUNDERBORN · GODOT 4"
	logo.add_theme_color_override("font_color", Color("#c28aff"))
	logo.add_theme_font_size_override("font_size", 14)
	title_vbox.add_child(logo)

	var sub = Label.new()
	sub.text = "THE FORGOTTEN GODDESS"
	sub.add_theme_color_override("font_color", Color("#b4a4c5"))
	sub.add_theme_font_size_override("font_size", 10)
	title_vbox.add_child(sub)

	var sfx_btn = Button.new()
	sfx_btn.text = "🔊 SFX"
	sfx_btn.pressed.connect(func():
		GameState.state["muted"] = not GameState.state.get("muted", false)
		sfx_btn.text = "🔇 Stumm" if GameState.state["muted"] else "🔊 SFX"
		AudioManager.play_sfx("tap")
		GameState.save_game()
	)
	header_hbox.add_child(sfx_btn)

	var res_margin = MarginContainer.new()
	res_margin.add_theme_constant_override("margin_left", 14)
	res_margin.add_theme_constant_override("margin_right", 14)
	root_vbox.add_child(res_margin)

	var res_grid = GridContainer.new()
	res_grid.columns = 3
	res_grid.add_theme_constant_override("h_separation", 8)
	res_margin.add_child(res_grid)

	gold_lbl = _create_res_card(res_grid, "◈ GOLD")
	ess_lbl = _create_res_card(res_grid, "ϟ BLITZESSENZ")
	echo_lbl = _create_res_card(res_grid, "✧ EWIGKEITSECHOS")

	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vbox.add_child(scroll)

	var page_holder = MarginContainer.new()
	page_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_holder.custom_minimum_size = Vector2(512, 0)
	page_holder.add_theme_constant_override("margin_left", 14)
	page_holder.add_theme_constant_override("margin_right", 14)
	page_holder.add_theme_constant_override("margin_bottom", 18)
	scroll.add_child(page_holder)

	var stack = VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_holder.add_child(stack)

	pages["battle"] = _build_battle_page(stack)
	pages["relics"] = _build_relics_page(stack)
	pages["lounge"] = _build_lounge_page(stack)
	pages["business"] = _build_business_page(stack)
	pages["prestige"] = _build_prestige_page(stack)
	pages["settings"] = _build_settings_page(stack)

	var nav_panel = PanelContainer.new()
	nav_panel.add_theme_stylebox_override("panel", _make_card_style(Color("#704a89"), Color("#120c1c")))
	root_vbox.add_child(nav_panel)

	var nav_grid = GridContainer.new()
	nav_grid.columns = 6
	nav_grid.add_theme_constant_override("h_separation", 4)
	nav_panel.add_child(nav_grid)

	var tabs_def = [
		["battle", "ϟ Kampf"],
		["relics", "◇ Chronik"],
		["lounge", "🛋 Lounge"],
		["business", "💼 Business"],
		["prestige", "✧ Prestige"],
		["settings", "⚙ Einst."],
	]
	for td in tabs_def:
		var btn = Button.new()
		btn.text = td[1]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 11)
		var key = td[0]
		btn.pressed.connect(func(): _switch_tab(key))
		nav_grid.add_child(btn)
		tab_buttons[key] = btn

	offline_dialog = AcceptDialog.new()
	offline_dialog.title = "🌾 Vaeliths Rückkehr · Offline-Beute"
	add_child(offline_dialog)

	export_dialog = AcceptDialog.new()
	export_dialog.title = "📦 Spielstand-Backup (JSON)"
	export_text_edit = TextEdit.new()
	export_text_edit.custom_minimum_size = Vector2(360, 180)
	export_text_edit.editable = false
	export_dialog.add_child(export_text_edit)
	add_child(export_dialog)

	import_dialog = ConfirmationDialog.new()
	import_dialog.title = "↑ Spielstand importieren (JSON einfügen)"
	import_text_edit = TextEdit.new()
	import_text_edit.custom_minimum_size = Vector2(360, 180)
	import_dialog.add_child(import_text_edit)
	import_dialog.confirmed.connect(func():
		if GameState.import_save_json(import_text_edit.text):
			_refresh_portrait()
			_rebuild_dynamic_lists()
			_on_toast("✓ Spielstand erfolgreich importiert!")
		else:
			_on_toast("Import fehlgeschlagen: Ungültiger JSON-Code")
	)
	add_child(import_dialog)

	_switch_tab("battle")

func _create_res_card(parent: Control, label_txt: String) -> Label:
	var pc = PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", _make_card_style())
	parent.add_child(pc)
	var vb = VBoxContainer.new()
	pc.add_child(vb)
	var l1 = Label.new()
	l1.text = label_txt
	l1.add_theme_color_override("font_color", Color("#b4a4c5"))
	l1.add_theme_font_size_override("font_size", 10)
	vb.add_child(l1)
	var l2 = Label.new()
	l2.text = "0"
	l2.add_theme_font_size_override("font_size", 16)
	vb.add_child(l2)
	return l2

func _build_battle_page(parent: Control) -> VBoxContainer:
	var vb = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	parent.add_child(vb)

	var hero = PanelContainer.new()
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.add_theme_stylebox_override("panel", _make_card_style(Color("#67436f"), Color("#1a1026")))
	vb.add_child(hero)

	var hvb = VBoxContainer.new()
	hvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hvb.add_theme_constant_override("separation", 8)
	hero.add_child(hvb)

	var top_row = HBoxContainer.new()
	hvb.add_child(top_row)

	stage_lbl = Label.new()
	stage_lbl.text = "Der Grabgletscher · Stufe 1"
	stage_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_lbl.add_theme_font_size_override("font_size", 13)
	top_row.add_child(stage_lbl)

	mode_btn = Button.new()
	mode_btn.text = "▸ Vorstoß"
	mode_btn.pressed.connect(func():
		GameState.state["holdStage"] = not GameState.state.get("holdStage", false)
		if GameState.state["holdStage"]:
			var best = GameState.find_optimal_farm_stage()
			GameState.state["stage"] = int(best["stage"])
			GameState.state["enemyMax"] = GameState.calc_enemy_max(int(GameState.state["stage"]))
			GameState.state["enemyHp"] = GameState.state["enemyMax"]
		_refresh_ui()
		GameState.save_game()
	)
	top_row.add_child(mode_btn)

	telemetry_lbl = Label.new()
	telemetry_lbl.text = "DPS: 8 · Clear: 12.5s · +0.4/s Gold"
	telemetry_lbl.add_theme_color_override("font_color", Color("#d9c4ff"))
	telemetry_lbl.add_theme_font_size_override("font_size", 10)
	hvb.add_child(telemetry_lbl)

	eye_lbl = Label.new()
	eye_lbl.text = "👁 Aureons Auge: 0%"
	eye_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	eye_lbl.add_theme_font_size_override("font_size", 10)
	hvb.add_child(eye_lbl)

	var center_box = CenterContainer.new()
	hvb.add_child(center_box)

	portrait_tex = TextureRect.new()
	portrait_tex.custom_minimum_size = Vector2(150, 150)
	portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	center_box.add_child(portrait_tex)

	unstable_btn = Button.new()
	unstable_btn.text = "⚡ INSTABILE ENTLADUNG! (ANTIPPEN)"
	unstable_btn.visible = false
	unstable_btn.modulate = Color("#ffd166")
	unstable_btn.pressed.connect(func(): GameState.absorb_unstable_discharge())
	hvb.add_child(unstable_btn)

	var name_lbl = Label.new()
	name_lbl.text = "VAELITH · DIE STURMGEBORENE"
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_color_override("font_color", Color("#f0a0d8"))
	name_lbl.add_theme_font_size_override("font_size", 13)
	hvb.add_child(name_lbl)

	var fear_row = HBoxContainer.new()
	fear_row.alignment = BoxContainer.ALIGNMENT_CENTER
	fear_row.add_theme_constant_override("separation", 8)
	hvb.add_child(fear_row)

	fear_lbl = Label.new()
	fear_lbl.text = "☠ Götterfurcht: 10"
	fear_lbl.add_theme_font_size_override("font_size", 11)
	fear_row.add_child(fear_lbl)

	seal_btn = Button.new()
	seal_btn.text = "⚡ Siegel: Offen"
	seal_btn.add_theme_font_size_override("font_size", 11)
	seal_btn.pressed.connect(func(): GameState.toggle_reiatsu_suppression())
	fear_row.add_child(seal_btn)

	var arena_script = load("res://scripts/ArenaFX.gd")
	var arena = Control.new()
	if arena_script != null:
		arena.set_script(arena_script)
	arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena.custom_minimum_size = Vector2(0, 128)
	hvb.add_child(arena)

	enemy_hp_lbl = Label.new()
	enemy_hp_lbl.text = "LEBEN DES GEGNERS: 100 / 100"
	enemy_hp_lbl.add_theme_font_size_override("font_size", 10)
	hvb.add_child(enemy_hp_lbl)

	enemy_hp_bar = ProgressBar.new()
	enemy_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_hp_bar.custom_minimum_size = Vector2(0, 10)
	enemy_hp_bar.show_percentage = false
	hvb.add_child(enemy_hp_bar)

	oc_lbl = Label.new()
	oc_lbl.text = "ϟ GÖTTLICHE ENTLADUNG: 0/5 Stapel (0%)"
	oc_lbl.add_theme_font_size_override("font_size", 10)
	hvb.add_child(oc_lbl)

	oc_bar = ProgressBar.new()
	oc_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oc_bar.custom_minimum_size = Vector2(0, 10)
	oc_bar.show_percentage = false
	hvb.add_child(oc_bar)

	var oc_actions = HBoxContainer.new()
	oc_actions.add_theme_constant_override("separation", 8)
	hvb.add_child(oc_actions)

	var focus_btn = Button.new()
	focus_btn.text = "🌑 Schwarzer Fokus (Halten)"
	focus_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_btn.button_down.connect(func(): GameState.state["blackFocusHolding"] = true)
	focus_btn.button_up.connect(func(): GameState.state["blackFocusHolding"] = false)
	oc_actions.add_child(focus_btn)

	oc_btn = Button.new()
	oc_btn.text = "⚡ Entladen"
	oc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oc_btn.pressed.connect(func(): GameState.trigger_divine_overcharge())
	oc_actions.add_child(oc_btn)

	var log_pc = PanelContainer.new()
	log_pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_pc.add_theme_stylebox_override("panel", _make_card_style(Color("#2b2c43"), Color("#0e0e17")))
	vb.add_child(log_pc)
	combat_log_lbl = Label.new()
	combat_log_lbl.text = "Der Frost bricht. Eine vergessene Legende erwacht …"
	combat_log_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combat_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	combat_log_lbl.add_theme_font_size_override("font_size", 11)
	log_pc.add_child(combat_log_lbl)

	var mult_row = HBoxContainer.new()
	mult_row.add_theme_constant_override("separation", 6)
	vb.add_child(mult_row)
	var m_title = Label.new()
	m_title.text = "VERBESSERN · MENGE:"
	m_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_title.add_theme_font_size_override("font_size", 11)
	mult_row.add_child(m_title)
	for m_val in ["1", "10", "25", "max"]:
		var mb = Button.new()
		mb.text = (m_val + "x") if m_val != "max" else "MAX"
		var mv = m_val
		mb.pressed.connect(func():
			GameState.state["buyMult"] = mv
			_rebuild_dynamic_lists()
		)
		mult_row.add_child(mb)

	upgrades_container = VBoxContainer.new()
	upgrades_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrades_container.add_theme_constant_override("separation", 8)
	vb.add_child(upgrades_container)

	var sk_head = Label.new()
	sk_head.text = "BLITZFÄHIGKEITEN"
	sk_head.add_theme_color_override("font_color", Color("#c28aff"))
	sk_head.add_theme_font_size_override("font_size", 13)
	vb.add_child(sk_head)

	skills_container = VBoxContainer.new()
	skills_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skills_container.add_theme_constant_override("separation", 8)
	vb.add_child(skills_container)

	return vb

func _build_relics_page(parent: Control) -> VBoxContainer:
	var vb = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	parent.add_child(vb)

	var h1 = Label.new()
	h1.text = "RELIKTKAMMER & ERWECKUNG (★1–★5)"
	h1.add_theme_color_override("font_color", Color("#c28aff"))
	vb.add_child(h1)

	relics_container = VBoxContainer.new()
	relics_container.add_theme_constant_override("separation", 8)
	vb.add_child(relics_container)

	var hc = Label.new()
	hc.text = "ECHO-GEFÄHRTEN & LYSERA-DIALOGE"
	hc.add_theme_color_override("font_color", Color("#ffd166"))
	vb.add_child(hc)

	companions_container = VBoxContainer.new()
	companions_container.add_theme_constant_override("separation", 8)
	vb.add_child(companions_container)

	var he = Label.new()
	he.text = "BEGEGNUNGEN DER STERBLICHEN (GNADE & ZORN)"
	he.add_theme_color_override("font_color", Color("#8fe8ff"))
	vb.add_child(he)

	encounters_container = VBoxContainer.new()
	encounters_container.add_theme_constant_override("separation", 8)
	vb.add_child(encounters_container)

	var h2 = Label.new()
	h2.text = "ERINNERUNGSFRAGMENTE"
	h2.add_theme_color_override("font_color", Color("#f0a0d8"))
	vb.add_child(h2)

	memories_container = VBoxContainer.new()
	memories_container.add_theme_constant_override("separation", 6)
	vb.add_child(memories_container)
	return vb

func _build_lounge_page(parent: Control) -> VBoxContainer:
	var vb = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	parent.add_child(vb)

	var sub_row = HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 8)
	vb.add_child(sub_row)

	var b_zuf = Button.new()
	b_zuf.text = "🛋 Zuflucht"
	b_zuf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_zuf.pressed.connect(func():
		lounge_subtab = "zuflucht"
		_set_pool_image(lounge_art_tex, LOUNGE_POOLS, "casual")
		_rebuild_dynamic_lists()
	)
	sub_row.add_child(b_zuf)

	var b_gem = Button.new()
	b_gem.text = "🕯 Gemach"
	b_gem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_gem.pressed.connect(func():
		if not GameState.state.get("nsfwEnabled", false):
			GameState.toast_emitted.emit("Aktiviere den privaten Bereich zuerst unter Einstellungen!")
			return
		lounge_subtab = "gemach"
		_set_pool_image(gemach_art_tex, GEMACH_POOLS, "private")
		_rebuild_dynamic_lists()
	)
	sub_row.add_child(b_gem)

	lounge_art_tex = TextureRect.new()
	lounge_art_tex.custom_minimum_size = Vector2(0, 260)
	lounge_art_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lounge_art_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_set_pool_image(lounge_art_tex, LOUNGE_POOLS, "casual")
	vb.add_child(lounge_art_tex)

	lounge_container = VBoxContainer.new()
	lounge_container.add_theme_constant_override("separation", 8)
	vb.add_child(lounge_container)

	gemach_art_tex = TextureRect.new()
	gemach_art_tex.custom_minimum_size = Vector2(0, 260)
	gemach_art_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gemach_art_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	gemach_art_tex.visible = false
	_set_pool_image(gemach_art_tex, GEMACH_POOLS, "private")
	vb.add_child(gemach_art_tex)

	gemach_container = VBoxContainer.new()
	gemach_container.add_theme_constant_override("separation", 8)
	gemach_container.visible = false
	vb.add_child(gemach_container)
	return vb

func _build_business_page(parent: Control) -> VBoxContainer:
	var vb = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	parent.add_child(vb)

	biz_art_tex = TextureRect.new()
	biz_art_tex.custom_minimum_size = Vector2(0, 260)
	biz_art_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	biz_art_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_set_pool_image(biz_art_tex, BIZ_POOLS, "suit")
	vb.add_child(biz_art_tex)

	biz_container = VBoxContainer.new()
	biz_container.add_theme_constant_override("separation", 8)
	vb.add_child(biz_container)
	return vb

func _build_prestige_page(parent: Control) -> VBoxContainer:
	var vb = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	parent.add_child(vb)

	prestige_container = VBoxContainer.new()
	prestige_container.add_theme_constant_override("separation", 8)
	vb.add_child(prestige_container)
	return vb

func _build_settings_page(parent: Control) -> VBoxContainer:
	var vb = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	parent.add_child(vb)

	settings_container = VBoxContainer.new()
	settings_container.add_theme_constant_override("separation", 10)
	vb.add_child(settings_container)
	return vb

func _set_pool_image(tex_rect: TextureRect, pools: Dictionary, pool_key: String) -> void:
	if tex_rect == null:
		return
	var arr = pools.get(pool_key, [])
	if arr.is_empty():
		return
	var chosen = str(arr[randi() % arr.size()])
	var tex = _load_tex_safe(chosen)
	if tex != null:
		tex_rect.texture = tex

func _refresh_portrait() -> void:
	var mode = str(GameState.state.get("portraitMode", "vaelith_png"))
	var path = PORTRAIT_PATHS.get(mode, "res://ARTS/Vaelith.png")
	var tex = _load_tex_safe(path)
	if tex != null and portrait_tex != null:
		portrait_tex.texture = tex

func _switch_tab(tab_key: String) -> void:
	active_tab = tab_key
	for k in pages.keys():
		pages[k].visible = (k == tab_key)
	for k in tab_buttons.keys():
		var b = tab_buttons[k]
		b.modulate = Color("#ffd166") if k == tab_key else Color("#d9c4ff")
	_rebuild_dynamic_lists()
	if AudioManager != null:
		AudioManager.sync_music_for_tab(tab_key)

func _rebuild_dynamic_lists() -> void:
	for c in upgrades_container.get_children():
		c.queue_free()
	for u in GameState.UPGRADE_DATA:
		var pc = PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _make_card_style())
		upgrades_container.add_child(pc)
		var hb = HBoxContainer.new()
		pc.add_child(hb)
		var info_vb = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(info_vb)
		var lvl = int(GameState.state["upgrades"].get(u["id"], 0))
		var ref = int(GameState.state["mirrorRefinements"].get(u["id"], 0))
		var t_lbl = Label.new()
		t_lbl.text = "%s %s · Rang %d (✦%d/10)" % [u["icon"], u["name"], lvl, ref]
		t_lbl.add_theme_font_size_override("font_size", 12)
		info_vb.add_child(t_lbl)
		var d_lbl = Label.new()
		d_lbl.text = str(u["stat"])
		d_lbl.add_theme_color_override("font_color", Color("#b4a4c5"))
		d_lbl.add_theme_font_size_override("font_size", 10)
		info_vb.add_child(d_lbl)

		var btn_vb = VBoxContainer.new()
		hb.add_child(btn_vb)
		var b_info = GameState.get_upgrade_bulk_info(u)
		var buy_b = Button.new()
		buy_b.text = "+%dx · %s Gold" % [b_info["count"], GameState.format_num(b_info["totalCost"])]
		var uid = u["id"]
		buy_b.pressed.connect(func():
			GameState.buy_upgrade(uid)
			_rebuild_dynamic_lists()
		)
		btn_vb.add_child(buy_b)

		var ref_b = Button.new()
		ref_b.text = "🪞 Veredeln (%d)" % (1 + int(ref / 3))
		ref_b.pressed.connect(func():
			GameState.refine_upgrade_with_shard(uid)
			_rebuild_dynamic_lists()
		)
		btn_vb.add_child(ref_b)

	for c in skills_container.get_children():
		c.queue_free()
	for s in GameState.SKILL_DATA:
		var pc = PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _make_card_style())
		skills_container.add_child(pc)
		var hb = HBoxContainer.new()
		pc.add_child(hb)
		var ivb = VBoxContainer.new()
		ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(ivb)
		var slvl = int(GameState.state["skills"].get(s["id"], 0))
		var tl = Label.new()
		tl.text = "%s %s · Rang %d" % [s["icon"], s["name"], slvl]
		tl.add_theme_font_size_override("font_size", 12)
		ivb.add_child(tl)
		var dl = Label.new()
		dl.text = str(s["stat"])
		dl.add_theme_color_override("font_color", Color("#b4a4c5"))
		dl.add_theme_font_size_override("font_size", 10)
		ivb.add_child(dl)
		var s_info = GameState.get_skill_bulk_info(s)
		var sb = Button.new()
		sb.text = "+%dx · %s Ess." % [s_info["count"], GameState.format_num(s_info["totalCost"])]
		var sid = s["id"]
		sb.pressed.connect(func():
			GameState.buy_skill(sid)
			_rebuild_dynamic_lists()
		)
		hb.add_child(sb)

	for c in relics_container.get_children():
		c.queue_free()
	for r in GameState.RELIC_DATA:
		var pc = PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _make_card_style())
		relics_container.add_child(pc)
		var hb = HBoxContainer.new()
		pc.add_child(hb)
		var ivb = VBoxContainer.new()
		ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(ivb)
		var owned = GameState.state["relics"].has(r["id"])
		var star = GameState.get_relic_star(r["id"])
		var tl = Label.new()
		tl.text = ("%s %s (★%d/5)" % [r["icon"], r["name"], star]) if owned else ("🔒 %s (Ab Gebiet %d)" % [r["name"], r["unlock"]])
		tl.add_theme_font_size_override("font_size", 12)
		ivb.add_child(tl)
		var dl = Label.new()
		dl.text = str(r["lore"]) if owned else "Besiege den Koloss auf Gebiet %d." % r["unlock"]
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_color_override("font_color", Color("#b4a4c5"))
		dl.add_theme_font_size_override("font_size", 10)
		ivb.add_child(dl)
		if owned and star < 5:
			var ab = Button.new()
			ab.text = "★ Erwecken"
			var rid = r["id"]
			ab.pressed.connect(func():
				GameState.awaken_relic(rid)
				_rebuild_dynamic_lists()
			)
			hb.add_child(ab)

	for c in companions_container.get_children():
		c.queue_free()
	var fear_now = GameState.calc_fear_value()
	var comp_card = PanelContainer.new()
	comp_card.add_theme_stylebox_override("panel", _make_card_style(Color("#ffd166"), Color("#1e1330")))
	companions_container.add_child(comp_card)
	var cvb = VBoxContainer.new()
	comp_card.add_child(cvb)
	var c_head = Label.new()
	c_head.text = "⚡ Aktives Echo: %s" % (str(GameState.state.get("activeCompanion", "")).capitalize() if str(GameState.state.get("activeCompanion", "")) != "" else "Keines")
	cvb.add_child(c_head)
	var c_btns = HBoxContainer.new()
	cvb.add_child(c_btns)
	for cid in ["", "lysera", "seraphina"]:
		var cb = Button.new()
		cb.text = "Kein Echo" if cid == "" else cid.capitalize()
		var cval = cid
		cb.pressed.connect(func():
			GameState.state["activeCompanion"] = cval
			GameState.save_game()
			_rebuild_dynamic_lists()
		)
		c_btns.add_child(cb)

	var lys_card = PanelContainer.new()
	lys_card.add_theme_stylebox_override("panel", _make_card_style())
	companions_container.add_child(lys_card)
	var lvb = VBoxContainer.new()
	lys_card.add_child(lvb)
	var lch = GameState.LYSERA_CHAPTERS[clampi(active_lysera_ch, 0, GameState.LYSERA_CHAPTERS.size() - 1)]
	var l_title = Label.new()
	l_title.text = "⚔ Lysera · %s (Ab 5,00M Furcht)" % lch["title"]
	l_title.add_theme_color_override("font_color", Color("#8fe8ff"))
	lvb.add_child(l_title)
	if fear_now >= 5e6:
		var lt = Label.new()
		lt.text = "%s\n%s\n%s" % [lch["prompt"], lch["reply"], lch["followup"]]
		lt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lt.add_theme_font_size_override("font_size", 10)
		lvb.add_child(lt)
		var lnext = Button.new()
		lnext.text = "Nächstes Kapitel ▸"
		lnext.pressed.connect(func():
			active_lysera_ch = (active_lysera_ch + 1) % GameState.LYSERA_CHAPTERS.size()
			_rebuild_dynamic_lists()
		)
		lvb.add_child(lnext)
	else:
		var llock = Label.new()
		llock.text = "🔒 Schaltet bei 5,00M Götterfurcht frei (Aktuell: %s)" % GameState.format_num(fear_now)
		llock.add_theme_color_override("font_color", Color("#b4a4c5"))
		llock.add_theme_font_size_override("font_size", 10)
		lvb.add_child(llock)

	for c in encounters_container.get_children():
		c.queue_free()
	var enc = GameState.MORTAL_ENCOUNTERS[int(GameState.get_highest_stage()) % GameState.MORTAL_ENCOUNTERS.size()]
	var m_card = PanelContainer.new()
	m_card.add_theme_stylebox_override("panel", _make_card_style())
	encounters_container.add_child(m_card)
	var mvb = VBoxContainer.new()
	m_card.add_child(mvb)
	var m_stat = Label.new()
	m_stat.text = "Gnade: %d · Zorn: %d · %s" % [int(GameState.state.get("mercyCount", 0)), int(GameState.state.get("wrathCount", 0)), str(enc["title"])]
	mvb.add_child(m_stat)
	var m_desc = Label.new()
	m_desc.text = str(enc["desc"])
	m_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m_desc.add_theme_font_size_override("font_size", 10)
	mvb.add_child(m_desc)
	var m_row = HBoxContainer.new()
	mvb.add_child(m_row)
	var b_mercy = Button.new()
	b_mercy.text = "✧ Gnädig helfen"
	b_mercy.pressed.connect(func():
		GameState.state["mercyCount"] = int(GameState.state.get("mercyCount", 0)) + 1
		GameState.state["gold"] = float(GameState.state["gold"]) + float(GameState.find_optimal_farm_stage()["goldPerSec"]) * 30.0
		GameState.toast_emitted.emit(str(enc["mercy"]))
		GameState.save_game()
		_rebuild_dynamic_lists()
	)
	m_row.add_child(b_mercy)
	var b_wrath = Button.new()
	b_wrath.text = "🩸 Zornig reagieren"
	b_wrath.pressed.connect(func():
		GameState.state["wrathCount"] = int(GameState.state.get("wrathCount", 0)) + 1
		GameState.state["essence"] = float(GameState.state["essence"]) + float(GameState.find_optimal_farm_stage()["essPerSec"]) * 25.0
		GameState.toast_emitted.emit(str(enc["wrath"]))
		GameState.save_game()
		_rebuild_dynamic_lists()
	)
	m_row.add_child(b_wrath)

	for c in memories_container.get_children():
		c.queue_free()
	for m in GameState.MEMORIES_DATA:
		var unl = GameState.get_highest_stage() >= int(m["stage"])
		var pc = PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _make_card_style())
		memories_container.add_child(pc)
		var ml = Label.new()
		ml.text = ("☽ %s: %s" % [m["title"], m["text"]]) if unl else ("🔒 Erinnerungsfragment (Ab Gebiet %d)" % m["stage"])
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ml.add_theme_font_size_override("font_size", 11)
		pc.add_child(ml)

	var is_gemach = (lounge_subtab == "gemach" and GameState.state.get("nsfwEnabled", false))
	lounge_art_tex.visible = not is_gemach
	lounge_container.visible = not is_gemach
	gemach_art_tex.visible = is_gemach
	gemach_container.visible = is_gemach

	for c in lounge_container.get_children():
		c.queue_free()
	var hyg = Label.new()
	hyg.text = "✨ Hygiene: %d%% · AP: %d/%d · Harmonie: %s" % [int(GameState.state["lounge"].get("hygiene", 50)), int(GameState.state["actionPoints"].get("val", 4)), int(GameState.state["actionPoints"].get("max", 4)), "AKTIV (+20%)" if GameState.is_inner_harmony_active() else "Inaktiv"]
	lounge_container.add_child(hyg)
	for la in GameState.LOUNGE_ACTIVITIES:
		var pc = PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _make_card_style())
		lounge_container.add_child(pc)
		var hb = HBoxContainer.new()
		pc.add_child(hb)
		var ivb = VBoxContainer.new()
		ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(ivb)
		var l1 = Label.new()
		l1.text = "%s %s" % [la["icon"], la["name"]]
		ivb.add_child(l1)
		var l2 = Label.new()
		l2.text = "%s · %s" % [la["desc"], la["reward"]]
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l2.add_theme_font_size_override("font_size", 10)
		ivb.add_child(l2)
		var btn = Button.new()
		btn.text = "1 AP"
		var aid = la["id"]
		btn.pressed.connect(func():
			var pool = GameState.trigger_lounge_activity(aid)
			_set_pool_image(lounge_art_tex, LOUNGE_POOLS, pool)
			_rebuild_dynamic_lists()
		)
		hb.add_child(btn)

	var w_head = Label.new()
	w_head.text = "💫 VAELITHS WUNSCHLISTE"
	w_head.add_theme_color_override("font_color", Color("#ffd166"))
	lounge_container.add_child(w_head)
	for w in GameState.WISHLIST_DATA:
		var wpc = PanelContainer.new()
		wpc.add_theme_stylebox_override("panel", _make_card_style())
		lounge_container.add_child(wpc)
		var whb = HBoxContainer.new()
		wpc.add_child(whb)
		var wivb = VBoxContainer.new()
		wivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		whb.add_child(wivb)
		var wl1 = Label.new()
		wl1.text = "%s %s (%s)" % [w["icon"], w["title"], w["reward"]]
		wivb.add_child(wl1)
		var wl2 = Label.new()
		wl2.text = str(w["desc"])
		wl2.add_theme_font_size_override("font_size", 10)
		wivb.add_child(wl2)
		var wbtn = Button.new()
		var wid = w["id"]
		var is_done = GameState.state["claimedWishes"].has(wid)
		var is_ready = (not is_done) and GameState.check_wish_condition(wid)
		wbtn.text = "✓ Erfüllt" if is_done else ("🎁 Einsammeln" if is_ready else "Offen")
		wbtn.disabled = not is_ready
		wbtn.pressed.connect(func():
			GameState.claim_wish(wid)
			_rebuild_dynamic_lists()
		)
		whb.add_child(wbtn)

	for c in gemach_container.get_children():
		c.queue_free()
	var ten = Label.new()
	ten.text = "🔥 Spannung: %d%% · AP: %d/%d" % [int(GameState.state["nsfw"].get("tension", 55)), int(GameState.state["actionPoints"].get("val", 4)), int(GameState.state["actionPoints"].get("max", 4))]
	gemach_container.add_child(ten)
	for ga in GameState.GEMACH_ACTIVITIES:
		var pc = PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _make_card_style())
		gemach_container.add_child(pc)
		var hb = HBoxContainer.new()
		pc.add_child(hb)
		var ivb = VBoxContainer.new()
		ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(ivb)
		var l1 = Label.new()
		l1.text = "%s %s" % [ga["icon"], ga["name"]]
		ivb.add_child(l1)
		var l2 = Label.new()
		l2.text = "%s · %s" % [ga["desc"], ga["reward"]]
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l2.add_theme_font_size_override("font_size", 10)
		ivb.add_child(l2)
		var btn = Button.new()
		btn.text = "1 AP"
		var gid = ga["id"]
		btn.pressed.connect(func():
			var pool = GameState.trigger_gemach_activity(gid)
			_set_pool_image(gemach_art_tex, GEMACH_POOLS, pool)
			_rebuild_dynamic_lists()
		)
		hb.add_child(btn)

	for c in biz_container.get_children():
		c.queue_free()
	var inc = GameState.get_total_biz_income_per_sec()
	var mono_txt = " · 👑 MONOPOL (+50%)" if int(GameState.state["conqueredDistricts"].size()) >= 4 else ""
	var inc_lbl = Label.new()
	inc_lbl.text = "💼 Ertrag: +%s/s Gold · +%s/s Essenz%s" % [GameState.format_num(inc["goldPerSec"]), GameState.format_num(inc["essPerSec"]), mono_txt]
	biz_container.add_child(inc_lbl)
	for bu in GameState.BUSINESS_UNITS:
		var pc = PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _make_card_style())
		biz_container.add_child(pc)
		var hb = HBoxContainer.new()
		pc.add_child(hb)
		var ivb = VBoxContainer.new()
		ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(ivb)
		var blvl = int(GameState.state["business"].get(bu["id"], 0))
		var cost = floor(float(bu["baseCost"]) * pow(float(bu["growth"]), float(blvl)))
		var l1 = Label.new()
		l1.text = "%s %s · Stufe %d" % [bu["icon"], bu["name"], blvl]
		ivb.add_child(l1)
		var l2 = Label.new()
		l2.text = str(bu["desc"])
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l2.add_theme_font_size_override("font_size", 10)
		ivb.add_child(l2)
		var bbtn = Button.new()
		bbtn.text = "%s %s" % [GameState.format_num(cost), "Ess." if bu["costType"] == "essence" else "Gold"]
		var buid = bu["id"]
		bbtn.pressed.connect(func():
			var pool = GameState.buy_business_unit(buid)
			_set_pool_image(biz_art_tex, BIZ_POOLS, pool)
			_rebuild_dynamic_lists()
		)
		hb.add_child(bbtn)

	var d_head = Label.new()
	d_head.text = "🏙 STADTBEZIRKE (%d/4 EROBERT)" % int(GameState.state["conqueredDistricts"].size())
	d_head.add_theme_color_override("font_color", Color("#ffd166"))
	biz_container.add_child(d_head)
	for d in GameState.DISTRICTS_DATA:
		var dpc = PanelContainer.new()
		dpc.add_theme_stylebox_override("panel", _make_card_style())
		biz_container.add_child(dpc)
		var dhb = HBoxContainer.new()
		dpc.add_child(dhb)
		var divb = VBoxContainer.new()
		divb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dhb.add_child(divb)
		var dl1 = Label.new()
		dl1.text = str(d["name"])
		divb.add_child(dl1)
		var dl2 = Label.new()
		dl2.text = str(d["bonus"])
		dl2.add_theme_font_size_override("font_size", 10)
		divb.add_child(dl2)
		var dbtn = Button.new()
		var did = d["id"]
		var owned_d = GameState.state["conqueredDistricts"].has(did)
		dbtn.text = "✓ Eroberter Bezirk" if owned_d else "%s Gold" % GameState.format_num(float(d["cost"]))
		dbtn.disabled = owned_d
		dbtn.pressed.connect(func():
			GameState.conquer_district(did)
			_rebuild_dynamic_lists()
		)
		dhb.add_child(dbtn)

	for c in prestige_container.get_children():
		c.queue_free()
	var p_card = PanelContainer.new()
	p_card.add_theme_stylebox_override("panel", _make_card_style(Color("#9974d5"), Color("#221438")))
	prestige_container.add_child(p_card)
	var pvb = VBoxContainer.new()
	p_card.add_child(pvb)
	var ph = Label.new()
	ph.text = "✧ Zeitalterzyklus #%d · Götter-Ära %d (%dx Basis)" % [int(GameState.state.get("reincarnations", 0)), int(GameState.state.get("ngPlusCount", 0)), int(GameState.get_ng_plus_mult())]
	pvb.add_child(ph)
	var pg = Label.new()
	pg.text = "Zyklus-Ertrag: +%d Ewigkeitsechos (Ab St. 150 inkl. +1 Götter-Ära)" % GameState.calc_prestige_gain()
	pg.add_theme_font_size_override("font_size", 11)
	pvb.add_child(pg)
	var pbtn = Button.new()
	pbtn.text = "NEUEN ZEITALTERZYKLUS BEGINNEN"
	pbtn.pressed.connect(func():
		if GameState.do_prestige():
			_rebuild_dynamic_lists()
	)
	pvb.add_child(pbtn)

	var ch_lbl = Label.new()
	ch_lbl.text = "✦ KONSTELLATIONEN DES STERNENABGRUNDS"
	ch_lbl.add_theme_color_override("font_color", Color("#8fe8ff"))
	prestige_container.add_child(ch_lbl)
	for cn in GameState.CONSTELLATIONS_DATA:
		var cpc = PanelContainer.new()
		cpc.add_theme_stylebox_override("panel", _make_card_style())
		prestige_container.add_child(cpc)
		var chb = HBoxContainer.new()
		cpc.add_child(chb)
		var civb = VBoxContainer.new()
		civb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chb.add_child(civb)
		var clvl = int(GameState.state["constellations"].get(cn["id"], 0))
		var cl1 = Label.new()
		cl1.text = "%s %s · ★%d/%d" % [cn["icon"], cn["name"], clvl, cn["max"]]
		civb.add_child(cl1)
		var cl2 = Label.new()
		cl2.text = str(cn["desc"])
		cl2.add_theme_font_size_override("font_size", 10)
		civb.add_child(cl2)
		var cbtn = Button.new()
		var ccost = int(cn["cost"]) + clvl * 2
		cbtn.text = "MAX" if clvl >= int(cn["max"]) else "%d Echos" % ccost
		cbtn.disabled = clvl >= int(cn["max"])
		var cnid = cn["id"]
		cbtn.pressed.connect(func():
			GameState.upgrade_constellation(cnid)
			_rebuild_dynamic_lists()
		)
		chb.add_child(cbtn)

	var tr_card = PanelContainer.new()
	tr_card.add_theme_stylebox_override("panel", _make_card_style(Color("#ffd166"), Color("#1b1228")))
	prestige_container.add_child(tr_card)
	var trvb = VBoxContainer.new()
	tr_card.add_child(trvb)
	var tr_lbl = Label.new()
	tr_lbl.text = "👑 Transzendenz-Punkte: %d TP · Urgöttin-Siege: %d" % [int(GameState.state.get("transcendencePts", 0)), int(GameState.state.get("urgoddessWins", 0))]
	trvb.add_child(tr_lbl)
	var urg_btn = Button.new()
	urg_btn.text = "⚔ Urgöttin-Prüfung bestehen (Ab St. 60 → +2 TP & +3 Echos)"
	urg_btn.pressed.connect(func():
		GameState.fight_urgoddess_trial()
		_rebuild_dynamic_lists()
	)
	trvb.add_child(urg_btn)

	for t in GameState.TALENT_DATA:
		var pc = PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _make_card_style())
		prestige_container.add_child(pc)
		var hb = HBoxContainer.new()
		pc.add_child(hb)
		var ivb = VBoxContainer.new()
		ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(ivb)
		var tlvl = int(GameState.state["talents"].get(t["id"], 0))
		var tcost = int(floor(float(t["base"]) * pow(1.75, float(tlvl))))
		var l1 = Label.new()
		l1.text = "%s %s · Rang %d/%d" % [t["icon"], t["name"], tlvl, t["max"]]
		ivb.add_child(l1)
		var l2 = Label.new()
		l2.text = str(t["desc"])
		l2.add_theme_font_size_override("font_size", 10)
		ivb.add_child(l2)
		var tbtn = Button.new()
		tbtn.text = "MAX" if tlvl >= int(t["max"]) else "%d Echos" % tcost
		var tid = t["id"]
		tbtn.pressed.connect(func():
			GameState.buy_talent(tid)
			_rebuild_dynamic_lists()
		)
		hb.add_child(tbtn)

	for c in settings_container.get_children():
		c.queue_free()
	var s_card = PanelContainer.new()
	s_card.add_theme_stylebox_override("panel", _make_card_style())
	settings_container.add_child(s_card)
	var svb = VBoxContainer.new()
	svb.add_theme_constant_override("separation", 8)
	s_card.add_child(svb)

	var st_title = Label.new()
	st_title.text = "⚙ EINSTELLUNGEN · THUNDERBORN 0.8.0 (GODOT 4)"
	svb.add_child(st_title)

	var mus_btn = Button.new()
	mus_btn.text = "🎵 Hintergrundmusik: %s" % ("An" if GameState.state.get("musicEnabled", true) else "Aus")
	mus_btn.pressed.connect(func():
		GameState.state["musicEnabled"] = not GameState.state.get("musicEnabled", true)
		AudioManager.sync_music_for_tab(active_tab)
		GameState.save_game()
		_rebuild_dynamic_lists()
	)
	svb.add_child(mus_btn)

	var pal_opt = OptionButton.new()
	var pal_keys = GameState.PALETTES.keys()
	for i in range(pal_keys.size()):
		var pk = pal_keys[i]
		pal_opt.add_item("Farbschema: " + GameState.PALETTES[pk]["name"], i)
		if pk == str(GameState.state.get("palette", "raiden")):
			pal_opt.selected = i
	pal_opt.item_selected.connect(func(idx: int):
		GameState.state["palette"] = pal_keys[idx]
		GameState.save_game()
		_refresh_ui()
	)
	svb.add_child(pal_opt)

	var port_opt = OptionButton.new()
	var p_keys = PORTRAIT_PATHS.keys()
	var p_names = ["Standardbild", "VaelithAlt", "VaelithAlt2", "VaelithAlt3", "VaelithAlt4"]
	for i in range(p_keys.size()):
		port_opt.add_item("Porträt: " + p_names[i], i)
		if p_keys[i] == str(GameState.state.get("portraitMode", "vaelith_png")):
			port_opt.selected = i
	port_opt.item_selected.connect(func(idx: int):
		GameState.state["portraitMode"] = p_keys[idx]
		_refresh_portrait()
		GameState.save_game()
	)
	svb.add_child(port_opt)

	var priv_row = HBoxContainer.new()
	svb.add_child(priv_row)
	var pass_in = LineEdit.new()
	pass_in.placeholder_text = "Zugangscode (Gemach) …"
	pass_in.secret = true
	pass_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	priv_row.add_child(pass_in)
	var unl_btn = Button.new()
	unl_btn.text = "🔓 Gemach" if GameState.state.get("nsfwEnabled", false) else "🔒 Freischalten"
	unl_btn.pressed.connect(func():
		if pass_in.text.strip_edges() == "Vae69" or GameState.state.get("nsfwUnlocked", false):
			GameState.state["nsfwUnlocked"] = true
			GameState.state["nsfwEnabled"] = not GameState.state.get("nsfwEnabled", false)
			GameState.save_game()
			_rebuild_dynamic_lists()
			GameState.toast_emitted.emit("🕯 Privater Bereich: %s" % ("Aktiviert" if GameState.state["nsfwEnabled"] else "Deaktiviert"))
		else:
			GameState.toast_emitted.emit("Falscher Zugangscode!")
	)
	priv_row.add_child(unl_btn)

	var io_row = HBoxContainer.new()
	svb.add_child(io_row)
	var exp_b = Button.new()
	exp_b.text = "↓ Spielstand exportieren"
	exp_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_b.pressed.connect(func():
		export_text_edit.text = GameState.export_save_json()
		DisplayServer.clipboard_set(export_text_edit.text)
		export_dialog.popup_centered()
		GameState.toast_emitted.emit("📋 JSON-Spielstand auch in Zwischenablage kopiert!")
	)
	io_row.add_child(exp_b)

	var imp_b = Button.new()
	imp_b.text = "↑ Spielstand importieren"
	imp_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	imp_b.pressed.connect(func():
		import_text_edit.text = ""
		import_dialog.popup_centered()
	)
	io_row.add_child(imp_b)

func _refresh_ui() -> void:
	gold_lbl.text = GameState.format_num(float(GameState.state.get("gold", 0.0)))
	ess_lbl.text = GameState.format_num(float(GameState.state.get("essence", 0.0)))
	echo_lbl.text = GameState.format_num(float(GameState.state.get("echoes", 0)))

	var st = int(GameState.state.get("stage", 1))
	var reg = GameState.get_region_name(st)
	var boss_tag = " · 🩸 INVASION" if GameState.state.get("invasionActive", false) else (" · ⚠ KOLOSS" if st % 10 == 0 else "")
	stage_lbl.text = "%s · Stufe %d%s" % [reg, st, boss_tag]
	mode_btn.text = "🌾 Smart-Farm" if GameState.state.get("holdStage", false) else "▸ Vorstoß"

	var eff = GameState.calc_stage_efficiency(st)
	telemetry_lbl.text = "DPS: %s · Clear: %.1fs · +%s/s Gold · +%s/s Essenz" % [
		GameState.format_num(GameState.get_dps()),
		float(eff["clearTimeSec"]),
		GameState.format_num(float(eff["goldPerSec"])),
		GameState.format_num(float(eff["essPerSec"]))
	]

	var eye_m = int(GameState.state.get("aureonEyeMeter", 0.0))
	eye_lbl.text = "👁 Gebrochenes Auge (+100%)" if GameState.is_broken_eye_active() else ("👁 Aureons Auge: %d%%" % eye_m)

	var hp = float(GameState.state.get("enemyHp", 100.0))
	var hmax = maxf(1.0, float(GameState.state.get("enemyMax", 100.0)))
	enemy_hp_lbl.text = "LEBEN DES GEGNERS: %s / %s" % [GameState.format_num(hp), GameState.format_num(hmax)]
	enemy_hp_bar.value = (hp / hmax) * 100.0

	var stacks = int(GameState.state.get("overchargeStacks", 0))
	var oc = float(GameState.state.get("overcharge", 0.0))
	if GameState.is_overcharged():
		oc_lbl.text = "⚡ GÖTTLICHE ENTLADUNG AKTIV (%dx)!" % int(GameState.state.get("activeOverchargeStacks", 1))
		oc_bar.value = 100.0
	else:
		oc_lbl.text = "ϟ GÖTTLICHE ENTLADUNG: %d/5 Stapel (%d%%)" % [stacks, int(oc)]
		oc_bar.value = oc
	oc_btn.disabled = stacks < 1

	var fear = GameState.calc_fear_value()
	fear_lbl.text = "☠ Götterfurcht: %s (%s)" % [GameState.format_num(fear), GameState.get_fear_rank(fear)]

	if GameState.is_reiatsu_unleashed():
		seal_btn.text = "⚡ Siegel: ENTFESSELT (+120%)"
	elif GameState.state.get("reiatsuSuppressed", false):
		seal_btn.text = "🔒 Siegel: %d%%" % int(GameState.state.get("reiatsuCompression", 0.0))
	else:
		seal_btn.text = "⚡ Siegel: Offen"

func _on_unstable_changed(active: bool, progress: float) -> void:
	if unstable_btn != null:
		unstable_btn.visible = active
		if active:
			unstable_btn.text = "⚡ INSTABILE ENTLADUNG! (%d%%)" % int(progress * 100.0)

func _on_combat_log(txt: String, accent: String) -> void:
	combat_log_lbl.text = txt
	if accent == "gold":
		combat_log_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	elif accent == "cyan":
		combat_log_lbl.add_theme_color_override("font_color", Color("#8fe8ff"))
	else:
		combat_log_lbl.add_theme_color_override("font_color", Color("#b7b6d1"))

func _on_toast(txt: String) -> void:
	combat_log_lbl.text = txt
	combat_log_lbl.add_theme_color_override("font_color", Color("#ffd166"))

func _on_offline_report(rep: Dictionary) -> void:
	var mins = int(float(rep.get("totalSec", 0.0)) / 60.0)
	offline_dialog.dialog_text = "Vaelith hat %d Min. im Smart-Farm-Modus (Stufe %d) gekämpft:\n\n• +%s Gold\n• +%s Blitzessenz" % [
		mins,
		int(rep.get("farmStage", 1)),
		GameState.format_num(float(rep.get("gold", 0.0))),
		GameState.format_num(float(rep.get("essence", 0.0)))
	]
	offline_dialog.popup_centered()

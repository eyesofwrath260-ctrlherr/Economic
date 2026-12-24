extends Control

const DATA_PATH := "user://mooverse.cfg"
const DISCORD_URL := "https://discord.gg/your-invite"
const ITEMS := [
	{"id": "red", "name": "Crimson Shirt", "slot": "shirt", "price": 0, "color": Color("#cc293d")},
	{"id": "sky", "name": "Sky Shirt", "slot": "shirt", "price": 80, "color": Color("#3399ee")},
	{"id": "gold", "name": "Gold Shirt", "slot": "shirt", "price": 300, "color": Color("#ffbf1a")},
	{"id": "tophat", "name": "Top Hat", "slot": "hat", "price": 150, "color": Color("#24212a")},
	{"id": "horns", "name": "Cow Horns", "slot": "hat", "price": 120, "color": Color("#f2e6c1")},
	{"id": "halo", "name": "Halo", "slot": "hat", "price": 400, "color": Color("#ffe64d")},
	{"id": "spark", "name": "Sparkle Aura", "slot": "aura", "price": 200, "color": Color("#4de6e6")},
	{"id": "fire", "name": "Ember Aura", "slot": "aura", "price": 250, "color": Color("#ff592e")},
	{"id": "bow", "name": "Purple Aura", "slot": "aura", "price": 250, "color": Color("#9926bf")},
]

var config := ConfigFile.new()
var history: Array[String] = []
var username_input: LineEdit
var password_input: LineEdit
var error_label: Label
var skin_tone := 0.5
var eye_color := "Brown"
var face_shape := "Classic"
var coins := 250
var equipped := {"shirt": "red", "hat": "", "aura": ""}
var owned := {"red": true}
var panel: VBoxContainer

func _ready() -> void:
	config.load(DATA_PATH)
	coins = int(config.get_value("shop", "coins", 250))
	owned = config.get_value("shop", "owned", {"red": true})
	equipped = config.get_value("shop", "equipped", {"shirt": "red", "hat": "", "aura": ""})
	show_home()

func _clear(title: String) -> void:
	for child in get_children():
		child.queue_free()
	var background := ColorRect.new()
	background.color = Color("#0e0b15")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 22
	scroll.offset_top = 30
	scroll.offset_right = -22
	scroll.offset_bottom = -26
	add_child(scroll)
	panel = VBoxContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_constant_override("separation", 16)
	scroll.add_child(panel)
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 32)
	heading.add_theme_color_override("font_color", Color("#e6bcff"))
	panel.add_child(heading)

func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 56
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#693c81")
	style.set_corner_radius_all(14)
	style.content_margin_left = 12
	style.content_margin_right = 12
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate()
	hover.bg_color = Color("#82509c")
	button.add_theme_stylebox_override("hover", hover)
	button.pressed.connect(action)
	panel.add_child(button)
	return button

func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(label)
	return label

func _field(hint: String, secret := false) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.secret = secret
	field.custom_minimum_size.y = 52
	panel.add_child(field)
	return field

func _set_error(message: String) -> void:
	if is_instance_valid(error_label):
		error_label.text = message

func show_home() -> void:
	_clear("mooVERSE")
	_label("Your little corner of the mooVERSE")
	_label("Create an account to save your avatar and shop.")
	_button("Create account", show_avatar)
	_button("Sign in", show_sign_in)

func show_sign_in() -> void:
	_clear("Welcome back")
	username_input = _field("Username")
	password_input = _field("Password", true)
	error_label = _label("")
	_button("Sign in", _sign_in)
	_button("Back", show_home)

func _sign_in() -> void:
	var saved_user: String = str(config.get_value("account", "username", ""))
	var saved_hash: String = str(config.get_value("account", "password_hash", ""))
	if saved_user.is_empty():
		_set_error("No account saved on this device. Create one first.")
	elif username_input.text.strip_edges().to_lower() != saved_user.to_lower():
		_set_error("Username not found.")
	elif _hash(password_input.text) != saved_hash:
		_set_error("Incorrect password.")
	else:
		show_hub()

func show_avatar() -> void:
	_clear("Create your avatar")
	_label("Skin tone")
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.value = skin_tone
	slider.custom_minimum_size.y = 42
	slider.value_changed.connect(func(value: float) -> void: skin_tone = value)
	panel.add_child(slider)
	_label("Eye color")
	var eyes := OptionButton.new()
	for eye in ["Brown", "Blue", "Green", "Purple"]:
		eyes.add_item(eye)
	eyes.item_selected.connect(func(index: int) -> void: eye_color = eyes.get_item_text(index))
	panel.add_child(eyes)
	_label("Face")
	var faces := OptionButton.new()
	for face in ["Classic", "Smile", "Round"]:
		faces.add_item(face)
	faces.item_selected.connect(func(index: int) -> void: face_shape = faces.get_item_text(index))
	panel.add_child(faces)
	_button("Next", show_discord)
	_button("Back", show_home)

func show_discord() -> void:
	_clear("Join the community")
	_label("Joining Discord is optional. You can continue without it.")
	_button("Open Discord", func() -> void: OS.shell_open(DISCORD_URL))
	_button("I joined — continue", func() -> void: _save_discord(true))
	_button("Skip", func() -> void: _save_discord(false))

func _save_discord(verified: bool) -> void:
	config.set_value("account", "discord_verified", verified)
	show_credentials()

func show_credentials() -> void:
	_clear("Finish creating your account")
	username_input = _field("Username (at least 3 characters)")
	password_input = _field("Password (at least 6 characters)", true)
	error_label = _label("")
	_button("Create account", _create_account)
	_button("Back", show_discord)

func _create_account() -> void:
	var name := username_input.text.strip_edges()
	if name.length() < 3:
		_set_error("Username must be at least 3 characters.")
		return
	if password_input.text.length() < 6:
		_set_error("Password must be at least 6 characters.")
		return
	if not str(config.get_value("account", "username", "")).is_empty():
		_set_error("An account already exists here. Sign in instead.")
		return
	config.set_value("account", "username", name)
	config.set_value("account", "password_hash", _hash(password_input.text))
	config.set_value("avatar", "skin_tone", skin_tone)
	config.set_value("avatar", "eye_color", eye_color)
	config.set_value("avatar", "face_shape", face_shape)
	_save()
	show_hub()

func show_hub() -> void:
	_clear("Welcome, " + str(config.get_value("account", "username", "")))
	_label("Avatar: %s eyes · %s face" % [str(config.get_value("avatar", "eye_color", eye_color)), str(config.get_value("avatar", "face_shape", face_shape))])
	_label("Moo Coins: %d" % coins)
	_button("Daily reward (+100 coins)", _daily_reward)
	_button("Open avatar shop", show_shop)
	_button("Sign out", show_home)

func show_shop() -> void:
	_clear("Moo Coins: %d · Shop" % coins)
	for item in ITEMS:
		var id: String = item.id
		var slot: String = item.slot
		var state := "Equipped" if equipped.get(slot, "") == id else ("Owned · equip" if owned.get(id, false) else "Buy · %d coins" % int(item.price))
		_button("%s  —  %s" % [item.name, state], func() -> void: _use_item(id, slot, int(item.price)))
	_button("Back to avatar", show_hub)

func _use_item(id: String, slot: String, price: int) -> void:
	if not owned.get(id, false):
		if coins < price:
			_clear("Not enough coins")
			_label("Earn coins with the daily reward and try again.")
			_button("Back to shop", show_shop)
			return
		coins -= price
		owned[id] = true
	equipped[slot] = "" if equipped.get(slot, "") == id else id
	_save()
	show_shop()

func _daily_reward() -> void:
	var today := Time.get_date_string_from_system()
	if config.get_value("shop", "daily_date", "") == today:
		_clear("Daily reward claimed")
		_label("Come back tomorrow for another 100 Moo Coins.")
		_button("Back", show_hub)
		return
	coins += 100
	config.set_value("shop", "daily_date", today)
	_save()
	show_hub()

func _hash(value: String) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(value.to_utf8_buffer())
	return context.finish().hex_encode()

func _save() -> void:
	config.set_value("shop", "coins", coins)
	config.set_value("shop", "owned", owned)
	config.set_value("shop", "equipped", equipped)
	var err := config.save(DATA_PATH)
	if err != OK:
		push_error("Could not save mooVERSE profile: %s" % error_string(err))

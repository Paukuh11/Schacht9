extends CanvasLayer
# Pause menu (ESC): resume, volume, mouse sensitivity, fullscreen, restart night, title, quit.
# Settings are stored in user://settings.cfg.

signal restart_night_requested
signal title_requested

const SETTINGS_PATH := "user://settings.cfg"

var enabled := true       # the game turns this off during the splash screens
var can_restart := false  # the game turns this on while a night is running
var open := false
var sensitivity := 0.0025
var volume := 0.8
var fullscreen := false

var _previous_mouse_mode := Input.MOUSE_MODE_VISIBLE
var _restart_button: Button
var _first_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_load_settings()
	_build_ui()
	_apply_settings()
	visible = false


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.physical_keycode == KEY_ESCAPE:
			toggle()
			get_viewport().set_input_as_handled()


func toggle() -> void:
	open = not open
	visible = open
	get_tree().paused = open
	if open:
		_previous_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_restart_button.disabled = not can_restart
		_first_button.grab_focus()
	else:
		Input.mouse_mode = _previous_mouse_mode
		_save_settings()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.06, 0.95)
	style.border_color = Color(0.9, 0.65, 0.2)
	style.set_border_width_all(2)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(420, 0)
	panel.add_child(box)

	var title := Label.new()
	title.text = "PAUSE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.9, 0.65, 0.2))
	box.add_child(title)

	_first_button = _button("Weiter", toggle)
	box.add_child(_first_button)
	box.add_child(_slider("Lautstärke", 0.0, 1.0, 0.05, volume, _on_volume))
	box.add_child(_slider("Maus", 0.0008, 0.006, 0.0002, sensitivity, _on_sensitivity))
	var fs := CheckButton.new()
	fs.text = "Vollbild"
	fs.button_pressed = fullscreen
	fs.toggled.connect(_on_fullscreen)
	box.add_child(fs)
	_restart_button = _button("Nacht neu beginnen", _on_restart)
	box.add_child(_restart_button)
	box.add_child(_button("Zum Titelbild", _on_title))
	box.add_child(_button("Beenden", _on_quit))


func _button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(callback)
	return b


func _slider(label_text: String, min_v: float, max_v: float, step_v: float, value_v: float, callback: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(120, 0)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = value_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(callback)
	row.add_child(slider)
	return row


func _on_volume(v: float) -> void:
	volume = v
	_apply_settings()


func _on_sensitivity(v: float) -> void:
	sensitivity = v


func _on_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply_settings()


func _on_restart() -> void:
	toggle()
	restart_night_requested.emit()


func _on_title() -> void:
	toggle()
	title_requested.emit()


func _on_quit() -> void:
	_save_settings()
	get_tree().quit()


func _apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	volume = cfg.get_value("audio", "volume", volume)
	sensitivity = cfg.get_value("controls", "sensitivity", sensitivity)
	fullscreen = cfg.get_value("video", "fullscreen", fullscreen)


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("controls", "sensitivity", sensitivity)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.save(SETTINGS_PATH)

extends Node3D
# SCHACHT 9 - Prototype (3D + VHS)
# Mouse: look around | SPACE: crank | F: pump pressure | Q: listen at the pipe
# ESC: release mouse | R: restart (after the final shift)

const Sound = preload("res://sound.gd")
const Texts = preload("res://texts.gd")
const Shaders = preload("res://shaders.gd")
const PauseMenu = preload("res://pause_menu.gd")

const VCR_ORIGIN := Vector3(60.0, 0.0, 0.0)  # Corner with the VCR, far away from the chamber

const SAVE_PATH := "user://save.cfg"
const SLOT_Y := 0.885  # height of the VCR tape slot
const TAPE_CHANGE_DURATION := 6.8
const SPLASH_LOGO_TIME := 6.0
const SPLASH_CARD_TIME := 2.8

const SHIFT_DURATION := 180.0
const QUOTAS := [8, 10, 12]  # Nights 1 to 3: -2, 0, +2 (about 15 crates are possible without listening)
const CRATE_TIME := 9.0
const PRESSURE_DRAIN_NORMAL := 3.5
const PRESSURE_DRAIN_LISTENING := 9.0
const PUMP_RATE := 20.0
const LISTEN_TIME := 4.0
const ANSWER_WINDOW := 7.0
const LIGHT_ENERGY := 1.6

const CONCRETE := Color(0.34, 0.32, 0.29)
const IRON := Color(0.17, 0.15, 0.14)
const RUST := Color(0.38, 0.19, 0.09)
const AMBER := Color(1.0, 0.65, 0.25)

const RHYTHMS := [
	[0.0, 0.4, 0.8],
	[0.0, 0.25, 1.1, 1.35],
	[0.0, 0.9, 1.2, 1.5, 2.4],
	[0.0, 0.4],
]
# Only revealed while listening, always in order




var shift_time := 0.0
var t_anim := 0.0
var winch := 0.0
var pressure := 100.0
var crates := 0
var locked := false
var knock_remaining := 0.0
var listened := 0.0
var next_knock_in := 12.0
var heard_total := 0
var ignored_count := 0
var knock_count := 0
var finished := false
var listening := false
var cranking := false
var pumping := false
var message := ""
var message_time := 0.0
var clock_offset := 0
var disturbance := 0.0
var impulse := 0.0
var yaw := 0.0
var pitch := 0.0
var crate_y := -6.0

var camera: Camera3D
var main_light: OmniLight3D
var knock_player: AudioStreamPlayer3D
var crank: Node3D
var valve: Node3D
var needle: Node3D
var anomalies: Array = []
var phase := -1           # -1 title, -7 insert tape, -2 loading, -3 corridor, -6 turn, -4 terminal, -5 leave, 0 game, 7 crate reveal, 1 rewind, 2 snow, 3 result, 4 interlude, 5 eject, 6 end
var phase_t := 0.0
var unheard: Array = []
var rewind_duration := 6.0
var rewind_idx := -1
var end_seconds := 0
var snow := 0.0
var steps_timer := 20.0
var joints := {}
var crank_angle := 0.0
var ratchet_player: AudioStreamPlayer
var clonk_player: AudioStreamPlayer
var friction_player: AudioStreamPlayer
var click_count := 0
var pipe_walk := 0.0
var repeat_count := 0
var nickname := ""
var intro_box: VBoxContainer
var night := 1
var quota := 8
var heard_night := 0
var ignored_total := 0
var quotas_met := 0
var crates_total := 0
var afterword_shown := false
var seq_t := 0.0
var seq_text := ""
var term_label: Label3D
var term_page := 0
var term_t := 0.0
var corridor_lights: Array = []
var card_node: Node3D
var card_date: Label3D
var footstep_timer := 0.0
var previous_heard := 0
var hud_layer: CanvasLayer
var crate_row: HBoxContainer
var crates_shown := -1
var listen_bar: ProgressBar
var slip: Control
var slip_items: Array = []
var slip_idx := 0
var slip_end := 0.0
var slip_ready := false
var stamp: Panel
var stamp_t := 0.0
var stamp_started := false
var night_ok: Array = []
var knock_log: Array = []
var knock_log_all: Array = []
var items_letter: Node3D
var items_shoe: Node3D
var basket_light: OmniLight3D
var basket_tick := 0.0
var knock_pattern: Array = []
var knock_t0 := -100.0
var pipe_mesh: MeshInstance3D
var pipe_light: OmniLight3D
var tape: Node3D
var tv_screen: MeshInstance3D
var vcr_display: Label3D
var tv_light: OmniLight3D
var whirr_player: AudioStreamPlayer
var footstep_player: AudioStreamPlayer
var haul_phase := 0.0
var rope_knot: Node3D
var hum_player: AudioStreamPlayer
var hiss_player: AudioStreamPlayer
var clack_player: AudioStreamPlayer
var static_player: AudioStreamPlayer
var steps_player: AudioStreamPlayer3D
var radio_played := false
var crate_thermos: Node3D
var lamp_material: ShaderMaterial
var ps1: Shader
var textures := {}
var crate: Node3D
var rope: MeshInstance3D
var counterweight: Node3D
var figure: Node3D
var gears: Array = []
var vhs_mat: ShaderMaterial
var splash_layer: CanvasLayer
var splash_root: Control
var logo_rect: TextureRect
var studios_rect: TextureRect
var splash_text: Label
var logo_mat: ShaderMaterial
var studios_mat: ShaderMaterial
var splash_index := 0
var splash_t := 0.0
var sting_player: AudioStreamPlayer
var pause_menu: PauseMenu
var skip_corridor := false
var intro_prompt: Label
var tape_label: Label3D
var tape2: Node3D
var tape2_label: Label3D
var tv_figure: Node3D
var vcr_flap: Node3D
var ending_kind := 1
var pulled_basket := false
var decision_pull := 0.0
var decision_done := false
var decision_t := 0.0
var idle_time := 0.0
var window_figure: Node3D
var window_joints := {}
var window_shown := false
var voice_player: AudioStreamPlayer3D
var radio_player: AudioStreamPlayer3D
var creak_player: AudioStreamPlayer
var murmur_cache := {}
var locker_door: Node3D
var locker_light: OmniLight3D
var locker_key: Node3D
var locker_photo: Node3D
var locker_note: Label3D
var night_snapshot := {}
var status_label: Label
var shift_label: Label
var date_label: Label
var subtitle: Label
var end_label: Label
var cover: ColorRect


func _ready() -> void:
	randomize()
	ps1 = Shader.new()
	ps1.code = Shaders.PS1
	get_viewport().scaling_3d_scale = 0.6  # Low-res look, also saves performance
	_environment()
	_build_room()
	_build_anteroom()
	_build_vcr_corner()
	_instruments()
	_machinery()
	_opposite_cabin()
	_build_hud()
	_setup_audio()
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.restart_night_requested.connect(_restart_night)
	pause_menu.title_requested.connect(_to_title)
	intro_prompt.text = Texts.INTRO_BOTTOM
	if _has_save():
		intro_prompt.text += "\n" + Texts.INTRO_RESUME % _saved_night()
	if Engine.get_meta("restart", false):
		# Restart after the final result: no intro, same nickname
		Engine.set_meta("restart", false)
		nickname = Engine.get_meta("nickname", "")
		phase = 0
		cover.visible = false
		cover.color = Color(0, 0, 0, 0.8)
		intro_box.visible = false
		splash_layer.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		cover.color = Color(0, 0, 0, 1)
		cover.visible = false
		end_label.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if Engine.get_meta("skip_splash", false) or not _splash_available():
			Engine.set_meta("skip_splash", false)
			splash_layer.visible = false
			intro_box.visible = true
		else:
			phase = -10
			intro_box.visible = false
			sting_player.play()
	_start_night()


# ---------- Build helpers ----------

# Tiny pixel textures, like on the PS1
func _texture(kind: String) -> ImageTexture:
	if textures.has(kind):
		return textures[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var size_px := 128 if kind == "concrete" else 32
	var img := Image.create(size_px, size_px, false, Image.FORMAT_RGB8)
	for x in size_px:
		for y in size_px:
			var v := 0.85 + rng.randf() * 0.15
			var c := Color(v, v, v)
			if kind == "concrete":
				v = 0.72 + rng.randf() * 0.28
				v *= 0.95 + 0.025 * (sin(TAU * 2.0 * x / size_px + 1.0) + sin(TAU * 3.0 * y / size_px + 2.0))  # soft blotches
				if rng.randf() < 0.03:
					v *= 0.6
				c = Color(v, v, v)
			elif kind == "iron":
				v = 0.7 + rng.randf() * 0.2
				if y % 8 == 0:
					v *= 0.65
				if y % 8 == 4 and x % 8 == 2:
					v = 1.0  # rivets
				c = Color(v, v, v)
			elif kind == "rust":
				v = 0.5 + rng.randf() * 0.5
				if rng.randf() < 0.12:
					v *= 0.55
				c = Color(v, v * 0.9, v * 0.8)
			elif kind == "wood":
				v = 0.8 + rng.randf() * 0.2
				if y % 8 == 0:
					v = 0.35  # plank seams
				c = Color(0.55 * v, 0.38 * v, 0.2 * v)
			elif kind == "warning":
				var striped := floori((x + y) / 6.0) % 2 == 0
				c = Color(0.9, 0.75, 0.1) if striped else Color(0.06, 0.06, 0.05)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	textures[kind] = tex
	return tex


func _material(color: Color, emissive: bool = false, kind: String = "") -> ShaderMaterial:
	if kind == "":
		if color == CONCRETE:
			kind = "concrete"
		elif color == IRON:
			kind = "iron"
		elif color == RUST:
			kind = "rust"
		else:
			kind = "plain"
	var m := ShaderMaterial.new()
	m.shader = ps1
	m.set_shader_parameter("tex", _texture(kind))
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("emission_strength", 2.0 if emissive else 0.0)
	return m


func _box(size: Vector3, pos: Vector3, color: Color, parent: Node = null, emissive: bool = false, kind: String = "") -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.subdivide_width = clampi(int(size.x / 1.5), 0, 6)
	b.subdivide_height = clampi(int(size.y / 1.5), 0, 6)
	b.subdivide_depth = clampi(int(size.z / 1.5), 0, 6)
	m.mesh = b
	m.position = pos
	var mat := _material(color, emissive, kind)
	var l := clampf(maxf(maxf(size.x, size.y), size.z) * 0.5, 1.0, 10.0)
	mat.set_shader_parameter("uv_scale", Vector2(l, l))
	m.material_override = mat
	var p: Node = parent if parent != null else self
	p.add_child(m)
	return m


func _cylinder(radius: float, height: float, pos: Vector3, color: Color, parent: Node = null, emissive: bool = false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var z := CylinderMesh.new()
	z.top_radius = radius
	z.bottom_radius = radius
	z.height = height
	z.radial_segments = 8
	z.rings = clampi(int(height / 2.0), 1, 10)
	m.mesh = z
	m.position = pos
	var mat := _material(color, emissive)
	mat.set_shader_parameter("uv_scale", Vector2(clampf(radius * 3.0, 1.0, 10.0), clampf(height * 0.5, 1.0, 10.0)))
	m.material_override = mat
	var p: Node = parent if parent != null else self
	p.add_child(m)
	return m


func _has_anomaly(anomaly: String) -> bool:
	return anomalies.has(anomaly)


func _shell(size: Vector3, pos: Vector3, color: Color) -> void:
	var m := _box(size, pos, color)
	var mat := m.material_override as ShaderMaterial
	mat.set_shader_parameter("stable", true)
	mat.set_shader_parameter("density", 0.5)


func _capsule(radius: float, height: float, pos: Vector3, color: Color, parent: Node = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = maxf(height, radius * 2.0)
	c.radial_segments = 8
	c.rings = 3
	m.mesh = c
	m.position = pos
	m.material_override = _material(color)
	var p: Node = parent if parent != null else self
	p.add_child(m)
	return m


func _ball(radius: float, pos: Vector3, color: Color, parent: Node = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = radius
	k.height = radius * 2.0
	k.radial_segments = 8
	k.rings = 4
	m.mesh = k
	m.position = pos
	m.material_override = _material(color)
	var p: Node = parent if parent != null else self
	p.add_child(m)
	return m


func _barrel(pos: Vector3) -> void:
	_cylinder(0.3, 0.9, pos + Vector3(0, 0.45, 0), RUST)
	for dy in [0.2, 0.7]:
		_cylinder(0.31, 0.06, pos + Vector3(0, dy, 0), IRON)


func _gear(radius: float, pos: Vector3, tempo: float) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	add_child(pivot)
	var body := _cylinder(radius, 0.8, Vector3.ZERO, IRON, pivot)
	body.rotation_degrees.x = 90.0
	var teeth := int(radius * 4.0)
	for i in teeth:
		var a := TAU * i / teeth
		var tooth := _box(Vector3(radius * 0.28, radius * 0.18, 0.8), Vector3(cos(a), sin(a), 0.0) * radius, IRON, pivot)
		tooth.rotation.z = a
	gears.append([pivot, tempo])


func _distant_light(pos: Vector3, color: Color, energy: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = 35.0
	add_child(l)


# ---------- Scene ----------

func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.025, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.2, 0.16)
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.08, 0.06)
	env.fog_density = 0.03
	env.glow_enabled = true
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	camera = Camera3D.new()
	camera.position = Vector3(0, 1.5, -0.8)
	camera.fov = 72.0
	camera.far = 150.0
	add_child(camera)

	main_light = OmniLight3D.new()
	main_light.position = Vector3(0, 2.6, -1.0)
	main_light.light_color = Color(1.0, 0.8, 0.55)
	main_light.light_energy = LIGHT_ENERGY
	main_light.omni_range = 9.0
	main_light.shadow_enabled = true
	add_child(main_light)

	var bulb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.1
	sphere.height = 0.2
	sphere.radial_segments = 8
	sphere.rings = 4
	bulb.mesh = sphere
	bulb.material_override = _material(AMBER, true)
	bulb.position = main_light.position
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bulb)

	_distant_light(Vector3(0, 5, -10), Color(1.0, 0.55, 0.25), 1.2)
	_distant_light(Vector3(-10, 0, -16), Color(0.3, 0.4, 0.65), 1.0)


func _build_room() -> void:
	_shell(Vector3(6.4, 0.2, 5.6), Vector3(0, -0.1, -0.3), CONCRETE)
	_shell(Vector3(6.4, 0.2, 5.6), Vector3(0, 3.1, -0.3), CONCRETE)
	_shell(Vector3(0.2, 3.4, 5.6), Vector3(-3.1, 1.5, -0.3), CONCRETE)
	_shell(Vector3(0.2, 3.4, 5.6), Vector3(3.1, 1.5, -0.3), CONCRETE)
	_shell(Vector3(2.75, 3.4, 0.2), Vector3(-2.025, 1.5, 2.4), CONCRETE)
	_shell(Vector3(2.75, 3.4, 0.2), Vector3(2.025, 1.5, 2.4), CONCRETE)
	_shell(Vector3(1.3, 1.1, 0.2), Vector3(0, 2.85, 2.4), CONCRETE)
	# Front wall with window (x -2..2, y 1.5..2.7)
	_shell(Vector3(6.4, 1.5, 0.2), Vector3(0, 0.75, -3.0), CONCRETE)
	_shell(Vector3(6.4, 0.5, 0.2), Vector3(0, 2.95, -3.0), CONCRETE)
	_shell(Vector3(1.2, 1.2, 0.2), Vector3(-2.6, 2.1, -3.0), CONCRETE)
	_shell(Vector3(1.2, 1.2, 0.2), Vector3(2.6, 2.1, -3.0), CONCRETE)
	_box(Vector3(4.2, 0.08, 0.4), Vector3(0, 1.5, -2.8), IRON)  # Window sill
	_box(Vector3(5.0, 0.1, 0.7), Vector3(0, 0.8, -2.55), IRON)  # Desk
	_cylinder(0.06, 0.25, Vector3(1.8, 0.975, -2.5), Color(0.2, 0.35, 0.25))  # Thermos flask
	# Pipe on the left wall (source of the knocking)
	var pipe := _cylinder(0.1, 5.5, Vector3(-2.9, 0.6, -0.35), RUST)
	pipe.rotation_degrees.x = 90.0
	pipe_mesh = pipe
	pipe_light = OmniLight3D.new()
	pipe_light.position = Vector3(-2.5, 0.8, -1.0)
	pipe_light.light_color = Color(1.0, 0.55, 0.2)
	pipe_light.light_energy = 0.0
	pipe_light.omni_range = 2.5
	add_child(pipe_light)
	for i in 4:
		var flange := _cylinder(0.14, 0.06, Vector3(-2.9, 0.6, -2.0 + i), IRON)
		flange.rotation_degrees.x = 90.0
	for wall_z in [-2.84, 2.24]:
		var collar := _cylinder(0.17, 0.12, Vector3(-2.9, 0.6, wall_z), IRON)
		collar.rotation_degrees.x = 90.0
	_barrel(Vector3(2.5, 0.0, -2.0))
	_barrel(Vector3(2.4, 0.0, -1.2))
	_box(Vector3(5.0, 0.05, 0.05), Vector3(0, 0.83, -2.2), Color(1, 1, 1), null, false, "warning")

	# Portable radio on the desk
	_box(Vector3(0.4, 0.22, 0.14), Vector3(-1.9, 0.96, -2.5), Color(0.25, 0.22, 0.17))
	_box(Vector3(0.18, 0.14, 0.01), Vector3(-1.98, 0.96, -2.425), Color(0.08, 0.07, 0.06))
	_box(Vector3(0.12, 0.03, 0.01), Vector3(-1.78, 1.0, -2.425), AMBER, null, true)
	var antenna := _cylinder(0.008, 0.4, Vector3(-1.75, 1.2, -2.55), IRON)
	antenna.rotation_degrees.z = 25.0

	# Time clock on the right wall
	_box(Vector3(0.2, 0.5, 0.35), Vector3(2.9, 1.5, -1.6), IRON)
	_box(Vector3(0.02, 0.2, 0.1), Vector3(2.79, 1.4, -1.6), Color(0.8, 0.78, 0.65))
	_box(Vector3(0.02, 0.1, 0.18), Vector3(2.79, 1.65, -1.6), Color(0.2, 0.5, 0.25), null, true)


func _instruments() -> void:
	crank = Node3D.new()
	crank.position = Vector3(-1.2, 1.15, -2.86)
	add_child(crank)
	var disc := _cylinder(0.17, 0.05, Vector3.ZERO, IRON, crank)
	disc.rotation_degrees.x = 90.0
	var crank_arm := _cylinder(0.025, 0.22, Vector3(0.11, 0, 0.05), RUST, crank)
	crank_arm.rotation_degrees.z = 90.0
	var grip := _cylinder(0.028, 0.2, Vector3(0.22, 0, 0.1), RUST, crank)
	grip.rotation_degrees.x = 90.0

	valve = Node3D.new()
	valve.position = Vector3(1.2, 1.15, -2.86)
	add_child(valve)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.14
	torus.outer_radius = 0.2
	torus.rings = 8
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = _material(RUST)
	ring.rotation_degrees.x = 90.0
	valve.add_child(ring)
	var spoke := _cylinder(0.02, 0.36, Vector3.ZERO, RUST, valve)
	spoke.rotation_degrees.z = 90.0
	_cylinder(0.02, 0.36, Vector3.ZERO, RUST, valve)
	_ball(0.045, Vector3(0, 0, 0.03), RUST, valve)

	var dial := _cylinder(0.23, 0.04, Vector3(0, 1.15, -2.88), Color(0.75, 0.72, 0.62))
	dial.rotation_degrees.x = 90.0
	for a in [60, 72, 84, 96, 108, 120]:
		var angle := deg_to_rad(float(a))
		_box(Vector3(0.025, 0.025, 0.005), Vector3(-sin(angle) * 0.17, 1.15 + cos(angle) * 0.17, -2.855), Color(0.9, 0.1, 0.05), null, true)
	needle = Node3D.new()
	needle.position = Vector3(0, 1.15, -2.84)
	add_child(needle)
	_box(Vector3(0.025, 0.2, 0.02), Vector3(0, 0.09, 0), Color(0.9, 0.1, 0.05), needle, true)

	var lamp := MeshInstance3D.new()
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.05
	lamp_mesh.height = 0.1
	lamp_mesh.radial_segments = 6
	lamp_mesh.rings = 3
	lamp.mesh = lamp_mesh
	lamp_material = _material(Color(1.0, 0.05, 0.02), true)
	lamp.material_override = lamp_material
	lamp.position = Vector3(-0.4, 1.15, -2.85)
	add_child(lamp)

	# Sector plan right of the window: 8 x 5 dots, one red
	for i in 8:
		for j in 5:
			var lit := (i == 5 and j == 1)
			_box(Vector3(0.06, 0.06, 0.02), Vector3(2.6 + (i - 3.5) * 0.1, 2.1 + (j - 2) * 0.1, -2.88),
				Color(1.0, 0.1, 0.05) if lit else Color(0.08, 0.08, 0.07), null, lit)
	var sector_plan := Label3D.new()
	sector_plan.text = "SEKTOR 41 / 312"
	sector_plan.font_size = 32
	sector_plan.pixel_size = 0.0018
	sector_plan.position = Vector3(2.6, 2.5, -2.88)
	add_child(sector_plan)
	var sign_board := Label3D.new()
	sign_board.text = "SCHACHT 9\nSEKTOR 41"
	sign_board.font_size = 40
	sign_board.pixel_size = 0.0022
	sign_board.position = Vector3(-2.6, 2.1, -2.88)
	add_child(sign_board)

	# Anomaly: a time card stands on the desk, today's "out" time is already filled in
	var card := Node3D.new()
	card.position = Vector3(0.62, 0.85, -2.35)
	card.rotation_degrees = Vector3(-35.0, -5.0, 0.0)
	add_child(card)
	var grid := Color(0.35, 0.32, 0.28)
	var ink_color := Color(0.1, 0.1, 0.2)
	var red := Color(0.75, 0.1, 0.08)
	_box(Vector3(0.46, 0.66, 0.01), Vector3(0, 0.33, 0), Color(0.88, 0.84, 0.7), card)
	_box(Vector3(0.46, 0.03, 0.012), Vector3(0, 0.645, 0), Color(0.7, 0.15, 0.1), card)
	for y in [0.545, 0.47, 0.395, 0.32, 0.245, 0.17, 0.095, 0.02]:
		_box(Vector3(0.46, 0.004, 0.012), Vector3(0, y, 0), grid, card)
	for x in [-0.0725, 0.0725]:
		_box(Vector3(0.004, 0.525, 0.012), Vector3(x, 0.2825, 0), grid, card)
	var title_a := Label3D.new()
	title_a.text = "ZEITKARTE"
	title_a.font_size = 36
	title_a.pixel_size = 0.0016
	title_a.outline_size = 0
	title_a.modulate = ink_color
	title_a.position = Vector3(0, 0.605, 0.01)
	card.add_child(title_a)
	var title_b := Label3D.new()
	title_b.text = "Nr. 41   SCHACHT 9"
	title_b.font_size = 22
	title_b.pixel_size = 0.0016
	title_b.outline_size = 0
	title_b.modulate = ink_color
	title_b.position = Vector3(0, 0.57, 0.01)
	card.add_child(title_b)
	var columns := [-0.145, 0.0, 0.145]
	var rows := [
		["TAG", "KOMMT", "GEHT"],
		["09.10", "21:57", "06:02"],
		["10.10", "22:03", "06:00"],
		["12.10", "21:59", "06:04"],
		["13.10", "22:01", "06:01"],
		["14.10", "22:40", "01:40"],
	]
	for row_i in rows.size():
		for col_i in 3:
			var cell := Label3D.new()
			cell.text = rows[row_i][col_i]
			cell.font_size = 30
			cell.pixel_size = 0.0016
			cell.outline_size = 0
			cell.modulate = red if (row_i == 5 and col_i == 2) else ink_color
			cell.position = Vector3(columns[col_i], 0.5075 - row_i * 0.075, 0.01)
			if row_i == 5 and col_i == 0:
				card_date = cell
			card.add_child(cell)
	card_node = card


func _machinery() -> void:
	# Gears in the fog
	_gear(4.0, Vector3(-9, 4, -14), 0.12)
	_gear(3.0, Vector3(-3.5, 6, -16), -0.16)
	_gear(5.0, Vector3(8, 2, -20), 0.10)
	_gear(6.0, Vector3(14, 8, -24), -0.08)
	_gear(6.0, Vector3(-16, 0, -22), 0.07)
	_gear(3.0, Vector3(0, -4, -12), 0.20)

	# Pipes
	for x in [-7.0, -5.5, 6.0, 7.5, 11.0]:
		_cylinder(0.45, 40.0, Vector3(x, 8.0, -9.0 - absf(x) * 0.3), IRON)
	for y in [7.0, -2.0]:
		var cross_pipe := _cylinder(0.3, 40.0, Vector3(0, y, -9.5), RUST)
		cross_pipe.rotation_degrees.z = 90.0

	# Catwalk with railing
	_box(Vector3(9, 0.2, 3), Vector3(-6, 1.9, -9), IRON)
	for i in 5:
		_box(Vector3(0.1, 0.7, 0.1), Vector3(-10 + i * 2.0, 2.35, -7.6), IRON)
	_box(Vector3(9, 0.06, 0.06), Vector3(-6, 2.65, -7.6), IRON)

	# Crate, rope, counterweight
	_barrel(Vector3(-9.0, 2.0, -9.5))
	_barrel(Vector3(-8.2, 2.0, -9.8))
	_box(Vector3(9, 0.04, 0.3), Vector3(-6, 2.02, -7.7), Color(1, 1, 1), null, false, "warning")

	crate = Node3D.new()
	crate.position = Vector3(0, -6.0, -5.0)
	add_child(crate)
	_box(Vector3(1.2, 1.0, 1.2), Vector3.ZERO, Color(1, 1, 1), crate, false, "wood")
	for sx in [-0.6, 0.6]:
		for sz in [-0.6, 0.6]:
			_box(Vector3(0.12, 1.04, 0.12), Vector3(sx, 0, sz), IRON, crate)
	_box(Vector3(1.24, 0.1, 1.24), Vector3(0, 0.3, 0), IRON, crate)
	_box(Vector3(1.24, 0.1, 1.24), Vector3(0, -0.3, 0), IRON, crate)
	_box(Vector3(1.0, 0.05, 1.0), Vector3(0, 0.5, 0), Color(0.03, 0.03, 0.03), crate)

	# Anomaly: your thermos flask is in the crate (with a dent)
	crate_thermos = Node3D.new()
	crate.add_child(crate_thermos)
	_cylinder(0.06, 0.25, Vector3(0.3, 0.65, 0.2), Color(0.2, 0.35, 0.25), crate_thermos)
	_box(Vector3(0.05, 0.06, 0.03), Vector3(0.3, 0.66, 0.255), Color(0.08, 0.14, 0.1), crate_thermos)
	crate_thermos.visible = false

	# Contents of the last crate, revealed at shift end depending on what was ignored
	items_letter = Node3D.new()
	crate.add_child(items_letter)
	var letter := _box(Vector3(0.3, 0.02, 0.2), Vector3(-0.3, 0.54, -0.1), Color(0.9, 0.88, 0.8), items_letter)
	letter.rotation_degrees.y = 20.0
	_box(Vector3(0.06, 0.025, 0.06), Vector3(-0.3, 0.555, -0.1), Color(0.7, 0.1, 0.08), items_letter)
	items_letter.visible = false
	items_shoe = Node3D.new()
	crate.add_child(items_shoe)
	var sole := _box(Vector3(0.17, 0.03, 0.08), Vector3(-0.05, 0.54, 0.3), Color(0.25, 0.12, 0.08), items_shoe)
	sole.rotation_degrees.y = -30.0
	var upper := _capsule(0.04, 0.12, Vector3(-0.07, 0.585, 0.3), Color(0.55, 0.12, 0.1), items_shoe)
	upper.rotation_degrees = Vector3(0, -30, 90)
	_cylinder(0.045, 0.09, Vector3(0.0, 0.58, -0.25), Color(0.85, 0.85, 0.8), items_shoe)
	_cylinder(0.038, 0.006, Vector3(0.0, 0.625, -0.25), Color(0.12, 0.07, 0.04), items_shoe)
	_box(Vector3(0.03, 0.05, 0.012), Vector3(0.055, 0.58, -0.25), Color(0.85, 0.85, 0.8), items_shoe)
	items_shoe.visible = false
	basket_light = OmniLight3D.new()
	basket_light.position = Vector3(0, 2.8, -3.8)
	basket_light.light_color = Color(1.0, 0.8, 0.55)
	basket_light.light_energy = 0.0
	basket_light.omni_range = 4.5
	add_child(basket_light)
	rope = _cylinder(0.03, 14.0, Vector3(0, 4.0, -5.0), IRON)
	counterweight = _box(Vector3(1.4, 2.4, 1.4), Vector3(-2.8, 9.0, -7.0), IRON)

	# Silhouettes in the fog
	var rng := RandomNumberGenerator.new()
	rng.seed = 1987
	for i in 14:
		var size_px := Vector3(rng.randf_range(5, 11), rng.randf_range(15, 45), rng.randf_range(5, 9))
		var pos := Vector3(rng.randf_range(-45, 45), size_px.y / 2.0 - 8.0, rng.randf_range(-60, -32))
		_box(size_px, pos, Color(0.05, 0.045, 0.04))
		for j in rng.randi_range(3, 8):
			var wx := pos.x + rng.randf_range(-size_px.x / 2.0 + 0.5, size_px.x / 2.0 - 0.5)
			var wy := pos.y + rng.randf_range(-size_px.y / 2.0 + 2.0, size_px.y / 2.0 - 2.0)
			_box(Vector3(0.5, 0.7, 0.1), Vector3(wx, wy, pos.z + size_px.z / 2.0 + 0.05), Color(1.0, 0.6, 0.2), null, true)


func _opposite_cabin() -> void:
	# The identical cabin on the other side of the shaft
	var cabin := Node3D.new()
	cabin.position = Vector3(4.5, 1.0, -14.0)
	add_child(cabin)
	var dark := Color(0.01, 0.01, 0.01)
	_box(Vector3(3.2, 2.4, 2.6), Vector3(0, 1.2, 0), IRON, cabin)
	_box(Vector3(2.6, 2.3, 0.1), Vector3(0, 1.2, 1.31), Color(0.6, 0.39, 0.15), cabin, true)
	_cylinder(0.25, 0.06, Vector3(0, 0.5, 1.55), dark, cabin)  # Stool
	_cylinder(0.04, 0.47, Vector3(0, 0.235, 1.55), dark, cabin)
	_cylinder(0.025, 2.3, Vector3(0, 1.2, 1.85), dark, cabin)  # Rope to haul on
	rope_knot = _capsule(0.05, 0.14, Vector3(0, 1.4, 1.85), dark, cabin)

	figure = _build_figure(cabin, joints, dark, true)
	figure.position = Vector3(0, 0.05, 1.45)
	figure.visible = false

	# A second figure outside the window (night 3): stands on a ledge in the shaft, back-lit
	window_figure = _build_figure(self, window_joints, dark, false)
	window_figure.position = Vector3(1.4, 1.0, -3.7)
	window_figure.visible = false
	_box(Vector3(1.2, 0.1, 1.0), Vector3(1.4, 0.95, -3.7), IRON)
	_box(Vector3(1.6, 2.6, 0.05), Vector3(1.4, 2.2, -4.4), Color(0.35, 0.22, 0.1), null, true)


func _build_figure(parent: Node3D, store: Dictionary, dark: Color, sitting: bool) -> Node3D:
	# Jointed figure with round limbs, the joints are stored in the given dictionary
	var root := Node3D.new()
	parent.add_child(root)
	var hip_node := Node3D.new()
	hip_node.position = Vector3(0, 0.55 if sitting else 0.93, 0)
	root.add_child(hip_node)
	store["hip"] = hip_node
	var torso_joint := Node3D.new()
	hip_node.add_child(torso_joint)
	store["torso"] = torso_joint
	var torso := _capsule(0.17, 0.56, Vector3(0, 0.28, 0), dark, torso_joint)
	torso.scale = Vector3(1.25, 1.0, 0.75)
	_cylinder(0.05, 0.1, Vector3(0, 0.62, 0), dark, torso_joint)  # Neck
	var head := _ball(0.115, Vector3(0, 0.74, 0.02), dark, torso_joint)
	head.scale = Vector3(0.9, 1.1, 1.0)
	var pelvis := _ball(0.15, Vector3.ZERO, dark, hip_node)
	pelvis.scale = Vector3(1.3, 0.8, 0.85)
	for side in [-1, 1]:
		var side_key := "l" if side < 0 else "r"
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.1, 0, 0)
		hip_node.add_child(leg)
		store["leg_" + side_key] = leg
		_capsule(0.075, 0.46, Vector3(0, -0.23, 0), dark, leg)
		var knee := Node3D.new()
		knee.position = Vector3(0, -0.45, 0)
		leg.add_child(knee)
		store["knee_" + side_key] = knee
		_ball(0.065, Vector3.ZERO, dark, knee)
		_capsule(0.06, 0.46, Vector3(0, -0.23, 0), dark, knee)
		var foot := _capsule(0.05, 0.22, Vector3(0, -0.47, 0.06), dark, knee)
		foot.rotation_degrees.x = 90.0
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * 0.25, 0.5, 0)
		torso_joint.add_child(shoulder)
		store["arm_" + side_key] = shoulder
		_ball(0.065, Vector3.ZERO, dark, shoulder)
		_capsule(0.05, 0.34, Vector3(0, -0.16, 0), dark, shoulder)
		var elbow := Node3D.new()
		elbow.position = Vector3(0, -0.32, 0)
		shoulder.add_child(elbow)
		store["elbow_" + side_key] = elbow
		_ball(0.045, Vector3.ZERO, dark, elbow)
		_capsule(0.042, 0.3, Vector3(0, -0.15, 0), dark, elbow)
		_ball(0.05, Vector3(0, -0.31, 0), dark, elbow)  # Hand
		# Start pose
		leg.rotation_degrees.x = -90.0 if sitting else 0.0
		knee.rotation_degrees.x = 90.0 if sitting else 0.0
		shoulder.rotation_degrees.x = -20.0 if sitting else 0.0
		elbow.rotation_degrees.x = -25.0 if sitting else -4.0
	return root


func _joint(n: String) -> Node3D:
	return joints[n]


func _build_locker(pos: Vector3) -> void:
	# Locker with a swinging door. Inside: a shelf, a note pinned to the back, and what was left for you.
	var paint := Color(0.22, 0.3, 0.27)
	var dark := Color(0.02, 0.02, 0.02)
	_box(Vector3(0.03, 2.0, 0.55), pos + Vector3(-0.285, 1.0, 0), paint)
	_box(Vector3(0.6, 0.03, 0.55), pos + Vector3(0, 1.985, 0), paint)
	_box(Vector3(0.6, 0.03, 0.55), pos + Vector3(0, 0.015, 0), paint)
	_box(Vector3(0.6, 2.0, 0.03), pos + Vector3(0, 1.0, -0.26), paint)
	_box(Vector3(0.6, 2.0, 0.03), pos + Vector3(0, 1.0, 0.26), paint)
	_box(Vector3(0.55, 0.03, 0.5), pos + Vector3(-0.02, 1.2, 0), paint)
	# Door: hinged on the +z side, opens outwards (rotation about y)
	locker_door = Node3D.new()
	locker_door.position = pos + Vector3(0.3, 0.0, 0.28)
	add_child(locker_door)
	_box(Vector3(0.03, 1.98, 0.56), Vector3(0, 1.0, -0.28), paint, locker_door)
	_box(Vector3(0.04, 0.12, 0.03), Vector3(0.03, 1.0, -0.48), IRON, locker_door)
	for i in 3:
		_box(Vector3(0.01, 0.015, 0.3), Vector3(0.02, 1.6 + i * 0.05, -0.28), dark, locker_door)
	locker_light = OmniLight3D.new()
	locker_light.position = pos + Vector3(-0.1, 1.7, 0)
	locker_light.light_color = Color(1.0, 0.85, 0.6)
	locker_light.light_energy = 0.0
	locker_light.omni_range = 1.6
	add_child(locker_light)
	# Paper pinned to the back wall with the handwritten note
	_box(Vector3(0.004, 0.34, 0.5), pos + Vector3(-0.267, 1.55, 0), Color(0.88, 0.84, 0.7))
	locker_note = Label3D.new()
	var hand := SystemFont.new()
	hand.font_names = PackedStringArray(["Segoe Script", "Bradley Hand", "Comic Sans MS", "Chalkboard", "cursive"])
	locker_note.font = hand
	locker_note.font_size = 22
	locker_note.pixel_size = 0.001
	locker_note.width = 460.0
	locker_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	locker_note.outline_size = 0
	locker_note.modulate = Color(0.12, 0.1, 0.2)
	locker_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	locker_note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	locker_note.rotation_degrees.y = 90.0
	locker_note.position = pos + Vector3(-0.262, 1.7, 0.22)
	add_child(locker_note)
	# Night 1: a key that fits none of your doors
	var brass := Color(0.8, 0.6, 0.2)
	locker_key = Node3D.new()
	locker_key.position = pos + Vector3(-0.1, 1.225, -0.12)
	add_child(locker_key)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.012
	torus.outer_radius = 0.03
	torus.rings = 8
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = _material(brass)
	locker_key.add_child(ring)
	_box(Vector3(0.09, 0.01, 0.012), Vector3(0.065, 0, 0), brass, locker_key)
	_box(Vector3(0.012, 0.01, 0.02), Vector3(0.095, 0, 0.012), brass, locker_key)
	locker_key.visible = false
	# Night 2: a photo of a girl with yellow hands
	locker_photo = Node3D.new()
	locker_photo.position = pos + Vector3(-0.1, 1.218, 0.12)
	add_child(locker_photo)
	_box(Vector3(0.1, 0.004, 0.14), Vector3.ZERO, Color(0.9, 0.88, 0.8), locker_photo)
	_box(Vector3(0.085, 0.005, 0.11), Vector3(0, 0.001, -0.005), Color(0.2, 0.25, 0.3), locker_photo)
	_ball(0.012, Vector3(0, 0.008, -0.01), dark, locker_photo)
	_box(Vector3(0.016, 0.006, 0.016), Vector3(-0.025, 0.004, 0.02), Color(0.9, 0.8, 0.1), locker_photo)
	_box(Vector3(0.016, 0.006, 0.016), Vector3(0.025, 0.004, 0.02), Color(0.9, 0.8, 0.1), locker_photo)
	locker_photo.visible = false


# ---------- Splash screens ----------

func _splash_available() -> bool:
	return ResourceLoader.exists("res://studio_logo.png") and ResourceLoader.exists("res://studios_text.png")


func _build_splash() -> void:
	splash_layer = CanvasLayer.new()
	splash_layer.layer = 3  # above the VHS filter: the logo is shown clean
	add_child(splash_layer)
	splash_root = Control.new()
	splash_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	splash_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash_layer.add_child(splash_root)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash_root.add_child(black)
	if not _splash_available():
		return
	logo_rect = TextureRect.new()
	logo_rect.texture = load("res://studio_logo.png")
	logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_rect.stretch_mode = TextureRect.STRETCH_SCALE
	logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var logo_shader := Shader.new()
	logo_shader.code = Shaders.LOGO
	logo_mat = ShaderMaterial.new()
	logo_mat.shader = logo_shader
	logo_rect.material = logo_mat
	splash_root.add_child(logo_rect)
	studios_rect = TextureRect.new()
	studios_rect.texture = load("res://studios_text.png")
	studios_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	studios_rect.stretch_mode = TextureRect.STRETCH_SCALE
	studios_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var studios_shader := Shader.new()
	studios_shader.code = Shaders.STUDIOS
	studios_mat = ShaderMaterial.new()
	studios_mat.shader = studios_shader
	studios_rect.material = studios_mat
	splash_root.add_child(studios_rect)
	splash_text = _label(40)
	splash_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	splash_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	splash_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	splash_text.modulate.a = 0.0
	splash_root.add_child(splash_text)


func _splash_step(delta: float) -> void:
	splash_t += delta
	if splash_index == 0:
		_update_logo()
		if splash_t >= SPLASH_LOGO_TIME:
			_next_splash()
	else:
		splash_text.text = Texts.SPLASH_CARDS[splash_index - 1]
		splash_text.modulate.a = clampf(splash_t / 0.5, 0.0, 1.0) * clampf((SPLASH_CARD_TIME - splash_t) / 0.5, 0.0, 1.0)
		if splash_t >= SPLASH_CARD_TIME:
			_next_splash()


func _update_logo() -> void:
	# Dark first, then the eyes ignite, the light spreads, the text sweeps in white-hot and cools to gold
	var vs := get_viewport().get_visible_rect().size
	var side := minf(vs.x, vs.y) * 0.64
	var text_w := side * 0.66
	var text_h := text_w * float(studios_rect.texture.get_height()) / float(studios_rect.texture.get_width())
	var top := (vs.y - (side + text_h * 0.9)) * 0.5
	logo_rect.position = Vector2((vs.x - side) * 0.5, top)
	logo_rect.size = Vector2(side, side)
	studios_rect.size = Vector2(text_w, text_h)
	studios_rect.position = Vector2((vs.x - text_w) * 0.5, top + side * 0.97)
	var t := splash_t
	var eye := 0.0
	var flash := 0.0
	if t >= 0.7:
		var u := t - 0.7
		eye = 1.0
		if u < 0.35:
			eye = 1.0 if int(u * 24.0) % 2 == 0 else 0.25  # quick flicker
		flash = exp(-u * 1.4)
	logo_mat.set_shader_parameter("eye_power", eye)
	logo_mat.set_shader_parameter("flash", flash)
	logo_mat.set_shader_parameter("reveal", lerpf(0.0, 1.3, smoothstep(0.0, 1.0, clampf((t - 0.9) / 1.4, 0.0, 1.0))))
	var sweep := lerpf(-0.1, 1.15, smoothstep(0.0, 1.0, clampf((t - 2.0) / 1.0, 0.0, 1.0)))
	var heat := 1.0 - smoothstep(0.0, 1.0, clampf((t - 3.0) / 1.8, 0.0, 1.0))
	studios_mat.set_shader_parameter("sweep", sweep)
	studios_mat.set_shader_parameter("heat", heat)
	splash_root.modulate.a = 1.0 - clampf((t - 5.2) / 0.7, 0.0, 1.0)


func _next_splash() -> void:
	splash_index += 1
	splash_t = 0.0
	sting_player.stop()
	splash_root.modulate.a = 1.0
	if logo_rect != null:
		logo_rect.visible = false
		studios_rect.visible = false
		splash_text.modulate.a = 0.0
	if splash_index > Texts.SPLASH_CARDS.size():
		splash_layer.visible = false
		phase = -1
		intro_box.visible = true


# ---------- Interface ----------

func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.92, 0.92, 0.85))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 1
	add_child(hud)
	hud_layer = hud

	status_label = _label(26)
	hud.add_child(status_label)
	status_label.position = Vector2(40, 30)

	shift_label = _label(26)
	hud.add_child(shift_label)
	shift_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 40)
	shift_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	shift_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# Row of crate icons: hollow = still missing, filled = delivered
	crate_row = HBoxContainer.new()
	hud.add_child(crate_row)
	crate_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 40)
	crate_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	crate_row.offset_top = 90.0
	crate_row.offset_bottom = 120.0
	crate_row.add_theme_constant_override("separation", 6)

	# Listening progress as a thin bar instead of a percentage text
	listen_bar = ProgressBar.new()
	hud.add_child(listen_bar)
	listen_bar.custom_minimum_size = Vector2(320, 10)
	listen_bar.show_percentage = false
	listen_bar.max_value = LISTEN_TIME
	listen_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 60)
	listen_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	listen_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.7, 0.25)
	listen_bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	listen_bar.add_theme_stylebox_override("background", bg)
	listen_bar.visible = false

	date_label = _label(26)
	hud.add_child(date_label)
	date_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 40)
	date_label.grow_vertical = Control.GROW_DIRECTION_BEGIN

	subtitle = _label(30)
	hud.add_child(subtitle)
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 90)
	subtitle.grow_horizontal = Control.GROW_DIRECTION_BOTH
	subtitle.grow_vertical = Control.GROW_DIRECTION_BEGIN
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	cover = ColorRect.new()
	cover.color = Color(0, 0, 0, 0.8)
	hud.add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.visible = false

	end_label = _label(34)
	hud.add_child(end_label)
	end_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	end_label.visible = false

	# Title screen: text and start prompt
	intro_box = VBoxContainer.new()
	hud.add_child(intro_box)
	intro_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	intro_box.offset_top = 60.0
	intro_box.offset_bottom = -60.0
	intro_box.add_theme_constant_override("separation", 24)
	var top_label := _label(34)
	top_label.text = Texts.INTRO_TOP
	top_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_box.add_child(top_label)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	intro_box.add_child(spacer)
	var bottom_label := _label(34)
	bottom_label.text = Texts.INTRO_BOTTOM
	bottom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_box.add_child(bottom_label)
	intro_prompt = bottom_label

	# VHS filter over everything
	var vhs_layer := CanvasLayer.new()
	vhs_layer.layer = 2
	add_child(vhs_layer)
	var screen_rect := ColorRect.new()
	vhs_layer.add_child(screen_rect)
	screen_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = Shaders.VHS
	vhs_mat = ShaderMaterial.new()
	vhs_mat.shader = shader
	screen_rect.material = vhs_mat
	_build_splash()


# ---------- Audio ----------

func _setup_audio() -> void:
	knock_player = AudioStreamPlayer3D.new()
	knock_player.position = Vector3(-2.9, 0.6, -1.0)
	knock_player.unit_size = 5.0
	knock_player.max_db = 9.0
	add_child(knock_player)

	hum_player = AudioStreamPlayer.new()
	hum_player.stream = Sound.hum()
	hum_player.volume_db = -10.0
	add_child(hum_player)
	hum_player.play()

	ratchet_player = AudioStreamPlayer.new()
	ratchet_player.stream = Sound.click_set()
	ratchet_player.volume_db = -15.0
	ratchet_player.max_polyphony = 4
	add_child(ratchet_player)

	clonk_player = AudioStreamPlayer.new()
	clonk_player.stream = Sound.clonk()
	clonk_player.volume_db = -6.0
	add_child(clonk_player)

	friction_player = AudioStreamPlayer.new()
	friction_player.stream = Sound.friction()
	friction_player.volume_db = -60.0
	add_child(friction_player)
	friction_player.play()

	hiss_player = AudioStreamPlayer.new()
	hiss_player.stream = Sound.hiss(0.25)
	hiss_player.volume_db = -60.0
	add_child(hiss_player)
	hiss_player.play()

	static_player = AudioStreamPlayer.new()
	static_player.stream = Sound.hiss(1.0)
	static_player.volume_db = -6.0
	add_child(static_player)

	footstep_player = AudioStreamPlayer.new()
	footstep_player.stream = Sound.clonk()
	footstep_player.volume_db = -12.0
	add_child(footstep_player)

	whirr_player = AudioStreamPlayer.new()
	whirr_player.stream = Sound.whirr()
	whirr_player.volume_db = -6.0
	add_child(whirr_player)

	clack_player = AudioStreamPlayer.new()
	clack_player.stream = Sound.clack()
	add_child(clack_player)

	steps_player = AudioStreamPlayer3D.new()
	steps_player.stream = Sound.steps()
	steps_player.position = Vector3(1.0, 3.8, -1.0)
	steps_player.unit_size = 4.0
	add_child(steps_player)

	sting_player = AudioStreamPlayer.new()
	sting_player.stream = Sound.logo_sting()
	sting_player.volume_db = -2.0
	add_child(sting_player)

	radio_player = AudioStreamPlayer3D.new()
	radio_player.position = Vector3(-1.9, 0.96, -2.5)
	radio_player.unit_size = 3.0
	add_child(radio_player)

	voice_player = AudioStreamPlayer3D.new()
	voice_player.position = Vector3(-2.8, 0.7, -1.0)
	voice_player.unit_size = 4.0
	voice_player.volume_db = -6.0
	add_child(voice_player)

	creak_player = AudioStreamPlayer.new()
	creak_player.stream = Sound.creak()
	creak_player.volume_db = -6.0
	add_child(creak_player)

	if AudioServer.get_bus_effect_count(0) == 0:
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.85
		reverb.wet = 0.3
		AudioServer.add_bus_effect(0, reverb)


# ---------- Input ----------

func _corridor_lamp(pos: Vector3, light_range: float = 5.0) -> void:
	_box(Vector3(0.5, 0.06, 0.2), pos, Color(1.0, 0.85, 0.55), null, true)
	var l := OmniLight3D.new()
	l.position = pos - Vector3(0, 0.4, 0)
	l.light_color = Color(1.0, 0.8, 0.55)
	l.light_energy = 0.9
	l.omni_range = light_range
	add_child(l)
	corridor_lights.append(l)


func _build_anteroom() -> void:
	# Anteroom (z 2.5 to 7.5) with terminal, corridor behind it (z 7.7 to 22)
	_shell(Vector3(6.4, 0.2, 5.2), Vector3(0, -0.1, 5.0), CONCRETE)
	_shell(Vector3(6.4, 0.2, 5.2), Vector3(0, 3.1, 5.0), CONCRETE)
	_shell(Vector3(0.2, 3.4, 5.2), Vector3(-3.1, 1.5, 5.0), CONCRETE)
	_shell(Vector3(0.2, 3.4, 5.2), Vector3(3.1, 1.5, 5.0), CONCRETE)
	_shell(Vector3(2.6, 3.4, 0.2), Vector3(-1.9, 1.5, 7.6), CONCRETE)
	_shell(Vector3(2.6, 3.4, 0.2), Vector3(1.9, 1.5, 7.6), CONCRETE)
	_shell(Vector3(1.2, 1.1, 0.2), Vector3(0, 2.85, 7.6), CONCRETE)
	_shell(Vector3(2.8, 0.2, 14.8), Vector3(0, -0.1, 15.0), CONCRETE)
	_shell(Vector3(2.8, 0.2, 14.8), Vector3(0, 3.0, 15.0), CONCRETE)
	_shell(Vector3(0.2, 3.1, 14.8), Vector3(-1.3, 1.45, 15.0), CONCRETE)
	_shell(Vector3(0.2, 3.1, 14.8), Vector3(1.3, 1.45, 15.0), CONCRETE)
	_shell(Vector3(2.8, 3.1, 0.2), Vector3(0, 1.45, 22.5), CONCRETE)

	# Door frames to the shaft chamber and the corridor
	for tz in [2.4, 7.6]:
		_box(Vector3(0.12, 2.3, 0.25), Vector3(-0.66, 1.15, tz), IRON)
		_box(Vector3(0.12, 2.3, 0.25), Vector3(0.66, 1.15, tz), IRON)
		_box(Vector3(1.44, 0.12, 0.25), Vector3(0, 2.34, tz), IRON)

	# Corridor: pipes, warning stripes, lamps, sign, door at the end
	for sx in [-0.95, 0.95]:
		var pipe_run := _cylinder(0.09, 14.8, Vector3(sx, 2.6, 15.0), RUST)
		pipe_run.rotation_degrees.x = 90.0
	for sx in [-1.19, 1.19]:
		_box(Vector3(0.02, 0.15, 14.4), Vector3(sx, 0.3, 15.0), Color(1, 1, 1), null, false, "warning")
	for lz in [10.0, 14.5, 19.0]:
		_corridor_lamp(Vector3(0, 2.85, lz), 4.5)
	var corridor_sign := Label3D.new()
	corridor_sign.text = "SEKTOR 41  >>>"
	corridor_sign.font_size = 48
	corridor_sign.pixel_size = 0.0022
	corridor_sign.modulate = Color(1.0, 0.8, 0.3)
	corridor_sign.rotation_degrees.y = 90.0
	corridor_sign.position = Vector3(-1.18, 1.8, 17.0)
	add_child(corridor_sign)
	_box(Vector3(1.0, 2.2, 0.05), Vector3(0, 1.1, 22.38), IRON)
	_box(Vector3(0.3, 0.3, 0.06), Vector3(0, 1.7, 22.35), AMBER, null, true)

	# Anteroom: lamp, lockers, notice board
	_corridor_lamp(Vector3(0, 2.95, 5.5), 3.5)
	for i in 4:
		if i == 1:
			_build_locker(Vector3(-2.7, 0.0, 3.0 + i * 0.6))
		else:
			_box(Vector3(0.6, 2.0, 0.55), Vector3(-2.7, 1.0, 3.0 + i * 0.6), Color(0.22, 0.3, 0.27))
	_box(Vector3(0.04, 0.7, 1.0), Vector3(-2.97, 1.7, 6.5), Color(0.45, 0.3, 0.15))
	var notice_board := Label3D.new()
	notice_board.text = "ANSCHLAG\nKEINE PAUSEN\nIN DER SCHICHT"
	notice_board.font_size = 30
	notice_board.pixel_size = 0.0014
	notice_board.modulate = Color(0.1, 0.08, 0.06)
	notice_board.outline_size = 0
	notice_board.rotation_degrees.y = 90.0
	notice_board.position = Vector3(-2.94, 1.7, 6.5)
	add_child(notice_board)

	# Terminal on the right wall
	_box(Vector3(0.9, 0.75, 1.5), Vector3(2.55, 0.375, 5.0), IRON)
	_box(Vector3(0.6, 0.56, 0.64), Vector3(2.68, 1.05, 5.0), Color(0.55, 0.52, 0.42))
	_box(Vector3(0.04, 0.5, 0.6), Vector3(2.385, 1.06, 5.0), Color(0.6, 0.57, 0.47))
	_box(Vector3(0.02, 0.4, 0.5), Vector3(2.365, 1.06, 5.0), Color(0.03, 0.1, 0.05), null, true)
	_box(Vector3(0.2, 0.03, 0.45), Vector3(2.2, 0.765, 5.0), Color(0.5, 0.47, 0.38))
	term_label = Label3D.new()
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Courier New", "Consolas", "DejaVu Sans Mono", "monospace"])
	term_label.font = mono
	term_label.text = "BEREIT_"
	term_label.font_size = 28
	term_label.pixel_size = 0.0008
	term_label.outline_size = 0
	term_label.modulate = Color(0.5, 1.6, 0.6)
	term_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	term_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	term_label.rotation_degrees.y = -90.0
	term_label.position = Vector3(2.35, 1.25, 4.79)
	add_child(term_label)


# ---------- Intro: corridor, anteroom, terminal ----------

func _intro_camera() -> void:
	var pos := Vector3(0, 1.5, -0.8)
	var yw := 0.0
	var pt := 0.0
	var bob := sin(t_anim * 7.0) * 0.025
	if phase == -1:
		pos = VCR_ORIGIN + Vector3(sin(t_anim * 0.3) * 0.04, 1.02, 1.4)
		pt = -0.14
	elif phase == -7:
		var f := smoothstep(0.0, 1.0, clampf((phase_t - 2.0) / 0.9, 0.0, 1.0))
		pos = VCR_ORIGIN + Vector3(0, lerpf(1.02, 1.1, f), lerpf(1.4, 0.8, f))
		pt = lerpf(-0.14, -0.02, f)
	elif phase == 7:
		var f := smoothstep(0.0, 1.0, clampf(phase_t / 1.4, 0.0, 1.0))
		pos = Vector3(0, lerpf(1.5, 2.2, f), lerpf(-0.8, -2.5, f))
		pt = lerpf(0.0, -0.12, f)
	elif phase == 5:
		var f := smoothstep(0.0, 1.0, clampf(phase_t / 0.8, 0.0, 1.0))
		pos = VCR_ORIGIN + Vector3(0, lerpf(1.1, 1.02, f), lerpf(0.8, 1.4, f))
		pt = lerpf(-0.02, -0.14, f)
	elif phase == 6:
		pos = VCR_ORIGIN + Vector3(0, 1.02, 1.4)
		pt = -0.14
	elif phase == 8:
		var f := smoothstep(0.0, 1.0, clampf((phase_t - 5.6) / 0.9, 0.0, 1.0))
		pos = VCR_ORIGIN + Vector3(0, lerpf(1.02, 1.1, f), lerpf(1.4, 0.8, f))
		pt = lerpf(-0.14, -0.02, f)
	elif phase == 9:
		# Walk from the desk through the door to your locker, then lean in to read the note
		var t := phase_t
		if t < 2.6:
			pos = Vector3(0, 1.5 + bob, lerpf(-0.8, 2.9, t / 2.6))
		elif t < 4.4:
			var f := smoothstep(0.0, 1.0, (t - 2.6) / 1.8)
			pos = Vector3(lerpf(0.0, -1.3, f), 1.5 + bob * (1.0 - f), lerpf(2.9, 3.6, f))
			yw = lerpf(0.0, PI / 2.0, f)
		else:
			var f := smoothstep(0.0, 1.0, clampf((t - 4.4) / 3.0, 0.0, 1.0))
			pos = Vector3(lerpf(-1.3, -1.45, f), 1.5, 3.6)
			yw = PI / 2.0
			pt = lerpf(0.0, 0.03, f)
	elif phase == -3:
		var f := clampf(phase_t / 7.0, 0.0, 1.0)
		pos = Vector3(0, 1.6 + bob, lerpf(21.0, 5.0, f))
		yw = sin(t_anim * 0.9) * 0.04
		pt = -0.03
	elif phase == -6:
		var f := smoothstep(0.0, 1.0, clampf(phase_t / 1.8, 0.0, 1.0))
		pos = Vector3(lerpf(0.0, 1.5, f), lerpf(1.6, 1.3, f), 5.0)
		yw = lerpf(0.0, -PI / 2.0, f)
		pt = lerpf(-0.03, -0.04, f)
	elif phase == -4:
		pos = Vector3(1.5, 1.3, 5.0)
		yw = -PI / 2.0
		pt = -0.04
	elif phase == -5:
		var f1 := smoothstep(0.0, 1.0, clampf(phase_t / 1.2, 0.0, 1.0))
		var f2 := clampf((phase_t - 1.2) / 2.6, 0.0, 1.0)
		if f2 <= 0.0:
			pos = Vector3(lerpf(1.5, 0.0, f1), lerpf(1.3, 1.6, f1), 5.0)
			yw = lerpf(-PI / 2.0, 0.0, f1)
			pt = lerpf(-0.04, -0.03, f1)
		else:
			pos = Vector3(0, lerpf(1.6, 1.5, f2) + bob * (1.0 - f2), lerpf(5.0, -0.8, f2))
			pt = lerpf(-0.03, 0.0, f2)
	camera.position = pos
	camera.basis = Basis.from_euler(Vector3(pt, yw, 0.0))


func _walk_steps(delta: float) -> void:
	footstep_timer -= delta
	if footstep_timer <= 0.0:
		footstep_player.pitch_scale = randf_range(0.8, 1.0)
		footstep_player.play()
		footstep_timer = 0.45


func _is_enter(k: InputEventKey) -> bool:
	return k.pressed and not k.echo and (k.physical_keycode == KEY_ENTER or k.physical_keycode == KEY_KP_ENTER)


func _terminal_page() -> String:
	return Texts.terminal(term_page, nickname)


func _show_terminal() -> void:
	var page_text := _terminal_page()
	var n := int(term_t * 70.0)
	var t := page_text.substr(0, n)
	if term_page == 0 and n >= page_text.length():
		t += nickname.to_upper() + ("_" if int(t_anim * 2.0) % 2 == 0 else " ")
	term_label.text = t


func _terminal_key(k: InputEventKey) -> void:
	if not k.pressed:
		return
	var is_full := term_t * 70.0 >= _terminal_page().length()
	if _is_enter(k):
		if not is_full:
			term_t = 9999.0
		else:
			if term_page == 0:
				nickname = nickname.strip_edges()
				Engine.set_meta("nickname", nickname)
			term_page += 1
			term_t = 0.0
			clack_player.play()
			if term_page >= 4:
				term_label.text = "ANGEMELDET.\nSCHICHT BEGINNT."
				phase = -5
				phase_t = 0.0
	elif term_page == 0 and is_full:
		if k.keycode == KEY_BACKSPACE:
			nickname = nickname.substr(0, nickname.length() - 1)
			ratchet_player.play()
		elif k.unicode >= 32 and k.unicode != 127 and nickname.length() < 14:
			nickname += char(k.unicode)
			ratchet_player.play()


# ---------- Nights and interlude ----------

func _start_night() -> void:
	quota = QUOTAS[night - 1]
	var all_anomalies := ["radio", "thermos", "timecard", "mirror"]
	all_anomalies.shuffle()
	anomalies = all_anomalies.slice(0, [1, 2, 4][night - 1])  # Night 1: one, night 2: two, night 3: all
	finished = false
	shift_time = 0.0
	winch = 0.0
	pressure = 100.0
	crates = 0
	locked = false
	knock_remaining = 0.0
	listened = 0.0
	next_knock_in = 12.0
	ignored_count = 0
	heard_night = 0
	knock_count = 0
	repeat_count = 0
	message = ""
	message_time = 0.0
	clock_offset = 0
	radio_played = false
	afterword_shown = false
	impulse = 0.0
	steps_timer = 20.0
	pipe_walk = 0.0
	crate_y = -6.0
	crate.position.y = -6.0
	figure.visible = false
	card_node.visible = _has_anomaly("timecard")
	card_date.text = "%02d.10" % (13 + night)
	idle_time = 0.0
	window_shown = false
	window_figure.visible = false
	tape_label.text = "SCHACHT 9\n%d.10.1987" % (13 + night)
	night_snapshot = {"heard": heard_total, "log": knock_log_all.size()}
	items_letter.visible = false
	items_shoe.visible = false
	knock_log.clear()
	knock_pattern = []
	_clear_slip()
	_build_crate_icons()


func _next_night() -> void:
	previous_heard = heard_night
	night += 1
	_start_night()
	cover.visible = false
	cover.color = Color(0, 0, 0, 0.8)
	end_label.visible = false
	phase = 0
	phase_t = 0.0
	impulse = 1.0
	_save_game()


func _restart_night() -> void:
	# From the pause menu: start the current night again
	heard_total = night_snapshot["heard"]
	knock_log_all.resize(night_snapshot["log"])
	_start_night()
	phase = 0
	phase_t = 0.0


func _to_title() -> void:
	Engine.set_meta("skip_splash", true)
	get_tree().reload_current_scene()


func _begin_tape_insert() -> void:
	intro_box.visible = false
	tape_label.text = "SCHACHT 9\n%d.10.1987" % (13 + night)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	phase = -7
	phase_t = 0.0
	clack_player.play()


func _start_final_eject() -> void:
	# The ending depends on how much you listened and whether you pulled up the last crate
	var total := heard_total + ignored_total
	var ratio := float(heard_total) / maxf(float(total), 1.0)
	ending_kind = (1 if ratio >= 0.5 else 0) + (1 if pulled_basket else 0)
	tape2_label.text = nickname.to_upper() if nickname != "" else "DU"
	phase = 5
	phase_t = 0.0
	cover.visible = false
	end_label.visible = false
	_clear_slip()
	impulse = 1.0


func _murmur(clarity: float, duration: float, muffled: bool, seed_value: int) -> AudioStream:
	var key := "%s_%s_%s_%s" % [clarity, duration, muffled, seed_value]
	if not murmur_cache.has(key):
		murmur_cache[key] = Sound.murmur(clarity, duration, muffled, seed_value)
	return murmur_cache[key]


func _has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func _saved_night() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return 1
	return cfg.get_value("run", "night", 1)


func _save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "night", night)
	cfg.set_value("run", "nickname", nickname)
	cfg.set_value("run", "heard_total", heard_total)
	cfg.set_value("run", "ignored_total", ignored_total)
	cfg.set_value("run", "quotas_met", quotas_met)
	cfg.set_value("run", "crates_total", crates_total)
	cfg.set_value("run", "previous_heard", previous_heard)
	cfg.set_value("run", "night_ok", night_ok)
	cfg.set_value("run", "knock_log_all", knock_log_all)
	cfg.save(SAVE_PATH)


func _load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	night = cfg.get_value("run", "night", 1)
	nickname = cfg.get_value("run", "nickname", "")
	heard_total = cfg.get_value("run", "heard_total", 0)
	ignored_total = cfg.get_value("run", "ignored_total", 0)
	quotas_met = cfg.get_value("run", "quotas_met", 0)
	crates_total = cfg.get_value("run", "crates_total", 0)
	previous_heard = cfg.get_value("run", "previous_heard", 0)
	night_ok = cfg.get_value("run", "night_ok", [])
	knock_log_all = cfg.get_value("run", "knock_log_all", [])
	Engine.set_meta("nickname", nickname)


func _delete_save() -> void:
	if _has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _start_interlude() -> void:
	# After the result: walk to your locker, open it, read the note
	_clear_slip()
	cover.visible = false
	end_label.visible = false
	phase = 9
	phase_t = 0.0
	seq_t = 0.0
	seq_text = _with_name(Texts.note(night, heard_night, crates >= quota))
	locker_note.text = ""
	locker_key.visible = night == 1
	locker_photo.visible = night == 2
	footstep_timer = 0.0


func _icon_style(fill: Color, border: Color, round_corners: bool, size: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(3)
	if round_corners:
		sb.set_corner_radius_all(int(size / 2.0))
	return sb


func _icon(pos: Vector2, size: float, fill: Color, border: Color, round_corners: bool) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = Vector2(size, size)
	p.pivot_offset = Vector2(size / 2.0, size / 2.0)
	p.add_theme_stylebox_override("panel", _icon_style(fill, border, round_corners, size))
	p.scale = Vector2.ZERO
	return p


func _ink(text: String, size: int, pos: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.15, 0.12, 0.1))
	l.position = pos
	return l


func _build_crate_icons() -> void:
	for c in crate_row.get_children():
		crate_row.remove_child(c)
		c.queue_free()
	for i in quota:
		_add_crate_icon()
	crates_shown = -1


func _add_crate_icon() -> void:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(24, 24)
	p.add_theme_stylebox_override("panel", _icon_style(Color(0, 0, 0, 0.25), Color(0.9, 0.85, 0.7), false, 24.0))
	crate_row.add_child(p)


func _update_crate_icons() -> void:
	if crates_shown == crates:
		return
	crates_shown = crates
	while crate_row.get_child_count() < crates:
		_add_crate_icon()
	var i := 0
	for c in crate_row.get_children():
		var filled := i < crates
		(c as Panel).add_theme_stylebox_override("panel", _icon_style(
			Color(0.55, 0.32, 0.15) if filled else Color(0, 0, 0, 0.25),
			Color(0.1, 0.07, 0.05) if filled else Color(0.9, 0.85, 0.7), false, 24.0))
		i += 1


func _clear_slip() -> void:
	if slip != null:
		slip.queue_free()
		slip = null
	slip_items.clear()
	stamp = null
	slip_ready = false
	stamp_started = false


# The result as an animated shift slip: icons pop in one by one, then a stamp slams down
func _build_slip() -> void:
	_clear_slip()
	slip = Control.new()
	hud_layer.add_child(slip)
	slip.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	slip_idx = 0
	var paper := ColorRect.new()
	paper.color = Color(0.86, 0.82, 0.7)
	paper.position = Vector2(-280, -310)
	paper.size = Vector2(560, 620)
	slip.add_child(paper)
	slip.add_child(_ink("SCHICHTZETTEL", 34, Vector2(-250, -290)))
	var ink := Color(0.1, 0.07, 0.05)
	var t := 0.5
	if night < 3:
		slip.add_child(_ink("NACHT %d" % night, 24, Vector2(-250, -245)))
		slip.add_child(_ink("KISTEN", 22, Vector2(-250, -195)))
		for i in maxi(quota, crates):
			var filled := i < crates
			var ic := _icon(Vector2(-250 + (i % 12) * 40, -160 + floori(i / 12.0) * 40), 30.0,
				Color(0.55, 0.32, 0.15) if filled else Color(0, 0, 0, 0), ink if filled else Color(0.4, 0.35, 0.3), false)
			slip.add_child(ic)
			slip_items.append([ic, t])
			t += 0.12
		slip.add_child(_ink("KLOPFEN", 22, Vector2(-250, -70)))
		for i in knock_log.size():
			var answered: bool = knock_log[i]
			var ic := _icon(Vector2(-250 + (i % 14) * 34, -35 + floori(i / 14.0) * 34), 26.0,
				Color(0.9, 0.6, 0.15) if answered else Color(0, 0, 0, 0), ink if answered else Color(0.7, 0.1, 0.1), true)
			slip.add_child(ic)
			slip_items.append([ic, t])
			t += 0.12
		t += 0.5
		stamp_t = t
		var ok := crates >= quota
		stamp = Panel.new()
		stamp.size = Vector2(360, 90)
		stamp.position = Vector2(-180, 150)
		stamp.pivot_offset = Vector2(180, 45)
		stamp.rotation = -0.2
		var col := Color(0.1, 0.45, 0.15) if ok else Color(0.7, 0.1, 0.1)
		stamp.add_theme_stylebox_override("panel", _icon_style(Color(0, 0, 0, 0), col, false, 90.0))
		var word := Label.new()
		word.text = "ERFÜLLT" if ok else "VERFEHLT"
		word.size = Vector2(360, 90)
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		word.add_theme_font_size_override("font_size", 60)
		word.add_theme_color_override("font_color", col)
		stamp.add_child(word)
		stamp.modulate.a = 0.0
		slip.add_child(stamp)
		slip_end = stamp_t + 1.0
	else:
		slip.add_child(_ink("NACHT 3 VON 3", 24, Vector2(-250, -245)))
		slip.add_child(_ink("NÄCHTE", 22, Vector2(-250, -195)))
		for i in night_ok.size():
			var ok: bool = night_ok[i]
			var ic := _icon(Vector2(-250 + i * 90, -160), 70.0,
				Color(0.1, 0.45, 0.15) if ok else Color(0.7, 0.1, 0.1), ink, false)
			var num := _ink(str(i + 1), 36, Vector2(26, 14))
			ic.add_child(num)
			slip.add_child(ic)
			slip_items.append([ic, t])
			t += 0.35
		slip.add_child(_ink("KLOPFEN", 22, Vector2(-250, -60)))
		for i in knock_log_all.size():
			var answered: bool = knock_log_all[i]
			var ic := _icon(Vector2(-250 + (i % 18) * 28, -25 + floori(i / 18.0) * 28), 22.0,
				Color(0.9, 0.6, 0.15) if answered else Color(0, 0, 0, 0), ink if answered else Color(0.7, 0.1, 0.1), true)
			slip.add_child(ic)
			slip_items.append([ic, t])
			t += 0.07
		slip_end = t + 0.5


func _update_slip() -> void:
	if slip == null:
		return
	while slip_idx < slip_items.size() and phase_t >= slip_items[slip_idx][1]:
		ratchet_player.play()
		slip_idx += 1
	for it in slip_items:
		var k := clampf((phase_t - it[1]) / 0.18, 0.0, 1.0)
		(it[0] as Control).scale = Vector2(k, k)
	if stamp != null:
		var k2 := clampf((phase_t - stamp_t) / 0.22, 0.0, 1.0)
		stamp.scale = Vector2.ONE * lerpf(3.0, 1.0, k2 * k2)
		stamp.modulate.a = k2
		if k2 > 0.0 and not stamp_started:
			stamp_started = true
			clonk_player.play()
	if phase_t >= slip_end:
		slip_ready = true


func _build_vcr_corner() -> void:
	# Table with TV and VCR, far away from the chamber
	var o := VCR_ORIGIN
	var dark := Color(0.02, 0.02, 0.02)
	_shell(Vector3(6.0, 0.2, 6.0), o + Vector3(0, -0.1, 0), CONCRETE)
	_shell(Vector3(6.0, 3.0, 0.2), o + Vector3(0, 1.5, -1.2), CONCRETE)
	_box(Vector3(2.0, 0.06, 0.9), o + Vector3(0, 0.77, 0), Color(1, 1, 1), null, false, "wood")
	for lx in [-0.9, 0.9]:
		for lz in [-0.35, 0.35]:
			_box(Vector3(0.06, 0.74, 0.06), o + Vector3(lx, 0.37, lz), IRON)
	# TV
	_box(Vector3(0.7, 0.55, 0.5), o + Vector3(0, 1.1, -0.25), Color(0.2, 0.18, 0.15))
	tv_screen = _box(Vector3(0.5, 0.4, 0.02), o + Vector3(0, 1.1, 0.01), Color(0.05, 0.07, 0.06), null, true)
	# VCR with tape slot (hinged flap), buttons and display
	_box(Vector3(0.52, 0.13, 0.34), o + Vector3(0, 0.865, 0.2), Color(0.14, 0.14, 0.15))
	_box(Vector3(0.44, 0.05, 0.02), o + Vector3(0, SLOT_Y, 0.372), dark)
	vcr_flap = Node3D.new()
	vcr_flap.position = o + Vector3(0, SLOT_Y + 0.025, 0.383)
	add_child(vcr_flap)
	_box(Vector3(0.44, 0.045, 0.012), Vector3(0, -0.0225, 0), Color(0.09, 0.09, 0.1), vcr_flap)
	_box(Vector3(0.14, 0.03, 0.01), o + Vector3(0.15, 0.835, 0.372), dark)
	for i in 4:
		_box(Vector3(0.04, 0.015, 0.01), o + Vector3(-0.2 + i * 0.06, 0.835, 0.372), Color(0.3, 0.3, 0.3))
	vcr_display = Label3D.new()
	vcr_display.text = "--:--"
	vcr_display.font_size = 24
	vcr_display.pixel_size = 0.0008
	vcr_display.outline_size = 0
	vcr_display.modulate = Color(1.6, 1.0, 0.3)
	vcr_display.position = o + Vector3(0.15, 0.835, 0.38)
	add_child(vcr_display)
	# Light
	var lamp := OmniLight3D.new()
	lamp.position = o + Vector3(0.7, 1.8, 1.0)
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 1.0
	lamp.omni_range = 5.0
	add_child(lamp)
	tv_light = OmniLight3D.new()
	tv_light.position = o + Vector3(0, 1.1, 0.5)
	tv_light.light_color = Color(0.6, 0.8, 0.9)
	tv_light.light_energy = 0.0
	tv_light.omni_range = 2.2
	add_child(tv_light)
	# Tapes: the one that is inserted, and a second one for one of the endings
	var first := _build_tape("SCHACHT 9\n14.10.1987")
	tape = first[0]
	tape_label = first[1]
	var second := _build_tape("")
	tape2 = second[0]
	tape2_label = second[1]
	tape2.position = o + Vector3(0.55, 0.8125, 0.12)
	tape2.rotation_degrees.y = 25.0
	tape2.visible = false
	# Silhouette that stands in the TV screen in one ending
	tv_figure = Node3D.new()
	tv_figure.position = o + Vector3(0, 1.02, 0.03)
	add_child(tv_figure)
	_capsule(0.035, 0.22, Vector3.ZERO, dark, tv_figure)
	_ball(0.032, Vector3(0, 0.14, 0), dark, tv_figure)
	tv_figure.visible = false


func _build_tape(text: String) -> Array:
	var t := Node3D.new()
	add_child(t)
	_box(Vector3(0.19, 0.025, 0.105), Vector3.ZERO, Color(0.05, 0.05, 0.06), t)
	_box(Vector3(0.13, 0.003, 0.07), Vector3(0, 0.0135, 0.005), Color(0.85, 0.82, 0.7), t)
	_box(Vector3(0.05, 0.003, 0.025), Vector3(0, 0.0135, -0.035), Color(0.1, 0.1, 0.12), t)
	var label := Label3D.new()
	label.text = text
	label.font_size = 28
	label.pixel_size = 0.0007
	label.outline_size = 0
	label.modulate = Color(0.1, 0.08, 0.06)
	label.rotation_degrees.x = -90.0
	label.position = Vector3(0, 0.016, 0.005)
	t.add_child(label)
	return [t, label]


# Tape poses relative to the VCR origin: [position, rotation_x, flap_degrees]
func _tape_insert_pose(t: float) -> Array:
	var pos := Vector3(0, 0.95, 0.85)
	var rot := -12.0
	var flap := 0.0
	if t < 0.6:
		# lined up with the slot
		var f := smoothstep(0.0, 1.0, t / 0.6)
		pos = Vector3(0, lerpf(0.95, SLOT_Y, f), lerpf(0.85, 0.55, f))
		rot = lerpf(-12.0, 0.0, f)
	elif t < 1.2:
		# pushed towards the slot, the flap opens just before contact
		var f := smoothstep(0.0, 1.0, (t - 0.6) / 0.6)
		pos = Vector3(0, SLOT_Y, lerpf(0.55, 0.40, f))
		rot = 0.0
		flap = -70.0 * clampf((t - 0.75) / 0.2, 0.0, 1.0)
	elif t < 1.7:
		# pushed in until a little sticks out
		var f := smoothstep(0.0, 1.0, (t - 1.2) / 0.5)
		pos = Vector3(0, SLOT_Y, lerpf(0.40, 0.3475, f))
		rot = 0.0
		flap = -70.0
	elif t < 2.4:
		# the drive grabs it and pulls it in
		var f := smoothstep(0.0, 1.0, (t - 1.7) / 0.7)
		pos = Vector3(0, SLOT_Y, lerpf(0.3475, 0.22, f))
		rot = 0.0
		flap = -70.0
	else:
		pos = Vector3(0, SLOT_Y, 0.22)
		rot = 0.0
		flap = -70.0 * (1.0 - clampf((t - 2.4) / 0.2, 0.0, 1.0))
	return [pos, rot, flap]


func _tape_eject_pose(t: float) -> Array:
	var pos := Vector3(0, SLOT_Y, 0.22)
	var flap := 0.0
	if t < 0.3:
		flap = -70.0 * t / 0.3
	elif t < 1.0:
		var f := smoothstep(0.0, 1.0, (t - 0.3) / 0.7)
		pos.z = lerpf(0.22, 0.50, f)
		flap = -70.0
	elif t < 1.3:
		pos.z = 0.50
		flap = -70.0 * (1.0 - (t - 1.0) / 0.3)
	else:
		pos.z = 0.50
	return [pos, 0.0, flap]


func _animate_vcr() -> void:
	var o := VCR_ORIGIN
	var tv_on := 0.0
	var display_text := ""
	var pose: Array = [Vector3(0, 0.95, 0.85), -12.0, 0.0]
	var tape_scale := 1.0
	var tape_visible := false
	var sx := 1.0
	var sy := 1.0
	var hand := Vector3(0.05, 1.1, 1.1)  # where the tape is held up towards the camera
	if phase == -1:
		tape_visible = true
		pose[0] += Vector3(0, sin(t_anim * 1.6) * 0.012, 0)
		tv_on = 0.5
		display_text = "--:--"
	elif phase == -7:
		tape_visible = true
		pose = _tape_insert_pose(phase_t)
		tv_on = 0.5 if phase_t < 1.9 else 1.0
		display_text = "--:--" if phase_t < 1.7 else ("LOAD" if phase_t < 2.2 else "PLAY")
	elif phase == 5:
		var t := phase_t
		tape_visible = t < 2.7
		pose = _tape_eject_pose(t)
		display_text = "PLAY" if t < 0.2 else "EJECT"
		if t >= 1.3:
			var f := smoothstep(0.0, 1.0, clampf((t - 1.3) / 1.1, 0.0, 1.0))
			pose = [Vector3(0, SLOT_Y, 0.5).lerp(hand, f), lerpf(0.0, -35.0, f), 0.0]
			tape_scale = lerpf(1.0, 1.5, f)
		tv_on = 1.0
		if ending_kind != 0:
			# the TV switches off: first a line, then a dot
			sy = 1.0 - smoothstep(0.0, 1.0, clampf((t - 1.6) / 0.5, 0.0, 1.0))
			sx = 1.0 - smoothstep(0.0, 1.0, clampf((t - 2.1) / 0.3, 0.0, 1.0))
			if t >= 2.5:
				tv_on = 0.0
		else:
			tv_on = 0.35
		if t >= 2.9:
			display_text = ""
	elif phase == 6:
		if ending_kind == 2:
			display_text = "REC" if int(t_anim * 1.5) % 2 == 0 else ""
		elif ending_kind == 0:
			tv_on = 0.35
			display_text = "--:--"
	elif phase == 8:
		var t := phase_t
		tape_visible = true
		tv_on = 0.5
		if t < 1.3:
			pose = _tape_eject_pose(t)
			display_text = "EJECT"
		elif t < 2.1:
			var f := smoothstep(0.0, 1.0, (t - 1.3) / 0.8)
			pose = [Vector3(0, SLOT_Y, 0.5).lerp(hand, f), lerpf(0.0, -35.0, f), 0.0]
			tape_scale = lerpf(1.0, 1.5, f)
		elif t < 2.7:
			pose = [hand + Vector3(sin(t * 5.0) * 0.01, 0, 0), -35.0 + sin(t * 6.0) * 4.0, 0.0]
			tape_scale = 1.5
		elif t < 3.4:
			var f := smoothstep(0.0, 1.0, (t - 2.7) / 0.7)
			pose = [hand.lerp(Vector3(0, 0.95, 0.85), f), lerpf(-35.0, -12.0, f), 0.0]
			tape_scale = lerpf(1.5, 1.0, f)
		else:
			var ti := t - 3.4
			pose = _tape_insert_pose(ti)
			tv_on = 0.5 if ti < 1.9 else 1.0
			display_text = "--:--" if ti < 1.7 else ("LOAD" if ti < 2.2 else "PLAY")
	tape.visible = tape_visible
	tape.position = o + (pose[0] as Vector3)
	tape.rotation_degrees.x = pose[1]
	tape.scale = Vector3(tape_scale, tape_scale, tape_scale)
	vcr_flap.rotation_degrees.x = pose[2]
	vcr_display.text = display_text
	tv_screen.visible = tv_on > 0.0
	tv_screen.scale = Vector3(maxf(sx, 0.02), maxf(sy, 0.02), 1.0)
	var g := randf_range(0.2, 0.55) * tv_on
	(tv_screen.material_override as ShaderMaterial).set_shader_parameter("tint", Color(g, g, g * 1.05))
	tv_light.light_energy = tv_on * 0.8
	tape2.visible = phase == 6 and ending_kind == 2
	tv_figure.visible = ending_kind == 0 and (phase == 6 or (phase == 5 and phase_t > 2.4))


func _input(event: InputEvent) -> void:
	# Splash screens: any key or click skips to the next one
	if phase == -10:
		var pressed := false
		if event is InputEventKey:
			pressed = (event as InputEventKey).pressed and not (event as InputEventKey).echo
		elif event is InputEventMouseButton:
			pressed = (event as InputEventMouseButton).pressed
		if pressed:
			_next_splash()
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and phase >= 0:
		var m := event as InputEventMouseMotion
		yaw = clampf(yaw - m.relative.x * pause_menu.sensitivity, -1.5, 1.5)
		pitch = clampf(pitch - m.relative.y * pause_menu.sensitivity, -0.6, 0.45)
	elif event is InputEventMouseButton and phase >= 0:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey:
		var k := event as InputEventKey
		if phase == -4:
			_terminal_key(k)
		elif phase == -1 and k.pressed and not k.echo and (_is_enter(k) or (k.physical_keycode == KEY_C and _has_save())):
			if k.physical_keycode == KEY_C:
				_load_game()
				skip_corridor = true
			_begin_tape_insert()
		elif _is_enter(k) and phase == 3 and night < 3 and slip_ready:
			_start_interlude()
		elif _is_enter(k) and phase == 3 and night == 3 and afterword_shown:
			_start_final_eject()
		elif _is_enter(k) and phase == 9:
			if seq_t * 24.0 < seq_text.length():
				seq_t = seq_text.length() / 24.0 + 0.01
			else:
				phase = 8
				phase_t = 0.0
		elif k.pressed and k.physical_keycode == KEY_R and phase == 6:
			Engine.set_meta("restart", true)
			get_tree().reload_current_scene()


# ---------- Game logic ----------

func _process(delta: float) -> void:
	t_anim += delta
	pause_menu.enabled = phase != -10
	pause_menu.can_restart = phase == 0 and not finished
	if phase == -10:
		_splash_step(delta)
		return
	if phase < 0:
		_intro_step(delta)
	elif not finished:
		_game_step(delta)
	else:
		_outro(delta)
	_animate(delta)
	_update_hud()


func _intro_step(delta: float) -> void:
	phase_t += delta
	if phase == -7:
		# Tape is inserted: it is lined up, pushed in until the drive grabs it and pulls it in
		var t0 := phase_t - delta
		if t0 < 0.95 and phase_t >= 0.95:
			ratchet_player.play()
		if t0 < 1.7 and phase_t >= 1.7:
			clonk_player.play()
			whirr_player.play()
		if t0 < 2.4 and phase_t >= 2.4:
			clack_player.play()
		if phase_t >= 3.0:
			phase = -2
			phase_t = 0.0
			cover.color = Color(0, 0, 0, 1)
			cover.visible = true
			end_label.text = "PLAY >"
			end_label.visible = true
	elif phase == -2:
		if phase_t >= 1.8:
			cover.visible = false
			cover.color = Color(0, 0, 0, 0.8)
			end_label.visible = false
			if skip_corridor:
				skip_corridor = false
				_start_night()
				phase = 0
			else:
				phase = -3
			phase_t = 0.0
	elif phase == -3:
		_walk_steps(delta)
		if phase_t >= 7.0:
			phase = -6
			phase_t = 0.0
	elif phase == -6:
		if phase_t >= 1.8:
			phase = -4
			phase_t = 0.0
			term_page = 0
			term_t = 0.0
	elif phase == -4:
		term_t += delta
		_show_terminal()
	elif phase == -5:
		if phase_t > 1.2:
			_walk_steps(delta)
		if phase_t >= 3.8:
			phase = 0
			phase_t = 0.0


func _game_step(delta: float) -> void:
	shift_time += delta
	message_time = maxf(message_time - delta, 0.0)
	listening = Input.is_physical_key_pressed(KEY_Q)
	# Q: you walk to the pipe (0.8 s there, 0.8 s back). Listening progress already counts while walking.
	pipe_walk = move_toward(pipe_walk, 1.0 if listening else 0.0, delta / 0.8)
	cranking = false
	pumping = false

	pressure -= (PRESSURE_DRAIN_LISTENING if listening else PRESSURE_DRAIN_NORMAL) * delta
	if not listening:
		listened = 0.0
	if not listening and pipe_walk <= 0.0:
		if Input.is_physical_key_pressed(KEY_F):
			pumping = true
			pressure = minf(pressure + PUMP_RATE * delta, 100.0)
		elif Input.is_physical_key_pressed(KEY_SPACE) and not locked and pressure >= 25.0:
			cranking = true
			winch += delta
			if winch >= CRATE_TIME:
				winch = 0.0
				crates += 1
				clack_player.play()
	if pressure <= 0.0:
		pressure = 0.0
		locked = true
	elif locked and pressure >= 40.0:
		locked = false

	next_knock_in -= delta
	if next_knock_in <= 0.0 and knock_remaining <= 0.0:
		_knock()

	if knock_remaining > 0.0:
		knock_remaining -= delta
		# The knocking repeats twice, quieter
		if repeat_count < 2 and knock_remaining <= ANSWER_WINDOW - 3.0 * (repeat_count + 1.0):
			repeat_count += 1
			knock_player.volume_db -= 3.0
			knock_player.play()
			knock_t0 = t_anim
		if listening:
			listened += delta
		if listened >= LISTEN_TIME:
			_hear_message()
		elif knock_remaining <= 0.0:
			ignored_count += 1
			knock_log.append(false)
			knock_log_all.append(false)

	# Footsteps above the ceiling, more frequent the more was ignored
	steps_timer -= delta
	if steps_timer <= 0.0 and shift_time > 20.0 and knock_remaining <= 0.0:
		steps_player.play()
		steps_timer = randf_range(14.0, 26.0) / (1.0 + ignored_count * 0.25)

	# Anomaly: the radio reports an accident, dated next week
	if _has_anomaly("radio") and not radio_played and shift_time >= 70.0 and message_time <= 0.0:
		radio_played = true
		radio_player.stream = _murmur(0.2 + 0.25 * (night - 1), 6.0, false, 11 + night)
		radio_player.play()
		message = "Radio: ... Grubenunglück in Sektor 14 ... am 21. Oktober ..."
		message_time = 8.0
		impulse = 0.6

	# A muffled voice comes through the pipe while you listen to a knock
	if listening and knock_remaining > 0.0 and pipe_walk > 0.6:
		if not voice_player.playing:
			voice_player.stream = _murmur(0.35 + 0.15 * (night - 1), 4.0, true, 31 + night)
			voice_player.play()
	elif voice_player.playing:
		voice_player.stop()

	if cranking or pumping:
		idle_time = 0.0
	else:
		idle_time += delta

	if shift_time >= SHIFT_DURATION:
		_end_shift()


func _knock() -> void:
	var f := shift_time / SHIFT_DURATION
	knock_pattern = RHYTHMS.pick_random()
	knock_player.stream = Sound.knock_tone(knock_pattern)
	knock_t0 = t_anim
	knock_player.volume_db = lerpf(6.0, -4.0, f) - (night - 1) * 2.0  # gets quieter over time and over the nights
	repeat_count = 0
	knock_player.play()
	knock_remaining = ANSWER_WINDOW
	listened = 0.0
	knock_count += 1
	figure.visible = true
	next_knock_in = randf_range(lerpf(18.0, 12.0, f), lerpf(30.0, 20.0, f))


func _with_name(t: String) -> String:
	if nickname == "":
		return t.replace(", {n}", "").replace("{n}, ", "").replace("{n}", "du")
	return t.replace("{n}", nickname)


func _hear_message() -> void:
	message = _with_name(Texts.message_line(night, heard_night, previous_heard))
	message_time = 7.0
	heard_total += 1
	heard_night += 1
	knock_log.append(true)
	knock_log_all.append(true)
	knock_remaining = 0.0
	listened = 0.0
	clock_offset -= randi_range(180, 600)  # the clock jumps back
	impulse = 1.0


func _end_shift() -> void:
	finished = true
	cranking = false
	pumping = false
	listening = false
	end_seconds = 22 * 3600 + 40 * 60 + int(shift_time) + clock_offset
	ignored_total += ignored_count
	crates_total += crates
	if crates >= quota:
		quotas_met += 1
	# While rewinding you hear what you ignored
	unheard.clear()
	for i in ignored_count:
		var idx := heard_night + i
		if idx < Texts.count_for(night):
			unheard.append(_with_name(Texts.message_line(night, idx, previous_heard)))
	rewind_duration = 4.5 + 1.8 * unheard.size()
	night_ok.append(crates >= quota)
	decision_pull = 0.0
	decision_done = false
	decision_t = 0.0
	pulled_basket = false
	phase = 7
	phase_t = 0.0
	rewind_idx = -1
	message_time = 0.0
	_prepare_basket()


func _prepare_basket() -> void:
	# What is in the last crate depends on how much was ignored
	var value := ignored_count if night < 3 else ignored_total
	var t_shoe := 4 if night < 3 else 8
	var t_letter := 2 if night < 3 else 3
	items_letter.visible = value >= t_letter
	items_shoe.visible = value >= t_shoe
	crate_y = -6.0
	winch = 0.0
	basket_tick = 0.0


func _begin_rewind() -> void:
	phase = 1
	phase_t = 0.0
	rewind_idx = -1
	impulse = 0.8


# Night 3: the crate hangs just below the window. Pull it up (hold SPACE) or let it hang.
func _decision_step(delta: float) -> void:
	cranking = false
	if not decision_done:
		if phase_t > 2.0 and Input.is_physical_key_pressed(KEY_SPACE):
			cranking = true
			decision_pull = minf(decision_pull + delta / 3.0, 1.0)
		if decision_pull >= 1.0:
			decision_done = true
			pulled_basket = true
			decision_t = 0.0
			clack_player.play()
		elif phase_t > 14.0:
			decision_done = true
			pulled_basket = false
			decision_t = 0.0
	else:
		decision_t += delta
		if decision_t >= (4.5 if pulled_basket else 3.0):
			_begin_rewind()


func _outro(delta: float) -> void:
	phase_t += delta
	if phase == 7:
		if night == 3:
			_decision_step(delta)
		else:
			# The last crate is pulled up to the window and the camera leans over the sill
			basket_tick -= delta
			if phase_t < 2.6 and basket_tick <= 0.0:
				ratchet_player.play()
				basket_tick = 0.22
			if phase_t >= 6.0:
				_begin_rewind()
	elif phase == 1:
		var idx := floori((phase_t - 1.0) / 1.8)
		if idx != rewind_idx:
			rewind_idx = idx
			if idx >= 0 and idx < unheard.size():
				knock_pattern = RHYTHMS[idx % RHYTHMS.size()]
				knock_t0 = t_anim
				knock_player.stream = Sound.knock_tone(knock_pattern)
				knock_player.volume_db = -4.0
				knock_player.play()
		winch = (1.0 - fposmod(phase_t * 0.7, 1.0)) * CRATE_TIME
		if phase_t >= rewind_duration:
			phase = 2
			phase_t = 0.0
			static_player.play()
	elif phase == 2:
		if phase_t >= 1.6:
			phase = 3
			phase_t = 0.0
			static_player.stop()
			clack_player.play()
			cover.visible = true
			end_label.visible = false
			_build_slip()
	elif phase == 3:
		_update_slip()
		if night == 3 and not afterword_shown and phase_t >= slip_end + 2.5:
			afterword_shown = true
	elif phase == 9:
		# Locker scene: footsteps while walking, the door creaks open, the note is typed out
		var t0 := phase_t - delta
		if phase_t < 4.4:
			_walk_steps(delta)
		if t0 < 4.4 and phase_t >= 4.4:
			creak_player.play()
		if phase_t >= 5.6:
			seq_t += delta
			locker_note.text = seq_text.substr(0, int(seq_t * 24.0))
			if seq_t * 24.0 >= seq_text.length() + 24.0 * 9.0:
				phase = 8
				phase_t = 0.0
	elif phase == 8:
		# Tape change: eject, hold it up, swap the label, insert the next night
		var t0 := phase_t - delta
		if t0 < 0.3 and phase_t >= 0.3:
			clonk_player.play()
		if t0 < 2.1 and phase_t >= 2.1:
			tape_label.text = "SCHACHT 9\n%d.10.1987" % (14 + night)
			ratchet_player.play()
		if t0 < 4.3 and phase_t >= 4.3:
			ratchet_player.play()
		if t0 < 5.1 and phase_t >= 5.1:
			clonk_player.play()
			whirr_player.play()
		if t0 < 5.8 and phase_t >= 5.8:
			clack_player.play()
		if phase_t >= TAPE_CHANGE_DURATION:
			_next_night()
	elif phase == 5:
		# Tape is ejected and taken out, depending on the ending the TV switches off
		var t0 := phase_t - delta
		if t0 < 0.3 and phase_t >= 0.3:
			clonk_player.play()
		if t0 < 1.4 and phase_t >= 1.4:
			ratchet_player.play()
		if phase_t >= 4.4:
			phase = 6
			phase_t = 0.0
			end_label.text = "ENDE DER AUFNAHME\n\n[R]  Neustart"
			end_label.visible = true
			_delete_save()


# ---------- Presentation ----------

func _animate(delta: float) -> void:
	# Camera: mouse look, while listening it swings to the pipe on the left
	if phase != 0:
		pipe_walk = move_toward(pipe_walk, 0.0, delta / 0.5)
	var lf := smoothstep(0.0, 1.0, pipe_walk)
	var b_look := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var b_pipe := Basis.from_euler(Vector3(-0.35, PI / 2.0, 0.0))
	camera.basis = b_look.slerp(b_pipe, lf)
	camera.position = Vector3(0, 1.5, -0.8).lerp(Vector3(-2.2, 0.85, -1.0), lf)
	if phase <= -3 or phase == -1 or phase >= 5:
		_intro_camera()
	if phase < 0:
		for l in corridor_lights:
			(l as OmniLight3D).light_energy = 0.9 if randf() > 0.03 else 0.25
	_animate_vcr()
	var gear_mul := -25.0 if phase == 1 else 1.0
	for g in gears:
		g[0].rotate_z(g[1] * delta * gear_mul)
	if cranking:
		crank.rotate_z(-4.0 * delta)
	if pumping:
		valve.rotate_z(-3.0 * delta)
	if phase == 1:
		crank.rotate_z(10.0 * delta)
		valve.rotate_z(8.0 * delta)
	needle.rotation.z = deg_to_rad(lerpf(120.0, -120.0, clampf(pressure / 100.0, 0.0, 1.0))) + (randf_range(-0.04, 0.04) if pressure < 25.0 else 0.0)

	var target := lerpf(-6.0, 2.0, winch / CRATE_TIME)
	var crate_speed := 12.0
	if phase == 7:
		target = 1.5
		crate_speed = 3.0
		if night == 3:
			# decision: the crate hangs below the sill, it rises with every turn of the crank
			if not decision_done:
				target = lerpf(-1.4, 1.5, decision_pull)
			elif not pulled_basket:
				target = -6.0
				crate_speed = 2.0
	crate_y = move_toward(crate_y, target, crate_speed * delta)
	basket_light.light_energy = 1.8 if phase == 7 else 0.0
	crate.position.y = crate_y
	(rope.mesh as CylinderMesh).height = 14.0 - crate_y
	rope.position.y = (14.0 + crate_y) / 2.0
	counterweight.position.y = 9.0 - (crate_y + 6.0) * 0.9

	# Light flickers more the more was ignored and while knocking
	var flicker := 0.02 + 0.04 * ignored_count
	if knock_remaining > 0.0:
		flicker += 0.25
	if randf() < flicker * delta * 10.0:
		main_light.light_energy = randf_range(0.2, 0.8) * LIGHT_ENERGY
	else:
		main_light.light_energy = lerpf(main_light.light_energy, LIGHT_ENERGY, 0.3)

	var lamp_e := 0.3
	if locked:
		lamp_e = 4.0 if int(t_anim * 4.0) % 2 == 0 else 0.3
	elif pressure < 25.0:
		lamp_e = 1.5
	lamp_material.set_shader_parameter("emission_strength", lamp_e)

	# The pipe lights up and shakes with every knock
	var pulse := 0.0
	var since := t_anim - knock_t0
	for strike in knock_pattern:
		var d: float = since - strike
		if d >= 0.0 and d < 0.15:
			pulse = maxf(pulse, 1.0 - d / 0.15)
	pipe_light.light_energy = pulse * 1.8
	pipe_mesh.position.x = -2.9 + pulse * 0.012

	_animate_figure(delta)
	_animate_window_figure(delta)
	var door_f := 0.0
	if phase == 9:
		door_f = smoothstep(0.0, 1.0, clampf((phase_t - 4.4) / 1.2, 0.0, 1.0))
	locker_door.rotation_degrees.y = -110.0 * door_f
	locker_light.light_energy = 1.2 * door_f
	crate_thermos.visible = _has_anomaly("thermos") and crates >= 4

	# Winch: soft ratchet clicks, one heavy clunk per turn, plus rope friction
	if cranking:
		crank_angle += 4.0 * delta
		if crank_angle >= TAU / 12.0:
			crank_angle -= TAU / 12.0
			click_count += 1
			if click_count % 12 == 0:
				clonk_player.play()
			else:
				ratchet_player.play()
	friction_player.volume_db = lerpf(friction_player.volume_db, -24.0 if cranking else -60.0, 8.0 * delta)
	var fov_target := 72.0
	if Input.is_physical_key_pressed(KEY_E):
		fov_target = 36.0
	if phase == -4:
		fov_target = 46.0
	if phase == 7:
		fov_target = 50.0
	if phase == 9 and phase_t > 4.4:
		fov_target = 40.0
	camera.fov = lerpf(camera.fov, fov_target, 1.0 - exp(-8.0 * delta))
	hiss_player.volume_db = lerpf(hiss_player.volume_db, -12.0 if pumping else -60.0, 10.0 * delta)
	hum_player.pitch_scale = 3.0 if phase == 1 else 1.0
	var hum_target := -10.0
	if phase == 2:
		hum_target = -30.0
	elif knock_remaining > 0.0:
		hum_target = -18.0  # quieter so the knocking comes through
	hum_player.volume_db = lerpf(hum_player.volume_db, hum_target, 6.0 * delta)

	var base_level := minf(0.05 + ignored_count * 0.03, 0.3)
	if knock_remaining > 0.0:
		base_level += 0.12
	if listening and knock_remaining > 0.0:
		base_level += 0.3 * listened / LISTEN_TIME
	if phase == -1:
		base_level = 0.25
	elif phase == -2:
		base_level = 0.9
	elif phase <= -3:
		base_level = 0.12
	elif phase == 1:
		base_level = 0.6
	elif phase == 2:
		base_level = 1.0
	elif phase == 3:
		base_level = 0.5
	elif phase == 4:
		base_level = 0.35
	elif phase == 7:
		base_level = 0.1
	elif phase == 5:
		base_level = 0.3
	elif phase == 6:
		base_level = 0.15
	elif phase == 8:
		base_level = 0.3
	elif phase == 9:
		base_level = 0.12
	impulse = maxf(impulse - delta * 0.7, 0.0)
	disturbance = lerpf(disturbance, clampf(base_level + impulse, 0.0, 1.0), 0.1)
	vhs_mat.set_shader_parameter("disturbance", disturbance)
	var snow_target := 0.0
	if phase == 2 or (phase == -2 and phase_t < 1.2):
		snow_target = 1.0
	elif phase == -2:
		snow_target = 0.3
	snow = lerpf(snow, snow_target, 0.25)
	vhs_mat.set_shader_parameter("time_s", t_anim)
	vhs_mat.set_shader_parameter("snow", snow)


# Night 3: someone stands outside the window. When you stop working, he raises a hand.
func _animate_window_figure(delta: float) -> void:
	var should_show := night == 3 and knock_count >= 2 and phase == 0
	window_figure.visible = should_show
	if not should_show:
		return
	if not window_shown:
		window_shown = true
		impulse = 0.6
	var waving := idle_time > 1.2
	var k := 1.0 - exp(-5.0 * delta)
	var w := sin(t_anim * 6.0)
	var arm_target := (-150.0 + w * 14.0) if waving else 4.0
	var elbow_target := (-25.0 - w * 15.0) if waving else -4.0
	var arm_r: Node3D = window_joints["arm_r"]
	var elbow_r: Node3D = window_joints["elbow_r"]
	arm_r.rotation_degrees.x = lerpf(arm_r.rotation_degrees.x, arm_target, k)
	elbow_r.rotation_degrees.x = lerpf(elbow_r.rotation_degrees.x, elbow_target, k)
	var torso_j: Node3D = window_joints["torso"]
	torso_j.rotation_degrees.x = 2.0 + sin(t_anim * 1.4) * 1.5


# Pose of the silhouette: sits, stands (when knocking) and mirrors you (anomaly)
func _animate_figure(delta: float) -> void:
	var hip := 0.55
	var leg := -90.0
	var knee := 90.0
	var lean := 6.0
	var arm_l := -20.0
	var arm_r := -20.0
	var elbow_l := -25.0
	var elbow_r := -25.0
	var arm_z := 0.0
	var tempo := 6.0
	var mode := ""
	if _has_anomaly("mirror"):
		if cranking:
			mode = "glass"
		elif listening:
			mode = "haul"
	if knock_remaining > 0.0 or mode != "":
		hip = 0.93
		leg = 0.0
		knee = 0.0
		lean = 0.0
		arm_l = 0.0
		arm_r = 0.0
		elbow_l = -4.0
		elbow_r = -4.0
	if mode == "haul":
		# You listen, he hauls hand over hand: reach up, bend the elbow, pull to the chest
		haul_phase += 4.0 * delta
		var wl := 0.5 + 0.5 * sin(haul_phase)
		var wr := 0.5 - 0.5 * sin(haul_phase)
		arm_l = lerpf(-150.0, -40.0, wl)
		arm_r = lerpf(-150.0, -40.0, wr)
		elbow_l = lerpf(-15.0, -100.0, wl)
		elbow_r = lerpf(-15.0, -100.0, wr)
		arm_z = 14.0
		lean = 8.0 + 5.0 * cos(haul_phase)
		tempo = 14.0
		rope_knot.position.y = 1.35 + 0.3 * sin(haul_phase)
	elif mode == "glass":
		# You crank, he puts a hand on the glass and listens
		lean = 14.0
		arm_r = -85.0
		elbow_r = -8.0
	lean += sin(t_anim * 1.4) * 1.5  # breathing
	var k := 1.0 - exp(-tempo * delta)
	_joint("hip").position.y = lerpf(_joint("hip").position.y, hip, k)
	_joint("torso").rotation_degrees.x = lerpf(_joint("torso").rotation_degrees.x, lean, k)
	for side_key in ["l", "r"]:
		_joint("leg_" + side_key).rotation_degrees.x = lerpf(_joint("leg_" + side_key).rotation_degrees.x, leg, k)
		_joint("knee_" + side_key).rotation_degrees.x = lerpf(_joint("knee_" + side_key).rotation_degrees.x, knee, k)
		var target_arm := arm_l if side_key == "l" else arm_r
		var target_elbow := elbow_l if side_key == "l" else elbow_r
		var target_z := arm_z if side_key == "l" else -arm_z
		_joint("arm_" + side_key).rotation_degrees.x = lerpf(_joint("arm_" + side_key).rotation_degrees.x, target_arm, k)
		_joint("arm_" + side_key).rotation_degrees.z = lerpf(_joint("arm_" + side_key).rotation_degrees.z, target_z, k)
		_joint("elbow_" + side_key).rotation_degrees.x = lerpf(_joint("elbow_" + side_key).rotation_degrees.x, target_elbow, k)


func _update_hud_outro() -> void:
	shift_label.text = ""
	subtitle.text = ""
	# Night 3 decision: a thin bar fills while you crank the last crate up (it pulses until you start)
	if phase == 7 and night == 3 and not decision_done and phase_t > 2.0:
		listen_bar.max_value = 1.0
		listen_bar.value = decision_pull
		listen_bar.visible = true
		listen_bar.modulate.a = (0.5 + 0.5 * sin(t_anim * 4.0)) if decision_pull < 0.01 else 1.0
	if phase == 3:
		if night < 3 and slip_ready:
			subtitle.text = "[ENTER]"
		elif night == 3 and afterword_shown:
			subtitle.text = _with_name(Texts.AFTERWORD) + "\n\n[ENTER]"
	if phase == 1:
		status_label.text = "<< REW"
		var f := clampf(phase_t / rewind_duration, 0.0, 1.0)
		var seconds := posmod(int(lerpf(end_seconds, 22 * 3600 + 40 * 60, f)), 86400)
		date_label.text = "OKT %d 1987\n%02d:%02d:%02d" % [13 + night, floori(seconds / 3600.0), floori((seconds % 3600) / 60.0), seconds % 60]
		if rewind_idx >= 0 and rewind_idx < unheard.size():
			subtitle.text = unheard[rewind_idx]
	else:
		status_label.text = ""
		date_label.text = ""


func _update_hud() -> void:
	crate_row.visible = phase == 0 and not finished
	listen_bar.visible = false
	if phase < 0:
		status_label.text = ""
		shift_label.text = ""
		date_label.text = ""
		subtitle.text = ""
		return
	if finished:
		_update_hud_outro()
		return
	status_label.text = "PLAY >"
	listen_bar.max_value = LISTEN_TIME
	listen_bar.modulate.a = 1.0
	listen_bar.visible = listening and knock_remaining > 0.0 and phase == 0
	listen_bar.value = listened
	_update_crate_icons()

	var seconds_left := maxi(int(SHIFT_DURATION - shift_time), 0)
	shift_label.text = "SCHICHT %02d:%02d" % [floori(seconds_left / 60.0), seconds_left % 60]

	var seconds := posmod(22 * 3600 + 40 * 60 + int(shift_time) + clock_offset, 86400)
	date_label.text = "OKT %d 1987\n%02d:%02d:%02d" % [13 + night, floori(seconds / 3600.0), floori((seconds % 3600) / 60.0), seconds % 60]

	if message_time > 0.0:
		subtitle.text = message
	elif shift_time < 5.0:
		subtitle.text = "NACHT %d" % night
	else:
		subtitle.text = ""

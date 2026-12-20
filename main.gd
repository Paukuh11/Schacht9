extends Node3D
# SCHACHT 9 - Prototyp 2 (3D + VHS)
# Maus: umsehen | LEERTASTE: kurbeln | F: Druck pumpen | Q: horchen
# ESC: Maus freigeben | R: Neustart (nach Schichtende)

const Klang = preload("res://klang.gd")
const Texte = preload("res://texte.gd")
const Shaders = preload("res://shader_code.gd")

const VCR_O := Vector3(60.0, 0.0, 0.0)  # Ecke mit Videorekorder, weit weg von der Kammer

const SCHICHTDAUER := 180.0
const QUOTEN := [8, 10, 12]  # Nacht 1 bis 3: -2, 0, +2 (ohne Horchen sind etwa 15 Kisten moeglich)
const KISTENZEIT := 9.0
const DRUCK_NORMAL := 3.5
const DRUCK_HORCHEN := 9.0
const PUMPE := 20.0
const HORCHZEIT := 4.0
const ANTWORTFENSTER := 7.0
const LICHT := 1.6

const BETON := Color(0.34, 0.32, 0.29)
const EISEN := Color(0.17, 0.15, 0.14)
const ROST := Color(0.38, 0.19, 0.09)
const AMBER := Color(1.0, 0.65, 0.25)

const RHYTHMEN := [
	[0.0, 0.4, 0.8],
	[0.0, 0.25, 1.1, 1.35],
	[0.0, 0.9, 1.2, 1.5, 2.4],
	[0.0, 0.4],
]
# Wird nur beim Horchen enthuellt, immer der Reihe nach




var zeit := 0.0
var t_anim := 0.0
var winde := 0.0
var druck := 100.0
var kisten := 0
var gesperrt := false
var klopft := 0.0
var gehorcht := 0.0
var naechstes_klopfen := 12.0
var gehoert := 0
var ueberhoert := 0
var klopf_zaehler := 0
var fertig := false
var horcht := false
var kurbelt := false
var pumpt := false
var meldung := ""
var meldung_zeit := 0.0
var uhr_offset := 0
var stoerung := 0.0
var impuls := 0.0
var yaw := 0.0
var pitch := 0.0
var kiste_y := -6.0

var kamera: Camera3D
var licht: OmniLight3D
var ton: AudioStreamPlayer3D
var kurbel: Node3D
var ventil: Node3D
var nadel: Node3D
var anomalien: Array = []
var phase := -1           # -1 Titel, -2 Laden, 0 Spiel, 1 Rueckspulen, 2 Schnee, 3 Ergebnis
var phase_t := 0.0
var unheard: Array = []
var rewind_dauer := 6.0
var rewind_idx := -1
var ende_sek := 0
var schnee := 0.0
var schritt_t := 20.0
var gelenk := {}
var kurbel_w := 0.0
var ratsche_p: AudioStreamPlayer
var klonk_p: AudioStreamPlayer
var reib_p: AudioStreamPlayer
var klick_n := 0
var lausch_f := 0.0
var wdh := 0
var spitzname := ""
var intro_box: VBoxContainer
var nacht := 1
var quote := 8
var gehoert_nacht := 0
var ueberhoert_ges := 0
var quoten_ok := 0
var kisten_ges := 0
var nachsatz := false
var seq_t := 0.0
var seq_text := ""
var term_label: Label3D
var term_seite := 0
var term_t := 0.0
var gang_lichter: Array = []
var karte_node: Node3D
var karte_datum: Label3D
var fuss_t := 0.0
var vorher_gehoert := 0
var kassette: Node3D
var tv_schirm: MeshInstance3D
var vcr_anzeige: Label3D
var tv_licht: OmniLight3D
var surr_p: AudioStreamPlayer
var fuss_p: AudioStreamPlayer
var zieh_phase := 0.0
var knoten: Node3D
var brumm: AudioStreamPlayer
var zisch: AudioStreamPlayer
var klack_p: AudioStreamPlayer
var rausch: AudioStreamPlayer
var schritt_p: AudioStreamPlayer3D
var radio_gespielt := false
var thermos2: Node3D
var lampe_mat: ShaderMaterial
var ps1: Shader
var texturen := {}
var kiste: Node3D
var seil: MeshInstance3D
var gewicht: Node3D
var figur: Node3D
var zahnraeder: Array = []
var vhs_mat: ShaderMaterial
var status: Label
var schicht_label: Label
var datum: Label
var untertitel: Label
var ende: Label
var abdeckung: ColorRect


func _ready() -> void:
	randomize()
	ps1 = Shader.new()
	ps1.code = Shaders.PS1
	get_viewport().scaling_3d_scale = 0.6  # Low-Res-Look, spart auch Leistung
	_umgebung()
	_raum()
	_vorraum()
	_rekorder_szene()
	_instrumente()
	_maschine()
	_gegenueber()
	_hud()
	_audio()
	if Engine.get_meta("neustart", false):
		# Neustart nach dem Ergebnis: ohne Intro, mit demselben Spitznamen
		Engine.set_meta("neustart", false)
		spitzname = Engine.get_meta("spitzname", "")
		phase = 0
		abdeckung.visible = false
		abdeckung.color = Color(0, 0, 0, 0.8)
		intro_box.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		abdeckung.color = Color(0, 0, 0, 1)
		abdeckung.visible = false
		intro_box.visible = true
		ende.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_nacht_start()


# ---------- Bauhelfer ----------

# Winzige Pixeltexturen, wie auf der PS1
func _textur(art: String) -> ImageTexture:
	if texturen.has(art):
		return texturen[art]
	var rng := RandomNumberGenerator.new()
	rng.seed = art.hash()
	var gr := 128 if art == "beton" else 32
	var img := Image.create(gr, gr, false, Image.FORMAT_RGB8)
	for x in gr:
		for y in gr:
			var v := 0.85 + rng.randf() * 0.15
			var c := Color(v, v, v)
			if art == "beton":
				v = 0.72 + rng.randf() * 0.28
				v *= 0.95 + 0.025 * (sin(TAU * 2.0 * x / gr + 1.0) + sin(TAU * 3.0 * y / gr + 2.0))  # weiche Flecken
				if rng.randf() < 0.03:
					v *= 0.6
				c = Color(v, v, v)
			elif art == "eisen":
				v = 0.7 + rng.randf() * 0.2
				if y % 8 == 0:
					v *= 0.65
				if y % 8 == 4 and x % 8 == 2:
					v = 1.0  # Nieten
				c = Color(v, v, v)
			elif art == "rost":
				v = 0.5 + rng.randf() * 0.5
				if rng.randf() < 0.12:
					v *= 0.55
				c = Color(v, v * 0.9, v * 0.8)
			elif art == "holz":
				v = 0.8 + rng.randf() * 0.2
				if y % 8 == 0:
					v = 0.35  # Brettfugen
				c = Color(0.55 * v, 0.38 * v, 0.2 * v)
			elif art == "warn":
				var streifen := floori((x + y) / 6.0) % 2 == 0
				c = Color(0.9, 0.75, 0.1) if streifen else Color(0.06, 0.06, 0.05)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	texturen[art] = tex
	return tex


func _mat(farbe: Color, emissiv: bool = false, art: String = "") -> ShaderMaterial:
	if art == "":
		if farbe == BETON:
			art = "beton"
		elif farbe == EISEN:
			art = "eisen"
		elif farbe == ROST:
			art = "rost"
		else:
			art = "glatt"
	var m := ShaderMaterial.new()
	m.shader = ps1
	m.set_shader_parameter("tex", _textur(art))
	m.set_shader_parameter("farbe", farbe)
	m.set_shader_parameter("emission_staerke", 2.0 if emissiv else 0.0)
	return m


func _box(groesse: Vector3, pos: Vector3, farbe: Color, parent: Node = null, emissiv: bool = false, art: String = "") -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = groesse
	b.subdivide_width = clampi(int(groesse.x / 1.5), 0, 6)
	b.subdivide_height = clampi(int(groesse.y / 1.5), 0, 6)
	b.subdivide_depth = clampi(int(groesse.z / 1.5), 0, 6)
	m.mesh = b
	m.position = pos
	var mat := _mat(farbe, emissiv, art)
	var l := clampf(maxf(maxf(groesse.x, groesse.y), groesse.z) * 0.5, 1.0, 10.0)
	mat.set_shader_parameter("uv_skala", Vector2(l, l))
	m.material_override = mat
	var p: Node = parent if parent != null else self
	p.add_child(m)
	return m


func _zyl(radius: float, hoehe: float, pos: Vector3, farbe: Color, parent: Node = null, emissiv: bool = false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var z := CylinderMesh.new()
	z.top_radius = radius
	z.bottom_radius = radius
	z.height = hoehe
	z.radial_segments = 8
	z.rings = clampi(int(hoehe / 2.0), 1, 10)
	m.mesh = z
	m.position = pos
	var mat := _mat(farbe, emissiv)
	mat.set_shader_parameter("uv_skala", Vector2(clampf(radius * 3.0, 1.0, 10.0), clampf(hoehe * 0.5, 1.0, 10.0)))
	m.material_override = mat
	var p: Node = parent if parent != null else self
	p.add_child(m)
	return m


func _hat(anomalie: String) -> bool:
	return anomalien.has(anomalie)


func _huelle(groesse: Vector3, pos: Vector3, farbe: Color) -> void:
	var m := _box(groesse, pos, farbe)
	var mat := m.material_override as ShaderMaterial
	mat.set_shader_parameter("stabil", true)
	mat.set_shader_parameter("dichte", 0.5)


func _kapsel(radius: float, hoehe: float, pos: Vector3, farbe: Color, parent: Node = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = maxf(hoehe, radius * 2.0)
	c.radial_segments = 8
	c.rings = 3
	m.mesh = c
	m.position = pos
	m.material_override = _mat(farbe)
	var p: Node = parent if parent != null else self
	p.add_child(m)
	return m


func _kugel(radius: float, pos: Vector3, farbe: Color, parent: Node = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = radius
	k.height = radius * 2.0
	k.radial_segments = 8
	k.rings = 4
	m.mesh = k
	m.position = pos
	m.material_override = _mat(farbe)
	var p: Node = parent if parent != null else self
	p.add_child(m)
	return m


func _fass(pos: Vector3) -> void:
	_zyl(0.3, 0.9, pos + Vector3(0, 0.45, 0), ROST)
	for dy in [0.2, 0.7]:
		_zyl(0.31, 0.06, pos + Vector3(0, dy, 0), EISEN)


func _zahnrad(radius: float, pos: Vector3, tempo: float) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	add_child(pivot)
	var koerper := _zyl(radius, 0.8, Vector3.ZERO, EISEN, pivot)
	koerper.rotation_degrees.x = 90.0
	var zaehne := int(radius * 4.0)
	for i in zaehne:
		var a := TAU * i / zaehne
		var zahn := _box(Vector3(radius * 0.28, radius * 0.18, 0.8), Vector3(cos(a), sin(a), 0.0) * radius, EISEN, pivot)
		zahn.rotation.z = a
	zahnraeder.append([pivot, tempo])


func _fernlicht(pos: Vector3, farbe: Color, energie: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = farbe
	l.light_energy = energie
	l.omni_range = 35.0
	add_child(l)


# ---------- Szene ----------

func _umgebung() -> void:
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
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	kamera = Camera3D.new()
	kamera.position = Vector3(0, 1.5, -0.8)
	kamera.fov = 72.0
	kamera.far = 150.0
	add_child(kamera)

	licht = OmniLight3D.new()
	licht.position = Vector3(0, 2.6, -1.0)
	licht.light_color = Color(1.0, 0.8, 0.55)
	licht.light_energy = LICHT
	licht.omni_range = 9.0
	licht.shadow_enabled = true
	add_child(licht)

	var birne := MeshInstance3D.new()
	var kugel := SphereMesh.new()
	kugel.radius = 0.1
	kugel.height = 0.2
	kugel.radial_segments = 8
	kugel.rings = 4
	birne.mesh = kugel
	birne.material_override = _mat(AMBER, true)
	birne.position = licht.position
	birne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(birne)

	_fernlicht(Vector3(0, 5, -10), Color(1.0, 0.55, 0.25), 1.2)
	_fernlicht(Vector3(-10, 0, -16), Color(0.3, 0.4, 0.65), 1.0)


func _raum() -> void:
	_huelle(Vector3(6.4, 0.2, 5.6), Vector3(0, -0.1, -0.3), BETON)
	_huelle(Vector3(6.4, 0.2, 5.6), Vector3(0, 3.1, -0.3), BETON)
	_huelle(Vector3(0.2, 3.4, 5.6), Vector3(-3.1, 1.5, -0.3), BETON)
	_huelle(Vector3(0.2, 3.4, 5.6), Vector3(3.1, 1.5, -0.3), BETON)
	_huelle(Vector3(2.75, 3.4, 0.2), Vector3(-2.025, 1.5, 2.4), BETON)
	_huelle(Vector3(2.75, 3.4, 0.2), Vector3(2.025, 1.5, 2.4), BETON)
	_huelle(Vector3(1.3, 1.1, 0.2), Vector3(0, 2.85, 2.4), BETON)
	# Frontwand mit Fenster (x -2..2, y 1.5..2.7)
	_huelle(Vector3(6.4, 1.5, 0.2), Vector3(0, 0.75, -3.0), BETON)
	_huelle(Vector3(6.4, 0.5, 0.2), Vector3(0, 2.95, -3.0), BETON)
	_huelle(Vector3(1.2, 1.2, 0.2), Vector3(-2.6, 2.1, -3.0), BETON)
	_huelle(Vector3(1.2, 1.2, 0.2), Vector3(2.6, 2.1, -3.0), BETON)
	_box(Vector3(4.2, 0.08, 0.4), Vector3(0, 1.5, -2.8), EISEN)  # Fensterbank
	_box(Vector3(5.0, 0.1, 0.7), Vector3(0, 0.8, -2.55), EISEN)  # Pult
	_zyl(0.06, 0.25, Vector3(1.8, 0.975, -2.5), Color(0.2, 0.35, 0.25))  # Thermoskanne
	# Rohr an der linken Wand (Quelle des Klopfens)
	var rohr := _zyl(0.1, 5.5, Vector3(-2.9, 0.6, -0.35), ROST)
	rohr.rotation_degrees.x = 90.0
	for i in 4:
		var fl := _zyl(0.14, 0.06, Vector3(-2.9, 0.6, -2.0 + i), EISEN)
		fl.rotation_degrees.x = 90.0
	for zw in [-2.84, 2.24]:
		var kragen := _zyl(0.17, 0.12, Vector3(-2.9, 0.6, zw), EISEN)
		kragen.rotation_degrees.x = 90.0
	_fass(Vector3(2.5, 0.0, -2.0))
	_fass(Vector3(2.4, 0.0, -1.2))
	_box(Vector3(5.0, 0.05, 0.05), Vector3(0, 0.83, -2.2), Color(1, 1, 1), null, false, "warn")

	# Kofferradio auf dem Pult
	_box(Vector3(0.4, 0.22, 0.14), Vector3(-1.9, 0.96, -2.5), Color(0.25, 0.22, 0.17))
	_box(Vector3(0.18, 0.14, 0.01), Vector3(-1.98, 0.96, -2.425), Color(0.08, 0.07, 0.06))
	_box(Vector3(0.12, 0.03, 0.01), Vector3(-1.78, 1.0, -2.425), AMBER, null, true)
	var antenne := _zyl(0.008, 0.4, Vector3(-1.75, 1.2, -2.55), EISEN)
	antenne.rotation_degrees.z = 25.0

	# Stechuhr an der rechten Wand
	_box(Vector3(0.2, 0.5, 0.35), Vector3(2.9, 1.5, -1.6), EISEN)
	_box(Vector3(0.02, 0.2, 0.1), Vector3(2.79, 1.4, -1.6), Color(0.8, 0.78, 0.65))
	_box(Vector3(0.02, 0.1, 0.18), Vector3(2.79, 1.65, -1.6), Color(0.2, 0.5, 0.25), null, true)


func _instrumente() -> void:
	kurbel = Node3D.new()
	kurbel.position = Vector3(-1.2, 1.15, -2.86)
	add_child(kurbel)
	var scheibe := _zyl(0.17, 0.05, Vector3.ZERO, EISEN, kurbel)
	scheibe.rotation_degrees.x = 90.0
	var kurbelarm := _zyl(0.025, 0.22, Vector3(0.11, 0, 0.05), ROST, kurbel)
	kurbelarm.rotation_degrees.z = 90.0
	var griff := _zyl(0.028, 0.2, Vector3(0.22, 0, 0.1), ROST, kurbel)
	griff.rotation_degrees.x = 90.0

	ventil = Node3D.new()
	ventil.position = Vector3(1.2, 1.15, -2.86)
	add_child(ventil)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.14
	torus.outer_radius = 0.2
	torus.rings = 8
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = _mat(ROST)
	ring.rotation_degrees.x = 90.0
	ventil.add_child(ring)
	var speiche := _zyl(0.02, 0.36, Vector3.ZERO, ROST, ventil)
	speiche.rotation_degrees.z = 90.0
	_zyl(0.02, 0.36, Vector3.ZERO, ROST, ventil)
	_kugel(0.045, Vector3(0, 0, 0.03), ROST, ventil)

	var skala := _zyl(0.23, 0.04, Vector3(0, 1.15, -2.88), Color(0.75, 0.72, 0.62))
	skala.rotation_degrees.x = 90.0
	nadel = Node3D.new()
	nadel.position = Vector3(0, 1.15, -2.84)
	add_child(nadel)
	_box(Vector3(0.025, 0.2, 0.02), Vector3(0, 0.09, 0), Color(0.9, 0.1, 0.05), nadel, true)

	var lampe := MeshInstance3D.new()
	var lk := SphereMesh.new()
	lk.radius = 0.05
	lk.height = 0.1
	lk.radial_segments = 6
	lk.rings = 3
	lampe.mesh = lk
	lampe_mat = _mat(Color(1.0, 0.05, 0.02), true)
	lampe.material_override = lampe_mat
	lampe.position = Vector3(-0.4, 1.15, -2.85)
	add_child(lampe)

	# Sektorplan rechts vom Fenster: 8 x 5 Punkte, einer rot
	for i in 8:
		for j in 5:
			var an := (i == 5 and j == 1)
			_box(Vector3(0.06, 0.06, 0.02), Vector3(2.6 + (i - 3.5) * 0.1, 2.1 + (j - 2) * 0.1, -2.88),
				Color(1.0, 0.1, 0.05) if an else Color(0.08, 0.08, 0.07), null, an)
	var plan := Label3D.new()
	plan.text = "SEKTOR 41 / 312"
	plan.font_size = 32
	plan.pixel_size = 0.0018
	plan.position = Vector3(2.6, 2.5, -2.88)
	add_child(plan)
	var tafel := Label3D.new()
	tafel.text = "SCHACHT 9\nSEKTOR 41"
	tafel.font_size = 40
	tafel.pixel_size = 0.0022
	tafel.position = Vector3(-2.6, 2.1, -2.88)
	add_child(tafel)

	# Anomalie: Eine Stechkarte steht auf dem Pult, heute ist schon "Geht" eingetragen
	var karte := Node3D.new()
	karte.position = Vector3(0.62, 0.85, -2.35)
	karte.rotation_degrees = Vector3(-35.0, -5.0, 0.0)
	add_child(karte)
	var gitter := Color(0.35, 0.32, 0.28)
	var tinte := Color(0.1, 0.1, 0.2)
	var rot := Color(0.75, 0.1, 0.08)
	_box(Vector3(0.46, 0.66, 0.01), Vector3(0, 0.33, 0), Color(0.88, 0.84, 0.7), karte)
	_box(Vector3(0.46, 0.03, 0.012), Vector3(0, 0.645, 0), Color(0.7, 0.15, 0.1), karte)
	for y in [0.545, 0.47, 0.395, 0.32, 0.245, 0.17, 0.095, 0.02]:
		_box(Vector3(0.46, 0.004, 0.012), Vector3(0, y, 0), gitter, karte)
	for x in [-0.0725, 0.0725]:
		_box(Vector3(0.004, 0.525, 0.012), Vector3(x, 0.2825, 0), gitter, karte)
	var kopf1 := Label3D.new()
	kopf1.text = "ZEITKARTE"
	kopf1.font_size = 36
	kopf1.pixel_size = 0.0016
	kopf1.outline_size = 0
	kopf1.modulate = tinte
	kopf1.position = Vector3(0, 0.605, 0.01)
	karte.add_child(kopf1)
	var kopf2 := Label3D.new()
	kopf2.text = "Nr. 41   SCHACHT 9"
	kopf2.font_size = 22
	kopf2.pixel_size = 0.0016
	kopf2.outline_size = 0
	kopf2.modulate = tinte
	kopf2.position = Vector3(0, 0.57, 0.01)
	karte.add_child(kopf2)
	var spalten := [-0.145, 0.0, 0.145]
	var zeilen := [
		["TAG", "KOMMT", "GEHT"],
		["09.10", "21:57", "06:02"],
		["10.10", "22:03", "06:00"],
		["12.10", "21:59", "06:04"],
		["13.10", "22:01", "06:01"],
		["14.10", "22:40", "01:40"],
	]
	for zi in zeilen.size():
		for si in 3:
			var feld := Label3D.new()
			feld.text = zeilen[zi][si]
			feld.font_size = 30
			feld.pixel_size = 0.0016
			feld.outline_size = 0
			feld.modulate = rot if (zi == 5 and si == 2) else tinte
			feld.position = Vector3(spalten[si], 0.5075 - zi * 0.075, 0.01)
			if zi == 5 and si == 0:
				karte_datum = feld
			karte.add_child(feld)
	karte_node = karte


func _maschine() -> void:
	# Zahnraeder im Nebel
	_zahnrad(4.0, Vector3(-9, 4, -14), 0.12)
	_zahnrad(3.0, Vector3(-3.5, 6, -16), -0.16)
	_zahnrad(5.0, Vector3(8, 2, -20), 0.10)
	_zahnrad(6.0, Vector3(14, 8, -24), -0.08)
	_zahnrad(6.0, Vector3(-16, 0, -22), 0.07)
	_zahnrad(3.0, Vector3(0, -4, -12), 0.20)

	# Rohre
	for x in [-7.0, -5.5, 6.0, 7.5, 11.0]:
		_zyl(0.45, 40.0, Vector3(x, 8.0, -9.0 - absf(x) * 0.3), EISEN)
	for y in [7.0, -2.0]:
		var quer := _zyl(0.3, 40.0, Vector3(0, y, -9.5), ROST)
		quer.rotation_degrees.z = 90.0

	# Laufsteg mit Gelaender
	_box(Vector3(9, 0.2, 3), Vector3(-6, 1.9, -9), EISEN)
	for i in 5:
		_box(Vector3(0.1, 0.7, 0.1), Vector3(-10 + i * 2.0, 2.35, -7.6), EISEN)
	_box(Vector3(9, 0.06, 0.06), Vector3(-6, 2.65, -7.6), EISEN)

	# Kiste, Seil, Gegengewicht
	_fass(Vector3(-9.0, 2.0, -9.5))
	_fass(Vector3(-8.2, 2.0, -9.8))
	_box(Vector3(9, 0.04, 0.3), Vector3(-6, 2.02, -7.7), Color(1, 1, 1), null, false, "warn")

	kiste = Node3D.new()
	kiste.position = Vector3(0, -6.0, -5.0)
	add_child(kiste)
	_box(Vector3(1.2, 1.0, 1.2), Vector3.ZERO, Color(1, 1, 1), kiste, false, "holz")
	for sx in [-0.6, 0.6]:
		for sz in [-0.6, 0.6]:
			_box(Vector3(0.12, 1.04, 0.12), Vector3(sx, 0, sz), EISEN, kiste)
	_box(Vector3(1.24, 0.1, 1.24), Vector3(0, 0.3, 0), EISEN, kiste)
	_box(Vector3(1.24, 0.1, 1.24), Vector3(0, -0.3, 0), EISEN, kiste)
	_box(Vector3(1.0, 0.05, 1.0), Vector3(0, 0.5, 0), Color(0.03, 0.03, 0.03), kiste)

	# Anomalie: Deine Thermoskanne liegt im Korb (mit Delle)
	thermos2 = Node3D.new()
	kiste.add_child(thermos2)
	_zyl(0.06, 0.25, Vector3(0.3, 0.65, 0.2), Color(0.2, 0.35, 0.25), thermos2)
	_box(Vector3(0.05, 0.06, 0.03), Vector3(0.3, 0.66, 0.255), Color(0.08, 0.14, 0.1), thermos2)
	thermos2.visible = false
	seil = _zyl(0.03, 14.0, Vector3(0, 4.0, -5.0), EISEN)
	gewicht = _box(Vector3(1.4, 2.4, 1.4), Vector3(-2.8, 9.0, -7.0), EISEN)

	# Silhouetten im Nebel
	var rng := RandomNumberGenerator.new()
	rng.seed = 1987
	for i in 14:
		var gr := Vector3(rng.randf_range(5, 11), rng.randf_range(15, 45), rng.randf_range(5, 9))
		var pos := Vector3(rng.randf_range(-45, 45), gr.y / 2.0 - 8.0, rng.randf_range(-60, -32))
		_box(gr, pos, Color(0.05, 0.045, 0.04))
		for j in rng.randi_range(3, 8):
			var wx := pos.x + rng.randf_range(-gr.x / 2.0 + 0.5, gr.x / 2.0 - 0.5)
			var wy := pos.y + rng.randf_range(-gr.y / 2.0 + 2.0, gr.y / 2.0 - 2.0)
			_box(Vector3(0.5, 0.7, 0.1), Vector3(wx, wy, pos.z + gr.z / 2.0 + 0.05), Color(1.0, 0.6, 0.2), null, true)


func _gegenueber() -> void:
	# Die identische Kabine auf der anderen Seite des Schachts
	var kab := Node3D.new()
	kab.position = Vector3(4.5, 1.0, -14.0)
	add_child(kab)
	var dunkel := Color(0.01, 0.01, 0.01)
	_box(Vector3(3.2, 2.4, 2.6), Vector3(0, 1.2, 0), EISEN, kab)
	_box(Vector3(2.6, 2.3, 0.1), Vector3(0, 1.2, 1.31), Color(0.6, 0.39, 0.15), kab, true)
	_zyl(0.25, 0.06, Vector3(0, 0.5, 1.55), dunkel, kab)  # Hocker
	_zyl(0.04, 0.47, Vector3(0, 0.235, 1.55), dunkel, kab)
	_zyl(0.025, 2.3, Vector3(0, 1.2, 1.85), dunkel, kab)  # Seil zum Ziehen
	knoten = _kapsel(0.05, 0.14, Vector3(0, 1.4, 1.85), dunkel, kab)

	# Gelenkfigur mit runden Gliedern
	figur = Node3D.new()
	figur.position = Vector3(0, 0.05, 1.45)
	kab.add_child(figur)
	var huefte := Node3D.new()
	huefte.position = Vector3(0, 0.55, 0)
	figur.add_child(huefte)
	gelenk["huefte"] = huefte
	var ober := Node3D.new()
	huefte.add_child(ober)
	gelenk["ober"] = ober
	var torso := _kapsel(0.17, 0.56, Vector3(0, 0.28, 0), dunkel, ober)
	torso.scale = Vector3(1.25, 1.0, 0.75)
	_zyl(0.05, 0.1, Vector3(0, 0.62, 0), dunkel, ober)  # Hals
	var kopf := _kugel(0.115, Vector3(0, 0.74, 0.02), dunkel, ober)
	kopf.scale = Vector3(0.9, 1.1, 1.0)
	var becken := _kugel(0.15, Vector3.ZERO, dunkel, huefte)
	becken.scale = Vector3(1.3, 0.8, 0.85)
	for seite in [-1, 1]:
		var sfx := "l" if seite < 0 else "r"
		var bein := Node3D.new()
		bein.position = Vector3(seite * 0.1, 0, 0)
		huefte.add_child(bein)
		gelenk["bein_" + sfx] = bein
		_kapsel(0.075, 0.46, Vector3(0, -0.23, 0), dunkel, bein)
		var knie := Node3D.new()
		knie.position = Vector3(0, -0.45, 0)
		bein.add_child(knie)
		gelenk["knie_" + sfx] = knie
		_kugel(0.065, Vector3.ZERO, dunkel, knie)
		_kapsel(0.06, 0.46, Vector3(0, -0.23, 0), dunkel, knie)
		var fuss := _kapsel(0.05, 0.22, Vector3(0, -0.47, 0.06), dunkel, knie)
		fuss.rotation_degrees.x = 90.0
		var schulter := Node3D.new()
		schulter.position = Vector3(seite * 0.25, 0.5, 0)
		ober.add_child(schulter)
		gelenk["arm_" + sfx] = schulter
		_kugel(0.065, Vector3.ZERO, dunkel, schulter)
		_kapsel(0.05, 0.34, Vector3(0, -0.16, 0), dunkel, schulter)
		var ellbogen := Node3D.new()
		ellbogen.position = Vector3(0, -0.32, 0)
		schulter.add_child(ellbogen)
		gelenk["ell_" + sfx] = ellbogen
		_kugel(0.045, Vector3.ZERO, dunkel, ellbogen)
		_kapsel(0.042, 0.3, Vector3(0, -0.15, 0), dunkel, ellbogen)
		_kugel(0.05, Vector3(0, -0.31, 0), dunkel, ellbogen)  # Hand
		# Startpose: sitzend
		bein.rotation_degrees.x = -90.0
		knie.rotation_degrees.x = 90.0
		schulter.rotation_degrees.x = -20.0
		ellbogen.rotation_degrees.x = -25.0
	figur.visible = false


func _g(n: String) -> Node3D:
	return gelenk[n]


# ---------- Oberflaeche ----------

func _label(groesse: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", Color(0.92, 0.92, 0.85))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 1
	add_child(hud)

	status = _label(26)
	hud.add_child(status)
	status.position = Vector2(40, 30)

	schicht_label = _label(26)
	hud.add_child(schicht_label)
	schicht_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 40)
	schicht_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	schicht_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	datum = _label(26)
	hud.add_child(datum)
	datum.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 40)
	datum.grow_vertical = Control.GROW_DIRECTION_BEGIN

	untertitel = _label(30)
	hud.add_child(untertitel)
	untertitel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 90)
	untertitel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	untertitel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	untertitel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	abdeckung = ColorRect.new()
	abdeckung.color = Color(0, 0, 0, 0.8)
	hud.add_child(abdeckung)
	abdeckung.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	abdeckung.mouse_filter = Control.MOUSE_FILTER_IGNORE
	abdeckung.visible = false

	ende = _label(34)
	hud.add_child(ende)
	ende.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ende.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ende.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ende.visible = false

	# Titelbild: Text, Namensfeld, Start
	intro_box = VBoxContainer.new()
	hud.add_child(intro_box)
	intro_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	intro_box.offset_top = 60.0
	intro_box.offset_bottom = -60.0
	intro_box.add_theme_constant_override("separation", 24)
	var oben := _label(34)
	oben.text = Texte.INTRO_OBEN
	oben.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_box.add_child(oben)
	var luecke := Control.new()
	luecke.size_flags_vertical = Control.SIZE_EXPAND_FILL
	intro_box.add_child(luecke)
	var unten := _label(34)
	unten.text = Texte.INTRO_UNTEN
	unten.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_box.add_child(unten)

	# VHS-Filter ueber allem
	var vhs := CanvasLayer.new()
	vhs.layer = 2
	add_child(vhs)
	var flaeche := ColorRect.new()
	vhs.add_child(flaeche)
	flaeche.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = Shaders.VHS
	vhs_mat = ShaderMaterial.new()
	vhs_mat.shader = shader
	flaeche.material = vhs_mat


# ---------- Audio ----------

func _audio() -> void:
	ton = AudioStreamPlayer3D.new()
	ton.position = Vector3(-2.9, 0.6, -1.0)
	ton.unit_size = 5.0
	ton.max_db = 9.0
	add_child(ton)

	brumm = AudioStreamPlayer.new()
	brumm.stream = Klang.brummen()
	brumm.volume_db = -10.0
	add_child(brumm)
	brumm.play()

	ratsche_p = AudioStreamPlayer.new()
	ratsche_p.stream = Klang.klick_set()
	ratsche_p.volume_db = -15.0
	ratsche_p.max_polyphony = 4
	add_child(ratsche_p)

	klonk_p = AudioStreamPlayer.new()
	klonk_p.stream = Klang.klonk()
	klonk_p.volume_db = -6.0
	add_child(klonk_p)

	reib_p = AudioStreamPlayer.new()
	reib_p.stream = Klang.reibung()
	reib_p.volume_db = -60.0
	add_child(reib_p)
	reib_p.play()

	zisch = AudioStreamPlayer.new()
	zisch.stream = Klang.zischen(0.25)
	zisch.volume_db = -60.0
	add_child(zisch)
	zisch.play()

	rausch = AudioStreamPlayer.new()
	rausch.stream = Klang.zischen(1.0)
	rausch.volume_db = -6.0
	add_child(rausch)

	fuss_p = AudioStreamPlayer.new()
	fuss_p.stream = Klang.klonk()
	fuss_p.volume_db = -12.0
	add_child(fuss_p)

	surr_p = AudioStreamPlayer.new()
	surr_p.stream = Klang.surren()
	surr_p.volume_db = -6.0
	add_child(surr_p)

	klack_p = AudioStreamPlayer.new()
	klack_p.stream = Klang.klack()
	add_child(klack_p)

	schritt_p = AudioStreamPlayer3D.new()
	schritt_p.stream = Klang.schritte()
	schritt_p.position = Vector3(1.0, 3.8, -1.0)
	schritt_p.unit_size = 4.0
	add_child(schritt_p)

	if AudioServer.get_bus_effect_count(0) == 0:
		var hall := AudioEffectReverb.new()
		hall.room_size = 0.85
		hall.wet = 0.3
		AudioServer.add_bus_effect(0, hall)


# ---------- Eingabe ----------

func _gang_lampe(pos: Vector3, reichweite: float = 5.0) -> void:
	_box(Vector3(0.5, 0.06, 0.2), pos, Color(1.0, 0.85, 0.55), null, true)
	var l := OmniLight3D.new()
	l.position = pos - Vector3(0, 0.4, 0)
	l.light_color = Color(1.0, 0.8, 0.55)
	l.light_energy = 0.9
	l.omni_range = reichweite
	add_child(l)
	gang_lichter.append(l)


func _vorraum() -> void:
	# Vorraum (z 2.5 bis 7.5) mit Terminal, dahinter der Gang (z 7.7 bis 22)
	_huelle(Vector3(6.4, 0.2, 5.2), Vector3(0, -0.1, 5.0), BETON)
	_huelle(Vector3(6.4, 0.2, 5.2), Vector3(0, 3.1, 5.0), BETON)
	_huelle(Vector3(0.2, 3.4, 5.2), Vector3(-3.1, 1.5, 5.0), BETON)
	_huelle(Vector3(0.2, 3.4, 5.2), Vector3(3.1, 1.5, 5.0), BETON)
	_huelle(Vector3(2.6, 3.4, 0.2), Vector3(-1.9, 1.5, 7.6), BETON)
	_huelle(Vector3(2.6, 3.4, 0.2), Vector3(1.9, 1.5, 7.6), BETON)
	_huelle(Vector3(1.2, 1.1, 0.2), Vector3(0, 2.85, 7.6), BETON)
	_huelle(Vector3(2.8, 0.2, 14.8), Vector3(0, -0.1, 15.0), BETON)
	_huelle(Vector3(2.8, 0.2, 14.8), Vector3(0, 3.0, 15.0), BETON)
	_huelle(Vector3(0.2, 3.1, 14.8), Vector3(-1.3, 1.45, 15.0), BETON)
	_huelle(Vector3(0.2, 3.1, 14.8), Vector3(1.3, 1.45, 15.0), BETON)
	_huelle(Vector3(2.8, 3.1, 0.2), Vector3(0, 1.45, 22.5), BETON)

	# Tuerrahmen zur Schachtkammer und zum Gang
	for tz in [2.4, 7.6]:
		_box(Vector3(0.12, 2.3, 0.25), Vector3(-0.66, 1.15, tz), EISEN)
		_box(Vector3(0.12, 2.3, 0.25), Vector3(0.66, 1.15, tz), EISEN)
		_box(Vector3(1.44, 0.12, 0.25), Vector3(0, 2.34, tz), EISEN)

	# Gang: Rohre, Warnstreifen, Lampen, Schild, Tuer am Ende
	for sx in [-0.95, 0.95]:
		var rr := _zyl(0.09, 14.8, Vector3(sx, 2.6, 15.0), ROST)
		rr.rotation_degrees.x = 90.0
	for sx in [-1.19, 1.19]:
		_box(Vector3(0.02, 0.15, 14.4), Vector3(sx, 0.3, 15.0), Color(1, 1, 1), null, false, "warn")
	for lz in [10.0, 14.5, 19.0]:
		_gang_lampe(Vector3(0, 2.85, lz), 4.5)
	var gschild := Label3D.new()
	gschild.text = "SEKTOR 41  >>>"
	gschild.font_size = 48
	gschild.pixel_size = 0.0022
	gschild.modulate = Color(1.0, 0.8, 0.3)
	gschild.rotation_degrees.y = 90.0
	gschild.position = Vector3(-1.18, 1.8, 17.0)
	add_child(gschild)
	_box(Vector3(1.0, 2.2, 0.05), Vector3(0, 1.1, 22.38), EISEN)
	_box(Vector3(0.3, 0.3, 0.06), Vector3(0, 1.7, 22.35), AMBER, null, true)

	# Vorraum: Lampe, Spinde, Schwarzes Brett
	_gang_lampe(Vector3(0, 2.95, 5.5), 3.5)
	for i in 4:
		_box(Vector3(0.6, 2.0, 0.55), Vector3(-2.7, 1.0, 3.0 + i * 0.6), Color(0.22, 0.3, 0.27))
	_box(Vector3(0.04, 0.7, 1.0), Vector3(-2.97, 1.7, 6.5), Color(0.45, 0.3, 0.15))
	var brett := Label3D.new()
	brett.text = "ANSCHLAG\nKEINE PAUSEN\nIN DER SCHICHT"
	brett.font_size = 30
	brett.pixel_size = 0.0014
	brett.modulate = Color(0.1, 0.08, 0.06)
	brett.outline_size = 0
	brett.rotation_degrees.y = 90.0
	brett.position = Vector3(-2.94, 1.7, 6.5)
	add_child(brett)

	# Terminal an der rechten Wand
	_box(Vector3(0.9, 0.75, 1.5), Vector3(2.55, 0.375, 5.0), EISEN)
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


# ---------- Intro: Gang, Vorraum, Terminal ----------

func _intro_kamera() -> void:
	var pos := Vector3(0, 1.5, -0.8)
	var yw := 0.0
	var pt := 0.0
	var bob := sin(t_anim * 7.0) * 0.025
	if phase == -1:
		pos = VCR_O + Vector3(sin(t_anim * 0.3) * 0.04, 1.25, 1.35)
		pt = -0.32
	elif phase == -7:
		var f := smoothstep(0.0, 1.0, clampf((phase_t - 1.6) / 1.2, 0.0, 1.0))
		pos = VCR_O + Vector3(0, lerpf(1.25, 1.2, f), lerpf(1.35, 0.75, f))
		pt = lerpf(-0.32, -0.1, f)
	elif phase == 5:
		var f := smoothstep(0.0, 1.0, clampf(phase_t / 1.0, 0.0, 1.0))
		pos = VCR_O + Vector3(0, lerpf(1.2, 1.25, f), lerpf(0.75, 1.35, f))
		pt = lerpf(-0.1, -0.32, f)
	elif phase == 6:
		pos = VCR_O + Vector3(0, 1.25, 1.35)
		pt = -0.32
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
	kamera.position = pos
	kamera.basis = Basis.from_euler(Vector3(pt, yw, 0.0))


func _schritte_gehen(delta: float) -> void:
	fuss_t -= delta
	if fuss_t <= 0.0:
		fuss_p.pitch_scale = randf_range(0.8, 1.0)
		fuss_p.play()
		fuss_t = 0.45


func _enter(k: InputEventKey) -> bool:
	return k.pressed and not k.echo and (k.physical_keycode == KEY_ENTER or k.physical_keycode == KEY_KP_ENTER)


func _term_basis() -> String:
	return Texte.terminal(term_seite, spitzname)


func _term_anzeigen() -> void:
	var basis_text := _term_basis()
	var n := int(term_t * 70.0)
	var t := basis_text.substr(0, n)
	if term_seite == 0 and n >= basis_text.length():
		t += spitzname.to_upper() + ("_" if int(t_anim * 2.0) % 2 == 0 else " ")
	term_label.text = t


func _terminal_taste(k: InputEventKey) -> void:
	if not k.pressed:
		return
	var voll := term_t * 70.0 >= _term_basis().length()
	if _enter(k):
		if not voll:
			term_t = 9999.0
		else:
			if term_seite == 0:
				spitzname = spitzname.strip_edges()
				Engine.set_meta("spitzname", spitzname)
			term_seite += 1
			term_t = 0.0
			klack_p.play()
			if term_seite >= 4:
				term_label.text = "ANGEMELDET.\nSCHICHT BEGINNT."
				phase = -5
				phase_t = 0.0
	elif term_seite == 0 and voll:
		if k.keycode == KEY_BACKSPACE:
			spitzname = spitzname.substr(0, spitzname.length() - 1)
			ratsche_p.play()
		elif k.unicode >= 32 and k.unicode != 127 and spitzname.length() < 14:
			spitzname += char(k.unicode)
			ratsche_p.play()


# ---------- Naechte und Zwischensequenz ----------

func _nacht_start() -> void:
	quote = QUOTEN[nacht - 1]
	var alle := ["radio", "thermos", "stechkarte", "spiegel"]
	alle.shuffle()
	anomalien = alle.slice(0, [1, 2, 4][nacht - 1])  # Nacht 1: eine, Nacht 2: zwei, Nacht 3: alle
	fertig = false
	zeit = 0.0
	winde = 0.0
	druck = 100.0
	kisten = 0
	gesperrt = false
	klopft = 0.0
	gehorcht = 0.0
	naechstes_klopfen = 12.0
	ueberhoert = 0
	gehoert_nacht = 0
	klopf_zaehler = 0
	wdh = 0
	meldung = ""
	meldung_zeit = 0.0
	uhr_offset = 0
	radio_gespielt = false
	nachsatz = false
	impuls = 0.0
	schritt_t = 20.0
	lausch_f = 0.0
	kiste_y = -6.0
	kiste.position.y = -6.0
	figur.visible = false
	karte_node.visible = _hat("stechkarte")
	karte_datum.text = "%02d.10" % (13 + nacht)


func _naechste_nacht() -> void:
	vorher_gehoert = gehoert_nacht
	nacht += 1
	_nacht_start()
	abdeckung.visible = false
	abdeckung.color = Color(0, 0, 0, 0.8)
	ende.visible = false
	phase = 0
	phase_t = 0.0


func _zwischen_start() -> void:
	phase = 4
	seq_t = 0.0
	seq_text = _zwischen_text()
	abdeckung.color = Color(0, 0, 0, 1)
	ende.text = ""


func _zwischen_text() -> String:
	return _mit_namen(Texte.zwischen(nacht, gehoert_nacht, kisten >= quote))


func _rekorder_szene() -> void:
	# Tisch mit Fernseher und Videorekorder, weit weg von der Kammer
	var o := VCR_O
	var dunkel := Color(0.02, 0.02, 0.02)
	_huelle(Vector3(6.0, 0.2, 6.0), o + Vector3(0, -0.1, 0), BETON)
	_huelle(Vector3(6.0, 3.0, 0.2), o + Vector3(0, 1.5, -1.2), BETON)
	_box(Vector3(2.0, 0.06, 0.9), o + Vector3(0, 0.77, 0), Color(1, 1, 1), null, false, "holz")
	for lx in [-0.9, 0.9]:
		for lz in [-0.35, 0.35]:
			_box(Vector3(0.06, 0.74, 0.06), o + Vector3(lx, 0.37, lz), EISEN)
	# Fernseher
	_box(Vector3(0.7, 0.55, 0.5), o + Vector3(0, 1.1, -0.25), Color(0.2, 0.18, 0.15))
	tv_schirm = _box(Vector3(0.5, 0.4, 0.02), o + Vector3(0, 1.1, 0.01), Color(0.05, 0.07, 0.06), null, true)
	# Videorekorder mit Kassettenschlitz, Tasten und Anzeige
	_box(Vector3(0.52, 0.1, 0.34), o + Vector3(0, 0.85, 0.2), Color(0.14, 0.14, 0.15))
	_box(Vector3(0.4, 0.025, 0.02), o + Vector3(0, 0.88, 0.372), dunkel)
	_box(Vector3(0.14, 0.03, 0.01), o + Vector3(0.14, 0.835, 0.372), dunkel)
	for i in 4:
		_box(Vector3(0.04, 0.015, 0.01), o + Vector3(-0.2 + i * 0.06, 0.835, 0.372), Color(0.3, 0.3, 0.3))
	vcr_anzeige = Label3D.new()
	vcr_anzeige.text = "--:--"
	vcr_anzeige.font_size = 24
	vcr_anzeige.pixel_size = 0.0008
	vcr_anzeige.outline_size = 0
	vcr_anzeige.modulate = Color(1.6, 1.0, 0.3)
	vcr_anzeige.position = o + Vector3(0.14, 0.835, 0.38)
	add_child(vcr_anzeige)
	# Licht
	var lampe := OmniLight3D.new()
	lampe.position = o + Vector3(0.7, 1.8, 1.0)
	lampe.light_color = Color(1.0, 0.8, 0.55)
	lampe.light_energy = 1.0
	lampe.omni_range = 5.0
	add_child(lampe)
	tv_licht = OmniLight3D.new()
	tv_licht.position = o + Vector3(0, 1.1, 0.5)
	tv_licht.light_color = Color(0.6, 0.8, 0.9)
	tv_licht.light_energy = 0.0
	tv_licht.omni_range = 2.2
	add_child(tv_licht)
	# Kassette
	kassette = Node3D.new()
	add_child(kassette)
	_box(Vector3(0.19, 0.025, 0.105), Vector3.ZERO, Color(0.05, 0.05, 0.06), kassette)
	_box(Vector3(0.13, 0.003, 0.07), Vector3(0, 0.0135, 0.005), Color(0.85, 0.82, 0.7), kassette)
	_box(Vector3(0.05, 0.003, 0.025), Vector3(0, 0.0135, -0.035), Color(0.1, 0.1, 0.12), kassette)
	var etikett := Label3D.new()
	etikett.text = "SCHACHT 9\n14.10.1987"
	etikett.font_size = 28
	etikett.pixel_size = 0.0007
	etikett.outline_size = 0
	etikett.modulate = Color(0.1, 0.08, 0.06)
	etikett.rotation_degrees.x = -90.0
	etikett.position = Vector3(0, 0.016, 0.005)
	kassette.add_child(etikett)


func _vcr_animieren() -> void:
	var o := VCR_O
	var tv_an := 0.0
	var anz := ""
	var kp := o + Vector3(0, 0.9, 0.75)
	var krot := -8.0
	var ksc := 1.0
	var kvis := false
	var sx := 1.0
	var sy := 1.0
	if phase == -1:
		kvis = true
		kp.y += sin(t_anim * 1.6) * 0.012
		tv_an = 0.5
		anz = "--:--"
	elif phase == -7:
		kvis = true
		var f1 := smoothstep(0.0, 1.0, clampf(phase_t / 0.5, 0.0, 1.0))
		var f2 := smoothstep(0.0, 1.0, clampf((phase_t - 0.5) / 1.1, 0.0, 1.0))
		kp = o + Vector3(0, lerpf(0.9, 0.885, f1), lerpf(0.75, 0.22, f2))
		krot = lerpf(-8.0, 0.0, f1)
		tv_an = 0.5 if phase_t < 1.7 else 1.0
		anz = "--:--" if phase_t < 1.6 else ("LOAD" if phase_t < 2.1 else "PLAY")
	elif phase == 5:
		var t := phase_t
		kvis = t < 3.6
		kp = o + Vector3(0, 0.885, 0.22)
		krot = 0.0
		tv_an = 1.0 if t < 2.6 else 0.0
		anz = "PLAY" if t < 0.8 else ("STOP" if t < 1.4 else "EJECT")
		var fa := smoothstep(0.0, 1.0, clampf((t - 1.4) / 0.9, 0.0, 1.0))
		kp.z = lerpf(0.22, 0.62, fa)
		var fb := smoothstep(0.0, 1.0, clampf((t - 2.3) / 1.3, 0.0, 1.0))
		kp = kp.lerp(o + Vector3(0.1, 1.25, 1.25), fb)
		krot = lerpf(0.0, -40.0, fb)
		ksc = lerpf(1.0, 1.6, fb)
		sy = 1.0 - smoothstep(0.0, 1.0, clampf((t - 1.8) / 0.5, 0.0, 1.0))
		sx = 1.0 - smoothstep(0.0, 1.0, clampf((t - 2.3) / 0.3, 0.0, 1.0))
		if t >= 3.4:
			anz = ""
	kassette.visible = kvis
	kassette.position = kp
	kassette.rotation_degrees.x = krot
	kassette.scale = Vector3(ksc, ksc, ksc)
	vcr_anzeige.text = anz
	tv_schirm.visible = tv_an > 0.0
	tv_schirm.scale = Vector3(maxf(sx, 0.02), maxf(sy, 0.02), 1.0)
	var g := randf_range(0.2, 0.55) * tv_an
	(tv_schirm.material_override as ShaderMaterial).set_shader_parameter("farbe", Color(g, g, g * 1.05))
	tv_licht.light_energy = tv_an * 0.8


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and phase >= 0:
		var m := event as InputEventMouseMotion
		yaw = clampf(yaw - m.relative.x * 0.0025, -1.5, 1.5)
		pitch = clampf(pitch - m.relative.y * 0.0025, -0.6, 0.45)
	elif event is InputEventMouseButton and phase >= 0:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey:
		var k := event as InputEventKey
		if phase == -4:
			_terminal_taste(k)
		elif _enter(k) and phase == -1:
			intro_box.visible = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			phase = -7
			phase_t = 0.0
			klack_p.play()
		elif _enter(k) and phase == 3 and nacht < 3:
			_zwischen_start()
		elif _enter(k) and phase == 3 and nacht == 3 and nachsatz:
			phase = 5
			phase_t = 0.0
			abdeckung.visible = false
			ende.visible = false
			impuls = 1.0
		elif _enter(k) and phase == 4:
			seq_t = 99999.0
		elif k.pressed and k.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif k.pressed and k.physical_keycode == KEY_R and phase == 6:
			Engine.set_meta("neustart", true)
			get_tree().reload_current_scene()


# ---------- Spiellogik ----------

func _process(delta: float) -> void:
	t_anim += delta
	if phase < 0:
		_intro(delta)
	elif not fertig:
		_spiel(delta)
	else:
		_abspann(delta)
	_animiere(delta)
	_anzeige()


func _intro(delta: float) -> void:
	phase_t += delta
	if phase == -7:
		# Band wird eingelegt: Kassette greift, Laufwerk zieht sie ein, Rekorder surrt
		var t0 := phase_t - delta
		if t0 < 0.5 and phase_t >= 0.5:
			ratsche_p.play()
		if t0 < 1.6 and phase_t >= 1.6:
			klonk_p.play()
			surr_p.play()
		if phase_t >= 2.8:
			phase = -2
			phase_t = 0.0
			abdeckung.color = Color(0, 0, 0, 1)
			abdeckung.visible = true
			ende.text = "PLAY >"
			ende.visible = true
	elif phase == -2:
		if phase_t >= 1.8:
			phase = -3
			phase_t = 0.0
			abdeckung.visible = false
			abdeckung.color = Color(0, 0, 0, 0.8)
			ende.visible = false
	elif phase == -3:
		_schritte_gehen(delta)
		if phase_t >= 7.0:
			phase = -6
			phase_t = 0.0
	elif phase == -6:
		if phase_t >= 1.8:
			phase = -4
			phase_t = 0.0
			term_seite = 0
			term_t = 0.0
	elif phase == -4:
		term_t += delta
		_term_anzeigen()
	elif phase == -5:
		if phase_t > 1.2:
			_schritte_gehen(delta)
		if phase_t >= 3.8:
			phase = 0
			phase_t = 0.0


func _spiel(delta: float) -> void:
	zeit += delta
	meldung_zeit = maxf(meldung_zeit - delta, 0.0)
	horcht = Input.is_physical_key_pressed(KEY_Q)
	# Q: Du gehst zum Rohr (0,8 s hin, 0,8 s zurueck). Gehorcht wird nur direkt am Rohr.
	lausch_f = move_toward(lausch_f, 1.0 if horcht else 0.0, delta / 0.8)
	kurbelt = false
	pumpt = false

	druck -= (DRUCK_HORCHEN if horcht else DRUCK_NORMAL) * delta
	if not horcht:
		gehorcht = 0.0
	if not horcht and lausch_f <= 0.0:
		if Input.is_physical_key_pressed(KEY_F):
			pumpt = true
			druck = minf(druck + PUMPE * delta, 100.0)
		elif Input.is_physical_key_pressed(KEY_SPACE) and not gesperrt and druck >= 25.0:
			kurbelt = true
			winde += delta
			if winde >= KISTENZEIT:
				winde = 0.0
				kisten += 1
				klack_p.play()
	if druck <= 0.0:
		druck = 0.0
		gesperrt = true
	elif gesperrt and druck >= 40.0:
		gesperrt = false

	naechstes_klopfen -= delta
	if naechstes_klopfen <= 0.0 and klopft <= 0.0:
		_klopfen()

	if klopft > 0.0:
		klopft -= delta
		# Das Klopfen wiederholt sich zweimal, leiser
		if wdh < 2 and klopft <= ANTWORTFENSTER - 3.0 * (wdh + 1.0):
			wdh += 1
			ton.volume_db -= 3.0
			ton.play()
		if horcht:
			gehorcht += delta
		if gehorcht >= HORCHZEIT:
			_botschaft()
		elif klopft <= 0.0:
			ueberhoert += 1

	# Schritte ueber der Decke, haeufiger je mehr man ueberhoert hat
	schritt_t -= delta
	if schritt_t <= 0.0 and zeit > 20.0 and klopft <= 0.0:
		schritt_p.play()
		schritt_t = randf_range(14.0, 26.0) / (1.0 + ueberhoert * 0.25)

	# Anomalie: das Radio meldet ein Unglueck, mit dem Datum von naechster Woche
	if _hat("radio") and not radio_gespielt and zeit >= 70.0 and meldung_zeit <= 0.0:
		radio_gespielt = true
		meldung = "Radio: ... Grubenunglück in Sektor 14 ... am 21. Oktober ..."
		meldung_zeit = 8.0
		impuls = 0.6

	if zeit >= SCHICHTDAUER:
		_ende()


func _klopfen() -> void:
	var f := zeit / SCHICHTDAUER
	ton.stream = Klang.klopfton(RHYTHMEN.pick_random())
	ton.volume_db = lerpf(6.0, -4.0, f) - (nacht - 1) * 2.0  # wird mit der Zeit und mit den Naechten leiser
	wdh = 0
	ton.play()
	klopft = ANTWORTFENSTER
	gehorcht = 0.0
	klopf_zaehler += 1
	figur.visible = true
	if klopf_zaehler == 1 and nacht == 1:
		meldung = "Das Klopfen kommt aus dem Rohr links. Halte Q: Du gehst hin und lauschst."
		meldung_zeit = 9.0
	naechstes_klopfen = randf_range(lerpf(18.0, 12.0, f), lerpf(30.0, 20.0, f))


func _mit_namen(t: String) -> String:
	if spitzname == "":
		return t.replace(", {n}", "").replace("{n}, ", "").replace("{n}", "du")
	return t.replace("{n}", spitzname)


func _botschaft() -> void:
	meldung = _mit_namen(Texte.botschaft(nacht, gehoert_nacht, vorher_gehoert))
	meldung_zeit = 7.0
	gehoert += 1
	gehoert_nacht += 1
	klopft = 0.0
	gehorcht = 0.0
	uhr_offset -= randi_range(180, 600)  # die Uhr springt zurueck
	impuls = 1.0


func _ende() -> void:
	fertig = true
	kurbelt = false
	pumpt = false
	horcht = false
	ende_sek = 22 * 3600 + 40 * 60 + int(zeit) + uhr_offset
	ueberhoert_ges += ueberhoert
	kisten_ges += kisten
	if kisten >= quote:
		quoten_ok += 1
	# Beim Rueckspulen hoerst du, was du ueberhoert hast
	unheard.clear()
	for i in ueberhoert:
		var idx := gehoert_nacht + i
		if idx < Texte.anzahl(nacht):
			unheard.append(_mit_namen(Texte.botschaft(nacht, idx, vorher_gehoert)))
	rewind_dauer = 4.5 + 1.8 * unheard.size()
	phase = 1
	phase_t = 0.0
	rewind_idx = -1
	meldung_zeit = 0.0
	_ende_text()


func _ende_text() -> void:
	var korb := "Der Korb ist leer."
	var wert := ueberhoert if nacht < 3 else ueberhoert_ges
	var s1 := 4 if nacht < 3 else 8
	var s2 := 2 if nacht < 3 else 3
	if wert >= s1:
		korb = "Im Korb: ein Kinderschuh.\nEine Tasse Kaffee, längst kalt."
	elif wert >= s2:
		korb = "Im Korb: ein ungeöffneter Brief."
	var q := "Quote erfüllt." if kisten >= quote else "Quote verfehlt."
	if nacht < 3:
		ende.text = "NACHT %d VON 3\n\n%s\n\n%s\nKisten: %d / %d\nBeantwortet: %d\nUnbeantwortet: %d\n\n[ENTER]  weiter" % [
			nacht, korb, q, kisten, quote, gehoert_nacht, ueberhoert]
	else:
		ende.text = "NACHT 3 VON 3\n\n%s\n\n%s\nKisten: %d / %d\n\nGESAMT\nQuoten erfüllt: %d / 3\nBeantwortet: %d\nUnbeantwortet: %d" % [
			korb, q, kisten, quote, quoten_ok, gehoert, ueberhoert_ges]


func _abspann(delta: float) -> void:
	phase_t += delta
	if phase == 1:
		var idx := floori((phase_t - 1.0) / 1.8)
		if idx != rewind_idx:
			rewind_idx = idx
			if idx >= 0 and idx < unheard.size():
				ton.stream = Klang.klopfton(RHYTHMEN[idx % RHYTHMEN.size()])
				ton.volume_db = -4.0
				ton.play()
		winde = (1.0 - fposmod(phase_t * 0.7, 1.0)) * KISTENZEIT
		if phase_t >= rewind_dauer:
			phase = 2
			phase_t = 0.0
			rausch.play()
	elif phase == 2:
		if phase_t >= 1.6:
			phase = 3
			phase_t = 0.0
			rausch.stop()
			klack_p.play()
			abdeckung.visible = true
			ende.visible = true
	elif phase == 3:
		if nacht == 3 and not nachsatz and phase_t >= 5.0:
			nachsatz = true
			ende.text += "\n\n" + _mit_namen(Texte.NACHSATZ) + "\n\n[ENTER]  Band entnehmen"
	elif phase == 4:
		seq_t += delta
		ende.text = seq_text.substr(0, int(seq_t * 28.0))
		if seq_t >= seq_text.length() / 28.0 + 3.0:
			_naechste_nacht()
	elif phase == 5:
		# Band wird ausgeworfen und herausgenommen, der Fernseher geht aus
		var t0 := phase_t - delta
		if t0 < 1.4 and phase_t >= 1.4:
			klonk_p.play()
		if t0 < 2.4 and phase_t >= 2.4:
			ratsche_p.play()
		if phase_t >= 4.4:
			phase = 6
			phase_t = 0.0
			ende.text = "ENDE DER AUFNAHME\n\n[R]  Neustart"
			ende.visible = true


# ---------- Darstellung ----------

func _animiere(delta: float) -> void:
	# Kamera: Blick mit der Maus, beim Lauschen schwenkt sie zum Rohr links
	if phase != 0:
		lausch_f = move_toward(lausch_f, 0.0, delta / 0.5)
	var lf := smoothstep(0.0, 1.0, lausch_f)
	var b_blick := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var b_rohr := Basis.from_euler(Vector3(-0.35, PI / 2.0, 0.0))
	kamera.basis = b_blick.slerp(b_rohr, lf)
	kamera.position = Vector3(0, 1.5, -0.8).lerp(Vector3(-2.2, 0.85, -1.0), lf)
	if phase <= -3 or phase == -1 or phase >= 5:
		_intro_kamera()
	if phase < 0:
		for l in gang_lichter:
			(l as OmniLight3D).light_energy = 0.9 if randf() > 0.03 else 0.25
	_vcr_animieren()
	var gm := -25.0 if phase == 1 else 1.0
	for g in zahnraeder:
		g[0].rotate_z(g[1] * delta * gm)
	if kurbelt:
		kurbel.rotate_z(-4.0 * delta)
	if pumpt:
		ventil.rotate_z(-3.0 * delta)
	if phase == 1:
		kurbel.rotate_z(10.0 * delta)
		ventil.rotate_z(8.0 * delta)
	nadel.rotation.z = deg_to_rad(lerpf(120.0, -120.0, clampf(druck / 100.0, 0.0, 1.0)))

	var ziel := lerpf(-6.0, 2.0, winde / KISTENZEIT)
	kiste_y = move_toward(kiste_y, ziel, 12.0 * delta)
	kiste.position.y = kiste_y
	(seil.mesh as CylinderMesh).height = 14.0 - kiste_y
	seil.position.y = (14.0 + kiste_y) / 2.0
	gewicht.position.y = 9.0 - (kiste_y + 6.0) * 0.9

	# Licht flackert staerker, je mehr man ueberhoert hat und waehrend es klopft
	var flackern := 0.02 + 0.04 * ueberhoert
	if klopft > 0.0:
		flackern += 0.25
	if randf() < flackern * delta * 10.0:
		licht.light_energy = randf_range(0.2, 0.8) * LICHT
	else:
		licht.light_energy = lerpf(licht.light_energy, LICHT, 0.3)

	lampe_mat.set_shader_parameter("emission_staerke", 4.0 if (gesperrt and int(t_anim * 4.0) % 2 == 0) else 0.3)

	_figur_animieren(delta)
	thermos2.visible = _hat("thermos") and kisten >= 4

	# Winde: weiche Ratschenklicks, ein schwerer Klonk je Umdrehung, dazu Seilreibung
	if kurbelt:
		kurbel_w += 4.0 * delta
		if kurbel_w >= TAU / 12.0:
			kurbel_w -= TAU / 12.0
			klick_n += 1
			if klick_n % 12 == 0:
				klonk_p.play()
			else:
				ratsche_p.play()
	reib_p.volume_db = lerpf(reib_p.volume_db, -24.0 if kurbelt else -60.0, 8.0 * delta)
	var fov_ziel := 72.0
	if Input.is_physical_key_pressed(KEY_E):
		fov_ziel = 36.0
	if phase == -4:
		fov_ziel = 46.0
	kamera.fov = lerpf(kamera.fov, fov_ziel, 1.0 - exp(-8.0 * delta))
	zisch.volume_db = lerpf(zisch.volume_db, -12.0 if pumpt else -60.0, 10.0 * delta)
	brumm.pitch_scale = 3.0 if phase == 1 else 1.0
	var brumm_ziel := -10.0
	if phase == 2:
		brumm_ziel = -30.0
	elif klopft > 0.0:
		brumm_ziel = -18.0  # leiser, damit das Klopfen durchkommt
	brumm.volume_db = lerpf(brumm.volume_db, brumm_ziel, 6.0 * delta)

	var basis := minf(0.05 + ueberhoert * 0.03, 0.3)
	if klopft > 0.0:
		basis += 0.12
	if horcht and klopft > 0.0:
		basis += 0.3 * gehorcht / HORCHZEIT
	if phase == -1:
		basis = 0.25
	elif phase == -2:
		basis = 0.9
	elif phase <= -3:
		basis = 0.12
	elif phase == 1:
		basis = 0.6
	elif phase == 2:
		basis = 1.0
	elif phase == 3:
		basis = 0.5
	elif phase == 4:
		basis = 0.35
	elif phase == 5:
		basis = 0.3
	elif phase == 6:
		basis = 0.15
	impuls = maxf(impuls - delta * 0.7, 0.0)
	stoerung = lerpf(stoerung, clampf(basis + impuls, 0.0, 1.0), 0.1)
	vhs_mat.set_shader_parameter("stoerung", stoerung)
	var s_ziel := 0.0
	if phase == 2 or (phase == -2 and phase_t < 1.2):
		s_ziel = 1.0
	elif phase == -2:
		s_ziel = 0.3
	schnee = lerpf(schnee, s_ziel, 0.25)
	vhs_mat.set_shader_parameter("zeit", t_anim)
	vhs_mat.set_shader_parameter("schnee", schnee)


# Haltung der Silhouette: sitzt, steht (beim Klopfen) und spiegelt dich (Anomalie)
func _figur_animieren(delta: float) -> void:
	var hip := 0.55
	var bein := -90.0
	var knie := 90.0
	var lean := 6.0
	var arm_l := -20.0
	var arm_r := -20.0
	var ell_l := -25.0
	var ell_r := -25.0
	var arm_z := 0.0
	var tempo := 6.0
	var modus := ""
	if _hat("spiegel"):
		if kurbelt:
			modus = "lauschen"
		elif horcht:
			modus = "ziehen"
	if klopft > 0.0 or modus != "":
		hip = 0.93
		bein = 0.0
		knie = 0.0
		lean = 0.0
		arm_l = 0.0
		arm_r = 0.0
		ell_l = -4.0
		ell_r = -4.0
	if modus == "ziehen":
		# Du horchst, er zieht Hand ueber Hand: hoch greifen, Ellbogen anwinkeln, zur Brust ziehen
		zieh_phase += 4.0 * delta
		var wl := 0.5 + 0.5 * sin(zieh_phase)
		var wr := 0.5 - 0.5 * sin(zieh_phase)
		arm_l = lerpf(-150.0, -40.0, wl)
		arm_r = lerpf(-150.0, -40.0, wr)
		ell_l = lerpf(-15.0, -100.0, wl)
		ell_r = lerpf(-15.0, -100.0, wr)
		arm_z = 14.0
		lean = 8.0 + 5.0 * cos(zieh_phase)
		tempo = 14.0
		knoten.position.y = 1.35 + 0.3 * sin(zieh_phase)
	elif modus == "lauschen":
		# Du kurbelst, er legt die Hand ans Glas und lauscht
		lean = 14.0
		arm_r = -85.0
		ell_r = -8.0
	lean += sin(t_anim * 1.4) * 1.5  # Atmen
	var k := 1.0 - exp(-tempo * delta)
	_g("huefte").position.y = lerpf(_g("huefte").position.y, hip, k)
	_g("ober").rotation_degrees.x = lerpf(_g("ober").rotation_degrees.x, lean, k)
	for sfx in ["l", "r"]:
		_g("bein_" + sfx).rotation_degrees.x = lerpf(_g("bein_" + sfx).rotation_degrees.x, bein, k)
		_g("knie_" + sfx).rotation_degrees.x = lerpf(_g("knie_" + sfx).rotation_degrees.x, knie, k)
		var ziel_arm := arm_l if sfx == "l" else arm_r
		var ziel_ell := ell_l if sfx == "l" else ell_r
		var ziel_z := arm_z if sfx == "l" else -arm_z
		_g("arm_" + sfx).rotation_degrees.x = lerpf(_g("arm_" + sfx).rotation_degrees.x, ziel_arm, k)
		_g("arm_" + sfx).rotation_degrees.z = lerpf(_g("arm_" + sfx).rotation_degrees.z, ziel_z, k)
		_g("ell_" + sfx).rotation_degrees.x = lerpf(_g("ell_" + sfx).rotation_degrees.x, ziel_ell, k)


func _anzeige_abspann() -> void:
	schicht_label.text = ""
	untertitel.text = ""
	if phase == 1:
		status.text = "<< REW"
		var f := clampf(phase_t / rewind_dauer, 0.0, 1.0)
		var sek := posmod(int(lerpf(ende_sek, 22 * 3600 + 40 * 60, f)), 86400)
		datum.text = "OKT %d 1987\n%02d:%02d:%02d" % [13 + nacht, floori(sek / 3600.0), floori((sek % 3600) / 60.0), sek % 60]
		if rewind_idx >= 0 and rewind_idx < unheard.size():
			untertitel.text = unheard[rewind_idx]
	else:
		status.text = ""
		datum.text = ""


func _anzeige() -> void:
	if phase < 0:
		status.text = ""
		schicht_label.text = ""
		datum.text = ""
		untertitel.text = ""
		return
	if fertig:
		_anzeige_abspann()
		return
	var st := "PLAY >"
	if gesperrt:
		st += "\nDRUCK ZUSAMMENGEBROCHEN - PUMPEN (F)"
	elif druck < 25.0:
		st += "\nDRUCK ZU NIEDRIG"
	if horcht and klopft > 0.0:
		st += "\nHORCHEN %d%%" % int(gehorcht / HORCHZEIT * 100.0)
	status.text = st

	var rest := maxi(int(SCHICHTDAUER - zeit), 0)
	schicht_label.text = "SCHICHT %02d:%02d\nKISTEN %d / %d" % [floori(rest / 60.0), rest % 60, kisten, quote]

	var sek := posmod(22 * 3600 + 40 * 60 + int(zeit) + uhr_offset, 86400)
	datum.text = "OKT %d 1987\n%02d:%02d:%02d" % [13 + nacht, floori(sek / 3600.0), floori((sek % 3600) / 60.0), sek % 60]

	if meldung_zeit > 0.0:
		untertitel.text = meldung
	elif zeit < 5.0:
		untertitel.text = "NACHT %d   -   QUOTE: %d KISTEN" % [nacht, quote]
	elif zeit < 14.0 and nacht == 1:
		untertitel.text = "LEERTASTE: kurbeln   F: Druck   Q: am Rohr lauschen   E: genauer hinsehen"
	else:
		untertitel.text = ""

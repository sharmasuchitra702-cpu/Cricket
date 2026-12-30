extends Node3D

# name, shirt colour, first names, surnames (all fictional)
const TEAMS = [
 ["India","1e5bd6","Rolet Viren Jaspreet Shubhan Hardin Ravin","Sharma Kohlan Bumar Gilan Pandit Jadeja"],
 ["Australia","f2c500","Trevor Steve Pat Glen Mitch Adam","Heddon Smithers Cumming Maxford Starkey Zamper"],
 ["England","14205c","Joss Harry Ben Joel Mark Adil","Butler Brooks Stoker Rootman Woodley Rashton"],
 ["New Zealand","151515","Kane Devon Tom Trent Matt Rachin","Willis Conrad Latimer Bolton Henley Ravel"],
 ["Pakistan","0b7a3b","Babur Rizwal Shaheer Fakhar Shadab Naseem","Azim Ahsan Afridan Zamani Khaled Shahid"],
 ["Afghanistan","2a7fe0","Rasheed Rahman Gulbad Azmat Noor Ibrahim","Arman Gurbani Naibi Omari Zadran Farooqi"],
 ["Bangladesh","004d33","Shakil Tamim Litton Mustaf Taskin Mehdi","Hasan Iqbar Dasgupta Rahim Ahmed Miraz"],
 ["Zimbabwe","c4161c","Sikander Craig Sean Ryan Blessing Tendai","Razan Ervine Willard Burton Muzara Chatora"],
 ["South Africa","12713d","Quinton Aiden Kagiso David Marco Keshav","Kockan Markman Rabana Millar Jansen Maharan"],
 ["USA","243f9e","Monank Aaron Saurabh Steven Ali Corey","Patil Jonas Netra Taylor Khanna Anders"]]
const BALLS = ["Fast","Medium","Spin","Swing","Good","Full","Yorker","Bouncer"]

var cfg = {"sound": true, "gfx": 1}
var ui: Control
var sun: DirectionalLight3D
var crowd: MultiMeshInstance3D
var noise: AudioStreamPlayer
var ball: MeshInstance3D
var batter: Node3D
var bowler: Node3D
var bat: Node3D
var fielders = []
var homes = []

var me = 0
var opp = 1
var overs = 5
var innings = 1
var bat_team = 0
var target = 0
var runs = 0
var wkts = 0
var balls = 0
var striker = 0
var other = 1
var next_man = 2
var batting = {}
var bowling = {}
var first = {}
var recent = []
var bowl_name = ""

var phase = "idle"
var t = 0.0
var dur = 1.0
var line = 0.0
var bounce_z = 4.0
var height = 0.8
var move = 0.0
var kind = 0
var pending = {}
var stick = Vector2.ZERO
var stick_id = -1
var base: Panel
var knob: Panel
var pads = {}
var score_label: Label
var info: Label

func _ready():
	var f = ConfigFile.new()
	if f.load("user://cfg.ini") == OK:
		cfg.sound = f.get_value("s", "sound", true)
		cfg.gfx = f.get_value("s", "gfx", 1)
	build_world()
	var layer = CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	make_noise()
	apply_settings()
	menu()

# ---------- world ----------
func mat(c):
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	return m

func mesh(parent, m, pos, c):
	var n = MeshInstance3D.new()
	n.mesh = m
	n.position = pos
	n.material_override = mat(c)
	parent.add_child(n)
	return n

func box(parent, size, pos, c):
	var b = BoxMesh.new()
	b.size = size
	return mesh(parent, b, pos, c)

func disc(r, h, y, c):
	var m = CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 64
	return mesh(self, m, Vector3(0, y, 0), c)

func person(pos):
	var p = Node3D.new()
	p.position = pos
	add_child(p)
	var body = CapsuleMesh.new()
	body.radius = 0.25
	body.height = 0.9
	mesh(p, body, Vector3(0, 1.1, 0), Color.WHITE).name = "shirt"
	var head = SphereMesh.new()
	head.radius = 0.17
	head.height = 0.34
	mesh(p, head, Vector3(0, 1.72, 0), Color("b9825a"))
	for x in [-0.13, 0.13]:
		box(p, Vector3(0.16, 0.7, 0.16), Vector3(x, 0.35, 0), Color("333a4d"))
	return p

func dress(p, team):
	p.get_node("shirt").material_override = mat(Color(TEAMS[team][1]))

func build_world():
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("9fd0f5")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c8d4e0")
	env.ambient_light_energy = 0.6
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -35, 0)
	add_child(sun)
	var cam = Camera3D.new()
	cam.position = Vector3(0, 5.5, 19)
	add_child(cam)
	cam.look_at(Vector3(0, 0, -1))
	disc(33.0, 0.1, -0.12, Color.WHITE)
	disc(32.7, 0.1, -0.09, Color("2f8f3a"))
	box(self, Vector3(3, 0.06, 22), Vector3(0, -0.02, 0), Color("c9a66b"))
	for z in [-10.0, 10.0]:
		for x in [-0.15, 0.0, 0.15]:
			box(self, Vector3(0.05, 0.72, 0.05), Vector3(x, 0.36, z), Color("f5e6b8"))
	for i in 24:
		var a = TAU * i / 24.0
		var s = box(self, Vector3(10, 4, 1), Vector3(sin(a) * 38, 1.6, cos(a) * 38), Color("34495e"))
		s.rotation = Vector3(0, a, 0)
		if cos(a) > 0.5:
			s.visible = false
	for x in [-34.0, 34.0]:
		for z in [-28.0, 18.0]:
			box(self, Vector3(0.5, 16, 0.5), Vector3(x, 8, z), Color("888888"))
			box(self, Vector3(3, 1.5, 0.4), Vector3(x, 16, z), Color("ffffdd"))
	crowd = MultiMeshInstance3D.new()
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var seat = BoxMesh.new()
	seat.size = Vector3(0.4, 0.6, 0.4)
	mm.mesh = seat
	mm.instance_count = 1400
	for i in 1400:
		var a = randf_range(PI * 0.34, PI * 1.66)
		var row = randi() % 5
		var r = 34.0 + row * 0.7
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(sin(a) * r, 1.0 + row * 0.8, cos(a) * r)))
		mm.set_instance_color(i, Color.from_hsv(randf(), 0.7, 0.9))
	crowd.multimesh = mm
	var cm = StandardMaterial3D.new()
	cm.vertex_color_use_as_albedo = true
	crowd.material_override = cm
	add_child(crowd)
	for p in [[-12,-4],[12,-4],[-7,-18],[8,-19],[-24,-8],[24,-6],[-18,12],[18,11],[0,-27]]:
		var v = Vector3(p[0], 0, p[1])
		homes.append(v)
		fielders.append(person(v))
	fielders.append(person(Vector3(0, 0, 12)))
	homes.append(Vector3(0, 0, 12))
	batter = person(Vector3(-0.65, 0, 9.3))
	bat = Node3D.new()
	bat.position = Vector3(0.3, 1.1, 0)
	batter.add_child(bat)
	box(bat, Vector3(0.13, 0.85, 0.07), Vector3(0.1, -0.5, 0), Color("e0b978"))
	bowler = person(Vector3(0.6, 0, -16))
	person(Vector3(0.9, 0, -9))
	var sm = SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.22
	ball = mesh(self, sm, Vector3(0, -5, 0), Color("b3121b"))

func make_noise():
	var data = PackedByteArray()
	var n = 22050 * 4
	data.resize(n * 2)
	var v = 0.0
	for i in n:
		v = v * 0.9 + randf_range(-1.0, 1.0) * 0.1
		var swell = 0.75 + 0.25 * sin(TAU * 3.0 * i / n)
		data.encode_s16(i * 2, int(clamp(v * swell * 2.0, -1.0, 1.0) * 20000))
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	noise = AudioStreamPlayer.new()
	noise.stream = w
	noise.volume_db = -14
	add_child(noise)

func cheer():
	noise.volume_db = 0
	create_tween().tween_property(noise, "volume_db", -14.0, 3.0)

func apply_settings():
	get_viewport().scaling_3d_scale = [0.6, 0.8, 1.0][cfg.gfx]
	sun.shadow_enabled = cfg.gfx == 2
	crowd.multimesh.visible_instance_count = [250, 700, 1400][cfg.gfx]
	if cfg.sound and not noise.playing:
		noise.play()
	elif not cfg.sound:
		noise.stop()
	var f = ConfigFile.new()
	f.set_value("s", "sound", cfg.sound)
	f.set_value("s", "gfx", cfg.gfx)
	f.save("user://cfg.ini")

# ---------- menus ----------
func clear():
	for c in ui.get_children():
		ui.remove_child(c)
		c.queue_free()
	pads = {}
	stick = Vector2.ZERO
	stick_id = -1

func style(c, col):
	var s = StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(16)
	s.border_color = Color("3f8cff")
	s.set_border_width_all(2)
	for k in ["normal", "hover", "pressed", "panel"]:
		c.add_theme_stylebox_override(k, s)

func label(parent, text, size):
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l

func button(parent, text, action, size = Vector2(360, 80), col = Color("12285aee")):
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", 28)
	style(b, col)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func screen(title, columns = 1):
	clear()
	phase = "idle"
	var bg = ColorRect.new()
	bg.color = Color(0.02, 0.05, 0.15, 0.72)
	ui.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center = CenterContainer.new()
	ui.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	center.add_child(v)
	label(v, title, 46)
	var g = GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	v.add_child(g)
	return g

func menu():
	var g = screen("RICKLE CRICKET", 2)
	button(g, "QUICK PLAY", pick_team.bind(true), Vector2(520, 240), Color("0d63d6ee"))
	button(g, "SETTINGS", settings, Vector2(300, 240))
	label(g.get_parent(), "Developer - Rohit and Claude", 22)

func settings():
	var g = screen("SETTINGS")
	button(g, "Sound: " + ("ON" if cfg.sound else "OFF"), func():
		cfg.sound = not cfg.sound
		apply_settings()
		settings())
	for i in 3:
		var mark = "  ✓" if cfg.gfx == i else ""
		button(g, "Graphics: " + ["Low", "Medium", "High"][i] + mark, func():
			cfg.gfx = i
			apply_settings()
			settings())
	button(g, "BACK", menu)

func pick_team(mine):
	var g = screen("APNI TEAM CHUNO" if mine else "OPPONENT CHUNO", 5)
	for i in TEAMS.size():
		if not mine and i == me:
			continue
		button(g, TEAMS[i][0], chose_team.bind(i, mine), Vector2(230, 130), Color(TEAMS[i][1]).darkened(0.2))

func chose_team(i, mine):
	if mine:
		me = i
		pick_team(false)
		return
	opp = i
	var g = screen("OVERS - Wankhede, Morning", 5)
	for o in [5, 10, 15, 20, 50]:
		button(g, str(o), toss.bind(o), Vector2(150, 110))

func toss(o):
	overs = o
	var g = screen("TOSS", 2)
	for c in ["Heads", "Tails"]:
		button(g, c, flip.bind(c))

func flip(call_side):
	var g = screen("Coin hawa mein...")
	var coin = label(g, "H", 90)
	for i in 14:
		coin.text = "T" if i % 2 else "H"
		await get_tree().create_timer(0.1).timeout
	var side = ["Heads", "Tails"][randi() % 2]
	if side == call_side:
		var c = screen(side + "! Aap toss jeet gaye", 2)
		button(c, "BAT FIRST", start_match.bind(me))
		button(c, "BOWL FIRST", start_match.bind(opp))
	else:
		var bats = randi() % 2 == 0
		var c = screen(side + "! " + TEAMS[opp][0] + (" batting karega" if bats else " bowling karega"))
		button(c, "MATCH SHURU", start_match.bind(opp if bats else me))

# ---------- match ----------
func player(team, i):
	var a = TEAMS[team][2].split(" ")
	var b = TEAMS[team][3].split(" ")
	return a[i % 6] + " " + b[(i + i / 6) % 6]

func start_match(team):
	innings = 1
	target = 0
	start_innings(team)

func start_innings(team):
	bat_team = team
	runs = 0
	wkts = 0
	balls = 0
	striker = 0
	other = 1
	next_man = 2
	batting = {}
	bowling = {}
	recent = []
	var field_team = opp if team == me else me
	dress(batter, team)
	dress(bowler, field_team)
	for f in fielders:
		dress(f, field_team)
	hud()
	next_ball()

func pad(key, text, pos, size, col):
	var p = Button.new()
	p.text = text
	p.add_theme_font_size_override("font_size", 26)
	style(p, col)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(p)
	p.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	p.position = ui.size + pos
	p.size = size
	pads[key] = p

func circle(pos, d, col):
	var p = Panel.new()
	style(p, col)
	p.get_theme_stylebox("panel").set_corner_radius_all(d / 2)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(p)
	p.position = pos
	p.size = Vector2(d, d)
	return p

func hud():
	clear()
	score_label = label(ui, "", 28)
	score_label.position = Vector2(20, 12)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info = label(ui, "", 40)
	info.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	info.offset_top = 170
	base = circle(Vector2(50, ui.size.y - 270), 220, Color(0, 0, 0, 0.35))
	knob = circle(base.position + Vector2(65, 65), 90, Color("3f8cffcc"))
	if bat_team == me:
		pad("ground", "GROUND", Vector2(-420, -180), Vector2(180, 140), Color("12703acc"))
		pad("loft", "LOFT", Vector2(-220, -180), Vector2(180, 140), Color("b4451fcc"))
	else:
		pad("kind", BALLS[kind], Vector2(-420, -180), Vector2(180, 140), Color("12285acc"))
		pad("bowl", "BOWL", Vector2(-220, -180), Vector2(180, 140), Color("b4451fcc"))

func next_ball():
	phase = "ready"
	t = 0.0
	pending = {}
	var field_team = opp if bat_team == me else me
	bowl_name = player(field_team, 10 - int(balls / 6) % 5)
	for i in fielders.size():
		fielders[i].position = homes[i]
	bowler.position = Vector3(0.6, 0, -16)
	ball.position = Vector3(0, -5, 0)
	bat.rotation = Vector3.ZERO
	info.text = "" if bat_team == me else "Ball chuno, joystick se line, phir BOWL"
	update_score()

func update_score():
	var s = "%s  %d/%d   Overs %d.%d/%d" % [TEAMS[bat_team][0], runs, wkts, balls / 6, balls % 6, overs]
	s += "\nCRR %.2f" % (runs * 6.0 / max(balls, 1))
	if innings == 2:
		var left = overs * 6 - balls
		s += "   Target %d   RRR %.2f" % [target, (target - runs) * 6.0 / max(left, 1)]
	for i in [striker, other]:
		var n = player(bat_team, i)
		var b = batting.get(n, [0, 0])
		s += "\n%s%s %d (%d)" % [n, "*" if i == striker else "", b[0], b[1]]
	var w = bowling.get(bowl_name, [0, 0, 0])
	s += "\n%s %d-%d (%d.%d)\n%s" % [bowl_name, w[2], w[1], w[0] / 6, w[0] % 6, "  ".join(recent.slice(-6))]
	score_label.text = s

func deliver():
	var k = BALLS[kind] if bat_team != me else BALLS[randi() % BALLS.size()]
	line = stick.x * 1.3 if bat_team != me else randf_range(-0.35, 0.45)
	dur = {"Fast": 0.95, "Medium": 1.15, "Spin": 1.4}.get(k, 1.1)
	bounce_z = {"Yorker": 8.5, "Bouncer": 1.0, "Full": 6.5}.get(k, 4.0)
	height = {"Yorker": 0.2, "Bouncer": 1.7, "Full": 0.45}.get(k, 0.7)
	move = 0.0
	if k == "Spin":
		move = [-0.5, 0.5][randi() % 2]
	if k == "Swing":
		move = [-0.3, 0.3][randi() % 2]
	info.text = k
	phase = "runup"
	t = 0.0

func ball_at(p):
	var z = lerp(-9.0, 9.0, p)
	var x = lerp(0.5, line, min(p, 1.0))
	var y = 0.0
	if z < bounce_z:
		var q = (z + 9.0) / (bounce_z + 9.0)
		y = lerp(2.1, 0.1, q * q)
	else:
		y = lerp(0.1, height, (z - bounce_z) / (9.0 - bounce_z))
		x += move * (z - bounce_z) / (9.0 - bounce_z)
	return Vector3(x, y, z)

func _process(delta):
	if phase == "idle" or phase == "done":
		return
	t += delta
	if phase == "ready":
		if bat_team == me and t > 1.5:
			deliver()
	elif phase == "runup":
		bowler.position.z = lerp(-16.0, -9.5, min(t, 1.0))
		if t >= 1.0:
			phase = "flight"
			t = 0.0
			if bat_team != me:
				ai_bat()
	elif phase == "flight":
		var p = t / dur
		ball.position = ball_at(p)
		if not pending.is_empty() and p >= 1.0:
			hit(pending.q, pending.loft, pending.dir)
		elif p >= 1.12:
			miss()

func ai_bat():
	var q = clamp(randfn(0.5, 0.22), 0.0, 1.0)
	if BALLS[kind] == "Yorker":
		q -= 0.15
	var need = 6.0
	if innings == 2:
		need = (target - runs) * 6.0 / max(overs * 6 - balls, 1)
	if q > 0.15 and abs(line) < 1.1:
		var loft = randf() < clamp(0.12 + (need - 7.0) * 0.07, 0.08, 0.7)
		pending = {"q": q, "loft": loft, "dir": Vector2.from_angle(randf() * TAU)}

func swing_bat():
	var tw = create_tween()
	tw.tween_property(bat, "rotation", Vector3(-2.0, 0, 1.2), 0.12)
	tw.tween_property(bat, "rotation", Vector3.ZERO, 0.4)

func press_shot(loft):
	if phase != "flight" or not pending.is_empty():
		return
	swing_bat()
	var q = 1.0 - abs(t - dur) / 0.3
	if q > 0.05 and abs(line + move) < 1.1:
		var d = stick.normalized() if stick.length() > 0.2 else Vector2(0, -1)
		pending = {"q": q, "loft": loft, "dir": d}
	else:
		pending = {}
		phase = "beaten"
		var tw = create_tween()
		tw.tween_property(ball, "position", ball_at(1.15), max(dur * 1.15 - t, 0.05))
		tw.tween_callback(miss)

func hit(q, loft, d):
	if bat_team != me:
		swing_bat()
	var dir = Vector3(d.x, 0, d.y).normalized()
	var dist = (6.0 if loft else 4.0) + q * randf_range(0.8, 1.2) * (36.0 if loft else 33.0)
	if q < 0.25:
		dist = randf_range(2.0, 9.0)
		if randf() < 0.3:
			finish(0, "Edge! Catch out!", Vector3(0, 1, 12), true)
			return
	var near = 0
	var gap = 999.0
	for i in fielders.size():
		var spot = dir * min(dist, 31.0)
		if not loft:
			spot = dir * clamp(homes[i].dot(dir), 0.0, min(dist, 31.0))
		var g = homes[i].distance_to(spot)
		if g < gap:
			gap = g
			near = i
	var r = 0
	var out = false
	var msg = ""
	if dist > 32.7 and loft:
		r = 6
		msg = "SIX!"
	elif loft and gap < 5.0 and randf() < 0.75:
		out = true
		msg = "Catch out!"
	elif dist >= 32.0 and gap > 2.5:
		r = 4
		msg = "FOUR!"
	else:
		r = (1 if dist > 7 else 0) if gap < 3.0 else (2 if dist > 16 else 1)
		msg = str(r) + " run"
		if r == 2 and randf() < 0.05:
			out = true
			r = 1
			msg = "Run out!"
	var end = dir * (37.0 if r >= 4 else min(dist, 31.0))
	end.y = 2.5 if r == 6 else 0.2
	var stop = Vector3(end.x, 0, end.z)
	if r < 4:
		create_tween().tween_property(fielders[near], "position", stop, 0.9)
	finish(r, msg, end, out)

func miss():
	if phase == "done":
		return
	var x = line + move
	if abs(x) > 1.1:
		finish(1, "Wide", ball.position, false, false)
	elif abs(x) < 0.22 and height < 0.8:
		finish(0, "BOWLED!", Vector3(x, 0.3, 11), true)
	else:
		finish(0, "Dot ball", Vector3(x, 0.8, 11.6), false)

func finish(r, msg, end, out, legal = true):
	phase = "done"
	var tw = create_tween()
	tw.tween_property(ball, "position", end, 0.9)
	info.text = msg
	runs += r
	var n = player(bat_team, striker)
	var b = batting.get(n, [0, 0])
	var w = bowling.get(bowl_name, [0, 0, 0])
	w[1] += r
	if legal:
		balls += 1
		w[0] += 1
		b[0] += r
		b[1] += 1
	batting[n] = b
	recent.append("W" if out else ("Wd" if not legal else str(r)))
	if out:
		wkts += 1
		if msg != "Run out!":
			w[2] += 1
		striker = next_man
		next_man += 1
	bowling[bowl_name] = w
	if legal and r % 2 == 1:
		swap()
	if legal and balls % 6 == 0:
		swap()
	if r >= 4 or out:
		cheer()
	update_score()
	await get_tree().create_timer(2.0).timeout
	if phase != "done":
		return
	if wkts >= 10 or balls >= overs * 6 or (innings == 2 and runs >= target):
		end_innings()
	else:
		next_ball()

func swap():
	var s = striker
	striker = other
	other = s

func best(table, idx):
	var who = "-"
	var top = -1
	for n in table:
		if table[n][idx] > top:
			top = table[n][idx]
			who = n
	return "%s (%d)" % [who, max(top, 0)]

func end_innings():
	if innings == 1:
		first = {"team": bat_team, "runs": runs, "wkts": wkts, "bat": batting, "bowl": bowling}
		target = runs + 1
		var g = screen("%s %d/%d - Target %d" % [TEAMS[bat_team][0], runs, wkts, target])
		button(g, "2nd INNINGS", func():
			innings = 2
			start_innings(opp if first.team == me else me))
		return
	var result = "MATCH TIE"
	if runs >= target:
		result = "%s %d wickets se jeeta" % [TEAMS[bat_team][0], 10 - wkts]
	elif runs < target - 1:
		result = "%s %d runs se jeeta" % [TEAMS[first.team][0], target - 1 - runs]
	var points = {}
	for tb in [first.bat, batting]:
		for n in tb:
			points[n] = [points.get(n, [0])[0] + tb[n][0]]
	for tb in [first.bowl, bowling]:
		for n in tb:
			points[n] = [points.get(n, [0])[0] + tb[n][2] * 25]
	var all_bat = first.bat.merged(batting)
	var all_bowl = first.bowl.merged(bowling)
	var g = screen(result)
	label(g, "%s %d/%d  |  %s %d/%d" % [TEAMS[first.team][0], first.runs, first.wkts, TEAMS[bat_team][0], runs, wkts], 30)
	label(g, "Player of the Match: " + best(points, 0).get_slice(" (", 0), 28)
	label(g, "Top scorer: " + best(all_bat, 0), 28)
	label(g, "Best bowler (wickets): " + best(all_bowl, 2), 28)
	button(g, "PLAY AGAIN", toss.bind(overs))
	button(g, "MAIN MENU", menu)

# ---------- touch ----------
func _input(e):
	if pads.is_empty():
		return
	if e is InputEventScreenTouch:
		if not e.pressed:
			if e.index == stick_id:
				stick_id = -1
				knob.position = base.position + Vector2(65, 65)
			return
		if base.get_global_rect().grow(40).has_point(e.position):
			stick_id = e.index
			move_stick(e.position)
		for k in pads:
			if pads[k].get_global_rect().has_point(e.position):
				if k == "ground" or k == "loft":
					press_shot(k == "loft")
				elif phase == "ready" and k == "kind":
					kind = (kind + 1) % BALLS.size()
					pads[k].text = BALLS[kind]
				elif phase == "ready" and k == "bowl":
					deliver()
	elif e is InputEventScreenDrag and e.index == stick_id:
		move_stick(e.position)

func move_stick(pos):
	var v = (pos - base.position - Vector2(110, 110)).limit_length(90)
	stick = v / 90.0
	knob.position = base.position + Vector2(65, 65) + v

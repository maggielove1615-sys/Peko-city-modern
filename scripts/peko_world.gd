extends Node2D

# Peko World: original 2D social-play prototype.
# All characters and scenery are drawn from original shapes; no Avatar World assets are used.

const WORLD_WIDTH := 2400.0
const FLOOR_Y := 570.0
const WALK_SPEED := 300.0

var player_x := 210.0
var player_y := FLOOR_Y
var velocity_y := 0.0
var facing := 1.0
var walk_phase := 0.0
var outfit_index := 0
var hair_index := 0
var accessory_index := 0
var room_message := "¡Bienvenida a tu casa, Peko!"
var message_timer := 4.0
var pet_happy_timer := 0.0
var night_mode := false
var decor_positions := [Vector2(520, 500), Vector2(1080, 500), Vector2(1740, 515)]
var dragging_decor := -1
var interacting := false
var sitting := false
var fridge_open := false
var held_left := false
var held_right := false
var jump_requested := false
var outfit_colors := [Color("#ff6fae"), Color("#68b9ef"), Color("#9c7be8"), Color("#ffad55"), Color("#63c99b")]
var hair_colors := [Color("#543326"), Color("#f0bf55"), Color("#211b27"), Color("#cf7251"), Color("#a98a68")]

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
        _save_game()
func _ready() -> void:
    get_viewport().size_changed.connect(queue_redraw)
    _load_game()
    _build_touch_ui()
    queue_redraw()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            _try_start_decor_drag(event.position)
        else:
            _finish_decor_drag()
    elif event is InputEventScreenDrag and dragging_decor >= 0:
        _move_decor(event.position)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            _try_start_decor_drag(event.position)
        else:
            _finish_decor_drag()
    elif event is InputEventMouseMotion and dragging_decor >= 0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        _move_decor(event.position)

func _try_start_decor_drag(screen_position: Vector2) -> void:
    var camera_x := clampf(player_x - 640.0, 0.0, WORLD_WIDTH - 1280.0)
    var world_position := screen_position + Vector2(camera_x, 0.0)
    for i in range(decor_positions.size()):
        if world_position.distance_to(decor_positions[i] + Vector2(0, -25)) < 58.0:
            dragging_decor = i
            _say("¡Mueve la maceta a tu rincón favorito! 🌿")
            return

func _move_decor(screen_position: Vector2) -> void:
    var camera_x := clampf(player_x - 640.0, 0.0, WORLD_WIDTH - 1280.0)
    var world_position := screen_position + Vector2(camera_x, 0.0)
    decor_positions[dragging_decor] = Vector2(clampf(world_position.x, 40.0, WORLD_WIDTH - 40.0), clampf(world_position.y + 15.0, 420.0, 555.0))
    queue_redraw()

func _finish_decor_drag() -> void:
    if dragging_decor >= 0:
        dragging_decor = -1
        _say("¡Qué bonito quedó ese rincón! ✨")
        _save_game()
        queue_redraw()
func _process(delta: float) -> void:
    var direction := 0.0
    if held_left or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
        direction -= 1.0
    if held_right or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
        direction += 1.0
    if direction != 0.0:
        facing = sign(direction)
        sitting = false
        walk_phase += delta * 11.0
    player_x = clampf(player_x + direction * WALK_SPEED * delta, 55.0, WORLD_WIDTH - 55.0)
    if jump_requested and is_on_floor():
        velocity_y = -560.0
        jump_requested = false
        sitting = false
    velocity_y += 1450.0 * delta
    player_y += velocity_y * delta
    if player_y >= FLOOR_Y:
        player_y = FLOOR_Y
        velocity_y = 0.0
    if message_timer > 0.0:
        message_timer -= delta
    if pet_happy_timer > 0.0:
        pet_happy_timer -= delta
    queue_redraw()

func is_on_floor() -> bool:
    return player_y >= FLOOR_Y - 0.1

func _build_touch_ui() -> void:
    var ui := CanvasLayer.new()
    add_child(ui)
    var left := _make_button(ui, "◀", Vector2(24, 600), Vector2(82, 82))
    left.button_down.connect(func(): held_left = true)
    left.button_up.connect(func(): held_left = false)
    var right := _make_button(ui, "▶", Vector2(116, 600), Vector2(82, 82))
    right.button_down.connect(func(): held_right = true)
    right.button_up.connect(func(): held_right = false)
    var jump := _make_button(ui, "SALTAR", Vector2(1055, 610), Vector2(96, 68))
    jump.pressed.connect(func(): jump_requested = true)
    var action := _make_button(ui, "USAR", Vector2(1160, 610), Vector2(96, 68))
    action.pressed.connect(_interact)
    var outfit := _make_button(ui, "ROPA", Vector2(1090, 18), Vector2(150, 54))
    outfit.pressed.connect(_change_outfit)
    var hair := _make_button(ui, "PEINADO", Vector2(920, 18), Vector2(150, 54))
    hair.pressed.connect(_change_hair)
    var accessory := _make_button(ui, "ADORNO", Vector2(750, 18), Vector2(150, 54))
    accessory.pressed.connect(_change_accessory)
    var time_button := _make_button(ui, "DÍA / NOCHE", Vector2(555, 18), Vector2(175, 54))
    time_button.pressed.connect(_toggle_day_night)

func _make_button(parent: Node, caption: String, pos: Vector2, size: Vector2) -> Button:
    var b := Button.new()
    b.text = caption
    b.position = pos
    b.size = size
    b.add_theme_font_size_override("font_size", 21)
    b.add_theme_color_override("font_color", Color("#67465c"))
    b.add_theme_color_override("font_hover_color", Color("#3c2940"))
    b.add_theme_stylebox_override("normal", _button_style(Color("#fff7fc")))
    b.add_theme_stylebox_override("hover", _button_style(Color("#ffe4f1")))
    b.add_theme_stylebox_override("pressed", _button_style(Color("#f6c7df")))
    parent.add_child(b)
    return b

func _button_style(color: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.corner_radius_top_left = 22
    s.corner_radius_top_right = 22
    s.corner_radius_bottom_left = 22
    s.corner_radius_bottom_right = 22
    s.border_color = Color("#e8b8d1")
    s.set_border_width_all(3)
    s.shadow_color = Color(0.3, 0.16, 0.24, 0.16)
    s.shadow_size = 4
    return s

func _change_outfit() -> void:
    outfit_index = (outfit_index + 1) % outfit_colors.size()
    _say("¡Nuevo conjunto! Tu estilo, tus reglas 💖")
    _save_game()

func _change_hair() -> void:
    hair_index = (hair_index + 1) % hair_colors.size()
    _say("¡Peinado nuevo! ✨")
    _save_game()

func _load_game() -> void:
    var data := ConfigFile.new()
    if data.load("user://peko_world_save.cfg") != OK:
        return
    player_x = clampf(float(data.get_value("player", "x", player_x)), 55.0, WORLD_WIDTH - 55.0)
    outfit_index = int(data.get_value("player", "outfit", outfit_index)) % outfit_colors.size()
    hair_index = int(data.get_value("player", "hair", hair_index)) % hair_colors.size()
    accessory_index = int(data.get_value("player", "accessory", accessory_index)) % 4
    night_mode = bool(data.get_value("world", "night", night_mode))
    var saved_decor = data.get_value("world", "decor", decor_positions)
    if saved_decor is Array and saved_decor.size() == decor_positions.size():
        decor_positions = saved_decor

func _save_game() -> void:
    var data := ConfigFile.new()
    data.set_value("player", "x", player_x)
    data.set_value("player", "outfit", outfit_index)
    data.set_value("player", "hair", hair_index)
    data.set_value("player", "accessory", accessory_index)
    data.set_value("world", "night", night_mode)
    data.set_value("world", "decor", decor_positions)
    data.save("user://peko_world_save.cfg")
func _toggle_day_night() -> void:
    night_mode = not night_mode
    _say("¡Se encendieron las lucecitas! 🌙" if night_mode else "¡Buenos días, Peko! ☀️")
    _save_game()

func _change_accessory() -> void:
    accessory_index = (accessory_index + 1) % 4
    var messages := ["¡Lazo nuevo! 🎀", "¡Una coronita brillante! 👑", "¡Una flor en el cabello! 🌼", "Look natural, sin adornos."]
    _say(messages[accessory_index])
    _save_game()

func _interact() -> void:
    if player_x < 600.0:
        sitting = not sitting
        _say("Te sentaste a descansar en el sofá 🛋️" if sitting else "¡A seguir explorando!")
    elif player_x < 1200.0:
        fridge_open = not fridge_open
        _say("¡A buscar algo rico en la nevera! 🍓" if fridge_open else "Nevera cerrada.")
    elif player_x < 1660.0:
        _change_outfit()
    elif player_x < 1800.0:
        _say("¡Tu dormitorio! Pronto podrás decorar cada rincón 🧸")
    elif player_x < 2050.0:
        _say("¡Mira todas las flores del jardín! 🌼")
    else:
        pet_happy_timer = 2.2
        _say("¡Michi ronronea feliz! 💗🐱")

func _say(message: String) -> void:
    room_message = message
    message_timer = 3.0

func _draw() -> void:
    var camera_x := clampf(player_x - 640.0, 0.0, WORLD_WIDTH - 1280.0)
    draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color("#b9e8f4"))
    # Warm pastel room backdrop.
    draw_rect(Rect2(Vector2(0, 0), Vector2(1800, 570)), Color("#fff0e8"))
    draw_rect(Rect2(Vector2(0, 0), Vector2(1800, 420)), Color("#fff8f2"))
    for x in [0.0, 600.0, 1200.0, 1800.0]:
        draw_rect(Rect2(Vector2(x + 18, 35), Vector2(564, 350)), Color("#f9dfe5"))
        draw_rect(Rect2(Vector2(x + 35, 52), Vector2(530, 316)), Color("#fff5f1"))
    draw_set_transform(Vector2(-camera_x, 0))
    _draw_room_one()
    _draw_kitchen()
    _draw_wardrobe()
    _draw_bedroom()
    _draw_garden()
    # Room separators and floorboards.
    for x in [600.0, 1200.0, 1800.0]:
        draw_rect(Rect2(Vector2(x - 8, 0), Vector2(16, 570)), Color("#d99e8c"))
    draw_rect(Rect2(Vector2(0, 570), Vector2(1800, 150)), Color("#dca77e"))
    for x in range(0, 1800, 55):
        draw_line(Vector2(float(x), 570), Vector2(float(x), 720), Color("#c98f6e"), 2.0)
    draw_line(Vector2(0, 570), Vector2(1800, 570), Color("#a96e60"), 8.0)
    if dragging_decor >= 0:
        draw_arc(decor_positions[dragging_decor] + Vector2(0, -25), 34, 0, TAU, 32, Color("#fff2a8"), 3.0)
    _draw_avatar(Vector2(player_x, player_y - 12.0))
    draw_set_transform(Vector2.ZERO)
    # HUD and room labels.
    draw_rect(Rect2(Vector2(22, 18), Vector2(400, 66)), Color(1, 1, 1, 0.88), true)
    draw_string(ThemeDB.fallback_font, Vector2(44, 48), "PEKO WORLD", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("#a64f7a"))
    draw_string(ThemeDB.fallback_font, Vector2(45, 70), "Mi casita · Explora y juega", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#805d69"))
    if message_timer > 0.0:
        draw_rect(Rect2(Vector2(350, 92), Vector2(580, 52)), Color(1, 1, 1, 0.92), true)
        draw_string(ThemeDB.fallback_font, Vector2(375, 125), room_message, HORIZONTAL_ALIGNMENT_LEFT, 540, 19, Color("#87516d"))
    draw_string(ThemeDB.fallback_font, Vector2(35, 555), "SALA", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#9b6874"))
    draw_string(ThemeDB.fallback_font, Vector2(660, 555), "COCINA", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#9b6874"))
    draw_string(ThemeDB.fallback_font, Vector2(1260, 555), "DORMITORIO", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#9b6874"))
    draw_string(ThemeDB.fallback_font, Vector2(1840, 545), "JARDÍN", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#477f61"))

func _draw_room_one() -> void:
    # Window, curtains and sofa.
    draw_rect(Rect2(65, 95, 210, 180), Color("#293d69") if night_mode else Color("#9bd8ee"), true)
    if night_mode:
        draw_circle(Vector2(105, 130), 13, Color("#fff1b8"))
        for star in [Vector2(145, 125), Vector2(210, 145), Vector2(245, 115), Vector2(185, 210)]:
            draw_circle(star, 3, Color("#fff8d6"))
    draw_rect(Rect2(160, 95, 8, 180), Color("#fff8f2"))
    draw_rect(Rect2(65, 180, 210, 8), Color("#fff8f2"))
    draw_rect(Rect2(45, 78, 22, 218), Color("#e9a0bd"))
    draw_rect(Rect2(275, 78, 22, 218), Color("#e9a0bd"))
    draw_rect(Rect2(70, 405, 310, 120), Color("#e987aa"), true)
    draw_rect(Rect2(88, 380, 274, 92), Color("#f4a9c2"), true)
    draw_rect(Rect2(105, 420, 100, 78), Color("#ffd4df"), true)
    draw_rect(Rect2(220, 420, 115, 78), Color("#ffd4df"), true)
    draw_rect(Rect2(390, 470, 120, 24), Color("#9a654f"), true)
    draw_rect(Rect2(410, 430, 80, 45), Color("#e7bc85"), true)
    _draw_plant(decor_positions[0])

func _draw_kitchen() -> void:
    draw_rect(Rect2(650, 110, 470, 26), Color("#f4b6a7"), true)
    draw_rect(Rect2(650, 330, 470, 190), Color("#f5c5a9"), true)
    draw_rect(Rect2(665, 345, 440, 18), Color("#fff0df"), true)
    draw_rect(Rect2(700, 150, 130, 180), Color("#293d69") if night_mode else Color("#b8e4ec"), true)
    if night_mode:
        draw_circle(Vector2(735, 185), 11, Color("#fff1b8"))
        draw_circle(Vector2(790, 220), 3, Color("#fff8d6"))
    draw_rect(Rect2(850, 145, 140, 190), Color("#fff8f1"), true)
    draw_rect(Rect2(865, 165, 110, 150), Color("#d6eaf0"), true)
    if fridge_open:
        draw_rect(Rect2(995, 150, 115, 190), Color("#d5edf1"), true)
        draw_rect(Rect2(990, 150, 22, 190), Color("#a5ccd6"), true)
        draw_circle(Vector2(1030, 210), 10, Color("#ff7c9e"))
        draw_circle(Vector2(1060, 255), 10, Color("#f6be58"))
    draw_rect(Rect2(700, 360, 140, 105), Color("#f8e7d7"), true)
    draw_circle(Vector2(735, 390), 17, Color("#e9a2aa"))
    draw_circle(Vector2(790, 390), 17, Color("#a5cfa0"))
    _draw_plant(decor_positions[1])

func _draw_wardrobe() -> void:
    draw_rect(Rect2(1270, 100, 180, 360), Color("#b98a78"), true)
    draw_rect(Rect2(1284, 115, 78, 330), Color("#e9bda0"), true)
    draw_rect(Rect2(1370, 115, 65, 330), Color("#e9bda0"), true)
    draw_circle(Vector2(1350, 275), 6, Color("#8b5b4a"))
    draw_circle(Vector2(1380, 275), 6, Color("#8b5b4a"))
    for i in range(4):
        draw_rect(Rect2(1480, 175 + i * 65, 150, 12), Color("#d69a83"), true)
    for i in range(3):
        draw_circle(Vector2(1510 + i * 48, 155), 19, outfit_colors[i])

func _draw_bedroom() -> void:
    draw_rect(Rect2(1260, 410, 300, 112), Color("#9f85c8"), true)
    draw_rect(Rect2(1280, 375, 260, 90), Color("#bca8df"), true)
    draw_rect(Rect2(1300, 390, 90, 65), Color("#fff1f5"), true)
    draw_rect(Rect2(1400, 390, 110, 65), Color("#fff1f5"), true)
    draw_rect(Rect2(1620, 390, 110, 120), Color("#e8b0a1"), true)
    draw_circle(Vector2(1675, 370), 35, Color("#f5cf7e"))
    _draw_plant(decor_positions[2])

func _draw_garden() -> void:
    # A sunny outdoor garden with its own play area beyond the house.
    draw_rect(Rect2(1800, 0, 600, 720), Color("#26375e") if night_mode else Color("#bce8f4"))
    if night_mode:
        draw_circle(Vector2(2310, 105), 42, Color("#fff0b4"))
        draw_circle(Vector2(2327, 91), 38, Color("#26375e"))
        for star in [Vector2(1880, 90), Vector2(1970, 150), Vector2(2100, 75), Vector2(2190, 165), Vector2(2370, 210)]:
            draw_circle(star, 3, Color("#fff8d6"))
    else:
        for cloud_x in [1900.0, 2180.0, 2350.0]:
            draw_circle(Vector2(cloud_x, 105), 25, Color("#ffffff"))
            draw_circle(Vector2(cloud_x + 28, 92), 32, Color("#ffffff"))
            draw_circle(Vector2(cloud_x + 58, 108), 23, Color("#ffffff"))
    draw_rect(Rect2(1800, 365, 600, 355), Color("#577d62") if night_mode else Color("#a9d98e"))
    draw_rect(Rect2(1800, 430, 600, 290), Color("#496d58") if night_mode else Color("#8fc978"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(1990, 720), Vector2(2080, 720), Vector2(2210, 430),
        Vector2(2140, 430)
    ]), Color("#e8d5ad"))
    for i in range(7):
        var px := 2025.0 + i * 25.0
        _draw_oval(Vector2(px + 21, 620 - i * 25), 21, 10, Color("#f5e6c7"))
    for fx in range(1810, 2390, 42):
        draw_rect(Rect2(fx, 300, 9, 120), Color("#fff4df"))
        draw_colored_polygon(PackedVector2Array([Vector2(fx - 2, 302), Vector2(fx + 4, 282), Vector2(fx + 11, 302)]), Color("#fff4df"))
    draw_rect(Rect2(1800, 405, 600, 13), Color("#d7a77e"))
    draw_rect(Rect2(2280, 245, 34, 190), Color("#9a684b"))
    draw_circle(Vector2(2295, 220), 88, Color("#78bd7d"))
    draw_circle(Vector2(2235, 250), 58, Color("#8dce86"))
    draw_circle(Vector2(2350, 260), 60, Color("#69b575"))
    for blossom in [Vector2(2250, 195), Vector2(2320, 180), Vector2(2350, 235), Vector2(2280, 255)]:
        draw_circle(blossom, 9, Color("#ffd7e7"))
    _draw_oval(Vector2(1915, 493), 75, 38, Color("#6fc6dc"))
    _draw_oval(Vector2(1915, 491), 63, 27, Color("#a7e5e8"))
    draw_circle(Vector2(1890, 485), 12, Color("#79bd7a"))
    draw_circle(Vector2(1940, 500), 10, Color("#79bd7a"))
    draw_circle(Vector2(1980, 475), 8, Color("#79bd7a"))
    for i in range(8):
        var fx := 2040.0 + i * 43.0
        draw_line(Vector2(fx, 490), Vector2(fx, 455), Color("#559e61"), 4.0)
        draw_circle(Vector2(fx, 450), 10, [Color("#ff8fb5"), Color("#ffe08a"), Color("#b79ae8")][i % 3])
        draw_circle(Vector2(fx, 450), 3, Color("#fff4c2"))
    draw_rect(Rect2(2085, 315, 118, 105), Color("#f8d6b6"), true)
    draw_colored_polygon(PackedVector2Array([Vector2(2070, 320), Vector2(2144, 250), Vector2(2218, 320)]), Color("#e98e9b"))
    draw_rect(Rect2(2125, 365, 38, 55), Color("#a7d7e8"), true)
    draw_rect(Rect2(2129, 365, 30, 55), Color("#d6f1f2"), true)
    draw_rect(Rect2(2180, 455, 110, 12), Color("#bd805f"), true)
    draw_rect(Rect2(2192, 467, 12, 42), Color("#95674f"))
    draw_rect(Rect2(2260, 467, 12, 42), Color("#95674f"))
    _draw_plant(Vector2(2050, 520))
    _draw_plant(Vector2(2370, 510))
    _draw_garden_cat(Vector2(2180, 530))

func _draw_garden_cat(p: Vector2) -> void:
    # A tiny original garden companion.
    draw_arc(p + Vector2(22, -24), 28, PI * 1.15, TAU * 1.85, 20, Color("#c98b78"), 7.0)
    _draw_oval(p + Vector2(1, -20), 26, 17, Color("#e8b99b"))
    draw_circle(p + Vector2(0, -54), 24, Color("#f0c7a8"))
    draw_colored_polygon(PackedVector2Array([p + Vector2(-20, -68), p + Vector2(-17, -91), p + Vector2(-2, -75)]), Color("#f0c7a8"))
    draw_colored_polygon(PackedVector2Array([p + Vector2(2, -75), p + Vector2(18, -91), p + Vector2(21, -67)]), Color("#f0c7a8"))
    draw_circle(p + Vector2(-8, -55), 3.5, Color("#59434a"))
    draw_circle(p + Vector2(8, -55), 3.5, Color("#59434a"))
    draw_circle(p + Vector2(0, -46), 3.5, Color("#d98591"))
    draw_arc(p + Vector2(0, -44), 7, 0.2, PI - 0.2, 12, Color("#a86e70"), 2.0)
    draw_circle(p + Vector2(-15, -46), 5, Color("#e99b9c"))
    draw_circle(p + Vector2(15, -46), 5, Color("#e99b9c"))
    draw_line(p + Vector2(-12, -8), p + Vector2(-15, 0), Color("#f0c7a8"), 5.0)
    draw_line(p + Vector2(12, -8), p + Vector2(15, 0), Color("#f0c7a8"), 5.0)
    if pet_happy_timer > 0.0:
        draw_circle(p + Vector2(-22, -105), 7, Color("#ff8fb5"))
        draw_circle(p + Vector2(-12, -105), 7, Color("#ff8fb5"))
        draw_colored_polygon(PackedVector2Array([p + Vector2(-29, -102), p + Vector2(-5, -102), p + Vector2(-17, -87)]), Color("#ff8fb5"))
        draw_circle(p + Vector2(25, -125), 5, Color("#ff8fb5"))
        draw_circle(p + Vector2(33, -125), 5, Color("#ff8fb5"))
        draw_colored_polygon(PackedVector2Array([p + Vector2(20, -122), p + Vector2(38, -122), p + Vector2(29, -112)]), Color("#ff8fb5"))
func _draw_oval(center: Vector2, radius_x: float, radius_y: float, color: Color) -> void:
    var points := PackedVector2Array()
    for i in range(32):
        var angle := TAU * float(i) / 32.0
        points.append(center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
    draw_colored_polygon(points, color)

func _draw_plant(p: Vector2) -> void:
    draw_rect(Rect2(p.x - 15, p.y - 5, 30, 32), Color("#d88c70"), true)
    draw_line(p, p + Vector2(0, -55), Color("#5eaa78"), 6.0)
    draw_circle(p + Vector2(-15, -40), 16, Color("#80c58c"))
    draw_circle(p + Vector2(15, -52), 17, Color("#6bb47b"))
    draw_circle(p + Vector2(0, -68), 15, Color("#9ad18d"))

func _draw_avatar(p: Vector2) -> void:
    # Original cute chibi avatar, with swappable hair and outfit palettes.
    if sitting:
        draw_circle(p + Vector2(0, -16), 25.0, outfit_colors[outfit_index].darkened(0.08))
    else:
        draw_circle(p + Vector2(0, -7), 12.0, Color(0.35, 0.24, 0.25, 0.22))
        draw_rect(Rect2(p.x - 20, p.y - 74, 40, 53), outfit_colors[outfit_index], true)
        draw_circle(p + Vector2(-13, -24), 8, Color("#f4bd9f"))
        draw_circle(p + Vector2(13, -24), 8, Color("#f4bd9f"))
        var swing := sin(walk_phase) * 10.0 if held_left or held_right or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D) else 0.0
        draw_line(p + Vector2(-17, -42), p + Vector2(-20 + swing, -23), Color("#f4bd9f"), 8.0)
        draw_line(p + Vector2(17, -42), p + Vector2(20 - swing, -23), Color("#f4bd9f"), 8.0)
    draw_circle(p + Vector2(0, -94), 27, Color("#f6c6a9"))
    draw_circle(p + Vector2(-25, -92), 10, hair_colors[hair_index])
    draw_circle(p + Vector2(25, -92), 10, hair_colors[hair_index])
    draw_arc(p + Vector2(0, -100), 27, PI, TAU, 24, hair_colors[hair_index], 12.0)
    draw_colored_polygon(PackedVector2Array([p + Vector2(-23, -105), p + Vector2(-12, -118), p + Vector2(-2, -109), p + Vector2(9, -118), p + Vector2(23, -105), p + Vector2(12, -101), p + Vector2(1, -105), p + Vector2(-10, -100)]), hair_colors[hair_index])
    if accessory_index == 0:
        draw_circle(p + Vector2(20, -119), 8, Color("#f48ab5"))
        draw_circle(p + Vector2(31, -119), 8, Color("#f48ab5"))
        draw_circle(p + Vector2(25, -119), 4, Color("#ffe5a6"))
    elif accessory_index == 1:
        draw_colored_polygon(PackedVector2Array([p + Vector2(-15, -119), p + Vector2(-11, -134), p + Vector2(-3, -125), p + Vector2(2, -139), p + Vector2(8, -125), p + Vector2(16, -134), p + Vector2(19, -117)]), Color("#f4cf71"))
    elif accessory_index == 2:
        draw_circle(p + Vector2(-24, -116), 8, Color("#ff9fbd"))
        draw_circle(p + Vector2(-32, -109), 6, Color("#ffd66f"))
        draw_circle(p + Vector2(-16, -109), 6, Color("#ffd66f"))
        draw_circle(p + Vector2(-24, -109), 4, Color("#fff1b8"))
    draw_circle(p + Vector2(-9, -94), 4.0, Color("#49343a"))
    draw_circle(p + Vector2(9, -94), 3.5, Color("#49343a"))
    draw_arc(p + Vector2(0, -85), 7, 0.2, PI - 0.2, 12, Color("#c96d75"), 2.5)
    draw_circle(p + Vector2(-19, -84), 5, Color("#ee9996"))
    draw_circle(p + Vector2(19, -84), 5, Color("#ee9996"))
    var leg_swing := sin(walk_phase) * 8.0 if held_left or held_right or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D) else 0.0
    draw_line(p + Vector2(-8, -3), p + Vector2(-10 + leg_swing, 10), Color("#f4bd9f"), 8.0)
    draw_line(p + Vector2(8, -3), p + Vector2(10 - leg_swing, 10), Color("#f4bd9f"), 8.0)

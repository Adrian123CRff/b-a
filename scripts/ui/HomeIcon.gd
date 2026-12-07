class_name HomeIcon
extends Control
## Iconos vectoriales sencillos para la interfaz (trofeo, moneda, gema...).
##
## Se dibujan por codigo para no depender de emojis (la fuente por defecto
## no los tiene en todos los moviles) ni de texturas sueltas. Escalan con
## el tamano del control.

enum Kind { TROPHY, COIN, GEM, GEAR, SHOP, CARDS, CALENDAR, SWORDS, PERSON, SHIELD, STAR, PLUS, SKULL, BOOK }

@export var kind: Kind = Kind.STAR
@export var color: Color = Color.WHITE
## Texto pequeno dentro del icono (p. ej. el dia en el calendario).
@export var caption: String = ""


static func make(icon_kind: Kind, icon_size: float, icon_color: Color = Color.WHITE) -> HomeIcon:
	var icon := HomeIcon.new()
	icon.kind = icon_kind
	icon.color = icon_color
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size * 0.5
	var outline := Color(0.08, 0.06, 0.12)
	match kind:
		Kind.TROPHY:
			var cup := PackedVector2Array([c + Vector2(-0.32, -0.36) * s, c + Vector2(0.32, -0.36) * s,
					c + Vector2(0.24, 0.0) * s, c + Vector2(0.0, 0.1) * s, c + Vector2(-0.24, 0.0) * s])
			draw_arc(c + Vector2(-0.3, -0.2) * s, 0.13 * s, PI * 0.5, PI * 1.5, 12, color.darkened(0.2), 0.07 * s)
			draw_arc(c + Vector2(0.3, -0.2) * s, 0.13 * s, -PI * 0.5, PI * 0.5, 12, color.darkened(0.2), 0.07 * s)
			draw_colored_polygon(cup, color)
			draw_rect(Rect2(c + Vector2(-0.06, 0.08) * s, Vector2(0.12, 0.2) * s), color.darkened(0.25))
			draw_rect(Rect2(c + Vector2(-0.24, 0.28) * s, Vector2(0.48, 0.1) * s), color.darkened(0.1))
		Kind.COIN:
			draw_circle(c, 0.42 * s, color.darkened(0.35))
			draw_circle(c + Vector2(0, -0.03) * s, 0.38 * s, color)
			draw_circle(c + Vector2(0, -0.03) * s, 0.24 * s, color.darkened(0.15))
			draw_rect(Rect2(c + Vector2(-0.05, -0.2) * s, Vector2(0.1, 0.34) * s), color.lightened(0.3))
		Kind.GEM:
			var gem := PackedVector2Array([c + Vector2(-0.38, -0.12) * s, c + Vector2(-0.2, -0.36) * s,
					c + Vector2(0.2, -0.36) * s, c + Vector2(0.38, -0.12) * s, c + Vector2(0, 0.4) * s])
			draw_colored_polygon(gem, color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.38, -0.12) * s, c + Vector2(0.38, -0.12) * s,
					c + Vector2(0, 0.4) * s]), color.darkened(0.2))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.12, -0.3) * s, c + Vector2(0.05, -0.3) * s,
					c + Vector2(-0.05, -0.16) * s]), color.lightened(0.5))
		Kind.GEAR:
			for i in 8:
				var angle := TAU * i / 8.0
				var dir := Vector2(cos(angle), sin(angle))
				draw_line(c + dir * 0.2 * s, c + dir * 0.42 * s, color, 0.14 * s)
			draw_circle(c, 0.3 * s, color)
			draw_circle(c, 0.12 * s, outline)
		Kind.SHOP:
			draw_rect(Rect2(c + Vector2(-0.36, -0.05) * s, Vector2(0.72, 0.42) * s), color)
			draw_rect(Rect2(c + Vector2(-0.12, 0.08) * s, Vector2(0.24, 0.29) * s), outline)
			for i in 4:
				var stripe := Color(0.95, 0.3, 0.35) if i % 2 == 0 else Color.WHITE
				draw_rect(Rect2(c + Vector2(-0.42 + i * 0.21, -0.36) * s, Vector2(0.21, 0.26) * s), stripe)
		Kind.CARDS:
			for i in 3:
				var offset := Vector2((i - 1) * 0.16, absf(i - 1) * 0.04) * s
				var rect := Rect2(c + offset + Vector2(-0.2, -0.34) * s, Vector2(0.4, 0.62) * s)
				draw_rect(rect, outline)
				draw_rect(rect.grow(-0.035 * s), color.darkened(0.15 * (2 - i)))
			draw_circle(c + Vector2(0.16, -0.04) * s, 0.09 * s, Color(1, 0.85, 0.3))
		Kind.CALENDAR:
			draw_rect(Rect2(c + Vector2(-0.36, -0.3) * s, Vector2(0.72, 0.66) * s), Color.WHITE)
			draw_rect(Rect2(c + Vector2(-0.36, -0.3) * s, Vector2(0.72, 0.2) * s), color)
			for x in [-0.18, 0.18]:
				draw_rect(Rect2(c + Vector2(x - 0.04, -0.4) * s, Vector2(0.08, 0.18) * s), outline)
			if not caption.is_empty():
				var font := get_theme_default_font()
				var font_size := int(0.32 * s)
				var text_size := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
				draw_string(font, c + Vector2(-text_size.x * 0.5, 0.26 * s), caption,
						HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline)
		Kind.SWORDS:
			for sign_x: float in [-1.0, 1.0]:
				var from := c + Vector2(-0.34 * sign_x, 0.34) * s
				var to := c + Vector2(0.3 * sign_x, -0.32) * s
				draw_line(from, to, Color(0.85, 0.88, 0.95), 0.11 * s)
				var guard := c + Vector2(-0.2 * sign_x, 0.2) * s
				var perp := Vector2(1, sign_x).normalized() * 0.13 * s
				draw_line(guard - perp, guard + perp, color, 0.08 * s)
				draw_line(from, from.lerp(guard, 0.5), Color(0.5, 0.32, 0.18), 0.1 * s)
		Kind.PERSON:
			draw_circle(c + Vector2(0, -0.16) * s, 0.18 * s, color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.34, 0.4) * s, c + Vector2(-0.26, 0.1) * s,
					c + Vector2(0.26, 0.1) * s, c + Vector2(0.34, 0.4) * s]), color)
		Kind.SHIELD:
			var shield := PackedVector2Array([c + Vector2(-0.34, -0.34) * s, c + Vector2(0.34, -0.34) * s,
					c + Vector2(0.3, 0.08) * s, c + Vector2(0, 0.42) * s, c + Vector2(-0.3, 0.08) * s])
			draw_colored_polygon(shield, color)
			draw_polyline(shield + PackedVector2Array([shield[0]]), outline, 0.05 * s, true)
			draw_line(c + Vector2(0, -0.3) * s, c + Vector2(0, 0.36) * s, color.lightened(0.3), 0.06 * s)
		Kind.STAR:
			var points := PackedVector2Array()
			for i in 10:
				var r := (0.42 if i % 2 == 0 else 0.18) * s
				var angle := -PI * 0.5 + TAU * i / 10.0
				points.append(c + Vector2(cos(angle), sin(angle)) * r)
			draw_colored_polygon(points, color)
		Kind.PLUS:
			draw_rect(Rect2(c + Vector2(-0.1, -0.34) * s, Vector2(0.2, 0.68) * s), color)
			draw_rect(Rect2(c + Vector2(-0.34, -0.1) * s, Vector2(0.68, 0.2) * s), color)
		Kind.SKULL:
			draw_circle(c + Vector2(0, -0.08) * s, 0.32 * s, color)
			draw_rect(Rect2(c + Vector2(-0.18, 0.12) * s, Vector2(0.36, 0.22) * s), color)
			draw_circle(c + Vector2(-0.12, -0.06) * s, 0.08 * s, outline)
			draw_circle(c + Vector2(0.12, -0.06) * s, 0.08 * s, outline)
		Kind.BOOK:
			draw_rect(Rect2(c + Vector2(-0.36, -0.3) * s, Vector2(0.72, 0.6) * s), color.darkened(0.3))
			draw_rect(Rect2(c + Vector2(-0.32, -0.26) * s, Vector2(0.3, 0.52) * s), Color(0.95, 0.92, 0.85))
			draw_rect(Rect2(c + Vector2(0.02, -0.26) * s, Vector2(0.3, 0.52) * s), Color(0.95, 0.92, 0.85))

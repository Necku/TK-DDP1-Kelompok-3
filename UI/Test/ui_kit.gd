class_name UIKit
extends RefCounted
## Small helpers for building pixel-style rows in code.

const TEXT := Color(0.34, 0.09, 0.05, 1.0)
const TEXT_DIM := Color(0.5, 0.27, 0.12, 1.0)
const LINE_COLOR := Color(0.78, 0.42, 0.12, 0.45)
const DOT_TEX := preload("res://UI/Test/dot.png")
const PLATE_TEX := preload("res://UI/Test/plate.png")


static func label(text: String, size: int = 18, color: Color = TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", size)
	return l


static func dot(color: Color, px: int = 18) -> TextureRect:
	var d := TextureRect.new()
	d.texture = DOT_TEX
	d.self_modulate = color
	d.custom_minimum_size = Vector2(px, px)
	d.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return d


static func line() -> ColorRect:
	var r := ColorRect.new()
	r.color = LINE_COLOR
	r.custom_minimum_size = Vector2(0, 2)
	return r


static func plate_style(margin: float = 6.0, pad_x: float = 12.0, pad_y: float = 4.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = PLATE_TEX
	sb.texture_margin_left = margin
	sb.texture_margin_top = margin
	sb.texture_margin_right = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func badge(text: String, color: Color, size: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", plate_style(6.0, 8.0, 2.0))
	p.self_modulate = color
	p.custom_minimum_size = Vector2(54, 0)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(label(text, size, TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	return p


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


static func grade_color(grade: String) -> Color:
	match grade.left(1):
		"A":
			return Color(0.62, 0.92, 0.5)
		"B":
			return Color(0.95, 0.9, 0.5)
		"C":
			return Color(0.98, 0.7, 0.4)
	return Color(0.95, 0.5, 0.45)

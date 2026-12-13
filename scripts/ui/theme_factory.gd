extends RefCounted

const PANEL_TEXTURE: Texture2D = preload("res://assets/ui/kenney_pixel_ui/panel_brown.png")
const PANEL_INSET_TEXTURE: Texture2D = preload("res://assets/ui/kenney_pixel_ui/panel_brown_inlay.png")
const BUTTON_TEXTURE: Texture2D = preload("res://assets/ui/kenney_rpg_expansion/button_beige.png")
const BUTTON_PRESSED_TEXTURE: Texture2D = preload("res://assets/ui/kenney_rpg_expansion/button_beige_pressed.png")
const PANEL_BEIGE_TEXTURE: Texture2D = preload("res://assets/ui/kenney_rpg_expansion/panel_beige.png")

static func create_theme() -> Theme:
	var theme := Theme.new()
	theme.set_stylebox("panel", "PanelContainer", _nine_slice(PANEL_TEXTURE, 10, 12))
	theme.set_stylebox("panel", "Panel", _nine_slice(PANEL_BEIGE_TEXTURE, 10, 12))
	theme.set_stylebox("normal", "Button", _nine_slice(BUTTON_TEXTURE, 8, 12))
	theme.set_stylebox("hover", "Button", _nine_slice(BUTTON_TEXTURE, 8, 12))
	theme.set_stylebox("pressed", "Button", _nine_slice(BUTTON_PRESSED_TEXTURE, 8, 12))
	theme.set_stylebox("disabled", "Button", _nine_slice(PANEL_INSET_TEXTURE, 10, 12))
	theme.set_color("font_color", "Button", Color("3c2b1d"))
	theme.set_color("font_hover_color", "Button", Color("2f2418"))
	theme.set_color("font_pressed_color", "Button", Color("2f2418"))
	theme.set_color("font_disabled_color", "Button", Color("776b59"))
	theme.set_color("font_color", "Label", Color("fff4d2"))
	theme.set_stylebox("background", "ProgressBar", _flat_box(Color("252a20"), 2))
	theme.set_stylebox("fill", "ProgressBar", _flat_box(Color("70c772"), 2))
	theme.set_stylebox("slider", "HSlider", _flat_box(Color("4a3c2b"), 2))
	theme.set_stylebox("grabber_area", "HSlider", _flat_box(Color("d7c58b"), 2))
	theme.set_font_size("font_size", "Label", 16)
	theme.set_font_size("font_size", "Button", 15)
	return theme

static func _nine_slice(texture: Texture2D, border: float, padding: float) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = border
	style.texture_margin_top = border
	style.texture_margin_right = border
	style.texture_margin_bottom = border
	style.content_margin_left = padding
	style.content_margin_top = padding
	style.content_margin_right = padding
	style.content_margin_bottom = padding
	return style

static func _flat_box(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	return style

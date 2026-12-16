class_name TeaThemeBuilder
extends RefCounted

static var _cached_base_theme: Theme = null


static func get_base_font() -> Font:
	if _cached_base_theme == null and ResourceLoader.exists("res://assets/fonts/storybook_theme.tres"):
		_cached_base_theme = load("res://assets/fonts/storybook_theme.tres")
	if _cached_base_theme != null and _cached_base_theme.default_font != null:
		return _cached_base_theme.default_font
	return ThemeDB.fallback_font


static func apply_storybook_theme(root: Control) -> void:
	var theme := Theme.new()
	theme.default_font = get_base_font()
	theme.default_font_size = 20

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color("#2C1D24")
	btn_normal.border_color = Color("#D4AF37")
	btn_normal.set_border_width_all(2)
	btn_normal.set_corner_radius_all(8)
	btn_normal.set_content_margin_all(10)

	var btn_hover := StyleBoxFlat.new()
	btn_hover.bg_color = Color("#452A34")
	btn_hover.border_color = Color("#FEF08A")
	btn_hover.set_border_width_all(2)
	btn_hover.set_corner_radius_all(8)
	btn_hover.set_content_margin_all(10)

	var btn_pressed := StyleBoxFlat.new()
	btn_pressed.bg_color = Color("#1B1016")
	btn_pressed.border_color = Color("#F59E0B")
	btn_pressed.set_border_width_all(2)
	btn_pressed.set_corner_radius_all(8)
	btn_pressed.set_content_margin_all(10)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_color("font_color", "Button", Color("#FDF6E3"))
	theme.set_color("font_hover_color", "Button", Color("#FEF08A"))
	theme.set_color("font_pressed_color", "Button", Color("#FDE68A"))
	theme.set_font_size("font_size", "Button", 19)
	theme.set_font_size("font_size", "Label", 20)

	var sep := StyleBoxLine.new()
	sep.color = Color("#D4AF37", 0.45)
	sep.thickness = 2
	theme.set_stylebox("separator", "HSeparator", sep)

	root.theme = theme

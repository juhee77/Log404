class_name TeaThemeBuilder
extends RefCounted

static var _cached_base_theme: Theme = null


static func get_base_font() -> Font:
	if _cached_base_theme == null and ResourceLoader.exists("res://assets/fonts/storybook_theme.tres"):
		_cached_base_theme = load("res://assets/fonts/storybook_theme.tres")
	if _cached_base_theme != null and _cached_base_theme.default_font != null:
		return _cached_base_theme.default_font
	return ThemeDB.fallback_font


static func make_pixel_box(bg: Color, border: Color, margin: int = 10, bottom_bevel: int = 5) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = bottom_bevel
	sb.set_corner_radius_all(0)
	sb.set_content_margin_all(margin)
	return sb


static func apply_storybook_theme(root: Control) -> void:
	var theme := Theme.new()
	theme.default_font = get_base_font()
	theme.default_font_size = 20

	var btn_normal := make_pixel_box(Color("#211420"), Color("#D4AF37"), 9, 5)
	var btn_hover := make_pixel_box(Color("#362034"), Color("#FEF08A"), 9, 5)
	var btn_pressed := make_pixel_box(Color("#140B14"), Color("#F59E0B"), 9, 3)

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
	sep.color = Color("#D4AF37", 0.55)
	sep.thickness = 2
	theme.set_stylebox("separator", "HSeparator", sep)

	root.theme = theme

class_name ThemeBuilder
extends RefCounted

# ==============================================================================
# 동화풍 보타니컬 아틀리에(이끼·황동·월넛·양피지) 통일 UI 테마
# ==============================================================================
static var _cached_base_theme: Theme = null


static func _get_base_font() -> Font:
	if _cached_base_theme == null and ResourceLoader.exists("res://assets/fonts/storybook_theme.tres"):
		_cached_base_theme = load("res://assets/fonts/storybook_theme.tres")
	if _cached_base_theme != null and _cached_base_theme.default_font != null:
		return _cached_base_theme.default_font
	return ThemeDB.fallback_font


static func make_panel_style(
	bg_color: Color = Color("#1A2421", 0.93),
	border_color: Color = Color("#C59B43"),
	corner_radius: int = 12,
	margin: int = 10,
	border_width: int = 2
) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg_color
	s.border_color = border_color
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(corner_radius)
	s.set_content_margin_all(margin)
	s.shadow_color = Color(0.02, 0.04, 0.03, 0.45)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 2)
	return s


static func make_button_style(bg: Color, border: Color, corner: int = 9, margin: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(corner)
	s.set_content_margin_all(margin)
	s.shadow_color = Color(0.02, 0.04, 0.03, 0.4)
	s.shadow_size = 3
	s.shadow_offset = Vector2(0, 2)
	return s


static func apply_storybook_theme(root: Control) -> void:
	var theme := Theme.new()
	theme.default_font = _get_base_font()
	theme.default_font_size = 20

	var btn_normal := make_button_style(Color("#24332C"), Color("#C59B43"))
	var btn_hover := make_button_style(Color("#32473D"), Color("#FDE68A"))
	var btn_pressed := make_button_style(Color("#18221D"), Color("#5EB372"))
	var btn_disabled := make_button_style(Color("#1A201E", 0.7), Color("#5E5746", 0.6))

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_color("font_color", "Button", Color("#FDF6E3"))
	theme.set_color("font_hover_color", "Button", Color("#FEF08A"))
	theme.set_color("font_pressed_color", "Button", Color("#A7F3D0"))
	theme.set_color("font_disabled_color", "Button", Color("#8F948B"))
	theme.set_font_size("font_size", "Button", 18)
	theme.set_font_size("font_size", "Label", 20)

	var panel_sb := make_panel_style()
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	var sep := StyleBoxLine.new()
	sep.color = Color("#C59B43", 0.45)
	sep.thickness = 2
	theme.set_stylebox("separator", "HSeparator", sep)
	theme.set_stylebox("separator", "VSeparator", sep)

	root.theme = theme

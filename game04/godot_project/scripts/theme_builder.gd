class_name TeaThemeBuilder
extends RefCounted

static var _cached_base_theme: Theme = null
static var _tex_cache: Dictionary = {}


static func _load_ui_tex(name: String) -> Texture2D:
	if _tex_cache.has(name):
		return _tex_cache[name] as Texture2D
	var path := "res://assets/pixel/ui/%s.png" % name
	if ResourceLoader.exists(path):
		var t := load(path) as Texture2D
		_tex_cache[name] = t
		return t
	return null


static func _configure_pixel_font(f: Font) -> void:
	if f is FontFile:
		var ff := f as FontFile
		ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	elif f is FontVariation:
		var fv := f as FontVariation
		if fv.base_font != null:
			_configure_pixel_font(fv.base_font)
		for fb in fv.fallbacks:
			if fb != null:
				_configure_pixel_font(fb)


static func get_base_font() -> Font:
	if _cached_base_theme == null and ResourceLoader.exists("res://assets/fonts/storybook_theme.tres"):
		_cached_base_theme = load("res://assets/fonts/storybook_theme.tres")
		if _cached_base_theme != null and _cached_base_theme.default_font != null:
			_configure_pixel_font(_cached_base_theme.default_font)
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


static func make_pixel_panel(parchment: bool = false, margin: int = 12) -> StyleBox:
	var tex := _load_ui_tex("panel_parchment" if parchment else "panel_dark")
	if tex != null:
		var st := StyleBoxTexture.new()
		st.texture = tex
		st.texture_margin_left = 12
		st.texture_margin_top = 12
		st.texture_margin_right = 12
		st.texture_margin_bottom = 12
		st.content_margin_left = margin
		st.content_margin_top = margin
		st.content_margin_right = margin
		st.content_margin_bottom = margin
		return st
	return make_pixel_box(Color("#FBF2D8") if parchment else Color(0.10, 0.06, 0.13, 0.94), Color("#D4AF37"), margin, 5)


static func make_pixel_btn(state: String) -> StyleBox:
	var tex := _load_ui_tex("btn_%s" % state)
	if tex != null:
		var st := StyleBoxTexture.new()
		st.texture = tex
		st.texture_margin_left = 8
		st.texture_margin_top = 8
		st.texture_margin_right = 8
		st.texture_margin_bottom = 8
		st.content_margin_left = 10
		st.content_margin_top = 6
		st.content_margin_right = 10
		st.content_margin_bottom = 6
		return st
	return make_pixel_box(Color("#261626"), Color("#D4AF37"), 9, 5)


static func apply_storybook_theme(root: Control) -> void:
	var theme := Theme.new()
	theme.default_font = get_base_font()
	theme.default_font_size = 18

	var btn_normal := make_pixel_btn("normal")
	var btn_hover := make_pixel_btn("hover")
	var btn_pressed := make_pixel_btn("pressed")

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_color("font_color", "Button", Color("#FDF6E3"))
	theme.set_color("font_hover_color", "Button", Color("#FEF08A"))
	theme.set_color("font_pressed_color", "Button", Color("#FDE68A"))
	theme.set_color("font_shadow_color", "Button", Color("#0D0712", 0.85))
	theme.set_constant("shadow_offset_x", "Button", 1)
	theme.set_constant("shadow_offset_y", "Button", 1)
	theme.set_font_size("font_size", "Button", 17)
	theme.set_font_size("font_size", "Label", 18)

	var sep := StyleBoxLine.new()
	sep.color = Color("#D4AF37", 0.55)
	sep.thickness = 2
	theme.set_stylebox("separator", "HSeparator", sep)

	root.theme = theme

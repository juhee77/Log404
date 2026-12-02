class_name ThemeBuilder
extends RefCounted

# ==============================================================================
# 동화풍 황동·마호가니·양피지 통일 UI 테마 (기본 회색 Godot 버튼 완전 제거)
# ==============================================================================
static func apply_storybook_theme(root: Control) -> void:
	var theme := Theme.new()

	# 기본 폰트 유지 (프로젝트 테마에서 상속되지만 명시적으로 스타일 오버라이드)
	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color("#342126")
	btn_normal.border_color = Color("#C59B43")
	btn_normal.set_border_width_all(2)
	btn_normal.set_corner_radius_all(8)
	btn_normal.set_content_margin_all(8)
	btn_normal.shadow_color = Color(0.04, 0.02, 0.05, 0.45)
	btn_normal.shadow_size = 3
	btn_normal.shadow_offset = Vector2(0, 2)

	var btn_hover := StyleBoxFlat.new()
	btn_hover.bg_color = Color("#4B2E34")
	btn_hover.border_color = Color("#FDE68A")
	btn_hover.set_border_width_all(2)
	btn_hover.set_corner_radius_all(8)
	btn_hover.set_content_margin_all(8)

	var btn_pressed := StyleBoxFlat.new()
	btn_pressed.bg_color = Color("#241519")
	btn_pressed.border_color = Color("#F59E0B")
	btn_pressed.set_border_width_all(2)
	btn_pressed.set_corner_radius_all(8)
	btn_pressed.set_content_margin_all(8)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_color("font_color", "Button", Color("#FDF6E3"))
	theme.set_color("font_hover_color", "Button", Color("#FEF08A"))
	theme.set_color("font_pressed_color", "Button", Color("#FDE68A"))

	var sep := StyleBoxLine.new()
	sep.color = Color("#C59B43", 0.45)
	sep.thickness = 2
	theme.set_stylebox("separator", "HSeparator", sep)
	theme.set_stylebox("separator", "VSeparator", sep)

	root.theme = theme

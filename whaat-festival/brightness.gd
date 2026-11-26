extends CanvasLayer

var value := 1.0
var rect: ColorRect
var mat: ShaderMaterial


func _ready() -> void:
	layer = 128                               # above the game, HUD and boot sequence
	process_mode = Node.PROCESS_MODE_ALWAYS

	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float brightness = 1.0;
void fragment() {
	COLOR = vec4(texture(screen_tex, SCREEN_UV).rgb * brightness, 1.0);
}
"""
	mat = ShaderMaterial.new()
	mat.shader = sh

	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = mat
	add_child(rect)
	set_brightness(1.0)


func set_brightness(v: float) -> void:
	value = v
	mat.set_shader_parameter("brightness", v)
	rect.visible = not is_equal_approx(v, 1.0)   # no screen copy at the default

shader_type canvas_item;
// Destello al recibir dano: mezcla el sprite hacia flash_color.
// COLOR ya trae la textura multiplicada por modulate.

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash);
}

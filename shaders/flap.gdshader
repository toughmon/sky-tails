shader_type canvas_item;
// 픽셀 날갯짓: 몸통에서 먼 열일수록 위아래로 더 옮긴다. 늘 점 단위로 옮기므로 그림이 뭉개지지 않는다.
uniform float wave = 0.0;                          // 날개 끝이 움직일 거리(점)
uniform float root : hint_range(0.0, 0.9) = 0.22;  // 움직이지 않는 몸통 폭의 비율
uniform float flash : hint_range(0.0, 1.0) = 0.0;  // 피격 번쩍임
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float reach = clamp((abs(UV.x - 0.5) * 2.0 - root) / (1.0 - root), 0.0, 1.0);
	vec2 at = UV - vec2(0.0, round(wave * reach) * TEXTURE_PIXEL_SIZE.y);
	vec4 c = texture(TEXTURE, at);
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	COLOR = c * tint;
}

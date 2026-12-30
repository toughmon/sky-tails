shader_type canvas_item;
// 드래곤 브레스: 위로 치솟는 불길. 색을 몇 단계로 끊어 픽셀 그림과 맞춘다.
uniform float power : hint_range(0.0, 1.0) = 1.0;
uniform float near = 0.1;          // 입 앞의 폭 / 끝의 폭
uniform vec2 points = vec2(200.0, 400.0);   // 가로세로 점 수

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = (floor(UV * points) + 0.5) / points;
	float up = 1.0 - at.y;
	float width = mix(near, 1.0, up) * max(power, 0.02);
	float side = (at.x - 0.5) * 2.0 / width;            // -1 ~ 1 이 불길 안쪽
	float dist = up * points.y;
	float n = noise(vec2(side * 5.0, dist * 0.045 - TIME * 14.0)) * 0.62 + noise(vec2(side * 11.0 + 7.0, dist * 0.11 - TIME * 24.0)) * 0.38;
	float heat = (1.0 - abs(side)) * 1.25 + (n - 0.5) * 1.15;
	vec4 c = vec4(0.0);
	if (heat > 0.92) c = vec4(1.0, 0.98, 0.80, 0.96);
	else if (heat > 0.62) c = vec4(1.0, 0.86, 0.24, 0.94);
	else if (heat > 0.36) c = vec4(1.0, 0.56, 0.08, 0.90);
	else if (heat > 0.14) c = vec4(0.93, 0.27, 0.06, 0.82);
	c.a *= step(0.02, power);
	COLOR = c;
}

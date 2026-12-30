shader_type canvas_item;
// 절반 해상도로 그린 전투 화면을 키운다. 정수 배가 아닌 화면에서도 점의 경계만 살짝 섞어 크기가 고르게 보인다.
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 seam = floor(p + 0.5);
	p = seam + clamp((p - seam) / max(fwidth(p), vec2(0.0001)), -0.5, 0.5);
	COLOR = texture(TEXTURE, p * TEXTURE_PIXEL_SIZE);
}

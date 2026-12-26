shader_type canvas_item;
// Junta os dois mundos: onde o olhar bate, aparece o papel impresso.
uniform sampler2D luz : filter_nearest;
uniform sampler2D escuro : filter_nearest;
uniform sampler2D tremor : filter_nearest;
uniform vec2 olho = vec2(192.0, 51.0);
uniform float angulo = 1.57;
uniform float abertura = 0.24;
uniform float ligado = 1.0;
uniform float quadro = 0.0;
uniform float aurora = 0.0;
uniform vec3 estouro = vec3(0.0); // x, y, raio da estrela de impacto
uniform vec3 lampiao = vec3(0.0); // x, y, raio
const vec2 TELA = vec2(384.0, 216.0);
void fragment() {
	vec2 p = floor(UV * TELA);
	float k = mod(floor(quadro / 4.0), 3.0);
	vec3 t = texture(tremor, (vec2(p.x + k * 384.0, p.y) + 0.5) / vec2(1152.0, 216.0)).rgb * 2.55;
	p = clamp(p + floor(t.rg + 0.5) - 1.0, vec2(0.0), TELA - 1.0);
	vec2 d = p - olho;
	vec2 e = vec2(cos(angulo), sin(angulo));
	float al = dot(d, e);
	float ac = abs(d.y * e.x - d.x * e.y);
	float serra = al > 20.0 ? mod(al + quadro * 3.0, 14.0) / 14.0 * 4.0 : 0.0;
	bool claro = ligado > 0.5 && al > 8.0 && ac < 5.0 + al * abertura - serra;
	if (abs(d.x) < 19.0 && abs(d.y) < 10.0) claro = false;
	vec2 g = p - lampiao.xy;
	if (lampiao.z > 1.0 && length(g) < lampiao.z + mod(floor(atan(g.y, g.x) * 5.0) + k, 2.0) * 3.0) claro = true;
	vec2 h = p - estouro.xy;
	if (estouro.z > 1.0) {
		float ponta = abs(fract(atan(h.y, h.x) * 11.0 / 6.28318 + estouro.x * 0.13) - 0.5) * 2.0;
		if (length(h) < estouro.z * mix(0.45, 1.0, ponta * ponta)) claro = true;
	}
	float r = length(d) + mod(atan(d.y, d.x) * 14.0, 2.0) * 9.0;
	if (aurora > 0.0 && r < aurora) claro = true;
	vec2 uv = (p + 0.5) / TELA;
	vec3 c = claro ? texture(luz, uv).rgb : texture(escuro, uv).rgb;
	float lum = dot(c, vec3(0.33));
	if (t.b > 1.5 && lum < 0.12) c = vec3(62.0, 92.0, 128.0) / 255.0;
	else if (t.b > 0.5 && claro && lum > 0.8) c = vec3(238.0, 164.0, 44.0) / 255.0;
	COLOR = vec4(c, 1.0);
}

shader_type canvas_item;
// Fundo do mundo claro: papel com raios talhados saindo do olho.
uniform vec2 olho = vec2(240.0, 91.0);
uniform float angulo = 1.57;
uniform float abertura = 0.24;
uniform float quadro = 0.0;
uniform float aurora = 0.0;
const vec3 PAPEL = vec3(240.0, 224.0, 186.0) / 255.0;
const vec3 AMBAR = vec3(238.0, 164.0, 44.0) / 255.0;
const vec3 TINTA = vec3(22.0, 17.0, 20.0) / 255.0;
void fragment() {
	vec2 d = floor(UV * vec2(480.0, 270.0)) - olho;
	vec2 e = vec2(cos(angulo), sin(angulo));
	float al = dot(d, e);
	float ac = d.y * e.x - d.x * e.y;
	float hw = 5.0 + al * abertura;
	float q = ac / max(hw, 1.0);
	float ray = fract(q * 4.5 + 0.25);
	vec3 c = PAPEL;
	if (aurora < 0.01 && al > 0.0 && abs(q) < 1.05) {
		if (ray > 0.42 && ray < 0.74 && al > 26.0) c = AMBAR;
		if (ray < 1.6 / max(hw / 4.5, 1.0) && al > 60.0 && mod(al - quadro * 4.0 + floor(q * 4.5) * 17.0, 64.0) < 30.0) c = TINTA;
	}
	COLOR = vec4(c, 1.0);
}

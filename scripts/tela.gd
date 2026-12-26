extends Node2D
## Desenha o mundo inteiro. Existem duas: a clara (papel) e a escura (tinta).

@export var clara := false
@onready var jogo: Node2D = owner
var tex := {}


func _ready() -> void:
	var v := "luz" if clara else "escuro"
	for n in ["farol", "faroleiro", "piaba", "peixao", "rei", "peixe-voador", "faroleiro-acoes", "ilha", "barril", "coroa", "olho", "onda0", "onda1", "onda2", "onda3"]:
		tex[n] = load("res://arte/%s-%s.png" % [n, v])
	tex.ceu = load("res://arte/ceu-escuro.png")
	tex.sol = load("res://arte/sol.png")


func _process(_dt: float) -> void:
	queue_redraw()


func quadro(nome: String, q: int, pos: Vector2, vira := false) -> void:
	var a: Dictionary = jogo.arte[nome]
	var t := Vector2(a.w, a.h)
	pos = pos.round() - Vector2(4, 4)
	if vira:
		draw_set_transform(pos + Vector2(t.x, 0), 0, Vector2(-1, 1))
	else:
		draw_set_transform(pos)
	draw_texture_rect_region(tex[nome], Rect2(Vector2.ZERO, t), Rect2(Vector2(q % 8, q / 8) * t, t))
	draw_set_transform(Vector2.ZERO)


func laco(nome: String, tag: String, t: float) -> int:
	var a: Dictionary = jogo.arte[nome]
	var total := 0.0
	for q in range(a.tags[tag][0], a.tags[tag][1] + 1):
		total += a.dur[q]
	t = fposmod(t, total)
	for q in range(a.tags[tag][0], a.tags[tag][1] + 1):
		if t < a.dur[q]:
			return q
		t -= a.dur[q]
	return a.tags[tag][1]


func _draw() -> void:
	var t: float = jogo.tempo
	if clara:
		if jogo.aurora > 0.0:
			draw_texture(tex.sol, Vector2(-24, roundf(lerpf(150, 40, ease(clampf(jogo.fim_t / 3.0, 0, 1), 0.35)))))
	else:
		draw_texture(tex.ceu, -jogo.MARGEM)
	draw_texture(tex.ilha, -jogo.MARGEM)
	# farol: o olho acompanha o facho
	var q := 13
	if jogo.piscada > 0.0:
		q = 11 if jogo.piscada > 0.05 else 9
	elif jogo.aceso():
		q = clampi(roundi((PI - jogo.angulo) / PI * 8.0), 0, 8)
		if jogo.fase != jogo.Fase.NOITE and fmod(t, 4.0) < 0.2:
			q = 9 + int(fmod(t, 4.0) / 0.05)
	quadro("farol", q, Vector2(150, 9))
	for i in jogo.danos.size():
		var l: int = jogo.danos[i]
		var n: int = jogo.danos.slice(0, i).count(l)
		var c := Vector2(192 + l * (76 - n * 9), 0)
		c.y = roundf(jogo.chao(c.x)) + 5 + n % 2 * 5
		draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -3), c + Vector2(-1, -5), c + Vector2(6, -2), c + Vector2(4, 4), c + Vector2(-4, 5)]), Color8(204, 52, 32))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-4, -2), c + Vector2(0, -3), c + Vector2(4, -1), c + Vector2(2, 2), c + Vector2(-3, 3)]), Color8(22, 17, 20))
	o_velho(t)
	onda(0, t)
	for p in jogo.peixes:
		var x: float = 192.0 + p.lado * p.boca
		if p.tipo == "peixe-voador":
			quadro("peixe-voador", p.q, Vector2(x - 53.0 if p.lado < 0 else x - 3.0, jogo.altura(p) - 24.0), p.lado > 0)
		elif p.tipo == "piaba":
			quadro("piaba", p.q, Vector2(x - 42.0 if p.lado < 0 else x - 6.0, 148 + p.fundo * 40.0), p.lado > 0)
		elif p.tipo == "peixao":
			quadro("peixao", p.q, Vector2(x - 98.0 if p.lado < 0 else x - 14.0, 106 + p.fundo * 54.0), p.lado > 0)
		else:
			o_rei(p, x)
	onda(1, t)
	for b in jogo.barris:
		if b.vida > 2.0 or fmod(b.vida, 0.3) > 0.12:
			draw_texture(tex.barril, Vector2(roundf(b.x) - 16, roundf(jogo.chao(b.x) - 28.0 if b.seco else 156 + sin(t * 2.2 + b.x) * 2.5)))
	onda(2, t)
	onda(3, t)
	as_lascas()
	for v in jogo.voando:
		var de: Vector2 = v.de
		var ate := Vector2(192, 51)
		var k := ease(v.t, 1.6)
		var pos := de.lerp(ate, k) + Vector2(0, -sin(k * PI) * 26)
		var im: Texture2D = tex[v.tipo]
		draw_texture(im, (pos - im.get_size() * 0.5).round())


func o_rei(p: Dictionary, x: float) -> void:
	var larg: float = jogo.arte.rei.w - 8.0
	var nariz := 98.0 * 1.65
	quadro("rei", p.q, Vector2(x - nariz if p.lado < 0 else x - (larg - nariz), 188.0 - 82.0 * 1.65 + p.fundo * 130.0), p.lado > 0)
	if p.est == "queimar":
		return
	var topo: Vector2 = jogo.topo_rei(p)
	for i in p.coroas:
		var bamba: float = sin(jogo.tempo * 5.0 + i) * (0.6 + i * 0.7)
		draw_texture(tex.coroa, (topo + Vector2(-16.0 + bamba, -21.0 - i * 13.0)).round())


func as_lascas() -> void:
	var c := [Color8(22, 17, 20), Color8(204, 52, 32), Color8(238, 164, 44), Color8(204, 52, 32)] if clara \
		else [Color8(240, 224, 186), Color8(204, 52, 32), Color8(238, 164, 44), Color8(62, 92, 128)]
	for l in jogo.lascas:
		var n: float = l.tam if l.t < l.dur * 0.6 else 1.0
		draw_rect(Rect2((l.p as Vector2).round(), Vector2(n, n)), c[l.cor])


func o_velho(t: float) -> void:
	var v: Dictionary = jogo.velho
	if v.imune > 0.0 and fmod(v.imune, 0.2) < 0.08:
		return
	var y: float = jogo.chao(v.x)
	var acao := ""
	match v.est:
		"livre":
			if v.carga:
				acao = "carregar" if v.anda else "segurar"
			else:
				var q := laco("faroleiro", "andar" if v.anda else "parado", t)
				quadro("faroleiro", q, Vector2(v.x - (36.0 if v.vira else 28.0), y - 70.0), v.vira)
				return
		_: acao = v.est
	var tt: float = t if acao in ["carregar", "segurar"] else v.t
	quadro("faroleiro-acoes", laco("faroleiro-acoes", acao, tt), Vector2(v.x - (72.0 if v.vira else 52.0), y - 96.0), v.vira)


func onda(i: int, t: float) -> void:
	var o: Array = jogo.arte.ondas[i]
	var larg: float = o[1]
	var passo := t * larg / 5.0 * (1.0 if i % 2 else -1.0)
	draw_texture(tex["onda%d" % i], Vector2(floorf(fposmod(passo, larg)) - larg - jogo.MARGEM.x, o[0] + roundf(sin(t * 1.25 + i * 1.6) * 1.5)))

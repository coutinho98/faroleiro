extends Node2D
## Moldura, marcadores e folhetos.

const TINTA := Color8(22, 17, 20)
const PAPEL := Color8(240, 224, 186)
const VERMELHO := Color8(204, 52, 32)
const AMBAR := Color8(238, 164, 44)
const NOITE := Color8(62, 92, 128)

@onready var jogo: Node2D = owner
var moldura: Texture2D = preload("res://arte/moldura.png")
var fonte: Texture2D = preload("res://arte/fonte.png")
var coroa: Texture2D = preload("res://arte/coroa-escuro.png")
var olho: Texture2D = preload("res://arte/olho-escuro.png")
const ESQ := Vector2(-48, -40)    ## cantos da tela larga
const DIR := Vector2(48, -40)
const BAIXO := Vector2(0, 14)


func _process(_dt: float) -> void:
	queue_redraw()


func largura(s: String, e := 1) -> int:
	var n := 0
	for c in s:
		n += int(jogo.arte.fonte.larg.get(c, 3)) + 1
	return (n - 1) * e


func texto(s: String, x: float, y: float, cor: Color, e := 1, meio := true) -> void:
	s = s.to_upper()
	if meio:
		x = roundf(x - largura(s, e) * 0.5)
	for c in s:
		var i: int = jogo.arte.fonte.ordem.find(c)
		if i >= 0:
			draw_texture_rect_region(fonte, Rect2(x, y - 3 * e, 8 * e, 12 * e), Rect2(i * 8, 0, 8, 12), cor)
		x += (int(jogo.arte.fonte.larg.get(c, 3)) + 1) * e


func caixa(r: Rect2) -> void:
	draw_rect(r.grow(2), TINTA)
	draw_rect(r, PAPEL)
	draw_rect(Rect2(r.position + Vector2(2, 2), r.size - Vector2(4, 4)), TINTA)
	draw_rect(Rect2(r.position + Vector2(3, 3), r.size - Vector2(6, 6)), PAPEL)


func _draw() -> void:
	if jogo.arte.is_empty():
		return
	os_letreiros()
	draw_texture(moldura, -jogo.MARGEM)
	if jogo.susto > 0.0 and fmod(jogo.susto, 0.14) > 0.05:
		for r in [Rect2(-48, -40, 480, 9), Rect2(-48, 221, 480, 9), Rect2(-48, -40, 9, 270), Rect2(423, -40, 9, 270)]:
			draw_rect(r, VERMELHO)
	if jogo.opcoes.aberta:
		jogo.opcoes.desenhar(self)
		return
	match jogo.fase:
		jogo.Fase.TITULO:
			titulo()
			texto("V" + str(ProjectSettings.get_setting("application/config/version", "")), -33, -25, PAPEL, 1, false)
			for i in [1, 2]:
				var r: Rect2 = jogo.botao(i)
				if not r.has_area():
					continue
				var em := r.has_point(get_local_mouse_position())
				draw_rect(r.grow(1), TINTA)
				draw_rect(r, VERMELHO if em else PAPEL)
				texto(["", "Opções", "Sair"][i], r.get_center().x, r.position.y + 4, PAPEL if em else TINTA)
		jogo.Fase.NOITE: marcadores()
		jogo.Fase.PAUSA:
			marcadores()
			caixa(Rect2(130, 66, 124, 76))
			texto("Pausa", 192, 74, VERMELHO, 2)
			for i in 3:
				var r: Rect2 = jogo.botao(i)
				if i == jogo.menu_sel:
					draw_rect(r, TINTA)
				texto(["Continuar", "Opções", "Sair"][i], 192, r.position.y + 4, PAPEL if i == jogo.menu_sel else TINTA)
		jogo.Fase.VITORIA:
			if jogo.fim_t > 1.6:
				if jogo.tem_rei():
					folheto("Caiu o rei!", ["Três coroas tinha o rei,", "três coroas foi perder.", "Quem governa a noite toda", "não governa o amanhecer."])
				else:
					folheto("Clareou!", ["Clareou, cantou o galo,", "foi-se embora a escuridão.", "Quem tem olho que não dorme", "guarda a ilha e guarda o chão."])
		jogo.Fase.DERROTA:
			if jogo.fim_t > 1.2:
				folheto("Escuridão", ["Apagou-se o olho aceso,", "veio o peixe e fez jantar.", "Mas cordel que acaba triste", "a gente torna a contar."])


func titulo() -> void:
	draw_set_transform(Vector2(-22, 14))
	caixa(Rect2(12, 40, 170, 136))
	texto("O", 97, 48, TINTA)
	for d in [Vector2(1, 1)]:
		texto("Faroleiro", 97 + d.x, 60 + d.y, AMBAR, 2)
	texto("Faroleiro", 97, 60, VERMELHO, 2)
	for i in 15:
		var x := 30 + i * 9
		draw_colored_polygon(PackedVector2Array([Vector2(x, 84), Vector2(x + 4, 79), Vector2(x + 8, 84)]), TINTA)
	var v := ["Sobe o peixe coroado", "quando a noite engole o mar.", "Abre o olho, faroleiro,", "que ele vem pra te jantar!"]
	for i in 4:
		texto(v[i], 97, 92 + i * 11, TINTA)
	texto("Mouse: olho   A/D: velho", 97, 141, NOITE)
	texto("Espaço: remo  S: consertar", 97, 151, NOITE)
	if fmod(jogo.tempo, 1.0) < 0.7:
		texto("Clique ou Enter", 97, 163, VERMELHO)
	draw_set_transform(Vector2.ZERO)


func folheto(nome: String, v: Array) -> void:
	caixa(Rect2(98, 54, 188, 112))
	texto(nome, 192, 64, VERMELHO, 2)
	for i in 4:
		texto(v[i], 192, 88 + i * 11, TINTA)
	texto("Noite %d   Peixes: %d" % [jogo.num, jogo.olhos] + ("   Coroas: %d" % jogo.coroas if jogo.coroas > 0 else ""), 192, 138, NOITE)
	if fmod(jogo.tempo, 1.0) < 0.7:
		texto("Clique: noite %d" % (jogo.num + 1) if jogo.fase == jogo.Fase.VITORIA else "Clique: tentar de novo", 192, 152, VERMELHO)


## onomatopeias que saltam da pancada
func os_letreiros() -> void:
	for l in jogo.letreiros:
		var k: float = l.t / l.dur
		var e: int = l.e
		if e == 2 and l.t < 0.06:
			e = 3
		var x: float = clampf(l.p.x, -8, 392)
		var y: float = roundf(l.p.y - ease(k, 0.4) * 16.0)
		if k > 0.75 and fmod(l.t, 0.08) < 0.04:
			continue
		for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1), Vector2(2, 2)]:
			texto(l.s, x + d.x, y + d.y, TINTA, e)
		texto(l.s, x, y, AMBAR if l.e == 1 else (PAPEL if l.t < 0.1 else VERMELHO), e)


func marcadores() -> void:
	draw_set_transform(ESQ)
	# azeite
	var baixo: bool = jogo.azeite < 25.0 and fmod(jogo.tempo, 0.5) < 0.25
	draw_rect(Rect2(13, 13, 72, 13), TINTA)
	draw_rect(Rect2(14, 14, 70, 11), VERMELHO if baixo else PAPEL, false)
	var n := ceili(jogo.azeite / 100.0 * 16.0)
	for i in 16:
		if i < n:
			draw_rect(Rect2(17 + i * 4, 17, 3, 5), PAPEL if jogo.pulo_azeite > 0.5 else (VERMELHO if jogo.foco or n <= 4 else AMBAR))
	var aviso := ""
	if jogo.seco:
		aviso = "Sem azeite!"
	elif jogo.fechado:
		aviso = "Olho fechado"
	else:
		aviso = "Azeite"
	texto(aviso, 15, 30, PAPEL, 1, false)
	# pedras da ilha
	draw_set_transform(DIR)
	for i in jogo.pedras_max:
		var r := Rect2(299 + i * 12, 14, 10, 8)
		draw_rect(r.grow(1), TINTA)
		if i < jogo.pedras:
			draw_rect(r, PAPEL)
			draw_line(r.position + Vector2(2, 5), r.position + Vector2(5, 5), TINTA)
			draw_line(r.position + Vector2(5, 3), r.position + Vector2(8, 3), TINTA)
		else:
			draw_rect(Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2(1, 1)), NOITE, false)
	draw_texture(olho, Vector2(244, 8 - roundf(sin(jogo.pulo_coroa * PI) * 5.0)))
	texto(str(jogo.olhos), 274, 15, PAPEL if jogo.pulo_coroa > 0.4 else AMBAR, 1, false)
	if jogo.coroas > 0:
		draw_texture(coroa, Vector2(242, 24))
		texto(str(jogo.coroas), 274, 36, AMBAR, 1, false)
	# a noite que passa: a lua anda ate o sol
	draw_set_transform(BAIXO)
	var k: float = clampf(jogo.noite / jogo.duracao, 0, 1)
	draw_rect(Rect2(134, 206, 116, 10), TINTA)
	var x := roundf(142 + k * 100.0)
	draw_circle(Vector2(243, 211), 4, VERMELHO)
	draw_rect(Rect2(140, 210, 104, 2), PAPEL)
	draw_rect(Rect2(140, 210, x - 140, 2), VERMELHO)
	draw_circle(Vector2(x, 211), 4, TINTA)
	draw_circle(Vector2(x, 211), 3, PAPEL)
	draw_circle(Vector2(x + 1, 210), 2, TINTA)
	draw_set_transform(Vector2.ZERO)
	o_chefe()
	if jogo.aviso_rei > 0.0:
		if fmod(jogo.aviso_rei, 0.5) < 0.36:
			draw_rect(Rect2(98, 70, 188, 26), TINTA)
			draw_rect(Rect2(100, 72, 184, 22), VERMELHO)
			texto("O Rei do Mar!", 192, 76, PAPEL, 2)
	elif jogo.aviso_mare > 0.0:
		if fmod(jogo.aviso_mare, 0.5) < 0.36:
			draw_rect(Rect2(118, 70, 148, 26), TINTA)
			draw_rect(Rect2(120, 72, 144, 22), VERMELHO)
			texto("Maré cheia!", 192, 76, PAPEL, 2)
	elif jogo.noite < 2.5 and jogo.num > 1:
		draw_rect(Rect2(140, 70, 104, 26), TINTA)
		draw_rect(Rect2(142, 72, 100, 22), PAPEL)
		texto("Noite %d" % jogo.num, 192, 76, VERMELHO, 2)
	# avisos sobre a cabeca do velho
	var v: Dictionary = jogo.velho
	var topo: float = jogo.chao(v.x) - 82.0
	if v.est == "martelar":
		draw_rect(Rect2(v.x - 14, topo + 4, 28, 6), TINTA)
		draw_rect(Rect2(v.x - 12, topo + 6, 24.0 * v.obra / jogo.tempo_conserto, 2), AMBAR)
	elif v.est == "livre" and jogo.pode_consertar() and fmod(jogo.tempo, 0.8) < 0.5:
		draw_rect(Rect2(v.x - 6, topo - 1, 12, 13), TINTA)
		texto("S", v.x, topo + 2, AMBAR)
	if v.carga and fmod(jogo.tempo, 0.6) < 0.4: # leve o azeite ate a porta
		var y := 122.0 + roundf(sin(jogo.tempo * 8.0) * 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(184, y - 1), Vector2(200, y - 1), Vector2(192, y + 9)]), TINTA)
		draw_colored_polygon(PackedVector2Array([Vector2(187, y), Vector2(197, y), Vector2(192, y + 6)]), AMBAR)
	if jogo.num == 1 and jogo.noite < 26.0 and jogo.aviso_mare <= 0.0:
		var dicas := ["Mouse: mantenha o olhar no peixe até queimar", "A/D: ande.  Espaço: bata com o remo", "Ilumine o barril, busque na praia, leve à porta", "Botão direito: fechar o olho e poupar azeite"]
		var dica: String = dicas[int(jogo.noite / 6.5)]
		var w := largura(dica.to_upper()) + 12
		draw_rect(Rect2(192 - w / 2.0, 200, w, 14), TINTA)
		texto(dica, 192, 204, PAPEL)
	elif jogo.rei_vivo() and jogo.aviso_rei <= 0.0 and jogo.num == jogo.noites_do_rei:
		draw_rect(Rect2(82, 200, 220, 14), TINTA)
		texto("Segure o clique no Rei e arranque as coroas", 192, 204, PAPEL)


## nome, vida da coroa da vez e quantas faltam
func o_chefe() -> void:
	for p in jogo.peixes:
		if p.tipo != "rei" or p.est == "queimar":
			continue
		draw_rect(Rect2(112, -27, 160, 11), TINTA)
		draw_rect(Rect2(113, -26, 158, 9), PAPEL, false)
		draw_rect(Rect2(115, -24, roundf(154.0 * clampf(p.vida / p.vida_max, 0, 1)), 5), AMBAR if p.lit and jogo.foco else VERMELHO)
		var s := "Rei do Mar"
		var w := largura(s.to_upper())
		draw_rect(Rect2(112, -15, w + 58, 13), TINTA)
		texto(s, 116, -12, PAPEL, 1, false)
		for i in 3:
			var x := 124.0 + w + i * 15.0
			var c := PackedVector2Array([Vector2(x, -5), Vector2(x - 1, -12), Vector2(x + 3, -9), Vector2(x + 5, -13), Vector2(x + 7, -9), Vector2(x + 11, -12), Vector2(x + 10, -5)])
			draw_colored_polygon(c, AMBAR if i < p.coroas else NOITE)

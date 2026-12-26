extends SceneTree
## Joga noites inteiras sem tela. Uso: testes/rodar.sh (partes em paralelo)
var falhas := 0

func confere(nome: String, ok: bool) -> void:
	print(("  ok    " if ok else "  FALHA ") + nome)
	if not ok:
		falhas += 1

## 0 = parado, 1 = varre, 2 = novato, 3 = bom jogador, 4 = perfeito, 5 = bom de olho mas com o velho parado
## Novato e bom jogador erram a mira e demoram a reagir, como gente.
func joga(j: Node, modo: int, semente: int, num := 1) -> Dictionary:
	seed(semente)
	var so_olho := modo == 5
	if so_olho:
		modo = 3
	var pensa := 0.0
	var ordem := {"x": 212.0, "faz": "", "lado": 1}
	j.num = num
	j.comecar()
	var dt := 1.0 / 30.0
	var reage: float = [0, 0, 0.7, 0.35, 0.0][modo]
	var erro: float = [0, 0, 0.13, 0.06, 0.0][modo]
	var espera := 0.0
	var mira := NAN
	var foco := false
	while j.fase == j.Fase.NOITE:
		espera -= dt
		if modo == 1:
			mira = PI * 0.5 + cos(j.noite * 0.9) * 1.1
		elif modo >= 2 and espera <= 0.0:
			espera = reage * randf_range(0.7, 1.3)
			var alvo := Vector2.INF
			var nota := 999.0
			var no_facho := false
			for p in j.peixes:
				if p.est == "queimar" or p.fundo > 0.5 or p.boca > (999.0 if modo == 2 else 215.0):
					continue
				var n: float = (p.boca - p.para) / p.vel + p.vida - (1.5 if p.lit else 0.0)
				if n < nota:
					nota = n
					alvo = j.centro(p)
					no_facho = p.lit
			if modo >= 3 and nota > 4.0 and j.azeite < 70.0:
				for b in j.barris:
					alvo = Vector2(b.x, 168)
			if alvo != Vector2.INF:
				mira = (alvo - j.OLHO).angle() + randfn(0.0, erro)
			if modo >= 3:
				foco = no_facho and nota < 4.0 and j.azeite > 40.0
			if j.rei_vivo() and no_facho:  # contra o Rei todo mundo aprende a fixar
				foco = j.azeite > 12.0
				if (alvo == Vector2.INF) != j.fechado:
					j.alternar_olho()
		j.cmd = {"gira": 0.0, "alvo": mira, "foco": foco, "anda": 0.0, "remo": false, "conserta": false}
		if modo >= 2 and not so_olho:
			pensa -= dt
			if pensa <= 0.0:
				pensa = maxf(0.05, reage * randf_range(0.7, 1.3))
				ordem = decide(j, modo)
			var dx: float = ordem.x - j.velho.x
			if absf(dx) > 5.0:
				j.cmd.anda = signf(dx)
			elif ordem.faz == "remo":
				if j.velho.vira != (ordem.lado < 0):
					j.cmd.anda = ordem.lado
				else:
					j.cmd.remo = true
					ordem.faz = ""
			elif ordem.faz == "conserta":
				j.cmd.conserta = true
		j.passo(dt)
	return {"venceu": j.fase == j.Fase.VITORIA, "pedras": j.pedras, "t": j.noite}

func decide(j: Node, modo: int) -> Dictionary:
	if j.velho.carga:
		return {"x": 192.0, "faz": "", "lado": 1}
	var melhor := {}
	var nota := 1.6 if modo > 2 else 1.0
	for p in j.peixes:
		if p.est == "queimar" or p.fundo > 0.5 or (p.lit and p.tipo in ["peixao", "piaba"] and p.vida < 0.7):
			continue
		var n: float = (p.boca - p.para) / p.vel
		if n < nota:
			nota = n
			melhor = {"x": clampf(192.0 + p.lado * (p.para - 26.0), 112, 274), "faz": "remo" if n < 0.5 else "", "lado": p.lado}
	if not melhor.is_empty():
		return melhor
	for b in j.barris:
		if b.seco and j.azeite < 80.0:
			return {"x": b.x, "faz": "", "lado": 1}
	if not j.danos.is_empty():
		var l: int = j.danos[0]
		return {"x": 192.0 + l * 48.0, "faz": "conserta", "lado": l}
	return {"x": 192.0, "faz": "", "lado": 1}

func serie(j: Node, modo: int, num: int, n := 40) -> int:
	var v := 0
	var ped := 0.0
	var tt := 0.0
	for s in n:
		var r := joga(j, modo, s + 1, num)
		v += int(r.venceu)
		ped += r.pedras
		tt += r.t
	print("  noite %d, %s: vence %d%%, sobram %.1f pedras, dura %.0fs" % [num, ["parado", "varrendo", "novato", "bom", "perfeito", "so o olho"][modo], v * 100 / n, ped / n, tt / n])
	return v * 100 / n

func _initialize() -> void:
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	j.robo = true
	root.add_child(j)
	await process_frame
	# sem argumento roda tudo; ou uma parte: -- regras | noite1 | noite3 | noite5
	var args := OS.get_cmdline_user_args()
	var parte: String = args[0] if args.size() > 0 else "tudo"
	if parte in ["tudo", "noite1"]:
		confere("quem nao joga perde", serie(j, 0, 1) == 0)
		confere("so varrer nao basta", serie(j, 1, 1) <= 10)
		var nov := serie(j, 2, 1)
		confere("noite 1: novato passa mais do que perde", nov >= 60 and nov <= 95)
		confere("noite 1: bom jogador passa", serie(j, 3, 1) >= 80)
		confere("noite 1: so mexer o olho e pior", serie(j, 5, 1) <= 75)
	if parte in ["tudo", "noite3"]:
		confere("noite 3: novato raramente passa", serie(j, 2, 3) <= 30)
		var b3 := serie(j, 3, 3)
		confere("noite 3: bom jogador sua", b3 >= 45 and b3 <= 90)
	if parte in ["tudo", "noite5"]:
		var b5 := serie(j, 3, 5)
		confere("noite 5: dificil para o bom jogador", b5 >= 8 and b5 <= 50)
		confere("noite 5: so o olho nao vence", serie(j, 5, 5) <= 5)
		confere("noite 5: possivel", serie(j, 4, 5) >= 40)
	if parte in ["tudo", "regras"]:
		j.num = 1
		# azeite seco fecha o olho e depois volta
		j.comecar(); j.azeite = 0.05; j.passo(0.05)
		confere("azeite seco apaga", j.seco and not j.aceso())
		for i in 200: j.prox_peixe = 99.0; j.prox_voador = 99.0; j.passo(0.05)
		confere("azeite volta sozinho", j.azeite > 0.0)
		# amanhecer
		j.comecar(); j.noite = j.duracao; j.passo(0.05)
		for i in 80: j.passo(0.05)
		confere("amanhece e ilumina tudo", j.fase == j.Fase.VITORIA and j.aurora > 400.0)
		j.comecar(); confere("recomeca limpo", j.aurora == 0.0 and j.peixes.is_empty() and j.pedras == j.pedras_max)
		# mergulho
		j.comecar(); j.novo_peixe(1, 0.5)
		var p: Dictionary = j.peixes[0]
		p.mergulhos = 1; p.boca = 130.0; p.vida = p.vida_max * 0.5
		j.angulo = (j.centro(p) - j.OLHO).angle(); j.cmd.alvo = j.angulo; j.cmd.foco = false
		for i in 12: j.passo(0.05)
		var vd: float = p.vida
		j.passo(0.05)
		confere("peixe mergulha e a luz nao pega", p.fundo > 0.9 and not p.lit and p.vida >= vd)
		for i in 50: j.passo(0.05)
		confere("volta a tona uma vez so", p.fundo < 0.1 and p.mergulhos == 0)
		# voador
		j.comecar(); j.fechado = true; j.novo_voador(-1)
		for i in 140: j.passo(0.05)
		confere("voador solto tira uma pedra", j.pedras == j.pedras_max - 1 and j.danos == [-1])
		j.comecar(); j.novo_voador(-1); p = j.peixes[0]; p.boca = 140.0
		for i in 20:
			j.angulo = (j.centro(p) - j.OLHO).angle(); j.cmd.alvo = j.angulo; j.passo(0.05)
		confere("voador queima rapido", p.est == "queimar" and j.pedras == j.pedras_max)
		# o velho
		var parado := {"gira": 0.0, "alvo": NAN, "foco": false, "anda": 0.0, "remo": false, "conserta": false}
		j.comecar(); j.cmd = parado.duplicate(); j.cmd.anda = 1.0
		for i in 60: j.prox_peixe = 99.0; j.passo(0.05)
		confere("anda e para na beira", j.velho.x == 278.0)
		j.comecar(); j.fechado = true; j.cmd = parado.duplicate(); j.velho.x = 246.0; j.novo_peixe(1, 0.0)
		p = j.peixes[0]; p.boca = p.para; p.espera = 9.0; j.cmd.remo = true; j.passo(0.05); j.cmd.remo = false
		for i in 16: j.passo(0.05)
		confere("remo empurra o peixao", p.boca > p.para + 20.0 and p.vida < p.vida_max)
		j.comecar(); j.fechado = true; j.cmd = parado.duplicate(); j.velho.x = 250.0; j.novo_voador(1)
		p = j.peixes[0]; p.boca = 94.0; j.cmd.remo = true; j.passo(0.05); j.cmd.remo = false
		for i in 5: j.passo(0.05)
		confere("remo derruba o voador", p.est == "queimar" and j.pedras == j.pedras_max)
		j.comecar(); j.cmd = parado.duplicate(); j.fechado = true; j.azeite = 20.0; j.velho.x = 270.0
		j.barris.append({"x": 278.0, "lado": 1, "luz": 1.0, "vida": 9.0, "lit": false, "seco": true}); j.passo(0.05)
		confere("pega o barril", j.velho.carga and j.barris.is_empty())
		j.cmd.anda = -1.0
		for i in 40:
			j.prox_peixe = 99.0
			if j.velho.carga: j.passo(0.05)
		confere("entrega na porta", not j.velho.carga and j.azeite > 45.0)
		j.comecar(); j.cmd = parado.duplicate(); j.morder(1); j.velho.x = 250.0; j.cmd.conserta = true
		for i in 60: j.prox_peixe = 99.0; j.passo(0.05)
		confere("conserta a pedra", j.pedras == j.pedras_max and j.danos.is_empty())
		j.comecar(); j.cmd = parado.duplicate(); j.velho.carga = true; j.derrubar()
		confere("mordido cai e larga o barril", j.velho.est == "tropecar" and j.barris.size() == 1)
		j.cmd.anda = 1.0; var xq: float = j.velho.x
		for i in 20: j.prox_peixe = 99.0; j.passo(0.05)
		confere("caido nao anda", j.velho.est == "caido" and absf(j.velho.x - xq) < 25.0)
		for i in 40: j.prox_peixe = 99.0; j.passo(0.05)
		confere("levanta sozinho", j.velho.est == "livre")
		j.cmd = parado.duplicate()
		# barril do mar ate a praia
		j.comecar(); j.barris.append({"x": 330.0, "lado": 1, "luz": 0.0, "vida": 14.0, "lit": false, "seco": false})
		j.angulo = (Vector2(330, 168) - j.OLHO).angle(); j.cmd.alvo = j.angulo
		for i in 60: j.prox_peixe = 99.0; j.passo(0.05)
		confere("barril iluminado encalha", j.barris.size() == 1 and j.barris[0].seco)
		# opcoes
		var op: Node = j.opcoes
		j.fase = j.Fase.TITULO
		var tecla := func(c: int) -> void:
			var e := InputEventKey.new(); e.physical_keycode = c; e.pressed = true; root.push_input(e)
		var clique := func(pos: Vector2) -> void:
			var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; e.position = pos + j.MARGEM; e.global_position = pos + j.MARGEM; root.push_input(e, true)
		clique.call(j.botao(1).get_center())
		confere("botao Opcoes abre sem comecar a noite", op.aberta and j.fase == j.Fase.TITULO)
		var antes_db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica"))
		tecla.call(KEY_DOWN); tecla.call(KEY_LEFT); tecla.call(KEY_LEFT)
		confere("teclado abaixa a musica", op.v.musica == 6 and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica")) < antes_db - 4.0)
		clique.call(Vector2(op.XV + 2 * 9 + 3, op.linha_y(2) + 3))
		confere("mouse regula os efeitos", op.v.efeitos == 3)
		clique.call(Vector2(op.XV - 5, op.linha_y(3) + 3))
		confere("zero deixa mudo", op.v.mar == 0 and AudioServer.is_bus_mute(AudioServer.get_bus_index("Mar")))
		confere("cada som no seu canal", j.get_node("Musica").bus == "Musica" and j.get_node("Mar").bus == "Mar" and j.sons.remo.bus == "Efeitos")
		tecla.call(KEY_TAB); tecla.call(KEY_TAB); tecla.call(KEY_RIGHT)
		j.num = 1
		confere("dificuldade muda a forca", op.aba == 2 and op.v.dif == 2 and is_equal_approx(j.forca(), 1.38 * 1.2))
		op.mudar("tremor", 0); j.tremida = 1.0; j.efeitos(0.01)
		confere("tremida zero nao treme", j.get_node("Composicao").position == -j.MARGEM)
		op.v = op.PADRAO.duplicate(); op.carregar()
		confere("fica salvo no disco", op.v.efeitos == 3 and op.v.dif == 2 and op.v.tremor == 0)
		clique.call(Vector2(192, op.linha_y(op.total() - 2) + 3))
		confere("restaurar padrao", op.v == op.PADRAO and is_equal_approx(j.nivel, 1.0))
		tecla.call(KEY_ESCAPE)
		confere("Esc fecha so as opcoes", not op.aberta and j.fase == j.Fase.TITULO)
		j.comecar(); tecla.call(KEY_ESCAPE); clique.call(Vector2(20, 20))
		confere("clique fora nao tira da pausa", j.fase == j.Fase.PAUSA)
		tecla.call(KEY_DOWN); tecla.call(KEY_ENTER)
		confere("pausa abre opcoes", op.aberta and j.fase == j.Fase.PAUSA)
		clique.call(Vector2(192, op.linha_y(op.total() - 1) + 3)); clique.call(j.botao(0).get_center())
		confere("Voltar e Continuar retomam a noite", not op.aberta and j.fase == j.Fase.NOITE)
		j.tremida = 0.0
		# impacto
		j.comecar(); j.cmd = parado.duplicate(); j.passo(0.01); j.morder(1)
		confere("mordida treme, estilhaca e grita", j.tremida == 1.0 and j.lascas.size() > 20 and j.letreiros.size() == 1)
		var nn: float = j.noite
		var mexeu := 0.0
		for i in 4:
			j.passo(0.02)
			mexeu = maxf(mexeu, (j.get_node("Composicao").position + j.MARGEM).length())
		confere("a pancada congela o jogo um instante", j.noite == nn)
		confere("e a tela treme sem passar da moldura", mexeu >= 3.0 and mexeu <= 11.0)
		for i in 40: j.prox_peixe = 99.0; j.passo(0.05)
		confere("e tudo volta ao normal", j.noite > nn and j.get_node("Composicao").position == -j.MARGEM and j.lascas.is_empty() and j.letreiros.is_empty())
		# piaba e Rei do Mar
		j.num = 1; j.comecar(); confere("noite 1 abre so com piaba", j.chance_peixao(0.0) == 0.0 and j.chance_peixao(1.0) > 0.3 and not j.tem_rei())
		j.fechado = true; j.cmd = parado.duplicate(); j.velho.x = 250.0; j.nova_piaba(1, 0.0)
		p = j.peixes[0]; p.boca = p.para; p.espera = 9.0; j.cmd.remo = true; j.passo(0.05); j.cmd.remo = false
		for i in 12: j.prox_peixe = 99.0; j.passo(0.05)
		confere("remo derruba a piaba", p.est == "queimar")
		for i in 40: j.prox_peixe = 99.0; j.passo(0.05)
		confere("e o olho dela vai para o farol", j.olhos == 1 and j.coroas == 0)
		j.num = 3; j.comecar(); j.cmd = parado.duplicate(); j.noite = j.duracao * 0.7; j.mares = 1; j.prox_peixe = 99.0; j.prox_voador = 99.0; j.passo(0.01)
		confere("o Rei vem na noite 3", j.rei_vivo() and j.peixes[0].coroas == 3)
		p = j.peixes[0]; j.noite = j.duracao - 0.1; j.fechado = true
		for i in 20: j.prox_peixe = 99.0; j.prox_voador = 99.0; j.passo(0.05)
		confere("nao amanhece com o Rei vivo", j.fase == j.Fase.NOITE)
		j.fechado = false; var l0: int = p.lado; var trocou := false; j.cmd.foco = true
		for i in 900:
			if j.fase != j.Fase.NOITE: break
			j.azeite = 100.0; j.pedras = 6; j.prox_peixe = 99.0; j.prox_voador = 99.0
			j.angulo = (j.centro(p) - j.OLHO).angle(); j.cmd.alvo = j.angulo; j.passo(0.05)
			trocou = trocou or (p.coroas == 2 and p.lado == -l0)
		confere("sem uma coroa ele volta do outro lado", trocou)
		confere("tres coroas a menos, o Rei cai e amanhece", j.fase == j.Fase.VITORIA and p.coroas == 0)
		for i in 40: j.passo(0.05)
		confere("as coroas ficam com o farol", j.coroas == 3)
		j.coroas = 0; j.num = 1
		# mare
		j.comecar(); j.noite = j.duracao * 0.45; j.passo(0.01)
		confere("mare cheia chama os dois lados", j.mares == 1 and j.fila.size() == 4)
		# teclado e mouse de verdade
		j.fase = j.Fase.TITULO
		var k := InputEventKey.new(); k.physical_keycode = KEY_ENTER; k.pressed = true
		root.push_input(k); confere("Enter comeca", j.fase == j.Fase.NOITE)
		var m := InputEventMouseButton.new(); m.button_index = MOUSE_BUTTON_RIGHT; m.pressed = true
		root.push_input(m); confere("botao direito fecha o olho", j.fechado)
		k = InputEventKey.new(); k.physical_keycode = KEY_Q; k.pressed = true
		root.push_input(k); confere("Q abre de novo", not j.fechado)
		k = InputEventKey.new(); k.physical_keycode = KEY_ESCAPE; k.pressed = true
		root.push_input(k); var n0: float = j.noite; j.passo(0.05)
		confere("Esc pausa", j.fase == j.Fase.PAUSA and j.noite == n0)
		root.push_input(k); confere("Esc continua", j.fase == j.Fase.NOITE)
		for par: Array in [[KEY_LEFT, "seta gira o olho"], [KEY_A, "A anda com o velho"], [KEY_SPACE, "espaco bate com o remo"]]:
			k = InputEventKey.new(); k.physical_keycode = par[0]; k.pressed = true
			Input.parse_input_event(k); Input.flush_buffered_events()
			j.comecar(); var a0: float = j.angulo; var x0: float = j.velho.x
			for i in 4: j.ler_comandos(); j.passo(0.05)
			confere(par[1], [j.angulo > a0 + 0.1, j.velho.x < x0 - 8.0, j.velho.est == "remar"][[KEY_LEFT, KEY_A, KEY_SPACE].find(par[0])])
			k = InputEventKey.new(); k.physical_keycode = par[0]; k.pressed = false
			Input.parse_input_event(k); Input.flush_buffered_events()
		j.fase = j.Fase.VITORIA; j.fim_t = 2.0; k = InputEventKey.new(); k.physical_keycode = KEY_ENTER; k.pressed = true
		root.push_input(k); confere("vencer leva a noite 2", j.num == 2 and j.fase == j.Fase.NOITE)
		j.fase = j.Fase.DERROTA; j.fim_t = 2.0
		root.push_input(k); confere("perder repete a noite", j.num == 2 and j.fase == j.Fase.NOITE)
	j.queue_free()
	await process_frame
	if parte in ["tudo", "regras"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://opcoes_teste.cfg"))
	print("FALHAS: ", falhas)
	quit(falhas)

extends Node2D
## O Faroleiro - regras da noite. O desenho fica em tela.gd (mundo) e interface.gd (textos).

enum Fase { TITULO, NOITE, PAUSA, VITORIA, DERROTA }

const TELA := Vector2(480, 270)
const MARGEM := Vector2(48, 40)  ## o mundo comeca em (-48, -40); o meio da ilha segue em x = 192
const LONGE := 250.0             ## de onde os bichos partem, contado do meio da ilha
const OLHO := Vector2(192, 51)
## centro = do nariz ao meio do corpo, e altura na tela; raio = folga do facho
const BICHOS := {
	"piaba": {"centro": Vector2(22, 162), "raio": 10.0},
	"peixao": {"centro": Vector2(46, 146), "raio": 16.0},
	"rei": {"centro": Vector2(68, 128), "raio": 24.0},
}
const ANG_MIN := 0.12            ## limites do olhar (0 = direita, PI = esquerda)
const ANG_MAX := PI - 0.12
const ABERTO := 0.24             ## largura do facho
const FOCADO := 0.11
const CHAO := [[96, 196], [104, 184], [116, 181], [124, 169], [140, 164], [150, 159], [236, 159], [250, 164], [262, 166], [270, 177], [284, 182], [292, 196]]
const PRAIA := 86.0               ## onde o barril encalha, a partir do meio

@export_group("Noite")
@export var duracao := 90.0       ## segundos ate amanhecer
@export var pedras_max := 6
@export_range(0.5, 2.0, 0.05) var dificuldade := 1.0  ## 1 = normal; mais alto = mais bichos e mais rapidos
@export_group("Azeite")
@export var gasto_aberto := 3.4   ## por segundo, olho aberto
@export var gasto_foco := 8.0     ## por segundo, olhar fixo
@export var ganho_fechado := 3.0  ## por segundo, olho fechado
@export var azeite_barril := 30.0
@export_group("Rei do Mar")
@export var noites_do_rei := 3    ## ele vem a cada tantas noites
@export var vida_coroa := 5.0     ## luz que cada coroa aguenta
@export_group("Facho")
@export var giro := 2.3           ## rad/s
@export var dano_foco := 2.4      ## multiplicador do olhar fixo
@export_group("Impacto")
@export_range(0.0, 2.0, 0.1) var tremor := 1.0   ## forca da tremida da tela (0 desliga)
@export var pausa_no_golpe := true               ## congela um instante na pancada
@export_group("Faroleiro")
@export var passo_livre := 80.0   ## px/s
@export var passo_carga := 52.0
@export var alcance_remo := 46.0
@export var tempo_conserto := 2.6 ## segundos por pedra
@export var tempo_caido := 2.0

var arte: Dictionary
var fase := Fase.TITULO
var tempo := 0.0                  ## relogio geral, move as animacoes
var noite := 0.0
var num := 1                      ## qual noite (cada uma mais dura)
var mares := 0
var aviso_mare := 0.0
var prox_voador := 20.0
var fila: Array[Dictionary] = []  ## bichos da mare que ainda vao entrar
var angulo := PI * 0.5
var vel := 0.0
var fechado := false
var foco := false
var seco := false
var azeite := 100.0
var pedras := 6
var coroas := 0                   ## tiradas do Rei do Mar, soma de todas as noites
var olhos := 0                    ## bichos queimados nesta noite
var rei_veio := false
var aviso_rei := 0.0
var recorde := 0
var peixes: Array[Dictionary] = []
var barris: Array[Dictionary] = []
var voando: Array[Dictionary] = []
var prox_peixe := 2.0
var prox_barril := 9.0
var ultimo_lado := 1
var aurora := 0.0
var fim_t := 0.0
var opcoes: Node
var nivel := 1.0                  ## vindos da tela de opcoes
var tremor_opcao := 1.0
var pausa_opcao := true
var clarao_opcao := true
var menu_sel := 0                 ## item marcado na pausa
var tremida := 0.0                ## 0 a 1
var relogio := 0.0                ## nao para na pausa do golpe
var congela := 0.0
var estouro := Vector3.ZERO
var estouro_t := 0.0
var susto := 0.0                  ## moldura vermelha
var pulo_coroa := 0.0
var pulo_azeite := 0.0
var lascas: Array[Dictionary] = []
var letreiros: Array[Dictionary] = []
var piscada := 0.0
var usa_mouse := true
var robo := false                 ## os testes assumem o comando
var cmd := {"gira": 0.0, "alvo": NAN, "foco": false, "anda": 0.0, "remo": false, "conserta": false}
# o velho: est = livre, remar, martelar, tropecar, caido
var velho := {"x": 212.0, "vira": false, "est": "livre", "t": 0.0, "anda": false, "carga": false, "bateu": false, "obra": 0.0, "imune": 0.0}
var danos: Array[int] = []        ## lado de cada pedra quebrada
var lampiao := 0.0
var sons := {}

@onready var mat_comp: ShaderMaterial = $Composicao.material
@onready var mat_raio: ShaderMaterial = $Luz/Raios.material


func _ready() -> void:
	position = MARGEM
	arte = JSON.parse_string(FileAccess.get_file_as_string("res://arte/arte.json"))
	mat_comp.set_shader_parameter("luz", $Luz.get_texture())
	mat_comp.set_shader_parameter("escuro", $Escuro.get_texture())
	for s: Array in [[$Musica, 1], [$Mar, 1], [$Queima, 1]]:
		var w: AudioStreamWAV = s[0].stream
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(w.get_length() * w.mix_rate)
	for n: String in ["remo", "pancada", "martelo", "olho"]:
		var a := AudioStreamPlayer.new()
		a.stream = load("res://som/%s.wav" % ("coroa" if n == "olho" else n))
		a.volume_db = -10.0
		if n == "olho":  # um tilintar curto e baixo, porque toca muito
			a.volume_db = -20.0
			a.pitch_scale = 1.6
		add_child(a)
		sons[n] = a
	opcoes = preload("res://scripts/opcoes.gd").new()
	opcoes.name = "Opcoes"
	add_child(opcoes)
	$Musica.play()
	$Mar.play()
	$Queima.play()
	$Queima.stream_paused = true
	# atalho para testar: jogar.sh 3 (noite 3) ou jogar.sh rei (direto no Rei do Mar)
	for a in OS.get_cmdline_user_args():
		if not robo and (a == "rei" or a.is_valid_int()):
			num = noites_do_rei if a == "rei" else maxi(1, int(a))
			comecar()
			if a == "rei":
				noite = duracao * 0.66


func comecar() -> void:
	fase = Fase.NOITE
	noite = 0.0
	azeite = 100.0
	pedras = pedras_max
	olhos = 0
	rei_veio = false
	aviso_rei = 0.0
	danos.clear()
	lascas.clear()
	letreiros.clear()
	congela = 0.0
	susto = 0.0
	velho = {"x": 212.0, "vira": false, "est": "livre", "t": 0.0, "anda": false, "carga": false, "bateu": false, "obra": 0.0, "imune": 0.0}
	peixes.clear()
	barris.clear()
	voando.clear()
	prox_peixe = 1.5
	prox_voador = 22.0 if num == 1 else 9.0
	mares = 0
	aviso_mare = 0.0
	fila.clear()
	prox_barril = 9.0
	aurora = 0.0
	fechado = false
	seco = false
	foco = false


func _unhandled_input(ev: InputEvent) -> void:
	ev = make_input_local(ev)
	if ev is InputEventMouseMotion:
		usa_mouse = true
	if ev is InputEventMouse and (fase == Fase.PAUSA or fase == Fase.TITULO):
		var b := botao_em(ev.position)
		if fase == Fase.PAUSA and b >= 0:
			menu_sel = b
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if b >= 0:
				escolher(b)
				return
			if fase == Fase.PAUSA:
				return
	if ev is InputEventJoypadButton and ev.pressed:
		match ev.button_index:
			JOY_BUTTON_START: pausar()
			JOY_BUTTON_BACK:
				if fase == Fase.TITULO or fase == Fase.PAUSA:
					opcoes.abrir()
					return
			JOY_BUTTON_DPAD_UP: menu_sel = posmod(menu_sel - 1, 3)
			JOY_BUTTON_DPAD_DOWN: menu_sel = posmod(menu_sel + 1, 3)
	var confirma: bool = (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed) \
		or (ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_A and ev.pressed)
	var fecha: bool = (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed) \
		or (ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_X and ev.pressed)
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.physical_keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: confirma = true
			KEY_Q, KEY_SHIFT: fecha = true
			KEY_ESCAPE, KEY_P:
				if fase == Fase.TITULO:
					sair()
				pausar()
			KEY_O:
				if fase == Fase.TITULO or fase == Fase.PAUSA:
					opcoes.abrir()
					return
			KEY_UP, KEY_W: menu_sel = posmod(menu_sel - 1, 3)
			KEY_DOWN, KEY_S: menu_sel = posmod(menu_sel + 1, 3)
			KEY_F11:
				opcoes.mudar("cheia", opcoes.v.cheia + 1)
			KEY_M: AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	if confirma:
		if fase == Fase.TITULO or ((fase == Fase.VITORIA or fase == Fase.DERROTA) and fim_t > 1.6):
			if fase == Fase.VITORIA:
				num += 1
			comecar()
		elif fase == Fase.PAUSA:
			escolher(menu_sel)
	elif fecha and fase == Fase.NOITE:
		alternar_olho()


## 0 continuar, 1 opcoes, 2 sair (no titulo so existem 1 e 2)
func botao(i: int) -> Rect2:
	if fase == Fase.PAUSA:
		return Rect2(136, 93 + i * 14, 112, 14)
	if i == 0 or (i == 2 and OS.has_feature("web")):
		return Rect2()
	return Rect2(346, 160 + i * 18, 68, 15)


func botao_em(p: Vector2) -> int:
	for i in 3:
		if botao(i).has_point(p):
			return i
	return -1


func escolher(i: int) -> void:
	match i:
		0: pausar()
		1: opcoes.abrir()
		2: sair()


## no navegador nao ha o que fechar: volta ao titulo
func sair() -> void:
	if not OS.has_feature("web"):
		get_tree().quit()
	elif fase != Fase.TITULO:
		get_tree().reload_current_scene()


func pausar() -> void:
	menu_sel = 0
	if fase == Fase.NOITE:
		fase = Fase.PAUSA
	elif fase == Fase.PAUSA:
		fase = Fase.NOITE


func alternar_olho() -> void:
	if seco:
		return
	fechado = not fechado
	piscada = 0.16
	$Fecha.play()


func _process(dt: float) -> void:
	if not robo:
		ler_comandos()
		passo(minf(dt, 0.05))


func ler_comandos() -> void:
	var a := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if absf(a) < 0.25:
		a = 0.0
	if Input.is_physical_key_pressed(KEY_A):
		a -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		a += 1.0
	cmd.anda = clampf(a, -1, 1)
	cmd.remo = Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	cmd.conserta = Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_E) or Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	var g := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	if absf(g) < 0.25:
		g = 0.0
	if Input.is_physical_key_pressed(KEY_LEFT):
		g -= 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT):
		g += 1.0
	if g != 0.0:
		usa_mouse = false
	cmd.gira = -clampf(g, -1, 1)
	cmd.alvo = (get_local_mouse_position() - OLHO).angle() if usa_mouse else NAN
	cmd.foco = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_UP) \
		or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER)


func aceso() -> bool:
	return not fechado and not seco and fase != Fase.DERROTA


func abertura() -> float:
	return FOCADO if foco else ABERTO


func tremer(f: float) -> void:
	tremida = minf(1.0, maxf(tremida, f))
	if tremor_opcao > 0.0:
		Input.start_joy_vibration(0, f * 0.5, f * 0.8, 0.12 + f * 0.15)


## pancada: tremida + pausa + estrela + letreiro
func impacto(pos: Vector2, f: float, grito := "", grande := false) -> void:
	tremer(f)
	if pausa_no_golpe and pausa_opcao:
		congela = maxf(congela, 0.03 + f * 0.07)
	estouro = Vector3(pos.x, pos.y, 26.0 + f * 26.0)
	estouro_t = 0.13 if clarao_opcao else 0.0
	if grito != "":
		letreiros.append({"s": grito, "p": pos + Vector2(0, -24), "t": 0.0, "dur": 0.75, "e": 2 if grande else 1})


## cor: 0 tinta/papel, 1 vermelho, 2 ambar, 3 agua
func espalhar(pos: Vector2, n: int, forca_: float, cor: int, sobe := 0.0, peso := 260.0) -> void:
	for i in n:
		if lascas.size() > 220:
			return
		var v := Vector2.from_angle(randf() * TAU) * forca_ * randf_range(0.3, 1.0) + Vector2(0, -sobe)
		lascas.append({"p": pos, "v": v, "t": 0.0, "dur": randf_range(0.3, 0.75), "cor": cor, "tam": randi_range(1, 3), "g": peso})


func efeitos(dt: float) -> void:
	relogio += dt
	tremida = maxf(0, tremida - dt * 2.3)
	estouro_t = maxf(0, estouro_t - dt)
	susto = maxf(0, susto - dt)
	pulo_coroa = maxf(0, pulo_coroa - dt * 4.0)
	pulo_azeite = maxf(0, pulo_azeite - dt * 3.0)
	for i in range(lascas.size() - 1, -1, -1):
		var l := lascas[i]
		l.t += dt
		l.v.y += l.g * dt
		l.p += l.v * dt
		if l.t > l.dur:
			lascas.remove_at(i)
	for i in range(letreiros.size() - 1, -1, -1):
		letreiros[i].t += dt
		if letreiros[i].t > letreiros[i].dur:
			letreiros.remove_at(i)
	var a := minf(tremida * tremida * 8.0 * tremor * tremor_opcao, 12.0)
	$Composicao.position = -MARGEM + Vector2(sin(relogio * 83.0) * a, cos(relogio * 67.0) * a * 0.8).round()
	mat_comp.set_shader_parameter("estouro", Vector3(estouro.x + MARGEM.x, estouro.y + MARGEM.y, estouro.z * minf(1.0, estouro_t * 14.0) if estouro_t > 0.0 else 0.0))


func passo(dt: float) -> void:
	if fase == Fase.PAUSA and opcoes.aberta:
		efeitos(dt)  # para sentir a tremida ao regular
	if fase != Fase.PAUSA:
		efeitos(dt)
		if congela > 0.0:
			congela -= dt
			return
		if fase == Fase.DERROTA and fim_t < 0.5:
			dt *= 0.35  # a queda da ilha passa em camera lenta
	if fase != Fase.PAUSA:
		tempo += dt
		piscada = maxf(0, piscada - dt)
	match fase:
		Fase.TITULO:
			angulo = PI * 0.5 + cos(tempo * 0.5) * 1.15
		Fase.NOITE:
			girar(dt)
			gastar(dt)
			chamar(dt)
			viver(dt)
			andar_peixes(dt)
			andar_barris(dt)
			noite += dt
			if rei_vivo():
				noite = minf(noite, duracao - 0.1)  # so amanhece quando ele cair
			if noite >= duracao:
				vencer()
		Fase.VITORIA:
			fim_t += dt
			aurora = minf(aurora + dt * 190.0, 520.0)
			andar_peixes(dt)
		Fase.DERROTA:
			fim_t += dt
			andar_peixes(dt)
	for i in range(voando.size() - 1, -1, -1):
		voando[i].t += dt / voando[i].dur
		if voando[i].t >= 1.0:
			chegou(voando[i])
			voando.remove_at(i)
	var quadro := floorf(tempo * 11.0)
	for m: ShaderMaterial in [mat_comp, mat_raio]:
		m.set_shader_parameter("angulo", angulo)
		m.set_shader_parameter("abertura", abertura())
		m.set_shader_parameter("quadro", quadro)
		m.set_shader_parameter("aurora", aurora)
	mat_comp.set_shader_parameter("ligado", 1.0 if aceso() and piscada < 0.06 else 0.0)
	var quer_luz := 0.0
	if fase != Fase.DERROTA and not velho.carga and velho.est in ["livre", "remar"]:
		quer_luz = 25.0 if velho.est == "livre" else 15.0
	lampiao = move_toward(lampiao, quer_luz, dt * 120.0)
	mat_comp.set_shader_parameter("lampiao", Vector3(MARGEM.x + velho.x + (-15.0 if velho.vira else 15.0), MARGEM.y + chao(velho.x) - 29.0, lampiao))
	$Queima.stream_paused = not (fase == Fase.NOITE and peixes.any(func(p): return p.lit))


## altura do chao da ilha
func chao(x: float) -> float:
	for i in range(1, CHAO.size()):
		if x <= CHAO[i][0]:
			return lerpf(CHAO[i - 1][1], CHAO[i][1], inverse_lerp(CHAO[i - 1][0], CHAO[i][0], x))
	return CHAO[-1][1]


func duracao_tag(nome: String, tag: String) -> float:
	var n := 0.0
	for q in range(arte[nome].tags[tag][0], arte[nome].tags[tag][1] + 1):
		n += arte[nome].dur[q]
	return n


func estado(e: String) -> void:
	velho.est = e
	velho.t = 0.0
	velho.bateu = false


func derrubar() -> void:
	if velho.imune > 0.0 or velho.est in ["tropecar", "caido"]:
		return
	if velho.carga:
		velho.carga = false
		barris.append({"x": velho.x, "lado": 1 if velho.x > 192.0 else -1, "luz": 1.0, "vida": 14.0, "lit": false, "seco": true})
	estado("tropecar")
	sons.pancada.play()
	impacto(Vector2(velho.x, chao(velho.x) - 40.0), 0.75, "Ai!", true)
	espalhar(Vector2(velho.x, chao(velho.x) - 45.0), 10, 90.0, 2, 50.0)


func pode_consertar() -> bool:
	return not danos.is_empty() and not velho.carga and danos.has(-1 if velho.x < 192.0 else 1) and absf(velho.x - 192.0) > 34.0


func viver(dt: float) -> void:
	velho.t += dt
	velho.imune = maxf(0, velho.imune - dt)
	velho.anda = false
	match velho.est:
		"tropecar":
			velho.x = clampf(velho.x + (34.0 if velho.x < 192.0 else -34.0) * dt * 2.0, 108, 278)
			if velho.t >= 0.25:
				estado("caido")
		"caido":
			if velho.t >= tempo_caido:
				estado("livre")
				velho.imune = 1.5
		"remar":
			velho.x = clampf(velho.x + cmd.anda * passo_livre * 0.35 * dt, 108, 278)
			if velho.t >= 0.14 and velho.t < 0.3:
				golpe()
			if velho.t >= duracao_tag("faroleiro-acoes", "remar"):
				estado("livre")
		"martelar":
			var antes := int(velho.obra / 0.4)
			velho.obra += dt
			if int(velho.obra / 0.4) != antes:
				sons.martelo.pitch_scale = randf_range(0.92, 1.1)
				sons.martelo.play()
				tremer(0.22)
				espalhar(Vector2(velho.x + (-26.0 if velho.vira else 26.0), chao(velho.x) - 8.0), 5, 70.0, 2, 40.0)
			if velho.obra >= tempo_conserto:
				velho.obra = 0.0
				danos.erase(-1 if velho.x < 192.0 else 1)
				pedras += 1
				$Barril.play()
				letreiros.append({"s": "Consertou!", "p": Vector2(velho.x, chao(velho.x) - 84.0), "t": 0.0, "dur": 0.9, "e": 1})
				espalhar(Vector2(velho.x, chao(velho.x) - 6.0), 14, 80.0, 0, 60.0)
			if not cmd.conserta or cmd.anda != 0.0 or not pode_consertar():
				velho.obra = 0.0
				estado("livre")
		"livre":
			if cmd.remo and not velho.carga:
				estado("remar")
				sons.remo.play()
				return
			if cmd.conserta and cmd.anda == 0.0 and pode_consertar():
				velho.vira = velho.x < 192.0
				velho.obra = 0.0
				estado("martelar")
				return
			if cmd.anda != 0.0:
				velho.anda = true
				if randf() < dt * 9.0:
					espalhar(Vector2(velho.x, chao(velho.x)), 1, 14.0, 0, 18.0, 60.0)
				velho.vira = cmd.anda < 0.0
				velho.x = clampf(velho.x + cmd.anda * (passo_carga if velho.carga else passo_livre) * dt, 108, 278)
			if velho.carga and absf(velho.x - 192.0) < 7.0:
				velho.carga = false
				azeite = minf(100.0, azeite + azeite_barril)
				$Barril.play()
				pulo_azeite = 1.0
				letreiros.append({"s": "+Azeite", "p": Vector2(192, 116), "t": 0.0, "dur": 0.9, "e": 1})
				espalhar(Vector2(192, 142), 16, 80.0, 2, 50.0)


## o remo empurra os grandes para o mar e derruba piaba e voador
func golpe() -> void:
	if velho.bateu:
		return
	var s := -1 if velho.vira else 1
	for p in peixes:
		if p.est == "queimar" or p.fundo > 0.5:
			continue
		var nariz: float = 192.0 + p.lado * p.boca
		var dist: float = (nariz - velho.x) * s
		if p.tipo == "peixe-voador":
			dist = (centro(p).x - velho.x) * s
			if dist > -14.0 and dist < alcance_remo + 14.0:
				velho.bateu = true
				queimou(p)
				impacto(centro(p), 0.6, "Pá!", true)
				espalhar(centro(p), 16, 130.0, 1, 30.0)
		elif p.tipo == "piaba" and p.lado == s and dist > -30.0 and dist < alcance_remo:
			velho.bateu = true
			queimou(p)
			impacto(centro(p), 0.5, "Pá!", true)
			espalhar(centro(p), 12, 120.0, 1, 30.0)
		elif p.lado == s and dist > -30.0 and dist < alcance_remo:
			if p.tipo != "rei":
				p.vida -= 0.35
			p.empurra = 34.0
			p.escuro = 0.0
			p.est = "andar"
			p.t = 0.0
			p.espera = 1.0
			velho.bateu = true
			impacto(Vector2(nariz, 142), 0.7, ["Pá!", "Tome!", "Lapada!"].pick_random(), true)
			espalhar(Vector2(nariz, 142), 18, 140.0, 0, 40.0)
	if velho.bateu:
		sons.pancada.pitch_scale = randf_range(0.88, 1.15)
		sons.pancada.play()


func girar(dt: float) -> void:
	var quer := 0.0
	if not is_nan(cmd.alvo):
		var a: float = cmd.alvo
		if a < -PI * 0.5:
			a += TAU
		quer = clampf((clampf(a, ANG_MIN, ANG_MAX) - angulo) * 9.0, -giro, giro)
	else:
		quer = cmd.gira * giro
	if foco:
		quer *= 0.55
	vel = move_toward(vel, quer, 14.0 * dt)
	angulo = clampf(angulo + vel * dt, ANG_MIN, ANG_MAX)


func gastar(dt: float) -> void:
	foco = cmd.foco and aceso()
	if aceso():
		azeite -= (gasto_foco if foco else gasto_aberto) * dt
		if azeite <= 0.0:
			azeite = 0.0
			seco = true
			foco = false
			piscada = 0.16
			$Fecha.play()
	else:
		azeite = minf(100.0, azeite + ganho_fechado * dt)
		if seco and azeite >= 12.0:
			seco = false
			fechado = false
			piscada = 0.16


## Quanto do facho pega num alvo de raio r.
func iluminado(p: Vector2, r: float) -> bool:
	if aurora > 0.0:
		return p.distance_to(OLHO) < aurora
	if not aceso():
		return false
	var d := p - OLHO
	var e := Vector2.from_angle(angulo)
	var al := d.dot(e)
	return al > 8.0 and absf(d.cross(e)) < 5.0 + al * abertura() + r


func chamar(dt: float) -> void:
	prox_peixe -= dt
	prox_barril -= dt
	prox_voador -= dt
	aviso_mare = maxf(0, aviso_mare - dt)
	aviso_rei = maxf(0, aviso_rei - dt)
	var k := clampf(noite / duracao, 0, 1)
	var f := forca()
	if prox_voador <= 0.0 and duracao - noite > 4.0:
		prox_voador = lerpf(13.0, 7.5, k) / f * randf_range(0.8, 1.2)
		novo_voador(1 if randf() < 0.5 else -1)
	if tem_rei() and not rei_veio and noite >= duracao * 0.7:
		rei_veio = true
		novo_rei(1 if randf() < 0.5 else -1)
	# mare cheia: dois ataques por noite, pelos dois lados (na noite do Rei, so o primeiro)
	if mares < (1 if tem_rei() else 2) and noite >= duracao * [0.45, 0.8][mares]:
		mares += 1
		aviso_mare = 3.0
		tremer(0.65)
		for x: float in [0.0, 384.0]:
			espalhar(Vector2(x, 184), 22, 90.0, 3, 110.0)
		$Morde.play()
		for l: int in [-1, 1]:
			fila.append({"t": 1.8, "voa": false, "lado": l})
			fila.append({"t": 3.6 if l < 0 else 4.8, "voa": true, "lado": l})
			if num >= 4:
				fila.append({"t": 6.0, "voa": false, "lado": l})
	for i in range(fila.size() - 1, -1, -1):
		fila[i].t -= dt
		if fila[i].t <= 0.0:
			if fila[i].voa:
				novo_voador(fila[i].lado)
			else:
				if num == 1 and mares == 1:
					nova_piaba(fila[i].lado, k)
				else:
					novo_peixe(fila[i].lado, k)
			fila.remove_at(i)
	if prox_peixe <= 0.0 and duracao - noite > 5.0:
		prox_peixe = lerpf(6.0, 2.9, k) / f * randf_range(0.85, 1.15)
		if randf() < 0.7:
			ultimo_lado = -ultimo_lado
		if rei_vivo():
			prox_peixe *= 2.0
		if randf() < chance_peixao(k):
			novo_peixe(ultimo_lado, k)
		else:
			prox_peixe *= 0.7  # miudas vem em cardume
			nova_piaba(ultimo_lado, k)
	if prox_barril <= 0.0:
		prox_barril = randf_range(11.0, 15.0)
		var l := 1 if randf() < 0.5 else -1
		barris.append({"x": 192.0 + l * randf_range(125, 195), "lado": l, "luz": 0.0, "vida": 14.0, "lit": false, "seco": false})


## quanto aperta (a noite seguinte pesa mais em chance_peixao, no mergulho e na vida deles)
func forca() -> float:
	return dificuldade * nivel * 1.38


## as miudas abrem a noite, os grandes chegam depois; a cada noite eles vem mais cedo
func chance_peixao(k: float) -> float:
	return clampf((k - 0.2) * 0.9 + 0.22 * (num - 1), 0.0, 0.85)


func tem_rei() -> bool:
	return num % noites_do_rei == 0


func rei_vivo() -> bool:
	return peixes.any(func(p): return p.tipo == "rei")


## rapido e fragil: pula por cima das ondas e se joga na ilha
func novo_voador(lado: int) -> void:
	peixes.append({"tipo": "peixe-voador", "lado": lado, "boca": LONGE, "vel": 27.0 * sqrt(forca()), "vida": 0.4, "vida_max": 0.4,
		"para": 84.0, "t": 0.0, "est": "voar", "q": 0, "lit": false, "salto": randf(), "fundo": 0.0, "escuro": 0.0})


func bicho(tipo: String, lado: int, vel_: float, vida: float, para: float) -> Dictionary:
	return {"tipo": tipo, "mergulhos": 0, "mergulho": 0.0, "fundo": 0.0, "escuro": 0.0, "empurra": 0.0, "lado": lado, "boca": LONGE, "vel": vel_, "vida": vida, "vida_max": vida,
		"para": para, "t": randf() * 0.5, "est": "andar", "q": 0, "lit": false, "mordeu": false, "espera": 0.0}


func nova_piaba(lado: int, k: float) -> void:
	peixes.append(bicho("piaba", lado, lerpf(14.0, 20.0, k) * randf_range(0.85, 1.2) * sqrt(forca()), 0.7 + k * 0.3, 80.0 + randf_range(-6, 8)))


## o chefe: tres coroas, uma por vez. A cada uma que perde, mergulha e volta do outro lado
func novo_rei(lado: int) -> void:
	var p := bicho("rei", lado, 15.0 * sqrt(forca()), vida_coroa, 92.0)
	p.coroas = 3
	p.troca = false
	peixes.append(p)
	aviso_rei = 3.0
	rugir()
	espalhar(Vector2(192 + lado * 200, 184), 40, 130.0, 3, 130.0)


func rugir() -> void:
	tremer(0.9)
	$Morde.pitch_scale = 0.55
	$Morde.play()


func perder_coroa(p: Dictionary) -> void:
	p.coroas -= 1
	voando.append({"tipo": "coroa", "de": topo_rei(p), "t": 0.0, "dur": 1.2})
	impacto(topo_rei(p), 0.8, ["Caiu o rei!", "Mais uma!", "Coroa!"][p.coroas], true)
	espalhar(topo_rei(p), 26, 130.0, 2, 60.0)
	if p.coroas <= 0:
		queimou(p)
		return
	rugir()
	p.vida = p.vida_max
	p.vel *= 1.2
	p.est = "andar"
	p.t = 0.0
	p.empurra = 0.0
	p.mergulho = 2.4
	p.troca = true
	espalhar(Vector2(centro(p).x, 180), 40, 110.0, 3, 130.0)


## onde assenta a coroa de baixo
func topo_rei(p: Dictionary) -> Vector2:
	var a: Dictionary = arte.rei
	var c: Array = a.cabeca[p.q]
	return Vector2(192.0 + p.lado * (p.boca + 98.0 * 1.65 - c[0]), 188.0 - 82.0 * 1.65 + c[1] + p.fundo * 130.0)


func queimou(p: Dictionary) -> void:
	p.est = "queimar"
	p.t = 0.0
	if fase == Fase.NOITE:
		voando.append({"tipo": "olho", "de": centro(p), "t": 0.0, "dur": 0.9})


## lado 1 = vem da direita, -1 = da esquerda
func novo_peixe(lado: int, k: float) -> void:
	var v: float = lerpf(11.0, 17.0, k) * randf_range(0.85, 1.25) * sqrt(forca())
	var vida := 1.5 + k * 0.9 + 0.04 * (num - 1)
	var mergulha := randf() < minf(0.85, 0.15 + k * 0.3 + 0.08 * (num - 1))
	var p := bicho("peixao", lado, v, vida, 78.0 + randf_range(-8, 8))
	p.mergulhos = int(mergulha)
	peixes.append(p)


## centro do corpo; "boca" e a distancia da boca ate o meio da ilha
func centro(p: Dictionary) -> Vector2:
	if p.tipo == "peixe-voador":
		return Vector2(192.0 + p.lado * (p.boca + 26.0), altura(p))
	var c: Vector2 = BICHOS[p.tipo].centro
	return Vector2(192.0 + p.lado * (p.boca + c.x), c.y)


## arco do salto do voador
func altura(p: Dictionary) -> float:
	return 172.0 - absf(sin(p.salto * PI)) * 58.0


func andar_peixes(dt: float) -> void:
	for i in range(peixes.size() - 1, -1, -1):
		var p := peixes[i]
		var voa: bool = p.tipo == "peixe-voador"
		var rei: bool = p.tipo == "rei"
		var miudo: bool = voa or p.tipo == "piaba"
		p.lit = p.est != "queimar" and p.fundo < 0.5 and iluminado(centro(p), 9.0 if voa else BICHOS[p.tipo].raio)
		if p.lit:
			p.escuro = 0.0
		elif p.est != "queimar":
			# no escuro a tinta seca e o bicho se refaz
			p.escuro += dt
			if p.escuro > 1.0:
				p.vida = minf(p.vida_max, p.vida + 0.3 * dt)
		if not voa and p.est != "queimar":
			if p.mergulhos > 0 and p.vida < p.vida_max * 0.55 and p.boca > p.para + 14.0 and aurora <= 0.0:
				p.mergulhos -= 1
				p.mergulho = 2.0
				espalhar(Vector2(centro(p).x, 180), 24, 80.0, 3, 120.0)
			p.mergulho = maxf(0, p.mergulho - dt)
			p.fundo = move_toward(p.fundo, 1.0 if p.mergulho > 0.0 else 0.0, dt * (1.6 if rei else 3.5))
			if rei and p.troca and p.fundo >= 1.0:
				p.troca = false
				p.lado = -p.lado
				p.boca = 190.0
				espalhar(Vector2(centro(p).x, 184), 24, 90.0, 3, 110.0)
		if p.lit:
			if randf() < dt * (26.0 if foco else 13.0):
				espalhar(centro(p) + Vector2(randf_range(-30, 30), randf_range(-24, 16)) * (0.5 if miudo else (1.7 if rei else 1.0)), 1, 22.0, randi_range(1, 2), 34.0, -40.0)
			p.vida -= dt * (dano_foco if foco else (0.4 if rei else 1.0)) * (6.0 if aurora > 0.0 else 1.0)
			if p.vida <= 0.0 and rei and fase == Fase.NOITE and p.coroas > 1:
				perder_coroa(p)
			elif p.vida <= 0.0:
				if rei and fase == Fase.NOITE:
					perder_coroa(p)
				else:
					queimou(p)
				$Cinza.pitch_scale = randf_range(0.9, 1.15) * (1.3 if miudo else (0.6 if rei else 1.0))
				$Cinza.play()
				if fase == Fase.NOITE:
					tremer(1.0 if rei else (0.25 if miudo else 0.42))
					espalhar(centro(p), 12 if miudo else 34, 100.0, 1, 50.0, 90.0)
					espalhar(centro(p), 8 if miudo else 20, 80.0, 2, 60.0, -30.0)
		p.t += dt * (0.55 if p.lit else 1.0)
		var tag: Array = arte[p.tipo].tags[p.est]
		var dur: Array = arte[p.tipo].dur
		var t: float = p.t
		var q: int = tag[0]
		while q < tag[1] and t >= dur[q]:
			t -= dur[q]
			q += 1
		var acabou: bool = q == tag[1] and t >= dur[q]
		p.q = q
		match p.est:
			"voar":
				if acabou:
					p.t = 0.0
				p.salto += dt / 1.5
				p.boca -= p.vel * dt * (0.6 if p.lit else 1.0)
				if absf(centro(p).x - velho.x) < 13.0 and altura(p) > chao(velho.x) - 62.0 and velho.imune <= 0.0 and not velho.est in ["remar", "tropecar", "caido"]:
					derrubar()
				if p.boca <= p.para:
					p.est = "queimar"
					p.t = 0.0
					morder(p.lado)
			"andar":
				if acabou:
					p.t = 0.0
				if p.empurra > 0.0:
					var e: float = minf(p.empurra, 130.0 * dt)
					p.empurra -= e
					p.boca = minf(LONGE, p.boca + e)
				elif p.boca > p.para:
					p.boca -= p.vel * dt * (0.4 if p.lit else 1.0 + p.fundo * 0.5)
				else:
					p.espera -= dt * (0.4 if p.lit else 1.0)
					if p.espera <= 0.0 and fase == Fase.NOITE:
						p.est = "morder"
						p.t = 0.0
						p.mordeu = false
			"morder":
				if q - int(tag[0]) == 2 and not p.mordeu:
					p.mordeu = true
					morder(p.lado)
					if absf(192.0 + p.lado * p.boca - velho.x) < (36.0 if rei else 24.0):
						derrubar()
				if acabou:
					p.est = "andar"
					p.t = 0.0
					p.espera = 2.6
			"queimar":
				if acabou:
					peixes.remove_at(i)
					if rei and fase == Fase.NOITE:
						noite = duracao  # caiu o rei, clareia


func morder(lado: int) -> void:
	if fase != Fase.NOITE:
		return
	pedras -= 1
	danos.append(lado)
	susto = 0.35 if clarao_opcao else 0.0
	var onde := Vector2(192 + lado * 78, 158)
	impacto(onde, 1.0, "Crás!", true)
	espalhar(onde, 26, 150.0, 0, 70.0)
	espalhar(onde, 10, 110.0, 1, 60.0)
	$Morde.pitch_scale = 1.0
	$Morde.play()
	if pedras <= 0:
		fase = Fase.DERROTA
		fim_t = 0.0
		foco = false


## iluminado, o barril vem para a praia; o velho pega ao encostar
func andar_barris(dt: float) -> void:
	for i in range(barris.size() - 1, -1, -1):
		var b := barris[i]
		b.vida -= dt
		b.lit = not b.seco and iluminado(Vector2(b.x, 168), 8.0)
		if b.lit:
			b.luz += dt
		if b.luz >= 0.7 and not b.seco:
			var alvo: float = 192.0 + b.lado * PRAIA
			b.x = move_toward(b.x, alvo, 42.0 * dt)
			b.vida = maxf(b.vida, 3.0)
			if b.x == alvo:
				b.seco = true
				b.vida = 18.0
		if b.seco and velho.est == "livre" and not velho.carga and absf(velho.x - b.x) < 14.0:
			velho.carga = true
			$Fecha.play()
			barris.remove_at(i)
		elif b.vida <= 0.0:
			barris.remove_at(i)


func chegou(v: Dictionary) -> void:
	pulo_coroa = 1.0
	espalhar(OLHO, 8, 70.0, 2)
	if v.tipo == "coroa":
		coroas += 1
		$Coroa.play()
	else:
		olhos += 1
		sons.olho.play()


func vencer() -> void:
	fase = Fase.VITORIA
	fim_t = 0.0
	foco = false
	recorde = maxi(recorde, num)
	fila.clear()
	$Coroa.play()

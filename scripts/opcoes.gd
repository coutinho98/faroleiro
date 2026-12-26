extends Node
## Tela de opcoes: guarda, aplica e desenha (quem chama desenhar() e a interface.gd).

const CAIXA := Rect2(62, 16, 260, 178)
const Y0 := 72.0
const PASSO := 14.0
const XV := 204.0                 ## onde comecam os valores
var PADRAO := {
	"geral": 10, "musica": 8, "efeitos": 8, "mar": 8,
	"cheia": 0 if OS.has_feature("web") else 1, "janela": 1, "escala": 1, "vsync": 1,
	"dif": 1, "tremor": 5, "pausa": 1, "clarao": 1,
}
const GANHO := {"geral": 0.0, "musica": 9.0, "efeitos": 6.0, "mar": 5.0}  ## dB a mais em cada canal
const ABAS := ["Som", "Vídeo", "Jogo", "Teclas"]
const LINHAS := [
	[["geral", "Volume geral"], ["musica", "Música"], ["efeitos", "Efeitos"], ["mar", "Som do mar"]],
	[["cheia", "Tela", ["Janela", "Cheia"]], ["janela", "Tamanho da janela", ["960 x 540", "1440 x 810", "1920 x 1080"]],
		["escala", "Escala", ["Pixel exato", "Preencher"]], ["vsync", "Sincronia vertical", ["Não", "Sim"]]],
	[["dif", "Dificuldade", ["Fácil", "Normal", "Difícil"]], ["tremor", "Tremida da tela"],
		["pausa", "Pausa no golpe", ["Não", "Sim"]], ["clarao", "Clarões", ["Não", "Sim"]]],
	[],
]
const TECLAS := [["Mouse ou setas", "girar o olho"], ["Segurar clique", "fixar o olhar"], ["Botão direito ou Q", "fechar o olho"],
	["A / D", "andar"], ["Espaço", "bater com o remo"], ["Segurar S", "consertar"]]

var v := PADRAO.duplicate()
var aberta := false
var aba := 0
var sel := 0
var arquivo := "user://opcoes.cfg"
@onready var jogo: Node2D = get_parent()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if jogo.robo:
		arquivo = "user://opcoes_teste.cfg"
	for b: String in ["Musica", "Efeitos", "Mar"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for a in jogo.find_children("*", "AudioStreamPlayer", true, false):
		a.bus = "Musica" if a.name == "Musica" else ("Mar" if a.name == "Mar" else "Efeitos")
	if AudioServer.get_bus_effect_count(0) == 0:
		var lim := AudioEffectHardLimiter.new()  # segura os picos quando tudo toca junto
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, lim)
	carregar()
	if OS.has_feature("web"):
		v.cheia = 0  # o navegador so abre tela cheia depois de um clique, e o Esc sai dela
		get_window().size_changed.connect(func() -> void: v.cheia = int(get_window().mode == Window.MODE_FULLSCREEN))
	for id: String in v:
		aplicar(id)


func carregar() -> void:
	var c := ConfigFile.new()
	if c.load(arquivo) != OK:
		return
	for id: String in PADRAO:
		var x: Variant = c.get_value("opcoes", id, PADRAO[id])
		if x is int:
			v[id] = clampi(x, 0, maximo(id))


func salvar() -> void:
	var c := ConfigFile.new()
	for id: String in v:
		c.set_value("opcoes", id, v[id])
	c.save(arquivo)


func maximo(id: String) -> int:
	for pagina: Array in LINHAS:
		for l: Array in pagina:
			if l[0] == id and l.size() > 2:
				return l[2].size() - 1
	return 10


func aplicar(id: String) -> void:
	var bus: int = AudioServer.get_bus_index({"geral": "Master", "musica": "Musica", "efeitos": "Efeitos", "mar": "Mar"}.get(id, ""))
	if bus >= 0:
		# 8 e o volume original de cada som; geral vai ate 10
		var k: float = v[id] / (10.0 if id == "geral" else 8.0)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(k * k, 0.0001)) + GANHO[id])
		AudioServer.set_bus_mute(bus, v[id] == 0)
		return
	match id:
		"dif": jogo.nivel = [0.8, 1.0, 1.2][v.dif]
		"tremor": jogo.tremor_opcao = v.tremor / 5.0
		"pausa": jogo.pausa_opcao = v.pausa == 1
		"clarao": jogo.clarao_opcao = v.clarao == 1
	if jogo.robo:
		return  # os testes nao mexem na janela
	var w := get_window()
	match id:
		"cheia", "janela":
			if v.cheia == 1:
				if w.mode != Window.MODE_FULLSCREEN:
					w.mode = Window.MODE_FULLSCREEN
			else:
				if w.mode != Window.MODE_WINDOWED:
					w.mode = Window.MODE_WINDOWED
				if OS.has_feature("web"):
					return  # quem manda no tamanho e a pagina
				var livre := DisplayServer.screen_get_usable_rect(w.current_screen)
				var t: Vector2i = Vector2i(480, 270) * (v.janela + 2)
				w.size = t.min(livre.size)
				w.position = livre.position + (livre.size - w.size) / 2
		"escala": w.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL if v.escala == 1 else Window.CONTENT_SCALE_STRETCH_INTEGER
		"vsync": DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync == 1 else DisplayServer.VSYNC_DISABLED)


func mudar(id: String, novo: int) -> void:
	var m := maximo(id)
	novo = clampi(novo, 0, m) if m == 10 else posmod(novo, m + 1)
	if novo == v[id]:
		return
	v[id] = novo
	aplicar(id)
	salvar()
	if id == "tremor":
		jogo.tremer(0.9)
	elif id in ["geral", "efeitos"]:
		jogo.sons.pancada.play()
	elif id != "musica" and id != "mar":
		jogo.sons.martelo.play()


func abrir() -> void:
	aberta = true
	aba = 0
	sel = 0
	jogo.sons.remo.play()


func fechar() -> void:
	aberta = false
	jogo.sons.remo.play()


func total() -> int:
	return LINHAS[aba].size() + 2


func ativar(i: int, sentido: int) -> void:
	var n: int = LINHAS[aba].size()
	if i < n:
		var id: String = LINHAS[aba][i][0]
		mudar(id, v[id] + sentido)
	elif sentido > 0:
		if i == n:
			for id: String in PADRAO:
				if v[id] != PADRAO[id]:
					v[id] = PADRAO[id]
					aplicar(id)
			salvar()
			jogo.sons.martelo.play()
		else:
			fechar()


func trocar_aba(i: int) -> void:
	aba = posmod(i, ABAS.size())
	sel = 0
	jogo.sons.remo.play()


func linha_y(i: int) -> float:
	var n: int = LINHAS[aba].size()
	return Y0 + i * PASSO if i < n else 158.0 + (i - n) * 14.0


func _input(ev: InputEvent) -> void:
	if not aberta:
		return
	if ev is InputEventMouse:
		var p: Vector2 = jogo.make_input_local(ev).position
		var clicou: bool = ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT
		var arrasta: bool = ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT
		for i in total():
			if absf(p.y - linha_y(i) - 3.5) < PASSO * 0.5 and CAIXA.has_point(p):
				if not arrasta:
					sel = i
				if clicou or arrasta:
					clicar(i, p, clicou)
		if clicou and p.y > 44 and p.y < 62 and CAIXA.has_point(p):
			trocar_aba(clampi(int((p.x - CAIXA.position.x - 6) / 62.0), 0, 3))
		get_viewport().set_input_as_handled()
	elif ev is InputEventKey or ev is InputEventJoypadButton:
		var c := -1
		if ev is InputEventKey:
			c = ev.physical_keycode if ev.pressed else -1
		elif ev.pressed:
			c = {JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN, JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT,
				JOY_BUTTON_A: KEY_ENTER, JOY_BUTTON_B: KEY_ESCAPE, JOY_BUTTON_LEFT_SHOULDER: KEY_Q, JOY_BUTTON_RIGHT_SHOULDER: KEY_TAB}.get(ev.button_index, -1)
		match c:
			KEY_UP, KEY_W: sel = posmod(sel - 1, total())
			KEY_DOWN, KEY_S: sel = posmod(sel + 1, total())
			KEY_LEFT, KEY_A: ativar(sel, -1)
			KEY_RIGHT, KEY_D:
				if sel < LINHAS[aba].size():
					ativar(sel, 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: ativar(sel, 1)
			KEY_TAB, KEY_E: trocar_aba(aba + 1)
			KEY_Q: trocar_aba(aba - 1)
			KEY_ESCAPE: fechar()
		if c != KEY_F11 and c != KEY_M:
			get_viewport().set_input_as_handled()


func clicar(i: int, p: Vector2, clicou: bool) -> void:
	if i >= LINHAS[aba].size():
		if clicou:
			ativar(i, 1)
		return
	var id: String = LINHAS[aba][i][0]
	if maximo(id) == 10:
		if p.x > XV - 10 and p.x < XV + 106:
			mudar(id, ceili((p.x - XV) / 9.0))
	elif clicou:
		mudar(id, v[id] + (-1 if p.x < XV + 14 and p.x > XV - 10 else 1))


func seta(ui: Node2D, x: float, y: float, lado: int, cor: Color) -> void:
	ui.draw_colored_polygon(PackedVector2Array([Vector2(x + lado * 4, y + 3.5), Vector2(x, y), Vector2(x, y + 7)]), cor)


func desenhar(ui: Node2D) -> void:
	var tinta: Color = ui.TINTA
	ui.caixa(CAIXA)
	ui.texto("Opções", 192, 26, ui.VERMELHO, 2)
	for i in ABAS.size():
		var r := Rect2(CAIXA.position.x + 8 + i * 62, 46, 58, 14)
		if i == aba:
			ui.draw_rect(r, tinta)
		ui.texto(ABAS[i], r.position.x + 29, 50, ui.PAPEL if i == aba else tinta)
	ui.draw_rect(Rect2(CAIXA.position.x + 8, 60, 244, 2), tinta)
	var linhas: Array = LINHAS[aba]
	for i in linhas.size():
		var l: Array = linhas[i]
		var y := linha_y(i)
		var on := i == sel
		if on:
			ui.draw_rect(Rect2(CAIXA.position.x + 8, y - 4, 244, 14), tinta)
		var cor: Color = ui.PAPEL if on else tinta
		ui.texto(l[1], CAIXA.position.x + 14, y, cor, 1, false)
		if l.size() == 2:
			for k in 10:
				var b := Rect2(XV + k * 9, y, 7, 7)
				if k < v[l[0]]:
					ui.draw_rect(b, ui.AMBAR if on else ui.VERMELHO)
				else:
					ui.draw_rect(Rect2(b.position + Vector2(3, 3), Vector2(2, 2)), cor)
			ui.texto(str(v[l[0]]), XV + 100, y, cor)
		else:
			ui.texto(l[2][v[l[0]]], XV + 48, y, ui.AMBAR if on else ui.VERMELHO)
			seta(ui, XV + 2, y, -1, cor)
			seta(ui, XV + 94, y, 1, cor)
	if aba == 1 and v.cheia == 1:
		ui.texto("O tamanho só vale no modo janela", 192, 134, ui.NOITE)
	elif aba == 2:
		ui.texto("Clarões: os brilhos fortes das pancadas", 192, 134, ui.NOITE)
	elif aba == 3:
		for i in TECLAS.size():
			ui.texto(TECLAS[i][0], CAIXA.position.x + 18, 68 + i * 13, ui.VERMELHO, 1, false)
			ui.texto(TECLAS[i][1], XV - 2, 68 + i * 13, tinta, 1, false)
	for k in 2:
		var i := linhas.size() + k
		var y := linha_y(i)
		if i == sel:
			ui.draw_rect(Rect2(132, y - 4, 120, 14), tinta)
		ui.texto(["Restaurar padrão", "Voltar"][k], 192, y, ui.PAPEL if i == sel else tinta)

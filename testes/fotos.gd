extends SceneTree
## Tira fotos das telas. Uso: godot --path . -s testes/fotos.gd -- PASTA
func foto(j: Node, nome: String) -> void:
	j.passo(0.0001)
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nome + ".png")

func _initialize() -> void:
	seed(3)
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	j.robo = true
	root.add_child(j)
	await process_frame
	j.tempo = 7.0
	for i in 20: j.passo(0.05)
	await foto(j, "1-titulo")
	j.opcoes.abrir()
	for i in 4:
		j.opcoes.aba = i
		j.opcoes.sel = 1 if i < 3 else 0
		await foto(j, "o-%d" % i)
	j.opcoes.aberta = false
	j.comecar()
	j.noite = 40.0
	j.pausar()
	await foto(j, "p-pausa")
	j.pausar()
	j.novo_peixe(-1, 0.4); j.novo_peixe(1, 0.4); j.nova_piaba(1, 0.4)
	j.peixes[0].boca = 100.0; j.peixes[1].boca = 82.0; j.peixes[2].boca = 170.0
	j.barris.append({"x": 330.0, "lado": 1, "luz": 0.0, "vida": 14.0, "lit": false, "seco": false})
	j.cmd = {"gira": 0.0, "alvo": (j.centro(j.peixes[1]) - j.OLHO).angle(), "foco": false, "anda": 0.0, "remo": false, "conserta": false}
	for i in 24: j.passo(0.05)
	await foto(j, "2-noite")
	for i in 20: j.passo(0.05)
	await foto(j, "3-queima")
	j.num = 2; j.comecar(); j.noite = j.duracao * 0.45
	j.novo_peixe(1, 0.5); j.novo_voador(-1); j.novo_voador(-1); j.novo_peixe(-1, 0.5)
	j.peixes[0].boca = 120.0; j.peixes[0].mergulho = 9.0; j.peixes[0].fundo = 1.0
	j.peixes[1].boca = 128.0; j.peixes[1].salto = 0.4; j.peixes[1].vida = 9.0; j.peixes[2].boca = 172.0; j.peixes[2].salto = 0.15
	j.peixes[3].boca = 190.0
	j.cmd.alvo = (j.centro(j.peixes[1]) - j.OLHO).angle(); j.angulo = j.cmd.alvo
	for i in 3: j.passo(0.05)
	await foto(j, "3b-mare")
	j.alternar_olho()
	j.noite = 8.0
	for i in 12: j.passo(0.05)
	await foto(j, "4-fechado")
	# o Rei do Mar
	j.num = 3; j.comecar(); j.noite = 70.0; j.mares = 1; j.rei_veio = true; j.novo_rei(1); j.nova_piaba(-1, 0.5); j.prox_peixe = 99.0; j.prox_voador = 99.0
	var r: Dictionary = j.peixes[0]; r.boca = 110.0; j.peixes[1].boca = 120.0; j.aviso_rei = 0.0; j.fechado = false
	j.angulo = 2.6; j.cmd.alvo = 2.6
	for i in 10: j.passo(0.05)
	await foto(j, "r-escuro")
	j.angulo = (j.centro(r) - j.OLHO).angle(); j.cmd.alvo = j.angulo; j.cmd.foco = true
	for i in 12: j.passo(0.05)
	await foto(j, "r-luz")
	for i in 100:
		j.cmd.alvo = (j.centro(r) - j.OLHO).angle()
		j.passo(0.05)
		if r.coroas < 3: break
	j.congela = 0.0
	for i in 5: j.passo(0.03)
	await foto(j, "r-coroa")
	r.fundo = 0.0; r.mergulho = 0.0; r.troca = false; r.boca = 95.0; r.espera = 0.0; j.fechado = true
	for i in 60:
		j.passo(0.03)
		if r.mordeu: break
	j.congela = 0.0; j.passo(0.02)
	await foto(j, "r-morde")
	j.fechado = false; j.cmd.foco = false
	# o velho trabalhando
	j.num = 1; j.comecar(); j.noite = 14.0; j.prox_peixe = 99.0; j.prox_voador = 99.0
	j.novo_peixe(1, 0.0); j.peixes[0].boca = j.peixes[0].para; j.peixes[0].espera = 9.0
	j.velho.x = 244.0; j.cmd = {"gira": 0.0, "alvo": 2.6, "foco": false, "anda": 0.0, "remo": true, "conserta": false}; j.angulo = 2.6
	for i in 60:
		j.passo(0.02)
		if j.velho.bateu: break
	j.passo(0.02)
	await foto(j, "a-remo")
	j.congela = 0.0
	for i in 6: j.passo(0.02)
	j.morder(-1); j.passo(0.02)
	await foto(j, "a-mordida")
	j.comecar(); j.noite = 40.0; j.prox_peixe = 99.0; j.prox_voador = 99.0; j.cmd.remo = false; j.velho.x = 236.0; j.velho.carga = true; j.cmd.anda = -1.0
	j.barris.append({"x": 106.0, "lado": -1, "luz": 1.0, "vida": 9.0, "lit": false, "seco": true}); j.angulo = 2.3; j.cmd.alvo = 2.3
	for i in 9: j.passo(0.05)
	await foto(j, "b-carga")
	j.comecar(); j.noite = 40.0; j.prox_peixe = 99.0; j.prox_voador = 99.0; j.cmd.anda = 0.0; j.velho.x = 146.0; j.morder(-1); j.morder(-1); j.morder(1); j.cmd.conserta = true; j.angulo = 0.6; j.cmd.alvo = 0.6
	for i in 24: j.passo(0.05)
	await foto(j, "c-conserto")
	j.cmd.conserta = false; j.passo(0.05); j.derrubar()
	for i in 14: j.passo(0.05)
	await foto(j, "d-caido")
	j.noite = j.duracao
	for i in 24: j.passo(0.05)
	await foto(j, "5-amanhecer")
	for i in 60: j.passo(0.05)
	await foto(j, "6-vitoria")
	quit()

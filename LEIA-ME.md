# O Faroleiro

Abra na Godot 4.8 e aperte F5.

- Mouse (ou setas): gira o olho. Segurar clique (ou seta para cima): fixa o olhar
- Botão direito ou Q: fecha/abre o olho e poupa azeite
- A/D: anda com o faroleiro. Espaço: remo. Segurar S: conserta pedra quebrada
- Rei do Mar: vem a cada 3 noites, no fim. Segure o clique nele para queimar as três coroas, uma de cada vez; o remo o empurra
- Barril: ilumine, espere encalhar na praia, pegue e leve à porta do farol
- Esc: pausa. O: opções (no título ou na pausa). M: som. F11: alterna tela cheia/janela

A arte vem de `/media/shadys/aseprite/faroleiro/cordel`. Depois de reexportar os sprites: `python3 ferramentas/arte.py`.
Dificuldade: clique no nó `Jogo` em `cenas/jogo.tscn` e ajuste no Inspetor.
Testes: `testes/rodar.sh`. Para pular etapas: `./jogar.sh 3` (noite 3) ou `./jogar.sh rei` (direto no Rei do Mar)
Versão web: `web/exportar.sh` gera `builds/web/faroleiro-web.zip`, pronto para subir no Dokploy (build type Dockerfile).

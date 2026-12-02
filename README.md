# Mansão da Chinelada

Abra `project.godot` no Godot 4.7 e pressione **F5** para iniciar **Mansão da Chinelada**, o jogo das baratas. A cena principal já está configurada em [`game/mansao/mansao.tscn`](game/mansao/mansao.tscn). Para abrir a cena manualmente, dê dois cliques nela no painel **Sistema de Arquivos** e pressione **F6**.

Cada barata vale 5 moedas. Siga as baratas que escapam pela grelha para encontrar o quarto do portal. A porta abre aos 120 abates acumulados.

| Comando | Ação |
|---|---|
| WASD e mouse | Andar e mirar |
| Esquerdo / direito, com um chinelo | Dar uma chinelada / arremessar e receber o chinelo de volta |
| Esquerdo / direito, com duas armas | Acionar a mão correspondente. Clique para arremessar, segure para pulverizar |
| E junto à bancada do arsenal | Comprar habilidades, escolher as armas das mãos e reabastecer as latas |
| Esc | Fechar a bancada ou pausar a caçada |

### Ajustes no Inspector

- Em `game/mansao/arsenal/economia.tres`, ajuste preços, recompensa, capacidade das latas e meta do quarto. Com os valores iniciais, seis abates compram Sola larga e dez compram o primeiro spray.
- Em `game/mansao/combate/ajustes_armas.tres`, ajuste o arco do golpe, a distância e a velocidade do arremesso, a abertura do jato e a duração do contato necessária para abater.
- Em `game/mansao/mundo/infestacao.tres`, ajuste a quantidade de baratas e o intervalo entre levas antes e depois da abertura. Os limites iniciais são 22 e 40.

O editor conserva o nome **Taverna do Tapa** para manter o diretório de dados dos protótipos anteriores. O jogo alterna os arquivos `user://mansao_chinelada_0.json` e `user://mansao_chinelada_1.json` e recupera a revisão válida mais recente.

### Referências de design

- [Balanceamento da progressão](docs/mansao-da-chinelada/balanceamento.md)
- [Matemática 3D e desempenho](docs/mansao-da-chinelada/matematica-3d-e-desempenho.md)
- [Game feel do combate](docs/mansao-da-chinelada/game-feel.md)

### Roteiro de validação manual

1. Mate a barata do tapete com o esquerdo. Arremesse o chinelo na barata da parede e caminhe enquanto ele volta. Após os dois abates, confira o saldo de 10 moedas.
2. Junte 50 moedas e compre o primeiro spray. Segure o jato por dois segundos e solte. A lata deve conservar aproximadamente seis segundos. Compare uma dupla de baratas exposta com uma barata atrás de um móvel.
3. Depois de comprar o segundo chinelo, arremesse-o enquanto o primeiro retorna. Com dois sprays, esvazie um só e veja se o outro mantém sua reserva. Reabasteça na bancada.
4. Observe as baratas saindo pela grelha. Ao chegar a 120 abates, entre no quarto e saia do jogo. Abra novamente e confira o acesso, o saldo, as habilidades, as mãos e a carga das latas.
5. Com o quarto aberto e a infestação cheia, consulte **Depurador → Monitores**. Registre resolução, FPS, tempo de física e cômodo em que houve queda. A meta inicial é 60 FPS em 1280 × 720.

## Protótipos anteriores

### Taverna do Tapa

Abra `game/taverna/duelo.tscn` e pressione **F6** para entrar na taverna. No quadro, desafie o ladrão, o cavaleiro e o troll. Cada primeira vitória libera o rival seguinte. Visite o alquimista para gastar as bolsas em dano ou renda permanente. Moedas, melhorias e rivais vencidos são salvos após cada vitória e compra. Segure a mão à direita com o botão esquerdo e arraste até a bochecha. Solte e pegue a mão de novo para o próximo tapa.

O [PRD](PRD-taverna-do-tapa.md) descreve o combate e a progressão planejada.

### Malware Destroyer

Idle 2D para desktop, em Godot 4.7 / GDScript, sem dependências externas.

## Jogar

Abra `project.godot` no Godot e pressione **F6** na cena `main.tscn`. As bolas jogam sozinhas. Use os créditos dos blocos destruídos para comprar potência, velocidade e agentes no painel da direita. As três fases avançam automaticamente; a campanha termina em **Sistema limpo**.

O jogo salva a cada 5 segundos, ao comprar upgrades, trocar de fase, perder foco e sair. Retoma os blocos e suas vidas, recolocando as bolas na região inicial. **Reiniciar campanha** pede confirmação e zera o progresso.

## Criar fases

1. Abra a aba **Editor de Fases** na parte superior do editor. O plugin já está habilitado; se necessário, habilite-o em **Projeto → Configurações do Projeto → Plugins**.
2. Clique em **Nova** ou **Abrir…**. Defina o nome, vida, recompensa e cor do pincel.
3. Pinte com o botão esquerdo; arraste para pintar uma sequência. Apague com o direito. A área verde é reservada ao nascimento das bolas e não aceita blocos.
4. Escolha **Selecionar bloco**, clique em um bloco e altere suas propriedades. Use **Desfazer / Refazer** para pinceladas, propriedades e nome.
5. Salve em `res://levels/`. **Duplicar…** salva uma cópia em outro arquivo. Salve antes de fechar o editor; trocar de fase com alterações pendentes pede confirmação para descartá-las.
6. **▶ Testar fase** executa a versão atual, mesmo sem salvar, com atributos iniciais e sem ler ou escrever o save da campanha. Pare pelo botão do Godot ou F8.
7. Para incluir uma fase no jogo, abra `levels/campaign.tres` no Inspector e adicione seu recurso à lista **Levels**, na ordem desejada.

A grade tem 20 × 15 células de 40 × 24 unidades. Vida e recompensa devem ser inteiros entre 1 e 1.000.000. O editor rejeita fases vazias, posições inválidas e células duplicadas. Editar o layout, a vida, a recompensa ou a ordem das fases torna um save anterior incompatível; o jogo informa o problema e preserva um backup antes de criar uma nova campanha.

## Save e limites

O save fica em `user://campaign.json` (no Windows, normalmente `%APPDATA%/Godot/app_userdata/MalwareDestroyer/`). A escrita usa um arquivo temporário e substituição por rename. Se a leitura falhar, o arquivo fica intocado; iniciar novamente exige uma cópia `.invalid-...` bem-sucedida. A gravação não bloqueia o jogo quando o disco falha: o aviso aparece no rodapé, mantendo o último save válido.

Velocidade: 300–600 unidades/s. Agentes: 1–20. Dano: +1 por compra. Custos seguem as curvas do plano; números são limitados ao intervalo inteiro exato do JSON (9 × 10¹⁵), sem sistema de números gigantes. Uma pequena rotação após 12 segundos sem impacto evita órbitas repetitivas. Sem ganhos offline, prestígio, habilidades especiais ou assets externos.

## Verificação

Execute com seu binário do Godot 4.7:

```text
godot --headless --path . --editor --import --quit
godot --headless --path . --fixed-fps 120 --script res://tests/self_check.gd
godot --path . --fixed-fps 60 --script res://tests/runtime_check.gd
godot --headless --editor --path . --fixed-fps 60 --script res://tests/editor_check.gd
```

Os testes verificam regras de dano, economia, save, campanha, editor, cantos e corredores estreitos, além de 20 bolas a 600 unidades/s. O teste de runtime usa progresso isolado e gera capturas em `.godot/game-1280x720.png` e `.godot/game-1920x1080.png`. O teste de runtime também pode rodar com `--headless`, sem gerar imagens.


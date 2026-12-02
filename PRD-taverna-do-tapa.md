# Taverna do Tapa

PRD v0.3 · Nome de trabalho · Jogo incremental exclusivamente em 3D para um jogador · Godot 4.7 · PC com mouse

## Experiência pretendida

Na primeira visita à taverna, um ladrão põe a bolsa de moedas no balcão e oferece a bochecha. Algumas rodadas depois, o jogador consegue arrancar o elmo de um cavaleiro com o mesmo gesto. No fim da campanha, a porta abre e só cabe o focinho do próximo desafiante.

O jogo é para quem gosta de sessões curtas, progressão visível e humor físico. O prazer imediato vem de acertar o tapa. A vontade de jogar outra rodada vem de descobrir quem senta no próximo banco e o que vai acontecer com a cara dele. Personagens com silhuetas exageradas, expressões legíveis e reações elásticas mantêm o tom de desenho animado.

## Direção visual e assets 3D

Todas as cenas jogáveis são em 3D voxel. Construir cenário, objetos e personagens com volumes em blocos e silhuetas legíveis. A mão do jogador flutua sozinha, com a palma e os dedos visíveis. HUD e menus podem usar elementos gráficos 2D sobre as cenas.

Preparar os modelos dos personagens para animar olhos, sobrancelhas, boca e bochechas. As expressões devem ser legíveis no enquadramento de cada personagem e acompanhar sua personalidade e o que acontece na cena.

A estética do game precisa ser um RPG old school 3D, vamos com referencias a oblivion, diablo 1 e 2, Mu. 

[Referência voxel do duelo com plateia](docs/gothic-tavern/previas/duelo-voxel-plateia.png)

## Um duelo

O jogador escolhe um oponente no quadro da taverna, esgota sua barra de vida com tapas e recebe a bolsa anunciada. A primeira vitória libera o próximo retrato no quadro. Ele pode avançar, repetir um duelo por moedas ou visitar o alquimista. O jogador dá o primeiro tapa. Se o adversário continuar de pé, ele revida com um tapa automático. Os dois alternam até alguém chegar a zero de vida ou o jogador abandonar a mesa. Um golpe decisivo encerra o duelo no contato. Na derrota, o jogador vai ao balcão conversar com o dono do bar.

A vida do **jogador** fica visível na parte de baixo da tela durante todo o duelo, com barra, rótulo “Sua vida” e HP atual/máximo. A vida do **adversário** continua acima do rosto. Cada barra muda no contato do tapa recebido. O aviso “Sua vez” ou “Vez do adversário” indica quem bate a seguir.

### Personalidade dos personagens gerados

Cada personagem gerado recebe uma personalidade na criação e a mantém enquanto for o mesmo personagem. A personalidade orienta a postura, a expressão e as falas antes e depois de cada tapa. A reação física ao impacto continua própria de cada desafiante.

| Personalidade inicial | Ao sentar com vida cheia | Ao sobreviver com 1 HP |
|---|---|---|
| Corajoso | Ergue o queixo e oferece a bochecha. | Sente o golpe, endireita o rosto e encara o jogador sem medo. |
| Medroso | Já encolhe os ombros e espia a mão do jogador. | Estremece e hesita antes de devolver o tapa. |

A hesitação faz parte da animação. Ambos revidam uma vez quando chega seu turno.

### Reações ao vivo durante o duelo

O adversário acompanha a mão do jogador com o olhar e muda de expressão e postura durante a preparação do tapa, de acordo com sua personalidade. No contato, rosto e corpo reagem à intensidade do golpe e incorporam a reação de assinatura do desafiante. Se sobreviver, ele se recompõe antes de revidar. Se o golpe zerar sua vida, entra na reação final no contato.

Elmos, capuzes soltos e outros adereços destacáveis têm um limiar de impacto próprio. Abaixo do limiar, a peça pode balançar e permanece presa. Ao atingir o limiar, ela se desprende no contato, gira no ar e cai fora da área do gesto. A intensidade, incluindo o embalo, determina o impulso. Um adereço só pode saltar uma vez por duelo e volta equipado na próxima tentativa. O desprendimento acontece tanto em acertos normais quanto no golpe final, quando a intensidade for suficiente.

### Plateia e estrutura de animações

Os espectadores ficam em pé num semicírculo perto dos duelistas, logo atrás da mesa, em duas fileiras desencontradas. A referência inicial usa um goblin, um troll, um kobold e um anão. Distribuir as alturas e os rostos nos espaços entre o desafiante e a mão e nas laterais do enquadramento. Cada espectador segura uma caneca de cerveja. Manter o fundo simples, com luz mais baixa na plateia e espaço livre para a trajetória da mão e do adereço.

| Situação | Variações de animação a produzir |
|---|---|
| Entre tapas | Observar com a caneca baixa, tomar um gole, trocar um olhar com o vizinho. |
| Tapa leve | Sorrir, inclinar a cabeça ou olhar para o vizinho. |
| Tapa forte com embalo | Recuar, interromper o gole ou erguer a caneca. |
| Adereço desprendido | Seguir a peça com o olhar, apontar com a mão livre ou rir. |
| Desafiante arremessado | Brindar, vibrar com a caneca no alto ou brindar com um vizinho. |

Cada clipe terá um identificador, uma situação, as criaturas compatíveis e poses de entrada e saída para a caneca. Ela acompanha a mão durante todo o clipe. Ao receber um acerto, cada espectador executa no máximo uma reação. Priorizar arremesso, desprendimento e intensidade, nessa ordem. Selecionar entre os clipes compatíveis, evitar repetir a mesma reação em sequência quando houver alternativa e escalonar o início entre vizinhos. Ao terminar, voltar à pose de observação com a caneca. Gestos cancelados ou sem contato deixam a ação ambiente seguir.

## O gesto do tapa

O rosto ocupa a metade esquerda. A mão aberta repousa à direita, acima do balcão. No primeiro duelo, o ladrão aponta para a bochecha e aparece a instrução **“Segure a mão e arraste até minha cara.”** Ela desaparece no primeiro acerto.

1. **Pegar.** Pressionar o botão esquerdo sobre a mão faz os dedos se abrirem. A palma acompanha o deslocamento do cursor a partir dessa posição, sem saltar até o ponto do clique.
2. **Bater.** Mantendo o botão pressionado, o jogador varre a tela para a esquerda. O primeiro cruzamento da palma com a bochecha nessa direção registra o tapa. O jogo verifica também o caminho entre duas posições consecutivas para capturar gestos rápidos.
3. **Sentir.** No instante do contato, soam o estalo e a reação do adversário. Num golpe leve, a bochecha afunda e volta. No mais forte, a pose segura por cerca de 45 ms, a cabeça gira e o capuz do ladrão demora um instante para acompanhá-la. A barra de vida e o número de dano respondem no contato.
4. **Passar a vez.** O contato consome o turno do jogador. A mão retorna à direita em cerca de 250 ms e o adversário, se ainda tiver vida, dá um único tapa. Durante a resposta, a mão do jogador fica bloqueada. Se sobreviver, o jogador pode iniciar o próximo turno com uma nova pegada. Soltar antes do contato cancela o gesto e permite tentar de novo no mesmo turno.
5. Caso o dano causado pelo jogador seja 2x mais a vida restante do personagem, vamos fazer com que o imigo saia voando, a depender do quão forte o jogador bateu vamos ter um momento de todo mundo na taverna comemorando com os copos de bebidas na mão.
6. Vamos fazer com que tenhamos uma cabeça invisível do jogador do lado direito da tela, a animação do inimigo precisa ser igual a do player, mesma regra para os dois.

### Como a velocidade vira dano

O parâmetro fixo é o **teto de velocidade que conta para o dano**. Um arrasto deliberado que alcance a bochecha já causa dano. Uma passada rápida ganha força até o teto, e qualquer velocidade acima dele produz o mesmo impacto máximo naquele nível de melhoria.

Medir o avanço horizontal líquido da palma para a esquerda nos 80 ms anteriores ao contato, em frações da largura útil da área de duelo por segundo. Usar o tempo real dos eventos, interpolar a posição no início da janela e considerar a mão em repouso antes de ser agarrada. Assim, chacoalhar o mouse no lugar não acumula força. A janela e o teto permanecem fixos entre duelos.

| Parâmetro inicial | Valor para prototipar |
|---|---|
| Velocidade efetiva | Avanço líquido em larguras de arena ÷ 0,080 s, limitado entre 0 e 2 |
| Força | Velocidade efetiva ÷ 2 |
| Dano no contato | Dano base × (1 + força), arredondado ao inteiro mais próximo |
| Exemplo com base 10 | A 0,4 largura/s, causa 12. A 1 largura/s, causa 15. A 2 ou 5 larguras/s, causa 20. |

Para preparar o tapa, puxe a palma para a direita a partir do ponto de repouso, depois inverta para a esquerda. O maior recuo do gesto determina o bônus. Até 4% da largura da arena o bônus é zero. De 4% a 15% ele sobe linearmente até 50% do dano direto. O jogo arredonda os pontos extras ao inteiro mais próximo e soma uma única vez no contato. Com base 10, o tapa rápido passa de 20 para até 30. Cada nova pegada recomeça o cálculo.

O rastro da mão engrossa até atingir a força máxima. O teto limita o cálculo, enquanto a palma visual continua seguindo o gesto. Resoluções diferentes usam a mesma escala proporcional. A sensibilidade física do mouse ainda pode mudar o esforço necessário para alcançá-lo.

## Progressão e alquimia

Valores abaixo são hipóteses de balanceamento. O primeiro ladrão tem 50 de vida e paga 10 moedas. Com dano base 10, cai em três a cinco tapas diretos ou em dois tapas rápidos com embalo completo. A primeira bolsa já compra a melhoria inicial. O jogo exibe vida e prêmio antes de cada duelo.

O Alquimista vai mostrar bebidas, guloseimas e etc que serão os upgrades permantens do game, quando o jogador comprar vamos fazer uma animação de bebida/comida em primeira pessoa.

| Desafiante | Vida / bolsa | Reação de assinatura |
|---|---|---|
| Ladrão de capuz | 50 / 10 | O capuz cai sobre os olhos. Ele o levanta para conferir quem bateu. |
| Cavaleiro de elmo frouxo | 90 / 20 | A viseira gira para trás e ele tenta enxergar pelas frestas. |
| Troll cobrador de pedágio | 160 / 35 | O queixo balança e o sino pendurado no brinco toca. |
| Dragão, objetivo da campanha | A calibrar após o protótipo | O focinho toma meia tela. O golpe final provoca um espirro de confete chamuscado. |

Conversar com o alquimista abre a árvore à esquerda e enquadra seu rosto à direita. Selecionar um frasco mostra preço, saldo e efeito antes/depois. **Comprar** aplica o efeito e atualiza o saldo imediatamente. O alquimista reage à compra. Um nó bloqueado mostra o ingrediente anterior exigido. Se faltar dinheiro, o botão informa quantas moedas faltam.

| Nó de compra única | Requisito | Custo | Efeito permanente |
|---|---|---:|---|
| Óleo de palma | Inicial | 10 | Dano base passa de 10 para 14 |
| Resina de ogro | Óleo de palma | 25 | Dano base passa de 14 para 20 |
| Bolsa encantada | Óleo de palma | 20 | Cada vitória futura rende 5 moedas extras |

A bifurcação oferece uma decisão legível depois do cavaleiro. Quem gastou a primeira bolsa pode comprar a Bolsa encantada imediatamente ou guardar as 20 moedas para a Resina. Repetir o ladrão depois do Óleo exige dois tapas diretos rápidos, contra três na primeira visita.

## Derrota e bebidas no balcão

Quando o HP do jogador chega a zero, o dono do bar o chama ao balcão e apresenta **exatamente três bebidas**. A primeira é sempre a **Água da casa**, de raridade comum. As outras duas são bebidas especiais distintas, sorteadas do cardápio a cada derrota. Cada copo mostra nome, raridade, efeito e duração antes da escolha. O jogador bebe uma e volta ao quadro.

Para o primeiro teste, a Água da casa recupera todo o HP imediatamente. Uma especial recupera metade do HP máximo, arredondada para cima, e prepara seu efeito para o próximo duelo. O HP obtido no balcão é o HP de entrada nessa tentativa.

| Bebida | Raridade | Efeito proposto |
|---|---|---|
| Água da casa | Comum · fixa | Enche a barra de vida no balcão. |
| Gengibre ardido | Incomum | O primeiro tapa do jogador causa 3 pontos extras de dano. |
| Malte de pedra | Rara | O primeiro tapa recebido causa 5 pontos a menos de dano, até o mínimo de zero. |
| Espuma de ogro | Épica | Cada um dos dois primeiros tapas do jogador causa 4 pontos extras de dano. |

Na mesa, o HUD mostra quantos turnos de efeito restam. Uma carga é consumida no contato do tapa indicado pela bebida. Errar, pausar ou esperar a vez preserva a carga. Ao encerrar o duelo, qualquer carga restante expira. As melhorias compradas do alquimista continuam permanentes.

## Telas, câmera e retorno

A taverna é um cenário contínuo. O quadro de desafios fica junto à mesa de duelo, e os frascos do alquimista brilham na outra ponta do balcão. A câmera conduz a visita. O jogador navega por cliques.

| Origem e ação | Destino e movimento | Estado ao chegar |
|---|---|---|
| Menu → Jogar ou Continuar | Aproximação da porta até o balcão | Taverna com quadro e alquimista selecionáveis. Continuar restaura moedas, nós e adversários liberados. |
| Taverna → clicar no quadro | Aproximação do quadro | Lista de retratos, prêmio e requisito dos bloqueados. Voltar afasta a câmera até o balcão. |
| Quadro → Desafiar | Giro até a mesa e aproximação da cadeira | Nome e vida do adversário acima do rosto à esquerda, mão à direita e vida do jogador na parte inferior. A entrada é habilitada ao concluir o enquadramento. |
| Duelo → adversário chega a zero | Enquadramento mantido durante a reação final | Resultado sobre a mesa. Creditar e salvar a bolsa e o desbloqueio uma única vez. |
| Duelo → jogador chega a zero | Após a reação final, câmera acompanha o jogador até o dono do bar | Derrota sem bolsa ou desbloqueio. O dono apresenta os três copos. |
| Balcão → escolher uma bebida | Câmera volta ao quadro | Registrar a cura e o eventual efeito para o próximo duelo. |
| Vitória → Repetir / Próximo | Nova pose na mesma cadeira ou troca de personagem | Novo duelo com vida cheia. Após o último rival disponível, oferecer Repetir e Voltar à taverna. |
| Vitória → Voltar à taverna | Recuo até o balcão | Quadro e alquimista disponíveis, saldo atualizado. |
| Taverna → Conversar | Deslize ao longo do balcão, alquimista entra pela direita | Árvore à esquerda, saldo visível. Voltar recolhe a árvore e inverte o movimento. |
| Duelo → Esc ou perda de foco | Pausa sobre o enquadramento atual | Cancelar o arrasto. Retomar preserva o HP dos dois, a vez atual e as cargas da bebida. Abandonar volta ao balcão, encerra a tentativa e dispensa a bolsa. |
| Taverna → Menu | Recuo até a porta | Continuar disponível. Sair fecha o jogo. |

Transições curtas, com alvo inicial de 300 ms. Ignorar cliques repetidos durante a troca. O botão **Voltar** e Esc têm o mesmo efeito no quadro e na loja. A opção **Reduzir movimento** substitui os deslocamentos de câmera por cortes e desativa o tremor. Compras e vitórias são pontos de salvamento. Ao reabrir o jogo, Continuar leva ao balcão.

### Interface da taverna

As duas primeiras referências mostram o mesmo menu de sistema. Sua lista de escolhas orienta o balcão, o quadro de desafios e a alquimia. A terceira referência orienta a confirmação de uma compra sobre a ficha da melhoria. Os retratos, nomes e ações pertencem à Taverna do Tapa.

| Elemento | Especificação |
|---|---|
| Superfície | Painéis de couro escuro com granulação fina, filete duplo de bronze e pequenos losangos nos cantos. O cenário permanece visível ao redor. |
| Cabeçalho | Medalhão de 58 × 58 com arte da taverna junto ao título serifado de 32 px em ouro envelhecido (`#D8B67C`). Usar marfim (`#E9DFCA`) para conteúdo e 16 px para comandos auxiliares. Medidas na base de 1280 × 720. |
| Navegação | Ações em linhas de pelo menos 42 px de altura, texto à esquerda e separador inferior. Usar faixa âmbar queimada (`#794017`) sob o cursor ou no foco. O foco de teclado também tem borda dourada. Rivais bloqueados mostram o requisito por escrito. |
| Composição | No balcão, manter espaço para o taverneiro à esquerda. Na alquimia, posicionar a ficha à esquerda e preservar o retrato do alquimista à direita. No duelo, enquadrar o HP do adversário no alto à esquerda e o HP e os efeitos do jogador embaixo à esquerda, liberando o centro para o gesto. |
| Compra | Abrir diálogo central sobre a loja escurecida. Mostrar nome e preço da melhoria acima de **Comprar** e **Cancelar**, lado a lado. Iniciar com foco em Cancelar. Esc e Cancelar devolvem o foco à compra. Confirmar debita uma vez e atualiza o saldo. |

**Critérios de aceite.** Ao abrir o quadro, o foco começa no rival liberado mais avançado. O requisito dos rivais bloqueados e o prêmio dos disponíveis devem caber na linha ou em sua segunda linha. Durante a confirmação, o jogador só pode interagir com o diálogo. Cancelar deve preservar o saldo, a melhoria selecionada e os itens adquiridos. Conferir a leitura na janela mínima de 1100 × 620 e em 1920 × 1080, com a interface escalada pela base 16:9.

## Primeiro recorte jogável e aceite

Construir a taverna em 3D com ladrão, cavaleiro, troll, alquimista, dono do bar e plateia visível durante os duelos. Incluir os assets refeitos, as expressões faciais, as reações em tempo real, as duas personalidades iniciais, os três nós de alquimia e o cardápio de quatro bebidas. O dragão marca o destino da campanha e entra após validar o ciclo inicial.

| Pergunta de teste | Critério proposto |
|---|---|
| O gesto se explica sozinho? | Em teste com cinco pessoas novas, pelo menos quatro acertam o primeiro tapa em até 15 segundos usando apenas a instrução na tela. |
| O cálculo respeita o jogador e o limite? | Reproduzir o mesmo trajeto proporcional e temporizado a 30, 60 e 144 FPS, em 1280×720 e 1920×1080. Os exemplos de dano devem coincidir após arredondamento. |
| O contato é confiável? | Cruzar a bochecha entre dois quadros acerta uma vez. Clicar no rosto, soltar antes dele ou passar acima resulta em zero dano. Manter o botão após acertar preserva um único acerto. |
| Os assets e as expressões funcionam em 3D? | Percorrer a taverna, o duelo e o balcão e conferir os modelos 3D em cena e a leitura das expressões nos enquadramentos previstos. |
| O adversário reage ao vivo? | Variar a preparação, acertar um tapa leve, um forte e um decisivo. Conferir o olhar e a expressão durante o gesto, a reação facial e corporal no contato e a transição para o revide ou para a reação final conforme o HP. |
| A plateia reage à intensidade do tapa? | Comparar um tapa leve, um forte com embalo e um gesto sem contato. Os dois acertos devem produzir reações visivelmente diferentes no momento do impacto. O gesto sem contato não deve disparar reação de impacto. |
| A personalidade aparece em qualquer nível de vida? | Gerar um corajoso e um medroso e observar cada um com HP cheio e com 1 HP. O corajoso encara a mão nas duas situações. O medroso demonstra medo desde a chegada. |
| Cada lado dá um tapa por vez? | Observar jogador → adversário → jogador. Tentar pegar a mão durante a resposta. Só o adversário ataca e a barra inferior perde HP no contato. Um golpe final encerra a sequência. |
| A derrota leva a uma escolha válida? | Perder dois duelos. Em cada visita, conferir três copos, com a Água da casa na primeira posição e duas especiais distintas. Escolher água e verificar HP cheio no duelo seguinte. Escolher uma especial e verificar o HP de entrada e a duração anunciada. |
| O efeito expira no turno previsto? | Beber Espuma de ogro, errar um gesto e depois acertar três tapas no mesmo duelo. Apenas os dois primeiros acertos recebem o bônus. |
| A compra muda a próxima rodada? | Vencer o ladrão, comprar Óleo e repetir o duelo. Dois tapas diretos rápidos vencem. Fechar e continuar preserva a compra, a bolsa restante e o cavaleiro liberado. |
| O jogador encontra o caminho de volta? | Percorrer menu → taverna → quadro → duelo → resultado → taverna → alquimista → taverna. Pausar durante um arrasto e voltar ao duelo deve deixar a mão pronta para um novo gesto. |

O playtest deve decidir se 2 larguras/s é um teto confortável em mouse e trackpad e se a segunda visita ao ladrão torna a melhoria perceptível. Ajustar esses valores antes de acrescentar adversários.

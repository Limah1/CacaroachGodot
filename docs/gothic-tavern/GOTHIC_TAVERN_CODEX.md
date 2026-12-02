# Gothic Tavern — Guia de direção artística e pipeline de personagens para Codex

> **Status:** especificação operacional (v0.3). Este documento orienta a implementação; não afirma que os sistemas já existem.

## 1. Visão do projeto

- **Jogo:** incremental/clicker de tapas na cara, ambientado em uma taverna de fantasia sombria.
- **Engine:** Godot (usar a versão e as convenções já definidas no projeto existente).
- **Tom:** humor absurdo e macabro em contraste com criaturas e cenário visualmente sombrios.
- **Elenco:** progressão de desafiantes **bandidos → esqueletos → goblins → orcs → yetis**; plateia de camponeses e desafiantes anteriormente derrotados.
- **Direção visual escolhida:** **PS1 clássico**, não cartoon moderno: modelos low-poly angulares, texturas de baixa resolução, rostos integrados ao visual retrô, imperfeições deliberadas.
- **Escopo geométrico:** somente **cabeça, torso e braços/mãos**; não modelar pernas ou locomover personagens, salvo exigência explícita dos assets existentes.
- **Automação desejada:** Codex escreve e executa scripts de Blender/Python e integra os resultados ao Godot. O objetivo é produzir **assets 3D reais**, não apenas imagens conceituais.

## 2. Pilares visuais

1. **Gótico de taverna:** madeira envelhecida, pedra fria, velas, metal oxidado, couro gasto, tecidos escuros, adereços medievais.
2. **PS1 clássico:** silhuetas angulares, poucos polígonos, UVs e texturas pequenas, filtro nearest quando adequado; evitar suavização e microdetalhe moderno.
3. **Humor pela atuação:** personagens sérios, monstruosos ou sinistros reagem aos tapas com expressões e poses cômicas; não transformar todo o elenco em mascotes fofos.
4. **Elenco aprovado:** desafiantes em ordem **bandidos, esqueletos, goblins, orcs e yetis**; camponeses compõem a plateia base. Outras espécies só entram mediante solicitação.
5. **Leitura em gameplay:** rosto e reação devem ser compreensíveis na distância real da câmera. Consultar a câmera e o enquadramento já implementados no projeto.

### Diretrizes de modelagem

- Priorizar formas marcantes: nariz, queixo, orelhas, chifres, dentes, chapéus, armaduras, cabelos e acessórios.
- Preferir geometria simples, triangulação e sombreamento deliberado, sem buscar realismo anatômico.
- Usar paleta escura com acentos legíveis; não depender apenas de iluminação escura para produzir o clima.
- Usar texturas pequenas (por exemplo, 128×128 ou 256×256 como **pontos de partida**, não limites obrigatórios).
- Usar orçamento de aproximadamente 500–1.500 triângulos **apenas como alvo experimental inicial**, ajustável após testes de legibilidade e desempenho.
- Não usar materiais PBR sofisticados por padrão. Evitar normal maps e efeitos modernos que prejudiquem a identidade PS1.

## 3. Expressões faciais e reações aos tapas

### Estratégia inicial recomendada

- **Rosto texturizado de aparência PS1**, com regiões de olhos e boca controláveis por atlas de textura ou materiais/UVs alternativos.
- Evitar sobrepor planos faciais visivelmente destacados se isso comprometer a aparência clássica; testar olhos/boca integrados à superfície da cabeça.
- Reservar animação simples de cabeça, pescoço, mandíbula e corpo para ampliar a atuação.
- Blend shapes são opcionais, **não uma dependência do MVP**.

### Estados mínimos para prototipagem

`neutral`, `anticipation`, `hit`, `stunned`, `angry`, `scared`, `smug`, `recovery`.

- `hit` é uma reação transitória; não precisa ser um estado facial persistente.
- Permitir combinações de expressão facial, piscar, movimento de cabeça e pose.
- Para tapas, testar reação de cabeça e tronco, squash/impacto estilizado moderado e recuperação rápida. O efeito deve permanecer legível sem deformar a malha de forma involuntária.
- Não assumir sincronização labial, diálogo ou dublagem até que o design confirme essas necessidades.

## 4. Pipeline técnico proposto

```text
Codex
  └─ Blender Python (bpy)
       ├─ geração de malha e acessórios
       ├─ UV e texturas de baixa resolução
       ├─ rig e animações simples
       ├─ expressões / atlas facial
       ├─ validação e render de prévias
       └─ exportação GLB
            └─ Godot 4.x
                 ├─ importação e cena de personagem
                 ├─ controlador facial
                 ├─ controlador de reação ao tapa
                 └─ cena de testes
```

### Contrato de entrega de cada personagem

- `character_id.glb`: malha, materiais, armature e animações compatíveis, conforme suporte do exportador.
- `character_id.blend`: fonte editável.
- Texturas-fonte e atlas facial, se usados, versionados separadamente.
- Preview frontal, perfil e visão de gameplay, com iluminação consistente.
- Arquivo de metadados (JSON ou recurso Godot) com identificador, espécie, escala, estados faciais e animações disponíveis.
- Cena Godot de teste capaz de alternar expressões e acionar a reação ao tapa.

### Requisitos de integração com Godot

- Preferir `.glb`/glTF 2.0; confirmar importação de malha, materiais, esqueleto e animações na versão instalada.
- Fixar convenções de **unidades, eixo vertical, orientação frontal, origem/pivô e nomes** antes de gerar lotes. Godot e Blender podem diferir em orientação e exportação; validar com um personagem de teste.
- Evitar caminhos absolutos no projeto e dependências de recursos não versionados.
- Separar dados do personagem, apresentação visual e lógica do incremental.
- Criar uma API estável, por exemplo `set_expression(name: StringName)` e `play_slap_reaction(intensity: float)`, mas adaptar aos padrões já existentes no repositório.
- Não implementar a economia do incremental neste trabalho sem escopo explícito; integrar apenas o gatilho visual do tapa.

## 5. Organização sugerida (adaptar ao repositório existente)

```text
art_pipeline/
  README.md
  generators/
  materials/
  facial/
  presets/
  validation/
  previews/
  exports/
godot/
  characters/
  tests/
docs/
  art_direction.md
```

**Não reorganizar um projeto Godot existente sem inspecionar sua estrutura e dependências.**

## 6. Primeiro marco: protótipo vertical

Criar **um único personagem**, começando por um **bandido de taverna (meio corpo)**, para validar o pipeline antes de gerar o elenco.

1. Inspecionar o repositório, a versão do Godot, a instalação do Blender e as convenções atuais.
2. Produzir uma proposta de silhueta e paleta coerente com PS1 gótico; registrar decisões no README.
3. Gerar malha low-poly, UVs, materiais e rosto texturizado.
4. Implementar pelo menos quatro estados de teste: `neutral`, `hit`, `angry`, `stunned`.
5. Adicionar rig mínimo e animações `idle`, `slap_reaction`, `recover`.
6. Exportar GLB e verificar importação real no Godot.
7. Criar cena de demonstração com controles para expressões e tapa.
8. Capturar previews e revisar **legibilidade, aparência PS1, reação cômica e problemas técnicos**.
9. Só então parametrizar o gerador para outras espécies.

## 7. Critérios de aceitação do protótipo

- [ ] O arquivo GLB abre e importa sem erros relevantes no Godot.
- [ ] A silhueta comunica a espécie mesmo sem texturas.
- [ ] Texturas têm aparência deliberadamente retrô e não estão borradas por filtragem indevida.
- [ ] O rosto é legível no enquadramento real de gameplay.
- [ ] As quatro expressões de teste são visualmente distintas.
- [ ] A reação ao tapa tem impacto e recuperação, sem deformações acidentais.
- [ ] As animações funcionam no personagem importado.
- [ ] O script pode ser executado novamente de forma reproduzível.
- [ ] Há previews e instruções de execução.
- [ ] A equipe aprovou a qualidade visual antes da geração em lote.

## 8. Regras para o Codex

- **Inspecione antes de modificar:** leia a estrutura do repositório, `project.godot`, scripts e padrões de importação.
- **Não invente APIs ou compatibilidades:** verifique versão e disponibilidade dos recursos.
- **Não substitua assets existentes nem faça mudanças destrutivas sem autorização.**
- **Não confunda preview renderizado com asset jogável.** Entregue malhas e arquivos de origem.
- **Não declare sucesso sem testes:** registre comandos executados, resultados e limitações.
- **Evite dependências pagas** na primeira versão; priorize Blender, Python e Godot.
- **Prefira um personagem bom a dezenas de modelos genéricos.**
- **Não adicione mecânicas de economia, progressão, interface ou lore não especificadas.**
- Ao terminar cada marco, forneça arquivos alterados, instruções de reprodução, capturas de prévia e pendências.

## 9. Fonte de verdade: projeto Godot existente

O jogo já existe. **Não faça perguntas de descoberta sobre câmera, mecânicas, plataforma, versão do Godot ou organização do projeto**: primeiro leia os arquivos e scripts existentes e use-os como fonte de verdade.

- Inspecione `project.godot`, cenas, scripts, recursos e documentação antes de alterar algo.
- Localize o fluxo de tapas, os personagens e a cena da taverna para encaixar os assets sem reconstruir o jogo.
- Preserve a arquitetura, convenções, referências e gameplay existentes.
- Quando um detalhe não estiver documentado, escolha uma solução técnica conservadora e registre a hipótese; só peça decisão ao usuário se houver bloqueio real ou mudança irreversível.
- Não introduza novos sistemas de gameplay para justificar a geração dos assets.

### Modo de execução

Este arquivo é uma **especificação para o Codex**, não um gerador executável. Para produzir assets, o Codex precisa receber uma tarefa, ter acesso ao repositório e poder executar Blender/Python. O pipeline deve gerar arquivos `.blend`, `.glb`, texturas, previews e integração/testes no Godot; não basta escrever scripts ou produzir imagens.

## 10. Elenco, plateia e persistência visual

### Progressão obrigatória de desafiantes

1. **Bandido:** humano sujo, capuz/cabelo/barba variantes; expressão fanfarrona que vira vergonha após o tapa.
2. **Esqueleto:** crânio, mandíbula e caixa torácica estilizados; rachaduras e bandagens adaptadas aos ossos.
3. **Goblin:** orelhas grandes, nariz angular, dentes irregulares; caretas de indignação.
4. **Orc:** maxilar largo, presas, ombros robustos; reação de orgulho ferido.
5. **Yeti:** cabeça grande, pelos em placas geométricas, braços volumosos; atordoamento cômico.

**Geometria:** todos são bustos funcionais (cabeça, pescoço se aplicável, torso, ombros, braços e mãos). Não criar pernas, pés, animações de caminhada ou esqueletos completos sem necessidade comprovada pelo projeto. A parte inferior pode terminar atrás do balcão ou limite de enquadramento, mas não deixar cortes visíveis na câmera real.

### Plateia base

- Criar **camponeses** com diversidade combinatória de rostos, cabelo, barba, capuzes, roupas e tons de tecido/pele adequados à direção artística; evitar clones óbvios.
- Variar poses: mãos livres, segurando caneca de madeira/metal, brindando, bebendo, apontando, aplaudindo, rindo e reagindo ao tapa.
- Canecas são **props separados**, presos a um socket/osso de mão ou nó equivalente; verificar alinhamento, pegada e ausência de interpenetração. Não pressupor física de líquidos.
- A plateia deve ter loops curtos e leves, tempos dessincronizados e LOD/simplificação conforme visibilidade e desempenho. Não criar novos sistemas de público se o projeto já tiver um.

### Desafiante derrotado vira espectador

- Após a progressão para o próximo desafiante, o derrotado deve poder aparecer na plateia **mantendo sua identidade visual** (espécie, rosto, roupa e acessórios), agora com estado `defeated_spectator`.
- Implementar separação entre **dados visuais** e **evento de gameplay**: o Codex deve conectar-se ao evento de derrota/troca já existente, sem alterar a economia, regras de progressão ou criar novos gatilhos de vitória.
- Preferir reutilizar o mesmo modelo/rig com um **preset de ferimentos**, uma pose de plateia e, opcionalmente, uma caneca. Não duplicar o asset-base por combinação.
- Se a taverna não tiver assentos/slots suficientes, usar política configurável de ocupação/rotação, preservando a informação de derrotados em dados; não criar uma multidão ilimitada.
- Persistência entre sessões **somente se o jogo já possuir save/estado apropriado**: inspecionar e integrar ao sistema existente, sem inventar formato de save incompatível.

### Sistema modular de ferimentos (humor visual, sem gore)

Usar overlays de textura/atlas, troca de material, acessórios e pequenas deformações/poses controladas, compatíveis com PS1:

- Olho roxo esquerdo ou direito; dois olhos roxos em variantes raras.
- Bandagem na testa, em volta da cabeça ou no maxilar.
- Curativo na bochecha e pequenos arranhões.
- Nariz avermelhado/inchado e hematomas nas bochechas.
- Dente faltando ou torto, boca inchada e expressão de derrota.
- Para esqueletos: rachaduras no crânio, mandíbula deslocada e faixas nos ossos, em vez de hematomas de pele.
- Para yetis: tufos de pelo desalinhados e bandagens por cima do pelo; para orcs e goblins, ajustar a posição dos curativos à anatomia.

Os ferimentos devem ser **camadas combináveis** e configuráveis por `injury_preset`/seed, sem destruir a textura-base. Limitar sobreposições, clipping e combinações incompatíveis. Manter leitura na câmera do jogo; evitar sangue explícito e gore.

### Contrato de integração sugerido

```text
CharacterVisual
  species_id
  variant_id
  role: challenger | peasant_spectator | defeated_spectator
  expression_id
  injury_preset
  held_prop: none | mug
  animation_state
```

Esses campos são **modelo conceitual**, não exigência de substituir classes atuais. Adaptar nomes, eventos e recursos ao projeto inspecionado. API visual desejável: `set_expression`, `set_injuries`, `set_held_prop`, `play_slap_reaction`, `set_audience_reaction`.

### Validação adicional

- [ ] Nenhum personagem exige pernas/pés ou rig de locomoção.
- [ ] Cinco espécies têm silhuetas distinguíveis em meio corpo.
- [ ] Camponeses têm variações claras e animações de plateia.
- [ ] Canecas estão presas corretamente às mãos durante beber/brindar.
- [ ] Um bandido derrotado pode surgir na plateia sem perder sua identidade.
- [ ] Pelo menos seis tipos de ferimento podem ser combinados e removidos sem editar o asset-base.
- [ ] Ferimentos adaptam-se à anatomia de cada espécie, inclusive esqueletos.
- [ ] O sistema não quebra a progressão, o save ou a cena existentes.
- [ ] Performance e legibilidade são verificadas no enquadramento real do jogo.

## 11. Instrução inicial ao Codex

> Leia `GOTHIC_TAVERN_CODEX.md` e inspecione o projeto Godot existente. Sem refazer mecânicas ou cenas já implementadas, crie o primeiro personagem 3D PS1 Gothic Dark Fantasy (bandido de taverna, apenas cabeça, torso e braços) usando Blender Python. Gere malha, UV, texturas pixeladas, rig simples, expressões e animação de reação ao tapa. Exporte `.blend` e `.glb`, integre à estrutura existente do Godot e execute os testes disponíveis. Produza previews frontal, lateral e no enquadramento real do jogo. Não sobrescreva assets existentes. Se Blender ou Godot não estiverem disponíveis, reporte a limitação em vez de afirmar que gerou ou validou o asset. Entregue os arquivos e um resumo dos testes executados. Não gere outros personagens antes de validar o primeiro. Em seguida, valide um camponês segurando caneca e a transformação do bandido derrotado em espectador com ferimentos; só depois expanda para esqueletos, goblins, orcs e yetis.

### Pedido para novos personagens (após validar o protótipo)

> Seguindo `GOTHIC_TAVERN_CODEX.md` e o pipeline já validado, gere um novo personagem da espécie **[ESPÉCIE]**, com silhueta própria, expressões faciais e reação cômica ao tapa. Exporte os arquivos editáveis e GLB, integre ao Godot sem alterar o gameplay e valide a importação e as animações.

## 14. Referência visual obrigatória — horror retrô grotesco (v0.4)

**Fonte de verdade visual:** `art/reference/visual_target.jpg` (copiar a imagem de referência fornecida pelo usuário para esse caminho dentro do repositório). Se o arquivo estiver ausente, informar e não alegar conformidade visual.

### Características observáveis na referência
- Enquadramento próximo de personagem encapuzado, inclinado sobre balcão de taverna; apenas cabeça, torso e braços visíveis.
- Rosto acinzentado, olhos claros e muito contrastados, olheiras profundas, sorriso inquietante com dentes expostos; expressão assimétrica e grotesca, não cartoon infantil.
- Texturas com granulação, manchas, pixelização e aparência envelhecida; geometria simplificada e facetas perceptíveis.
- Interior medieval escuro, madeira e pedra desgastadas, luz localizada de vela; contraste de luz e sombra, cores frias dessaturadas com pequenos acentos quentes.
- Humor derivado do comportamento e das reações exageradas, preservando a aparência perturbadora.

### Restrições negativas
Não produzir estética mobile cartoon, superfícies plásticas limpas, olhos fofos de mascote, iluminação de estúdio uniforme, materiais hiper-realistas, modelos de corpo inteiro, renders apenas conceituais, ou personagens desconectados da direção de arte da referência.

### Pipeline de aprovação visual
1. Inspecionar a cena, câmera, shaders e convenções do Godot existente antes de alterar qualquer recurso.
2. Criar um único bandido de cabeça/torso/braços como **golden sample**; exportar GLB, texturas, fonte Blender e uma cena de teste Godot.
3. Renderizar três vistas (frontal, três-quartos e câmera real do jogo), além de quatro expressões (neutra, irritada, impacto do tapa, atordoada), com iluminação e pós-processamento do jogo.
4. Comparar manualmente com a referência usando checklist: silhueta, rosto inquietante, textura suja, paleta, contraste, legibilidade facial, ausência de aspecto cartoon moderno.
5. Validar tecnicamente: arquivos existem, GLB importa, texturas são encontradas, UVs corretas, animações funcionam, nenhuma regressão no projeto.
6. **Parar para aprovação humana** antes de gerar variantes e outras espécies; não declarar equivalência visual automática.
7. Após aprovação, reutilizar presets de material, iluminação, câmera, atlas facial, ferimentos e parâmetros de exportação para bandidos, esqueletos, goblins, orcs, yetis e plateia.

### Tratamento retro (valores iniciais, não dogmas)
- Texturas faciais de 128×128 ou 256×256, filtro nearest quando compatível com o visual.
- Baixa resolução interna e upscale nearest configuráveis no Godot, preservando legibilidade de interface.
- Dithering e quantização de cor controláveis, evitando destruir detalhes faciais.
- Normais facetadas onde necessário; evitar suavização e brilho plástico generalizados.
- Não adicionar tremor de vértices/UV indiscriminadamente: usar apenas se a direção artística aprovar e se não comprometer a leitura do rosto.

### Plateia e ferimentos
Reutilizar o mesmo modelo do desafiante derrotado, com materiais/overlays e acessórios modulares: olho roxo, nariz inchado, bandagens, hematomas e curativos. Camponeses podem segurar canecas e executar loops de beber, rir e reagir. Todas as variantes devem seguir o mesmo golden sample visual e a mesma câmera de teste.

### Instrução de execução para Codex
Leia este documento e inspecione o projeto Godot existente. Confirme a presença de `art/reference/visual_target.jpg`. Implemente apenas o bandido golden sample, com GLB, fontes, texturas, cena de teste, expressões e renders comparáveis à referência. Preserve o gameplay. Execute verificações técnicas e apresente os renders para aprovação antes de avançar para outras criaturas.

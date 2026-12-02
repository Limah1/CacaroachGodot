# Taverna do Tapa — Personagens e direção visual

Versão 0.1 · Primeiro marco em validação

## Objetivo

Aplicar ao duelo existente uma direção 3D de horror gótico inspirada no PS1. O jogador deve conseguir ler o rosto e a reação do desafiante na câmera de gameplay. A aparência é inquietante, com silhuetas facetadas, texturas gastas e luz localizada de vela. O humor vem das expressões e do tempo da reação ao tapa.

## Documentos e referência

- [PRD geral do jogo](../../PRD-taverna-do-tapa.md) — descreve a experiência, o duelo e a economia.
- [Especificações de arte e pipeline](GOTHIC_TAVERN_CODEX.md) — guia original, incluindo elenco, plateia, ferimentos e integração.
- [Referência visual](../../art/reference/visual_target.jpg) — usar o quadro central da captura para avaliar rosto, materiais, paleta e iluminação.

O projeto configura Godot 4.7 com GL Compatibility e inicia em `game/taverna/duelo.tscn`. Na implementação, conferir a câmera, o enquadramento e o fluxo de impacto nessa cena. Reutilizar o contato do tapa para acionar a reação visual, preservando dano, turnos e progressão.

## Marco 1 — Bandido de taverna

[Protótipo do bandido, prévias e instruções de teste](BANDIDO.md)

O bandido low-poly está integrado ao primeiro duelo. A palma tem faces laterais opacas e uma malha fechada, auditada no Blender e no GLB. A validação de enquadramento, expressões e impacto no Godot é a próxima etapa do marco.

Produzir um único bandido original de meio corpo, com cabeça, torso, braços e mãos. Criar a malha, os UVs, as texturas de baixa resolução e o rig simples com Blender Python. Integrar olhos e boca à superfície do rosto. Começar com `neutral`, `hit`, `angry` e `stunned`, usando `hit` como reação transitória, e incluir as animações `idle`, `slap_reaction` e `recover`.

Entregar o script de geração, a fonte `.blend`, o modelo `.glb`, texturas e atlas quando aplicável, metadados do personagem e uma cena de teste Godot. Registrar como regenerar e importar o personagem. Antes de gerar lotes, validar escala, orientação, pivô e nomenclatura no protótipo. Capturar vistas frontal, de perfil, em três quartos e na câmera do duelo, além dos quatro estados faciais.

### Critérios de aceitação

- [ ] O GLB importa no Godot com malha, materiais, texturas, rig e animações funcionais.
- [ ] A silhueta funciona sem texturas e o busto aparece sem cortes expostos na câmera do duelo.
- [ ] As quatro expressões são distinguíveis na câmera do jogo. O contato movimenta cabeça e tronco, seguido de recuperação legível e sem deformações acidentais.
- [ ] As prévias permitem avaliar facetas, textura gasta, paleta, contraste e leitura do rosto com a iluminação do jogo.
- [ ] A geração é reproduzível e os testes disponíveis do duelo passam após a integração.
- [ ] O usuário aprova o bandido e as prévias antes da produção de variantes e outras espécies.

## Marcos seguintes

1. Validar um camponês com caneca presa à mão e loops de plateia. Fazer o bandido derrotado reaparecer como espectador com a mesma identidade visual, usando o fluxo de derrota existente e um preset de ferimentos removíveis.
2. Expandir os desafiantes na ordem do guia de arte — bandido, esqueleto, goblin, orc e yeti. Validar as silhuetas, as reações e pelo menos seis tipos de ferimento combináveis, com adaptações por anatomia.
3. Validar variação da plateia, ocupação dos lugares, legibilidade e desempenho na câmera real. Usar persistência entre sessões se o save existente comportar esse estado.

## Decisão em aberto

O PRD geral descreve ladrão, cavaleiro, troll e dragão. O guia de arte propõe uma sequência diferente após o bandido. O primeiro marco atende aos dois documentos. Antes de integrar o restante do elenco à campanha, atualizar este PRD com a sequência escolhida e os ajustes de progressão aprovados.

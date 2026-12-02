# Bandido de capuz

## Primeiro duelo gótico

O primeiro duelo usa o [bandido low-poly](../../game/taverna/arte/bandido/) na sala 3D. O rosto troca de textura conforme a pose e o capuz pode se desprender no impacto. A cabeça tem volume próprio para a vista lateral e para o momento em que o capuz cai.

## Palma

A [palma](../../game/taverna/arte/duelo_gotico/palma.glb) usa a silhueta e as cores da prancha original. O contorno é fechado, com UVs próprios para a lateral, material opaco e maior espessura no punho e na base da palma.

- [Prancha de origem](fonte/duelo_gotico/figurantes_mao.png)
- [Fonte Blender da palma](fonte/duelo_gotico/palma.blend)
- [Prévias frontal, três quartos e perfil](previas/palma-vistas.png)

## Bandido

A silhueta combina um capuz de lã, mangas largas e um gibão escuro. O rosto usa olhos claros, olheiras, nariz facetado e um sorriso assimétrico. O GLB tem 1.130 triângulos. As quatro expressões usam texturas de 128 × 128 aplicadas diretamente à malha facial.

- [Fonte Blender](fonte/bandido.blend)
- [GLB e texturas](../../game/taverna/arte/bandido/)
- [Frontal](previas/frontal.png), [perfil](previas/perfil.png) e [três quartos](previas/tres-quartos.png)
- [Impacto](previas/impacto.png), [irritado](previas/irritado.png) e [atordoado](previas/atordoado.png)

## Regenerar e testar

Para regenerar os modelos e as prévias na raiz do projeto com Blender 4.5:

```text
blender --background --factory-startup --python-exit-code 1 --python tools/arte/gerar_bandido.py
blender --background --factory-startup --python-exit-code 1 --python tools/arte/gerar_duelo_gotico.py -- palma
```

No Godot, aguarde a reimportação. Abra `res://tools/arte/bandido_teste.tscn` e pressione **F6**. Na cena de teste, **1–4** alternam as expressões e **Espaço** demonstra o impacto. Para conferir o giro da mão, pressione **F5**, desafie o Ladrão de capuz e arraste a palma devagar. Observe também a mão do rival no revide.

O rig usa pivôs para torso, cabeça, capuz e braços. Os clipes `idle`, `slap_reaction` e `recover` atuam na cabeça e no torso. O duelo também aplica a reação em função da força do tapa ao pivô de montagem.

A geração e as prévias foram executadas no Blender 4.5.3. O GLB da palma passou pela inspeção de arestas, orientação das faces e UVs. A reimportação e a aprovação visual no jogo estão pendentes.

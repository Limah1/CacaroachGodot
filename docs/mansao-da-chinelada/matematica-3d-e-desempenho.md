# Matemática 3D e desempenho

Referência de trabalho: *3D Math Primer for Graphics and Game Development*, 2ª edição, seções 2.10 e 2.11, consultadas para o projeto na biblioteca `D:\Livros`.

## Consultas de combate e movimento

- Para filtrar alvos por alcance, compare a distância ao quadrado com o alcance ao quadrado. Calcule a distância real quando ela for necessária para movimento ou apresentação.
- Para testar se um alvo está dentro do arco da chinelada ou do cone do spray, compare o produto escalar entre a direção de mira e a direção até o alvo com o cosseno do meio ângulo. Normalize as duas direções e trate a distância zero antes de normalizar. Mantenha a verificação de obstáculos para os candidatos dentro do alcance e do ângulo.
- Nas rotas das baratas, use a normal da superfície e a direção do trecho para orientar o corpo. Ao validar uma transição entre parede e teto, observe também a continuidade da orientação.

## Medir antes de otimizar

No Godot, abra **Depurador → Monitores**. Registre resolução, FPS, tempo de física e cômodo, mantendo a mesma rota ao comparar duas versões. Meça com a infestação cheia antes e depois da abertura do quarto. A referência inicial é 60 FPS a 1280 × 720. Se o custo das atualizações das baratas crescer com a população, avalie reduzir a frequência de atualização nos cômodos afastados e repita a mesma medição.

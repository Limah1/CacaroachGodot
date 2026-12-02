# Balanceamento da progressão

Referência de trabalho: *Game Balance*, capítulos 6 e 8, consultados para o projeto na biblioteca `D:\Livros`.

## Ajustar preços e ritmo

1. Comece com um save novo e jogue como alguém que está descobrindo os controles. Registre o tempo até o primeiro abate, a primeira compra, a primeira arma nova e a abertura do quarto.
2. Converta o preço de cada compra em abates e depois em tempo observado. Com 5 moedas por barata, 30 moedas equivalem a 6 abates e 50 moedas a 10, partindo de saldo zero. Quando o jogador compra Sola larga antes do spray, as duas compras custam juntas 16 abates.
3. Compare as vantagens que o jogador recebe pelo esforço. Observe quanto Sola larga facilita acertar e em que situações o spray compensa o alcance limitado, o consumo e a volta à bancada.
4. Altere um fator por rodada de teste. Use `game/mansao/arsenal/economia.tres` para preços, recompensa, capacidade das latas e meta do quarto. Use `game/mansao/mundo/infestacao.tres` para a população e o intervalo das levas.

A porta do quarto abre aos 120 abates acumulados. Registre esse marco à parte das compras, que gastam moedas. Compare o ritmo antes e depois da abertura para avaliar se o aumento da infestação acompanha o arsenal disponível.

# Versão 1.6: casa nova (grade, níveis, missões e álbum)

Escopo visual aprovado: `docs/escopo-novos-jogos.html`, layout **A. Grade por grupos** (24/12/2026).

## Por quê
O app vai de 9 para 14 jogos e a lista atual ficaria comprida. As estrelas hoje só acumulam; precisam ter uso, sem prender a criança.

## Caminhos avaliados
- A. Grade por grupos (escolhido): tudo à vista. Cartões menores.
- B. Prateleiras: esconde jogos. C. Vila: bonita, mas mais trabalho e rolagem. D. Carrossel: muitos toques.

## O que entra
- **Grade**: Pensar (memória, velha), Aprender (tabuada, caça, forca), Criar (pintura), Aventura (pula, corrida, jardim). Grupo de 3 em três colunas; de 2 ou 4 em duas; de 1 em largura total. Cartão sem subtítulo.
- **Barra de baixo**: Jogos, Missões, Álbum. "Quarto" só aparece na 1.9.
- **Níveis**: nível n pede 5·(n²−1) estrelas ganhas na vida. Estrelas atuais contam. Gastar (futuro) não baixa o nível.
- **Missões**: 3 por dia, de jogos diferentes: uma do mais jogado, uma do menos jogado, uma sorteada. +2 cada, +4 ao completar as três. Crédito automático.
- **Álbum**: 3 figurinhas por jogo + 6 especiais = 33 agora (48 com 14 jogos). O progresso já salvo vale. Figurinha ganha não some.
- **Novidades**: uma janela só, depois do resultado ou ao voltar ao início.

## O que não entra
Compras, sorteio de prêmio, sequência de dias, ranking, notificação, envio de dados. Tudo fica no aparelho.

## Decisões minhas
Nomes dos níveis; metas das figurinhas e missões (tabelas em `lib/recompensas/recompensas.dart`); nível mostrado na aba Missões.

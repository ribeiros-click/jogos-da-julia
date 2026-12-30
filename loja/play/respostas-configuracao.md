# Respostas da configuração na Play Console (rascunho)

Respostas conferidas no código da 1.6.0. Em 25/12/2026 foram todas salvas no Play Console,
sem envio para revisão.

| Tarefa | Resposta | Por quê |
|---|---|---|
| Política de Privacidade | https://juju.ribeiros.click/privacidade.html | página já no ar |
| Detalhes do login | Tudo liberado, sem login | o app não tem cadastro |
| Anúncios | Não tem anúncios | nenhuma biblioteca de anúncio |
| ID de publicidade | Não usa | a permissão não está no app |
| Apps governamentais | Não | |
| Recursos financeiros | Nenhum | |
| Saúde | Nenhum | |
| Categoria | Jogos > Educativo | |
| Contato | o e-mail que está em textos.md | fica público na loja |

## Público-alvo
- Idades: **6 a 8** e **9 a 12**. Com crianças no público, o app segue a política para famílias do Google.
- Coleta dados pessoais de crianças? Não.

## Classificação de conteúdo
- Categoria: Jogo.
- Violência, medo, sexo, palavrão, drogas, álcool, tabaco: **Não**.
  (As "bombas" do Jardim são peças que limpam flores do tabuleiro. Na Corrida os bichos ganham frutas; ninguém se machuca.)
- Jogos de azar, reais ou simulados: **Não**.
- Compras com dinheiro de verdade: **Não**. (A loja da Corrida usa só moedas ganhas jogando.)
- Conversa entre usuários, conteúdo publicado por usuários, localização: **Não**.
- Navegador ou acesso livre à internet: **Não**.

## Segurança dos dados
- Coleta dados? **Sim**: Atividade no app > Interações no app
  (só "o app abriu", "tal jogo abriu" e, desde a 3.0, "uma fase de tal jogo terminou", com idioma, versão, sistema e se é aparelho de teste). As fases são o mesmo tipo de dado: a resposta não muda.
- Desde a 2.0 (salvo em 28/12/2026): também **Outras ações**, que são as jogadas da partida à distância.
  Coletado, não compartilhado, não efêmero (fica em arquivo no servidor durante a partida), opcional; finalidade: **Funcionalidade do app**.
- Compartilha com terceiros? **Não**.
- Obrigatório ou opcional? **Opcional**: desliga em Configurações > Estatísticas anônimas.
- Finalidade das interações: **Análise**.
- Criptografado no envio? **Sim** (HTTPS).
- Dá para pedir exclusão? **Não**: só guardamos totais por dia, sem saber de quem são.
- Nomes dos jogadores, estrelas, missões e figurinhas ficam só no aparelho e não contam como coleta.

## Antes de enviar
- [x] Página de privacidade atualizada no site (25/12/2026).
- [x] Classificação de conteúdo salva, termos da IARC aceitos com ok do José (25/12/2026). Resultado: livre.
- [x] Público-alvo salvo (6 a 12 anos), com a declaração de proteção infantil (COPPA, GDPR) e o Programa Aprovado por Professores: Incluir. Ok do José.
- [x] Segurança dos dados salva, exibindo o compromisso com a Política para famílias. Ok do José.
- [x] Página da loja salva; ícone e destaque rotulados como feitos com IA, capturas não.
- [x] Link da política de privacidade na tela Sobre, com continha para adultos (1.6.1, build 10). No teste interno desde 25/12/2026 08:11.

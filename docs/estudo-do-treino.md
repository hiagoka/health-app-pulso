# Estudo: os números de treino do Pulso

Compara cada número que o Pulso usa com o que há publicado sobre musculação em adultos saudáveis.
Feito em 29/12/2026. As regras de ajuste de carga, de dor e de troca têm um arquivo próprio:
[`referencias-do-ajuste.md`](referencias-do-ajuste.md).

> **Limites.** Quase tudo aqui foi lido em resumos, dando preferência a revisões de vários estudos.
> Isto não substitui a revisão de um profissional de educação física, que ainda não aconteceu, e não
> vale para quem tem doença, lesão ou está grávida.

> **Depois deste estudo**, os itens 1 e 5 das conclusões começaram a ser corrigidos: a IA agora recebe
> as regras, o código confere o plano (`generate-plan/domain/planQuality.ts`) e o peso da pessoa, se
> informado, ajuda na carga inicial. O texto abaixo descreve como era antes.

## Conclusões

1. **Ao criar o plano, o Pulso não dá nenhum número à IA.** O pedido só diz "realistas para o
   nível". Séries, repetições, descanso e carga saem do conhecimento geral dela.
2. **Os números de cada exercício são razoáveis**: 3 a 5 séries, faixas de repetição e descansos
   coerentes com o objetivo.
3. **A soma da semana é o ponto fraco.** No plano de massa para iniciante, o peito recebeu 3 séries
   por semana. A referência para crescer mais é de 10 ou mais.
4. **Há buracos no plano.** Um deles saiu sem nenhum exercício de costas.
5. **A carga inicial é um chute.** A IA não sabe peso, sexo, idade nem quanto a pessoa levanta.

## De onde vem cada número

| Número | Quem decide hoje | Valor |
| --- | --- | --- |
| Dias por semana | a pessoa, no começo | 1 a 7 |
| Séries, repetições, descanso, carga inicial | a IA, sem orientação | variam |
| Plano reserva, se a IA falhar | código | 3 dias de corpo inteiro, 2 ou 3 séries, 45 a 60 s de descanso, sem carga |
| Descanso, quando o plano não diz | código | 60 s |
| Tempo por série, para estimar a duração | código | 40 s |
| Botões de mais e menos da carga | código | 2,5 kg; 1 kg abaixo de 20, desde 30/12/2026 |
| Ajuste da semana | código | ver o outro arquivo |

## Comparação

| Tema | O que há publicado | O Pulso | Situação |
| --- | --- | --- | --- |
| Séries por músculo na semana | 10 ou mais favorecem o crescimento [1]; mais séries dão mais ganho, cada vez menor [2] | 3 a 6 nos planos de iniciante, perto de 10 no intermediário | **Baixo para iniciante** |
| Vezes por semana, massa | Pouco importa se o total de séries for igual [1, 3] | 1 vez por músculo, quase sempre | **Ok, se o total subir** |
| Vezes por semana, força | 2 ou mais [1, 2] | 1 vez por levantamento | **Abaixo** |
| Divisão ou corpo inteiro | Resultado parecido com o mesmo volume [4] | a IA escolhe | **Ok** |
| Repetições, massa | Cargas leves e pesadas fazem crescer de forma parecida [5, 6] | 8 a 15 | **Ok** |
| Repetições, força | Carga alta, a partir de 80% do máximo [1, 6] | 3 a 5 no avançado; 8 a 10 no iniciante | **Ok no avançado; leve no iniciante**, o que é prudente para aprender |
| Séries por exercício, força | 2 a 3 [1] | 3 a 5 | **Ok** |
| Descanso, iniciante | 60 a 120 s bastam para força [7] | 45 a 120 s | **Ok** |
| Descanso, avançado | Mais de 2 min para força máxima [7]; revisões recentes não acham diferença clara [1, 8] | 180 s nos principais, no plano de força | **Ok** |
| Exercícios por dia | Não procuramos estudo sobre isso | de 4 a 6, desde 30/12/2026 (antes não havia mínimo, e saiu um plano com 2) | **Escolha nossa**, à espera do profissional |
| Ordem | O que vem primeiro ganha mais força [9] | exercícios grandes primeiro | **Ok** |
| Máquina ou peso livre | Resultado parecido [1, 10] | conforme o equipamento | **Ok** |
| Mínimo que funciona | Uma sessão por semana já aumenta a força [11] | aceita 1 dia | **Ok**, mas 2 é melhor [1] |
| Saúde | Menor risco de morte perto de 30 a 60 min por semana [12, 13]; é associação, não prova de causa | 2 a 4 dias atendem | **Ok** |
| Condicionamento | Circuitos de 20 a 30 min, por 6 a 12 semanas, melhoram o fôlego [14] | força com descanso de 45 a 90 s | **Parcial:** não há formato de circuito |
| Perda de peso | Só musculação tira pouca gordura: 0,5 kg na média em adultos saudáveis [15]. Com dieta, 5,3 kg em pessoas com sobrepeso ou obesidade [16] | promete "perda de peso" como objetivo | **Cuidado com a promessa** |
| Aquecimento | Aquecer com carga melhora força e potência; não se achou estudo sobre evitar lesão no braço e tronco [17] | não existe no app | **Falta**, sem prometer que evita lesão |
| Passo dos botões de carga | Subir de 2 a 10% por vez [18] | 2,5 kg passa de 10% em qualquer carga abaixo de 25 kg | **Grande demais para halteres** |

## O que a IA gerou

Nove planos, um por perfil inventado, com a IA de verdade. É uma amostra pequena, e a IA muda a cada
pedido. Séries **diretas** por semana (o supino também trabalha o tríceps, por exemplo, e isso não
está somado):

| Plano | Peito | Costas | Frente da coxa | Atrás da coxa |
| --- | --- | --- | --- | --- |
| Massa, iniciante, 3 dias | 3 | 6 | 6 | 3 |
| Massa, intermediário, 4 dias | 10 | 11 | 10 | 3 |
| Força, iniciante, 3 dias | 3 | 4 | 7 | 3 (terra) |
| Perda de peso, iniciante, 4 dias | 6 | 6 | 9 | 3 |

**Problemas encontrados:**

- **Saúde geral, 2 dias, sem equipamento: nenhum exercício de costas**, em nenhum dos dias.
- **Atrás da coxa** recebeu menos séries que a frente nos quatro planos da tabela.
- **Prancha com repetições "60", sem o "s".** O app usa o "s" para saber que são segundos, então
  mostraria 60 repetições. É um defeito nosso: a resposta deveria ser conferida.
- **Cargas do avançado** (100 kg no supino, 120 kg no agachamento) iguais para qualquer pessoa.

## Carga inicial

- Iniciantes que escolhem a própria carga pegam leve: 42 a 57% do máximo [19].
- Entre 160 homens treinados, quem dizia a carga "de 10 repetições" conseguia, em média, 16 [20].
- Com um personal, mulheres escolhiam cargas maiores do que sozinhas [21].

Com o ajuste de 5% por vez, quem começa em 50% do máximo leva **7 ajustes** para chegar a 70%. Uma
primeira semana de calibração resolveria antes: "escolha um peso com que você faria mais 2 ou 3
repetições".

### O teto do plano novo (desde 30/12/2026)

Num teste, a IA pediu 70 kg de supino e 50 kg de puxada a quem tinha usado 10,5 kg em cada halter e
20 kg. Agora ela recebe os últimos pesos da pessoa, e o código confere (`startingLoad.ts`):

- **Já fez um exercício igual ou parecido:** começa no máximo 10% acima do que usou. Com mais
  repetições que antes, começa mais leve, pela fórmula de Epley. De um halter para a barra, conta o
  dobro; da barra para cada halter, 40%.
- **Nunca fez:** o teto é uma parte do peso do corpo. No intermediário, por exemplo, 40% no supino e na
  puxada, 50% no agachamento e no levantamento terra, 100% no leg press. O iniciante fica com 60%
  disso, e o avançado com 180%. Sem o peso do corpo, conta como 60 kg.

O mesmo teto vale para as opções da **troca de exercício** e para as trocas pedidas em **Ajustar plano
com IA**.

**Essas frações são escolha nossa, para errar para o lado leve**, e esperam a revisão de um
profissional. Quem achar leve sobe já no primeiro treino, com a sugestão de carga.

## Lesões

Os lugares mais comuns nos esportes com peso são **ombro, lombar, joelho, cotovelo e punho ou mão**
[22]. No fisiculturismo foram 0,24 a 1 lesão a cada 1.000 horas, menos que em esportes coletivos
comuns. São dados de atletas, mas servem para montar a pergunta sobre lesão no começo do app.

## O que mudar, em ordem

1. **Dar regras à IA que cria o plano, e conferir a resposta no código:** séries por músculo na
   semana conforme objetivo e nível, todo plano com costas e parte de trás da coxa, e tempo sempre
   com "s". Se não cumprir, pedir de novo, como já é feito no ajuste.
2. **Perguntar sobre dor ou lesão antes do primeiro plano.** Feito em 29/12/2026: a IA lista os
   movimentos que forçam o lugar, e o código tira do plano o que for deles. Falta um fisioterapeuta
   conferir os exemplos por lugar que estão em `generate-plan/prompt.ts`.
3. **Calibrar a carga na primeira semana.** Feito em 30/12/2026, na primeira vez de cada exercício
   (ver o outro arquivo).
4. **Voltar da pausa conforme o tempo parado.** Feito em 29/12/2026 (ver o outro arquivo).
5. **Passo menor nos botões de carga** quando ela for baixa. Feito em 30/12/2026.
6. **Séries de aquecimento** no primeiro exercício pesado.
7. **Rever o texto de "perda de peso"**, deixando claro que a alimentação pesa mais.

Proposta inicial de séries por músculo na semana, **para o profissional confirmar**. Só o "10 ou
mais" vem dos estudos; o resto é uma progressão nossa:

| Nível | Massa | Outros objetivos |
| --- | --- | --- |
| Iniciante | 6 a 10 | 4 a 8 |
| Intermediário | 10 a 14 | 6 a 10 |
| Avançado | 12 a 18 | 8 a 12 |

Com 1 ou 2 dias por semana, nem sempre cabe. Nesse caso, vale cobrir todos os músculos primeiro.

## Perguntas para o profissional

1. A tabela de séries por músculo está segura e realista, sobretudo para quem está começando?
2. Para força, vale fazer cada levantamento principal 2 vezes na semana desde o iniciante?
3. Quais exercícios não deveriam aparecer para iniciante sem supervisão, como o levantamento terra?
4. "Mais 2 ou 3 repetições" é uma instrução clara para quem nunca treinou?
5. Quais respostas sobre saúde deveriam impedir o app de gerar um plano?
6. De 4 a 6 exercícios por dia serve para todos os níveis e objetivos?

## Referências

Lidos os resultados e conclusões dos resumos, exceto a 1, de que também foram lidos trechos do
texto.

1. [ACSM, 2026. Recomendações de treino de força, com 137 revisões](https://pmc.ncbi.nlm.nih.gov/articles/PMC12965823)
2. [Volume e frequência semanais, 2026](https://pubmed.ncbi.nlm.nih.gov/41343037/)
3. [Quantas vezes por semana treinar um músculo, 2019](https://pubmed.ncbi.nlm.nih.gov/30558493/)
4. [Divisão ou corpo inteiro, 2024](https://pubmed.ncbi.nlm.nih.gov/38595233/)
5. [Prescrição para força e hipertrofia, 2023](https://pubmed.ncbi.nlm.nih.gov/37414459/)
6. [Cargas e seus efeitos, 2021](https://pubmed.ncbi.nlm.nih.gov/33433148/)
7. [Descanso e força, 2018](https://pubmed.ncbi.nlm.nih.gov/28933024/)
8. [Descanso longo ou curto, 2026](https://pubmed.ncbi.nlm.nih.gov/43194899/)
9. [Ordem dos exercícios, 2021](https://pubmed.ncbi.nlm.nih.gov/32077380/)
10. [Peso livre ou máquina, 2023](https://pubmed.ncbi.nlm.nih.gov/37582807/)
11. [Doses mínimas para ganhar força, 2024](https://pubmed.ncbi.nlm.nih.gov/38509414/)
12. [Musculação e risco de morte, 2022](https://pubmed.ncbi.nlm.nih.gov/35599175/)
13. [Fortalecimento muscular e doenças, 2022](https://pubmed.ncbi.nlm.nih.gov/35228201/)
14. [Treino em circuito e fôlego, 2017](https://pubmed.ncbi.nlm.nih.gov/28822112/)
15. [Musculação e gordura corporal, 2022](https://pubmed.ncbi.nlm.nih.gov/34536199/)
16. [Musculação em pessoas com sobrepeso, 2022](https://pubmed.ncbi.nlm.nih.gov/35191588/)
17. [Aquecimento da parte de cima do corpo, 2015](https://pubmed.ncbi.nlm.nih.gov/25694615/)
18. [ACSM, 2009. Progressão no treino de força](https://pubmed.ncbi.nlm.nih.gov/19204579/)
19. [Carga escolhida por iniciantes, 2004](https://pubmed.ncbi.nlm.nih.gov/15142014/)
20. [Carga escolhida por homens treinados](https://pubmed.ncbi.nlm.nih.gov/29112055/)
21. [Influência do personal na carga, 2008](https://pubmed.ncbi.nlm.nih.gov/18296962/)
22. [Lesões nos esportes com peso, 2017](https://pubmed.ncbi.nlm.nih.gov/27328853/)

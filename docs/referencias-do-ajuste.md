# Referências das regras de ajuste

De onde vêm (ou não vêm) os números de `supabase/functions/adjust-plan/domain/progression.ts` e da
volta de uma pausa em `Pulso/Domain/Workout/Plano+Pausa.swift`. Pesquisa feita em 29/12/2026, depois
de as regras já estarem escritas: elas foram comparadas com a literatura, não tiradas dela.

> **Nenhum profissional revisou estas regras.** Antes do lançamento, alguém de educação física (e,
> na parte de dor, de fisioterapia) precisa conferir a tabela, começando pelo que não tem fonte.

Os números de criação do plano (séries, repetições, descanso) estão em
[`estudo-do-treino.md`](estudo-do-treino.md).

## Resumo

| Regra | Número no Pulso | Base | Referências |
| --- | --- | --- | --- |
| Subir a carga | 2,5% ou 5% | **Boa.** Dentro dos 2 a 10% recomendados, na parte cautelosa | 1 |
| Sem carga, subir repetições | 1 repetição ou 5 s | **Boa** para a ideia; o tamanho do passo é nosso | 3 |
| Manter com esforço acima de 7 e abaixo de 9 | mantém | **Parcial.** Perto das 2 a 3 repetições de sobra citadas como esforço suficiente; não há alvo exato comprovado | 2 |
| Ajustar pelo esforço relatado | por faixas | **Parcial.** O método funciona tão bem quanto porcentagens fixas, não melhor; os cortes são nossos | 4, 5 |
| Só pesos que existem na academia | de 1 em 1 kg abaixo de 20, de 2,5 em 2,5 a partir daí | **Prático**, pedido de quem usa. Nos leves, um passo pode passar dos 10% do ACSM | |
| Descer com esforço 9 ou mais, ou "foi pesado" | 5% | **Fraca.** A direção é usada em estudos, mas de uma série para a outra | 4, 11 |
| Descer com até metade das séries feitas | 5% | **Sem fonte** | |
| Pausar o que força a região com dor | sai do treino | **Escolha de cautela**, mais conservadora que os estudos (ver abaixo) | 8, 9, 10 |
| Voltar de uma pausa | 10% mais leve até 3 semanas, 20% até 8, 30% depois | **Parcial.** Aliviar mais quanto maior a pausa tem base, e o corte de 3 semanas também; as porcentagens são cautela nossa | 6, 7, 12, 18, 19 |
| Sugerir outro peso na série seguinte, na primeira vez do exercício | 4% por ponto de esforço fora de 7 a 8, até 10% | **Parcial.** O tamanho vem de um estudo com pessoas treinadas, e o limite, do ACSM; o alvo e o uso com iniciantes são nossos | 1, 2, 4, 17 |
| Trocar por uma variação | 10% mais leve | **Sem fonte** | |
| Trocar por outro movimento | metade da carga | **Sem fonte** para o número | 13, 14 |

## O que cada tema diz

### Subir a carga

O ACSM (1) recomenda subir de 2 a 10% quando a pessoa faz uma ou duas repetições além da meta. O
Pulso segue isso quando não há esforço anotado. Com esforço baixo, sobe mesmo sem passar da meta de
repetições, o que é decisão nossa.

**Pesos da academia** (desde 30/12/2026): toda carga do app cai num peso que existe, com as contas em
`generate-plan/domain/gymLoad.ts` e `Pulso/Domain/Workout/PesoAcademia.swift`. Por isso a mudança real
pode ser maior que a da regra: 40 kg com 5% viram 42,5 (6%), e 20 kg com 5% viram 22,5 (12,5%). Com
esforço entre 6 e 7, se o próximo peso passar de 10%, a carga espera a pessoa achar fácil. A IA também
não escolhe pesos quebrados: o que ela mandar é arredondado para baixo. Um plano já salvo só muda de
peso no próximo ajuste daquele exercício ou num plano novo.

Aumentar repetições em vez de carga deu resultados parecidos em 8 semanas, em pessoas já treinadas (3).

### Esforço de 1 a 10

- A atualização do ACSM (2) diz que treinar até a falha não é necessário, cita 2 a 3 repetições de
  sobra como esforço suficiente e avisa que **faltam provas para um alvo exato**.
- Helms e colegas (4) mudavam a carga em 2% a cada 0,5 ponto fora da meta, **de uma série para a
  outra** e em pessoas treinadas. O Pulso muda entre semanas.
- Numa revisão com meta-análise (5), ajustar pelo esforço ou por porcentagem deu ganhos de força
  parecidos.
- Iniciantes: 15 jovens repetiram bem a escolha de carga com 1 repetição de sobra (15), e 13 novatos
  no supino usaram a escala de forma parecida com os experientes, exceto na carga máxima (16). São
  amostras pequenas, só de homens jovens.
- A precisão cai com muitas repetições, cargas leves e longe da falha (17). **É o caso de vários
  exercícios do Pulso, com 12 a 15 repetições.**
- Nesses estudos a nota conta repetições de sobra. No Pulso a pessoa escolhe uma nota com uma
  palavra, então a comparação é aproximada.

### Primeira vez de cada exercício

A carga inicial é uma estimativa da IA. No descanso, depois da nota de esforço, o app sugere um peso
para a série seguinte (`Pulso/Domain/Workout/SugestaoCarga.swift`):

| Esforço | Sugestão |
| --- | --- |
| 1 a 4 | 10% a mais |
| 5 | 8% a mais |
| 6 | 4% a mais |
| 7 ou 8 | nada: o peso está bom |
| 9 | 4% a menos |
| 10 | 8% a menos |
| 9 ou 10, sem chegar ao mínimo de repetições | 10% a menos |

- São os 2% a cada meio ponto de Helms (4), com o teto de 10% do ACSM (1).
- Só sugere pesos que existem na academia: de 2,5 em 2,5 kg a partir de 20, e de 1 em 1 kg abaixo.
  Por isso a mudança real pode ser diferente da tabela: 40 kg com esforço 3 vira 42,5 (6%).
- Ao subir, só passa de 10% com esforço 1 a 4, quando o próximo peso já é um pulo maior: 20 kg vira
  22,5 (12,5%) e 5 kg vira 6 (20%). Com 5 ou 6, nesses casos, não sugere nada.
- Só sobe se a pessoa fez o mínimo de repetições e **não tem dor no perfil**, em lugar nenhum: o app
  não sabe quais exercícios forçam o lugar.
- Não vale para peso do corpo nem para exercícios em segundos.
- A pessoa aceita ou ignora. Se aceita e muda o peso na direção sugerida, o que ela usou
  vai para o plano.
- A nota é menos precisa em séries longas e leves (17), que são as mais comuns aqui.

### Dor

- Em dor musculoesquelética **crônica**, uma revisão de 2017 (8) viu pequena vantagem de curto prazo
  em exercícios que doem. A atualização de 2025 (9), com 16 ensaios, não achou diferença, com
  certeza baixa ou muito baixa, e concluiu que a dor durante o exercício talvez não precise ser
  evitada.
- Em 38 pessoas com tendinopatia de Aquiles (10), continuar a atividade com a dor monitorada não
  foi pior que parar por 6 semanas.

Ou seja: **pausar tudo o que força a região não é o que os estudos mostram como necessário.** Eles,
porém, tratam de pessoas diagnosticadas e seguindo um programa de reabilitação. O app não sabe se a
dor é nova, forte ou de uma lesão, então pausa e orienta a procurar um profissional. Vale discutir
com um fisioterapeuta se dor leve poderia só reduzir a carga.

### Volta depois de parar

- A força cai com a parada, e cai mais quanto maior ela for (6). Em 10 semanas paradas, iniciantes
  perderam parte dos ganhos e os recuperaram rápido (7).
- O consenso CSCCa/NSCA (12), para atletas universitários parados há 2 semanas ou mais, pede ao menos
  50% menos **volume de condicionamento** na primeira semana e 30% na segunda. Não é uma regra de
  carga na musculação.

- Numa revisão com 27 estudos de atletas de rugby e futebol americano (18), a força se manteve por
  até **3 semanas** e caiu mais depois da 5ª. A queda média foi de **14,5%**, com paradas de 7
  semanas em média. Em 15 homens iniciantes (19), 3 semanas paradas não mudaram a carga máxima.

**O que o Pulso faz** (desde 29/12/2026):

| Tempo em pausa | Com carga | Sem carga |
| --- | --- | --- |
| Até 3 semanas | 10% mais leve | 1 série a menos |
| De 3 a 8 semanas | 20% mais leve | 2 séries a menos |
| Mais de 8 semanas | 30% mais leve | 2 séries a menos |
| Não se sabe | 20% mais leve | 2 séries a menos |

O peso cai no da academia logo abaixo: 40 kg voltam com 35. Nunca com menos de 2 séries, se já eram 2
ou mais. As porcentagens passam da perda medida de
propósito: aqueles estudos são de gente sem dor, e aqui o exercício parou por causa de uma. O tempo
conta desde a pausa, e não desde o último treino, então pode ser um pouco maior do que o app acha.

### Descarga

Uma revisão prática (11) sugere cerca de 10% menos intensidade numa semana de descarga, para fadiga.
Os nossos 5% são menores que isso, e a situação não é a mesma.

### Troca de exercício

Supino e crucifixo com halteres deram crescimento parecido do peitoral em 10 semanas (14), o que
apoia a troca. Com cargas de 6 repetições máximas, o crucifixo ativou menos a maioria dos músculos
que o supino com barra (13). Nenhum dos resumos dá uma conta para converter a carga de um no outro.

## Perguntas para o profissional

1. Descer 5% com metade das séries feitas faz sentido? Pode ter faltado tempo, e não força.
2. As faixas da volta de uma pausa (10%, 20% e 30%) servem para quem parou por dor?
3. Dor leve deveria pausar ou só reduzir a carga? Quais sinais exigem parar tudo?
4. Metade da carga é um bom começo ao trocar por outro movimento?
5. Subir até 10% de uma série para a outra é seguro para quem está começando?
6. Os cortes de esforço (6, 7 e 9) servem para iniciantes e para séries de 12 a 15?

## Referências

Entre parênteses, o que foi lido.

1. ACSM. Progression models in resistance training for healthy adults. 2009. <https://pubmed.ncbi.nlm.nih.gov/19204579/> (resumo)
2. ACSM. Resistance training prescription for muscle function, hypertrophy, and physical performance in healthy adults: an overview of reviews. 2026. <https://pmc.ncbi.nlm.nih.gov/articles/PMC12965823> (trechos sobre progressão e esforço)
3. Plotkin e colegas. Progressive overload without progressing load? 2022. <https://pubmed.ncbi.nlm.nih.gov/36199287/> (resumo)
4. Helms e colegas. RPE e porcentagem de 1RM em programas periodizados. 2018. <https://pmc.ncbi.nlm.nih.gov/articles/PMC5877330> (trechos do método)
5. Hickmott e colegas. The effect of load and volume autoregulation on muscular strength and hypertrophy. 2022. <https://pubmed.ncbi.nlm.nih.gov/35038063/> (resumo)
6. Bosquet e colegas. Effect of training cessation on muscular performance. 2013. <https://pubmed.ncbi.nlm.nih.gov/23347054/> (resumo)
7. Halonen e colegas. Does taking a break matter? 2024. <https://pubmed.ncbi.nlm.nih.gov/39364857/> (resumo)
8. Smith e colegas. Should exercises be painful in the management of chronic musculoskeletal pain? 2017. <https://pubmed.ncbi.nlm.nih.gov/28596288/> (resumo)
9. Tran e colegas. Effectiveness of painful versus nonpainful exercise. 2025. <https://pubmed.ncbi.nlm.nih.gov/40699606/> (resumo)
10. Silbernagel e colegas. Continued sports activity, using a pain-monitoring model. 2007. <https://pubmed.ncbi.nlm.nih.gov/17307888/> (resumo)
11. Bell e colegas. A practical approach to deloading. 2025. <https://doras.dcu.ie/31501/> (trechos sobre intensidade)
12. Caterisano e colegas. CSCCa and NSCA joint consensus guidelines for transition periods. 2019. <https://www.nsca.com/contentassets/202023e9d6c440dab582d9d87c0f3729/cscca_and_nsca_joint_consensus_guidelines_for.1.pdf> (trechos sobre a regra 50/30/20/10)
13. Solstad e colegas. Muscle activation between barbell bench press and dumbbell flyes. 2020. <https://pubmed.ncbi.nlm.nih.gov/33239937/> (resumo)
14. Dell'Avanzi e colegas. Dumbbell bench press and dumbbell fly elicit similar hypertrophy. 2026. <https://pubmed.ncbi.nlm.nih.gov/43044059/> (resumo)
15. Lovegrove e colegas. Repetitions in reserve is a reliable tool for prescribing load. 2022. <https://pubmed.ncbi.nlm.nih.gov/36135029/> (resumo)
16. Ormsbee e colegas. RIR-based RPE for the bench press in experienced and novice benchers. 2019. <https://pubmed.ncbi.nlm.nih.gov/28301439/> (resumo)
17. Russo e colegas. Factors influencing the accuracy of the repetition in reserve scale. 2025. <https://dspace.uevora.pt/rdpc/handle/10174/39438> (resumo)
18. McMaster e colegas. The development, retention and decay rates of strength and power. 2013. <https://pubmed.ncbi.nlm.nih.gov/23529287/> (resumo)
19. Ogasawara e colegas. Effects of periodic and continued resistance training. 2011. <https://pubmed.ncbi.nlm.nih.gov/21771261/> (resumo)

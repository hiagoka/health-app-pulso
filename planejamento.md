# Pulso: Plano de Desenvolvimento

Roadmap de engenharia. O objetivo é sair do onboarding pronto e chegar a um ciclo de treino completo rodando offline, com o caminho das fases seguintes já traçado.

## Contexto

| Campo | Valor |
| --- | --- |
| App | Pulso, personal trainer adaptativo com IA |
| Stack | Expo, Supabase, Claude API |
| Fase atual | v1 Núcleo |
| Time | Timoneiro (PM), Lente (Frontend), Forja (Backend/IA), Sentinela (QA/Infra) |
| Base | note "Pulso - Arquitetura" no canvas |
| Artefato visual | https://claude.ai/code/artifact/7e50b70d-5608-4025-b190-c1a2571b785d |

## Estado atual

O esqueleto e o design system já estão de pé. A camada de dados, o servidor e a execução do treino ainda não começaram.

### Pronto

O projeto já tem o esqueleto do Expo Router com as rotas em `app/`, o design system com tokens de cor, espaçamento, raio e tipografia em `src/theme`, e o fluxo de onboarding completo. O onboarding é um wizard que coleta objetivo, nível, dias disponíveis e equipamento, com validação Zod a cada passo. Os componentes base (`PrimaryButton`, `SelectableChip`, `StepProgress`) e a store Zustand do onboarding, com testes, também estão prontos. A tela de confirmação existe, mas por enquanto só chama `reset`.

### A construir no v1

Falta o modelo de domínio do plano e do log de treino em schemas Zod, a camada SQLite local com runner de migration e repositórios, a Edge Function `generate-plan` chamando a Claude API, o client de API com TanStack Query no root layout, a confirmação que de fato gera e persiste o plano, as telas de Hoje, Plano e execução do treino, a tela de Progresso lendo os logs locais, e a cobertura de testes de schema, E2E com Maestro, Sentry e CI.

## Premissas do plano

Decisões de arquitetura adotadas como padrão para não travar o início. Cada uma pode ser revista. As duas primeiras são as que mais mudam o formato do trabalho.

1. **Supabase mínimo no v1.** Sobe só a Edge Function `generate-plan`, sem Auth e sem Postgres. A key da IA nunca entra no client, então a função server é necessária mesmo no v1. O plano volta da função e vive no SQLite local.
2. **Persistência local com `expo-sqlite`.** O schema local espelha o modelo Postgres, o que torna o sync do v2 um passo menor. A tabela `sync_queue` é criada no v1 mas fica ociosa.
3. **Sem autenticação no v1.** Um único usuário local, uma linha `profile`. Auth de verdade entra no v2 junto do Postgres.
4. **TanStack Query para estado de servidor, Zustand só para UI.** Mesmo que o servidor no v1 seja uma função só, a fronteira já fica no lugar certo.
5. **Navegação por abas depois do onboarding.** As abas são Hoje, Plano e Progresso. O boot decide a rota: sem plano no SQLite vai para o welcome, com plano vai direto para as abas.
6. **Claude API com saída estruturada, validada por Zod, com retry até duas vezes se a resposta for inválida.** Se os retries falharem, um fixture de fallback garante que o app nunca fique sem plano num estado quebrado.

## v1 Núcleo

O objetivo do v1 é o fluxo completo: onboarding, plano gerado pela IA real, treino executável, log local, progresso visível. Tudo funciona offline depois que o plano é gerado. Sem sync e sem ajuste automático.

### Milestones

| Marco | Nome | Escopo |
| --- | --- | --- |
| M1 | Fundações de dados | Schemas de domínio e camada SQLite com migrations |
| M2 | Geração do plano | Edge Function, client, e onboarding que fecha e persiste |
| M3 | Execução | Telas de plano e treino, log de séries no device |
| M4 | Progresso e endurecimento | Tela de progresso, E2E verde, Sentry, CI |

### Blocos de trabalho

Cada bloco tem dono, dependência e critério de aceite.

#### Bloco A, Domínio e schemas

Dono: Forja e Lente. Dependência: nenhuma.

Cria três arquivos em `src/domain`. O `plan.ts` traz `TrainingPlanSchema`, `PlanDaySchema` e `ExerciseSchema`, espelhando o modelo Postgres da note: `training_plans` com `version`, `generated_at` e `status`; `plan_days` com `day_index` e `foco`; `exercises` com nome, séries e reps, carga e ordem. O `workoutLog.ts` traz `WorkoutLogSchema` com `exercise_id`, `completed_at`, `carga_real`, `reps` e `rpe`, mais `avgHeartRate` e `activeCalories` opcionais, que ficam ociosos até o v3. O `aiPlanResponse.ts` traz o schema da saída crua da Claude API e a função `parseAiPlan()`, que normaliza essa saída para `TrainingPlan`.

Aceite: os testes cobrem payload válido, campo faltando, enum inválido e número fora de faixa. O parsing nunca lança em silêncio, sempre retorna `{ success: false, error }`. `lint`, `typecheck` e `jest` verdes.

#### Bloco B, Persistência local com SQLite

Dono: Lente. Dependência: bloco A.

Adiciona `expo-sqlite`. O `src/db/schema.ts` tem a DDL de `profile`, `training_plans`, `plan_days`, `exercises`, `workout_logs` e `sync_queue`. O `src/db/migrations.ts` é um runner versionado, com tabela `_migrations`, que roda no boot. Em `src/db/repositories` ficam `planRepository` (com `savePlan` e `getActivePlan`), `workoutLogRepository` (com `append` e `listByPlan`) e `profileRepository`.

Aceite: o teste de round trip salva um plano aninhado, lê de volta e o resultado é igual ao objeto de domínio. A migration é idempotente quando roda de novo.

#### Bloco C, Edge Function `generate-plan`

Dono: Forja. Dependência: bloco A.

Roda `supabase init` e cria a pasta `supabase/functions/generate-plan/`. A função recebe o payload de onboarding e valida com o schema de domínio compartilhado. Monta o prompt, chama a Claude API com saída estruturada, valida com Zod e faz retry até duas vezes. Retorna o `TrainingPlan` em JSON, sem gravar no Postgres no v1. A `ANTHROPIC_API_KEY` fica como secret da função e o CORS é liberado para o app.

Aceite: `supabase functions serve` local devolve um plano válido para o payload de exemplo. Há um teste de contrato do formato de resposta. O log é estruturado, com latência e número de retries.

#### Bloco D, Client de API e dados de servidor

Dono: Lente. Dependência: blocos A e C.

O `src/api/supabase.ts` é um client só para `functions.invoke`. O `src/api/generatePlan.ts` expõe `generatePlan(onboarding): Promise<TrainingPlan>` com mapeamento de erros. O `QueryClientProvider` entra em `app/_layout.tsx`. O hook `useGeneratePlan()` é uma mutation com estados de loading e erro.

Aceite: com a função mockada, o hook resolve para o tipo de domínio e expõe o caminho de erro.

#### Bloco E, Fechar o onboarding

Dono: Lente. Dependência: blocos B e D.

Em `app/onboarding/confirmacao.tsx`, o botão "Concluir" dispara `useGeneratePlan`. A tela tem um estado de loading honesto, com o texto "Gerando seu plano", e um estado de erro com "Tentar de novo". No sucesso, chama `profileRepository.save(onboarding)` e `planRepository.savePlan(plan)`, depois `router.replace('/(tabs)')`. A store é hidratada de volta se o app morrer no meio do fluxo.

Aceite: o fluxo completo vai do welcome às abas com o plano no SQLite. Fechar o app depois de gerar reabre direto nas abas.

#### Bloco F, Telas de Hoje e Plano

Dono: Lente. Dependência: bloco E.

O `app/(tabs)/_layout.tsx` monta as abas Hoje, Plano e Progresso, com ícones e tema. O `app/(tabs)/plano.tsx` lê `getActivePlan`, lista os dias com o foco e a contagem de exercícios, e abre o treino do dia ao toque. O `app/(tabs)/index.tsx`, a tela Hoje, mostra o próximo treino não concluído do ciclo e o botão "Começar treino".

Aceite: o plano gerado aparece com todos os dias e exercícios. A tela Hoje aponta para o dia certo.

#### Bloco G, Execução do treino e log local

Dono: Lente. Dependência: bloco F.

O `app/treino/[diaId].tsx` mostra a lista ordenada de exercícios, com o alvo de séries, reps e carga. Para cada série, dá para marcar como concluída e preencher carga real, reps e RPE de 1 a 10. Cada série é persistida via `workoutLogRepository.append`. A gravação acontece na hora, e a `sync_queue` recebe a entrada, mas nada a consome no v1. Ao fim, uma tela de resumo mostra volume total, séries concluídas e duração.

Aceite: os logs sobrevivem a um restart. O resumo bate com o que foi inserido.

#### Bloco H, Progresso

Dono: Lente. Dependência: bloco G.

O `app/(tabs)/progresso.tsx` lê os `workout_logs` locais. Mostra aderência, que é sessões feitas sobre planejadas no ciclo, volume por sessão num gráfico de barras em SVG, e o recorde de carga por exercício. Antes do primeiro treino, mostra um estado vazio.

Aceite: as métricas conferem com logs semeados. A tela não quebra com zero logs.

#### Bloco I, QA e Infra, transversal

Dono: Sentinela. Roda em paralelo, de forma contínua.

Cuida dos testes de schema do bloco A, que são o gate de que o parsing da IA nunca quebra em silêncio, dos testes dos repositórios do bloco B, e do E2E com Maestro no caminho onboarding, gerar, treino, concluir, progresso. Configura o Sentry no app e na Edge Function, com log estruturado da chamada de IA (latência, retries, taxa de inválidos). Monta o CI com `lint`, `typecheck` e `test` em todo PR.

Aceite: o pipeline verde é obrigatório para merge. O E2E do caminho feliz roda no CI ou em nightly.

### Sequência e dependências

1. Bloco A primeiro, porque destrava todo o resto.
2. Blocos B e C em paralelo, já que os dois dependem só de A.
3. Bloco D depois de C.
4. Bloco E depois de B e D. Aqui acontece o primeiro teste manual do fluxo de geração ponta a ponta.
5. Blocos F, G e H em sequência.
6. Bloco I acompanha desde o A, e o PR de CI entra logo depois de D.

Ordem de PRs: A, B, C, D, E, F, G, H, com os PRs de teste do Sentinela intercalados depois de A, B, C e G.

## v2 Nuvem e v3 Sensor

Resumo. Os dois detalham quando o v1 fechar. O schema local do v1 já é desenhado para absorver essas fases sem reescrita.

### v2 Nuvem

Traz Supabase, outbox e ajuste adaptativo. Entra a autenticação Supabase, por OTP ou magic link, e o `profiles` deixa de ser uma linha local única. As migrations Postgres cobrem o modelo completo, incluindo `progress_metrics`. A `generate-plan` passa a gravar no Postgres além de devolver. O outbox vira real: a `sync_queue` ganha um worker que sincroniza marcações e logs quando há rede, com resolução last-write-wins por `updated_at`. O Realtime espelha os dados entre dispositivos. Uma nova Edge Function, `adjust-plan`, agrega os logs do ciclo (aderência, carga, RPE) e manda o resumo com o plano atual para a IA. Cada ajuste vira uma nova `version` em `training_plans`, e o histórico nunca é sobrescrito. A UI ganha o gatilho de fim de ciclo e a revisão do plano ajustado.

### v3 Sensor

Traz o HealthKit alimentando o ajuste. A integração é iOS apenas, atrás de `Platform.OS === 'ios'`. Tem o fluxo de permissão e a leitura de frequência cardíaca média, calorias ativas e duração da sessão. Esses campos entram em `workout_logs`, onde já existem desde o v1. A `adjust-plan` passa a considerar os sinais do HealthKit. No Android nada regride, os campos ficam nulos.

## Riscos e mitigação

| Risco | Mitigação |
| --- | --- |
| A IA devolve JSON inválido ou fora do schema | Zod com retry até duas vezes na Edge Function, fixture de fallback, e alerta no painel do Sentinela quando a taxa de inválidos sobe |
| A latência da geração, de 5 a 20 segundos, trava a experiência | Skeleton honesto, timeout de 30 segundos, retry manual, e navegação que não bloqueia |
| O schema local diverge do Postgres no v2 | Fonte única em `src/domain`, com a DDL do SQLite e as migrations do Postgres derivando dela |
| Uma migration SQLite quebra num update do app | Runner versionado com tabela `_migrations` desde o bloco B, sem DDL solta |
| Custo ou limite da Claude API, por ser projeto de portfólio | Cache do último plano, e regeneração só por ação explícita do usuário |

## Definição de pronto do v1

O v1 fecha quando o fluxo completo funciona, do onboarding ao plano da IA real, ao treino executável, aos logs locais e ao progresso visível, tudo offline depois da geração. O CI precisa estar verde, com `lint`, `typecheck` e testes unitários passando, mais o E2E do caminho feliz. A observabilidade precisa estar de pé, com o Sentry capturando falhas da chamada de IA e latência e retries logados. E o README precisa estar atualizado, com o setup do Supabase local e as variáveis de ambiente documentados.

## Próximo passo

O Timoneiro fatia o bloco A em tarefas e delega para a Forja e a Lente. O Sentinela prepara o arcabouço dos testes de schema em paralelo. Nada mais começa até o bloco A ter merge.

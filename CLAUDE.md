# CLAUDE.md

Instruções para qualquer agente de IA que trabalhe neste repositório.

## O que é o Pulso

App de treino com IA em React Native e Expo. A IA gera e ajusta o plano de
treino com base no desempenho real do usuário, no estilo de um personal trainer
adaptativo. Leitura opcional de dados do Apple Watch via HealthKit numa fase
posterior.

O contexto completo de arquitetura está na note "Pulso - Arquitetura" no canvas
do Maestri. O roadmap está em `planejamento.md`. A lista de passos executáveis,
com status, está em `passos.md`.

## Fases

O produto avança em três fases. Não antecipe trabalho de uma fase futura sem
pedido explícito.

1. **v1 Núcleo** (fase atual): onboarding, geração do plano pela IA, execução do
   treino e log local. Sem sync e sem ajuste automático.
2. **v2 Nuvem**: Supabase com Auth, Postgres e Realtime, fila outbox e a Edge
   Function `adjust-plan` com ajuste adaptativo automático.
3. **v3 Sensor**: integração HealthKit alimentando o ajuste.

## Comandos

| Ação | Comando |
| --- | --- |
| Metro bundler | `npm start` |
| Lint | `npm run lint` |
| Checagem de tipos | `npm run typecheck` |
| Testes | `npm test` |

Antes de abrir um PR: `npm run lint`, `npm run typecheck` e `npm test` precisam
passar, todos com exit 0.

## Estrutura

Roteamento por arquivos do Expo Router fica em `app/`. O código de produto fica
em `src/`, com o alias de import `@/*` apontando para `./src/*`.

| Pasta | Responsabilidade |
| --- | --- |
| `src/domain` | Types e schemas Zod. Fonte única de verdade dos modelos. |
| `src/db` | Schema SQLite, runner de migration, repositórios, mappers. |
| `src/api` | Client Supabase e chamadas às Edge Functions. |
| `src/state` | Zustand, estado de UI apenas. |
| `src/hooks` | Hooks compartilhados entre features. |
| `src/components` | Componentes de UI compartilhados. |
| `src/features` | `onboarding`, `workout`, `progress`. |
| `src/theme` | Tokens de cor, espaçamento, raio e tipografia. |
| `supabase/functions` | Edge Functions `generate-plan` e, no v2, `adjust-plan`. |

## Convenções de código

O domínio usa camelCase. O snake_case existe só na DDL do SQLite e nas colunas
Postgres. A camada `src/db` é quem traduz entre as duas pegadas, nos dois
sentidos. Nenhum módulo de domínio conhece snake_case.

`src/domain/onboarding.ts` é a fonte única de verdade dos enums de produto
(objetivo e nível). Outros módulos importam de lá, não redeclaram.

Validação nunca lança. Toda função de parsing devolve
`Result<T> = { success: true; data: T } | { success: false; error: string }`,
definido em `src/domain/result.ts`. Use `parseWithResult(schema, input)`, que
envolve `safeParse` num try/catch de segurança e achata o `ZodError` numa string
sempre não-vazia. Em caso de erro, o campo `error` nunca é vazio.

Estado de servidor vai no TanStack Query. Estado de UI vai no Zustand. Não
misture os dois.

Cores, espaçamentos e tipografia vêm sempre dos tokens em `src/theme`. Não
escreva valores de estilo à mão nos componentes.

## Saída da IA

A Edge Function `generate-plan` pede saída estruturada à Claude API. A resposta
crua é validada por `parseAiPlan` em `src/domain/aiPlanResponse.ts`, que valida
contra `AiPlanResponseSchema`, normaliza (ordena dias e exercícios, preenche
defaults) e revalida contra `TrainingPlanSchema`. Se a resposta for inválida, a
função faz retry até duas vezes. Se ainda assim falhar, cai num fixture de
fallback, para o app nunca ficar sem plano num estado quebrado. A
`ANTHROPIC_API_KEY` vive só na Edge Function, nunca no client.

## Testes

Jest com preset `jest-expo`. Todo schema de domínio precisa de uma matriz de
testes que cubra payload válido, campo faltando, enum inválido e número fora de
faixa, provando que o parsing nunca lança e sempre retorna
`{ success: false, error }` com erro não-vazio. As fixtures compartilhadas ficam
em `src/domain/__fixtures__`.

## Mensagens de commit

A primeira linha de todo commit começa com `add:` seguido de uma descrição
curta do que foi adicionado, por exemplo `add: persistência local SQLite`. O
corpo do commit, quando houver, segue o estilo de escrita descrito abaixo.

## Fluxo de trabalho com o time

O time no canvas tem o Timoneiro (PM), a Lente (Frontend), a Forja (Backend e
IA) e a Sentinela (QA e Infra). O Timoneiro fatia os blocos e delega. Cada
especialista trabalha no seu próprio git worktree a partir do bloco B, e a
Sentinela integra num worktree próprio. Nada de trabalhar direto no working tree
principal em paralelo.

Ordem de PRs do v1: A, B, C, D, E, F, G, H. Um bloco não começa antes de a sua
dependência estar em `main`. Blocos B e C podem correr em paralelo depois de A.

## Estilo de comunicação e escrita

Não use hifens nem travessões (`-`, `–`, `—`) como pontuação em texto corrido,
em português ou inglês. No lugar de um travessão parentético, use vírgula,
parênteses ou quebre em outra frase. Hifens só em palavra composta legítima
(por exemplo `offline-first`) ou em identificador de código. Prefira parágrafos
a listas. Quando a lista for necessária, mantenha curta. Isso vale para
mensagens, comentários, mensagens de commit e qualquer documento gerado.

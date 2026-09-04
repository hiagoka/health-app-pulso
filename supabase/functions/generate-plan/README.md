# `generate-plan`

Edge Function (Deno) que recebe o payload de onboarding, gera um plano de treino via Claude API com
saída estruturada, valida com o schema de domínio compartilhado (`src/domain`) e devolve um
`TrainingPlan` em JSON.

Bloco C do `planejamento.md`. **v1: não grava nada no Postgres** — o plano volta na resposta e quem
persiste (SQLite local) é o app, no Bloco E.

## Arquivos

| Arquivo            | Papel                                                                                                                                                                        |
| ------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `index.ts`         | Entry point (`Deno.serve`). CORS + parse do body + delega pra `handler.ts`.                                                                                                  |
| `handler.ts`       | Lógica de negócio pura (sem HTTP): valida onboarding, monta prompt, chama o `AiClient` injetado com retry, cai no fallback, loga. É o que `handler.test.ts` exercita direto. |
| `aiClient.ts`      | Interface `AiClient` + `AnthropicAiClient` (implementação real, chama a Messages API forçando saída estruturada via tool use).                                               |
| `aiClient.fake.ts` | `FakeAiClient` determinístico/offline, usado só nos testes.                                                                                                                  |
| `prompt.ts`        | Monta o texto do prompt a partir do onboarding validado.                                                                                                                     |
| `fallbackPlan.ts`  | Plano fixo (premissa 6 do planejamento.md) devolvido quando os retries se esgotam.                                                                                           |
| `logger.ts`        | Log estruturado (1 linha JSON por invocação: latência, retries, fallback).                                                                                                   |
| `handler.test.ts`  | Teste de contrato (sucesso de primeira, retry, fallback esgotado, erro de rede, payload inválido) — roda com `FakeAiClient`, nunca chama a Anthropic API de verdade.         |

## Import do domínio compartilhado

`handler.ts`, `aiClient.ts`, `fallbackPlan.ts` e `handler.test.ts` importam
`src/domain/{onboarding,plan,result,aiPlanResponse}.ts` e `src/domain/__fixtures__/aiPlan.ts` **por
import relativo direto** — propositalmente, pra não duplicar os schemas/enums entre o app RN e a
Edge Function. Duas coisas quebravam isso "de fábrica" no Deno, resolvidas em `deno.json`:

1. **`zod` como bare specifier.** `src/domain/*.ts` faz `import { z } from
   'zod'`, e o Deno não
   tem `node_modules` pra resolver isso sozinho fora de um projeto Node. `deno.json` mapeia
   `"zod": "npm:zod@^4.4.3"` — mesma major do `package.json` do app.
2. **Imports vizinhos sem extensão.** `src/domain/aiPlanResponse.ts` importa `from './plan'` (sem
   `.ts`), convenção normal em TS/bundler mas que o resolvedor padrão do Deno rejeita (exige
   extensão explícita em specifiers relativos). `deno.json` liga `"unstable": ["sloppy-imports"]`
   pra contornar isso sem tocar nos arquivos de domínio.

Se algum desses dois pontos voltar a quebrar (ex.: o Deno mudar o comportamento default), a correção
é em `deno.json`, nunca duplicando o schema aqui.

## Rodando os testes (não precisa de Docker nem de key)

```bash
cd supabase/functions/generate-plan
deno test --allow-env --allow-net   # (ou: deno task test)
deno check index.ts handler.ts aiClient.ts aiClient.fake.ts prompt.ts fallbackPlan.ts logger.ts handler.test.ts
deno lint
deno fmt --check
```

Os testes de contrato usam `FakeAiClient` — determinístico, offline, sem gastar uma
`ANTHROPIC_API_KEY` real. `--allow-net` é só porque o `deno
check`/`test` baixa `npm:zod` e
`jsr:@std/assert` na primeira vez (cacheado depois); nenhum teste faz chamada de rede em runtime.

## Configurando a `ANTHROPIC_API_KEY` (local)

A key nunca vai pro client — só existe aqui, como secret local da função.

```bash
cd supabase/functions/generate-plan
cp .env.example .env
# edite .env e preencha ANTHROPIC_API_KEY=sk-ant-...
```

`.env` está no `.gitignore` (raiz do repo). **Sem key configurada, a função não quebra**: cada
tentativa à IA falha com um erro claro, os retries se esgotam e ela cai no plano de fallback
(`meta.fallbackUsed: true` na resposta) — é o comportamento pretendido pra nunca deixar o app sem
plano.

## Rodando localmente

Precisa do Supabase CLI e do Docker rodando (`supabase functions serve` usa o stack local via Docker
— nada disso provisiona nada em nuvem; `supabase
link`/`deploy` NÃO são usados aqui e são decisão de
produto pra depois).

```bash
supabase start                                    # sobe o stack local (1x, ou quando parado)
supabase functions serve --no-verify-jwt --env-file supabase/functions/generate-plan/.env
```

Testando com o payload de exemplo:

```bash
curl -i -X POST http://127.0.0.1:54321/functions/v1/generate-plan \
  -H "Content-Type: application/json" \
  -d '{
    "objetivo": "ganho_massa",
    "nivel": "intermediario",
    "diasDisponiveis": 3,
    "equipamento": ["halteres", "barra_anilhas"]
  }'
```

Resposta (200):
`{ "plan": TrainingPlan, "meta": { "fallbackUsed": bool, "retries": number, "latencyMs": number } }`.
O header `x-generate-plan-fallback` espelha `meta.fallbackUsed` (exposto via CORS).

## Retry e fallback

- Até 2 retries (3 tentativas no total) quando a resposta da IA falha o `AiPlanResponseSchema` —
  reusa `parseAiPlan` de `src/domain/aiPlanResponse.ts` inteiro, sem reimplementar validação aqui.
- Erro de rede/HTTP/timeout da chamada à IA também consome uma tentativa (mesmo orçamento de retry
  que uma resposta inválida).
- Se as 3 tentativas falharem, devolve o plano fixo de `fallbackPlan.ts` com
  `meta.fallbackUsed: true` — status 200, nunca erro. O app usa essa flag pra avisar o usuário e
  oferecer regenerar (ver planejamento.md, premissa 6).

## Log estruturado

Uma linha JSON por invocação em `console.log` (é o que o painel de logs do Supabase — e depois o
Sentry, Bloco I — coleta de stdout):

```json
{
  "event": "generate_plan_invocation",
  "latencyMs": 4213,
  "retries": 1,
  "fallbackUsed": false,
  "success": true
}
```

## Pendências conhecidas

- **Verificação end-to-end com uma `ANTHROPIC_API_KEY` real não foi feita** neste ambiente (nenhuma
  key configurada) — não gastamos dinheiro sem confirmação. O que dá o verde aqui são os testes de
  contrato com `FakeAiClient`. Rodar uma vez com key real antes do PR final é recomendado, mas não
  bloqueia este merge.
- O modelo default (`claude-sonnet-5`, em `aiClient.ts`) é configurável via `ANTHROPIC_MODEL` sem
  precisar editar código.

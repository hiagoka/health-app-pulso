# generate-plan

Edge Function (Deno) que recebe o payload de onboarding do app, gera um plano de treino com saída
estruturada, valida a resposta e devolve um `TrainingPlan` em JSON. A chave da IA vive só aqui,
nunca no app.

Dois provedores de IA, escolhidos por `AI_PROVIDER` no `.env`: `anthropic` (padrão, Claude API) ou
`gemini` (Gemini API do Google, tem camada gratuita). `handler.ts` não sabe qual está em uso, os
dois implementam a mesma interface `AiClient`.

Não grava nada no Postgres nesta fase. O plano volta na resposta e quem persiste é o app, no
SwiftData.

## Arquivos

| Arquivo            | Papel                                                                                                             |
| ------------------ | ----------------------------------------------------------------------------------------------------------------- |
| `index.ts`         | Entry point (`Deno.serve`). CORS, parse do body e delegação ao `handler.ts`.                                      |
| `handler.ts`       | Lógica pura, sem HTTP: valida o onboarding, monta o prompt, chama o `AiClient` com retry, cai no fallback e loga. |
| `aiClient.ts`      | Interface `AiClient` e `AnthropicAiClient`, que chama a Messages API forçando saída estruturada via tool use.     |
| `geminiClient.ts`  | `GeminiAiClient`, saída estruturada via `responseSchema` (schema escrito à mão, não vem do Zod).                  |
| `aiClient.fake.ts` | `FakeAiClient` determinístico e offline, usado só nos testes.                                                     |
| `prompt.ts`        | Monta o texto do prompt a partir do onboarding validado.                                                          |
| `fallbackPlan.ts`  | Plano fixo devolvido quando os retries se esgotam.                                                                |
| `logger.ts`        | Log estruturado, uma linha JSON por invocação.                                                                    |
| `domain/`          | Schemas Zod do contrato (onboarding, plano, resposta da IA) e a função `parseAiPlan`.                             |
| `handler.test.ts`  | Teste de contrato com `FakeAiClient`. Nunca chama a Anthropic de verdade.                                         |

## Contrato com o app

Os valores dos enums em `domain/onboarding.ts` (por exemplo `perda_peso`, `barra_anilhas`) são o
contrato com o app iOS. Os `rawValue` dos enums em Swift precisam bater exatamente com eles.

Requisição: o `OnboardingData` em JSON.

```json
{
  "objetivo": "ganho_massa",
  "nivel": "intermediario",
  "diasDisponiveis": 3,
  "equipamento": ["halteres", "barra_anilhas"]
}
```

Resposta 200:
`{ "plan": TrainingPlan, "meta": { "fallbackUsed": bool, "retries": number,
"latencyMs": number } }`.
O header `x-generate-plan-fallback` espelha `meta.fallbackUsed`. Resposta 400 só quando o onboarding
é inválido.

## Retry e fallback

Até 2 retries (3 tentativas no total) quando a resposta da IA falha o schema. Erro de rede, HTTP ou
timeout também consome uma tentativa. Se as 3 falharem, devolve o plano fixo de `fallbackPlan.ts`
com `meta.fallbackUsed: true`, status 200, nunca erro. O app usa essa flag para avisar o usuário e
oferecer regenerar.

## Testes

Não precisam de Docker nem de chave.

```bash
cd supabase/functions/generate-plan
deno task test
deno task check
deno lint
deno fmt --check
```

O `--allow-net` do `deno task test` serve só para baixar `npm:zod` e `jsr:@std/assert` na primeira
vez. Nenhum teste faz chamada de rede em runtime.

## Configurar uma key de IA (local)

```bash
cd supabase/functions/generate-plan
cp .env.example .env
# preencha a key do provedor escolhido
```

O `.env` está no `.gitignore`. Sem chave nenhuma, a função não quebra: cada tentativa falha, os
retries se esgotam e ela cai no plano de fallback.

### Testando com o Gemini

O [Google AI Studio](https://aistudio.google.com) dá uma key gratuita, sem cartão. No `.env`:

```
AI_PROVIDER=gemini
GEMINI_API_KEY=...
```

O modelo padrão é `gemini-3.1-flash-lite` (`geminiClient.ts`), configurável por `GEMINI_MODEL` — a
Gemini API muda nome de modelo com frequência, então se o padrão devolver 404, é só trocar aqui sem
mexer em código.

## Rodar localmente

Precisa do Supabase CLI e do Docker.

```bash
supabase start
supabase functions serve --no-verify-jwt --env-file supabase/functions/generate-plan/.env
```

```bash
curl -i -X POST http://127.0.0.1:54321/functions/v1/generate-plan \
  -H "Content-Type: application/json" \
  -d '{"objetivo":"ganho_massa","nivel":"intermediario","diasDisponiveis":3,"equipamento":["halteres"]}'
```

## Log estruturado

```json
{
  "event": "generate_plan_invocation",
  "latencyMs": 4213,
  "retries": 1,
  "fallbackUsed": false,
  "success": true
}
```

## Pendências

A verificação ponta a ponta com uma key real, de qualquer um dos dois provedores, ainda não foi
feita. O que dá o verde hoje são os testes de contrato com `FakeAiClient`. O modelo padrão da
Anthropic (`claude-sonnet-5`, em `aiClient.ts`) é configurável por `ANTHROPIC_MODEL`.

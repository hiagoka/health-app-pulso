# generate-plan

Edge Function (Deno) que recebe o payload de onboarding do app, gera um plano de treino com saída
estruturada, valida a resposta e devolve um `TrainingPlan` em JSON. A chave da IA vive só aqui,
nunca no app.

Dois provedores de IA, escolhidos por `AI_PROVIDER` no `.env`: `anthropic` (padrão, Claude API) ou
`gemini` (Gemini API do Google, tem camada gratuita). `handler.ts` não sabe qual está em uso, os
dois implementam a mesma interface `AiClient`.

O plano volta na resposta e quem persiste é o app, no SwiftData. No Postgres, a função grava só na
tabela `entitlements` (ver `entitlementGateway.ts`): a marca de que a geração grátis foi usada e, na
coluna `free_plan`, o plano dessa geração. Planos de usuários premium não são guardados.

## Entitlement (quem não é premium só gera uma vez)

Toda chamada precisa do JWT do Supabase Auth em `Authorization: Bearer`. O app entra sozinho, com
login anônimo (`SupabaseIdentityService.swift`), e o `sub` do token é o `user_id`. Sem login
válido, 401. A conferência do token fica em `../_shared/auth.ts`, usada também pelas outras
functions.

Antes de chamar a IA, a função consulta `entitlements` por esse `user_id`:

- Premium: sempre gera, sem limite. Vale quem tem `is_premium: true` e `expires_at` nulo ou vencido
  há menos de 24 horas (`premium.ts`). A folga cobre o atraso do aviso de renovação. As outras
  functions seguem a mesma regra, porque usam o mesmo gateway.
- Free, nunca gerou (`free_generation_used_at` nulo): gera normalmente e, ao final, grava
  `free_plan` e `free_generation_used_at` num único upsert. Se essa gravação falhar, o usuário
  recebe o plano mesmo assim e a geração grátis continua disponível. O plano de fallback não conta
  como geração.
- Free, já gerou antes: devolve o plano guardado em `free_plan`, sem chamar a IA, mesmo que o
  onboarding enviado seja outro. Cobre o caso em que a primeira resposta não chegou ao app.
- Free, já gerou antes e sem plano guardado (gerou antes da coluna existir): 403, sem chamar a IA.

A migration `20261228120000_entitlements_free_plan.sql` precisa ser aplicada antes do deploy desta
versão. Sem a coluna, guardar o plano sempre falha e a geração grátis nunca é marcada como usada.

A tabela `entitlements` é alimentada pela Edge Function `revenuecat-webhook` (ver o README dela) a
partir dos eventos de assinatura da RevenueCat.

## Arquivos

| Arquivo                              | Papel                                                                                                                                                 |
| ------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| `index.ts`                           | Entry point (`Deno.serve`). CORS, parse do body e delegação ao `handler.ts`.                                                                          |
| `handler.ts`                         | Lógica pura, sem HTTP: valida o onboarding, monta o prompt, chama o `AiClient` com retry, cai no fallback e loga.                                     |
| `aiClient.ts`                        | Interface `AiClient` (`generatePlan` e `generateStructured`) e `AnthropicAiClient`, que chama a Messages API forçando saída estruturada via tool use. |
| `outputSpec.ts`, `planOutputSpec.ts` | `StructuredOutputSpec`, a descrição da saída pedida à IA, e a do plano. Outras functions definem a própria.                                           |
| `geminiClient.ts`                    | `GeminiAiClient`, saída estruturada via `responseSchema` (schema escrito à mão, não vem do Zod).                                                      |
| `aiClient.fake.ts`                   | `FakeAiClient` determinístico e offline, usado só nos testes.                                                                                         |
| `prompt.ts`                          | Monta o texto do prompt a partir do onboarding validado.                                                                                              |
| `fallbackPlan.ts`                    | Plano fixo devolvido quando os retries se esgotam.                                                                                                    |
| `logger.ts`                          | Log estruturado, uma linha JSON por invocação.                                                                                                        |
| `domain/planQuality.ts`              | As regras que o plano precisa cumprir.                                                                                                                |
| `domain/pain.ts`                     | Tira do plano o que força o lugar com dor.                                                                                                            |
| `domain/`                            | Schemas Zod do contrato (onboarding, plano, resposta da IA) e a função `parseAiPlan`.                                                                 |
| `entitlementGateway.ts`              | `EntitlementGateway` real, sobre a tabela `entitlements` via service role.                                                                            |
| `entitlementGateway.fake.ts`         | `FakeEntitlementGateway` em memória, usado só nos testes.                                                                                             |
| `handler.test.ts`                    | Teste de contrato com `FakeAiClient`/`FakeEntitlementGateway`. Nunca chama a Anthropic nem o Postgres de verdade.                                     |

## Contrato com o app

Os valores dos enums em `domain/onboarding.ts` (por exemplo `perda_peso`, `barra_anilhas`) são o
contrato com o app iOS. Os `rawValue` dos enums em Swift precisam bater exatamente com eles.

Requisição: o JWT do usuário (obrigatório, ver "Entitlement" acima) e o `OnboardingData` em JSON no
body.

```json
{
  "objetivo": "ganho_massa",
  "nivel": "intermediario",
  "diasDisponiveis": 3,
  "equipamento": ["halteres", "barra_anilhas"]
}
```

Resposta 200:
`{ "plan": TrainingPlan, "meta": { "fallbackUsed": bool,
"savedPlanReturned": bool, "retries": number, "latencyMs": number } }`.
`savedPlanReturned` é `true` quando o plano é o da geração grátis já usada; o app avisa se ele não
segue as respostas atuais. O header `x-generate-plan-fallback` espelha `meta.fallbackUsed`. Resposta
400 quando o onboarding é inválido e 401 sem login válido. Resposta 403 quando o usuário é free, já
usou a geração grátis e não há plano guardado para devolver.

`pesoKg` (30 a 250) é opcional e só serve de referência para as cargas iniciais. Ele vai para o
provedor de IA dentro do pedido, sem nada que identifique a pessoa, e não é gravado no Postgres.

`historico` é opcional: o peso que a pessoa usou da última vez em cada exercício, até 40 itens de
`{ "nome", "cargaKg", "repeticoes" }`. Vai para o provedor de IA sem nada que identifique a pessoa,
não é gravado no Postgres nem aparece no log. Um item inválido é ignorado, sem recusar o pedido.
`domain/startingLoad.ts` usa ele, ou o nível e o peso do corpo, como teto das cargas do plano.

`dor` (até 300 caracteres) é opcional: a dor ou lesão, nas palavras da pessoa. É dado de saúde. Vai
para o provedor de IA sem nada que identifique a pessoa, não é gravado no Postgres e não aparece no
log. A IA lista em `avoid` os movimentos que forçam o lugar, e `domain/pain.ts` confere: um plano
com algum deles é pedido de novo e, se a IA insistir, o exercício é retirado. O plano reserva
**não** considera a dor.

## Regras do plano

O pedido à IA leva regras com número, e `domain/planQuality.ts` confere a resposta: séries por
semana de peito, costas, frente e parte de trás da coxa, cada músculo em 2 dias quando o objetivo é
força, e nenhum exercício repetido no dia. Um plano que descumpre algo é pedido de novo, com a
explicação. Se nenhum sair perfeito, vai o de menos problemas, e o log traz `planProblems`. De onde
vem cada número está em [`docs/estudo-do-treino.md`](../../../docs/estudo-do-treino.md).

## Retry e fallback

Até 2 retries (3 tentativas no total) quando a resposta da IA falha o schema ou não traz exatamente
a quantidade de dias pedida no onboarding. Erro de rede, HTTP ou timeout também consome uma
tentativa. Se as 3 falharem, devolve o plano fixo de `fallbackPlan.ts` com
`meta.fallbackUsed: true`, status 200, nunca erro. O app usa essa flag para avisar o usuário e
oferecer tentar de novo, e a geração grátis continua disponível.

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

Precisa do Supabase CLI e do Docker. Sem `--env-file`: assim, o CLI carrega o `.env` de cada
function automaticamente (este e o de `revenuecat-webhook`), em vez de um só por cima de todas.

```bash
supabase start
supabase migration up
supabase functions serve --no-verify-jwt
```

```bash
# ANON_KEY: a "anon key" mostrada por `supabase status`
TOKEN=$(curl -s -X POST http://127.0.0.1:54321/auth/v1/signup \
  -H "apikey: $ANON_KEY" -H "Content-Type: application/json" -d '{}' | jq -r .access_token)

curl -i -X POST http://127.0.0.1:54321/functions/v1/generate-plan \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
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

O modelo padrão da Anthropic (`claude-sonnet-5`, em `aiClient.ts`) é configurável por
`ANTHROPIC_MODEL`. A verificação ponta a ponta com a Anthropic de verdade (hoje só o Gemini foi
testado contra a API real) ainda não foi feita.

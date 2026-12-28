# adjust-plan

Edge Function (Deno) do ajuste semanal do plano, **só para premium**. Recebe o plano atual, um
resumo da semana de treinos e um feedback livre opcional, pede à IA o plano ajustado e devolve um
`TrainingPlan` em JSON. A chave da IA vive só aqui, nunca no app.

Não duplica código: reaproveita por import relativo o `domain/`, os clients de IA
(`AnthropicAiClient`, `GeminiAiClient`) e o `EntitlementGateway` real de `../generate-plan`. O plano
não é gravado no Postgres, quem persiste é o app, no SwiftData.

## Entitlement

Toda chamada precisa do header `x-pulso-user-id` (o mesmo `appUserID` do `generate-plan`). Sem ele,
400. A função consulta `entitlements` e só segue se `is_premium` for `true`. Free, ou usuário sem
linha na tabela: 403, sem chamar a IA. Diferente do `generate-plan`, não existe cota grátis e a
função não escreve nada em `entitlements`.

## Contrato com o app

Requisição, `POST` com o header `x-pulso-user-id`:

```json
{
  "plan": { "version": 1, "status": "active", "generatedAt": "...", "goal": "ganho_massa",
            "level": "intermediario", "daysPerWeek": 3, "days": [ ... ] },
  "summary": {
    "sessionsCompleted": 2,
    "sessionsPlanned": 3,
    "days": [
      {
        "dayIndex": 1,
        "completed": true,
        "exercises": [
          { "name": "Supino reto", "plannedSets": 3, "completedSets": 3,
            "avgLoadKg": 40, "avgReps": 10, "avgRpe": 6.5 }
        ]
      }
    ]
  },
  "feedback": "Senti o treino leve."
}
```

- `plan` é o `TrainingPlan` atual, no mesmo shape devolvido por `generate-plan`.
- `summary` é calculado pelo app a partir do SwiftData. O servidor não tem o histórico de séries.
- `avgRpe` vem `null` quando ninguém anotou o esforço, que é opcional no app. Nesse caso o prompt
  manda manter a carga, com um aumento pequeno só para quem passou da faixa de repetições.
- `feedback` é opcional (`null` ou ausente), com no máximo 500 caracteres. Entra no prompt
  delimitado por `<feedback>` e tratado como dado, nunca como instrução.

Resposta 200:
`{ "plan": TrainingPlan, "meta": { "fallbackUsed": bool, "retries": number, "latencyMs": number } }`.
O header `x-adjust-plan-fallback` espelha `meta.fallbackUsed`. 400 para header ausente ou payload
inválido, 403 para quem não é premium.

No plano ajustado, a função define `version` como a versão atual + 1, `status: "active"` e um novo
`generatedAt`. `goal`, `level` e `daysPerWeek` são sempre os do plano atual.

## Retry e fallback

Até 2 retries (3 tentativas). Conta como tentativa inválida: resposta que falha o schema, erro de
rede/HTTP/timeout, ou um plano com quantidade de dias diferente da do plano atual (o app e o
histórico referenciam os treinos por `dayIndex`). Se as 3 falharem, devolve o **plano atual sem
mudanças**, status 200, com `meta.fallbackUsed: true`. Não existe plano fixo de fallback como no
`generate-plan`: ajustar nada é a saída segura. O app usa a flag para avisar o usuário.

## Arquivos

| Arquivo                   | Papel                                                                          |
| ------------------------- | ------------------------------------------------------------------------------ |
| `index.ts`                | Entry point (`Deno.serve`). CORS, parse do body e delegação ao `handler.ts`.   |
| `handler.ts`              | Lógica pura: valida o request, checa premium, chama a IA com retry e fallback. |
| `prompt.ts`               | Monta o prompt a partir do plano, do resumo e do feedback.                     |
| `domain/adjustRequest.ts` | Schema Zod do request.                                                         |
| `logger.ts`               | Log estruturado, uma linha JSON por invocação (`adjust_plan_invocation`).      |
| `handler.test.ts`         | Teste de contrato com `FakeAiClient` e `FakeEntitlementGateway`.               |

## Testes

Não precisam de Docker nem de chave.

```bash
cd supabase/functions/adjust-plan
deno task test
deno task check
deno lint
deno fmt --check
```

## Rodar localmente

Copie o `.env.example` para `.env` e repita o provedor e a key que você usa no `generate-plan`: o
CLI carrega o `.env` de cada function separadamente. Sem key, a função devolve o plano atual com
`fallbackUsed: true`.

```bash
supabase start
supabase migration up
supabase functions serve --no-verify-jwt
```

Para testar o caminho premium, insira uma linha em `entitlements` com `is_premium = true` para o
`user_id` usado no header.

## Pendências

O import relativo de `../generate-plan` funciona em `deno test` e em `supabase functions serve`. O
`supabase functions deploy adjust-plan` ainda não foi testado com esse import.

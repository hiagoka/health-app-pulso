# adjust-plan

Edge Function (Deno) do ajuste semanal do plano, **só para premium**. Recebe o plano atual, um
resumo da semana de treinos e um feedback livre opcional e devolve um `TrainingPlan` ajustado em
JSON. A IA só interpreta o feedback; carga, séries e repetições saem das regras em
`domain/progression.ts`. A chave da IA vive só aqui, nunca no app.

Não duplica código: reaproveita por import relativo o `domain/`, os clients de IA
(`AnthropicAiClient`, `GeminiAiClient`) e o `EntitlementGateway` real de `../generate-plan`. O plano
não é gravado no Postgres, quem persiste é o app, no SwiftData.

## Entitlement

Toda chamada precisa do JWT do usuário, igual ao `generate-plan`. Sem login válido, 401. A função
consulta `entitlements` e só segue se `is_premium` for `true`. Free, ou usuário sem linha na tabela:
403, sem chamar a IA. Diferente do `generate-plan`, não existe cota grátis e a função não escreve
nada em `entitlements`.

## Contrato com o app

Requisição, `POST` com o JWT do usuário em `Authorization`:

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
- `avgRpe` vem `null` quando ninguém anotou o esforço, que é opcional no app.
- `dor` é opcional, com no máximo 300 caracteres: a dor ou lesão do perfil. Só limita as trocas, que
  não podem forçar o lugar; não pausa exercícios. É dado de saúde e não aparece no log.
- `pesoKg` e `historico` são opcionais e iguais aos do `generate-plan`. Só limitam a carga de um
  exercício que entra no lugar de outro. Não vão para a IA nem para o log.
- `feedback` é opcional (`null` ou ausente), com no máximo 500 caracteres. Entra no prompt
  delimitado por `<feedback>` e tratado como dado, nunca como instrução. Sem ele, a IA não é
  chamada.

Resposta 200:
`{ "plan": TrainingPlan, "meta": { "fallbackUsed": bool, "painReported": bool, "painAreaMissing": bool, "retries": number, "latencyMs": number } }`.
O header `x-adjust-plan-fallback` espelha `meta.fallbackUsed`. 400 para header ausente ou payload
inválido, 403 para quem não é premium.

No plano ajustado, a função define `version` como a versão atual + 1, `status: "active"` e um novo
`generatedAt`. `goal`, `level` e `daysPerWeek` são sempre os do plano atual.

## Regras do ajuste

De onde vem cada número, e quais ainda não têm fonte, está em
[`docs/referencias-do-ajuste.md`](../../../docs/referencias-do-ajuste.md). Nenhum profissional as
revisou ainda.

Vale a primeira linha que se aplicar a cada exercício:

| Situação                                                                   | Carga        |
| -------------------------------------------------------------------------- | ------------ |
| O usuário relatou dor que atinge o exercício                               | pausa        |
| O usuário achou o exercício (ou a semana) pesado                           | reduz 5%     |
| Sem séries registradas                                                     | mantém       |
| RPE médio 9 ou mais, ou até metade das séries feitas                       | reduz 5%     |
| Dor em outra parte do corpo, séries faltando ou repetições abaixo da faixa | mantém       |
| RPE médio até 6                                                            | aumenta 5%   |
| RPE médio acima de 6 e até 7                                               | aumenta 2,5% |
| RPE médio acima de 7 e abaixo de 9                                         | mantém       |
| Sem RPE, com repetições acima da faixa ou semana leve                      | aumenta 2,5% |
| Sem RPE, nos outros casos                                                  | mantém       |

"Semana pesada" só reduz o que foi feito; um exercício citado pelo usuário muda mesmo sem séries. A
conta parte da carga que a pessoa usou, só com pesos que existem na academia (`gymLoad.ts`), e uma
redução nunca deixa a carga acima do plano. Em exercícios de peso corporal, aumentar soma uma
repetição (ou 5 segundos) e reduzir tira uma série, sem descer de duas.

Um exercício pausado (`paused: true`) continua no plano, sem mudar de carga, e o app o deixa fora
dos treinos. Nenhum ajuste o altera: quem decide a volta é o usuário, no app. `meta.painReported`
diz que houve relato de dor mesmo quando nenhum exercício foi pausado, para o app não responder que
está tudo bem.

Se ele não disse onde dói nem em qual exercício, o plano volta sem mudanças com
`meta.painAreaMissing: true`, e o app pede que ele comente onde dói.

A troca de exercício só acontece quando o usuário pede, e nunca quando há relato de dor: a variação
costuma forçar a mesma região. O exercício novo entra 10% mais leve. Quando o usuário rejeita um
movimento ("não gosto de supino"), a IA o devolve em `avoid`: o substituto precisa ser de outro
movimento e novo no plano, senão a resposta conta como tentativa inválida, e entra com metade da
carga, porque a antiga diz pouco sobre ele. Nos dois casos, a carga também não passa do teto de
`generate-plan/domain/startingLoad.ts`. Como rede de segurança, palavras de dor no texto bloqueiam
aumentos e trocas mesmo que a IA não perceba o relato.

## Retry e fallback

Só existe quando há feedback. Até 2 retries (3 tentativas). Conta como tentativa inválida: resposta
que falha o schema, erro de rede/HTTP/timeout, ou uma leitura que cita um exercício fora do plano.
Se as 3 falharem, devolve o **plano atual sem mudanças**, status 200, com `meta.fallbackUsed: true`:
ajustar só pelos números poderia subir a carga de quem relatou dor. O app usa a flag para avisar o
usuário.

## Arquivos

| Arquivo                      | Papel                                                                           |
| ---------------------------- | ------------------------------------------------------------------------------- |
| `index.ts`                   | Entry point (`Deno.serve`). CORS, parse do body e delegação ao `handler.ts`.    |
| `handler.ts`                 | Lógica pura: valida o request, checa premium, lê o feedback com retry e ajusta. |
| `prompt.ts`                  | Monta o prompt que pede a interpretação do feedback.                            |
| `domain/adjustRequest.ts`    | Schema Zod do request.                                                          |
| `domain/feedbackReading.ts`  | O que a IA devolve sobre o feedback, e a busca por relatos de dor.              |
| `domain/progression.ts`      | As regras do ajuste, sem IA.                                                    |
| `domain/progression.test.ts` | Teste das regras.                                                               |
| `logger.ts`                  | Log estruturado, uma linha JSON por invocação (`adjust_plan_invocation`).       |
| `handler.test.ts`            | Teste de contrato com `FakeAiClient` e `FakeEntitlementGateway`.                |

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
`fallbackUsed: true` sempre que houver feedback.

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

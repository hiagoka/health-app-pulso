# substitute-exercise

Edge Function (Deno) que sugere até 4 opções para trocar um exercício do plano, **só para premium**.
Recebe o exercício a trocar, o contexto do dia e o equipamento do usuário, pede as opções à IA e as
devolve na mesma posição do original. Quem escolhe é o usuário. A chave da IA vive só aqui, nunca no
app.

Reaproveita por import relativo o `domain/`, os clients de IA e o `EntitlementGateway` real de
`../generate-plan`. A saída estruturada (algumas opções, não um plano inteiro) usa
`AiClient.generateStructured`, com o schema em `outputSpec.ts`. O plano não é gravado no Postgres,
quem persiste é o app, no SwiftData.

## Entitlement

Igual ao `adjust-plan`: JWT do usuário obrigatório (401 sem login válido) e consulta a
`entitlements`. Só `is_premium: true` segue. Free, ou usuário sem linha na tabela: 403, sem chamar a
IA. A função não escreve nada em `entitlements`.

## Contrato com o app

Requisição, `POST` com o JWT do usuário em `Authorization`:

```json
{
  "exercise": {
    "order": 2,
    "name": "Supino reto",
    "sets": 4,
    "reps": "8-10",
    "loadKg": 40,
    "restSeconds": 90,
    "notes": null
  },
  "dayFocus": "Peito e tríceps",
  "otherExercises": ["Tríceps corda"],
  "equipment": ["halteres"],
  "goal": "ganho_massa",
  "level": "intermediario",
  "reason": "Dor no ombro"
}
```

- `equipment` é obrigatório (ao menos um item): sem ele a IA poderia sugerir uma barra para quem só
  tem halteres. O app tem esse dado no onboarding salvo.
- `otherExercises` são os nomes dos outros exercícios do mesmo dia, para a IA não repetir.
- `seen` é opcional, com no máximo 40 nomes: as opções que o usuário já viu e não quis.
- `reason` é opcional (`null` ou ausente), com no máximo 300 caracteres. Entra no prompt delimitado
  por `<motivo>` e tratado como dado, nunca como instrução.
- `pesoKg` e `historico` são opcionais e iguais aos do `generate-plan`: o peso do corpo e os últimos
  pesos usados. Com eles, ou só com o nível, `generate-plan/domain/startingLoad.ts` limita a carga
  das opções. Não aparecem no log.
- `dor` é opcional, com no máximo 300 caracteres: a dor ou lesão do perfil, que vale mesmo quando
  não é o motivo da troca. É dado de saúde e não aparece no log. A IA lista em `avoid` os movimentos
  que forçam o lugar, e uma opção que seja um deles é recusada.

Resposta 200:
`{ "options": Exercise[], "exercise": Exercise, "meta": { "retries": number, "latencyMs": number } }`.
Os exercícios vêm com o mesmo `order` do original e sem `id` (quem atribui é o app). `exercise` é a
primeira opção, e existe para as versões do app de antes da escolha. 401 sem login, 400 para payload
inválido, 403 para quem não é premium.

## Variedade, retry e erro

Pedimos 6 opções e mostramos 4. O código tira as que forçam o lugar com dor, as malformadas e as
repetidas (o original, o dia, as já vistas, sem ligar para maiúsculas e acentos). Do que sobra,
mostra primeiro uma de cada movimento (`movement`), e no máximo 2 do mesmo.

Opção de outro músculo só entra quando há menos de 2 do mesmo, o que acontece com algumas dores. Ela
vai com `otherMuscle`, para o app avisar.

Se não der 4, pede de novo dizendo o que faltou, até 2 vezes, ou até passarem 10 s com alguma opção
na mão. Com ao menos uma, responde 200. Sem nenhuma, **502**, sem inventar um exercício.

## Arquivos

| Arquivo                       | Papel                                                                             |
| ----------------------------- | --------------------------------------------------------------------------------- |
| `index.ts`                    | Entry point (`Deno.serve`). CORS, parse do body e delegação ao `handler.ts`.      |
| `handler.ts`                  | Lógica pura: valida, checa premium, chama a IA com retry e valida a alternativa.  |
| `prompt.ts`                   | Monta o prompt a partir do request.                                               |
| `outputSpec.ts`               | Saída estruturada pedida à IA (schema Zod e schema do Gemini).                    |
| `domain/substituteRequest.ts` | Schemas Zod do request e da saída da IA.                                          |
| `logger.ts`                   | Log estruturado, uma linha JSON por invocação (`substitute_exercise_invocation`). |
| `handler.test.ts`             | Teste de contrato com `FakeAiClient` e `FakeEntitlementGateway`.                  |

## Testes

Não precisam de Docker nem de chave.

```bash
cd supabase/functions/substitute-exercise
deno task test
deno task check
deno lint
deno fmt --check
```

## Rodar localmente

Copie o `.env.example` para `.env` e repita o provedor e a key que você usa no `generate-plan`: o
CLI carrega o `.env` de cada function separadamente. Sem key, toda chamada termina em 502.

```bash
supabase start
supabase migration up
supabase functions serve --no-verify-jwt
```

Para testar o caminho premium, insira uma linha em `entitlements` com `is_premium = true` para o
`user_id` usado no header.

## Pendências

Como no `adjust-plan`, o `supabase functions deploy substitute-exercise` ainda não foi testado com o
import relativo de `../generate-plan`.

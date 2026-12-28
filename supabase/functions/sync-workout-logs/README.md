# sync-workout-logs

Edge Function (Deno) que recebe uma `SessaoTreino` do outbox local do app e grava (upsert,
idempotente por `id`) na tabela `workout_sessions`. É o alvo do `SyncService` do app: ele drena a
fila local e chama esta função a cada item pendente, quando há conexão.

## Contrato

Requisição: o JWT do usuário em `Authorization` (igual ao `generate-plan`) e uma `SessaoTreino` em
JSON, no mesmo formato que `JSONEncoder` com `dateEncodingStrategy = .iso8601` produz no app (ver
`WorkoutJSON` em `Data/Sync`).

```json
{
  "id": "3F2C1B4A-...",
  "diaIndex": 1,
  "iniciadaEm": "2026-09-29T10:00:00Z",
  "concluidaEm": "2026-09-29T10:48:00Z",
  "registros": [
    {
      "id": "...",
      "exercicioId": "...",
      "numero": 1,
      "cargaKg": 80,
      "repeticoes": 6,
      "rpe": 8,
      "completedAt": "2026-09-29T10:05:00Z"
    }
  ]
}
```

Resposta 200: `{ "synced": true }`. 400 se o payload não bate com o schema. 401 sem login válido.
403 se o treino já pertence a outro usuário. 502 se o payload é válido mas a gravação falhou (rede
ou Postgres) — o outbox local mantém o item pendente e tenta de novo depois, nada se perde.

## Quem pode gravar

A tabela é trancada para o client: RLS ligado sem nenhuma política, e sem permissão para `anon` e
`authenticated`. Só esta função grava, com a `SUPABASE_SERVICE_ROLE_KEY` (injetada pelo runtime).

Cada treino guarda o dono em `user_id`, vindo do JWT. Depois de gravado, o dono não muda: um trigger
no banco recusa a troca e a função responde 403. Treinos anteriores à coluna ficam sem dono até o
app reenviá-los.

## Testes

Não precisam de Docker nem de Postgres de verdade, `deps.upsert` é injetado.

```bash
cd supabase/functions/sync-workout-logs
deno task test
deno task check
deno lint
deno fmt --check
```

As regras do banco têm testes próprios em `supabase/tests/database`. Precisam do Supabase local no
ar:

```bash
supabase test db
```

## Rodar localmente

```bash
supabase start                 # sobe o Postgres local e já aplica as migrations em supabase/migrations
supabase functions serve --no-verify-jwt
```

```bash
# ANON_KEY: a "anon key" mostrada por `supabase status`
TOKEN=$(curl -s -X POST http://127.0.0.1:54321/auth/v1/signup \
  -H "apikey: $ANON_KEY" -H "Content-Type: application/json" -d '{}' | jq -r .access_token)

curl -i -X POST http://127.0.0.1:54321/functions/v1/sync-workout-logs \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"id":"11111111-1111-1111-1111-111111111111","diaIndex":1,"iniciadaEm":"2026-09-29T10:00:00Z","concluidaEm":null,"registros":[]}'
```

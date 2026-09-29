# sync-workout-logs

Edge Function (Deno) que recebe uma `SessaoTreino` do outbox local do app e grava (upsert,
idempotente por `id`) na tabela `workout_sessions`. É o alvo do `SyncService` do app: ele drena a
fila local e chama esta função a cada item pendente, quando há conexão.

## Contrato

Requisição: uma `SessaoTreino` em JSON, no mesmo formato que `JSONEncoder` com
`dateEncodingStrategy = .iso8601` produz no app (ver `WorkoutJSON` em `Data/Sync`).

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

Resposta 200: `{ "synced": true }`. 400 se o payload não bate com o schema. 502 se o payload é
válido mas a gravação falhou (rede ou Postgres) — o outbox local mantém o item pendente e tenta de
novo depois, nada se perde.

## Sem Auth ainda

A função usa a `SUPABASE_SERVICE_ROLE_KEY` (injetada automaticamente pelo runtime, local e em
produção) pra gravar direto, ignorando RLS. Isso é proposital: o v1 é local-first de usuário único
no cliente, sem login. Quando Auth existir de verdade, a tabela ganha `user_id` e RLS por usuário, e
esta função passa a validar o JWT em vez de usar a service role.

## Testes

Não precisam de Docker nem de Postgres de verdade, `deps.upsert` é injetado.

```bash
cd supabase/functions/sync-workout-logs
deno task test
deno task check
deno lint
deno fmt --check
```

## Rodar localmente

```bash
supabase start                 # sobe o Postgres local e já aplica as migrations em supabase/migrations
supabase functions serve --no-verify-jwt
```

```bash
curl -i -X POST http://127.0.0.1:54321/functions/v1/sync-workout-logs \
  -H "Content-Type: application/json" \
  -d '{"id":"11111111-1111-1111-1111-111111111111","diaIndex":1,"iniciadaEm":"2026-09-29T10:00:00Z","concluidaEm":null,"registros":[]}'
```

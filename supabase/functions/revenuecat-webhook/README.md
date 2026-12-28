# revenuecat-webhook

Edge Function (Deno) que recebe eventos de assinatura da RevenueCat (compra, renovação,
cancelamento, expiração etc.) e atualiza a tabela `entitlements` no Postgres. É essa tabela que
`generate-plan` consulta antes de liberar uma geração de plano para quem não é premium.

## Arquivos

| Arquivo            | Papel                                                                                      |
| ------------------ | ------------------------------------------------------------------------------------------ |
| `index.ts`         | Entry point (`Deno.serve`). Lê o header `authorization`, parse do body, delega ao handler. |
| `handler.ts`       | Lógica pura: autoriza, valida o evento e decide o que gravar.                              |
| `supabaseAdmin.ts` | `createUpsertEntitlement`, grava via service role (bypassa RLS de propósito).              |
| `handler.test.ts`  | Teste de contrato. Nunca chama a RevenueCat nem o Postgres de verdade.                     |

## Segurança

Protegida pelo header `Authorization`, comparado contra `REVENUECAT_WEBHOOK_SECRET`. Qualquer
request sem o valor exato devolve 401 e nada é gravado.

### Configurar no painel da RevenueCat

1. Gere um valor aleatório longo, por exemplo `openssl rand -hex 32`.
2. Cole esse valor em **RevenueCat > Project Settings > Integrations > Webhooks**, no campo da URL
   do webhook (`https://<project-ref>.supabase.co/functions/v1/revenuecat-webhook`) e no campo de
   **Authorization header value**.
3. Configure o mesmo valor aqui, em `REVENUECAT_WEBHOOK_SECRET` (`.env` local, ou como secret da
   function em produção via `supabase secrets set`).

Sem isso configurado dos dois lados com o mesmo valor, todo evento recebe 401.

## O que cada tipo de evento faz

| Evento(s)                                                                                                                                                      | Efeito                                                                                                                                        |
| -------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| `INITIAL_PURCHASE`, `RENEWAL`, `UNCANCELLATION`, `PRODUCT_CHANGE`, `NON_RENEWING_PURCHASE`, `SUBSCRIPTION_EXTENDED`, `TEMPORARY_ENTITLEMENT_GRANT`, `TRANSFER` | `is_premium = true`, atualiza `expires_at`                                                                                                    |
| `EXPIRATION`                                                                                                                                                   | `is_premium = false`                                                                                                                          |
| `CANCELLATION`, `BILLING_ISSUE`, `SUBSCRIPTION_PAUSED`                                                                                                         | só atualiza `expires_at`, não mexe em `is_premium` (CANCELLATION só desliga a renovação automática, o acesso continua até expirar de verdade) |
| `TEST`, ou qualquer evento de um `entitlement_id` diferente de `premium`                                                                                       | reconhecido (200), nada é gravado                                                                                                             |
| Qualquer outro tipo (`INVOICE_ISSUANCE`, `EXPERIMENT_ENROLLMENT`, tipos novos que a RevenueCat adicionar...)                                                   | reconhecido (200), ignorado                                                                                                                   |

`expires_at` recebe a maior data entre `expiration_at_ms` e `grace_period_expiration_at_ms`, a
carência que a loja dá quando a cobrança falha. Junto com `BILLING_ISSUE` a RevenueCat manda um
`CANCELLATION` com `cancel_reason: BILLING_ERROR` e sem a carência; ele é ignorado para não encurtar
esse prazo. Evento que só atualiza a data e chega sem nenhuma também não grava nada.

As functions conferem `expires_at` com 24 horas de folga (`generate-plan/premium.ts`), então um
`EXPIRATION` perdido não deixa ninguém premium para sempre.

`user_id` gravado é sempre o `app_user_id` do evento — o id do usuário no Supabase Auth, que o app
passa para a RevenueCat com `Purchases.logIn` (ver `SupabaseIdentityService.swift`).

## Testes

Não precisam de Docker nem de secret real.

```bash
cd supabase/functions/revenuecat-webhook
deno task test
deno task check
deno lint
deno fmt --check
```

## Rodar localmente

Sem `--env-file`: assim, o CLI carrega o `.env` de cada function automaticamente (este e o de
`generate-plan`), em vez de um só por cima de todas.

```bash
supabase start
supabase migration up
supabase functions serve --no-verify-jwt
```

```bash
curl -i -X POST http://127.0.0.1:54321/functions/v1/revenuecat-webhook \
  -H "Content-Type: application/json" \
  -H "Authorization: $(grep REVENUECAT_WEBHOOK_SECRET .env | cut -d= -f2)" \
  -d '{"event":{"type":"INITIAL_PURCHASE","app_user_id":"test-user","entitlement_ids":["premium"],"expiration_at_ms":1900000000000}}'
```

## Pendências

A RevenueCat não garante a ordem dos eventos, e aqui vale o último que chegar. Um `BILLING_ISSUE` ou
`EXPIRATION` reenviado depois de uma `RENEWAL` cortaria um assinante válido até o próximo evento.
Consultar o estado atual na RevenueCat a cada webhook resolve isso e o `TRANSFER` (ver
`docs/proposta-seguranca.md`).

A verificação ponta a ponta com um evento real do painel da RevenueCat ("Send test event") ainda não
foi feita — precisa da key e do app configurados lá primeiro.

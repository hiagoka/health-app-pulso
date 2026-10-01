import { handleRevenueCatWebhook } from './handler.ts';
import { createUpsertEntitlement } from './supabaseAdmin.ts';

/**
 * Edge Function `revenuecat-webhook`.
 *
 * Recebe eventos de assinatura da RevenueCat (compra, renovação, expiração
 * etc.) e atualiza `entitlements` no Postgres — é esta tabela que
 * `generate-plan` consulta antes de liberar uma geração de plano.
 *
 * Protegida pelo header `Authorization`: configure o mesmo valor em
 * `REVENUECAT_WEBHOOK_SECRET` aqui e em RevenueCat > Project Settings >
 * Webhooks > Authorization header value — ver README.md. Chamada só pelos
 * servidores da RevenueCat, nunca pelo app, então sem CORS.
 */

function jsonResponse(status: number, body: unknown) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json' },
  });
}

function authorize(header: string | null): boolean {
  const secret = Deno.env.get('REVENUECAT_WEBHOOK_SECRET');
  return Boolean(secret) && header === secret;
}

const upsertEntitlement = createUpsertEntitlement();

Deno.serve(async (req: Request) => {
  if (req.method !== 'POST') {
    return jsonResponse(405, { error: 'Método não suportado — use POST.' });
  }

  let rawBody: unknown;
  try {
    rawBody = await req.json();
  } catch {
    return jsonResponse(400, { error: 'Body precisa ser um JSON válido.' });
  }

  const result = await handleRevenueCatWebhook(rawBody, req.headers.get('authorization'), {
    upsertEntitlement,
    authorize,
  });
  return jsonResponse(result.status, result.body);
});
